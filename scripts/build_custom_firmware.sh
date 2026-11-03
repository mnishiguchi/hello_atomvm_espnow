#!/bin/sh
# Source ESP-IDF export.sh in your shell before invoking this script.
set -eu
chip="${1:-esp32c5}"
case "$chip" in esp32c5|esp32s3) ;; *) echo 'Usage: scripts/build_custom_firmware.sh [esp32c5|esp32s3]' >&2; exit 2 ;; esac
# PoC の既定値は ESP32-C5。ESP32-S3 は将来の移植確認用に残す。
: "${ATOMVM_REPO:?Set ATOMVM_REPO to a v0.7.0-beta.0 AtomVM checkout}"
command -v idf.py >/dev/null || { echo 'idf.py missing: source ESP-IDF export.sh' >&2; exit 1; }
sh "$(dirname "$0")/link_component.sh"
cd "$ATOMVM_REPO/src/platforms/esp32"
# A separate IDF build directory for each SoC avoids accidental cross-target reuse.
idf.py -B "build-hello-$chip" -DATOMVM_ELIXIR_SUPPORT=on set-target "$chip"
idf.py -B "build-hello-$chip" build
printf '\nFirmware compiled for %s; flash explicitly with idf.py -B build-hello-%s -p PORT flash\n' "$chip" "$chip"
