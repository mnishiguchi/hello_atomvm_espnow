defmodule NervesHost.Demo do
  @moduledoc "Nerves IEx から呼ぶためのデモと回数指定テスト。"

  def ping(sequence \\ 42) do
    NervesHost.GatewayClient.ping(device(), sequence)
  end

  def ping_timed(sequence \\ 42) do
    NervesHost.GatewayClient.ping_timed(device(), sequence)
  end

  @doc "指定回数の PING を順に送信。RTT と timeout 件数を集計。"
  def ping_many(count \\ 10, interval_ms \\ 100)
      when is_integer(count) and count > 0 and count <= 1_000 and
             is_integer(interval_ms) and interval_ms >= 0 do
    {:ok, uart} = NervesHost.GatewayClient.open_uart(device())

    results =
      try do
        for seq <- 1..count do
          result = NervesHost.GatewayClient.ping_timed_uart(uart, seq)
          IO.inspect(result, label: "PING #{seq}")
          Process.sleep(interval_ms)
          result
        end
      after
        NervesHost.GatewayClient.close_uart(uart)
      end

    latencies = for {:ok, _, ms} <- results, do: ms
    successes = length(latencies)

    %{
      sent: count,
      received: successes,
      failed: count - successes,
      min_ms: if(successes > 0, do: Enum.min(latencies), else: nil),
      max_ms: if(successes > 0, do: Enum.max(latencies), else: nil),
      avg_ms: if(successes > 0, do: Enum.sum(latencies) / successes, else: nil)
    }
  end

  def devices, do: Circuits.UART.enumerate()

  defp device do
    Application.fetch_env!(:nerves_host, :gateway_serial_port)
  end
end
