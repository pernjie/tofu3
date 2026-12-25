#!/usr/bin/env bash
# Layer 4: rendered UI smoke test + screenshots (tools/ui_smoke/).
#
# Runs the real game with the gl_compatibility renderer (NOT --headless) under
# xvfb-run with Mesa llvmpipe, drives the actual screens with real clicks and
# key presses (start -> interlude shop -> board/HUD/overlays -> victory, and a
# second run to game over), and saves numbered PNG screenshots plus a
# manifest.json. Kept out of tools/verify.sh, which stays fast and headless.
#
# Fails (exit 1) when the runner fails a step (screen/transition timeout,
# blank or unsaved screenshot, raw localization key on screen), on any
# Godot ERROR / SCRIPT ERROR line in the log (exit-time leak reports from a
# known RefCounted cycle are reported but not counted), on a missing/empty
# PNG, on the overall timeout, or (with --repeat) when a second run's
# screenshots differ from the first.
#
#   bash tools/verify_ui.sh                       # screenshots -> artifacts/ui_screenshots/
#   bash tools/verify_ui.sh --out=/tmp/shots --seed=3 --repeat
#
# Options / environment:
#   --out=DIR        VERIFY_UI_OUT       screenshot dir (default: artifacts/ui_screenshots)
#   --seed=N         VERIFY_UI_SEED      run seed (default: 3; must draw beast_call by turn ~8)
#   --repeat         VERIFY_UI_REPEAT=1  run twice and require identical screenshots
#                    VERIFY_UI_TIMEOUT   overall timeout per run, seconds (default: 300)
#                    VERIFY_UI_LOG_DIR   where logs go (default: fresh mktemp dir)
#                    GODOT               godot binary (default: /usr/local/bin/godot, else godot)
#
# Exit code: 0 pass, 1 fail, 2 bad arguments / missing tools.

set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT" || exit 2

if [[ -z "${GODOT:-}" ]]; then
	if [[ -x /usr/local/bin/godot ]]; then GODOT=/usr/local/bin/godot; else GODOT=godot; fi
fi
OUT_DIR="${VERIFY_UI_OUT:-artifacts/ui_screenshots}"
SEED="${VERIFY_UI_SEED:-3}"
REPEAT="${VERIFY_UI_REPEAT:-0}"
UI_TIMEOUT="${VERIFY_UI_TIMEOUT:-300}"
LOG_DIR="${VERIFY_UI_LOG_DIR:-$(mktemp -d "${TMPDIR:-/tmp}/tofu3-verify-ui.XXXXXX")}"

for arg in "$@"; do
	case "$arg" in
		--out=*) OUT_DIR="${arg#--out=}" ;;
		--seed=*) SEED="${arg#--seed=}" ;;
		--repeat) REPEAT=1 ;;
		-h|--help) sed -n '2,29p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
		*) echo "verify_ui: unknown argument: $arg" >&2; exit 2 ;;
	esac
