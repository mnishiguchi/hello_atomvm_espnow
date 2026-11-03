.PHONY: demo test check

demo:
	elixir scripts/demo_host.exs

test:
	elixir scripts/test_host.exs

check:
	sh scripts/check_layout.sh
	sh scripts/check_source.sh
