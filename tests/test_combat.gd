extends SceneTree
const Combat = preload("res://core/combat.gd")
const AI = preload("res://characters/ai.gd")
const H = preload("res://tests/helpers.gd")
var count := 0
var failures := 0

func check(value: bool, label: String) -> void:
	count += 1
	if not value:
		failures += 1
		push_error("FAIL: " + label)
	else:
		print("PASS: " + label)

func neutral() -> Dictionary:
	return {"x": 0, "y": 0, "buttons": 0}

func full(g, i: int) -> int:
	return int(g.state.fighters[i].max_hp)

func close_game(gap: int = 80):
	return H.game(["cinder", "cinder"], gap)

func _initialize() -> void:
	_basics()
	_movement()
	_throws()
	_juggles_and_knockdowns()
	_v2_rules()
	_determinism()
	var g = Combat.new()
	var start := Time.get_ticks_usec()
	for t in range(10000):
		if g.state.over: g = Combat.new()
		g.step([AI.input_for(g.state, 0), AI.input_for(g.state, 1)])
	print("BENCHMARK 10000 ticks usec=", Time.get_ticks_usec() - start)
	print("RESULT ", count - failures, "/", count, " passed")
	quit(1 if failures else 0)

func _basics() -> void:
	var g = Combat.new()
	for t in range(300): g.step([{"x": -1}, {"x": 1}])
	check(g.state.fighters[0].x >= Combat.STAGE_LEFT and g.state.fighters[1].x <= Combat.STAGE_RIGHT, "stage boundaries")
	check(absi(int(g.state.fighters[0].x - g.state.fighters[1].x)) <= Combat.MAX_SEPARATION, "fighters cannot walk further apart than one screen")
	g = close_game()
	g.step([{"buttons": 1}, neutral()])
	for t in range(3): g.step([neutral(), neutral()])
	check(g.state.fighters[1].hp == full(g, 1), "startup has no hitbox")
	g.step([neutral(), neutral()])
	check(g.state.fighters[1].hp == full(g, 1) - 35, "first active frame deals the configured 35 damage")
	var x = g.state.fighters[0].x
	var frame = g.state.fighters[0].move_frame
	g.step([{"x": 1}, neutral()])
	check(g.state.fighters[0].x == x and g.state.fighters[0].move_frame == frame, "hitstop freezes movement and move frame")
	H.run(g, 40)
	check(g.state.fighters[1].hp == full(g, 1) - 35, "one hit per attack")
	g = close_game()
	for t in range(6): g.step([{"buttons": 1 if t == 0 else 0}, {"x": 1}])
	check(g.state.fighters[1].hp == full(g, 1) and g.state.fighters[1].state == "block", "hold back blocks a mid")
	g = close_game()
	for t in range(10): g.step([{"y": 1, "buttons": 2 if t == 0 else 0}, {"x": 1}])
	check(g.state.fighters[1].hp < full(g, 1), "crouching light kick is a low that beats standing guard")
	g = close_game()
	for t in range(10): g.step([{"y": 1, "buttons": 2 if t == 0 else 0}, {"x": 1, "y": 1}])
	check(g.state.fighters[1].hp == full(g, 1), "crouching guard blocks lows")
	g = close_game()
	for t in range(10): g.step([{"buttons": 2 if t == 0 else 0}, {"x": 1, "y": 1}])
	check(g.state.fighters[1].hp == full(g, 1) and g.data[0].moves.b.level == "mid", "standing light kick is a mid blocked low")
	g = close_game(100)
	for t in range(24): g.step([{"buttons": 8 if t == 0 else 0}, {"x": 1, "y": 1}])
	check(g.state.fighters[1].hp < full(g, 1), "standing heavy kick is an overhead that beats crouching guard")
	g = close_game(100)
	for t in range(24): g.step([{"buttons": 8 if t == 0 else 0}, {"x": 1}])
	check(g.state.fighters[1].hp == full(g, 1), "standing guard blocks the overhead")
	g = close_game()
	for t in range(5): g.step([{"buttons": 1 if t == 0 else 0}, {"buttons": 1 if t == 0 else 0}])
	check(g.state.fighters[0].hp < full(g, 0) and g.state.fighters[1].hp < full(g, 1), "simultaneous attacks trade")
	g = Combat.new()
	H.qcf(g, 1)
	check(g.state.fighters[0].move == "special", "236+LP motion")
	g = Combat.new()
	g.state.fighters[0].meter = 1000
	H.double_qcf(g, 4)
	check(g.state.fighters[0].move == "super" and g.state.fighters[0].meter == 0, "236236+HP super spends one bar")
	g = close_game()
	for t in range(5): g.step([{"buttons": 1 if t == 0 else 0}, neutral()])
	H.qcf(g, 1)
	H.run(g, 10)
	check(g.state.fighters[0].move == "special", "confirmed normal cancels into a special buffered during hitstop")
	g = close_game()
	g.state.fighters[0].stun = 3
	g.state.fighters[0].state = "hit"
	g.step([{"buttons": 1}, neutral()])
	H.run(g, 3)
	check(g.state.fighters[0].move == "a", "input buffer survives the end of stun")
	g = Combat.new()
	g.state.fighters[0].x = 80000
	g.state.fighters[1].x = 50000
	g.step([neutral(), neutral()])
	check(g.state.fighters[0].facing == -1 and g.state.fighters[1].facing == 1, "facing updates after side switch")
	g = close_game()
	for t in range(100): g.step([{"x": 1}, {"x": -1}])
	check(absi(g.state.fighters[0].x - g.state.fighters[1].x) >= Combat.PUSHBOX, "pushboxes prevent grounded crossing")
	g = close_game()
	g.state.fighters[1].hp = 1
	for t in range(5): g.step([{"buttons": 1 if t == 0 else 0}, neutral()])
	check(g.state.over and g.state.winner == 0, "KO resolves winner")
	g = Combat.new()
	g.state.time = 1
	g.step([neutral(), neutral()])
	check(g.state.over and g.state.winner == -1, "timeout draw")

