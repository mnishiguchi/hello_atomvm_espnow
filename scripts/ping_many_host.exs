Mix.install([{:circuits_uart, "~> 1.7"}])

root = Path.expand("..", __DIR__)

Code.require_file("components/wire_protocol/hello_line_buffer.ex", root)
Code.require_file("components/wire_protocol/hello_wire_protocol.ex", root)
Code.require_file("apps/nerves_host/lib/nerves_host/gateway_client.ex", root)
Code.require_file("apps/nerves_host/lib/nerves_host/demo.ex", root)

default_port =
  "/dev/serial/by-id/usb-Espressif_USB_JTAG_serial_debug_unit_38:44:BE:A5:04:DC-if00"

{port, count, retries} =
  case System.argv() do
    [] -> {default_port, 100, 0}
    [port] -> {port, 100, 0}
    [port, count] -> {port, String.to_integer(count), 0}
    [port, count, retries] -> {port, String.to_integer(count), String.to_integer(retries)}
    _ -> raise "使い方: elixir scripts/ping_many_host.exs [PORT [COUNT [RETRIES]]]"
  end

resolved_port =
  case File.read_link(port) do
    {:ok, target} -> Path.expand(target, Path.dirname(port))
    {:error, _} -> port
  end

Application.put_env(:nerves_host, :gateway_serial_port, resolved_port)
summary = NervesHost.Demo.ping_many(count, 50, retries)
IO.inspect(summary, label: "集計")

if summary.received != count do
  System.halt(1)
end