done
[[ "$OUT_DIR" = /* ]] || OUT_DIR="$REPO_ROOT/$OUT_DIR"
mkdir -p "$OUT_DIR" "$LOG_DIR"

if [[ -t 1 ]]; then
	C_BOLD=$'\033[1m'; C_RED=$'\033[31;1m'; C_GREEN=$'\033[32;1m'; C_RESET=$'\033[0m'
else
	C_BOLD=""; C_RED=""; C_GREEN=""; C_RESET=""
fi

have() { command -v "$1" >/dev/null 2>&1; }
strip_ansi() { sed -E $'s/\x1b\\[[0-9;]*[A-Za-z]//g' "$1"; }

if ! have "$GODOT"; then
	echo "${C_RED}FAIL${C_RESET} godot binary '$GODOT' not found (set GODOT=)"; exit 2
fi
if have xvfb-run; then
	DISPLAY_WRAP=(xvfb-run -a -s "-screen 0 1280x720x24")
elif [[ -n "${DISPLAY:-}" ]]; then
	DISPLAY_WRAP=()
	echo "xvfb-run not found; using the existing display $DISPLAY"
else
	echo "${C_RED}FAIL${C_RESET} xvfb-run not found and no DISPLAY (apt install xvfb)"; exit 2
fi
TIMEOUT_WRAP=()
have timeout && TIMEOUT_WRAP=(timeout --kill-after=10 "$((UI_TIMEOUT + 60))")

# Software GL (no GPU): Mesa llvmpipe. Godot's own leak checks are noisy at exit.
export LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=llvmpipe GODOT_DISABLE_LEAK_CHECKS=1

# Error lines Godot prints at exit for the pre-existing BaseInstance <->
# SkillInstance.owner reference cycle (also printed by the headless sim).
# Godot 4.5 prints "ObjectDB instances leaked at exit"; 4.7 prints
# "N ObjectDB instances were leaked at exit".
OBJECTDB_LEAK='ObjectDB instances (were )?leaked at exit'
SHUTDOWN_NOISE="resources still in use at exit|$OBJECTDB_LEAK"
ERROR_PATTERN='^(USER )?(SCRIPT )?ERROR:'
WARNING_PATTERN='^(USER )?WARNING:'
# V-Sync can't be set on llvmpipe/Xvfb; harmless.
WARNING_NOISE="Could not set V-Sync mode|$OBJECTDB_LEAK"

overall=0
RUN_DETAILS=()

run_once() { # label out_dir -> sets overall
	local label="$1" out="$2" log="$LOG_DIR/ui_smoke_$1.log"
	mkdir -p "$out"
	echo "${C_BOLD}==> UI smoke ($label): seed=$SEED out=$out${C_RESET}"
	local started=$SECONDS
	"${TIMEOUT_WRAP[@]}" "${DISPLAY_WRAP[@]}" "$GODOT" --path . \
		--rendering-driver opengl3 --rendering-method gl_compatibility \
		-s tools/ui_smoke/run_ui_smoke.gd -- --out="$out" --seed="$SEED" --timeout="$UI_TIMEOUT" >"$log" 2>&1
	local rc=$?
	local elapsed=$((SECONDS - started))
	local clean; clean=$(strip_ansi "$log")
	local errors warnings noise summary
	errors=$(printf '%s\n' "$clean" | grep -E "$ERROR_PATTERN" | grep -cvE "$SHUTDOWN_NOISE" || true)
	warnings=$(printf '%s\n' "$clean" | grep -E "$WARNING_PATTERN" | grep -cvE "$WARNING_NOISE" || true)
	noise=$(printf '%s\n' "$clean" | grep -cE "$SHUTDOWN_NOISE" || true)
	summary=$(printf '%s\n' "$clean" | sed -n -E 's/^UI_SMOKE_SUMMARY (.*)$/\1/p' | tail -1)

	printf '%s\n' "$clean" | grep -E '^\[ui_smoke\] (ok|FAIL) ' | sed 's/^\[ui_smoke\] /    /'
	local missing=0 shots=()
	while IFS= read -r path; do
		[[ -z "$path" ]] && continue
		shots+=("$path")
		if [[ ! -s "$path" ]]; then
			echo "    missing or empty screenshot: $path"; missing=$((missing + 1))
		fi
	done < <(printf '%s\n' "$clean" | sed -n -E 's/^UI_SCREENSHOT (.*)$/\1/p')

	local status=PASS
	if [[ $rc -ne 0 || -z "$summary" || "$summary" != ok=true* || $errors -gt 0 || $missing -gt 0 || ${#shots[@]} -eq 0 ]]; then
		status=FAIL; overall=1
		[[ $rc -eq 124 || $rc -eq 137 ]] && echo "    killed by the ${UI_TIMEOUT}s(+60) timeout"
		printf '%s\n' "$clean" | grep -E "$ERROR_PATTERN|^\[ui_smoke\] (FAIL|failure|error)|failure screenshot" \
			| grep -vE "$SHUTDOWN_NOISE" | head -15 | sed 's/^/    /'
	fi
	local color="$C_GREEN"; [[ $status == PASS ]] || color="$C_RED"
	local detail="exit=$rc time=${elapsed}s screenshots=${#shots[@]} godot_errors=$errors warnings=$warnings shutdown_leak_lines=$noise"
	echo "${color}${status}${C_RESET} $label — $detail"
	echo "    ${summary:-no UI_SMOKE_SUMMARY line}"
	echo "    log: $log"
	RUN_DETAILS+=("$label $status $detail")
	LAST_SHOTS=("${shots[@]}")
}

# Refresh the import cache first (a fresh clone has no .godot/ yet).
echo "${C_BOLD}==> godot --headless --import${C_RESET}"
if ! "${TIMEOUT_WRAP[@]}" "$GODOT" --headless --path . --import >"$LOG_DIR/import.log" 2>&1; then
	echo "${C_RED}FAIL${C_RESET} import step failed, see $LOG_DIR/import.log"; exit 1
fi

LAST_SHOTS=()
run_once first "$OUT_DIR"
FIRST_SHOTS=("${LAST_SHOTS[@]}")

if [[ "$REPEAT" == "1" ]]; then
	repeat_dir="$LOG_DIR/repeat_screenshots"
	run_once repeat "$repeat_dir"
	diffs=0
	for path in "${FIRST_SHOTS[@]}"; do
		other="$repeat_dir/$(basename "$path")"
		if [[ ! -f "$other" ]] || ! cmp -s "$path" "$other"; then
			echo "    screenshot differs between runs: $(basename "$path")"; diffs=$((diffs + 1))
		fi
	done
	if [[ $diffs -gt 0 || ${#FIRST_SHOTS[@]} -ne ${#LAST_SHOTS[@]} ]]; then
		overall=1
		echo "${C_RED}FAIL${C_RESET} repeatability — $diffs differing screenshot(s) (${#FIRST_SHOTS[@]} vs ${#LAST_SHOTS[@]} files)"
	else
		echo "${C_GREEN}PASS${C_RESET} repeatability — ${#FIRST_SHOTS[@]} screenshots byte-identical across runs"
	fi
fi

echo
echo "${C_BOLD}Screenshots${C_RESET} ($OUT_DIR):"
for path in "${FIRST_SHOTS[@]}"; do echo "  $path"; done
[[ -f "$OUT_DIR/manifest.json" ]] && echo "  $OUT_DIR/manifest.json"
echo
if [[ $overall -eq 0 ]]; then
	echo "${C_GREEN}RESULT: UI smoke passed${C_RESET}"
else
	echo "${C_RED}RESULT: UI smoke failed${C_RESET}"
fi
exit $overall
