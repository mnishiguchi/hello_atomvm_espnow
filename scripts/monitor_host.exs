Mix.install([{:circuits_uart, "~> 1.7"}])

case System.argv() do
  [port | rest] when length(rest) <= 1 ->
    resolved_port =
      case File.read_link(port) do
        {:ok, target} -> Path.expand(target, Path.dirname(port))
        {:error, _} -> port
      end

    {:ok, uart} = Circuits.UART.start_link()
    :ok = Circuits.UART.open(uart, resolved_port, speed: 115_200, active: false)

    # esptool の通常起動と同じ信号順で EN をパルスし、boot log を取り込む。
    :ok = Circuits.UART.set_dtr(uart, false)
    :ok = Circuits.UART.set_rts(uart, true)
    Process.sleep(100)
    :ok = Circuits.UART.set_dtr(uart, false)
    :ok = Circuits.UART.set_rts(uart, false)

    case rest do
      [sequence] ->
        Task.start(fn ->
          Process.sleep(2_500)
          IO.puts("\n--- PING #{sequence} を送信 ---")
          IO.inspect(Circuits.UART.write(uart, "PING #{sequence}\n"), label: "serial write")
        end)

      [] ->
        :ok
    end

    deadline = System.monotonic_time(:millisecond) + 5_000

    Stream.repeatedly(fn -> Circuits.UART.read(uart, 250) end)
    |> Enum.reduce_while(nil, fn
      {:ok, bytes}, _ ->
        IO.write(bytes)

        if System.monotonic_time(:millisecond) < deadline,
          do: {:cont, nil},
          else: {:halt, nil}

      {:error, :timeout}, _ ->
        if System.monotonic_time(:millisecond) < deadline,
          do: {:cont, nil},
          else: {:halt, nil}

      error, _ ->
        IO.inspect(error, label: "シリアルエラー")
        {:halt, nil}
    end)

  _ ->
    raise "使い方: elixir scripts/monitor_host.exs PORT [SEQUENCE]"
end
