defmodule NervesHost.GatewayClient do
  @moduledoc """RPi4 の USB Serial から PING/PONG を実行。端末ログ混入と部分受信も想定。"""

  @doc "単発 PING を送信し、対応する sequence を待つ。"
  def ping(device, sequence, timeout_ms \\ 2_000) do
    case ping_timed(device, sequence, timeout_ms) do
      {:ok, ^sequence, _elapsed_ms} -> {:ok, sequence}
      error -> error
    end
  end

  @doc "単発 PING の実測 RTT（ms）を返す。"
  def ping_timed(device, sequence, timeout_ms \\ 2_000)
      when is_binary(device) and is_integer(sequence) and sequence >= 0 and
             sequence <= 4_294_967_295 and is_integer(timeout_ms) and timeout_ms > 0 do
    {:ok, uart} = Circuits.UART.start_link()

    try do
      with :ok <- Circuits.UART.open(uart, device, speed: 115_200, active: false),
           :ok <- Circuits.UART.write(uart, HelloWireProtocol.encode({:ping, sequence})) do
        start = System.monotonic_time(:millisecond)
        read_pong(uart, sequence, start + timeout_ms, "", start)
      end
    after
      Circuits.UART.close(uart)
      GenServer.stop(uart)
    end
  end

  def ping_timed(_, _, _), do: {:error, :invalid_arguments}

  defp read_pong(uart, sequence, deadline, pending, start) do
    remaining = deadline - System.monotonic_time(:millisecond)

    if remaining <= 0 do
      {:error, :timeout}
    else
      case Circuits.UART.read(uart, remaining) do
        {:ok, chunk} when is_binary(chunk) ->
          case HelloLineBuffer.feed(pending, chunk) do
            {lines, rest} ->
              matched? =
                Enum.any?(lines, fn line ->
                  HelloWireProtocol.decode(line) == {:ok, {:pong, sequence}}
                end)

              if matched? do
                {:ok, sequence, System.monotonic_time(:millisecond) - start}
              else
                read_pong(uart, sequence, deadline, rest, start)
              end

            {:error, _} ->
              # Boot/ESP-IDF diagnostic lines can exceed the small demo frame limit.
              # Discard this batch and keep waiting for the matching PONG.
              read_pong(uart, sequence, deadline, "", start)
          end

        {:error, :timeout} -> {:error, :timeout}
        error -> error
      end
    end
  end
end
