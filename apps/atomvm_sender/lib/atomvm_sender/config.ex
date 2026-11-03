defmodule AtomvmSender.Config do
  @moduledoc "Experiment 1で自律PINGを送るsenderの設定。"

  @channel 6
  # 両実験で共用する XIAO ESP32-C5 node（STA MAC: 10:BD:A3:CC:09:60）
  @peer_mac <<0x10, 0xBD, 0xA3, 0xCC, 0x09, 0x60>>
  @interval_ms 1_000
  @timeout_ms 1_000

  def channel, do: @channel
  def peer_mac, do: @peer_mac
  def interval_ms, do: @interval_ms
  def timeout_ms, do: @timeout_ms
end
