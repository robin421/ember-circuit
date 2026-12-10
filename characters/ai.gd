extends RefCounted
# Reproducible decisions: no hidden timers/RNG, all choices derive from snapshot.
# Difficulty controls reaction cadence, defense discipline and conversion attempts.

const DEFAULT_DISTANCE := {
	"cinder": 6500, "vale": 4900, "atlas": 5200, "nox": 13500, "kofi": 5800,
	"suri": 5000, "jin": 8200, "mei": 5700, "akira": 9200, "ren": 4400,
	"ayu": 5200, "rafa": 5900, "dae": 4300, "celine": 8400, "bianca": 10300,
	"luana": 7300, "amadou": 5200, "tariq": 11800, "olga": 4800, "mateo": 5400,
	"ember": 8400,
}

const DEFAULT_PROFILE := {
	"cinder": "counter", "vale": "rush", "atlas": "grappler", "nox": "zoner", "kofi": "counter",
	"suri": "rush", "jin": "reach", "mei": "rush", "akira": "counter", "ren": "grappler",
	"ayu": "rush", "rafa": "rush", "dae": "grappler", "celine": "reach", "bianca": "reach",
	"luana": "rush", "amadou": "grappler", "tariq": "zoner", "olga": "grappler", "mateo": "rush",
	"ember": "boss",
}

const KEY_TO_MASK := {"a": 1, "b": 2, "c": 4, "d": 8}

