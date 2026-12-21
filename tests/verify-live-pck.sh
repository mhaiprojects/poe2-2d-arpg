#!/usr/bin/env bash
# Compare local docs/index.pck sha256 with GitHub Pages (optional: LIVE_PCK_URL override).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LOCAL_PCK="${ROOT}/docs/index.pck"
URL="${LIVE_PCK_URL:-https://mhaiprojects.github.io/poe2-2d-arpg/index.pck}"
TIMEOUT="${LIVE_PCK_TIMEOUT_SEC:-120}"
if [[ ! -f "$LOCAL_PCK" ]]; then
	echo "verify-live-pck: missing $LOCAL_PCK"
	exit 1
fi
LOCAL_HASH="$(sha256sum "$LOCAL_PCK" | awk '{print $1}')"
TMP="$(mktemp)"
cleanup() { rm -f "$TMP"; }
trap cleanup EXIT
end=$((SECONDS + TIMEOUT))
while (( SECONDS < end )); do
	if curl -fsSL "$URL" -o "$TMP" 2>/dev/null; then
		REMOTE_HASH="$(sha256sum "$TMP" | awk '{print $1}')"
		if [[ "$REMOTE_HASH" == "$LOCAL_HASH" ]]; then
			echo "verify-live-pck: OK $LOCAL_HASH"
			exit 0
		fi
		echo "verify-live-pck: mismatch local=$LOCAL_HASH remote=$REMOTE_HASH (retrying…)"
	fi
	sleep 5
done
echo "verify-live-pck: timeout after ${TIMEOUT}s"
exit 1