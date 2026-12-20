#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-/usr/bin/godot}"
cd "$ROOT/build"
"$GODOT" --headless --path . -s res://tests/run_all_tests.gd
VIEWPORT_RC=$?
"$GODOT" --headless --path . -s res://tests/test_class_select_viewport.gd
LAYOUT_RC=$?
if [ "$VIEWPORT_RC" -ne 0 ] || [ "$LAYOUT_RC" -ne 0 ]; then
	exit 1
fi
exit 0