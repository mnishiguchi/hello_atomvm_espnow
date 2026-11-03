#!/bin/sh
# Installs a symlink ONLY; never alters upstream source files.
set -eu
: "${ATOMVM_REPO:?Set ATOMVM_REPO to the v0.7.0-beta.0 source checkout}"
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
dest="$ATOMVM_REPO/src/platforms/esp32/components/hello_esp_now"
if [ ! -d "$ATOMVM_REPO/src/platforms/esp32/components" ]; then
  echo "Missing AtomVM ESP32 components directory: $ATOMVM_REPO" >&2
  exit 1
fi
if [ -e "$dest" ] && [ ! -L "$dest" ]; then
  echo "Refusing to overwrite non-symlink $dest" >&2
  exit 1
fi
ln -sfn "$root/components/esp_now" "$dest"
echo "Linked $dest -> $root/components/esp_now"
