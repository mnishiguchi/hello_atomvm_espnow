defmodule NervesHost.Demo do
  @moduledoc "Nerves IEx から呼ぶためのデモと回数指定テスト。"

  def ping(sequence \\ 42) do
    NervesHost.GatewayClient.ping(device(), sequence)
  end

  def ping_timed(sequence \\ 42) do
    NervesHost.GatewayClient.ping_timed(device(), sequence)
  end

  @doc "PING の初回成功数と最終成功数を集計する。再送回数は 0〜3。"
  def ping_many(count \\ 10, interval_ms \\ 100, retries \\ 0)
      when is_integer(count) and count > 0 and count <= 1_000 and
             is_integer(interval_ms) and interval_ms >= 0 and retries in 0..3 do
    {:ok, uart} = NervesHost.GatewayClient.open_uart(device())

    results =
      try do
        for seq <- 1..count do
          start = System.monotonic_time(:millisecond)
          {result, attempts} = ping_with_retries(uart, seq, retries, 1)
          elapsed = System.monotonic_time(:millisecond) - start
          IO.inspect(result, label: "PING #{seq} (試行 #{attempts})")
          Process.sleep(interval_ms)
          {result, attempts, elapsed}
        end
      after
        NervesHost.GatewayClient.close_uart(uart)
      end

    latencies = for {{:ok, _, ms}, _, _} <- results, do: ms
    elapsed_times = for {{:ok, _, _}, _, elapsed} <- results, do: elapsed
    successes = length(latencies)

    %{
      sent: count,
      received: successes,
      first_attempt_received: Enum.count(results, &match?({{:ok, _, _}, 1, _}, &1)),
      retransmissions: Enum.sum(for {_, attempts, _} <- results, do: attempts - 1),
      failed: count - successes,
      min_ms: if(successes > 0, do: Enum.min(latencies), else: nil),
      max_ms: if(successes > 0, do: Enum.max(latencies), else: nil),
      avg_ms: if(successes > 0, do: Enum.sum(latencies) / successes, else: nil),
      avg_elapsed_ms: if(successes > 0, do: Enum.sum(elapsed_times) / successes, else: nil)
    }
  end

  def devices, do: Circuits.UART.enumerate()

  defp ping_with_retries(uart, sequence, retries, attempt) do
    case NervesHost.GatewayClient.ping_timed_uart(uart, sequence) do
      {:error, :timeout} when retries > 0 ->
        ping_with_retries(uart, sequence, retries - 1, attempt + 1)

      result ->
        {result, attempt}
    end
  end

  defp device do
    Application.fetch_env!(:nerves_host, :gateway_serial_port)
  end
end
