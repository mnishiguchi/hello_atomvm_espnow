defmodule AtomvmGateway do
  @moduledoc "Nerves USB serial と ESP-NOW 間を透明転送する AtomVM entrypoint。"
  @compile {:no_warn_undefined, :espnow}
  alias AtomvmGateway.{Config, Forwarder, Serial}

  def start do
    {:ok, radio} = :espnow.open(channel: Config.channel())
    peer = Config.peer_mac()

    try do
      :ok = :espnow.add_peer(radio, peer)
      serial = Serial.open(Config.serial())
      true = is_port(serial)

      try do
        gateway = self()
        reader = spawn_link(fn -> Serial.receive_chunks(serial, gateway) end)

        try do
          :erlang.display({:gateway, :ready, peer})
          loop(radio, peer, serial, reader, "")
        after
          Process.unlink(reader)
          Process.exit(reader, :shutdown)
        end
      after
        Serial.close(serial)
      end
    after
      :espnow.close(radio)
    end
  end

  defp loop(radio, peer, serial, reader, pending) do
    receive do
      {:serial_read, ^reader, {:ok, chunk}} ->
        # 中継中にも次の読み取りを進める。待ち行列に積むチャンクは 1 件まで。
        send(reader, :read_next)
        next_pending = forward_serial(radio, peer, chunk, pending)
        loop(radio, peer, serial, reader, next_pending)

      {:serial_read, ^reader, error} ->
        :erlang.display({:gateway, :serial_read_error, error})
        send(reader, :read_next)
        loop(radio, peer, serial, reader, pending)

      {:espnow, :rx, ^peer, packet, %{rssi: rssi}} ->
        forward_radio(serial, packet, rssi)
        loop(radio, peer, serial, reader, pending)

      {:espnow, :rx, _other, _packet, _meta} ->
        loop(radio, peer, serial, reader, pending)
    end
  end

  defp forward_serial(radio, peer, chunk, pending) do
    {frames, remaining} = Forwarder.serial_frames(pending, chunk)

    for {{kind, sequence}, bytes} <- frames do
      Config.trace({:gateway, :serial_frame, kind, sequence})

      case :espnow.send(radio, peer, bytes) do
        :ok -> Config.trace({:gateway, :radio_send_result, kind, sequence, :ok})
        error -> :erlang.display({:gateway, :radio_send_result, kind, sequence, error})
      end
    end

    remaining
  end

  defp forward_radio(serial, packet, rssi) do
    Config.trace({:gateway, :radio_rx, packet, rssi})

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
  end
end
