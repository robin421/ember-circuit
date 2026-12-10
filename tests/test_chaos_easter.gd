extends SceneTree

const Combat = preload("res://core/combat.gd")
const AI = preload("res://characters/ai.gd")
const MatchReview = preload("res://ui/match_review.gd")
const NEUTRAL := {"x": 0, "y": 0, "buttons": 0}
var failures := 0

func _initialize() -> void:
	_check_seeded_determinism()
	_check_five_mutators()
	_check_four_drops()
	_check_clash_wave_clash_crit()
	_check_review_and_rivals()
	print("CHAOS_EASTER_QA failures=", failures)
	quit(1 if failures else 0)

func _check_seeded_determinism() -> void:
	var g1 = Combat.new(["cinder", "vale"], {"seed": 202604, "chaos": true, "drop_tick": 40})
	var g2 = Combat.new(["cinder", "vale"], {"seed": 202604, "chaos": true, "drop_tick": 40})
	var inputs: Array = []
	for t in range(180):
		var pair := [AI.input_for(g1.state, 0, 1, g1.data), AI.input_for(g1.state, 1, 1, g1.data)]
		inputs.append(pair)
		g1.step(pair)
		g2.step(pair)
	_require(JSON.stringify(g1.snapshot()) == JSON.stringify(g2.snapshot()), "same non-zero seed reproduces identical state")
	var restored = Combat.new()
	restored.restore(JSON.parse_string(JSON.stringify(g1.snapshot())))
	for _t in range(120):
		var pair := [AI.input_for(g1.state, 0, 1, g1.data), AI.input_for(g1.state, 1, 1, g1.data)]
		g1.step(pair)
		restored.step(pair)
	_require(JSON.stringify(g1.snapshot()) == JSON.stringify(restored.snapshot()), "chaos snapshot/restore including rng/mutator/drop is bit-exact")

func _check_five_mutators() -> void:
	# 1. hot_start: starts with 2000 meter
	var hs = Combat.new(["cinder", "vale"], {"mutator": "hot_start"})
	_require(int(hs.state.fighters[0].meter) == 2000 and int(hs.state.fighters[1].meter) == 2000, "hot_start gives 2000 starting meter")
	# 2. hyper_meter: gains 1.5x meter on hit
	var hm = Combat.new(["cinder", "vale"], {"mutator": "hyper_meter", "spawn": [400, 446]})
	var norm = Combat.new(["cinder", "vale"], {"spawn": [400, 446]})
	hm.step([{"buttons": 1}, NEUTRAL])
	norm.step([{"buttons": 1}, NEUTRAL])
	for _t in range(8):
		hm.step([NEUTRAL, NEUTRAL])
		norm.step([NEUTRAL, NEUTRAL])
	_require(int(hm.state.fighters[0].meter) > int(norm.state.fighters[0].meter), "hyper_meter increases meter gain")
	# 3. rage_comeback: <=30% HP deals 1.35x damage
	var rc = Combat.new(["cinder", "vale"], {"mutator": "rage_comeback", "spawn": [400, 446]})
	rc.state.fighters[0].hp = 250
	rc.step([{"buttons": 4}, NEUTRAL])
	var rc_base = Combat.new(["cinder", "vale"], {"spawn": [400, 446]})
	rc_base.step([{"buttons": 4}, NEUTRAL])
	for _t in range(14):
		rc.step([NEUTRAL, NEUTRAL])
		rc_base.step([NEUTRAL, NEUTRAL])
	_require(int(rc.state.fighters[1].hp) < int(rc_base.state.fighters[1].hp), "rage_comeback amplifies low-HP damage")
	# 4. moon_dojo: lower gravity -> higher peak jump
	var md = Combat.new(["cinder", "vale"], {"mutator": "moon_dojo"})
	var nj = Combat.new(["cinder", "vale"])
	md.step([{"y": -1}, NEUTRAL])
	nj.step([{"y": -1}, NEUTRAL])
	var min_md := 0
	var min_nj := 0
	for _t in range(36):
		md.step([{"y": -1}, NEUTRAL])
		nj.step([{"y": -1}, NEUTRAL])
		min_md = mini(min_md, int(md.state.fighters[0].y))
		min_nj = mini(min_nj, int(nj.state.fighters[0].y))
	_require(min_md < min_nj - 2000, "moon_dojo low gravity produces significantly higher jump")
	# 5. turbo: faster walk speed
	var tb = Combat.new(["cinder", "vale"], {"mutator": "turbo"})
	var nw = Combat.new(["cinder", "vale"])
	for _t in range(15):
		tb.step([{"x": 1}, NEUTRAL])
		nw.step([{"x": 1}, NEUTRAL])
	_require(int(tb.state.fighters[0].x) > int(nw.state.fighters[0].x), "turbo mutator increases movement speed")

