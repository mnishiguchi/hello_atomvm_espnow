#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
for f in \
  apps/nerves_host/mix.exs \
  apps/atomvm_sender/mix.exs \
  apps/atomvm_gateway/mix.exs \
  apps/atomvm_node/mix.exs \
  components/wire_protocol/hello_wire_protocol.ex \
  components/esp_now/README.md \
  docs/roadmap.md \
  scripts/demo_host.exs \
  scripts/test_host.exs
do
  test -f "$f" || { echo "Missing: $f" >&2; exit 1; }
done
echo "Repository layout OK"
