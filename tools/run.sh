#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"
GODOT=${GODOT:-"$ROOT/tools/Godot.app/Contents/MacOS/Godot"}
mkdir -p "$ROOT/builds"
exec "$GODOT" --path "$ROOT" --log-file "$ROOT/builds/game.log" "$@"
