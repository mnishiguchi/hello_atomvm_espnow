defmodule HelloEspNow.Native do
  @moduledoc """
  ESP32 custom AtomVM firmware に静的登録する NIF の名前と arity。
  初回 host compile / NIF 未搭載 firmware では明示的に失敗させる。
  """

  def start(_channel), do: {:error, :nif_not_loaded}
  def add_peer(_mac), do: {:error, :nif_not_loaded}
  def send(_mac, _payload), do: {:error, :nif_not_loaded}
  def recv, do: {:error, :nif_not_loaded}
  def mac, do: {:error, :nif_not_loaded}
end