func _movement() -> void:
	var g = Combat.new()
	g.step([{"y": -1}, neutral()])
	check(g.state.fighters[0].state == "prejump", "four frame jump startup")
	var apex := 0
	var air := 0
	for t in range(80):
		g.step([{"y": -1}, neutral()])
		apex = mini(apex, int(g.state.fighters[0].y))
		if g.state.fighters[0].y < 0: air += 1
	check(g.state.fighters[0].y == 0 and -apex >= 15000 and air >= 40 and air <= 48, "full jump peaks above 150 px and lasts ~44 ticks (apex=%d air=%d)" % [-apex, air])
	var hop = Combat.new()
	hop.step([{"y": -1}, neutral()])
	var hop_apex := 0
	for t in range(60):
		hop.step([neutral(), neutral()])
		hop_apex = mini(hop_apex, int(hop.state.fighters[0].y))
	check(hop_apex > apex, "tapped jump is a short hop")
	g = Combat.new()
	g.step([{"x": 1}, neutral()])
	g.step([neutral(), neutral()])
	g.step([{"x": 1}, neutral()])
	check(g.state.fighters[0].state == "run", "double forward runs")
	g = Combat.new()
	var start_x: int = g.state.fighters[0].x
	for t in range(20): g.step([{"x": 1}, neutral()])
	var forward: int = int(g.state.fighters[0].x) - start_x
	g = Combat.new()
	for t in range(20): g.step([{"x": -1}, neutral()])
	var back: int = start_x - int(g.state.fighters[0].x)
	check(back < forward and back * 10 >= forward * 7, "walking back is about 80%% of forward speed (%d vs %d)" % [back, forward])
	g = Combat.new()
	g.step([{"buttons": 3}, neutral()])
	check(g.state.fighters[0].state == "evade" and g.state.fighters[0].invulnerable > 0, "LP+LK roll starts invulnerable")
	H.run(g, Combat.ROLL_INVULN + 1)
	check(g.state.fighters[0].state == "evade" and g.state.fighters[0].invulnerable == 0, "roll recovery is punishable")
	g = Combat.new(["vale", "cinder"], {"spawn": [640, 820]})
	var bd_start: int = g.state.fighters[0].x
	g.step([{"x": -1}, neutral()])
	g.step([neutral(), neutral()])
	g.step([{"x": -1}, neutral()])
	check(g.state.fighters[0].state == "backdash" and int(g.state.fighters[0].invulnerable) == Combat.BACKDASH_INVULN, "double back backdashes with 6 invulnerable frames")
	H.run(g, Combat.BACKDASH_TICKS + 2)
	var travelled: int = bd_start - int(g.state.fighters[0].x)
	check(g.state.fighters[0].state == "idle" and travelled >= 14000 and travelled <= 16000, "backdash covers ~150 px (%d)" % travelled)

