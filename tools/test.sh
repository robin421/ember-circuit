#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
sh "$ROOT/tools/run.sh" --headless --editor --import
sh "$ROOT/tools/run.sh" --headless --script res://tests/test_combat.gd
exec sh "$ROOT/tools/run.sh" --headless --script res://tests/test_fighter_art.gd
