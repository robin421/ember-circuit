extends RefCounted
# Deterministic fighting AI: a pure function of the combat state (no hidden memory,
# no RNG). "Random" choices are hashes of state values (move serials, tick buckets)
# so a decision stays stable for the situation it is about and replays are exact.
# Difficulty 0 / 1 / 2 = Easy / Normal / Hard; every table below is indexed by it.
const Combat = preload("res://core/combat.gd")
const Buffer = preload("res://core/input_buffer.gd")
const TECH := [10, 40, 75]
const QUICK_RISE := [20, 50, 80]
const REACTION := [22, 14, 9]
const GUESS := [55, 75, 90]
const ANTI_AIR := [15, 50, 85]
const PUNISH := [10, 40, 85]
const CONFIRM := [30, 70, 100]
const CADENCE := [20, 12, 7]
const SUPER_CONFIRM := [0, 20, 70]
const REVERSAL := [0, 12, 25]
const SUPER_PUNISH := [0, 25, 50]
const JUMP_IN := [4, 8, 12]
const POSTURE := [20, 45, 60]
const CLOSE_POSTURE := [35, 75, 90]
const PROFILE_INTENT := {
	# approach / hold weights in percent; the rest is backing off
	"rush": [60, 30], "grappler": [70, 20], "counter": [35, 45], "reach": [30, 45],
	"zoner": [20, 40], "balanced": [45, 40], "boss": [50, 35],
}
const LIGHTS := ["a", "b", "crouch_a", "crouch_b"]
const HEAVIES := ["c", "crouch_c"]
const SPECIALS := ["special", "special_alt", "special_3"]
const COMMANDS := {
	"a": ["tap", 1, 0], "b": ["tap", 2, 0], "c": ["tap", 4, 0], "d": ["tap", 8, 0],
	"crouch_a": ["tap", 1, 1], "crouch_b": ["tap", 2, 1], "crouch_c": ["tap", 4, 1], "crouch_d": ["tap", 8, 1],
	"special": ["qcf", 1, 0], "special_alt": ["qcf", 4, 0], "special_3": ["qcb", 1, 0],
	"super": ["dqcf", 4, 0], "climax": ["dqcf", 8, 0],
}

# 32-bit avalanche mix (murmur3-style finaliser) so `% 100` rolls are uncorrelated for both players.
static func _hash(a: int, b: int, c: int) -> int:
	var h: int = (a * 0x9E3779B1 + b * 0x85EBCA77 + c * 0xC2B2AE3D + 0x27D4EB2F) & 0xFFFFFFFF
	h = ((h ^ (h >> 16)) * 0x85EBCA6B) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 0xC2B2AE35) & 0xFFFFFFFF
	return (h ^ (h >> 16)) & 0x7FFFFFFF

# Key for "this exchange": changes whenever either fighter starts a move.
static func _situation(me: Dictionary, other: Dictionary) -> int:
	return int(other.move_serial) * 1009 + int(me.move_serial)

static func _roll(percent: int, a: int, b: int, c: int) -> bool:
	return _hash(a, b, c) % 100 < percent

