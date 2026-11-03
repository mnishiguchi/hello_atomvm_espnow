defmodule AtomvmNode.Config do
  @moduledoc "実機ごとに最初に確認するリモートノード設定。"
  @channel 6
  @peer_mac <<255, 255, 255, 255, 255, 255>>

  def channel, do: @channel
  def peer_mac, do: @peer_mac
end
