extends SceneTree
# Measures real frame advantage in the engine for every fighter's grounded normals and
# checks it against tools/frame_data.py: advantage = hitstun - active - recovery + k for a
# contact on active tick k, and the k = 1 value must sit inside the class band.
const Combat = preload("res://core/combat.gd")
const H = preload("res://tests/helpers.gd")
const NORMALS := ["a", "b", "c", "d", "crouch_a", "crouch_b", "crouch_c", "crouch_d"]
const BANDS := {
	"light": [[2, 4], [-2, 0]], "heavy": [[3, 6], [-8, -4]], "overhead": [[1, 3], [-6, -4]], "sweep": [null, [-14, -10]],
}
var failures := 0
var measured := 0

func _initialize() -> void:
	for id in Combat.ROSTER + ["ember"]:
		for move in NORMALS:
			_measure(id, move, false)
			_measure(id, move, true)
	print("FRAME_DATA_QA measured=", measured, " failures=", failures)
	quit(1 if failures else 0)

func _class_of(move: String) -> String:
	if move in ["a", "b", "crouch_a", "crouch_b"]:
		return "light"
	if move in ["c", "crouch_c"]:
		return "heavy"
	return "overhead" if move == "d" else "sweep"

func _measure(id: String, move: String, blocked: bool) -> void:
	var probe = Combat.new([id, "cinder"])
	var m: Dictionary = probe.data[0].moves[move]
	if not blocked and m.has("knockdown"):
		return
	var gap: int = H.reach_gap(probe, move)
	var game = H.game([id, "cinder"], gap)
	var crouch: bool = move.begins_with("crouch_")
	var press := {"x": 0, "y": 1 if crouch else 0, "buttons": [1, 2, 4, 8][["a", "b", "c", "d"].find(move.get_slice("_", 1) if crouch else move)]}
	var guard := {"x": 1, "y": 1 if m.level == "low" else 0, "buttons": 0} if blocked else H.NEUTRAL
	var contact_tick := -1
	var k := 0
	var attacker_start := -1
	var defender_start := -1
	for t in range(140):
		var p1 := press if t == 0 else H.NEUTRAL
		# Start guarding just before the first active frame: holding back earlier walks out of range.
		var p2 := guard if t >= int(m.startup) - 1 else {"x": 0, "y": guard.y, "buttons": 0}
		if contact_tick >= 0:
			p1 = {"x": 0, "y": 0, "buttons": 1 if t % 2 == 0 else 0}
			p2 = {"x": 0, "y": 0, "buttons": 1 if t % 2 == 0 else 0}
		var hold_crouch: bool = crouch and contact_tick < 0
		if hold_crouch:
			p1 = {"x": 0, "y": 1, "buttons": p1.buttons}
		game.step([p1, p2])
		if contact_tick < 0:
			for event in game.events:
				if event.type == ("block" if blocked else "hit") and int(event.target) == 1:
					contact_tick = t
					k = int(game.state.fighters[0].move_frame) - int(m.startup)
		else:
			var f0: Dictionary = game.state.fighters[0]
			var f1: Dictionary = game.state.fighters[1]
			if attacker_start < 0 and f0.state == "attack" and f0.move in ["a", "crouch_a"] and int(f0.move_frame) == 1:
				attacker_start = t
			if defender_start < 0 and f1.state == "attack" and f1.move in ["a", "crouch_a"] and int(f1.move_frame) == 1:
				defender_start = t
			if attacker_start >= 0 and defender_start >= 0:
				break
	var label := "%s/%s on %s" % [id, move, "block" if blocked else "hit"]
	if contact_tick < 0:
		_fail(label + " never connected (gap %d px)" % gap)
		return
	if attacker_start < 0 or defender_start < 0:
		_fail(label + " could not measure recovery")
		return
	measured += 1
	var stun: int = int(m.blockstun if blocked else m.hitstun)
	var expected: int = stun - int(m.active) - int(m.recovery) + k
	var actual: int = defender_start - attacker_start
	if actual != expected:
		_fail("%s measured %+d but the solver predicts %+d (k=%d)" % [label, actual, expected, k])
	var band = BANDS[_class_of(move)][1 if blocked else 0]
	if band != null:
		var first_frame: int = stun - int(m.active) - int(m.recovery) + 1
		if first_frame < int(band[0]) or first_frame > int(band[1]):
			_fail("%s first-frame advantage %+d outside %s" % [label, first_frame, str(band)])

func _fail(message: String) -> void:
	failures += 1
	push_error(message)
