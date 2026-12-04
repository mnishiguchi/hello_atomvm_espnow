defmodule AtomvmSender do
  @moduledoc "ESP-NOW で自律的に PING/PONG を繰り返す AtomVM entrypoint。"
  @compile {:no_warn_undefined, :espnow}
  alias AtomvmSender.{Config, Reply}

  @max_sequence 4_294_967_295

  def start do
    {:ok, radio} = :espnow.open(channel: Config.channel())
    peer = Config.peer_mac()

    try do
      :ok = :espnow.add_peer(radio, peer)
      :erlang.display({:sender, :ready, peer})
      loop(radio, peer, 1)
    after
      :espnow.close(radio)
    end
  end

  defp loop(radio, peer, sequence) do
    :erlang.display({:sender, :ping, sequence})

    case :espnow.send(radio, peer, HelloWireProtocol.encode({:ping, sequence})) do
      :ok ->
        case Reply.await(peer, sequence, Config.timeout_ms()) do
          {:ok, rssi} -> :erlang.display({:sender, :pong, sequence, peer, rssi})
          :timeout -> :erlang.display({:sender, :timeout, sequence})
        end

      error ->
        :erlang.display({:sender, :send_error, sequence, error})
    end

    Process.sleep(Config.interval_ms())
    loop(radio, peer, next_sequence(sequence))
  end

  defp next_sequence(@max_sequence), do: 0
  defp next_sequence(sequence), do: sequence + 1
end
