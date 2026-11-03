Mix.install([{:circuits_uart, "~> 1.7"}])

root = Path.expand("..", __DIR__)

Code.require_file("components/wire_protocol/hello_line_buffer.ex", root)
Code.require_file("components/wire_protocol/hello_wire_protocol.ex", root)
Code.require_file("apps/nerves_host/lib/nerves_host/gateway_client.ex", root)

default_port =
  "/dev/serial/by-id/usb-Espressif_USB_JTAG_serial_debug_unit_38:44:BE:A5:04:DC-if00"

resolve_port = fn port ->
  case File.read_link(port) do
    {:ok, target} -> Path.expand(target, Path.dirname(port))
    {:error, _} -> port
  end
end

[port, sequence_text] =
  case System.argv() do
    [] -> [default_port, "42"]
    [port] -> [port, "42"]
    [port, sequence] -> [port, sequence]
    _ -> raise "使い方: elixir scripts/ping_host.exs [PORT [SEQUENCE]]"
  end

result =
  NervesHost.GatewayClient.ping_timed(
    resolve_port.(port),
    String.to_integer(sequence_text),
    5_000
  )

IO.inspect(result, label: "PING #{sequence_text}")

case result do
  {:ok, _, _} -> :ok
  _ -> System.halt(1)
end
