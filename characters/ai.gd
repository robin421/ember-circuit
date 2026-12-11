extends RefCounted
# Reproducible decisions: no hidden timers/RNG, all choices derive from snapshot.
# Difficulty controls reaction cadence, defense discipline and conversion attempts.

const DEFAULT_DISTANCE := {
	"cinder": 10400, "vale": 7840, "atlas": 8320, "nox": 21600, "kofi": 9280,
	"suri": 8000, "jin": 13120, "mei": 9120, "akira": 14720, "ren": 7040,
	"ayu": 8320, "rafa": 9440, "dae": 6880, "celine": 13440, "bianca": 16480,
	"luana": 11680, "amadou": 8320, "tariq": 18880, "olga": 7680, "mateo": 8640,
	"ember": 13440,
}

const DEFAULT_PROFILE := {
	"cinder": "counter", "vale": "rush", "atlas": "grappler", "nox": "zoner", "kofi": "counter",
	"suri": "rush", "jin": "reach", "mei": "rush", "akira": "counter", "ren": "grappler",
	"ayu": "rush", "rafa": "rush", "dae": "grappler", "celine": "reach", "bianca": "reach",
	"luana": "rush", "amadou": "grappler", "tariq": "zoner", "olga": "grappler", "mateo": "rush",
	"ember": "boss",
}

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
	var decision := (tick + index * 5) % cadence
	var desired: int = maxi(6400, int(def.get("ai_distance", DEFAULT_DISTANCE.get(f.id, 10400))))
	var x := int(f.facing) if distance > desired else 0
	var y := 0
	var buttons := 0
	if f.state == "thrown":
		return {"x": 0, "y": 0, "buttons": 4 if eff_diff > 0 and tick % 3 == 0 else 0}
	if f.state == "down":
		return {"x": 0, "y": 0, "buttons": 3 if eff_diff > 0 and tick % 5 == 0 else 0}
	# Guard is not omniscient: reaction delay and periodic mistakes are deliberate.
	if foe.state == "attack" and int(foe.move_frame) > [10, 6, 3][eff_diff] and distance < 25600 and tick % 100 < (58 if is_boss else 55) + eff_diff * 15:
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
	if f.y == 0 and f.state in ["idle", "walk"] and distance < (9920 if profile in ["zoner", "reach", "boss"] else 7680) and bd_cycle < 3:
		return {"x": 0 if bd_cycle == 1 else -int(f.facing), "y": 0, "buttons": 0}
	if profile in ["zoner", "reach"] and distance < desired * 60 / 100:
		x = -int(f.facing)
	# Close throw (towards + HP) when standing next to a grounded opponent.
	if eff_diff > 0 and f.y == 0 and foe.y == 0 and foe.state not in ["down", "thrown", "throw_hold"]:
		var throw_mod: int = 58 if profile in ["grappler", "boss"] else 145
		if distance <= int(def.get("throw_range", 60)) * 100 and (tick + index * 17) % throw_mod == 7:
			return {"x": int(f.facing), "y": 0, "buttons": 4}
	if decision == 0 and distance < desired + 5600:
		var choice := (tick / cadence + index) % 4
		buttons = 1 << choice
		if profile == "grappler" and distance < 11840:
			x = int(f.facing)
			buttons = 4
		elif profile in ["zoner", "reach"]:
			buttons = 4 if distance > 11200 else 1
		elif profile == "rush" and distance < 8960 and choice == 3:
			buttons = 1
		elif foe.state in ["evade", "backdash"]:
			buttons = 4
	# Input real quarter-circle motions (236 and 214) over six ticks.
	var cycle := (tick + index * 19) % 90
	var special_range: int = desired + (17600 if profile in ["zoner", "boss"] else 9600)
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
					if profile in ["grappler", "boss"] and distance < 13120:
						buttons = 1 if sp_kind == "command_throw" else (4 if alt_kind == "command_throw" else 1)
					elif profile == "zoner" and distance > 14080 and moves.special.has("wave"):
						buttons = 1
					elif profile == "counter" and foe.state == "attack" and moves.special_alt.has("guard_window"):
						buttons = 4
					else:
						buttons = 4 if alt else 1
				else:
					buttons = 4 if (f.id in ["vale", "atlas", "nox"] and alt) else 1
		else:
			buttons = 0
	var super_range: int = desired + (19200 if (not moves.is_empty() and moves.super.has("wave")) else 5120)
	if eff_diff > 0 and int(f.meter) >= 1000 and distance < super_range and tick % (180 if boss_p2 else 270) < 12:
		var super_tick := tick % (180 if boss_p2 else 270)
		y = 1 if super_tick % 3 < 2 else 0
		x = 0 if super_tick % 3 == 0 else int(f.facing)
		buttons = 4 if super_tick == 11 else 0
	# Hit-confirm follow-up: cancel a confirmed normal into a quarter-circle special.
	if eff_diff > 0 and f.state == "attack" and f.confirmed:
		if f.move in ["a", "b", "c"]:
			var phase := int(state.hitstop) % 3
			y = 1 if phase > 0 else 0
			x = 0 if phase == 2 else int(f.facing)
			buttons = 1 if phase == 0 else 0
	if profile == "rush" and distance > 14400 and tick % 130 == 0:
		y = -1
	return {"x": x, "y": y, "buttons": buttons}
