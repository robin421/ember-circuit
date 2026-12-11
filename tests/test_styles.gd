extends SceneTree

const Combat = preload("res://core/combat.gd")
const MatchReview = preload("res://ui/match_review.gd")
const NEUTRAL := {"x": 0, "y": 0, "buttons": 0}
const REQUIRED_MOVES := [
	"a", "b", "c", "d", "crouch_a", "crouch_b", "crouch_c", "crouch_d", "air_a", "air_c", "throw",
	"special", "special_alt", "special_3", "super", "climax",
]
# Systems removed in v2: none of these keys may appear in generated character data.
const FORBIDDEN_KEYS := ["chain_map", "auto_chain", "always_chain", "always_flurry", "grounded_chain", "combo_keys", "combo_hint", "ranged_move", "taunt_line"]
const REMOVED_MOVES := [
	"combo_bridge", "combo_ender", "super_2", "climax_2", "climax_3", "rush_fist", "rush_fist_2", "rush_fist_3",
	"rush_kick", "rush_kick_2", "rush_kick_3", "cheat_o", "cheat_o_2", "cheat_o_3", "cheat_o_4", "cheat_p", "cheat_p_2",
	"cheat_l", "cheat_l_2", "cheat_l_3", "sig_throw", "ranged", "taunt",
]
var failures := 0

func _initialize() -> void:
	_check_schema_all()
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
	_check_rafa_chain()
	_check_bianca_reach()
	_check_scripted_throws()
	_check_special3_and_traits()
	_check_spacing()
	_check_projectile_clash()
	_check_review_and_rivals()
	print("STYLE_QA failures=", failures)
	quit(1 if failures else 0)

func _motion(game, button: int) -> void:
	for input in [{"y": 1}, {"x": 1, "y": 1}, {"x": 1, "buttons": button}]:
		game.step([input, NEUTRAL])

func _double_motion(game, button: int, p2: Dictionary = NEUTRAL) -> void:
	for input in [{"y": 1}, {"x": 1, "y": 1}, {"x": 1}, {"y": 1}, {"x": 1, "y": 1}, {"x": 1, "buttons": button}]:
		game.step([input, p2])

func _check_schema_all() -> void:
	_require(Combat.ROSTER.size() == 20, "canonical roster has 20 fighters")
	for id in Combat.ROSTER + ["ember"]:
		var game = Combat.new([id, "cinder"])
		var def: Dictionary = game.data[0]
		_require(def.id == id and def.has("role") and def.has("style") and def.has("weapon"), id + " has core profile fields")
		_require(def.has("ai_distance") and def.has("ai_profile") and def.has("climax_name"), id + " has AI and climax metadata")
		for mname in REQUIRED_MOVES:
			_require(def.moves.has(mname), id + " defines move " + mname)
		for mname in REMOVED_MOVES:
			_require(not def.moves.has(mname), id + " no longer defines removed move " + mname)
		for key in FORBIDDEN_KEYS:
			_require(not def.has(key), "%s profile has no removed key %s" % [id, key])
			for mname in def.moves:
				_require(not def.moves[mname].has(key), "%s/%s has no removed key %s" % [id, mname, key])
		_require(def.moves.throw.has("throw_script") and def.moves.throw.kind == "throw", id + " close throw plays a scripted choreography")

func _check_crouch_kicks() -> void:
	for id in ["cinder", "vale", "atlas", "nox", "jin", "bianca"]:
		var game = Combat.new([id, "cinder"], {"spawn": [400, 452]})
		game.step([{"y": 1, "buttons": 2}, {"x": 1}])
		_require(game.state.fighters[0].move == "crouch_b" and game.hurtbox(0).size.y == 52.0, id + " S+J triggers low crouch_b")
		for tick in range(14):
			game.step([{"y": 1}, {"x": 1}])
		_require(game.state.fighters[1].hp < 1000, id + " crouch_b beats standing guard")
		game = Combat.new([id, "cinder"], {"spawn": [400, 462]})
		game.step([{"y": 1, "buttons": 8}, {"x": 1}])
		_require(game.state.fighters[0].move == "crouch_d" and game.hurtbox(0).size.y == 52.0, id + " S+K triggers low crouch_d sweep")
		for tick in range(22):
			game.step([{"y": 1}, {"x": 1}])
		_require(game.state.fighters[1].hp < 1000 and game.state.fighters[1].state == "down", id + " crouch_d sweep beats standing guard and knocks down")

