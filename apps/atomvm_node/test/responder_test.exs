defmodule AtomvmNode.ResponderTest do
  use ExUnit.Case

  test "ping is answered with the same sequence" do
    assert AtomvmNode.Responder.respond("PING 8") == {:ok, "PONG 8\n"}
  end

  test "not all commands receive a response" do
    assert AtomvmNode.Responder.respond("PONG 8") == {:error, :unexpected_message}
  end
end
