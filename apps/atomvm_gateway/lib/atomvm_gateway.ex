defmodule AtomvmGateway do
  @moduledoc "Nerves USB serial と ESP-NOW 間を透明転送する AtomVM entrypoint。"
  alias AtomvmGateway.{Config, Forwarder, Radio, Serial}

  @serial_timeout_ms 20
  @radio_drain_limit 8

  def start do
    :erlang.display({:gateway, :starting, Config.channel()})

    case initialize() do
      {:ok, serial} ->
        :erlang.display({:gateway, :ready, Radio.mac()})
        loop(serial, "")

      {:error, reason} ->
        :erlang.display({:gateway, :startup_failed, reason})
        stopped_loop()
    end
  end

  defp initialize do
    with :ok <- Radio.start(Config.channel()),
         :ok <- Radio.add_peer(Config.peer_mac()) do
      serial = Serial.open(Config.serial())
      if is_port(serial), do: {:ok, serial}, else: {:error, {:serial_open, serial}}
    end
  end

  defp loop(serial, pending) do
    next_pending =
      case Serial.read(serial, @serial_timeout_ms) do
        {:ok, chunk} when is_binary(chunk) ->
          :erlang.display({:gateway, :serial_rx, chunk})
          forward_serial(chunk, pending)

        {:error, :timeout} ->
          pending

        {:error, reason} ->
          :erlang.display({:gateway, :serial_read_error, reason})
          pending
      end

    forward_radio(serial, @radio_drain_limit)
    loop(serial, next_pending)
  end

  defp forward_serial(chunk, pending) do
    case HelloLineBuffer.feed(pending, chunk) do
      {:error, reason} ->
        :erlang.display({:gateway, :invalid_serial_frame, reason})
        ""

      {lines, remaining} when is_list(lines) and is_binary(remaining) ->
        for line <- lines do
          packet = line <> "\n"
          {:radio, bytes} = Forwarder.route(:serial, packet)

          case Radio.send(Config.peer_mac(), bytes) do
            :ok -> :ok
            error -> :erlang.display({:gateway, :radio_send_error, error})
          end
        end

        remaining
    end
  end

  defp forward_radio(_serial, 0), do: :ok

  defp forward_radio(serial, budget) do
    case Radio.recv() do
      {:ok, _sender, packet} when is_binary(packet) ->
        :erlang.display({:gateway, :radio_rx, packet})

        case HelloWireProtocol.validate_packet(packet) do
          :ok ->
            {:serial, bytes} = Forwarder.route(:radio, packet)

            case Serial.write(serial, bytes) do
              :ok -> :ok
              error -> :erlang.display({:gateway, :serial_write_error, error})
            end

          error ->
            :erlang.display({:gateway, :radio_frame_error, error})
        end

        forward_radio(serial, budget - 1)

      :none ->
        :ok

      error ->
        :erlang.display({:gateway, :radio_read_error, error})
    end
  end

  defp stopped_loop do
    receive do
      :stop -> :ok
    after
      5_000 -> stopped_loop()
    end
  end
end
