extends SceneTree

const Combat = preload("res://core/combat.gd")
const MatchReview = preload("res://ui/match_review.gd")
const H = preload("res://tests/helpers.gd")
const NEUTRAL := {"x": 0, "y": 0, "buttons": 0}
const REQUIRED_MOVES := [
	"a", "b", "c", "d", "crouch_a", "crouch_b", "crouch_c", "crouch_d", "air_a", "air_b", "air_c", "air_d", "throw",
	"special", "special_alt", "special_3", "super", "climax",
]
# Systems removed in v2: none of these keys may appear in generated character data.
const FORBIDDEN_KEYS := ["chain_map", "auto_chain", "always_chain", "always_flurry", "grounded_chain", "combo_keys", "combo_hint", "ranged_move", "taunt_line", "flurry_repeats", "lock_close"]
const REMOVED_MOVES := [
	"combo_bridge", "combo_ender", "super_2", "climax_2", "climax_3", "rush_fist", "rush_fist_2", "rush_fist_3",
	"rush_kick", "rush_kick_2", "rush_kick_3", "cheat_o", "cheat_o_2", "cheat_o_3", "cheat_o_4", "cheat_p", "cheat_p_2",
	"cheat_l", "cheat_l_2", "cheat_l_3", "sig_throw", "ranged", "taunt",
]
var failures := 0

func _initialize() -> void:
	_check_schema_all()
	_check_chains()
	_check_crouch_kicks()
	_check_supers()
	_check_motion_shortcuts()
	_check_meter_economy()
	_check_cinder()
	_check_vale()
	_check_atlas()
	_check_nox()
	_check_waves()
	_check_kofi_guard()
	_check_olga_hybrid()
	_check_mateo_flyer()
	_check_bianca_reach()
	_check_scripted_throws()
	_check_special3_and_traits()
	_check_spacing()
	_check_projectile_clash()
	_check_review_and_rivals()
	print("STYLE_QA failures=", failures)
	quit(1 if failures else 0)

func _check_schema_all() -> void:
	_require(Combat.ROSTER.size() == 20, "canonical roster has 20 fighters")
	for id in Combat.ROSTER + ["ember"]:
		var game = Combat.new([id, "cinder"])
		var def: Dictionary = game.data[0]
		_require(def.id == id and def.has("role") and def.has("style") and def.has("weapon"), id + " has core profile fields")
		_require(def.has("ai_distance") and def.has("ai_profile") and def.has("climax_name") and def.has("back_speed") and def.has("jump_speed"), id + " has AI, climax and v2 movement metadata")
		for mname in REQUIRED_MOVES:
			_require(def.moves.has(mname), id + " defines move " + mname)
		for mname in REMOVED_MOVES:
			_require(not def.moves.has(mname), id + " no longer defines removed move " + mname)
		for key in FORBIDDEN_KEYS:
			_require(not def.has(key), "%s profile has no removed key %s" % [id, key])
			for mname in def.moves:
				_require(not def.moves[mname].has(key), "%s/%s has no removed key %s" % [id, mname, key])
		_require(def.moves.throw.has("throw_script") and def.moves.throw.kind == "throw", id + " close throw plays a scripted choreography")
		_require(def.moves.climax.has("cinematic") and def.moves.climax.has("invuln"), id + " climax is an invulnerable cinematic")
		var climax_ticks: int = int(def.moves.climax.startup)
		for st in def.moves.climax.cinematic.stages:
			climax_ticks += int(st.frames)
		_require(climax_ticks <= 100, "%s climax lasts %d ticks (<= 100)" % [id, climax_ticks])
		_require(def.moves.b.level == "mid" and def.moves.crouch_b.level == "low" and def.moves.d.level == "overhead", id + " uses standard high / low levels")

