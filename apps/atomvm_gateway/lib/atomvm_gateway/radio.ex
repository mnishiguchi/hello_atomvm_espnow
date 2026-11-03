defmodule AtomvmGateway.Radio do
  @moduledoc "共通 NIF を使う gateway 側 Radio adapter。"
  def start(channel), do: HelloEspNow.start(channel)
  def add_peer(mac), do: HelloEspNow.add_peer(mac)
  def send(mac, payload), do: HelloEspNow.send(mac, payload)
  def recv, do: HelloEspNow.recv()
  def mac, do: HelloEspNow.mac()
end
