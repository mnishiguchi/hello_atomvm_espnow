defmodule NervesHost.Application do
  @moduledoc "Nerves の起動アプリケーション。接続試行は明示的に行う。"
  use Application

  def start(_type, _args) do
    Supervisor.start_link([], strategy: :one_for_one, name: NervesHost.Supervisor)
  end
end