func _check_chains() -> void:
	# Light -> heavy -> special chains need a press per hit (nothing continues on its own).
	var game = H.game(["cinder", "vale"], 90)
	game.step([{"y": 1, "buttons": 1}, NEUTRAL])
	var stage := 0
	var moves_seen: Array = []
	for t in range(80):
		var input := {"y": 1} if stage < 2 else NEUTRAL
		var f0: Dictionary = game.state.fighters[0]
		if f0.state == "attack" and f0.confirmed and game.state.hitstop == 0:
			if stage == 0 and f0.move == "crouch_a":
				input = {"y": 1, "buttons": 2}
				stage = 1
			elif stage == 1 and f0.move == "crouch_b":
				input = {"y": 1, "buttons": 4}
				stage = 2
		game.step([input, NEUTRAL])
		for event in game.events:
			if event.type == "move_start" and int(event.target) == 0:
				moves_seen.append(event.move)
	_require(moves_seen == ["crouch_b", "crouch_c"] and game.state.fighters[1].hp < int(game.state.fighters[1].max_hp),
		"crouch LP -> crouch LK -> crouch HP chains with one press per hit (%s, hp %d, combo %d)" % [str(moves_seen), game.state.fighters[1].hp, game.state.fighters[1].combo])
	game = H.game(["cinder", "vale"], 90)
	game.step([{"buttons": 1}, NEUTRAL])
	var auto := false
	for t in range(60):
		game.step([NEUTRAL, NEUTRAL])
		for event in game.events:
			if event.type == "move_start" and int(event.target) == 0:
				auto = true
	_require(not auto, "a confirmed light does not continue into anything without input")

func _check_crouch_kicks() -> void:
	for id in ["cinder", "vale", "atlas", "nox", "jin", "bianca"]:
		var probe = Combat.new([id, "cinder"])
		var game = H.game([id, "cinder"], H.reach_gap(probe, "crouch_b"))
		game.step([{"y": 1, "buttons": 2}, NEUTRAL])
		_require(game.state.fighters[0].move == "crouch_b" and game.hurtbox(0).size.y == float(Combat.CROUCH_HEIGHT), id + " S+J triggers low crouch_b")
		for tick in range(16):
			game.step([{"y": 1}, {"x": 1} if tick >= int(probe.data[0].moves.crouch_b.startup) - 2 else NEUTRAL])
		_require(game.state.fighters[1].hp < int(game.state.fighters[1].max_hp), id + " crouch_b beats standing guard")
		game = H.game([id, "cinder"], H.reach_gap(probe, "crouch_d"))
		game.step([{"y": 1, "buttons": 8}, NEUTRAL])
		_require(game.state.fighters[0].move == "crouch_d", id + " S+K triggers low crouch_d sweep")
		for tick in range(24):
			game.step([{"y": 1}, {"x": 1} if tick >= int(probe.data[0].moves.crouch_d.startup) - 2 else NEUTRAL])
		_require(game.state.fighters[1].hp < int(game.state.fighters[1].max_hp) and game.state.fighters[1].state == "down", id + " crouch_d sweep beats standing guard and knocks down")

func _check_supers() -> void:
	# 1. 236236+HP with one bar fires the multi-hit super and spends exactly 1000 meter.
	var game = H.game(["vale", "atlas"], 110)
	game.state.fighters[0].meter = 1000
	H.double_qcf(game, 4)
	_require(game.state.fighters[0].move == "super" and game.state.fighters[0].meter == 0, "236236+HP fires the 1-bar super and spends 1000 meter")
	var max_combo := 0
	for tick in range(140):
		game.step([NEUTRAL, NEUTRAL])
		max_combo = maxi(max_combo, int(game.state.fighters[1].combo))
	_require(max_combo >= 4, "rush super lands its multi-hit barrage (combo=%d)" % max_combo)
	# 2. Without meter the super does not fire.
	game = H.game(["vale", "atlas"], 110)
	H.double_qcf(game, 4)
	_require(game.state.fighters[0].move != "super", "super needs one full bar")
	# 3. 236236+HK with two bars fires the climax; on hit it plays the cinematic.
	game = H.game(["cinder", "atlas"], 120)
	game.state.fighters[0].meter = 2000
	H.double_qcf(game, 8)
	_require(game.state.fighters[0].move == "climax" and game.state.fighters[0].meter == 0, "236236+HK fires the 2-bar climax")
	var cinematic := false
	var finished := -1
	for tick in range(220):
		game.step([NEUTRAL, NEUTRAL])
		for event in game.events:
			if event.type == "climax_start": cinematic = true
			if event.type == "climax_end": finished = tick
	var dealt: int = int(game.data[1].health) - int(game.state.fighters[1].hp)
	_require(cinematic and finished > 0 and dealt >= 330 and dealt <= 440, "climax cinematic lands (dmg=%d ends at %d)" % [dealt, finished])
	# 4. A blocked climax does not start the cinematic and only chips 1/4.
	game = H.game(["cinder", "atlas"], 120)
	game.state.fighters[0].meter = 2000
	H.double_qcf(game, 8, {"x": 1})
	var leaked := false
	for tick in range(80):
		game.step([NEUTRAL, {"x": 1}])
		leaked = leaked or H.saw_event(game, "climax_start")
	var chip: int = int(game.data[1].health) - int(game.state.fighters[1].hp)
	_require(not leaked and chip == int(game.data[0].moves.climax.damage) / 4, "blocked climax only chips (%d)" % chip)
	# 5. Climax startup is invulnerable: a jab during startup passes through.
	game = H.game(["cinder", "vale"], 90)
	game.state.fighters[0].meter = 2000
	for input in [{"y": 1}, {"x": 1, "y": 1}, {"x": 1}, {"y": 1}, {"x": 1, "y": 1}]:
		game.step([input, NEUTRAL])
	game.step([{"x": 1, "buttons": 8}, {"buttons": 1}])
	H.run(game, 4)
	_require(game.state.fighters[0].hp == int(game.state.fighters[0].max_hp), "climax startup is invulnerable")

