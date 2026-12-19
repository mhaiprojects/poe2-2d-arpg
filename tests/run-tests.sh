#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-/usr/bin/godot}"
cd "$ROOT/build"
exec "$GODOT" --headless --path . -s res://tests/run_all_tests.gd