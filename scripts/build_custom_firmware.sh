#!/bin/sh
# 実行前にESP-IDFのexport.shを現在のshellへ読み込む。
set -eu
chip="${1:-esp32c5}"
case "$chip" in esp32c5|esp32s3) ;; *) echo '使い方: scripts/build_custom_firmware.sh [esp32c5|esp32s3]' >&2; exit 2 ;; esac
# PoC の既定値は ESP32-C5。ESP32-S3 は将来の移植確認用に残す。
preview=""
if [ "$chip" = esp32c5 ]; then
  # ESP-IDF 5.5 では ESP32-C5 が preview target のため明示が必要。
  preview="--preview"
fi
: "${ATOMVM_REPO:?Set ATOMVM_REPO to a v0.7.0-beta.0 AtomVM checkout}"
command -v idf.py >/dev/null || { echo 'idf.pyが見つかりません。ESP-IDFのexport.shを読み込んでください' >&2; exit 1; }
boot_avm="$ATOMVM_REPO/build/libs/esp32boot/elixir_esp32boot.avm"
if [ ! -f "$boot_avm" ]; then
  echo "$boot_avmが見つかりません" >&2
  echo "先にAtomVMのgeneric_unix targetをビルドしてください: cmake -S \"$ATOMVM_REPO\" -B \"$ATOMVM_REPO/build\" && cmake --build \"$ATOMVM_REPO/build\" --target elixir_esp32boot" >&2
  exit 1
fi
sh "$(dirname "$0")/link_component.sh"
cd "$ATOMVM_REPO/src/platforms/esp32"
# SoCごとにIDF build directoryを分け、別targetの成果物を誤って再利用しない。
# shellcheck disable=SC2086 # preview が空の場合は引数を渡さない。
idf.py $preview -B "build-hello-$chip" -DATOMVM_ELIXIR_SUPPORT=on set-target "$chip"
# shellcheck disable=SC2086
idf.py $preview -B "build-hello-$chip" build
printf '\n%s用firmwareをビルドしました。書き込みは明示的に実行してください: idf.py -B build-hello-%s -p PORT flash\n' "$chip" "$chip"