# `seed` picks another deterministic decision stream (used by balance tests); 0 is the game default.
static func input_for(state: Dictionary, index: int, difficulty: int = 1, definitions: Array = [], seed: int = 0) -> Dictionary:
	var salt: int = index + seed * 2
	var f: Dictionary = state.fighters[index]
	var foe: Dictionary = state.fighters[1 - index]
	var defs_ok: bool = definitions.size() == 2
	var def: Dictionary = definitions[index] if defs_ok else {}
	var foe_def: Dictionary = definitions[1 - index] if defs_ok else {}
	var moves: Dictionary = def.get("moves", {})
	var ai: Dictionary = def.get("ai", {})
	var profile: String = String(def.get("ai_profile", "balanced"))
	var d: int = clampi(difficulty, 0, 2)
	var boss_p2: bool = bool(def.get("is_boss", false)) and int(f.get("phase", 1)) >= 2
	if boss_p2:
		d = 2
	var tick: int = int(state.tick)
	var fwd: int = int(f.facing)
	var dist: int = absi(int(f.x - foe.x)) / Combat.SCALE
	# Motion phase: a per-player offset that changes every 2 s keeps both sides statistically equal.
	var phase: int = (tick + _hash(tick / 120, salt, 71) % 6) % 6
	var none := {"x": 0, "y": 0, "buttons": 0}

	# 1. Thrown: break the throw with HP after a human-ish delay.
	if f.state == "thrown":
		var window: int = int(f.get("throw_tech_window", 0))
		var press_at: int = Combat.TECH_WINDOW - mini(10, REACTION[d] / 2)
		if window == press_at and _roll(TECH[d], _situation(f, foe), salt, 11):
			return {"x": 0, "y": 0, "buttons": 4}
		return none
	# 2. Knocked down: quick rise (any button early in the knockdown).
	if f.state == "down":
		if int(f.action_timer) == Combat.KNOCKDOWN_TICKS - 6 and _roll(QUICK_RISE[d], _situation(f, foe), salt, 12):
			return {"x": 0, "y": 0, "buttons": 1}
		# Wake-up reversal: enter an invulnerable super during the knockdown; the buffer fires it on the first free tick.
		var timer: int = int(f.action_timer)
		if timer <= 9 and timer >= 1 and _roll(REVERSAL[d], _situation(f, foe), salt, 13):
			var sp_kind: Dictionary = moves.get("super", {})
			if int(f.meter) >= 2000:
				return _command("climax", phase, fwd, f, tick)
			if int(f.meter) >= 1000 and sp_kind.has("invuln"):
				return _command("super", phase, fwd, f, tick)
		return none
	if f.state in ["hit", "air_hit", "throw_hold", "land", "prejump", "evade", "backdash"]:
		return none
	# 3. Hit-confirm chains while our own move is connecting.
	if f.state == "attack":
		return _confirm(state, index, salt, d, moves, ai, phase, fwd)
	if f.y < 0:
		# Jump-in: attack on the way down when close.
		if f.vy > 100 and dist < 125 and moves.has("air_c"):
			return {"x": 0, "y": 0, "buttons": 4 if _roll(55, tick / 8, salt, 61) else 1}
		return none
	# 4. Block strings: keep guarding while still in blockstun.
	if f.state == "block":
		return _guard(state, index, salt, d, foe_def, true)
	# 5. Anti-air or guard against a jump-in.
	if foe.y < 0 and foe.state in ["jump", "attack"] and dist < 260:
		var toward: bool = int(foe.vx) * signi(int(f.x - foe.x)) > 0 or dist < 140
		if toward:
			var aa: String = String(ai.get("anti_air", "c"))
			var aa_range: int = 200 if aa in SPECIALS else 165
			if dist < aa_range and int(foe.vy) > -500 and _roll(ANTI_AIR[d], tick / 32, salt, 31):
				return _command(aa, phase, fwd)
			if int(foe.vy) > 0:
				return {"x": -fwd, "y": 0, "buttons": 0}
	# 6. Punish a move that whiffed or was blocked while it is still recovering.
	if foe.state == "attack" and foe.move != "" and foe_def.has("moves"):
		var fm: Dictionary = foe_def.moves.get(foe.move, {})
		var total: int = int(fm.get("startup", 0)) + int(fm.get("active", 0)) + int(fm.get("recovery", 0))
		var remaining: int = total - int(foe.move_frame)
		var recovering: bool = int(foe.move_frame) > int(fm.get("startup", 0)) + int(fm.get("active", 0))
		if recovering and not fm.has("wave") and remaining > 4:
			var spend_meter: bool = _roll(SUPER_PUNISH[d], _situation(f, foe), salt, 43)
			var choice := _punisher(ai, moves, int(f.meter) if spend_meter else 0, d, remaining, dist)
			if not choice.is_empty() and _roll(PUNISH[d], _situation(f, foe), salt, 41):
				return _command(choice, phase, fwd, f, tick)
			if choice.is_empty() and dist > 140 and remaining > 12 and d > 0 and _roll(PUNISH[d], _situation(f, foe), salt, 41):
				if bool(f.run):
					return {"x": fwd, "y": 0, "buttons": 0}
				return {"x": fwd if tick % 2 == 0 else 0, "y": 0, "buttons": 0}
	# 7. Defend against attacks and projectiles in range.
	var threat := _threat(state, index, foe_def, dist)
	if threat:
		var seen: bool = foe.state != "attack" or int(foe.move_frame) > REACTION[d]
		var posture: int = int(CLOSE_POSTURE[d]) if dist <= 140 else int(POSTURE[d])
		if seen or _roll(posture, _situation(f, foe), salt, 22):
			return _guard(state, index, salt, d, foe_def, seen)
	# 8. Neutral game.
	return _neutral(state, index, salt, d, def, ai, moves, profile, dist, phase, fwd, boss_p2)