func _check_motion_shortcuts() -> void:
	var game = H.game(["cinder", "vale"], 120)
	for inp in [{"y": 1}, {"x": 1, "buttons": 1}]:
		game.step([inp, NEUTRAL])
	_require(game.state.fighters[0].move == "special", "fast keyboard [2,6]+LP triggers special")
	game = H.game(["vale", "cinder"], 260)
	for inp in [{"x": 1}, NEUTRAL, {"x": 1}, {"x": 1}, {"x": 1, "buttons": 8}]:
		game.step([inp, NEUTRAL])
	_require(game.state.fighters[0].move == "d", "pressing HK while running performs the normal heavy kick")

func _check_meter_economy() -> void:
	var game = H.game(["cinder", "cinder"], 80)
	for tick in range(6):
		game.step([{"buttons": 1 if tick == 0 else 0}, NEUTRAL])
	_require(int(game.state.fighters[0].meter) == Combat.METER_HIT and int(game.state.fighters[1].meter) == Combat.METER_DEFEND_HIT, "light hit meter gain is 70/50 (got %d/%d)" % [int(game.state.fighters[0].meter), int(game.state.fighters[1].meter)])
	game = Combat.new(["vale", "atlas"], {"training": true, "refill_meter": false, "initial_meter": 1000, "spawn": H.spawn(110)})
	H.double_qcf(game, 4)
	H.run(game, 5)
	_require(game.state.fighters[0].move == "super" and int(game.state.fighters[0].meter) == 0, "training without infinite meter spends real meter")
	game = Combat.new(["vale", "atlas"], {"training": true, "initial_meter": 0})
	_require(int(game.state.fighters[0].meter) == 0, "training honours initial_meter=0")

func _check_cinder() -> void:
	var game = H.game(["cinder", "vale"], 85)
	var shield := false
	for tick in range(20):
		game.step([{"buttons": 4 if tick == 0 else 0}, {"buttons": 1 if tick == 2 else 0}])
		shield = shield or H.saw_event(game, "shield")
	_require(shield and game.state.fighters[0].hp == int(game.state.fighters[0].max_hp), "Cinder shoulder braces against an incoming mid")
	game = H.game(["cinder", "vale"], 85)
	for tick in range(16):
		game.step([{"buttons": 4 if tick == 0 else 0}, {"y": 1, "buttons": 2 if tick == 1 else 0}])
	_require(game.state.fighters[0].hp < int(game.state.fighters[0].max_hp), "a low attack bypasses the shoulder guard")

func _check_vale() -> void:
	var game = H.game(["vale", "cinder"], 85)
	game.step([{"y": 1, "buttons": 1}, NEUTRAL])
	H.run(game, 3, {"y": 1})
	game.step([{"y": 1, "buttons": 4}, NEUTRAL])
	var cancelled := false
	for tick in range(15):
		game.step([{"y": 1}, NEUTRAL])
		cancelled = cancelled or game.events.any(func(event):
			return event.type == "move_start" and event.move == "crouch_c" and event.cancelled_from == "crouch_a")
	_require(cancelled, "Vale converts crouching light into crouching heavy")

