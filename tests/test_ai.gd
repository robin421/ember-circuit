extends SceneTree
# Behaviour checks for characters/ai.gd: purity, defence, anti-air, punishing,
# hit confirms and difficulty separation.
const Combat = preload("res://core/combat.gd")
const AI = preload("res://characters/ai.gd")
const H = preload("res://tests/helpers.gd")
const NEUTRAL := {"x": 0, "y": 0, "buttons": 0}
var failures := 0

func _initialize() -> void:
	_purity()
	_overhead_defence()
	_anti_air()
	_whiff_punish()
	_confirms()
	_difficulty_gap()
	_masher()
	print("AI_QA failures=", failures)
	quit(1 if failures else 0)

func _purity() -> void:
	var g = Combat.new(["cinder", "nox"])
	var keys_ok := true
	for t in range(600):
		var pair := [AI.input_for(g.state, 0, 2, g.data), AI.input_for(g.state, 1, 0, g.data)]
		for inp in pair:
			keys_ok = keys_ok and inp.keys().size() == 3 and inp.has("x") and inp.has("y") and inp.has("buttons")
		var again := AI.input_for(g.state, 0, 2, g.data)
		keys_ok = keys_ok and JSON.stringify(again) == JSON.stringify(pair[0])
		g.step(pair)
	_require(keys_ok, "AI is a pure function that only emits x / y / buttons")

# Scripted CINDER keeps throwing standing HK overheads at a Normal AI.
func _overhead_defence() -> void:
	var blocked := 0
	var hit := 0
	for trial in range(30):
		var g = H.game(["cinder", "vale"], 130)
		H.run(g, trial * 3)
		g.state.fighters[1].move_serial = trial * 17
		for t in range(240):
			var f0: Dictionary = g.state.fighters[0]
			var p1 := {"buttons": 8 if f0.state in ["idle", "walk", "crouch"] and t % 2 == 0 else 0, "x": 0, "y": 0}
			if absi(int(f0.x - g.state.fighters[1].x)) > 15000 and f0.state in ["idle", "walk"]:
				p1 = {"x": 1, "y": 0, "buttons": 0}
			g.step([p1, AI.input_for(g.state, 1, 1, g.data)])
			for e in g.events:
				if int(e.get("target", -1)) == 1 and String(e.get("move", "")) == "d":
					if e.type == "block": blocked += 1
					elif e.type == "hit": hit += 1
	var rate: int = blocked * 100 / maxi(1, blocked + hit)
	_require(blocked + hit >= 20 and rate >= 60, "Normal AI blocks overheads (%d%% of %d)" % [rate, blocked + hit])

func _aa_rate(difficulty: int) -> int:
	var attempts := 0
	var answered := 0
	for trial in range(24):
		var g = H.game(["cinder", "atlas"], 250)
		H.run(g, trial * 5)
		g.step([{"x": 1, "y": -1}, AI.input_for(g.state, 1, difficulty, g.data)])
		var answered_this := false
		for t in range(70):
			var p1 := {"x": 1, "y": 0, "buttons": 0}
			g.step([p1, AI.input_for(g.state, 1, difficulty, g.data)])
			var f1: Dictionary = g.state.fighters[1]
			if g.state.fighters[0].y < 0 and f1.state == "attack" and f1.move in ["c", "crouch_c", "special", "special_alt", "special_3", "super"]:
				answered_this = true
		attempts += 1
		if answered_this: answered += 1
	return answered * 100 / attempts

func _anti_air() -> void:
	var easy := _aa_rate(0)
	var normal := _aa_rate(1)
	var hard := _aa_rate(2)
	_require(easy < normal and normal < hard and hard >= 60 and easy <= 40, "anti-air rate rises with difficulty (easy %d / normal %d / hard %d)" % [easy, normal, hard])

# Scripted CINDER whiffs a sweep just out of range; Hard AI punishes the recovery.
func _whiff_punish() -> void:
	var punished := 0
	for trial in range(20):
		var g = H.game(["cinder", "vale"], 225)
		H.run(g, trial * 2)
		g.state.fighters[1].move_serial = trial * 13
		g.step([{"y": 1, "buttons": 8}, NEUTRAL])
		var got := false
		for t in range(60):
			g.step([NEUTRAL, AI.input_for(g.state, 1, 2, g.data)])
			for e in g.events:
				if e.type == "hit" and int(e.target) == 0 and bool(e.get("punish", false)):
					got = true
		if got: punished += 1
	_require(punished * 100 / 20 >= 60, "Hard AI punishes a whiffed sweep (%d / 20)" % punished)

func _confirms() -> void:
	var lights := 0
	var converted := 0
	for id in ["cinder", "vale", "kofi", "mei", "rafa", "suri", "akira", "ren"]:
		var g = H.game([id, "atlas"], 90)
		for t in range(900):
			g.step([AI.input_for(g.state, 0, 2, g.data), NEUTRAL])
			for e in g.events:
				if e.type == "hit" and int(e.target) == 1 and String(e.move) in ["a", "b", "crouch_a", "crouch_b"]:
					lights += 1
				if e.type == "move_start" and int(e.target) == 0 and String(e.get("cancelled_from", "")) in ["a", "b", "crouch_a", "crouch_b"]:
					converted += 1
	_require(lights >= 10 and converted * 100 / maxi(1, lights) >= 50, "Hard AI converts light hits into chains (%d / %d)" % [converted, lights])

func _difficulty_gap() -> void:
	var pairs := [["cinder", "vale"], ["atlas", "nox"], ["kofi", "jin"], ["mei", "ren"], ["akira", "ayu"],
		["rafa", "dae"], ["celine", "bianca"], ["luana", "amadou"], ["tariq", "olga"], ["mateo", "suri"]]
	var hard_wins := 0
	var rounds := 0
	for pair in pairs:
		for side in [0, 1]:
			for seed in [0, 1]:
				var g = Combat.new(pair if side == 0 else [pair[1], pair[0]])
				while not g.state.over:
					var hard_i: int = side
					var inputs := [{}, {}]
					inputs[hard_i] = AI.input_for(g.state, hard_i, 2, g.data, seed)
					inputs[1 - hard_i] = AI.input_for(g.state, 1 - hard_i, 0, g.data, seed)
					g.step(inputs)
				rounds += 1
				if int(g.state.winner) == side: hard_wins += 1
	_require(hard_wins * 100 / rounds >= 80, "Hard beats Easy in %d of %d rounds" % [hard_wins, rounds])

# A scripted jab masher should lose most rounds against Normal.
func _masher() -> void:
	var masher_wins := 0
	var rounds := 0
	for id in ["cinder", "vale", "kofi", "mei", "rafa", "suri", "ayu", "mateo", "luana", "jin"]:
		for seed in [0, 1, 2]:
			var g = Combat.new([id, "cinder"])
			while not g.state.over:
				var f0: Dictionary = g.state.fighters[0]
				var close: bool = absi(int(f0.x - g.state.fighters[1].x)) < 12000
				var p1 := {"x": 0 if close else 1, "y": 0, "buttons": 1 if close and int(g.state.tick) % 4 == 0 else 0}
				g.step([p1, AI.input_for(g.state, 1, 1, g.data, seed)])
			rounds += 1
			if int(g.state.winner) == 0: masher_wins += 1
	_require(masher_wins * 100 / rounds <= 35, "jab mashing wins only %d of %d rounds against Normal" % [masher_wins, rounds])

func _require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
	else:
		print("PASS: ", message)
