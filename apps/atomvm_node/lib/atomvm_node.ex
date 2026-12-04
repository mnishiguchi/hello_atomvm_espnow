defmodule AtomvmNode do
  @moduledoc "ESP-NOW の PING を受け取って PONG を返す AtomVM entrypoint。"
  @compile {:no_warn_undefined, :espnow}
  alias AtomvmNode.{Config, Responder}

  def start do
    {:ok, radio} = :espnow.open(channel: Config.channel())
    peer = Config.peer_mac()

    try do
      :ok = :espnow.add_peer(radio, peer)
      :erlang.display({:node, :ready, peer})
      loop(radio, peer)
    after
      :espnow.close(radio)
    end
  end

  defp loop(radio, peer) do
    receive do
      {:espnow, :rx, ^peer, bytes, %{rssi: rssi}} ->
        respond(radio, peer, bytes, rssi)

      {:espnow, :rx, _other, _packet, _meta} ->
        :ok
    end

    loop(radio, peer)
  end

  defp respond(radio, peer, bytes, rssi) do
    with :ok <- HelloWireProtocol.validate_packet(bytes),
         line <- binary_part(bytes, 0, byte_size(bytes) - 1),
         {:ok, pong} <- Responder.respond(line) do
      :erlang.display({:node, :ping, line, rssi})

      case :espnow.send(radio, peer, pong) do
        :ok -> :ok
        error -> :erlang.display({:node, :send_error, error})
      end
    else
      error -> :erlang.display({:node, :invalid_packet, error})
    end
  end
end