func _check_atlas() -> void:
	var game = H.game(["atlas", "vale"], 112)
	game.step([{"buttons": 4}, NEUTRAL])
	H.run(game, 14)
	_require(game.state.fighters[1].state == "down" and game.state.fighters[1].hp < int(game.state.fighters[1].max_hp), "Atlas heavy knocks a grounded opponent down")
	game = H.game(["atlas", "vale"], 112)
	game.step([{"buttons": 4}, NEUTRAL])
	for tick in range(14):
		game.step([NEUTRAL, {"x": 1} if tick > 8 else NEUTRAL])
	_require(game.state.fighters[1].state != "down" and game.state.fighters[1].hp == int(game.state.fighters[1].max_hp), "a blocked Atlas heavy cannot knock down and deals no chip")

func _check_nox() -> void:
	for gap in [72, 232]:
		var game = H.game(["nox", "cinder"], gap)
		game.step([{"buttons": 4}, NEUTRAL])
		H.run(game, 24)
		_require((game.state.fighters[1].hp < int(game.state.fighters[1].max_hp)) == (gap > 150), "Nox point thrust rewards range and has a close blind spot (gap %d)" % gap)

func _check_waves() -> void:
	for id in ["akira", "tariq"]:
		var game = H.game([id, "cinder"], 320)
		H.qcf(game, 1)
		var spawned := false
		for tick in range(40):
			game.step([NEUTRAL, NEUTRAL])
			if game.state.waves.size() == 1:
				spawned = true
		_require(spawned and game.state.fighters[1].hp < int(game.state.fighters[1].max_hp), id + " special wave travels and hits at range")

func _check_kofi_guard() -> void:
	var game = H.game(["kofi", "cinder"], 80)
	game.step([{"y": 1}, {"buttons": 1}])
	game.step([{"x": 1, "y": 1}, NEUTRAL])
	game.step([{"x": 1, "buttons": 4}, NEUTRAL])
	var shielded := false
	for tick in range(12):
		game.step([NEUTRAL, NEUTRAL])
		shielded = shielded or H.saw_event(game, "shield")
	_require(shielded and game.state.fighters[0].hp == game.data[0].health, "Kofi slip counter guards an incoming mid strike")

func _check_olga_hybrid() -> void:
	var game = H.game(["olga", "cinder"], 104)
	H.qcf(game, 1)
	for tick in range(20):
		game.step([NEUTRAL, {"x": 1} if tick > 4 else NEUTRAL])
	_require(game.state.fighters[1].state == "down" and game.state.fighters[1].hp < int(game.state.fighters[1].max_hp), "Olga low ankle-pick beats standing guard and knocks down")
	game = H.game(["olga", "cinder"], 80)
	H.qcf(game, 4, {"x": 1})
	H.run(game, 12, NEUTRAL, {"x": 1})
	_require(game.state.fighters[1].hp < int(game.state.fighters[1].max_hp), "Olga command throw defeats standing guard")

func _check_mateo_flyer() -> void:
	var game = H.game(["mateo", "cinder"], 120)
	H.qcf(game, 1)
	var lifted := false
	for tick in range(30):
		game.step([NEUTRAL, {"x": 1, "y": 1}])
		if game.state.fighters[0].y < 0:
			lifted = true
	_require(lifted and game.state.fighters[1].hp < int(game.state.fighters[1].max_hp), "Mateo flying overhead lifts off and beats crouch guard")

func _check_bianca_reach() -> void:
	var game = H.game(["bianca", "cinder"], 192)
	game.step([{"buttons": 4}, NEUTRAL])
	H.run(game, 18)
	_require(game.state.fighters[1].hp < int(game.state.fighters[1].max_hp), "Bianca long palm connects at long range")

