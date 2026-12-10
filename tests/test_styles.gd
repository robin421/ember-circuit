extends SceneTree

const Combat = preload("res://core/combat.gd")
const NEUTRAL := {"x": 0, "y": 0, "buttons": 0}
const REQUIRED_MOVES := [
	"a", "b", "c", "d", "crouch_a", "crouch_b", "crouch_c", "crouch_d", "air_a", "air_c", "throw",
	"special", "special_alt", "super", "combo_bridge", "combo_ender", "super_2", "climax", "climax_2", "climax_3",
	"rush_fist", "rush_fist_2", "rush_fist_3", "rush_kick", "rush_kick_2", "rush_kick_3",
	"cheat_o", "cheat_o_2", "cheat_o_3", "cheat_o_4", "cheat_p", "cheat_p_2", "cheat_l", "cheat_l_2", "cheat_l_3",
	"sig_throw", "ranged", "special_3", "taunt",
]
const KEY_MASK := {"a": 1, "b": 2, "c": 4, "d": 8}
var failures := 0

func _initialize() -> void:
	_check_schema_all_20()
	_check_crouch_kicks()
	_check_all_20_exclusive_combos()
	_check_dual_tier_ultimates()
	_check_dash_rush_combos()
	_check_opl_cheats()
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
	_check_v13_sig_throws()
	_check_v13_ranged_and_quake()
	_check_v13_special3_and_traits()
	_check_v13_taunt_and_spacing()
	print("STYLE_QA failures=", failures)
	quit(1 if failures else 0)

func _motion(game, button: int) -> void:
	for input in [{"y": 1}, {"x": 1, "y": 1}, {"x": 1, "buttons": button}]:
		game.step([input, NEUTRAL])

func _check_schema_all_20() -> void:
	_require(Combat.ROSTER.size() == 20, "canonical roster has 20 fighters")
	for id in Combat.ROSTER:
		var game = Combat.new([id, "cinder"])
		var def: Dictionary = game.data[0]
		_require(def.id == id and def.has("role") and def.has("style") and def.has("weapon"), id + " has core profile fields")
		_require(def.has("ai_distance") and def.has("ai_profile") and def.has("combo_hint") and def.has("combo_keys"), id + " has AI and combo metadata")
		for mname in REQUIRED_MOVES:
			_require(def.moves.has(mname), id + " defines move " + mname)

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

func _check_all_20_exclusive_combos() -> void:
	for id in Combat.ROSTER:
		var game = Combat.new([id, "cinder"], {"spawn": [400, 443]})
		var keys: Array = game.data[0].combo_keys
		var stage := 0
		var saw_ender := false
		var max_combo := 0
		for tick in range(140):
			var inp := NEUTRAL
			var f0: Dictionary = game.state.fighters[0]
			if stage == 0 and f0.state == "idle":
				inp = {"buttons": int(KEY_MASK[keys[0]])}
				stage = 1
			elif stage < 4 and f0.state == "attack" and f0.confirmed and game.state.hitstop == 0:
				inp = {"buttons": int(KEY_MASK[keys[stage]])}
				stage += 1
			game.step([inp, NEUTRAL])
			if game.state.fighters[0].move == "combo_ender":
				saw_ender = true
			max_combo = maxi(max_combo, int(game.state.fighters[1].combo))
		_require(saw_ender and max_combo >= 4 and game.state.fighters[1].hp < 850,
			"%s exclusive 4-beat combo (%s) lands combo_ender (max_combo=%d)" % [id, str(game.data[0].combo_hint), max_combo])

