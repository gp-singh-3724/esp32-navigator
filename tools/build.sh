#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/env.sh"

echo "building $SKETCH"
echo "  fqbn: $FQBN"
arduino-cli compile --fqbn "$FQBN" "$SKETCH" "$@"
