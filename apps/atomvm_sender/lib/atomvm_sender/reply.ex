defmodule AtomvmSender.Reply do
  @moduledoc "senderが受け取ったESP-NOWパケットを期待するPONGと照合する。"

  def classify(packet, expected_sequence)
      when is_binary(packet) and is_integer(expected_sequence) do
    with :ok <- HelloWireProtocol.validate_packet(packet),
         line <- binary_part(packet, 0, byte_size(packet) - 1),
         {:ok, message} <- HelloWireProtocol.decode(line) do
      classify_message(message, expected_sequence)
    end
  end

  def classify(_, _), do: {:error, :invalid_packet}

  defp classify_message({:pong, sequence}, sequence), do: :match

  defp classify_message({:pong, sequence}, _expected),
    do: {:error, {:unexpected_sequence, sequence}}

  defp classify_message(_, _expected), do: {:error, :unexpected_message}
end
