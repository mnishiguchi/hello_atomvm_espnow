root = Path.expand("..", __DIR__)

for path <- [
      "components/wire_protocol/hello_wire_protocol.ex",
      "components/wire_protocol/hello_line_buffer.ex",
      "components/esp_now/elixir/hello_esp_now_native.ex",
      "components/esp_now/elixir/hello_esp_now.ex",
      "apps/atomvm_gateway/lib/atomvm_gateway/forwarder.ex",
      "apps/atomvm_gateway/lib/atomvm_gateway/radio.ex",
      "apps/atomvm_node/lib/atomvm_node/responder.ex"
    ] do
  Code.require_file(Path.join(root, path))
end

ExUnit.start()

defmodule HostIntegrationTest do
  use ExUnit.Case

  test "ping/pong passes through an opaque gateway" do
    for seq <- [0, 1, 42, 4_294_967_295] do
      ping = HelloWireProtocol.encode({:ping, seq})
      assert {:radio, ^ping} = AtomvmGateway.Forwarder.route(:serial, ping)
      assert :ok = HelloWireProtocol.validate_packet(ping)
      assert {:ok, pong} = AtomvmNode.Responder.respond(String.trim_trailing(ping, "\n"))
      assert {:serial, ^pong} = AtomvmGateway.Forwarder.route(:radio, pong)
      assert :ok = HelloWireProtocol.validate_packet(pong)
      assert HelloWireProtocol.decode(String.trim_trailing(pong, "\n")) == {:ok, {:pong, seq}}
    end
  end

  test "serial stream chunks are reconstructed into lines" do
    {[], pending} = HelloLineBuffer.feed("", "PI")
    {["PING 7", "PING 8"], "PO"} = HelloLineBuffer.feed(pending, "NG 7\nPING 8\nPO")
    {["PONG 7"], ""} = HelloLineBuffer.feed("PO", "NG 7\n")
  end

  test "strict radio packet framing" do
    assert :ok = HelloWireProtocol.validate_packet("PING 7\n")
    assert {:error, :invalid_packet_boundary} = HelloWireProtocol.validate_packet("PING 7")

    assert {:error, :invalid_packet_boundary} =
             HelloWireProtocol.validate_packet("PING 7\nPING 8\n")

    assert {:error, :invalid_frame} = HelloWireProtocol.validate_packet("LOG 7\n")
    assert {:error, :invalid_sequence} = HelloWireProtocol.validate_packet("PING -1\n")
  end

  test "rejects oversized input and malformed messages" do
    assert HelloLineBuffer.feed("", String.duplicate("x", 65)) == {:error, :frame_too_large}
    assert HelloWireProtocol.decode("PING abc") == {:error, :invalid_sequence}
    assert HelloWireProtocol.decode("PING 4294967296") == {:error, :invalid_sequence}
    assert HelloWireProtocol.decode("PING 1 extra") == {:error, :invalid_sequence}
    assert HelloWireProtocol.decode("OTHER 1") == {:error, :invalid_frame}
  end

  test "host does not pretend native radio is loaded" do
    assert HelloEspNow.start(6) == {:error, :nif_not_loaded}
    assert HelloEspNow.start(0) == {:error, :invalid_channel}
    assert HelloEspNow.send(HelloEspNow.broadcast(), "PING 1\n") == {:error, :nif_not_loaded}
    assert HelloEspNow.send(<<0>>, "PING 1\n") == {:error, :invalid_packet}
    assert HelloEspNow.mac() == {:error, :nif_not_loaded}
  end
end
