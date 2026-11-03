defmodule NervesHost.GatewayClient do
  @moduledoc "RPi4 の USB Serial から PING/PONG を実行。端末ログ混入と部分受信も想定。"

  @doc "単発 PING を送信し、対応する sequence を待つ。"
  def ping(device, sequence, timeout_ms \\ 2_000) do
    case ping_timed(device, sequence, timeout_ms) do
      {:ok, ^sequence, _elapsed_ms} -> {:ok, sequence}
      error -> error
    end
  end

  @doc "単発 PING の実測 RTT（ms）を返す。"
  def ping_timed(device, sequence, timeout_ms \\ 2_000)

  def ping_timed(device, sequence, timeout_ms)
      when is_binary(device) and is_integer(sequence) and sequence >= 0 and
             sequence <= 4_294_967_295 and is_integer(timeout_ms) and timeout_ms > 0 do
    with {:ok, uart} <- open_uart(device) do
      try do
        ping_timed_uart(uart, sequence, timeout_ms)
      after
        close_uart(uart)
      end
    end
  end

  def ping_timed(_, _, _), do: {:error, :invalid_arguments}

  @doc "複数回試験で再利用するUART接続を開く。"
  def open_uart(device) when is_binary(device) do
    with {:ok, uart} <- Circuits.UART.start_link() do
      Process.unlink(uart)

      open_result =
        try do
          Circuits.UART.open(uart, device, speed: 115_200, active: false)
        catch
          :exit, reason -> {:error, reason}
        end

      case open_result do
        :ok ->
          {:ok, uart}

        error ->
          if Process.alive?(uart), do: GenServer.stop(uart)
          error
      end
    end
  end

  def open_uart(_), do: {:error, :invalid_arguments}

  @doc "UART接続を閉じる。"
  def close_uart(uart) when is_pid(uart) do
    Process.unlink(uart)

    result =
      try do
        Circuits.UART.close(uart)
      catch
        :exit, _reason -> :ok
      end

    if Process.alive?(uart), do: GenServer.stop(uart)
    result
  end

  @doc "開いたUART接続からPINGを送り、実測RTT（ms）を返す。"
  def ping_timed_uart(uart, sequence, timeout_ms \\ 2_000)

  def ping_timed_uart(uart, sequence, timeout_ms)
      when is_pid(uart) and is_integer(sequence) and sequence >= 0 and
             sequence <= 4_294_967_295 and is_integer(timeout_ms) and timeout_ms > 0 do
    with :ok <- Circuits.UART.write(uart, HelloWireProtocol.encode({:ping, sequence})) do
      start = System.monotonic_time(:millisecond)
      read_pong(uart, sequence, start + timeout_ms, "", start)
    end
  end

  def ping_timed_uart(_, _, _), do: {:error, :invalid_arguments}

  defp read_pong(uart, sequence, deadline, pending, start) do
    remaining = deadline - System.monotonic_time(:millisecond)

    if remaining <= 0 do
      {:error, :timeout}
    else
      case Circuits.UART.read(uart, remaining) do
        {:ok, chunk} when is_binary(chunk) ->
          case HelloLineBuffer.feed(pending, chunk) do
            {:error, _} ->
              # 起動ログやESP-IDF診断行はデモ用フレーム上限を超えることがある。
              # このバッチを破棄し、対応するPONGを引き続き待つ。
              read_pong(uart, sequence, deadline, "", start)

            {lines, rest} when is_list(lines) and is_binary(rest) ->
              matched? =
                Enum.any?(lines, fn line ->
                  HelloWireProtocol.decode(line) == {:ok, {:pong, sequence}}
                end)

              if matched? do
                {:ok, sequence, System.monotonic_time(:millisecond) - start}
              else
                read_pong(uart, sequence, deadline, rest, start)
              end
          end

        {:error, :timeout} ->
          {:error, :timeout}

        error ->
          error
      end
    end
  end
end
