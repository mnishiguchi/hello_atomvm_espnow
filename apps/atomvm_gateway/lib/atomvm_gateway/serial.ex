defmodule AtomvmGateway.Serial do
  @moduledoc "USB-Serial-JTAG を開き、タイムアウト付き read/write を提供。"

  def open(name), do: :uart.open(name, [])
  def read(port, timeout_ms), do: :uart.read(port, timeout_ms)
  def write(port, bytes), do: :uart.write(port, bytes)
end
