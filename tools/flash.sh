#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/env.sh"

echo "flashing $SKETCH -> $PORT"
arduino-cli compile --fqbn "$FQBN" --upload --port "$PORT" "$SKETCH" "$@"

echo
echo "flashed. the port may re-enumerate under a new name — tools/log.sh re-detects it."
