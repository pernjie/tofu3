#!/usr/bin/env bash
# Run Tofu from the repo: refresh Godot's import/class cache, then launch the game.
# Usage: ./run.sh [extra godot args]   (set GODOT=/path/to/godot to pick a binary)
set -euo pipefail
cd "$(dirname "$0")"

if [[ -z "${GODOT:-}" ]]; then
	if command -v godot >/dev/null 2>&1; then
		GODOT=godot
	elif [[ -x "/Applications/Godot.app/Contents/MacOS/Godot" ]]; then
		GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
	else
		echo "Godot not found. Put godot on your PATH or run: GODOT=/path/to/godot ./run.sh" >&2
		exit 1
	fi
fi

echo "Refreshing import cache..."
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
exec "$GODOT" --path . "$@"
