extends SceneTree

const Combat = preload("res://core/combat.gd")
const AI = preload("res://characters/ai.gd")
const NEUTRAL := {"x": 0, "y": 0, "buttons": 0}
var failures := 0

func _initialize() -> void:
	_check_boss_phase2_and_armor()
	_check_boss_snapshot_determinism()
	_check_boss_vs_all_20()
	print("BOSS_QA failures=", failures)
	quit(1 if failures else 0)

func _check_boss_phase2_and_armor() -> void:
	var game = Combat.new(["cinder", "ember"], {"spawn": [420, 466]})
	_require(int(game.data[1].health) == 1820 and bool(game.data[1].get("is_boss", false)), "Boss ember has 1820 HP and is_boss=true")
	game.state.fighters[1].hp = 710
	game.step([{"buttons": 4}, NEUTRAL])
	var saw_p2 := false
	for _t in range(16):
		game.step([NEUTRAL, NEUTRAL])
		for ev in game.events:
			if ev.type == "boss_phase2":
				saw_p2 = true
	_require(saw_p2 and int(game.state.fighters[1].phase) == 2, "Boss enters Phase 2 at <= 50% HP")

	# Phase 2 1-hit armor absorbs incoming strike without interrupting Boss's special!
	var arm_g = Combat.new(["cinder", "ember"], {"spawn": [420, 466]})
	arm_g.state.fighters[1].hp = 600
	arm_g.state.fighters[1].phase = 2
	# Boss starts its quarter-circle special, then cinder interrupts it with a fast jab A
	for input in [{"y": 1}, {"x": -1, "y": 1}, {"x": -1, "buttons": 1}]:
		arm_g.step([NEUTRAL, input])
	arm_g.step([{"buttons": 1}, NEUTRAL])
	var absorbed := false
	var boss_stayed_attacking := false
	for _t in range(10):
		arm_g.step([NEUTRAL, NEUTRAL])
		for ev in arm_g.events:
			if ev.type == "armor_absorb" and int(ev.target) == 1:
				absorbed = true
				boss_stayed_attacking = arm_g.state.fighters[1].state == "attack"
	_require(absorbed and boss_stayed_attacking and int(arm_g.state.fighters[1].hp) < 600,
		"Boss Phase 2 armor absorbs strike, still takes damage, and keeps attacking")

func _check_boss_snapshot_determinism() -> void:
	var g = Combat.new(["cinder", "ember"])
	for _t in range(180):
		g.step([AI.input_for(g.state, 0, 1, g.data), AI.input_for(g.state, 1, 1, g.data)])
	var snap := JSON.stringify(g.snapshot())
	var copy = Combat.new()
	copy.restore(JSON.parse_string(snap))
	for _t in range(120):
		var pair := [AI.input_for(g.state, 0, 1, g.data), AI.input_for(g.state, 1, 1, g.data)]
		g.step(pair)
		copy.step(pair)
	_require(JSON.stringify(g.snapshot()) == JSON.stringify(copy.snapshot()), "Boss match snapshot/restore reproduces future identically")

func _check_boss_vs_all_20() -> void:
	var finished := 0
	for id in Combat.ROSTER:
		var g = Combat.new([id, "ember"])
		for _t in range(Combat.new().state.time + 120):
			if g.state.over:
				break
			g.step([AI.input_for(g.state, 0, 1, g.data), AI.input_for(g.state, 1, 1, g.data)])
		if g.state.over:
			finished += 1
		else:
			_require(false, "Boss vs %s did not finish" % id)
	_require(finished == 20, "Boss vs all 20 fighters finished (%d/20)" % finished)

func _require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("BOSS_QA FAIL: " + message)
