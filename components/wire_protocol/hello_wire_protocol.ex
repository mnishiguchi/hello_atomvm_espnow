defmodule HelloWireProtocol do
  @moduledoc "デモの ASCII プロトコル。PING/PONG の sequence は unsigned 32-bit。"
  @max_sequence 4_294_967_295
  @max_line_bytes 64

  def max_line_bytes, do: @max_line_bytes

  def encode({kind, sequence})
      when kind in [:ping, :pong] and is_integer(sequence) and
             sequence >= 0 and sequence <= @max_sequence do
    (if kind == :ping, do: "PING ", else: "PONG ") <> Integer.to_string(sequence) <> "\n"
  end

  # Native ESP-NOW packet must contain exactly one complete ASCII line.
  def validate_packet(packet) when is_binary(packet) and byte_size(packet) >= 2 and
                                   byte_size(packet) <= @max_line_bytes + 1 do
    case :binary.split(packet, "\n", [:global]) do
      [line, ""] ->
        case decode(line) do
          {:ok, _} -> :ok
          error -> error
        end
      _ -> {:error, :invalid_packet_boundary}
    end
  end
  def validate_packet(_), do: {:error, :invalid_packet_boundary}

  def decode(line) when is_binary(line) and byte_size(line) <= @max_line_bytes do
    case line do
      <<"PING ", digits::binary>> -> parse_sequence(:ping, digits)
      <<"PONG ", digits::binary>> -> parse_sequence(:pong, digits)
      _ -> {:error, :invalid_frame}
    end
  end
  def decode(_), do: {:error, :invalid_frame}

  defp parse_sequence(kind, digits) do
    case Integer.parse(digits) do
      {sequence, ""} when sequence >= 0 and sequence <= @max_sequence ->
        {:ok, {kind, sequence}}
      _ -> {:error, :invalid_sequence}
    end
  end
end
