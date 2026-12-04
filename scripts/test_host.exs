root = Path.expand("..", __DIR__)

for path <- [
      "components/wire_protocol/hello_wire_protocol.ex",
      "components/wire_protocol/hello_line_buffer.ex",
      "apps/atomvm_gateway/lib/atomvm_gateway/forwarder.ex",
      "apps/atomvm_node/lib/atomvm_node/responder.ex",
      "apps/atomvm_sender/lib/atomvm_sender/reply.ex"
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

  test "gateway forwards valid frames around malformed and oversized serial input" do
    first_chunk = "PING 1\nLOG\nPING 4294967296\n" <> String.duplicate("x", 65)

    assert {[{{:ping, 1}, "PING 1\n"}], :discarding} =
             AtomvmGateway.Forwarder.serial_frames("", first_chunk)

    assert {[], "PI"} = AtomvmGateway.Forwarder.serial_frames(:discarding, "PING 2\nPI")

    assert {[{{:ping, 3}, "PING 03\n"}, {{:pong, 4}, "PONG 4\n"}], ""} =
             AtomvmGateway.Forwarder.serial_frames("PI", "NG 03\nPONG 4\n")
  end

  test "strict radio packet framing" do
    assert :ok = HelloWireProtocol.validate_packet("PING 7\n")
    assert {:error, :invalid_packet_boundary} = HelloWireProtocol.validate_packet("PING 7")

    assert {:error, :invalid_packet_boundary} =
             HelloWireProtocol.validate_packet("PING 7\nPING 8\n")

    assert {:error, :invalid_frame} = HelloWireProtocol.validate_packet("LOG 7\n")
    assert {:error, :invalid_sequence} = HelloWireProtocol.validate_packet("PING -1\n")
  end

  test "an oversized diagnostic line does not hide complete replies in the same chunk" do
    log = String.duplicate("x", 65)

    assert HelloLineBuffer.feed_skipping_oversized("", "PONG 1\n" <> log <> "\nPONG 2\n") ==
             {["PONG 1", "PONG 2"], ""}
  end

  test "an oversized line is discarded through its newline across reads" do
    assert {[], pending} = HelloLineBuffer.feed_skipping_oversized("", String.duplicate("x", 64))
    assert {[], :discarding} = HelloLineBuffer.feed_skipping_oversized(pending, "x")
    assert {[], :discarding} = HelloLineBuffer.feed_skipping_oversized(:discarding, "PONG 1")
    assert {[], "PO"} = HelloLineBuffer.feed_skipping_oversized(:discarding, "\nPO")
    assert {["PONG 2"], ""} = HelloLineBuffer.feed_skipping_oversized("PO", "NG 2\n")
  end

  test "rejects oversized input and malformed messages" do
    assert HelloLineBuffer.feed("", String.duplicate("x", 65)) == {:error, :frame_too_large}
    assert HelloWireProtocol.decode("PING abc") == {:error, :invalid_sequence}
    assert HelloWireProtocol.decode("PING 4294967296") == {:error, :invalid_sequence}
    assert HelloWireProtocol.decode("PING 1 extra") == {:error, :invalid_sequence}
    assert HelloWireProtocol.decode("OTHER 1") == {:error, :invalid_frame}
  end

  test "sender rejects unrelated protocol messages" do
    assert AtomvmSender.Reply.classify("PONG 1\n", 1) == :match
    assert AtomvmSender.Reply.classify("PONG 2\n", 1) == {:error, {:unexpected_sequence, 2}}
    assert AtomvmSender.Reply.classify("PING 1\n", 1) == {:error, :unexpected_message}
  end

  test "ESP-NOW mailbox ignores other peers and stale or malformed replies" do
    peer = <<1, 2, 3, 4, 5, 6>>
    other = <<6, 5, 4, 3, 2, 1>>
    send(self(), {:espnow, :rx, other, "PONG 7\n", %{rssi: -10}})
    send(self(), {:espnow, :rx, peer, "PONG 6\n", %{rssi: -20}})
    send(self(), {:espnow, :rx, peer, "PONG 7", %{rssi: -30}})
    send(self(), {:espnow, :rx, peer, "PONG 7\n", %{rssi: -42}})
    assert AtomvmSender.Reply.await(peer, 7, 1000) == {:ok, -42}
  end

  test "unrelated frames do not prevent a reply timeout" do
    peer = <<1, 2, 3, 4, 5, 6>>
    other = <<6, 5, 4, 3, 2, 1>>
    parent = self()
    flood = spawn(fn ->
      for _ <- 1..100 do
        send(parent, {:espnow, :rx, other, "PONG 7\n", %{rssi: -10}})
        Process.sleep(2)
      end
    end)

    try do
      assert AtomvmSender.Reply.await(peer, 7, 30) == :timeout
    after
      Process.exit(flood, :kill)
    end
  end

end
