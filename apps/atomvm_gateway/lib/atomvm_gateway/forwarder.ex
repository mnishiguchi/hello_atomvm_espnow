defmodule AtomvmGateway.Forwarder do
  @moduledoc """
  受信したバイト列を一切解釈せず反対側に転送するコアロジック。
  Native driver を追加するときはこの関数に接続する。
  """

  def route(:serial, payload) when is_binary(payload), do: {:radio, payload}
  def route(:radio, payload) when is_binary(payload), do: {:serial, payload}
  def route(_, _), do: {:error, :invalid_source_or_payload}
end
