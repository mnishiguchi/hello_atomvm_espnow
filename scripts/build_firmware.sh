#!/bin/sh
# ESP-IDF の export.sh を読み込んでから実行する。
set -eu
chip="${1:-esp32c5}"
case "$chip" in esp32c5|esp32s3) ;; *) echo 'Usage: scripts/build_firmware.sh [esp32c5|esp32s3]' >&2; exit 2 ;; esac
: "${ATOMVM_REPO:?Set ATOMVM_REPO to the documented AtomVM checkout}"
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
ATOMVM_REPO=$(CDPATH='' cd -- "$ATOMVM_REPO" && pwd)
revision=dd3d0ea930a25462e34b730a0ec7cc9b16092391
if [ "$(git -C "$ATOMVM_REPO" rev-parse HEAD)" != "$revision" ]; then
  echo "Expected AtomVM checkout $revision; see docs/development.md" >&2
  exit 1
fi
command -v idf.py >/dev/null || { echo 'Source ESP-IDF export.sh first' >&2; exit 1; }
boot_avm="$ATOMVM_REPO/build/libs/esp32boot/elixir_esp32boot.avm"
if [ ! -f "$boot_avm" ]; then
  echo 'Build elixir_esp32boot first; see docs/development.md' >&2
  exit 1
fi
cd "$ATOMVM_REPO/src/platforms/esp32"
if [ -e components/hello_esp_now ] || [ -L components/hello_esp_now ]; then
  echo 'Remove the old hello_esp_now component (prefer a fresh checkout)' >&2
  exit 1
fi
# upstream defaults は CMake が生成する。追加設定は別ファイルとして渡す。
build="build-espnow-$chip"
config="$PWD/sdkconfig.espnow-$chip"
preview=""
[ "$chip" != esp32c5 ] || preview="--preview"
# shellcheck disable=SC2086
IDF_TARGET="$chip" idf.py $preview -B "$build" -D "SDKCONFIG=$config" \
  -D "SDKCONFIG_DEFAULTS=sdkconfig.defaults;$root/firmware/sdkconfig.espnow" \
  -D ATOMVM_ELIXIR_SUPPORT=on build
# 既存 sdkconfig が defaults を上書きした場合は成功扱いにしない。
grep -qx 'CONFIG_AVM_ENABLE_ESPNOW=y' "$config" || {
  echo "ESP-NOW is disabled; enable it in menuconfig or remove $config and rebuild" >&2
  exit 1
}
printf '\nFirmware ready: %s/%s\n' "$PWD" "$build"
printf 'Flash explicitly: idf.py %s -B %s -p PORT flash\n' "$preview" "$build"