func _check_dual_tier_ultimates() -> void:
	# 1. I+K with 1000 meter triggers 1-bar multi-hit Super + auto_chain super_2
	var game = Combat.new(["vale", "atlas"], {"spawn": [400, 456]})
	game.state.fighters[0].meter = 1000
	game.step([{"buttons": 12}, NEUTRAL])
	_require(game.state.fighters[0].move == "super" and game.state.fighters[0].meter == 0, "I+K at 1 bar fires 1-bar Super and spends 1000 meter")
	var saw_super2 := false
	var max_combo := 0
	for tick in range(160):
		game.step([NEUTRAL, NEUTRAL])
		if game.state.fighters[0].move == "super_2":
			saw_super2 = true
		max_combo = maxi(max_combo, int(game.state.fighters[1].combo))
	_require(saw_super2 and max_combo >= 3 and game.state.fighters[0].meter == 0,
		"1-bar strike Super flurries and auto-chains into super_2 (combo=%d)" % max_combo)

	# 2. I+K with 2000 meter triggers extended ~3.6s 7-hit Climax -> climax_2 (x4) -> climax_3 (x2)
	game = Combat.new(["cinder", "atlas"], {"spawn": [400, 456]})
	game.state.fighters[0].meter = 2000
	game.step([{"buttons": 12}, NEUTRAL])
	_require(game.state.fighters[0].move == "climax" and game.state.fighters[0].meter == 0, "I+K at 2 bars fires Climax Ultimate and spends 2000 meter")
	var saw_c2 := false
	var saw_c3 := false
	max_combo = 0
	for tick in range(260):
		game.step([NEUTRAL, NEUTRAL])
		if game.state.fighters[0].move == "climax_2":
			saw_c2 = true
		elif game.state.fighters[0].move == "climax_3":
			saw_c3 = true
		max_combo = maxi(max_combo, int(game.state.fighters[1].combo))
	var dealt: int = int(game.data[1].health) - int(game.state.fighters[1].hp)
	_require(saw_c2 and saw_c3 and max_combo >= 6 and dealt >= 330 and game.state.fighters[0].meter == 0,
		"2-bar Climax multi-hit chains all 3 stages (c2=%s c3=%s combo=%d dmg=%d)" % [saw_c2, saw_c3, max_combo, dealt])

	# 3. Blocked Climax stops on Stage 1 (does NOT trigger climax_2 / climax_3)
	game = Combat.new(["cinder", "atlas"], {"spawn": [400, 452]})
	game.state.fighters[0].meter = 2000
	game.step([{"buttons": 12}, {"x": 1}])
	var leaked_chain := false
	for tick in range(60):
		game.step([NEUTRAL, {"x": 1}])
		if game.state.fighters[0].move in ["climax_2", "climax_3"]:
			leaked_chain = true
	_require(not leaked_chain and game.state.fighters[1].hp == game.data[1].health, "blocked Climax stops at Stage 1 without triggering follow-up stages")

	# 4. Classic double quarter-circle + K triggers Climax directly
	game = Combat.new(["bianca", "cinder"], {"spawn": [400, 460]})
	game.state.fighters[0].meter = 2000
	for inp in [{"y": 1}, {"x": 1, "y": 1}, {"x": 1}, {"y": 1}, {"x": 1, "y": 1}, {"x": 1, "buttons": 8}]:
		game.step([inp, NEUTRAL])
	_require(game.state.fighters[0].move == "climax" and game.state.fighters[0].meter == 0, "236236+K triggers 2-bar Climax directly")