func _throws() -> void:
	var g = close_game()
	for t in range(7): g.step([{"x": 1, "buttons": 4 if t == 0 else 0}, neutral()])
	check(g.state.fighters[1].state == "thrown" and g.state.fighters[0].state == "throw_hold", "forward HP starts the scripted close throw")
	check(int(g.state.fighters[1].throw_tech_window) <= Combat.TECH_WINDOW and Combat.TECH_WINDOW == 12, "throw tech window is 12 ticks")
	g.step([neutral(), {"buttons": 4}])
	check(g.state.fighters[1].state == "block" and g.state.fighters[1].hp == full(g, 1), "HP breaks the close throw inside the window")
	g = close_game()
	var throw_total := 0
	for stage in g.data[0].moves.throw.throw_script.stages: throw_total += int(stage.damage)
	var grabbed := -1
	for t in range(160):
		g.step([{"x": 1, "buttons": 4 if t == 0 else 0}, {"buttons": 4} if grabbed >= 0 and t == grabbed + 30 else neutral()])
		if grabbed < 0 and g.state.fighters[1].state == "thrown": grabbed = t
		if g.state.fighters[1].state == "down": break
	check(g.state.fighters[1].state == "down" and g.state.fighters[1].hp == full(g, 1) - throw_total and throw_total == 130, "late tech fails; the throw deals 130 and knocks down")
	g = close_game()
	var p1_x: int = g.state.fighters[0].x
	for t in range(160):
		g.step([{"x": -1, "buttons": 4 if t == 0 else 0}, neutral()])
		if g.state.fighters[1].state == "down": break
	check((int(g.state.fighters[1].x) < p1_x) != bool(g.data[0].moves.throw.throw_script.end_swap), "back HP throws the opponent to the other side")
	g = H.game(["cinder", "vale"], 300)
	g.step([{"x": 1, "buttons": 4}, neutral()])
	check(g.state.fighters[0].move == "c", "out of range, forward HP is a heavy punch")
	var whiff = close_game()
	whiff.state.fighters[1].throw_immune = 30
	whiff.step([{"x": 1, "buttons": 4}, neutral()])
	var busy := 0
	for t in range(60):
		whiff.step([neutral(), neutral()])
		if whiff.state.fighters[0].state == "attack": busy += 1
	check(whiff.state.fighters[0].move == "" and busy >= 33, "a whiffed throw has long recovery (%d ticks)" % busy)
	g = H.game(["atlas", "nox"], 90)
	H.qcf(g, 1, {"x": 1})
	H.run(g, 8, neutral(), {"x": 1})
	check(g.state.fighters[1].hp < full(g, 1), "command throw defeats guard")
	g = close_game()
	for t in range(7): g.step([{"x": 1, "buttons": 4 if t == 0 else 0}, {"x": -1, "buttons": 4 if t == 0 else 0}])
	check(g.state.fighters[0].hp == full(g, 0) and g.state.fighters[1].hp == full(g, 1) and g.state.fighters[0].throw_immune > 0, "simultaneous throws tech without side advantage")

func _knockdown_length(press: bool) -> int:
	var g = close_game(110)
	g.step([{"y": 1, "buttons": 8}, neutral()])
	var down_ticks := 0
	var started := false
	for t in range(140):
		var p2 := neutral()
		if started and down_ticks == 3 and press: p2 = {"buttons": 1}
		g.step([neutral(), p2])
		if g.state.fighters[1].state == "down":
			started = true
			down_ticks += 1
		elif started:
			break
	return down_ticks

