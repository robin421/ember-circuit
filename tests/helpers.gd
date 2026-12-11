extends RefCounted
# Shared helpers for headless suites. Positions are world pixels in the 1280 px world.
const Combat = preload("res://core/combat.gd")
const NEUTRAL := {"x": 0, "y": 0, "buttons": 0}
const CENTER := 640

# Two fighters `gap` px apart around the stage centre (P1 on the left).
static func spawn(gap: int, center: int = CENTER) -> Array:
	return [center - gap / 2, center + gap - gap / 2]

static func game(ids: Array, gap: int, options: Dictionary = {}):
	var opts := options.duplicate()
	opts["spawn"] = spawn(gap)
	return Combat.new(ids, opts)

# Quarter circle forward for P1 (facing right) ending with `button`.
static func qcf(game_obj, button: int, p2: Dictionary = NEUTRAL) -> void:
	for input in [{"y": 1}, {"x": 1, "y": 1}, {"x": 1, "buttons": button}]:
		game_obj.step([input, p2])

static func qcb(game_obj, button: int, p2: Dictionary = NEUTRAL) -> void:
	for input in [{"y": 1}, {"x": -1, "y": 1}, {"x": -1, "buttons": button}]:
		game_obj.step([input, p2])

static func double_qcf(game_obj, button: int, p2: Dictionary = NEUTRAL) -> void:
	for input in [{"y": 1}, {"x": 1, "y": 1}, {"x": 1}, {"y": 1}, {"x": 1, "y": 1}, {"x": 1, "buttons": button}]:
		game_obj.step([input, p2])

static func run(game_obj, ticks: int, p1: Dictionary = NEUTRAL, p2: Dictionary = NEUTRAL) -> void:
	for _t in range(ticks):
		game_obj.step([p1, p2])

# Steps until `predicate.call(game)` is true or `limit` ticks pass; returns the tick count used or -1.
static func run_until(game_obj, predicate: Callable, limit: int, p1: Dictionary = NEUTRAL, p2: Dictionary = NEUTRAL) -> int:
	for t in range(limit):
		game_obj.step([p1, p2])
		if predicate.call(game_obj):
			return t + 1
	return -1

static func saw_event(game_obj, type: String, target: int = -2) -> bool:
	for event in game_obj.events:
		if event.type == type and (target == -2 or int(event.get("target", -9)) == target):
			return true
	return false

# Gap (px) at which the first active frame of `move` from P1 overlaps P2's standing hurtbox.
static func reach_gap(game_obj, move: String) -> int:
	var m: Dictionary = game_obj.data[0].moves[move]
	var box: Array = m.hitbox
	var travel: int = int(m.get("travel", 0)) * int(m.startup) / Combat.SCALE
	var half_width: int = int(game_obj.data[1].get("width", 63)) / 2
	var tip: int = int(box[0]) + int(box[2]) + travel
	return maxi(Combat.PUSHBOX / Combat.SCALE + 2, tip + half_width - 12)
