#!/usr/bin/env bash
# Shared build config. Sourced by build.sh / flash.sh / log.sh.

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SKETCH="${SKETCH:-$REPO/firmware/m0_hello}"

# Board options. Conservative until the chip is confirmed with `tools/chipid.sh`:
#   FlashSize/PartitionScheme  -> bump to 16M / app3M_fat9M_16MB on an N16R8
#   PSRAM=opi                  -> only on a board that actually has octal PSRAM;
#                                 setting it on a board without it boot-loops.
#   USBMode=hwcdc + CDCOnBoot=cdc -> Serial goes out the native USB port, and the
#                                 ROM bootloader keeps the port alive on a crash.
CHIP="${CHIP:-esp32s3}"
FQBN="${FQBN:-esp32:esp32:$CHIP:USBMode=hwcdc,CDCOnBoot=cdc,FlashSize=4M,PartitionScheme=default,PSRAM=disabled,DebugLevel=info}"

BAUD="${BAUD:-115200}"

# The port name changes when the USB stack in the firmware changes, so find it
# fresh every run instead of hardcoding it.
find_port() {
  local p
  for p in /dev/cu.usbmodem* /dev/cu.wchusbserial* /dev/cu.SLAB_USBtoUART* /dev/cu.usbserial*; do
    [ -e "$p" ] && { echo "$p"; return 0; }
  done
  return 0
}
PORT="${PORT:-$(find_port)}"

if [ -z "$PORT" ]; then
  echo "No ESP32 serial port found. Is the board plugged in with a data cable?" >&2
  exit 1
fi
