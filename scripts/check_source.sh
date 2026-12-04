#!/bin/sh
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
for f in \
  firmware/sdkconfig.espnow \
  apps/atomvm_sender/lib/atomvm_sender.ex \
  apps/atomvm_gateway/lib/atomvm_gateway/serial.ex \
  apps/atomvm_gateway/lib/atomvm_gateway.ex \
  apps/atomvm_node/lib/atomvm_node.ex \
  scripts/build_firmware.sh; do
  test -s "$root/$f" || { echo "Missing $f" >&2; exit 1; }
done
test ! -e "$root/components/esp_now"
grep -qx 'CONFIG_AVM_ENABLE_ESPNOW=y' "$root/firmware/sdkconfig.espnow"
for role in sender gateway node; do
  entry="$root/apps/atomvm_$role/lib/atomvm_$role.ex"
  grep -q ':espnow.open(' "$entry"
  grep -q ':espnow.add_peer(' "$entry"
  grep -q ':espnow.send(' "$entry"
  if [ "$role" = sender ]; then
    grep -q ':espnow, :rx' "$root/apps/atomvm_sender/lib/atomvm_sender/reply.ex"
  else
    grep -q ':espnow, :rx' "$entry"
  fi
done
printf 'Source tree checks: OK\n'
