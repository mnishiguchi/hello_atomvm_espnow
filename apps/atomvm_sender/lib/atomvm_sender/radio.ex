defmodule AtomvmSender.Radio do
  @moduledoc "共通NIFを使うsender側Radio adapter。"

  def start(channel), do: HelloEspNow.start(channel)
  def add_peer(mac), do: HelloEspNow.add_peer(mac)
  def send(mac, payload), do: HelloEspNow.send(mac, payload)
  def recv, do: HelloEspNow.recv()
  def mac, do: HelloEspNow.mac()
end
