defmodule AtomvmGateway.ForwarderTest do
  use ExUnit.Case

  test "both directions keep the bytes untouched" do
    payload = <<0, 1, 2, 255>>
    assert AtomvmGateway.Forwarder.route(:serial, payload) == {:radio, payload}
    assert AtomvmGateway.Forwarder.route(:radio, payload) == {:serial, payload}
  end
end