func _check_dash_rush_combos() -> void:
	# 1. 前前 + 手 (→, neutral, →+U) -> rush_fist -> rush_fist_2 -> rush_fist_3
	var game = Combat.new(["cinder", "vale"], {"spawn": [380, 468]})
	for inp in [{"x": 1}, NEUTRAL, {"x": 1, "buttons": 1}]:
		game.step([inp, NEUTRAL])
	_require(game.state.fighters[0].move == "rush_fist", "forward-forward + U triggers rush_fist")
	var saw_rf2 := false
	var saw_rf3 := false
	var saw_down := false
	var hits := 0
	for _t in range(110):
		game.step([NEUTRAL, NEUTRAL])
		var mv: String = game.state.fighters[0].move
		if mv == "rush_fist_2":
			saw_rf2 = true
		elif mv == "rush_fist_3":
			saw_rf3 = true
		for ev in game.events:
			if ev.type == "hit" and int(ev.target) == 1:
				hits += 1
			elif ev.type == "knockdown" and int(ev.target) == 1:
				saw_down = true
	_require(saw_rf2 and saw_rf3 and hits >= 3 and saw_down,
		"rush_fist auto-chains all 3 Aragami hits into knockdown (rf2=%s rf3=%s hits=%d down=%s)" % [saw_rf2, saw_rf3, hits, saw_down])

	# 2. 前前 + 脚 (→, neutral, →+J) -> rush_kick (Tatsumaki) -> rush_kick_2 (Robert Genei) -> rush_kick_3 (Hien)
	game = Combat.new(["jin", "cinder"], {"spawn": [370, 470]})
	for inp in [{"x": 1}, NEUTRAL, {"x": 1, "buttons": 2}]:
		game.step([inp, NEUTRAL])
	_require(game.state.fighters[0].move == "rush_kick", "forward-forward + J triggers Tatsumaki rush_kick")
	var saw_rk2 := false
	var saw_rk3 := false
	var max_combo := 0
	for _t in range(120):
		game.step([NEUTRAL, NEUTRAL])
		var mv: String = game.state.fighters[0].move
		if mv == "rush_kick_2":
			saw_rk2 = true
		elif mv == "rush_kick_3":
			saw_rk3 = true
		max_combo = maxi(max_combo, int(game.state.fighters[1].combo))
	_require(saw_rk2 and saw_rk3 and max_combo >= 3,
		"rush_kick auto-chains Tatsumaki -> Genei Kyaku -> Hien launcher (rk2=%s rk3=%s combo=%d)" % [saw_rk2, saw_rk3, max_combo])

	# 3. Pressing U or K while already in "run" state triggers rush_fist / rush_kick directly
	game = Combat.new(["vale", "cinder"], {"spawn": [350, 480]})
	for inp in [{"x": 1}, NEUTRAL, {"x": 1}, {"x": 1}, {"x": 1, "buttons": 8}]:
		game.step([inp, NEUTRAL])
	_require(game.state.fighters[0].move == "rush_kick", "pressing kick while running triggers rush_kick")

	# 4. Keyboard 2-step QCF shortcut [2, 6] + U triggers special cleanly
	game = Combat.new(["cinder", "vale"], {"spawn": [400, 460]})
	for inp in [{"y": 1}, {"x": 1, "buttons": 1}]:
		game.step([inp, NEUTRAL])
	_require(game.state.fighters[0].move == "special", "fast keyboard [2,6]+U triggers special")

