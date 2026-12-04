defmodule AtomvmGateway.Forwarder do
  @moduledoc """
  USB の受信データを行に復元し、正常なフレームを元のバイト列で中継する。
  """

  def serial_frames(pending, chunk) do
    {lines, remaining} = HelloLineBuffer.feed_skipping_oversized(pending, chunk)

    frames =
      for line <- lines, {:ok, message} <- [HelloWireProtocol.decode(line)] do
        {message, line <> "\n"}
      end

    {frames, remaining}
  end

  def route(:serial, payload) when is_binary(payload), do: {:radio, payload}
  def route(:radio, payload) when is_binary(payload), do: {:serial, payload}
  def route(_, _), do: {:error, :invalid_source_or_payload}
end
