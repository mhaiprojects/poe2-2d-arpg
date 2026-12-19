#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-/usr/bin/godot}"
exec "$GODOT" --path "$ROOT/build" "$@"