func _check_opl_cheats() -> void:
	# 1. Cheat O (id=1): 0 meter, ~3.9s extended multi-hit Tatsumaki x4 -> Robert Genei Kyaku x7 -> Hien
	var game = Combat.new(["cinder", "atlas"], {"spawn": [365, 480]})
	_require(game.state.fighters[0].meter == 0, "cheat_o starts with 0 meter")
	game.step([{"x": 0, "y": 0, "buttons": 0, "cheat": 1}, NEUTRAL])
	var short_seen := false
	for ev in game.events:
		if ev.type == "meter_short" and int(ev.need) == 1000:
			short_seen = true
	_require(game.state.fighters[0].state != "attack" and short_seen, "cheat O is refused without 1 bar and reports meter_short")
	for cheat_cost: Array in [[1, 1000], [2, 2000], [3, 2000]]:
		var probe = Combat.new(["cinder", "atlas"], {"spawn": [365, 480]})
		probe.state.fighters[0].meter = int(cheat_cost[1]) - 1
		probe.step([{"x": 0, "y": 0, "buttons": 0, "cheat": int(cheat_cost[0])}, NEUTRAL])
		_require(probe.state.fighters[0].state != "attack", "cheat %d refused one point short of %d meter" % cheat_cost)
		probe = Combat.new(["cinder", "atlas"], {"spawn": [365, 480]})
		probe.state.fighters[0].meter = 3000
		probe.step([{"x": 0, "y": 0, "buttons": 0, "cheat": int(cheat_cost[0])}, NEUTRAL])
		_require(probe.state.fighters[0].state == "attack" and int(probe.state.fighters[0].meter) == 3000 - int(cheat_cost[1]), "cheat %d spends exactly %d meter" % cheat_cost)
	game = Combat.new(["cinder", "atlas"], {"spawn": [365, 480]})
	game.state.fighters[0].meter = 1000
	game.step([{"x": 0, "y": 0, "buttons": 0, "cheat": 1}, NEUTRAL])
	_require(game.state.fighters[0].move == "cheat_o", "cheat=1 launches cheat_o on frame 1")
	var stages_o := {}
	var max_combo := 0
	var active_ticks_o := 0
	for _t in range(280):
		game.step([NEUTRAL, NEUTRAL])
		if game.state.fighters[0].state == "attack":
			active_ticks_o += 1
		stages_o[game.state.fighters[0].move] = true
		max_combo = maxi(max_combo, int(game.state.fighters[1].combo))
	_require(stages_o.has("cheat_o_2") and stages_o.has("cheat_o_3") and stages_o.has("cheat_o_4") and max_combo >= 8 and active_ticks_o >= 110,
		"cheat O extended flurry chains all 4 stages (stages=%s combo=%d ticks=%d)" % [str(stages_o.keys()), max_combo, active_ticks_o])

	# 2. Cheat P (id=2): 0 meter, ~3.8s Aragami x2 -> 5-wave half-screen Orochinagi Flame Wall
	game = Combat.new(["bianca", "atlas"], {"spawn": [340, 540]})
	game.state.fighters[0].meter = 2000
	game.step([{"x": 0, "y": 0, "buttons": 0, "cheat": 2}, NEUTRAL])
	_require(game.state.fighters[0].move == "cheat_p", "cheat=2 launches Kyo Aragami -> Orochinagi")
	var saw_p2 := false
	var wall_hits := 0
	for _t in range(260):
		game.step([NEUTRAL, NEUTRAL])
		if game.state.fighters[0].move == "cheat_p_2":
			saw_p2 = true
		for ev in game.events:
			if ev.type == "hit" and String(ev.get("move", "")) == "cheat_p_2":
				wall_hits += 1
	var dealt_p: int = int(game.data[1].health) - int(game.state.fighters[1].hp)
	_require(saw_p2 and wall_hits >= 3 and dealt_p >= 240,
		"cheat P unleashes multi-wave Orochinagi wall hitting at range (p2=%s wall_hits=%d dmg=%d)" % [saw_p2, wall_hits, dealt_p])

	# 3. Cheat L (id=3): 0 meter, ~4.1s Iori Ya Otome shadow dash -> 8-claw frenzy -> 3-wave purple pillar + determinism
	game = Combat.new(["akira", "atlas"], {"spawn": [355, 505]})
	game.state.fighters[0].meter = 2000
	game.step([{"x": 0, "y": 0, "buttons": 0, "cheat": 3}, NEUTRAL])
	_require(game.state.fighters[0].move == "cheat_l", "cheat=3 launches Iori Ya Otome")
	var saw_l2 := false
	var saw_l3 := false
	var max_combo_l := 0
	var snap_copy = null
	for _t in range(280):
		game.step([NEUTRAL, NEUTRAL])
		if snap_copy != null:
			snap_copy.step([NEUTRAL, NEUTRAL])
		var mv: String = game.state.fighters[0].move
		max_combo_l = maxi(max_combo_l, int(game.state.fighters[1].combo))
		if mv == "cheat_l_2":
			saw_l2 = true
			if snap_copy == null:
				snap_copy = Combat.new()
				snap_copy.restore(JSON.parse_string(JSON.stringify(game.snapshot())))
		elif mv == "cheat_l_3":
			saw_l3 = true
	var dealt_l: int = int(game.data[1].health) - int(game.state.fighters[1].hp)
	_require(saw_l2 and saw_l3 and max_combo_l >= 9 and dealt_l >= 340,
		"cheat L chains 8-claw frenzy + 3-wave pillar (l2=%s l3=%s combo=%d dmg=%d)" % [saw_l2, saw_l3, max_combo_l, dealt_l])
	_require(snap_copy != null and JSON.stringify(game.snapshot()) == JSON.stringify(snap_copy.snapshot()),
		"cheat L multi-hit flurry is 100% snapshot/restore deterministic")

func _check_meter_economy() -> void:
	# A plain light hit builds KOF-paced meter: attacker +85, defender +50.
	var game = Combat.new(["cinder", "cinder"], {"spawn": [400, 446]})
	for tick in range(6):
		game.step([{"buttons": 1 if tick == 0 else 0}, NEUTRAL])
	_require(int(game.state.fighters[0].meter) == 85 and int(game.state.fighters[1].meter) == 50, "light hit meter gain is 85/50 (got %d/%d)" % [int(game.state.fighters[0].meter), int(game.state.fighters[1].meter)])
	# Training with refill off keeps real meter: a 1-bar super really spends it.
	game = Combat.new(["vale", "atlas"], {"training": true, "refill_meter": false, "initial_meter": 1000, "spawn": [400, 456]})
	game.step([{"buttons": 12}, NEUTRAL])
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

