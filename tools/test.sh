#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
sh "$ROOT/tools/run.sh" --headless --editor --import
sh "$ROOT/tools/run.sh" --headless --script res://tests/test_combat.gd
sh "$ROOT/tools/run.sh" --headless --script res://tests/test_fighter_art.gd
sh "$ROOT/tools/run.sh" --headless --script res://tests/test_weapon_tutorial.gd
sh "$ROOT/tools/run.sh" --headless --script res://tests/test_roll_stances.gd
sh "$ROOT/tools/run.sh" --headless --script res://tests/test_styles.gd
sh "$ROOT/tools/run.sh" --headless --script res://tests/test_boss.gd
sh "$ROOT/tools/run.sh" --headless --script res://tests/test_chaos_easter.gd
exec sh "$ROOT/tools/run.sh" --headless --script res://tests/test_roster.gd
