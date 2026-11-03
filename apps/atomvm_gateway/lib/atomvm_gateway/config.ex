defmodule AtomvmGateway.Config do
  @moduledoc "実機ごとに最初に確認するゲートウェイ設定。"
  @channel 6
  @serial "USB_SERIAL_JTAG"
  @peer_mac <<255, 255, 255, 255, 255, 255>>

  def channel, do: @channel
  def serial, do: @serial
  def peer_mac, do: @peer_mac
end