func _juggles_and_knockdowns() -> void:
	var normal := _knockdown_length(false)
	var quick := _knockdown_length(true)
	check(normal >= Combat.KNOCKDOWN_TICKS and normal - quick == Combat.QUICK_RISE_SAVE, "a button early in knockdown rises 16 ticks sooner (%d -> %d)" % [normal, quick])
	# CINDER's rising special launches: the victim stays in air_hit until landing, then is knocked down.
	var g = close_game(90)
	H.qcf(g, 1)
	var launched := false
	for t in range(20):
		g.step([neutral(), neutral()])
		if g.state.fighters[1].state == "air_hit": launched = true
	check(launched, "rising special launches into an air hit state")
	H.run_until(g, func(gm): return gm.state.fighters[1].state != "air_hit", 120)
	check(g.state.fighters[1].state == "down", "a launched victim lands in knockdown")
	# Juggle limit: after three extra juggle hits the next attack passes through.
	g = close_game(90)
	var victim: Dictionary = g.state.fighters[1]
	victim.state = "air_hit"
	victim.y = -12000
	victim.vy = -200
	victim.juggle = Combat.JUGGLE_LIMIT
	victim.air_knockdown = true
	g.state.fighters[0].x = int(victim.x) - 8000
	g.step([{"buttons": 4}, neutral()])
	var juggle_hp: int = int(victim.hp)
	H.run(g, 12)
	check(g.state.fighters[1].hp == juggle_hp, "juggle limit: a 4th juggle hit whiffs")
	# Air-to-air: a jumping victim hit by a light lands on its feet (air reset), not in knockdown.
	g = close_game(90)
	g.state.fighters[1].state = "jump"
	g.state.fighters[1].y = -6000
	g.state.fighters[1].vy = 100
	g.step([{"buttons": 4}, neutral()])
	var states: Dictionary = {}
	for t in range(100):
		g.step([neutral(), neutral()])
		states[g.state.fighters[1].state] = true
	check(states.has("air_hit") and states.has("land") and not states.has("down"), "air reset: a single air hit lands without knockdown")

