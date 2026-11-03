defmodule NervesHost.ProtocolTest do
  use ExUnit.Case

  test "the on-wire protocol can encode and decode" do
    assert HelloWireProtocol.encode({:ping, 42}) == "PING 42\n"
    assert HelloWireProtocol.decode("PONG 42") == {:ok, {:pong, 42}}
  end
end
