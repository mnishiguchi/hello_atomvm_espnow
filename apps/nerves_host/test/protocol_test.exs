defmodule NervesHost.ProtocolTest do
  use ExUnit.Case

  test "the on-wire protocol can encode and decode" do
    assert HelloWireProtocol.encode({:ping, 42}) == "PING 42\n"
    assert HelloWireProtocol.decode("PONG 42") == {:ok, {:pong, 42}}
    assert HelloWireProtocol.decode("PING 4294967295") == {:ok, {:ping, 4_294_967_295}}
    assert HelloWireProtocol.decode("PING 4294967296") == {:error, :invalid_sequence}
    assert HelloWireProtocol.decode("PING -1") == {:error, :invalid_sequence}
    assert HelloWireProtocol.decode("PING ") == {:error, :invalid_sequence}
  end
end
