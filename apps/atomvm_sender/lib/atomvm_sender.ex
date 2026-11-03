defmodule AtomvmSender do
  @moduledoc "Experiment 1用にESP-NOWで自律的にPING/PONGを繰り返すAtomVM entrypoint。"

  alias AtomvmSender.{Config, Radio, Reply}

  @poll_ms 20
  @max_sequence 4_294_967_295

  def start do
    :erlang.display({:sender, :starting, Config.channel()})

    case initialize() do
      :ok ->
        :erlang.display({:sender, :ready, Radio.mac()})
        loop(1)

      {:error, reason} ->
        :erlang.display({:sender, :startup_failed, reason})
        stopped_loop()
    end
  end

  defp initialize do
    with :ok <- Radio.start(Config.channel()),
         :ok <- Radio.add_peer(Config.peer_mac()) do
      :ok
    end
  end

  defp loop(sequence) do
    :erlang.display({:sender, :ping, sequence})

    case Radio.send(Config.peer_mac(), HelloWireProtocol.encode({:ping, sequence})) do
      :ok -> await_pong(sequence, Config.timeout_ms())
      error -> :erlang.display({:sender, :send_error, sequence, error})
    end

    Process.sleep(Config.interval_ms())
    loop(next_sequence(sequence))
  end

  defp await_pong(sequence, remaining_ms) when remaining_ms <= 0 do
    :erlang.display({:sender, :timeout, sequence})
  end

  defp await_pong(sequence, remaining_ms) do
    case Radio.recv() do
      {:ok, sender, packet} ->
        case Reply.classify(packet, sequence) do
          :match ->
            :erlang.display({:sender, :pong, sequence, sender})

          error ->
            :erlang.display({:sender, :unexpected_packet, error})
            await_pong(sequence, remaining_ms)
        end

      :none ->
        Process.sleep(@poll_ms)
        await_pong(sequence, remaining_ms - @poll_ms)

      error ->
        :erlang.display({:sender, :radio_error, error})
    end
  end

  defp next_sequence(@max_sequence), do: 0
  defp next_sequence(sequence), do: sequence + 1

  defp stopped_loop do
    receive do
      :stop -> :ok
    after
      5_000 -> stopped_loop()
    end
  end
end