func _check_scripted_throws() -> void:
	for id in Combat.ROSTER:
		var game = H.game([id, "atlas"], 76)
		var script: Dictionary = game.data[0].moves.throw.throw_script
		var expected_stages: int = script.stages.size()
		var expected_dmg := 0
		var ticks := 0
		for st in script.stages:
			expected_dmg += int(st.damage)
			ticks += int(st.frames)
		_require(ticks <= 56, "%s throw script lasts %d ticks (<= 56)" % [id, ticks])
		var expected_swap: bool = bool(script.end_swap)
		game.step([{"x": 1, "y": 0, "buttons": 4}, NEUTRAL])
		var stage_hits := 0
		var saw_start := false
		var saw_end := false
		var copy = null
		for t in range(160):
			game.step([NEUTRAL, NEUTRAL])
			if copy != null:
				copy.step([NEUTRAL, NEUTRAL])
			for ev in game.events:
				if ev.type == "throw_start":
					saw_start = true
				elif ev.type == "hit" and int(ev.target) == 1 and String(ev.move) == "throw":
					stage_hits += 1
				elif ev.type == "throw_end":
					saw_end = true
			if copy == null and game.state.fighters[0].state == "throw_hold" and int(game.state.fighters[0].throw_stage) == 1:
				copy = Combat.new()
				copy.restore(JSON.parse_string(JSON.stringify(game.snapshot())))
		var dealt: int = int(game.data[1].health) - int(game.state.fighters[1].hp)
		var swapped: bool = int(game.state.fighters[1].x) < int(game.state.fighters[0].x)
		_require(saw_start and saw_end and stage_hits == expected_stages and dealt == expected_dmg and swapped == expected_swap,
			"%s throw failed (start=%s end=%s hits=%d/%d dmg=%d/%d swap=%s/%s)" % [id, saw_start, saw_end, stage_hits, expected_stages, dealt, expected_dmg, swapped, expected_swap])
		if copy != null:
			_require(JSON.stringify(game.snapshot()) == JSON.stringify(copy.snapshot()), id + " mid-throw snapshot restore deterministic")
		var far_g = H.game([id, "atlas"], 600)
		far_g.step([{"x": 1, "y": 0, "buttons": 4}, NEUTRAL])
		_require(far_g.state.fighters[0].move == "c", id + " far towards+HP is a heavy punch, not a throw")
	var tech_g = H.game(["kofi", "atlas"], 76)
	tech_g.step([{"x": 1, "y": 0, "buttons": 4}, NEUTRAL])
	var teched := false
	for t in range(14):
		tech_g.step([NEUTRAL, {"x": 0, "y": 0, "buttons": 4} if t == 8 else NEUTRAL])
		teched = teched or H.saw_event(tech_g, "throw_tech")
	_require(teched and tech_g.state.fighters[1].hp == tech_g.data[1].health, "throw can be teched inside the window")
	var late_g = H.game(["kofi", "atlas"], 76)
	late_g.step([{"x": 1, "y": 0, "buttons": 4}, NEUTRAL])
	var late_tech := false
	for t in range(40):
		late_g.step([NEUTRAL, {"x": 0, "y": 0, "buttons": 4} if t == 34 else NEUTRAL])
		late_tech = late_tech or H.saw_event(late_g, "throw_tech")
	_require(not late_tech, "throw cannot be teched after the window closes")

func _check_special3_and_traits() -> void:
	for id in Combat.ROSTER:
		var game = H.game([id, "cinder"], 130)
		H.qcb(game, 1)
		_require(game.state.fighters[0].move == "special_3", id + " qcb+LP triggers special_3")
	var nox_g = H.game(["akira", "nox"], 288)
	H.qcf(nox_g, 1)
	var erased := false
	for t in range(34):
		var p2 := NEUTRAL
		if t == 6: p2 = {"y": 1}
		elif t == 7: p2 = {"x": 1, "y": 1}
		elif t == 8: p2 = {"x": 1, "buttons": 1}
		nox_g.step([NEUTRAL, p2])
		erased = erased or H.saw_event(nox_g, "wave_erase")
	_require(erased and nox_g.state.fighters[1].hp == nox_g.data[1].health and nox_g.state.fighters[1].meter >= 100,
		"Nox barrier erases a projectile and awards meter")
	var ama_g = H.game(["amadou", "cinder"], 96)
	H.qcb(ama_g, 1)
	H.run(ama_g, 34)
	_require(int(ama_g.state.fighters[0].x) > int(ama_g.state.fighters[1].x) and int(ama_g.state.fighters[0].facing) == -1,
		"Amadou dust step crosses behind the opponent and updates facing")
	var bia_g = H.game(["bianca", "cinder"], 74)
	H.qcb(bia_g, 1)
	var countered := false
	for t in range(18):
		bia_g.step([NEUTRAL, {"buttons": 1} if t == 1 else NEUTRAL])
		countered = countered or H.saw_event(bia_g, "mirror_counter")
	_require(countered and bia_g.state.fighters[0].hp == bia_g.data[0].health and bia_g.state.fighters[1].hp < int(bia_g.state.fighters[1].max_hp),
		"Bianca mirror counter punishes an incoming mid strike")