func _check_supers() -> void:
	# 1. 236236+HP with one bar fires the multi-hit super and spends exactly 1000 meter.
	var game = Combat.new(["vale", "atlas"], {"spawn": [400, 456]})
	game.state.fighters[0].meter = 1000
	_double_motion(game, 4)
	_require(game.state.fighters[0].move == "super" and game.state.fighters[0].meter == 0, "236236+HP fires the 1-bar super and spends 1000 meter")
	var max_combo := 0
	for tick in range(140):
		game.step([NEUTRAL, NEUTRAL])
		max_combo = maxi(max_combo, int(game.state.fighters[1].combo))
	_require(max_combo >= 3, "strike super lands several hits (combo=%d)" % max_combo)
	# 2. Without meter the super input falls back to the normal heavy punch special path.
	game = Combat.new(["vale", "atlas"], {"spawn": [400, 456]})
	_double_motion(game, 4)
	_require(game.state.fighters[0].move != "super", "super needs one full bar")
	# 3. 236236+HK with two bars fires the climax.
	game = Combat.new(["cinder", "atlas"], {"spawn": [400, 456]})
	game.state.fighters[0].meter = 2000
	_double_motion(game, 8)
	_require(game.state.fighters[0].move == "climax" and game.state.fighters[0].meter == 0, "236236+HK fires the 2-bar climax")
	max_combo = 0
	for tick in range(200):
		game.step([NEUTRAL, NEUTRAL])
		max_combo = maxi(max_combo, int(game.state.fighters[1].combo))
	var dealt: int = int(game.data[1].health) - int(game.state.fighters[1].hp)
	_require(max_combo >= 4 and dealt >= 250, "climax multi-hit lands (combo=%d dmg=%d)" % [max_combo, dealt])
	# 4. A blocked climax deals no damage and does not keep flurrying.
	game = Combat.new(["cinder", "atlas"], {"spawn": [400, 452]})
	game.state.fighters[0].meter = 2000
	_double_motion(game, 8, {"x": 1})
	var repeats := 0
	for tick in range(80):
		game.step([NEUTRAL, {"x": 1}])
		for ev in game.events:
			if ev.type == "move_start" and bool(ev.get("flurry", false)):
				repeats += 1
	_require(repeats == 0 and game.state.fighters[1].hp == game.data[1].health, "blocked climax stops after the first pulse")

func _check_motion_shortcuts() -> void:
	# Keyboard 2-step QCF shortcut [2, 6] + U triggers special cleanly
	var game = Combat.new(["cinder", "vale"], {"spawn": [400, 460]})
	for inp in [{"y": 1}, {"x": 1, "buttons": 1}]:
		game.step([inp, NEUTRAL])
	_require(game.state.fighters[0].move == "special", "fast keyboard [2,6]+U triggers special")
	# Pressing a kick while running is just a normal kick now (no automatic rush chain)
	game = Combat.new(["vale", "cinder"], {"spawn": [350, 480]})
	for inp in [{"x": 1}, NEUTRAL, {"x": 1}, {"x": 1}, {"x": 1, "buttons": 8}]:
		game.step([inp, NEUTRAL])
	_require(game.state.fighters[0].move == "d", "pressing HK while running performs the normal heavy kick")