func _check_v13_sig_throws() -> void:
	# All 20 fighters: close Y (macro=1) lands multi-stage scripted throw matching stage count, damage, swap, and far Y whiffs!
	for id in Combat.ROSTER:
		var game = Combat.new([id, "atlas"], {"spawn": [420, 476]})
		var expected_stages: int = game.data[0].moves.sig_throw.throw_script.stages.size()
		var expected_dmg := 0
		for st in game.data[0].moves.sig_throw.throw_script.stages:
			expected_dmg += int(st.damage)
		var expected_swap: bool = bool(game.data[0].moves.sig_throw.throw_script.end_swap)
		game.step([{"x": 0, "y": 0, "buttons": 0, "macro": 1}, NEUTRAL])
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
				if ev.type == "sig_throw_start":
					saw_start = true
				elif ev.type == "hit" and int(ev.target) == 1 and String(ev.move) == "sig_throw":
					stage_hits += 1
				elif ev.type == "sig_throw_end":
					saw_end = true
			if not snap_checked and game.state.fighters[0].state == "throw_hold" and t == 18:
				copy = Combat.new()
				copy.restore(JSON.parse_string(JSON.stringify(game.snapshot())))
				snap_checked = true
		var dealt: int = int(game.data[1].health) - int(game.state.fighters[1].hp)
		var swapped: bool = int(game.state.fighters[1].x) < int(game.state.fighters[0].x)
		_require(saw_start and saw_end and stage_hits == expected_stages and dealt == expected_dmg and swapped == expected_swap,
			"%s sig_throw failed (start=%s end=%s hits=%d/%d dmg=%d/%d swap=%s/%s)" % [id, saw_start, saw_end, stage_hits, expected_stages, dealt, expected_dmg, swapped, expected_swap])
		if copy != null:
			_require(JSON.stringify(game.snapshot()) == JSON.stringify(copy.snapshot()), id + " mid-sig_throw snapshot restore deterministic")
		# Whiff at long range leaves recovery without grabbing
		var far_g = Combat.new([id, "atlas"], {"spawn": [300, 680]})
		far_g.step([{"x": 0, "y": 0, "buttons": 0, "macro": 1}, NEUTRAL])
		for _t in range(10):
			far_g.step([NEUTRAL, NEUTRAL])
		_require(far_g.state.fighters[0].state == "attack" and far_g.state.fighters[1].hp == far_g.data[1].health, id + " far sig_throw whiffs")

	# Tech window: C inside first 7 frames breaks sig_throw; C at frame 9 does NOT break it
	var tech_g = Combat.new(["kofi", "atlas"], {"spawn": [420, 476]})
	tech_g.step([{"x": 0, "y": 0, "buttons": 0, "macro": 1}, NEUTRAL])
	var teched := false
	for t in range(12):
		tech_g.step([NEUTRAL, {"x": 0, "y": 0, "buttons": 4} if t == 8 else NEUTRAL])
		for ev in tech_g.events:
			if ev.type == "throw_tech":
				teched = true
	_require(teched and tech_g.state.fighters[1].hp == tech_g.data[1].health, "sig_throw can be teched inside 7f window")

	var late_g = Combat.new(["kofi", "atlas"], {"spawn": [420, 476]})
	late_g.step([{"x": 0, "y": 0, "buttons": 0, "macro": 1}, NEUTRAL])
	var late_tech := false
	for t in range(25):
		late_g.step([NEUTRAL, {"x": 0, "y": 0, "buttons": 4} if t == 16 else NEUTRAL])
		for ev in late_g.events:
			if ev.type == "throw_tech":
				late_tech = true
	_require(not late_tech and late_g.state.fighters[0].state == "throw_hold", "sig_throw cannot be teched after 7f window")

