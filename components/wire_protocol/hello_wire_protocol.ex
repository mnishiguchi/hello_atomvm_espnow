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
    case parse_digits(digits, 0, false) do
      {:ok, sequence} -> {:ok, {kind, sequence}}
      _ -> {:error, :invalid_sequence}
    end
  end

  defp parse_digits(<<>>, value, true), do: {:ok, value}
  defp parse_digits(<<>>, _value, false), do: :error

  defp parse_digits(<<digit, rest::binary>>, value, _seen) when digit >= ?0 and digit <= ?9 do
    digit_value = digit - ?0

    if value > div(@max_sequence - digit_value, 10) do
      :error
    else
      parse_digits(rest, value * 10 + digit_value, true)
    end
  end

  defp parse_digits(_digits, _value, _seen), do: :error
end
