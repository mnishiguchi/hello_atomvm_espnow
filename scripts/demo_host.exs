root = Path.expand("..", __DIR__)

for path <- [
      "components/wire_protocol/hello_wire_protocol.ex",
      "components/wire_protocol/hello_line_buffer.ex",
      "apps/atomvm_gateway/lib/atomvm_gateway/forwarder.ex",
      "apps/atomvm_node/lib/atomvm_node/responder.ex"
    ] do
  Code.require_file(Path.join(root, path))
end

seq = 42
ping = HelloWireProtocol.encode({:ping, seq})
IO.puts("[RPi4] #{String.trim(ping)}")
{[{{:ping, ^seq}, request}], ""} = AtomvmGateway.Forwarder.serial_frames("", ping)
IO.puts("[GW]   forwarded serial -> radio")
{:ok, response} = AtomvmNode.Responder.respond(String.trim_trailing(request, "\n"))
IO.puts("[NODE] #{String.trim(request)} -> #{String.trim(response)}")
{:serial, returning} = AtomvmGateway.Forwarder.route(:radio, response)
IO.puts("[GW]   forwarded radio -> serial")
{:ok, {:pong, ^seq}} = HelloWireProtocol.decode(String.trim_trailing(returning, "\n"))
IO.puts("[RPi4] #{String.trim(returning)}")
IO.puts("Result: OK (host simulation; no physical I/O)")
