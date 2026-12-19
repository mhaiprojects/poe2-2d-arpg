#!/usr/bin/env bash
set -euo pipefail
# Replace this placeholder with the project's real restart command.
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
"$DIR/stop.sh"
"$DIR/start.sh"
echo "restart: placeholder - edit controls/scripts/restart.sh if needed"