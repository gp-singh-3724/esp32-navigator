#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/env.sh"

echo "serial monitor on $PORT @ $BAUD  (ctrl-c to quit)"
arduino-cli monitor -p "$PORT" -c baudrate="$BAUD"
