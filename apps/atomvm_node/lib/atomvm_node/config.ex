defmodule AtomvmNode.Config do
  @moduledoc "実機ごとに最初に確認するリモートノード設定。"
  @channel 6
  # sender / gateway を切り替える XIAO ESP32-C5（STA MAC: 38:44:BE:A5:04:DC）
  @peer_mac <<0x38, 0x44, 0xBE, 0xA5, 0x04, 0xDC>>

  def channel, do: @channel
  def peer_mac, do: @peer_mac
end