func _check_spacing() -> void:
	var hit_g = H.game(["cinder", "vale"], 85)
	hit_g.step([{"buttons": 4}, NEUTRAL])
	H.run(hit_g, 16)
	var blk_g = H.game(["cinder", "vale"], 85)
	blk_g.step([{"buttons": 4}, NEUTRAL])
	for t in range(16): blk_g.step([NEUTRAL, {"x": 1} if t > 6 else NEUTRAL])
	_require(int(blk_g.state.fighters[1].x) > int(hit_g.state.fighters[1].x), "block pushback pushes the defender further than hit pushback")
	var cor_g = Combat.new(["cinder", "vale"], {"spawn": [1164, 1238]})
	var att_before: int = int(cor_g.state.fighters[0].x)
	cor_g.step([{"buttons": 4}, NEUTRAL])
	for t in range(16): cor_g.step([NEUTRAL, {"x": 1} if t > 6 else NEUTRAL])
	_require(int(cor_g.state.fighters[0].x) < att_before - 1000, "corner pushback pushes the attacker back when the defender is at the wall")

func _check_projectile_clash() -> void:
	var wc = H.game(["akira", "akira"], 448)
	for input in [{"y": 1}, {"x": 1, "y": 1}, {"x": 1, "buttons": 1}]:
		wc.step([input, {"x": -input.get("x", 0), "y": input.get("y", 0), "buttons": input.get("buttons", 0)}])
	var saw_wclash := false
	for _t in range(40):
		wc.step([NEUTRAL, NEUTRAL])
		saw_wclash = saw_wclash or H.saw_event(wc, "wave_clash")
	_require(saw_wclash and wc.state.waves.is_empty() and int(wc.state.fighters[0].hp) == int(wc.data[0].health) and int(wc.state.fighters[1].hp) == int(wc.data[1].health),
		"equal projectiles cancel on WAVE CLASH")

func _check_review_and_rivals() -> void:
	var rev = MatchReview.new()
	var g = Combat.new(["cinder", "celine"])
	g.state.fighters[0].meter = 2200
	rev.observe(g.state, [
		{"type": "hit", "target": 0, "damage": 60, "level": "low", "punish": false},
		{"type": "hit", "target": 0, "damage": 60, "level": "low", "punish": false},
		{"type": "hit", "target": 0, "damage": 90, "level": "throw", "stage": 0},
		{"type": "throw_start", "target": 0},
		{"type": "hit", "target": 1, "damage": 120, "level": "mid"},
	])
	var sum: Dictionary = rev.summarize(0, g.data[1], g.state)
	_require(int(sum.stats.low_eaten) == 2 and int(sum.stats.throws_eaten) == 2 and int(sum.stats.dmg_dealt) == 120, "MatchReview tracks stats accurately")
	_require(sum.tips.size() == 3 and ("蹲防" in String(sum.tips[0])) and ("拆投" in String(sum.tips[1])), "MatchReview produces top-3 prioritized tips: " + str(sum.tips))
	var live = MatchReview.new()
	var fight = H.game(["cinder", "vale"], 80)
	for t in range(8):
		fight.step([{"buttons": 1 if t == 0 else 0}, NEUTRAL])
		live.observe(fight.state, fight.events)
	_require(int(live.stats[0].hits) == 1 and int(live.stats[0].dmg_dealt) > 0 and int(live.stats[1].dmg_taken) > 0 and int(live.stats[0].max_combo) == 1, "MatchReview counts a real light punch hit")
	var rtable: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lore_rivals.json"))
	for pair in [["atlas", "ren"], ["kofi", "suri"], ["jin", "celine"], ["celine", "bianca"], ["mei", "luana"], ["dae", "olga"]]:
		var lines := MatchReview.rival_lines(pair[0], pair[1], rtable)
		_require(not lines[0].is_empty() and not lines[1].is_empty(), "rival pair %s vs %s has banter lines" % [pair[0], pair[1]])
	var mir := MatchReview.rival_lines("cinder", "cinder", rtable)
	_require(not mir[0].is_empty() and not mir[1].is_empty(), "mirror match returns mirror banter")
	var boss_l := MatchReview.rival_lines("cinder", "ember", rtable)
	_require(not boss_l[1].is_empty(), "Boss match returns Boss taunt intro")

func _require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
