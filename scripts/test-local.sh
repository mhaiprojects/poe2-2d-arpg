#!/usr/bin/env bash
# One-command local test + preview for poe2-2d-arpg.
#   ./scripts/test-local.sh              run the headless test suite, then serve docs/ (the web build) and print the URL
#   ./scripts/test-local.sh --no-tests   skip the tests and just serve the web build
#   ./scripts/test-local.sh --tests-only run the tests and exit (no server)
#   ./scripts/test-local.sh --desktop    run the tests, then launch the native Godot window (scripts/play.sh)
#   PORT=9000 ./scripts/test-local.sh    use a different port (default 8877)
# Press Ctrl+C to stop the preview server; the script exits cleanly and leaves nothing running.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PORT="${PORT:-8877}"
HOST="${HOST:-127.0.0.1}"
MODE="serve"
RUN_TESTS=1

for arg in "$@"; do
	case "$arg" in
		--no-tests) RUN_TESTS=0 ;;
		--tests-only) MODE="tests-only" ;;
		--desktop) MODE="desktop" ;;
		-h|--help) sed -n '2,8p' "$0"; exit 0 ;;
		*) echo "test-local: unknown option '$arg' (see --help)"; exit 2 ;;
	esac
done

SERVER_PID=""
cleanup() {
	if [ -n "$SERVER_PID" ] && kill -0 "$SERVER_PID" 2>/dev/null; then
		kill "$SERVER_PID" 2>/dev/null
		wait "$SERVER_PID" 2>/dev/null
	fi
	echo
	echo "Preview server stopped."
}
on_signal() { exit 0; }

if [ "$RUN_TESTS" -eq 1 ]; then
	echo "== poe2-2d-arpg: running ./tests/run-tests.sh =="
	"$ROOT/tests/run-tests.sh" 2>&1 | grep -E "^(SUITE|TOTAL)|FAIL|SCRIPT ERROR" || true
	TEST_RC=${PIPESTATUS[0]}
	if [ "$TEST_RC" -ne 0 ]; then
		echo "Tests FAILED (exit $TEST_RC). See full output with: ./tests/run-tests.sh"
		exit "$TEST_RC"
	fi
	echo "Tests OK."
fi

case "$MODE" in
	tests-only) exit 0 ;;
	desktop)
		echo "Launching native Godot build (close the game window to exit)..."
		exec "$ROOT/scripts/play.sh"
		;;
esac

if [ ! -f "$ROOT/docs/index.html" ]; then
	echo "test-local: docs/index.html missing; rebuild with: cd build && godot --headless --export-release \"Web\" ../docs/index.html"
	exit 1
fi
if command -v ss >/dev/null 2>&1 && ss -ltn 2>/dev/null | grep -qE "[:.]${PORT} "; then
	echo "test-local: port ${PORT} is already in use. Try: PORT=8878 ./scripts/test-local.sh"
	exit 1
fi

python3 -m http.server "$PORT" --bind "$HOST" --directory "$ROOT/docs" >/tmp/poe2-test-local-server.log 2>&1 &
SERVER_PID=$!
trap cleanup EXIT
trap on_signal INT TERM

sleep 0.5
if ! kill -0 "$SERVER_PID" 2>/dev/null; then
	echo "test-local: preview server failed to start:"; cat /tmp/poe2-test-local-server.log
	SERVER_PID=""
	exit 1
fi

echo
echo "=============================================================="
echo "  Play / test poe2-2d-arpg in your browser:"
echo "  http://${HOST}:${PORT}/index.html"
echo "  (live build on GitHub Pages: https://mhaiprojects.github.io/poe2-2d-arpg/)"
echo "  Press Ctrl+C to stop."
echo "=============================================================="
wait "$SERVER_PID"
