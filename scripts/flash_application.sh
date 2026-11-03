#!/bin/sh
# Flashes an AtomVM packbeam app. Custom AtomVM + NIF firmware is a prerequisite.
set -eu
role="${1:-}"
port="${2:-}"
case "$role" in gateway) app=atomvm_gateway ;; node) app=atomvm_node ;; *) echo 'Usage: scripts/flash_application.sh gateway|node /dev/ttyACM0' >&2; exit 2 ;; esac
if [ -z "$port" ]; then echo 'Port required: /dev/ttyACM0 or equivalent' >&2; exit 2; fi
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root/apps/$app"
mix deps.get
mix atomvm.packbeam
mix atomvm.esp32.flash --port "$port"