const SEQUENCES := {"qcf": [2, 3, 6], "qcb": [2, 1, 4], "dqcf": [2, 3, 6, 2, 3, 6]}

# Commands for one move. Motions are driven by our own input history (part of the state),
# so whatever we were holding before, a quarter circle completes in exactly three ticks.
static func _command(move: String, phase: int, fwd: int, f: Dictionary = {}, tick: int = 0) -> Dictionary:
	if move == "throw":
		return {"x": fwd, "y": 0, "buttons": 4}
	var spec: Array = COMMANDS.get(move, ["tap", 1, 0])
	if String(spec[0]) == "tap":
		return {"x": 0, "y": int(spec[2]), "buttons": int(spec[1])}
	var sequence: Array = SEQUENCES[String(spec[0])]
	var history: Array = f.get("history", [])
	var done: int = _motion_progress(history, sequence, tick)
	# Repeating a quarter circle right after another would read as the super motion:
	# step back once first so two specials stay two specials.
	if done == 0 and sequence.size() == 3 and Buffer.motion(history, [2, 3, 6], Buffer.DOUBLE_MOTION_WINDOW, tick):
		return _direction(4, fwd)
	var direction: int = int(sequence[mini(done, sequence.size() - 1)])
	var out := _direction(direction, fwd)
	if done >= sequence.size() - 1:
		out["buttons"] = int(spec[1])
	return out

static func _direction(code: int, fwd: int) -> Dictionary:
	var relative: int = (code - 1) % 3 - 1
	var vertical: int = 1 - (code - 1) / 3
	return {"x": relative * fwd, "y": vertical, "buttons": 0}

# Length of the longest prefix of `sequence` that ends the recent (compressed) direction history.
static func _motion_progress(history: Array, sequence: Array, tick: int) -> int:
	var dirs: Array = []
	for sample in history:
		if int(sample.t) < tick - 10:
			continue
		var code: int = int(sample.d)
		if dirs.is_empty() or dirs.back() != code:
			dirs.append(code)
	for length in range(mini(sequence.size() - 1, dirs.size()), 0, -1):
		if dirs.slice(dirs.size() - length) == sequence.slice(0, length):
			return length
	return 0

static func _confirm(state: Dictionary, index: int, salt: int, d: int, moves: Dictionary, ai: Dictionary, phase: int, fwd: int) -> Dictionary:
	var f: Dictionary = state.fighters[index]
	var foe: Dictionary = state.fighters[1 - index]
	var none := {"x": 0, "y": 0, "buttons": 0}
	if not bool(f.confirmed) or foe.state not in ["hit", "air_hit"] or moves.is_empty():
		return none
	if not _roll(CONFIRM[d], _situation(foe, f), salt, 51):
		return none
	var move: String = String(f.move)
	if move in LIGHTS:
		var heavy := "crouch_c" if move.begins_with("crouch") else "c"
		return _command(heavy, phase, fwd)
	if move in HEAVIES and d >= 1:
		var spend: int = _hash(_situation(foe, f), salt, 56) % 100
		if int(f.meter) >= 2000 and foe.state == "hit" and spend < SUPER_CONFIRM[d]:
			return _command("climax", phase, fwd, f, int(state.tick))
		var sp: Dictionary = moves.get("super", {})
		if int(f.meter) >= 1000 and foe.state == "hit" and spend < SUPER_CONFIRM[d] and sp.get("kind", "strike") == "strike":
			return _command("super", phase, fwd, f, int(state.tick))
		var ender: String = String(ai.get("bnb", ["", "", ""])[2])
		if ender == "":
			return none
		return _command(ender, phase, fwd)
	return none

