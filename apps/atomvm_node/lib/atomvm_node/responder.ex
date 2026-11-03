defmodule AtomvmNode.Responder do
  @moduledoc """
  PING を受信したときのみ PONG を返信する純粋関数。
  """

  def respond(line) when is_binary(line) do
    case HelloWireProtocol.decode(line) do
      {:ok, {:ping, sequence}} -> {:ok, HelloWireProtocol.encode({:pong, sequence})}
      {:ok, _} -> {:error, :unexpected_message}
      error -> error
    end
  end
end
