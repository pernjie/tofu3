#!/usr/bin/env bash
# Renders the stall + spirit look-dev sandbox to PNGs (tools/art_test/capture_lookdev.gd)
# with the gl_compatibility renderer under xvfb-run + Mesa llvmpipe.
#
#   bash tools/art_test/capture_lookdev.sh                    # -> artifacts/lookdev_shots/
#   bash tools/art_test/capture_lookdev.sh --out=/tmp/shots --only=02_game
#
# Arguments are passed through to capture_lookdev.gd (--out=, --only=, --time=).
# Fails (exit 1) on a non-zero exit, a timeout or any ERROR / SCRIPT ERROR line in the log.

set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT" || exit 2

if [[ -z "${GODOT:-}" ]]; then
	if [[ -x /usr/local/bin/godot ]]; then GODOT=/usr/local/bin/godot; else GODOT=godot; fi
fi
DISPLAY_WRAP=()
if command -v xvfb-run >/dev/null 2>&1; then
	DISPLAY_WRAP=(xvfb-run -a -s "-screen 0 1280x720x24")
elif [[ -z "${DISPLAY:-}" ]]; then
	echo "capture_lookdev: xvfb-run not found and no DISPLAY" >&2
	exit 2
fi
export LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=llvmpipe GODOT_DISABLE_LEAK_CHECKS=1

log="$(mktemp "${TMPDIR:-/tmp}/capture_lookdev.XXXXXX.log")"
timeout --kill-after=10 300 "${DISPLAY_WRAP[@]}" "$GODOT" --path . \
	--rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1280x720 \
	-s tools/art_test/capture_lookdev.gd -- "$@" >"$log" 2>&1
rc=$?
grep -E '^\[capture_lookdev\]' "$log"
errors=$(grep -cE 'SCRIPT ERROR|^ERROR|Parse Error|Shader compilation failed' "$log")
if [[ $rc -ne 0 || $errors -gt 0 ]]; then
	echo "capture_lookdev: FAIL (exit $rc, $errors error line(s)); log: $log" >&2
	grep -E -A3 'SCRIPT ERROR|^ERROR|Parse Error|Shader compilation failed' "$log" | head -60 >&2
	exit 1
fi
echo "capture_lookdev: OK (log: $log)"