func _v2_rules() -> void:
	var g = Combat.new()
	g.state.fighters[0].meter = 1000
	g.step([{"buttons": 6}, neutral()])
	check(g.state.fighters[0].meter == 1000, "v2 removed burst: LK+HP spends no meter")
	g = Combat.new()
	var plain = Combat.new()
	for t in range(40):
		var extra := {"x": 1 if t < 20 else 0, "y": 0, "buttons": 4 if t == 21 else 0, "cheat": (t % 3) + 1, "macro": (t % 3) + 1}
		g.step([extra, neutral()])
		plain.step([{"x": extra.x, "y": 0, "buttons": extra.buttons}, neutral()])
	check(JSON.stringify(g.snapshot()) == JSON.stringify(plain.snapshot()), "protocol v2 ignores legacy cheat/macro input keys")
	# Chords are presses, not held buttons.
	g = Combat.new()
	g.step([{"buttons": 1}, neutral()])
	H.run(g, 20, {"buttons": 1})
	g.step([{"buttons": 3}, neutral()])
	check(g.state.fighters[0].state != "evade", "holding LP then pressing LK later is not a roll")
	g = Combat.new()
	g.step([{"buttons": 1}, neutral()])
	g.step([{"buttons": 1}, neutral()])
	g.step([{"buttons": 3}, neutral()])
	check(g.state.fighters[0].state == "evade", "LP then LK within 3 ticks rolls")
	g = Combat.new()
	g.step([{"buttons": 1}, neutral()])
	H.run(g, 4, {"buttons": 1})
	g.step([{"buttons": 3}, neutral()])
	check(g.state.fighters[0].state != "evade", "a 5-tick gap between LP and LK is two normals")
	# Air LK is its own overhead, not the grounded low kick.
	g = close_game(100)
	g.step([{"y": -1}, neutral()])
	H.run(g, 8)
	g.step([{"buttons": 2}, neutral()])
	check(g.state.fighters[0].move == "air_b" and g.data[0].moves.air_b.level == "overhead", "air LK performs air_b")
	# Chip: specials chip 1/8 but cannot KO; supers chip 1/4 and can.
	g = H.game(["cinder", "vale"], 110)
	g.state.fighters[1].hp = 1
	H.qcf(g, 4, {"x": 1})
	H.run(g, 30, neutral(), {"x": 1})
	check(g.state.fighters[1].hp == 1 and not g.state.over, "special chip cannot finish the round")
	g = H.game(["cinder", "vale"], 110)
	H.qcf(g, 4, {"x": 1})
	H.run(g, 30, neutral(), {"x": 1})
	var chip: int = full(g, 1) - int(g.state.fighters[1].hp)
	check(chip == int(g.data[0].moves.special_alt.damage) / 8, "special chip is 1/8 damage (%d)" % chip)
	g = H.game(["vale", "cinder"], 100)
	g.state.fighters[0].meter = 1000
	g.state.fighters[1].hp = 5
	H.double_qcf(g, 4, {"x": 1})
	H.run(g, 60, neutral(), {"x": 1})
	check(g.state.over and g.state.winner == 0, "super chip can finish the round")
	# Damage scaling: the third hit of a combo deals 80%.
	g = close_game()
	g.state.fighters[1].combo = 2
	g.state.fighters[1].state = "hit"
	g.state.fighters[1].stun = 30
	g.step([{"buttons": 1}, neutral()])
	H.run(g, 4)
	check(g.state.fighters[1].hp == full(g, 1) - 35 * 80 / 100, "third combo hit is scaled to 80%")
	# Counter hit: +10% damage and extra hitstun against a move in startup.
	g = close_game(100)
	var normal = close_game(100)
	g.state.fighters[1].state = "attack"
	g.state.fighters[1].move = "d"
	g.state.fighters[1].move_frame = 1
	g.step([{"buttons": 1}, neutral()])
	normal.step([{"buttons": 1}, neutral()])
	H.run(g, 4)
	H.run(normal, 4)
	check(g.state.fighters[1].hp == full(g, 1) - 35 * 110 / 100 and int(g.state.fighters[1].stun) == int(normal.state.fighters[1].stun) + Combat.COUNTER_STUN.light, "counter hit adds 10% damage and 2 hitstun")
	# Hit events carry a contact point inside the hurtbox for effects.
	g = close_game()
	var point := Vector2.ZERO
	for t in range(6):
		g.step([{"buttons": 1 if t == 0 else 0}, neutral()])
		for event in g.events:
			if event.type == "hit": point = Vector2(event.x, event.y)
	check(g.hurtbox(1).grow(2.0).has_point(point), "hit events report the contact point")

func _determinism() -> void:
	var g = Combat.new()
	var inputs: Array = []
	for t in range(300):
		var pair := [AI.input_for(g.state, 0), AI.input_for(g.state, 1)]
		inputs.append(pair)
		g.step(pair)
	var serialized: String = JSON.stringify(g.snapshot())
	var h = Combat.new()
	for pair in inputs: h.step(pair)
	check(JSON.stringify(h.snapshot()) == serialized, "input replay deterministic")
	var restored = Combat.new()
	restored.restore(JSON.parse_string(serialized))
	for t in range(100):
		var pair := [AI.input_for(g.state, 0), AI.input_for(g.state, 1)]
		g.step(pair)
		restored.step(pair)
	check(JSON.stringify(g.snapshot()) == JSON.stringify(restored.snapshot()), "JSON snapshot restore reproduces future")
	g = Combat.new(["atlas", "vale"], {"training": true})
	g.state.fighters[1].hp = 100
	for t in range(100): g.step([neutral(), neutral()])
	check(g.state.time == 5940 and g.state.fighters[1].hp == full(g, 1) and g.state.fighters[0].meter == 3000, "training infinite timer, resources and idle healing")
	var training_restore = Combat.new()
	training_restore.restore(JSON.parse_string(JSON.stringify(g.snapshot())))
	training_restore.step([neutral(), neutral()])
	g.step([neutral(), neutral()])
	check(JSON.stringify(g.snapshot()) == JSON.stringify(training_restore.snapshot()), "training rules preserved in serialized state")
