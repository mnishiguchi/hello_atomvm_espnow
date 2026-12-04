defmodule HelloLineBuffer do
  @moduledoc """
  UART の分割受信・連続受信を 1 行単位で扱うための純粋関数。

  `feed/2` は `{lines, remaining}` またはエラーを返す。
  改行は `lines` に含めない。
  """

  @max_line_bytes 64

  def feed(pending, chunk) when is_binary(pending) and is_binary(chunk) do
    parts = :binary.split(pending <> chunk, "\n", [:global])
    reversed = Enum.reverse(parts)
    [remaining | reversed_lines] = reversed
    lines = Enum.reverse(reversed_lines)

    if byte_size(remaining) > @max_line_bytes or
         Enum.any?(lines, fn line -> byte_size(line) > @max_line_bytes end) do
      {:error, :frame_too_large}
    else
      {lines, remaining}
    end
  end

  @doc "上限を超えた行だけを次の改行まで読み飛ばす。"
  def feed_skipping_oversized(:discarding, chunk) do
    case :binary.split(chunk, "\n") do
      [_partial] -> {[], :discarding}
      [_discarded, rest] -> feed_skipping_oversized("", rest)
    end
  end

  def feed_skipping_oversized(pending, chunk) when is_binary(pending) and is_binary(chunk) do
    [remaining | reversed_lines] =
      pending
      |> Kernel.<>(chunk)
      |> :binary.split("\n", [:global])
      |> Enum.reverse()

    lines = reversed_lines |> Enum.filter(&(byte_size(&1) <= @max_line_bytes)) |> Enum.reverse()
    {lines, if(byte_size(remaining) <= @max_line_bytes, do: remaining, else: :discarding)}
  end
end
