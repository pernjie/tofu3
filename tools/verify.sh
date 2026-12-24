#!/usr/bin/env bash
# Verification entry point: runs every gate (no early exit) and prints a summary.
#
#   Gate 1  import   godot --headless --import, then load every script/scene;
#                    output scanned for parse/compile/load errors
#   Gate 2  tests    GUT suite (.gutconfig.json), headless
#   Gate 3  data     python3 tools/validate_data.py
#   Gate 4  lint     gdlint src/ test/ tools/ (rules in .gdlintrc; addons/ never linted)
#   Gate 5  sim      seeded full-run smoke + determinism check (tools/sim/run_sim.gd):
#                    a few seeds per bot policy, each run twice; fails on errors,
#                    invariant violations, hangs or differing run hashes
#
# Exit code: 0 if every gate passes, 1 if any gate fails.
#
# Environment overrides:
#   GODOT             godot binary (default: godot on PATH)
#   GDLINT            gdlint binary (default: gdlint on PATH)
#   PYTHON            python interpreter (default: python3)
#   VERIFY_TIMEOUT    per-gate timeout in seconds (default: 600; 0 disables)
#   VERIFY_LOG_DIR    where to write gate logs (default: fresh mktemp dir in /tmp)
#   VERIFY_SIM_SEEDS  seeds for gate 5 (default: 1..5; any --seeds= spec)

set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT" || exit 1

GODOT="${GODOT:-godot}"
GDLINT="${GDLINT:-gdlint}"
PYTHON="${PYTHON:-python3}"
VERIFY_TIMEOUT="${VERIFY_TIMEOUT:-600}"
VERIFY_SIM_SEEDS="${VERIFY_SIM_SEEDS:-1..5}"
LOG_DIR="${VERIFY_LOG_DIR:-$(mktemp -d "${TMPDIR:-/tmp}/tofu3-verify.XXXXXX")}"
mkdir -p "$LOG_DIR"

if [[ -t 1 ]]; then
	C_BOLD=$'\033[1m'; C_RED=$'\033[31;1m'; C_GREEN=$'\033[32;1m'; C_DIM=$'\033[2m'; C_RESET=$'\033[0m'
else
	C_BOLD=""; C_RED=""; C_GREEN=""; C_DIM=""; C_RESET=""
fi

GATE_NAMES=()
GATE_STATUS=()
GATE_DETAIL=()
GATE_LOG=()

record() { # name status detail log
	GATE_NAMES+=("$1"); GATE_STATUS+=("$2"); GATE_DETAIL+=("$3"); GATE_LOG+=("$4")
	local color="$C_GREEN"; [[ "$2" == "PASS" ]] || color="$C_RED"
	echo "${color}$2${C_RESET} $1 — $3"
	echo
}

header() { echo "${C_BOLD}==> $1${C_RESET}"; }

have() { command -v "$1" >/dev/null 2>&1; }

# Run a command with the per-gate timeout (if `timeout` exists), output to a log.
run_logged() { # log cmd...
	local log="$1"; shift
	if [[ "$VERIFY_TIMEOUT" != "0" ]] && have timeout; then
		timeout --kill-after=10 "$VERIFY_TIMEOUT" "$@" >"$log" 2>&1
	else
		"$@" >"$log" 2>&1
	fi
}

strip_ansi() { sed -E $'s/\x1b\\[[0-9;]*[A-Za-z]//g' "$1"; }

timeout_msg() { [[ "$1" -eq 124 || "$1" -eq 137 ]] && echo " (timed out after ${VERIFY_TIMEOUT}s)"; }

