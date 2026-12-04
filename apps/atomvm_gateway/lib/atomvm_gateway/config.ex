defmodule AtomvmGateway.Config do
  @moduledoc "実機ごとに最初に確認するゲートウェイ設定。"
  @channel 6
  @serial "USB_SERIAL_JTAG"
  # USB を共有するため、送信ごとの診断は比較試験のときだけ有効にする。
  @trace_requests false
  # XIAO ESP32-C5 node（STA MAC: 10:BD:A3:CC:09:60）
  @peer_mac <<0x10, 0xBD, 0xA3, 0xCC, 0x09, 0x60>>

  def channel, do: @channel
  def serial, do: @serial
  def peer_mac, do: @peer_mac

  if @trace_requests do
    def trace(event), do: :erlang.display(event)
  else
    def trace(_event), do: :ok
  end
end