func _check_meter_economy() -> void:
	# A plain light hit builds meter: attacker +85, defender +50.
	var game = Combat.new(["cinder", "cinder"], {"spawn": [400, 446]})
	for tick in range(6):
		game.step([{"buttons": 1 if tick == 0 else 0}, NEUTRAL])
	_require(int(game.state.fighters[0].meter) == 85 and int(game.state.fighters[1].meter) == 50, "light hit meter gain is 85/50 (got %d/%d)" % [int(game.state.fighters[0].meter), int(game.state.fighters[1].meter)])
	# Training with refill off keeps real meter: a 1-bar super really spends it.
	game = Combat.new(["vale", "atlas"], {"training": true, "refill_meter": false, "initial_meter": 1000, "spawn": [400, 456]})
	_double_motion(game, 4)
	for tick in range(5):
		game.step([NEUTRAL, NEUTRAL])
	_require(game.state.fighters[0].move == "super" and int(game.state.fighters[0].meter) == 0, "training without infinite meter spends real meter")
	game = Combat.new(["vale", "atlas"], {"training": true, "initial_meter": 0})
	_require(int(game.state.fighters[0].meter) == 0, "training honours initial_meter=0")

func _check_cinder() -> void:
	var game = Combat.new(["cinder", "vale"], {"spawn": [400, 448]})
	var shield := false
	for tick in range(20):
		game.step([{"buttons": 4 if tick == 0 else 0}, {"buttons": 1 if tick == 2 else 0}])
		shield = shield or game.events.any(func(event): return event.type == "shield")
	_require(shield and game.state.fighters[0].hp == 1000, "Cinder shoulder braces against an incoming mid")
	game = Combat.new(["cinder", "vale"], {"spawn": [400, 448]})
	for tick in range(14):
		game.step([{"buttons": 4 if tick == 0 else 0}, {"buttons": 2 if tick == 1 else 0}])
	_require(game.state.fighters[0].hp < 1000, "low attack bypasses the shoulder guard")

func _check_vale() -> void:
	var game = Combat.new(["vale", "cinder"], {"spawn": [400, 445]})
	game.step([{"y": 1, "buttons": 1}, NEUTRAL])
	for tick in range(3):
		game.step([{"y": 1}, NEUTRAL])
	game.step([{"y": 1, "buttons": 4}, NEUTRAL])
	var cancelled := false
	for tick in range(15):
		game.step([{"y": 1}, NEUTRAL])
		cancelled = cancelled or game.events.any(func(event):
			return event.type == "move_start" and event.move == "crouch_c" and event.cancelled_from == "crouch_a")
	_require(cancelled, "Vale converts crouching light into crouching heavy")

func _check_atlas() -> void:
	var game = Combat.new(["atlas", "vale"], {"spawn": [400, 470]})
	game.step([{"buttons": 4}, NEUTRAL])
	for tick in range(12):
		game.step([NEUTRAL, NEUTRAL])
	_require(game.state.fighters[1].state == "down" and game.state.fighters[1].hp < 920, "Atlas heavy knocks grounded opponent down")
	game = Combat.new(["atlas", "vale"], {"spawn": [400, 443]})
	game.step([{"buttons": 4}, {"x": 1}])
	for tick in range(12):
		game.step([NEUTRAL, {"x": 1}])
	_require(game.state.fighters[1].state != "down" and game.state.fighters[1].hp == 920, "a blocked Atlas heavy cannot knock down")

func _check_nox() -> void:
	for spawn in [445, 545]:
		var game = Combat.new(["nox", "cinder"], {"spawn": [400, spawn]})
		game.step([{"buttons": 4}, NEUTRAL])
		for tick in range(22):
			game.step([NEUTRAL, NEUTRAL])
		_require((game.state.fighters[1].hp < 1000) == (spawn > 500), "Nox point thrust rewards range and has a close blind spot")

func _check_waves() -> void:
	for id in ["akira", "tariq"]:
		var game = Combat.new([id, "cinder"], {"spawn": [360, 560]})
		_motion(game, 1)
		var spawned := false
		for tick in range(38):
			game.step([NEUTRAL, NEUTRAL])
			if game.state.waves.size() == 1:
				spawned = true
		_require(spawned and game.state.fighters[1].hp < 1000, id + " special wave travels and hits at range")

