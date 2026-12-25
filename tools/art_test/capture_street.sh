#!/usr/bin/env bash
# Renders the 3-lane terraced street look-dev to PNGs (tools/art_test/capture_street.gd)
# with the gl_compatibility renderer under xvfb-run + Mesa llvmpipe. The virtual screen is 1920x1080 so the 21:9 shot can resize the window to 1680x720.
#
#   bash tools/art_test/capture_street.sh                    # -> /workspace/tofu-godot-street-shots/
#   bash tools/art_test/capture_street.sh --out=/tmp/shots --only=02_three
#
# Arguments are passed through to capture_street.gd (--out=, --only=, --time=).
# Fails (exit 1) on a non-zero exit (blank shot, T3 roof occluding the lane above, ...), a
# timeout or any ERROR / SCRIPT ERROR line in the log.

set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT" || exit 2

if [[ -z "${GODOT:-}" ]]; then
	if [[ -x /usr/local/bin/godot ]]; then GODOT=/usr/local/bin/godot; else GODOT=godot; fi
fi
DISPLAY_WRAP=()
if command -v xvfb-run >/dev/null 2>&1; then
	DISPLAY_WRAP=(xvfb-run -a -s "-screen 0 1920x1080x24")
elif [[ -z "${DISPLAY:-}" ]]; then
	echo "capture_street: xvfb-run not found and no DISPLAY" >&2
	exit 2
fi
export LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=llvmpipe GODOT_DISABLE_LEAK_CHECKS=1

log="$(mktemp "${TMPDIR:-/tmp}/capture_street.XXXXXX.log")"
timeout --kill-after=10 300 "${DISPLAY_WRAP[@]}" "$GODOT" --path . \
	--rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1280x720 \
	-s tools/art_test/capture_street.gd -- "$@" >"$log" 2>&1
rc=$?
grep -E '^\[capture_street\]' "$log"
errors=$(grep -cE 'SCRIPT ERROR|^ERROR|Parse Error|Shader compilation failed' "$log")
if [[ $rc -ne 0 || $errors -gt 0 ]]; then
	echo "capture_street: FAIL (exit $rc, $errors error line(s)); log: $log" >&2
	grep -E -A3 'SCRIPT ERROR|^ERROR|Parse Error|Shader compilation failed' "$log" | head -60 >&2
	exit 1
fi
echo "capture_street: OK (log: $log)"
