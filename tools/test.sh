#!/bin/sh
# Headless regression suite. Every Godot run is bounded by an alarm so a script
# error that never reaches quit() fails the suite instead of hanging it, and each
# suite must print its own pass marker.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
LOG_DIR="$ROOT/builds/test-logs"
TIMEOUT=${TEST_TIMEOUT:-900}
mkdir -p "$LOG_DIR"

godot() {
	perl -e 'alarm shift; exec @ARGV' "$TIMEOUT" sh "$ROOT/tools/run.sh" "$@"
}

suite() {
	name=$1
	marker=$2
	log="$LOG_DIR/$name.log"
	if ! godot --headless --script "res://tests/$name.gd" >"$log" 2>&1; then
		cat "$log"
		echo "FAILED: $name exited non-zero or timed out after ${TIMEOUT}s"
		exit 1
	fi
	if grep -q "SCRIPT ERROR\|Parse Error" "$log"; then
		cat "$log"
		echo "FAILED: $name raised a script error"
		exit 1
	fi
	if ! grep -q "$marker" "$log"; then
		cat "$log"
		echo "FAILED: $name did not print its pass marker"
		exit 1
	fi
	grep "$marker" "$log"
}

PYTHONDONTWRITEBYTECODE=1 python3 "$ROOT/tools/create_data.py" --check
PYTHONDONTWRITEBYTECODE=1 python3 "$ROOT/tools/cel_baker/bake.py" --sync-check
if ! PYTHONDONTWRITEBYTECODE=1 python3 "$ROOT/tools/originality.py" --check >"$LOG_DIR/originality.log"; then
	cat "$LOG_DIR/originality.log"
	echo "FAILED: originality check"
	exit 1
fi
tail -1 "$LOG_DIR/originality.log"
godot --headless --editor --import >"$LOG_DIR/import.log" 2>&1
suite test_combat 'RESULT \([0-9]*\)/\1 passed'
suite test_frame_data 'FRAME_DATA_QA measured=[0-9]* failures=0'
suite test_match_flow 'MATCH_FLOW_QA failures=0'
suite test_fighter_art 'FIGHTER_ART_QA fighters=21 worst_match_mb=[0-9]* failures=0'
suite test_weapon_tutorial 'WEAPON_TUTORIAL_QA failures=0'
suite test_presentation 'PRESENTATION_QA failures=0'
suite test_stages 'STAGE_QA stages=[0-9]* failures=0'
suite test_roll_stances 'ROLL_STANCES_QA failures=0'
suite test_styles 'STYLE_QA failures=0'
suite test_boss 'BOSS_QA failures=0'
suite test_assets 'ASSET_QA cues=[0-9]* failures=0'
suite test_ai 'AI_QA failures=0'
suite test_roster 'ROSTER_QA matches=800 failures=0'
echo "ALL_SUITES_OK"