func _check_kofi_guard() -> void:
	var game = Combat.new(["kofi", "cinder"], {"spawn": [400, 450]})
	game.step([{"y": 1}, {"buttons": 1}])
	game.step([{"x": 1, "y": 1}, NEUTRAL])
	game.step([{"x": 1, "buttons": 4}, NEUTRAL])
	var shielded := false
	for tick in range(12):
		game.step([NEUTRAL, NEUTRAL])
		shielded = shielded or game.events.any(func(event): return event.type == "shield")
	_require(shielded and game.state.fighters[0].hp == game.data[0].health, "Kofi slip counter guards incoming mid strike")

func _check_olga_hybrid() -> void:
	var game = Combat.new(["olga", "cinder"], {"spawn": [400, 465]})
	_motion(game, 1)
	for tick in range(18):
		game.step([NEUTRAL, {"x": 1}])
	_require(game.state.fighters[1].state == "down" and game.state.fighters[1].hp < 1000, "Olga low ankle-pick beats standing guard and knocks down")
	game = Combat.new(["olga", "cinder"], {"spawn": [400, 446]})
	_motion(game, 4)
	for tick in range(12):
		game.step([NEUTRAL, {"x": 1}])
	_require(game.state.fighters[1].hp < 1000, "Olga command throw defeats standing guard")

func _check_mateo_flyer() -> void:
	var game = Combat.new(["mateo", "cinder"], {"spawn": [390, 465]})
	_motion(game, 1)
	var lifted := false
	for tick in range(24):
		game.step([NEUTRAL, {"x": 1, "y": 1}])
		if game.state.fighters[0].y < 0:
			lifted = true
	_require(lifted and game.state.fighters[1].hp < 1000, "Mateo flying overhead lifts off and beats crouch guard")

func _check_rafa_chain() -> void:
	var game = Combat.new(["rafa", "cinder"], {"spawn": [400, 446]})
	game.step([{"buttons": 1}, NEUTRAL])
	for tick in range(4):
		game.step([NEUTRAL, NEUTRAL])
	game.step([{"buttons": 2}, NEUTRAL])
	var chained := false
	for tick in range(16):
		game.step([NEUTRAL, NEUTRAL])
		chained = chained or game.events.any(func(event):
			return event.type == "move_start" and event.move == "b" and event.cancelled_from == "a")
	_require(chained, "Rafa target-combo cancels standing A into standing B")

func _check_bianca_reach() -> void:
	var game = Combat.new(["bianca", "cinder"], {"spawn": [385, 505]})
	game.step([{"buttons": 4}, NEUTRAL])
	for tick in range(16):
		game.step([NEUTRAL, NEUTRAL])
	_require(game.state.fighters[1].hp < 1000, "Bianca rapier heavy thrust connects at long range")

