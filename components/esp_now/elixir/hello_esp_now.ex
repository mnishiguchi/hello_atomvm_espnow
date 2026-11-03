defmodule HelloEspNow do
  @moduledoc """
  AtomVM ESP-NOW NIF を呼ぶ薄いラッパー。ホストでは `:nif_not_loaded` を返す。

  `recv/0` は Wi-Fi callback から VM を直接呼ばず、native queue をポーリングする。
  """
  @broadcast <<255, 255, 255, 255, 255, 255>>

  def broadcast, do: @broadcast

  def start(channel) when is_integer(channel) and channel in 1..11 do
    HelloEspNow.Native.start(channel)
  end

  def start(_), do: {:error, :invalid_channel}

  def add_peer(<<_::binary-size(6)>> = mac), do: HelloEspNow.Native.add_peer(mac)
  def add_peer(_), do: {:error, :invalid_mac}

  def send(<<_::binary-size(6)>> = mac, payload)
      when is_binary(payload) and byte_size(payload) > 0 and byte_size(payload) <= 250 do
    HelloEspNow.Native.send(mac, payload)
  end

  def send(_, _), do: {:error, :invalid_packet}

  def recv, do: HelloEspNow.Native.recv()
  def mac, do: HelloEspNow.Native.mac()
end
