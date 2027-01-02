#!/usr/bin/env bash
# Regenerate every look-dev .glb in assets/models/ with headless Blender 4.3.x,
# then refresh Godot's import cache so the .import files stay in sync.
#
#   bash tools/blender/build_all.sh              # all assets
#   bash tools/blender/build_all.sh spirit tofu  # a subset (spirit roofs tofu theatre unagi oden ghost sumo barley stones hotpot teahouse footbath mochi_toss lanterns plinth props street beasts imp)
#
# Environment: BLENDER (default: blender on PATH), GODOT (default: godot on PATH),
#              SKIP_IMPORT=1 to skip the `godot --headless --import` step.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"
BLENDER="${BLENDER:-blender}"
GODOT="${GODOT:-godot}"

declare -A SCRIPTS=(
	[spirit]=build_spirit.py
	[tofu]=build_stall_tofu.py
	[theatre]=build_stall_theatre.py
	[unagi]=build_stall_unagi.py
	[oden]=build_stall_oden.py
	[ghost]=build_stall_ghost.py
	[sumo]=build_stall_sumo.py
	[barley]=build_stall_barley.py
	[stones]=build_stall_stones.py
	[hotpot]=build_stall_hotpot.py
	[teahouse]=build_stall_teahouse.py
	[footbath]=build_stall_footbath.py
	[mochi_toss]=build_stall_mochi_toss.py
	[roofs]=build_stall_roofs.py
	[lanterns]=build_lanterns.py
	[plinth]=build_plinth.py
	[props]=build_props.py
	[street]=build_street.py
	[beasts]=build_beast.py
	[imp]=build_imp.py
)
ORDER=(spirit roofs tofu theatre unagi oden ghost sumo barley stones hotpot teahouse footbath mochi_toss lanterns plinth props street beasts imp)
targets=("$@")
[[ ${#targets[@]} -eq 0 ]] && targets=("${ORDER[@]}")

command -v "$BLENDER" >/dev/null || { echo "blender not found (set BLENDER=)"; exit 2; }
echo "$("$BLENDER" --version 2>/dev/null | head -1)"
for t in "${targets[@]}"; do
	script="${SCRIPTS[$t]:-}"
	[[ -n "$script" ]] || { echo "unknown target: $t (${ORDER[*]})"; exit 2; }
	echo "==> $t ($script)"
	log="$(mktemp "${TMPDIR:-/tmp}/edo_blender_${t}.XXXXXX.log")"
	if ! "$BLENDER" --background --factory-startup --python-exit-code 1 \
		--python "tools/blender/$script" >"$log" 2>&1; then
		cat "$log"; echo "FAILED: $t (log: $log)"; exit 1
	fi
	grep -E '^\[edo\]' "$log" | sed 's/^/    /'
	if grep -qE 'Traceback|Error:' "$log"; then
		cat "$log"; echo "FAILED: $t reported errors (log: $log)"; exit 1
	fi
	rm -f "$log"
done
ls -l assets/models/*.glb

# Look-dev meshes must import untouched: no auto LODs (decimation breaks the
# inverted-hull ink), no vertex compression (UV/UV2 carry shader data), no
# shadow meshes / tangents (the toon shaders are unshaded and normal-only).
patch_import_settings() {
	local f
	for f in assets/models/*.glb.import; do
		[[ -f "$f" ]] || continue
		sed -i -E \
			-e 's/^meshes\/generate_lods=.*/meshes\/generate_lods=false/' \
			-e 's/^meshes\/create_shadow_meshes=.*/meshes\/create_shadow_meshes=false/' \
			-e 's/^meshes\/ensure_tangents=.*/meshes\/ensure_tangents=false/' \
			-e 's/^meshes\/light_baking=.*/meshes\/light_baking=0/' \
			-e 's/^meshes\/force_disable_compression=.*/meshes\/force_disable_compression=true/' \
			-e 's/^animation\/import=.*/animation\/import=false/' \
			"$f"
	done
}

if [[ "${SKIP_IMPORT:-0}" != "1" ]] && command -v "$GODOT" >/dev/null; then
	echo "==> godot --headless --import (+ look-dev import settings)"
	"$GODOT" --headless --path . --import >/dev/null 2>&1 || { echo "godot import failed"; exit 1; }
	patch_import_settings
	"$GODOT" --headless --path . --import >/dev/null 2>&1 || { echo "godot import failed"; exit 1; }
fi
echo "done"