static func input_for(state: Dictionary, index: int, difficulty: int = 1, definitions: Array = []) -> Dictionary:
	var f: Dictionary = state.fighters[index]
	var foe: Dictionary = state.fighters[1 - index]
	var distance := absi(int(f.x - foe.x))
	var tick := int(state.tick)
	var has_defs: bool = definitions.size() == 2
	var def: Dictionary = definitions[index] if has_defs else {}
	var moves: Dictionary = def.get("moves", {})
	var profile: String = String(def.get("ai_profile", DEFAULT_PROFILE.get(f.id, "balanced")))
	var is_boss: bool = profile == "boss" or bool(def.get("is_boss", false))
	var boss_p2: bool = is_boss and int(f.get("phase", 1)) >= 2
	var eff_diff: int = clampi(difficulty + (1 if boss_p2 else 0), 0, 2)
	var cadence: int = [24, 14, 8][eff_diff]
	if boss_p2:
		cadence = 6
	# Deterministic per-match personality drift from match seed (0 = classic pure style)
	var seed_val: int = int(state.get("rng_seed", 0))
	var drift_hash: int = ((seed_val * 2654435761) ^ (index * 7919)) & 0x7fffffff if seed_val != 0 else 0
	var drift_dist: int = ((drift_hash % 3) - 1) * 1200 if seed_val != 0 else 0
	var drift_jump: bool = seed_val != 0 and ((drift_hash >> 4) % 3 == 0)
	var drift_taunt: bool = seed_val != 0 and ((drift_hash >> 6) % 4 == 0)
	var decision := (tick + index * 5 + (drift_hash % 7)) % cadence
	var desired: int = maxi(4000, int(def.get("ai_distance", DEFAULT_DISTANCE.get(f.id, 6500))) + drift_dist)
	var x := int(f.facing) if distance > desired else 0
	var y := 0
	var buttons := 0
	if f.state == "thrown":
		return {"x": 0, "y": 0, "buttons": 4 if eff_diff > 0 and tick % 3 == 0 else 0}
	if f.state == "down":
		return {"x": 0, "y": 0, "buttons": 3 if eff_diff > 0 and tick % 5 == 0 else 0}
	# Chase arena drop if one landed close by
	var drop: Dictionary = state.get("drop", {})
	if not drop.is_empty() and String(drop.get("kind", "")) != "banana" and bool(drop.get("grounded", false)):
		var to_drop: int = int(drop.x) - int(f.x)
		if absi(to_drop) < 22000 and absi(to_drop) > 1500:
			x = signi(to_drop)
	# Guard is not omniscient: reaction delay and periodic mistakes are deliberate.
	if foe.state == "attack" and int(foe.move_frame) > [10, 6, 3][eff_diff] and distance < 16000 and tick % 100 < (58 if is_boss else 55) + eff_diff * 15:
		x = -int(f.facing)
		var foe_move: String = String(foe.move)
		var level: String = "mid"
		if has_defs and definitions[1 - index].moves.has(foe_move):
			level = String(definitions[1 - index].moves[foe_move].level)
		elif foe_move == "b":
			level = "low"
		y = 1 if level == "low" else 0
		return {"x": x, "y": y, "buttons": 0}
	# Backdash spacing escape when pressured too close (real 3-tick <-, 0, <- input)
	var bd_cycle: int = (tick + index * 13) % (64 if profile in ["zoner", "reach", "boss"] else 110)
	if f.y == 0 and f.state in ["idle", "walk"] and distance < (6200 if profile in ["zoner", "reach", "boss"] else 4800) and bd_cycle < 3:
		return {"x": 0 if bd_cycle == 1 else -int(f.facing), "y": 0, "buttons": 0}
	if profile in ["zoner", "reach"] and distance < desired * 60 / 100:
		x = -int(f.facing)
	# Playful taunt when winning comfortably at long range (chaos/seeded matches only)
	if drift_taunt and distance > 18000 and int(f.hp) > int(foe.hp) + 180 and (tick + index * 41) % 360 == 120:
		return {"x": 0, "y": 0, "buttons": 0, "macro": 3}
	# Opportunistic 2-bar Climax Ultimate via I+K chord on medium/hard difficulty.
	if eff_diff > 0 and int(f.meter) >= 2000 and distance < 11500 and (tick + index * 37) % (120 if boss_p2 else 190) == 17:
		return {"x": int(f.facing), "y": 0, "buttons": 12}
	# Signature Y throw (macro=1) up close
	if eff_diff > 0 and f.y == 0 and foe.y == 0 and foe.state not in ["down", "thrown", "throw_hold"]:
		var throw_mod: int = 58 if profile in ["grappler", "boss"] else 145
		var throw_dist: int = 7800 if profile in ["grappler", "boss"] else 6500
		if distance < throw_dist and (tick + index * 17) % throw_mod == 7:
			return {"x": 0, "y": 0, "buttons": 0, "macro": 1}
	# Ranged H move (macro=2) for zoning or closing distance
	if eff_diff > 0 and f.y == 0:
		if profile in ["zoner", "reach", "boss"] and distance > 9200 and (tick + index * 29) % (55 if boss_p2 else 74) == 11:
			return {"x": 0, "y": 0, "buttons": 0, "macro": 2}
		elif profile in ["grappler", "rush", "counter"] and distance > 8200 and distance < 15500 and (tick + index * 31) % 108 == 23:
			return {"x": 0, "y": 0, "buttons": 0, "macro": 2}
	if decision == 0 and distance < desired + 3500:
		var choice := (tick / cadence + index) % 4
		buttons = 1 << choice
		if profile == "grappler" and distance < 7400:
			x = int(f.facing)
			buttons = 4
		elif profile in ["zoner", "reach"]:
			buttons = 4 if distance > 7000 else 1
		elif profile == "rush" and distance < 5600 and choice == 3:
			buttons = 1
		elif foe.state in ["evade", "burst", "backdash"]:
			buttons = 4
	# Input real quarter-circle motions (236 and 214) over six ticks.
	var cycle := (tick + index * 19) % 90
	var special_range: int = desired + (11000 if profile in ["zoner", "boss"] else 6000)
	if eff_diff > 0 and cycle < 6 and distance < special_range:
		var use_qcb: bool = ((tick / 90) + index) % 3 == 2 and moves.has("special_3")
		var motion_dir: int = -int(f.facing) if use_qcb else int(f.facing)
		y = 1 if cycle % 3 < 2 else 0
		x = 0 if cycle % 3 == 0 else motion_dir
		if cycle == 5:
			if use_qcb:
				buttons = 1
			else:
				var alt := (tick / 90) % 2 == 1
				if not moves.is_empty():
					var sp_kind: String = String(moves.special.get("kind", "strike"))
					var alt_kind: String = String(moves.special_alt.get("kind", "strike"))
					if profile in ["grappler", "boss"] and distance < 8200:
						buttons = 1 if sp_kind == "command_throw" else (4 if alt_kind == "command_throw" else 1)
					elif profile == "zoner" and distance > 8800 and moves.special.has("wave"):
						buttons = 1
					elif profile == "counter" and foe.state == "attack" and moves.special_alt.has("guard_window"):
						buttons = 4
					else:
						buttons = 4 if alt else 1
				else:
					buttons = 4 if (f.id in ["vale", "atlas", "nox"] and alt) else 1
		else:
			buttons = 0
	var super_range: int = desired + (12000 if (not moves.is_empty() and moves.super.has("wave")) else 3200)
	if eff_diff > 0 and int(f.meter) >= 1000 and distance < super_range and tick % (180 if boss_p2 else 270) < 12:
		var super_tick := tick % (180 if boss_p2 else 270)
		y = 1 if super_tick % 3 < 2 else 0
		x = 0 if super_tick % 3 == 0 else int(f.facing)
		buttons = 4 if super_tick == 11 else 0
	# Hit-confirm follow-up: high difficulty uses character's exclusive target-combo or I+K ultimate.
	if eff_diff > 0 and f.state == "attack" and f.confirmed:
		if eff_diff == 2 and has_defs and def.has("combo_keys"):
			var keys: Array = def.combo_keys
			if f.move == "a":
				return {"x": 0, "y": 0, "buttons": int(KEY_TO_MASK.get(keys[1], 2))}
			elif f.move == "b":
				return {"x": 0, "y": 0, "buttons": int(KEY_TO_MASK.get(keys[2], 4))}
			elif f.move == "combo_bridge":
				return {"x": 0, "y": 0, "buttons": int(KEY_TO_MASK.get(keys[3], 8))}
			elif f.move == "combo_ender" and int(f.meter) >= 1000:
				return {"x": 0, "y": 0, "buttons": 12}
		if f.move in ["a", "b", "c"]:
			var phase := int(state.hitstop) % 3
			y = 1 if phase > 0 else 0
			x = 0 if phase == 2 else int(f.facing)
			buttons = 1 if phase == 0 else 0
	if (profile == "rush" or drift_jump) and distance > 9000 and tick % (95 if drift_jump else 130) == 0:
		y = -1
	return {"x": x, "y": y, "buttons": buttons}
