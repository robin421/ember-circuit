extends RefCounted
# Read-only match analytics, prioritized post-loss coaching tips, and rival intro lookup.

var stats: Array[Dictionary] = []

func _init() -> void:
	reset()

func reset() -> void:
	stats = [_blank(), _blank()]

static func _blank() -> Dictionary:
	return {
		"dmg_dealt": 0, "dmg_taken": 0, "hits": 0, "max_combo": 0,
		"blocks": 0, "low_eaten": 0, "overhead_eaten": 0,
		"throws_eaten": 0, "throws_teched": 0, "punishes_eaten": 0,
		"supers_used": 0, "taunts_done": 0,
	}

func observe(state: Dictionary, events: Array) -> void:
	for event in events:
		var etype: String = String(event.get("type", ""))
		var target: int = int(event.get("target", -1))
		if etype == "hit" and target in [0, 1]:
			var attacker: int = 1 - target
			var dmg: int = int(event.get("damage", 0))
			stats[attacker].dmg_dealt = int(stats[attacker].dmg_dealt) + dmg
			stats[attacker].hits = int(stats[attacker].hits) + 1
			stats[target].dmg_taken = int(stats[target].dmg_taken) + dmg
			var combo_now: int = int(state.fighters[target].combo)
			if combo_now > int(stats[attacker].max_combo):
				stats[attacker].max_combo = combo_now
			var lvl: String = String(event.get("level", "mid"))
			if lvl == "low":
				stats[target].low_eaten = int(stats[target].low_eaten) + 1
			elif lvl == "overhead":
				stats[target].overhead_eaten = int(stats[target].overhead_eaten) + 1
			elif lvl == "throw" and int(event.get("stage", 0)) == 0:
				stats[target].throws_eaten = int(stats[target].throws_eaten) + 1
			if bool(event.get("punish", false)):
				stats[target].punishes_eaten = int(stats[target].punishes_eaten) + 1
		elif etype == "sig_throw_start" and target in [0, 1]:
			stats[target].throws_eaten = int(stats[target].throws_eaten) + 1
		elif etype == "block" and target in [0, 1]:
			stats[target].blocks = int(stats[target].blocks) + 1
		elif etype == "throw_tech":
			if target in [0, 1]:
				stats[target].throws_teched = int(stats[target].throws_teched) + 1
			else:
				stats[0].throws_teched = int(stats[0].throws_teched) + 1
				stats[1].throws_teched = int(stats[1].throws_teched) + 1
		elif etype == "move_start" and target in [0, 1]:
			var mv: String = String(event.get("move", ""))
			if mv in ["super", "climax", "cheat_o", "cheat_p", "cheat_l"] and not bool(event.get("flurry", false)):
				stats[target].supers_used = int(stats[target].supers_used) + 1
		elif etype == "taunt_done" and target in [0, 1]:
			stats[target].taunts_done = int(stats[target].taunts_done) + 1

func summarize(loser_idx: int, winner_def: Dictionary, state: Dictionary) -> Dictionary:
	var s: Dictionary = stats[clampi(loser_idx, 0, 1)].duplicate()
	var meter_left: int = int(state.fighters[clampi(loser_idx, 0, 1)].meter)
	var tips: Array[String] = []
	if int(s.low_eaten) >= 2:
		tips.append("被下段打中 %d 次：对方出扫腿或地裂时按住 ↙ 蹲防" % int(s.low_eaten))
	if int(s.overhead_eaten) >= 2:
		tips.append("被上段/跳攻打中 %d 次：对手起跳或劈腿时改站防 ←" % int(s.overhead_eaten))
	if int(s.throws_eaten) >= 2:
		tips.append("被投 %d 次：被抓瞬间按重拳 I 拆投，或用 ←← 后撤拉开距离" % int(s.throws_eaten))
	if int(s.punishes_eaten) >= 2:
		tips.append("收招被反击 %d 次：重招别盲目挥空，被防住后可 ←← 撤开" % int(s.punishes_eaten))
	if meter_left >= 2000 and int(s.supers_used) == 0:
		tips.append("剩余 %.1f 格能量没用：攒满 2 格记得按 I+K 或 P/L 放满能大招翻盘" % (float(meter_left) / 1000.0))
	if int(s.blocks) == 0 and int(s.dmg_taken) > 0:
		tips.append("整局没有成功防御：面对压制先按住 ←/↙ 稳住，防完再反打")
	if int(s.max_combo) <= 2 and int(s.hits) >= 2:
		tips.append("最大连击仅 %d 段：命中轻拳 U 后顺手接专属四连招或必杀" % int(s.max_combo))
	var w_strength: String = String(winner_def.get("strength", ""))
	var w_weakness: String = String(winner_def.get("weakness", ""))
	if not w_weakness.is_empty():
		tips.append("针对对手（%s）：利用其弱点——%s" % [String(winner_def.get("name", "")), w_weakness])
	elif not w_strength.is_empty():
		tips.append("对手擅长 %s，多用 H 远程招或 ←← 拉开身位" % w_strength)
	if tips.size() > 3:
		tips = tips.slice(0, 3)
	return {"stats": s, "meter_left": meter_left, "tips": tips}

static func rival_lines(id0: String, id1: String, rival_table: Dictionary) -> Array[String]:
	if id0 == id1:
		var mir: Dictionary = rival_table.get("__mirror__", {})
		return [String(mir.get("p1", "冒牌货！")), String(mir.get("p2", "谁才是本体？"))]
	if id1 == "ember":
		var boss_d: Dictionary = rival_table.get("__boss__", {})
		return ["", String(boss_d.get("boss", ""))]
	if id0 == "ember":
		var boss_d2: Dictionary = rival_table.get("__boss__", {})
		return [String(boss_d2.get("boss", "")), ""]
	var pair := [id0, id1]
	pair.sort()
	var key := "%s|%s" % [pair[0], pair[1]]
	if rival_table.has(key):
		var entry: Dictionary = rival_table[key]
		return [String(entry.get(id0, "")), String(entry.get(id1, ""))]
	return ["", ""]
