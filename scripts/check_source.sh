#!/bin/sh
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
for f in \
  components/esp_now/esp_now_nif.c \
  components/esp_now/elixir/hello_esp_now.ex \
  components/esp_now/elixir/hello_esp_now_native.ex \
  apps/atomvm_sender/lib/atomvm_sender.ex \
  apps/atomvm_gateway/lib/atomvm_gateway/serial.ex \
  apps/atomvm_gateway/lib/atomvm_gateway.ex \
  apps/atomvm_node/lib/atomvm_node.ex \
  scripts/link_component.sh; do
  test -s "$root/$f" || { echo "Missing $f" >&2; exit 1; }
done
printf 'Source tree checks: OK\n'