static func _punisher(ai: Dictionary, moves: Dictionary, meter: int, d: int, remaining: int, dist: int) -> String:
	var options: Array = ai.get("punish", ["c", "a"]).duplicate()
	if meter >= 2000 and d >= 1:
		options.push_front("climax")
	elif meter >= 1000 and d >= 1 and moves.get("super", {}).get("kind", "strike") == "strike" and not moves.get("super", {}).has("wave"):
		options.push_front("super")
	var reach: Dictionary = ai.get("reach", {})
	for key in options:
		var m: Dictionary = moves.get(key, {})
		if m.is_empty():
			continue
		var input_ticks: int = 6 if key in ["super", "climax"] else (3 if key in SPECIALS else 1)
		var box: Array = m.get("hitbox", [0, 0, 0, 0])
		var tip: int = int(reach.get(key, int(box[0]) + int(box[2])))
		if key in ["super", "climax"]:
			tip = int(box[0]) + int(box[2]) + int(m.get("travel", 0)) * int(m.get("startup", 0)) / 100
		if int(m.get("startup", 0)) + input_ticks < remaining and dist <= tip + 26:
			return String(key)
	return ""

static func _threat(state: Dictionary, index: int, foe_def: Dictionary, dist: int) -> bool:
	var f: Dictionary = state.fighters[index]
	var foe: Dictionary = state.fighters[1 - index]
	for wave in state.waves:
		if int(wave.i) == 1 - index:
			var gap: int = (int(f.x) - int(wave.x)) * signi(int(wave.vx)) / Combat.SCALE
			if gap > -40 and gap < 300:
				return true
	if foe.state != "attack" or foe.move == "" or not foe_def.has("moves"):
		return false
	var m: Dictionary = foe_def.moves.get(foe.move, {})
	if int(foe.move_frame) > int(m.get("startup", 0)) + int(m.get("active", 0)):
		return false
	var box: Array = m.get("hitbox", [0, 0, 0, 0])
	var tip: int = int(box[0]) + int(box[2]) + int(m.get("travel", 0)) * int(m.get("startup", 0)) / 100
	if m.has("wave"):
		tip = 400
	return dist <= tip + 70

static func _guard(state: Dictionary, index: int, salt: int, d: int, foe_def: Dictionary, seen: bool) -> Dictionary:
	var f: Dictionary = state.fighters[index]
	var foe: Dictionary = state.fighters[1 - index]
	var level := "mid"
	var key: int = _situation(f, foe)
	if foe.state == "attack" and foe.move != "" and foe_def.has("moves"):
		level = String(foe_def.moves.get(foe.move, {}).get("level", "mid"))
	else:
		for wave in state.waves:
			if int(wave.i) == 1 - index and foe_def.has("moves"):
				level = String(foe_def.moves.get(String(wave.move), {}).get("level", "mid"))
				key = int(wave.x) / 1000
	var crouch: bool = level != "overhead"
	if seen and not _roll(GUESS[d], key, salt, 21):
		crouch = level == "overhead"
	if not seen:
		crouch = true
	return {"x": -int(f.facing), "y": 1 if crouch else 0, "buttons": 0}

