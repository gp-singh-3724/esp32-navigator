#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/env.sh"

# Reads the chip identity straight from the ROM bootloader. If this fails with
# "No serial data received", the board is running firmware that won't auto-reset
# into download mode: hold BOOT, tap RESET, release BOOT, then run this again.
echo "probing $PORT"
esptool --port "$PORT" chip-id
esptool --port "$PORT" flash-id
