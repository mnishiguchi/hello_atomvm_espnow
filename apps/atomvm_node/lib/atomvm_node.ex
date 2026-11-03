defmodule AtomvmNode do
  @moduledoc "ESP-NOW の PING を受け取って PONG を返す AtomVM entrypoint。"
  alias AtomvmNode.{Config, Radio, Responder}

  def start do
    :erlang.display({:node, :starting, Config.channel()})

    case initialize() do
      :ok ->
        :erlang.display({:node, :ready, Radio.mac()})
        loop()

      {:error, reason} ->
        :erlang.display({:node, :startup_failed, reason})
        stopped_loop()
    end
  end

  defp initialize do
    with :ok <- Radio.start(Config.channel()),
         :ok <- Radio.add_peer(Config.peer_mac()) do
      :ok
    end
  end

  defp loop do
    case Radio.recv() do
      {:ok, sender, bytes} ->
        case HelloWireProtocol.validate_packet(bytes) do
          :ok ->
            line = binary_part(bytes, 0, byte_size(bytes) - 1)

            case Responder.respond(line) do
              {:ok, pong} ->
                :erlang.display({:node, :ping, line})

                case Radio.send(Config.peer_mac(), pong) do
                  :ok -> :ok
                  error -> :erlang.display({:node, :send_error, error})
                end

              _ ->
                :ok
            end

          error ->
            :erlang.display({:node, :invalid_packet, sender, error})
        end

      :none ->
        Process.sleep(20)

      error ->
        :erlang.display({:node, :radio_error, error})
        Process.sleep(100)
    end

    loop()
  end

  defp stopped_loop do
    receive do
      :stop -> :ok
    after
      5_000 -> stopped_loop()
    end
  end
end