static func _neutral(state: Dictionary, index: int, salt: int, d: int, def: Dictionary, ai: Dictionary, moves: Dictionary,
		profile: String, dist: int, phase: int, fwd: int, boss_p2: bool) -> Dictionary:
	var f: Dictionary = state.fighters[index]
	var foe: Dictionary = state.fighters[1 - index]
	var tick: int = int(state.tick)
	var desired: int = maxi(80, int(def.get("ai_distance", 10400)) / Combat.SCALE)
	var weights: Array = PROFILE_INTENT.get(profile, PROFILE_INTENT.balanced)
	var intent_roll: int = _hash(tick / 30, salt, 52) % 100
	var intent := "approach" if intent_roll < int(weights[0]) else ("hold" if intent_roll < int(weights[0]) + int(weights[1]) else "retreat")
	var x := 0
	if intent == "approach":
		x = fwd if dist > desired - 20 else 0
	elif intent == "hold":
		x = fwd if dist > desired + 40 else (-fwd if dist < desired - 40 else 0)
	else:
		x = -fwd if dist < desired + 60 else 0
	var cadence: int = 6 if boss_p2 else int(CADENCE[d])
	var plan_bucket: int = (tick + _hash(tick / 120, salt, 71) % 6) / 6
	var reach: Dictionary = ai.get("reach", {})
	var throw_px: int = int(def.get("throw_range", 90))
	# Multi-tick plans (motions) stay committed for the whole 6-tick bucket.
	var plan_roll: int = _hash(plan_bucket, salt, 54) % 100
	var zoning: String = String(ai.get("zoning", ""))
	var own_wave := false
	for wave in state.waves:
		if int(wave.i) == index:
			own_wave = true
	if zoning != "" and not own_wave and dist > 280 and plan_roll < (45 if profile in ["zoner", "boss"] else 20) and d > 0:
		return _command(zoning, phase, fwd)
	var cmd_throw: String = String(ai.get("command_throw", ""))
	if cmd_throw != "" and dist <= int(reach.get(cmd_throw, 100)) * 85 / 100 and plan_roll < (25 if profile == "grappler" else 12) and foe.state in ["idle", "walk", "crouch"] and d > 0:
		return _command(cmd_throw, phase, fwd)
	var meter: int = int(f.meter)
	if meter >= 1000 and d > 0:
		var sp: Dictionary = moves.get("super", {})
		# Spending decisions use 1 s buckets: a 6-tick bucket would re-roll ten times a second.
		var spend_roll: int = _hash(tick / 60, salt, 57) % 100
		if meter >= 2000:
			spend_roll /= 2
		if sp.has("wave") and dist > 260 and spend_roll < 7:
			return _command("super", phase, fwd, f, int(state.tick))
		if sp.get("kind", "") == "command_throw" and dist < 120 and foe.state in ["idle", "walk", "crouch"] and spend_roll < 8:
			return _command("super", phase, fwd, f, int(state.tick))
		if sp.get("kind", "strike") == "strike" and not sp.has("wave") and dist < 170 and spend_roll < 2 and d == 2:
			return _command("super", phase, fwd, f, int(state.tick))
		if meter >= 2000 and dist < 175 and spend_roll < 2 and d == 2:
			return _command("climax", phase, fwd, f, int(state.tick))
	# Hold attacks while the opponent is airborne so the anti-air check stays available.
	if _hash(tick, salt, 70) % cadence != 0 or foe.y < 0:
		return {"x": x, "y": 0, "buttons": 0}
	var act_roll: int = _hash(tick, salt, 55) % 100
	if dist <= throw_px - 6 and foe.state in ["idle", "walk", "crouch", "block"] and act_roll < (55 if profile == "grappler" else 25):
		return {"x": fwd, "y": 0, "buttons": 4}
	var poke: String = String(ai.get("poke", "crouch_b"))
	var poke_reach: int = int(reach.get(poke, 120)) + 26
	if dist <= 110 and act_roll < 55:
		var close := "crouch_a" if act_roll % 2 == 0 else "a"
		if act_roll < 22:
			close = "c"
		return _command(close, phase, fwd)
	if dist <= poke_reach and dist >= poke_reach * 55 / 100 and act_roll < 60:
		return _command(poke, phase, fwd)
	if dist >= 190 and dist <= 330 and act_roll < int(JUMP_IN[d]) * 3 and foe.state != "attack":
		return {"x": fwd, "y": -1, "buttons": 0}
	return {"x": x, "y": 0, "buttons": 0}
