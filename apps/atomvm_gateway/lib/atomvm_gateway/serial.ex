defmodule AtomvmGateway.Serial do
  @moduledoc "USB-Serial-JTAG の読み取りを待ち、中継プロセスに渡す。"
  @compile {:no_warn_undefined, :uart}

  def open(name), do: :uart.open(name, [])
  def close(port), do: :uart.close(port)
  def write(port, bytes), do: :uart.write(port, bytes)

  def receive_chunks(port, gateway) do
    # タイムアウト付き read は受信と待機の取り消しが競合するとデータを失いうる。
    result = :uart.read(port)
    send(gateway, {:serial_read, self(), result})

    receive do
      :read_next ->
        case result do
          {:ok, _chunk} -> :ok
          _error -> Process.sleep(100)
        end

        receive_chunks(port, gateway)
    end
  end
end