func _check_v13_ranged_and_quake() -> void:
	for id in Combat.ROSTER:
		var game = Combat.new([id, "cinder"], {"spawn": [380, 520]})
		var rm: Dictionary = game.data[0].moves.ranged
		var is_wave: bool = rm.has("wave")
		game.step([{"x": 0, "y": 0, "buttons": 0, "macro": 2}, NEUTRAL])
		_require(game.state.fighters[0].move == "ranged", id + " macro=2 starts ranged move")
		var spawned := false
		for _t in range(36):
			game.step([NEUTRAL, NEUTRAL])
			if not game.state.waves.is_empty():
				spawned = true
		if is_wave:
			_require(spawned and game.state.fighters[1].hp < 1000, id + " H ranged projectile spawns and hits")
		else:
			_require(game.state.fighters[1].hp < 1000, id + " H ranged rush/lunge connects")
	# ATLAS ground quake wave is LOW: beats standing guard, blocked by crouching guard!
	var stand_g = Combat.new(["atlas", "cinder"], {"spawn": [350, 560]})
	stand_g.step([{"x": 0, "y": 0, "buttons": 0, "macro": 2}, {"x": 1}])
	for _t in range(35):
		stand_g.step([NEUTRAL, {"x": 1}])
	_require(stand_g.state.fighters[1].hp < 1000, "Atlas H ground quake wave beats standing guard")
	var crouch_g = Combat.new(["atlas", "cinder"], {"spawn": [350, 560]})
	crouch_g.step([{"x": 0, "y": 0, "buttons": 0, "macro": 2}, {"x": 1, "y": 1}])
	for _t in range(35):
		crouch_g.step([NEUTRAL, {"x": 1, "y": 1}])
	_require(crouch_g.state.fighters[1].hp == 1000, "Atlas H ground quake wave is blocked by crouching guard")

func _check_v13_special3_and_traits() -> void:
	# All 20 fighters: qcb (214+A) triggers special_3
	for id in Combat.ROSTER:
		var game = Combat.new([id, "cinder"], {"spawn": [400, 480]})
		for inp in [{"y": 1}, {"x": -1, "y": 1}, {"x": -1, "buttons": 1}]:
			game.step([inp, NEUTRAL])
		_require(game.state.fighters[0].move == "special_3", id + " qcb+A triggers special_3")

	# NOX Dark Barrier erases incoming projectile and gains +100 meter
	var nox_g = Combat.new(["cinder", "nox"], {"spawn": [380, 560]})
	nox_g.step([{"x": 0, "y": 0, "buttons": 0, "macro": 2}, NEUTRAL])
	var erased := false
	for t in range(30):
		var p2 := NEUTRAL
		if t == 8: p2 = {"y": 1}
		elif t == 9: p2 = {"x": 1, "y": 1}
		elif t == 10: p2 = {"x": 1, "buttons": 1}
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

func _check_v13_taunt_and_spacing() -> void:
	# Taunt completes -> drains 100 opponent meter; interrupted taunt drains 0 & emits taunt_fail
	var t_g = Combat.new(["cinder", "vale"], {"spawn": [300, 700]})
	t_g.state.fighters[1].meter = 100
	t_g.step([{"x": 0, "y": 0, "buttons": 0, "macro": 3}, NEUTRAL])
	var saw_zeroed := false
	for _t in range(50):
		t_g.step([NEUTRAL, NEUTRAL])
		for ev in t_g.events:
			if ev.type == "taunt_done" and bool(ev.get("zeroed", false)):
				saw_zeroed = true
	_require(saw_zeroed and int(t_g.state.fighters[1].meter) == 0, "completed taunt drains 100 opponent meter and flags zeroed")

	var tf_g = Combat.new(["cinder", "vale"], {"spawn": [420, 466]})
	tf_g.state.fighters[1].meter = 200
	tf_g.step([{"x": 0, "y": 0, "buttons": 0, "macro": 3}, {"buttons": 1}])
	var saw_fail := false
	for _t in range(12):
		tf_g.step([NEUTRAL, NEUTRAL])
		for ev in tf_g.events:
			if ev.type == "taunt_fail":
				saw_fail = true
	_require(saw_fail and int(tf_g.state.fighters[1].meter) >= 200, "interrupted taunt emits taunt_fail and does not drain meter")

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

func _require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
