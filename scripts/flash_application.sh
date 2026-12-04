#!/bin/sh
# AtomVM packbeam アプリを書き込む。公式 ESP-NOW 対応 firmware が前提。
set -eu
role="${1:-}"
port="${2:-}"
case "$role" in
  sender) app=atomvm_sender ;;
  gateway) app=atomvm_gateway ;;
  node) app=atomvm_node ;;
  *) echo '使い方: scripts/flash_application.sh sender|gateway|node /dev/ttyACM0' >&2; exit 2 ;;
esac
if [ -z "$port" ]; then echo 'ポートを指定してください: /dev/ttyACM0 など' >&2; exit 2; fi
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root/apps/$app"
mix deps.get
mix atomvm.packbeam
mix atomvm.esp32.flash --port "$port"