func _check_scripted_throws() -> void:
	# All 20 fighters: towards+HP up close plays the scripted throw (stage hits, damage, side swap).
	for id in Combat.ROSTER:
		var game = Combat.new([id, "atlas"], {"spawn": [420, 466]})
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
		var snap_checked := false
		var copy = null
		for t in range(140):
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
			if not snap_checked and game.state.fighters[0].state == "throw_hold" and t == 12:
				copy = Combat.new()
				copy.restore(JSON.parse_string(JSON.stringify(game.snapshot())))
				snap_checked = true
		var dealt: int = int(game.data[1].health) - int(game.state.fighters[1].hp)
		var swapped: bool = int(game.state.fighters[1].x) < int(game.state.fighters[0].x)
		_require(saw_start and saw_end and stage_hits == expected_stages and dealt == expected_dmg and swapped == expected_swap,
			"%s throw failed (start=%s end=%s hits=%d/%d dmg=%d/%d swap=%s/%s)" % [id, saw_start, saw_end, stage_hits, expected_stages, dealt, expected_dmg, swapped, expected_swap])
		if copy != null:
			_require(JSON.stringify(game.snapshot()) == JSON.stringify(copy.snapshot()), id + " mid-throw snapshot restore deterministic")
		# Out of range, towards+HP is just the heavy punch.
		var far_g = Combat.new([id, "atlas"], {"spawn": [300, 680]})
		far_g.step([{"x": 1, "y": 0, "buttons": 4}, NEUTRAL])
		_require(far_g.state.fighters[0].move == "c", id + " far towards+HP is a heavy punch, not a throw")

	# Tech window: HP inside the window breaks the throw; a late press does not.
	var tech_g = Combat.new(["kofi", "atlas"], {"spawn": [420, 466]})
	tech_g.step([{"x": 1, "y": 0, "buttons": 4}, NEUTRAL])
	var teched := false
	for t in range(12):
		tech_g.step([NEUTRAL, {"x": 0, "y": 0, "buttons": 4} if t == 6 else NEUTRAL])
		for ev in tech_g.events:
			if ev.type == "throw_tech":
				teched = true
	_require(teched and tech_g.state.fighters[1].hp == tech_g.data[1].health, "throw can be teched inside the window")

	var late_g = Combat.new(["kofi", "atlas"], {"spawn": [420, 466]})
	late_g.step([{"x": 1, "y": 0, "buttons": 4}, NEUTRAL])
	var late_tech := false
	for t in range(25):
		late_g.step([NEUTRAL, {"x": 0, "y": 0, "buttons": 4} if t == 16 else NEUTRAL])
		for ev in late_g.events:
			if ev.type == "throw_tech":
				late_tech = true
	_require(not late_tech and late_g.state.fighters[0].state == "throw_hold", "throw cannot be teched after the window closes")

func _check_special3_and_traits() -> void:
	# All 20 fighters: qcb (214+A) triggers special_3
	for id in Combat.ROSTER:
		var game = Combat.new([id, "cinder"], {"spawn": [400, 480]})
		for inp in [{"y": 1}, {"x": -1, "y": 1}, {"x": -1, "buttons": 1}]:
			game.step([inp, NEUTRAL])
		_require(game.state.fighters[0].move == "special_3", id + " qcb+A triggers special_3")

	# NOX Dark Barrier erases incoming projectile and gains +100 meter
	var nox_g = Combat.new(["akira", "nox"], {"spawn": [380, 560]})
	_motion(nox_g, 1)
	var erased := false
	for t in range(30):
		var p2 := NEUTRAL
		if t == 6: p2 = {"y": 1}
		elif t == 7: p2 = {"x": 1, "y": 1}
		elif t == 8: p2 = {"x": 1, "buttons": 1}
		nox_g.step([NEUTRAL, p2])
		for ev in nox_g.events:
			if ev.type == "wave_erase":
				erased = true
	_require(erased and nox_g.state.fighters[1].hp == nox_g.data[1].health and nox_g.state.fighters[1].meter >= 100,
		"Nox Dark Barrier erases projectile and awards meter")

	# AMADOU Blackout crosses past opponent invulnerably and switches sides
	var ama_g = Combat.new(["amadou", "cinder"], {"spawn": [420, 480]})
	for inp in [{"y": 1}, {"x": -1, "y": 1}, {"x": -1, "buttons": 1}]:
		ama_g.step([inp, NEUTRAL])
	for _t in range(32):
		ama_g.step([NEUTRAL, NEUTRAL])
	_require(int(ama_g.state.fighters[0].x) > int(ama_g.state.fighters[1].x) and int(ama_g.state.fighters[0].facing) == -1,
		"Amadou Blackout crosses behind opponent and updates facing")

	# BIANCA Mirror Parry blocks incoming mid strike and deals counter damage
	var bia_g = Combat.new(["bianca", "cinder"], {"spawn": [420, 466]})
	for inp in [{"y": 1}, {"x": -1, "y": 1}, {"x": -1, "buttons": 1}]:
		bia_g.step([inp, NEUTRAL])
	var countered := false
	for t in range(18):
		bia_g.step([NEUTRAL, {"buttons": 1} if t == 1 else NEUTRAL])
		for ev in bia_g.events:
			if ev.type == "mirror_counter":
				countered = true
	_require(countered and bia_g.state.fighters[0].hp == bia_g.data[0].health and bia_g.state.fighters[1].hp < 1000,
		"Bianca Mirror Parry counters incoming mid strike")

