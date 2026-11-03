defmodule AtomvmSender.ReplyTest do
  use ExUnit.Case

  test "期待するsequenceのPONGを受理する" do
    assert AtomvmSender.Reply.classify("PONG 8\n", 8) == :match
  end

  test "異なるsequenceとPINGを拒否する" do
    assert AtomvmSender.Reply.classify("PONG 9\n", 8) ==
             {:error, {:unexpected_sequence, 9}}

    assert AtomvmSender.Reply.classify("PING 8\n", 8) == {:error, :unexpected_message}
  end

  test "不正なパケット境界を拒否する" do
    assert AtomvmSender.Reply.classify("PONG 8", 8) ==
             {:error, :invalid_packet_boundary}
  end
end