func _check_four_drops() -> void:
	# 1. meat heals +180 HP
	var g_meat = Combat.new(["cinder", "vale"], {"seed": 77, "chaos": true, "drop_tick": 1, "drop_kind": "meat", "spawn": [440, 520]})
	g_meat.state.fighters[0].hp = 600
	for _t in range(60):
		g_meat.step([{"x": 1}, NEUTRAL])
	_require(int(g_meat.state.fighters[0].hp) == 780, "meat drop heals +180 HP (got %d)" % int(g_meat.state.fighters[0].hp))
	# 2. battery gives +1500 meter
	var g_bat = Combat.new(["cinder", "vale"], {"seed": 77, "chaos": true, "drop_tick": 1, "drop_kind": "battery", "spawn": [440, 520]})
	for _t in range(60):
		g_bat.step([{"x": 1}, NEUTRAL])
	_require(int(g_bat.state.fighters[0].meter) == 1500, "battery drop grants +1500 meter")
	# 3. chili costs 40 HP and activates chili_timer buff
	var g_chi = Combat.new(["cinder", "vale"], {"seed": 77, "chaos": true, "drop_tick": 1, "drop_kind": "chili", "spawn": [440, 520]})
	for _t in range(60):
		g_chi.step([{"x": 1}, NEUTRAL])
	_require(int(g_chi.state.fighters[0].hp) == 960 and int(g_chi.state.fighters[0].chili_timer) > 200, "chili drop deals 40 self-dmg and activates buff")
	# 4. banana causes slip knockdown!
	var g_ban = Combat.new(["cinder", "vale"], {"seed": 77, "chaos": true, "drop_tick": 1, "drop_kind": "banana", "spawn": [440, 520]})
	var slipped := false
	for _t in range(60):
		g_ban.step([{"x": 1}, NEUTRAL])
		for ev in g_ban.events:
			if ev.type == "drop_pickup" and String(ev.kind) == "banana":
				slipped = g_ban.state.fighters[int(ev.target)].state == "down"
	_require(slipped, "banana peel drop knocks fighter down on pickup")

func _check_clash_wave_clash_crit() -> void:
	# 1. Simultaneous heavy C vs C triggers CLASH! (0 damage, both pushed back)
	var cl = Combat.new(["cinder", "cinder"], {"spawn": [400, 452]})
	cl.step([{"buttons": 4}, {"buttons": 4}])
	var saw_clash := false
	for _t in range(14):
		cl.step([NEUTRAL, NEUTRAL])
		for ev in cl.events:
			if ev.type == "clash":
				saw_clash = true
	_require(saw_clash and int(cl.state.fighters[0].hp) == 1000 and int(cl.state.fighters[1].hp) == 1000,
		"simultaneous heavy strikes trigger CLASH with zero damage")

	# 2. Equal waves cancel each other (WAVE CLASH!)
	var wc = Combat.new(["cinder", "cinder"], {"spawn": [340, 620]})
	wc.step([{"macro": 2}, {"macro": 2}])
	var saw_wclash := false
	for _t in range(30):
		wc.step([NEUTRAL, NEUTRAL])
		for ev in wc.events:
			if ev.type == "wave_clash":
				saw_wclash = true
	_require(saw_wclash and wc.state.waves.is_empty() and int(wc.state.fighters[0].hp) == 1000 and int(wc.state.fighters[1].hp) == 1000,
		"equal projectiles cancel on WAVE CLASH")

	# 3. Super wave (power 2) crushes normal wave (power 1) and keeps flying!
	var sw = Combat.new(["akira", "cinder"], {"spawn": [300, 660]})
	sw.state.fighters[0].meter = 1000
	sw.step([{"buttons": 12}, {"macro": 2}])
	var super_crushed := false
	for _t in range(40):
		sw.step([NEUTRAL, NEUTRAL])
		for ev in sw.events:
			if ev.type == "wave_clash":
				super_crushed = true
	_require(super_crushed and int(sw.state.fighters[1].hp) < 1000 and int(sw.state.fighters[0].hp) == int(sw.data[0].health),
		"super wave crushes normal wave and hits opponent")

	# 4. Lucky Crit triggers cleanly across seeded chaos hits
	var saw_crit := false
	for s in range(1, 60):
		var cg = Combat.new(["cinder", "atlas"], {"seed": s * 97, "chaos": true, "spawn": [400, 452]})
		cg.step([{"buttons": 4}, NEUTRAL])
		for _t in range(12):
			cg.step([NEUTRAL, NEUTRAL])
			for ev in cg.events:
				if ev.type == "hit" and bool(ev.get("critical", false)):
					saw_crit = true
		if saw_crit:
			break
	_require(saw_crit, "deterministic chaos Lucky Crit triggers on heavy strike")

func _check_review_and_rivals() -> void:
	var rev = MatchReview.new()
	var g = Combat.new(["cinder", "celine"])
	g.state.fighters[0].meter = 2200
	rev.observe(g.state, [
		{"type": "hit", "target": 0, "damage": 60, "level": "low", "punish": false},
		{"type": "hit", "target": 0, "damage": 60, "level": "low", "punish": false},
		{"type": "hit", "target": 0, "damage": 90, "level": "throw", "stage": 0},
		{"type": "sig_throw_start", "target": 0},
		{"type": "hit", "target": 1, "damage": 120, "level": "mid"},
	])
	var sum: Dictionary = rev.summarize(0, g.data[1], g.state)
	_require(int(sum.stats.low_eaten) == 2 and int(sum.stats.throws_eaten) == 2 and int(sum.stats.dmg_dealt) == 120, "MatchReview tracks stats accurately")
	_require(sum.tips.size() == 3 and ("蹲防" in String(sum.tips[0])) and ("拆投" in String(sum.tips[1])), "MatchReview produces top-3 prioritized tips: " + str(sum.tips))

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
		push_error("CHAOS_EASTER_QA FAIL: " + message)
