.PHONY: demo test test-sender check ping-host ping-many-host

demo:
	elixir scripts/demo_host.exs

test:
	elixir scripts/test_host.exs

test-sender:
	cd apps/atomvm_sender && mix test

check:
	sh scripts/check_layout.sh
	sh scripts/check_source.sh

ping-host:
	elixir scripts/ping_host.exs

ping-many-host:
	elixir scripts/ping_many_host.exs