# -----------------------------------------------------------------------------
# Gate 1: import & parse
# -----------------------------------------------------------------------------
# `godot --import` refreshes the import cache and global class names but does
# not compile ordinary scripts, so a second step loads every script/scene under
# src/, test/, scenes/ and tools/ (after autoloads are registered) and the combined
# output is scanned for parse/compile/load errors. The helper script is written
# to the log dir, so nothing is added to the project.
write_parse_check() {
	cat >"$1" <<'GDSCRIPT'
extends SceneTree

const ROOTS: Array[String] = ["res://src", "res://test", "res://scenes", "res://tools"]
var _done := false
var _loaded := 0
var _failed := 0


func _process(_delta: float) -> bool:
	# Run on the first frame so autoload singletons are registered.
	if _done:
		return true
	_done = true
	for root in ROOTS:
		_scan(root)
	print("[parse_check] loaded=%d failed=%d" % [_loaded, _failed])
	quit(1 if _failed > 0 else 0)
	return true


func _scan(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		if not sub.begins_with("."):
			_scan(dir_path.path_join(sub))
	for f in dir.get_files():
		if f.ends_with(".gd") or f.ends_with(".tscn") or f.ends_with(".tres"):
			var path := dir_path.path_join(f)
			var res = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
			var ok: bool = res != null
			if ok and res is GDScript and not res.can_instantiate() and not res.is_abstract():
				ok = false
			if ok:
				_loaded += 1
			else:
				_failed += 1
				printerr("[parse_check] FAILED: " + path)
GDSCRIPT
}

gate_import() {
	local name="1 import" log="$LOG_DIR/1_import.log"
	header "Gate $name: godot --headless --import + script/scene load check"
	if ! have "$GODOT"; then
		echo "godot binary '$GODOT' not found on PATH" >"$log"
		record "$name" FAIL "godot not found ('$GODOT'); install Godot 4.5 or set GODOT=" "$log"
		return
	fi
	echo "$("$GODOT" --version 2>/dev/null | head -1)"
	run_logged "$log.import" "$GODOT" --headless --path . --import
	local rc_import=$?
	local checker="$LOG_DIR/parse_check.gd"
	write_parse_check "$checker"
	run_logged "$log.parse" "$GODOT" --headless --path . -s "$checker"
	local rc_parse=$?
	{
		echo "### godot --headless --path . --import (exit=$rc_import)"
		cat "$log.import"
		echo
		echo "### godot --headless --path . -s $checker (exit=$rc_parse)"
		cat "$log.parse"
	} >"$log"
	rm -f "$log.import" "$log.parse"
	# Script/scene parse errors and failed resource loads.
	local pattern='SCRIPT ERROR|Parse Error|Compile Error|Failed to load|Failed loading|Cannot load|Can.t load|Error loading|Unable to load|Failed to instantiate|\[parse_check\] FAILED|ERROR: .*(parse|Parse|load|Load)'
	local hits loaded
	hits=$(strip_ansi "$log" | grep -cE "$pattern" || true)
	loaded=$(strip_ansi "$log" | sed -n -E 's/^\[parse_check\] loaded=([0-9]+) failed=([0-9]+).*/\1 loaded, \2 failed/p' | tail -1)
	local detail="import exit=$rc_import$(timeout_msg $rc_import), load-check exit=$rc_parse$(timeout_msg $rc_parse) (${loaded:-no result}), $hits error line(s)"
	if [[ $rc_import -ne 0 || $rc_parse -ne 0 || $hits -gt 0 || -z "$loaded" ]]; then
		strip_ansi "$log" | grep -E "$pattern" | head -10 | sed 's/^/    /'
		record "$name" FAIL "$detail" "$log"
	else
		record "$name" PASS "$detail" "$log"
	fi
}

# -----------------------------------------------------------------------------
# Gate 2: GUT tests
# -----------------------------------------------------------------------------
gate_tests() {
	local name="2 tests" log="$LOG_DIR/2_tests.log"
	header "Gate $name: GUT (addons/gut/gut_cmdln.gd, .gutconfig.json)"
	if ! have "$GODOT"; then
		echo "godot binary '$GODOT' not found on PATH" >"$log"
		record "$name" FAIL "godot not found ('$GODOT')" "$log"
		return
	fi
	if [[ ! -f addons/gut/gut_cmdln.gd ]]; then
		echo "addons/gut/gut_cmdln.gd missing" >"$log"
		record "$name" FAIL "GUT addon not found at addons/gut/" "$log"
		return
	fi
	# gut_cmdln reads res://.gutconfig.json automatically; -gexit guarantees exit.
	GODOT_DISABLE_LEAK_CHECKS=1 run_logged "$log" "$GODOT" --headless --path . -s addons/gut/gut_cmdln.gd -gexit
	local rc=$?
	local clean; clean=$(strip_ansi "$log")
	total() { # label -> number after it in the Totals block (0 if absent)
		local v; v=$(printf '%s\n' "$clean" | sed -n -E "s/^$1[[:space:]]+([0-9]+).*/\1/p" | tail -1)
		echo "${v:-0}"
	}
	local tests passing failing pending scripts
	tests=$(total 'Tests')
	passing=$(total 'Passing Tests')
	failing=$(total 'Failing Tests')
	pending=$(total 'Risky\/Pending')
	scripts=$(total 'Scripts')
	local script_errors
	script_errors=$(printf '%s\n' "$clean" | grep -cE 'SCRIPT ERROR|Parse Error' || true)
	local detail="tests=$tests pass=$passing fail=$failing pending/risky=$pending scripts=$scripts exit=$rc$(timeout_msg $rc)"
	if [[ $rc -ne 0 || $failing -gt 0 || $tests -eq 0 || $script_errors -gt 0 ]]; then
		[[ $tests -eq 0 ]] && detail="$detail (no tests ran)"
		[[ $script_errors -gt 0 ]] && detail="$detail, $script_errors script error line(s)"
		# Show the failing tests from GUT's run summary.
		printf '%s\n' "$clean" | sed -n '/^= Run Summary/,/^Totals/p' | grep -E '^(res://|- |    \[Failed\])' | head -20 | sed 's/^/    /'
		record "$name" FAIL "$detail" "$log"
	else
		record "$name" PASS "$detail" "$log"
	fi
}

# -----------------------------------------------------------------------------
# Gate 3: data validation
# -----------------------------------------------------------------------------
gate_data() {
	local name="3 data" log="$LOG_DIR/3_data.log"
	header "Gate $name: tools/validate_data.py"
	if ! have "$PYTHON"; then
		echo "python interpreter '$PYTHON' not found" >"$log"
		record "$name" FAIL "python3 not found ('$PYTHON')" "$log"
		return
	fi
	if ! "$PYTHON" -c 'import jsonschema' >/dev/null 2>&1; then
		echo "python package 'jsonschema' is not importable by $PYTHON" >"$log"
		record "$name" FAIL "jsonschema not installed for $PYTHON (pip install jsonschema)" "$log"
		return
	fi
	PYTHONDONTWRITEBYTECODE=1 run_logged "$log" "$PYTHON" tools/validate_data.py --color=never
	local rc=$?
	local summary
	summary=$(sed -n -E 's/^Summary: (.*)$/\1/p' "$log" | tail -1)
	grep -E '^  ERROR' "$log" | head -10
	local n_err; n_err=$(grep -cE '^  ERROR' "$log" || true)
	[[ $n_err -gt 10 ]] && echo "    ... ($((n_err - 10)) more, see log)"
	if [[ $rc -eq 0 ]]; then
		record "$name" PASS "${summary:-no summary}" "$log"
	else
		record "$name" FAIL "${summary:-validator crashed}, exit=$rc$(timeout_msg $rc)" "$log"
	fi
}

# -----------------------------------------------------------------------------
# Gate 4: gdlint
# -----------------------------------------------------------------------------
gate_lint() {
	local name="4 lint" log="$LOG_DIR/4_lint.log"
	header "Gate $name: gdlint src/ test/ tools/"
	if ! have "$GDLINT"; then
		echo "gdlint binary '$GDLINT' not found on PATH" >"$log"
		record "$name" FAIL "gdlint not found (pip install 'gdtoolkit==4.*')" "$log"
		return
	fi
	echo "$("$GDLINT" --version 2>/dev/null | head -1)"
	if [[ -f .gdlintrc ]]; then
		echo "config: .gdlintrc"
	else
		echo "WARNING: .gdlintrc not found; gdlint will use its default rules"
	fi
	run_logged "$log" "$GDLINT" src test tools
	local rc=$?
	local problems files
	problems=$(grep -cE '^[^ ].*:[0-9]+: Error: ' "$log" || true)
	files=$(grep -E '^[^ ].*:[0-9]+: Error: ' "$log" | cut -d: -f1 | sort -u | wc -l | tr -d ' ')
	if [[ $problems -gt 0 ]]; then
		echo "  most common rules:"
		grep -oE '\(([a-z-]+)\)$' "$log" | tr -d '()' | sort | uniq -c | sort -rn | head -6 | sed 's/^/   /'
	fi
	local top
	top=$(grep -oE '\(([a-z-]+)\)$' "$log" | tr -d '()' | sort | uniq -c | sort -rn | head -3 \
		| awk '{printf "%s%s=%s", (NR>1?", ":""), $2, $1}')
	if [[ $rc -eq 0 ]]; then
		record "$name" PASS "0 problems" "$log"
	else
		record "$name" FAIL "$problems problem(s) in $files file(s)${top:+; top: $top}, exit=$rc$(timeout_msg $rc)" "$log"
	fi
}

# -----------------------------------------------------------------------------
# Gate 5: seeded simulation smoke + determinism
# -----------------------------------------------------------------------------
gate_sim() {
	local name="5 sim" log="$LOG_DIR/5_sim.log" report="$LOG_DIR/5_sim.json"
	header "Gate $name: tools/sim/run_sim.gd --seeds=$VERIFY_SIM_SEEDS --policy=all --determinism"
	if ! have "$GODOT"; then
		echo "godot binary '$GODOT' not found on PATH" >"$log"
		record "$name" FAIL "godot not found ('$GODOT')" "$log"
		return
	fi
	GODOT_DISABLE_LEAK_CHECKS=1 run_logged "$log" "$GODOT" --headless --path . -s tools/sim/run_sim.gd -- \
		--seeds="$VERIFY_SIM_SEEDS" --policy=all --determinism --out="$report"
	local rc=$?
	local summary script_errors
	summary=$(strip_ansi "$log" | sed -n -E 's/^SIM_SUMMARY (.*)$/\1/p' | tail -1)
	script_errors=$(strip_ansi "$log" | grep -cE 'SCRIPT ERROR|Parse Error' || true)
	local detail="${summary:-no summary}, exit=$rc$(timeout_msg $rc)"
	if [[ $rc -ne 0 || -z "$summary" || $script_errors -gt 0 || "$summary" != ok=true* ]]; then
		[[ $script_errors -gt 0 ]] && detail="$detail, $script_errors script error line(s)"
		strip_ansi "$log" | grep -E '^\[sim\].*(errors=[1-9]|violations=[1-9]|error )|SCRIPT ERROR' | head -10 | sed 's/^/    /'
		record "$name" FAIL "$detail (report: $report)" "$log"
	else
		record "$name" PASS "$detail" "$log"
	fi
}

gate_import
gate_tests
gate_data
gate_lint
gate_sim

# -----------------------------------------------------------------------------
# Summary
# -----------------------------------------------------------------------------
overall=0
echo "${C_BOLD}================================ Verification summary ================================${C_RESET}"
printf '%-10s %-6s %s\n' "GATE" "STATUS" "DETAILS"
printf '%-10s %-6s %s\n' "----------" "------" "-------"
for i in "${!GATE_NAMES[@]}"; do
	status="${GATE_STATUS[$i]}"
	[[ "$status" == "PASS" ]] || overall=1
	color="$C_GREEN"; [[ "$status" == "PASS" ]] || color="$C_RED"
	printf '%-10s %s%-6s%s %s\n' "${GATE_NAMES[$i]}" "$color" "$status" "$C_RESET" "${GATE_DETAIL[$i]}"
done
echo
echo "Logs:"
for i in "${!GATE_NAMES[@]}"; do
	printf '  %-10s %s\n' "${GATE_NAMES[$i]}" "${GATE_LOG[$i]}"
done
if have git && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
	if [[ -n "$(git ls-files .godot)" ]]; then
		echo "${C_RED}WARNING:${C_RESET} files under .godot/ are tracked by git (should be ignored)"
	fi
fi
echo
if [[ $overall -eq 0 ]]; then
	echo "${C_GREEN}RESULT: all gates passed${C_RESET}"
else
	echo "${C_RED}RESULT: one or more gates failed${C_RESET}"
fi
exit $overall