func _check_spacing() -> void:
	# Backdash (<- <-): >= 120px travel, first 7f invuln, last 5f punishable
	var bd_g = Combat.new(["vale", "cinder"], {"spawn": [520, 566]})
	var start_x: int = int(bd_g.state.fighters[0].x)
	bd_g.step([{"x": -1}, NEUTRAL])
	bd_g.step([NEUTRAL, NEUTRAL])
	bd_g.step([{"x": -1}, NEUTRAL])
	_require(bd_g.state.fighters[0].state == "backdash" and int(bd_g.state.fighters[0].invulnerable) == 7, "double-back triggers backdash with 7f invuln")
	for _t in range(18):
		bd_g.step([NEUTRAL, NEUTRAL])
	_require(bd_g.state.fighters[0].state == "backdash" and int(bd_g.state.fighters[0].invulnerable) == 0, "backdash ending recovery is punishable")
	for _t in range(10):
		bd_g.step([NEUTRAL, NEUTRAL])
	_require(start_x - int(bd_g.state.fighters[0].x) >= 12000, "backdash retreats at least 120px")

	# Block pushback x1.6 > hit pushback
	var hit_g = Combat.new(["cinder", "vale"], {"spawn": [400, 450]})
	hit_g.step([{"buttons": 4}, NEUTRAL])
	for _t in range(14): hit_g.step([NEUTRAL, NEUTRAL])
	var blk_g = Combat.new(["cinder", "vale"], {"spawn": [400, 450]})
	blk_g.step([{"buttons": 4}, {"x": 1}])
	for _t in range(14): blk_g.step([NEUTRAL, {"x": 1}])
	_require(int(blk_g.state.fighters[1].x) > int(hit_g.state.fighters[1].x), "blocked pushback x1.6 pushes defender farther than hit pushback")

	# KOF corner pushback: defender pinned at right wall -> attacker pushed back
	var cor_g = Combat.new(["cinder", "vale"], {"spawn": [864, 910]})
	var att_before: int = int(cor_g.state.fighters[0].x)
	cor_g.step([{"buttons": 4}, {"x": 1}])
	for _t in range(14): cor_g.step([NEUTRAL, {"x": 1}])
	_require(int(cor_g.state.fighters[0].x) < att_before - 1000, "corner pushback pushes attacker backward when defender hits wall")

func _check_projectile_clash() -> void:
	# Equal projectiles cancel each other (WAVE CLASH).
	var wc = Combat.new(["akira", "akira"], {"spawn": [340, 620]})
	for input in [{"y": 1}, {"x": 1, "y": 1}, {"x": 1, "buttons": 1}]:
		wc.step([input, {"x": -input.get("x", 0), "y": input.get("y", 0), "buttons": input.get("buttons", 0)}])
	var saw_wclash := false
	for _t in range(40):
		wc.step([NEUTRAL, NEUTRAL])
		for ev in wc.events:
			if ev.type == "wave_clash":
				saw_wclash = true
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
	# Stats come from real combat events, not only synthetic ones.
	var live = MatchReview.new()
	var fight = Combat.new(["cinder", "vale"], {"spawn": [400, 446]})
	for t in range(8):
		fight.step([{"buttons": 1 if t == 0 else 0}, NEUTRAL])
		live.observe(fight.state, fight.events)
	_require(int(live.stats[0].hits) == 1 and int(live.stats[0].dmg_dealt) > 0 and int(live.stats[1].dmg_taken) > 0, "MatchReview counts a real light punch hit")

	var rtable: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lore_rivals.json"))
	for pair in [["akira", "ayu"], ["kofi", "ren"], ["jin", "dae"], ["cinder", "nox"], ["celine", "bianca"], ["mei", "luana"]]:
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
