extends RefCounted
const Buffer = preload("res://core/input_buffer.gd")
const SCALE = 100
const REPLAY_VERSION = 6
const ROLL_TICKS = 28
const ROLL_MOBILE = 12
const BACKDASH_TICKS = 22
const BACKDASH_INVULN = 7
const BACKDASH_RECOVERY = 5
const MUTATORS = ["hyper_meter", "rage_comeback", "moon_dojo", "turbo", "hot_start"]
const DROP_KINDS = ["meat", "battery", "chili", "banana"]
const ROSTER = [
	"cinder", "vale", "atlas", "nox", "kofi",
	"suri", "jin", "mei", "akira", "ren",
	"ayu", "rafa", "dae", "celine", "bianca",
	"luana", "amadou", "tariq", "olga", "mateo",
]
var data: Array = []
var state: Dictionary
var events: Array = []

func _init(ids: Array = ["cinder","vale"], options: Dictionary = {}) -> void:
	var seed_val: int = int(options.get("seed", 0))
	var chaos: bool = bool(options.get("chaos", seed_val != 0))
	var rng_val: int = (seed_val & 0x7fffffff) if seed_val != 0 else 0
	var forced_mutator: String = String(options.get("mutator", ""))
	var mutator: String = "none"
	if not forced_mutator.is_empty():
		mutator = forced_mutator
	elif chaos and seed_val != 0 and not options.get("training", false):
		rng_val = (rng_val * 1103515245 + 12345) & 0x7fffffff
		if (rng_val % 100) < 40:
			rng_val = (rng_val * 1103515245 + 12345) & 0x7fffffff
			mutator = MUTATORS[rng_val % MUTATORS.size()]
	var drop_tick: int = int(options.get("drop_tick", 0))
	if drop_tick == 0 and chaos and seed_val != 0 and not options.get("training", false):
		rng_val = (rng_val * 1103515245 + 12345) & 0x7fffffff
		drop_tick = 900 + (rng_val % 1800)
	var default_meter: int = 3000 if options.get("training", false) else (2000 if mutator == "hot_start" else 0)
	var fighters: Array = []
	var spawn: Array = options.get("spawn", [350, 610])
	for i in range(2):
		var definition = JSON.parse_string(FileAccess.get_file_as_string("res://characters/%s.json" % ids[i]))
		data.append(definition)
		var bonus_hp: int = int(options.get("bonus_hp_p2", 0)) if i == 1 else 0
		var max_hp: int = int(definition.health) + bonus_hp
		var dmg_mult: int = int(definition.get("damage_mult", 100))
		if i == 1 and options.has("dmg_mult_p2"):
			dmg_mult = int(options.get("dmg_mult_p2", dmg_mult))
		var init_meter: int = int(options.get("initial_meter_p1" if i == 0 else "initial_meter_p2", options.get("initial_meter", default_meter)))
		fighters.append({
			"id": ids[i],
			"x": int(spawn[i]) * SCALE, "y": 0, "vy": 0,
			"facing": 1 if i == 0 else -1,
			"hp": max_hp, "max_hp": max_hp,
			"meter": clampi(init_meter, 0, 3000),
			"damage_mult": dmg_mult,
			"phase": 1, "armor": 0, "chili_timer": 0,
			"state": "idle", "move": "", "move_frame": 0,
			"hit": false, "confirmed": false, "flurry_left": 0,
			"stun": 0, "combo": 0,
			"previous_buttons": 0, "pressed": 0,
			"jump_pressed": false, "jump_start": 0,
			"vx": 0, "action_timer": 0, "invulnerable": 0, "burst": 0,
			"throw_immune": 0, "throw_attacker": -1, "throw_damage": 0,
			"throw_mode": "", "throw_move": "", "throw_stage": 0,
			"throw_stage_tick": 0, "throw_tech_window": 0,
			"last_forward": -99, "was_forward": false, "run": false,
			"input": {"x": 0, "y": 0, "buttons": 0}, "history": [], "command": {},
		})
	state = {
		"version": REPLAY_VERSION,
		"training": options.get("training", false),
		"refill_meter": options.get("refill_meter", true),
		"idle_reset": 0, "tick": 0, "time": 99 * 60,
		"hitstop": 0, "winner": -1, "over": false,
		"rng_seed": seed_val, "rng": rng_val, "chaos": chaos,
		"mutator": mutator, "drop_tick": drop_tick,
		"forced_drop_kind": String(options.get("drop_kind", "")),
		"drop": {}, "challenger": bool(options.get("challenger", false)),
		"fighters": fighters, "waves": [],
	}

func _next_rng() -> int:
	state.rng = (int(state.rng) * 1103515245 + 12345) & 0x7fffffff
	return int(state.rng)

func snapshot() -> Dictionary:
	return state.duplicate(true)

func restore(value: Dictionary) -> void:
	state = _normalize(value)
	if not state.has("waves"): state.waves = []
	if not state.has("rng_seed"): state.rng_seed = 0
	if not state.has("rng"): state.rng = 0
	if not state.has("chaos"): state.chaos = false
	if not state.has("mutator"): state.mutator = "none"
	if not state.has("drop_tick"): state.drop_tick = 0
	if not state.has("forced_drop_kind"): state.forced_drop_kind = ""
	if not state.has("drop"): state.drop = {}
	if not state.has("challenger"): state.challenger = false
	data.clear()
	for f in state.fighters:
		var def = JSON.parse_string(FileAccess.get_file_as_string("res://characters/%s.json" % f.id))
		data.append(def)
		if not f.has("flurry_left"): f.flurry_left = 0
		if not f.has("max_hp"): f.max_hp = int(def.health)
		if not f.has("damage_mult"): f.damage_mult = int(def.get("damage_mult", 100))
		if not f.has("phase"): f.phase = 1
		if not f.has("armor"): f.armor = 0
		if not f.has("chili_timer"): f.chili_timer = 0
		if not f.has("throw_mode"): f.throw_mode = ""
		if not f.has("throw_move"): f.throw_move = ""
		if not f.has("throw_stage"): f.throw_stage = 0
		if not f.has("throw_stage_tick"): f.throw_stage_tick = 0
		if not f.has("throw_tech_window"): f.throw_tech_window = 0
	events.clear()

func _normalize(value):
	if value is float:
		return int(value)
	if value is Dictionary:
		var result := {}
		for key in value: result[key] = _normalize(value[key])
		return result
	if value is Array:
		var result: Array = []
		for item in value: result.append(_normalize(item))
		return result
	return value

func _is_crossup_active(i: int) -> bool:
	var f: Dictionary = state.fighters[i]
	if f.state != "attack" or f.move.is_empty():
		return false
	var m: Dictionary = data[i].moves.get(f.move, {})
	return bool(m.get("crossup_dash", false)) and f.move_frame > int(m.get("startup", 0)) and f.move_frame <= int(m.get("startup", 0)) + int(m.get("active", 0))

func step(inputs: Array) -> void:
	events.clear()
	if state.over:
		return
	state.tick += 1
	for i in range(2):
		Buffer.sample(state.fighters[i], inputs[i], state.tick)
	if state.hitstop > 0:
		for f in state.fighters:
			if not f.command.is_empty(): f.command.expires += 1
		state.hitstop -= 1
		return
	if not state.get("training", false):
		state.time -= 1
	for i in range(2):
		_update(i)
	_pushboxes()
	for event in events:
		if event.type == "roll_cross":
			for i in range(2):
				var fighter: Dictionary = state.fighters[i]
				if fighter.state not in ["attack", "evade", "backdash", "throw_hold", "thrown"]:
					fighter.facing = 1 if fighter.x < state.fighters[1 - i].x else -1
	_step_drop()
	var contacts: Array = []
	for i in range(2):
		var a: Dictionary = state.fighters[i]
		var b: Dictionary = state.fighters[1 - i]
		if a.state == "attack" and not a.hit:
			var m: Dictionary = data[i].moves[a.move]
			if m.get("kind", "strike") == "taunt":
				continue
			if m.has("wave"):
				if a.move_frame == int(m.startup) + 1:
					a.hit = true
					var wy: int = int(m.get("wave_y", -6000))
					var wpower: int = 2 if int(m.get("cost", 0)) >= 1000 else 1
					state.waves.append({
						"i": i, "move": a.move,
						"x": int(a.x) + 3400 * int(a.facing), "y": int(a.y) + wy,
						"vx": int(m.wave[0]) * int(a.facing), "life": int(m.wave[1]),
						"style": String(m.get("wave_style", "blade")),
						"power": wpower,
					})
					events.append({"type": "wave_release", "target": i, "move": a.move})
				continue
			if a.move_frame > m.startup and a.move_frame <= m.startup + m.active:
				var kind: String = m.get("kind", "strike")
				if kind in ["throw", "command_throw", "sig_throw"]:
					if a.y == 0 and b.y == 0 and b.throw_immune == 0 and b.stun == 0 and b.state not in ["thrown", "down", "prejump", "throw_hold"] and absi(int(a.x - b.x)) <= int(m.hitbox[2]) * SCALE:
						contacts.append({"attacker": i, "blocked": false, "move": a.move, "facing": a.facing, "kind": kind})
					continue
				var hb := hitbox(i)
				if b.invulnerable == 0 and b.state not in ["thrown", "down", "throw_hold"] and hb.size.x > 0 and hb.intersects(hurtbox(1 - i)):
					var guarding := _guarding(b, m.level, -int(b.facing))
					contacts.append({
						"attacker": i, "blocked": guarding, "move": a.move, "facing": a.facing,
						"kind": "strike", "counter": b.state == "attack",
						"shield": m.level == "mid" and _shield_active(1 - i),
						"punish": _in_recovery(1 - i),
					})
	var wave_contacts := _step_waves()
	var both_throw: bool = contacts.size() == 2 and contacts[0].get("kind", "strike") in ["throw", "sig_throw"] and contacts[1].get("kind", "strike") in ["throw", "sig_throw"]
	var both_heavy_strike: bool = false
	if contacts.size() == 2 and contacts[0].get("kind", "strike") == "strike" and contacts[1].get("kind", "strike") == "strike":
		if not contacts[0].blocked and not contacts[1].blocked and not contacts[0].shield and not contacts[1].shield:
			var d0: int = int(data[contacts[0].attacker].moves[contacts[0].move].damage)
			var d1: int = int(data[contacts[1].attacker].moves[contacts[1].move].damage)
			both_heavy_strike = d0 >= 55 and d1 >= 55
	if both_throw:
		for f in state.fighters:
			f.state = "idle"
			f.move = ""
			f.action_timer = 12
			f.throw_immune = 30
		events.append({"type": "throw_tech", "target": -1})
	elif both_heavy_strike:
		for c in contacts:
			var att: Dictionary = state.fighters[c.attacker]
			att.hit = true
			att.confirmed = true
			att.x = clampi(int(att.x) - int(att.facing) * 2600, 50 * SCALE, 910 * SCALE)
		state.hitstop = maxi(int(state.hitstop), 10)
		events.append({"type": "clash", "target": -1, "x": (int(state.fighters[0].x) + int(state.fighters[1].x)) / 2})
	else:
		for contact in contacts:
			_resolve(contact)
	for contact in wave_contacts:
		_resolve(contact)
	for f in state.fighters:
		f.x = clampi(int(f.x), 50 * SCALE, 910 * SCALE)
	if state.get("training", false):
		var neutral: bool = true
		for f in state.fighters:
			if state.get("refill_meter", true):
				f.meter = 3000
			if f.state in ["attack", "hit", "block", "down", "thrown", "throw_hold"]: neutral = false
		state.idle_reset = int(state.idle_reset) + 1 if neutral else 0
		if state.idle_reset >= 90 or state.fighters[0].hp <= 0 or state.fighters[1].hp <= 0:
			for i in range(2): state.fighters[i].hp = int(state.fighters[i].max_hp)
		return
	if state.fighters[0].hp <= 0 or state.fighters[1].hp <= 0 or state.time <= 0:
		state.over = true
		var double_ko: bool = state.fighters[0].hp <= 0 and state.fighters[1].hp <= 0
		var h0: int = int(state.fighters[0].hp) * int(state.fighters[1].max_hp)
		var h1: int = int(state.fighters[1].hp) * int(state.fighters[0].max_hp)
		state.winner = -1 if h0 == h1 else (0 if h0 > h1 else 1)
		events.append({"type": "round_end", "double_ko": double_ko})

func _step_drop() -> void:
	if int(state.drop_tick) > 0 and int(state.tick) == int(state.drop_tick) and state.drop.is_empty():
		var kind: String = String(state.get("forced_drop_kind", ""))
		if kind.is_empty():
			kind = DROP_KINDS[_next_rng() % DROP_KINDS.size()]
		var mid_x: int = clampi((int(state.fighters[0].x) + int(state.fighters[1].x)) / 2, 160 * SCALE, 800 * SCALE)
		state.drop = {"kind": kind, "x": mid_x, "y": -24000, "vy": 0, "grounded": false, "life": 480}
		events.append({"type": "drop_spawn", "kind": kind, "x": mid_x})
	if state.drop.is_empty():
		return
	var d: Dictionary = state.drop
	if not bool(d.grounded):
		d.y = int(d.y) + int(d.vy)
		d.vy = int(d.vy) + 45
		if int(d.y) >= 0:
			d.y = 0
			d.vy = 0
			d.grounded = true
	d.life = int(d.life) - 1
	if int(d.life) <= 0:
		state.drop = {}
		return
	var dbox := Rect2(float(d.x) / SCALE - 18.0, 420.0 + float(d.y) / SCALE - 34.0, 36.0, 34.0)
	for i in range(2):
		var f: Dictionary = state.fighters[i]
		if f.state in ["down", "thrown", "throw_hold"]:
			continue
		var touched: bool = hurtbox(i).intersects(dbox) or (f.state == "attack" and hitbox(i).intersects(dbox))
		if touched:
			var kind: String = String(d.kind)
			var dx: int = int(d.x)
			state.drop = {}
			match kind:
				"meat":
					f.hp = mini(int(f.max_hp), int(f.hp) + 180)
				"battery":
					f.meter = mini(3000, int(f.meter) + 1500)
				"chili":
					f.hp = maxi(1, int(f.hp) - 40)
					f.chili_timer = 300
				"banana":
					f.state = "down"
					f.move = ""
					f.stun = 0
					f.action_timer = 35
					f.combo = 0
					f.run = false
			events.append({"type": "drop_pickup", "target": i, "kind": kind, "x": dx})
			return

func _check_boss_phase2(idx: int) -> void:
	var b: Dictionary = state.fighters[idx]
	if bool(data[idx].get("is_boss", false)) and int(b.phase) == 1 and int(b.hp) > 0 and int(b.hp) * 2 <= int(b.max_hp):
		b.phase = 2
		state.hitstop = maxi(int(state.hitstop), 10)
		events.append({"type": "boss_phase2", "target": idx})

func _scaled_damage(attacker_idx: int, base_dmg: int, apply_combo: bool = true, victim_combo: int = 0) -> int:
	if base_dmg <= 0:
		return 0
	var a: Dictionary = state.fighters[attacker_idx]
	var dmg: int = maxi(10, base_dmg * (100 - mini(victim_combo * 10, 60)) / 100) if apply_combo else base_dmg
	var mult: int = int(a.get("damage_mult", 100))
	if bool(data[attacker_idx].get("is_boss", false)) and int(a.get("phase", 1)) >= 2:
		mult += 10
	if mult != 100:
		dmg = dmg * mult / 100
	if int(a.burst) > 0:
		dmg = dmg * 120 / 100
	if int(a.get("chili_timer", 0)) > 0:
		dmg = dmg * 140 / 100
	if String(state.get("mutator", "none")) == "rage_comeback" and int(a.hp) * 100 <= int(a.max_hp) * 30:
		dmg = dmg * 135 / 100
	return dmg

func _gain_meter(fighter: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	var gain: int = amount
	if String(state.get("mutator", "none")) == "hyper_meter":
		gain = gain * 150 / 100
	fighter.meter = mini(3000, int(fighter.meter) + gain)

func _update(i: int) -> void:
	var f: Dictionary = state.fighters[i]
	var opponent: Dictionary = state.fighters[1 - i]
	if f.state not in ["attack", "evade", "backdash", "throw_hold", "thrown"]:
		f.facing = 1 if f.x < opponent.x else -1
	f.invulnerable = maxi(0, int(f.invulnerable) - 1)
	f.burst = maxi(0, int(f.burst) - 1)
	f.throw_immune = maxi(0, int(f.throw_immune) - 1)
	f.chili_timer = maxi(0, int(f.get("chili_timer", 0)) - 1)
	if f.state == "thrown":
		if String(f.get("throw_mode", "")) == "script":
			f.invulnerable = 2
			if int(f.get("throw_tech_window", 0)) > 0:
				var tech_pressed: bool = (int(f.pressed) & 4) != 0 or String(f.command.get("move", "")) == "sig_throw"
				if tech_pressed:
					f.state = "idle"
					f.action_timer = 12
					f.throw_immune = 30
					f.throw_mode = ""
					f.throw_move = ""
					f.throw_tech_window = 0
					f.invulnerable = 0
					f.command = {}
					var thrower: Dictionary = state.fighters[int(f.throw_attacker)]
					thrower.state = "idle"
					thrower.move = ""
					thrower.move_frame = 0
					thrower.throw_stage = 0
					thrower.throw_stage_tick = 0
					thrower.invulnerable = 0
					thrower.action_timer = 12
					thrower.x = clampi(int(thrower.x) - int(thrower.facing) * 1800, 50 * SCALE, 910 * SCALE)
					events.append({"type": "throw_tech", "target": i})
					return
				f.throw_tech_window = int(f.throw_tech_window) - 1
			return
		if int(f.pressed) & 4:
			f.state = "idle"
			f.action_timer = 12
			f.throw_immune = 30
			var thrower: Dictionary = state.fighters[int(f.throw_attacker)]
			thrower.state = "idle"
			thrower.move = ""
			thrower.action_timer = 12
			thrower.x -= int(thrower.facing) * 1800
			events.append({"type": "throw_tech", "target": i})
			return
		f.action_timer -= 1
		if f.action_timer <= 0:
			f.hp = maxi(0, int(f.hp) - int(f.throw_damage))
			f.state = "down"
			f.action_timer = 32
			f.x -= int(f.facing) * 2400
			_check_boss_phase2(i)
			events.append({"type": "hit", "target": i, "damage": f.throw_damage, "move": "throw", "level": "throw"})
		return
	if f.state == "throw_hold":
		f.invulnerable = 2
		var m_hold: Dictionary = data[i].moves[f.move]
		var script: Dictionary = m_hold.get("throw_script", {})
		var stages: Array = script.get("stages", [])
		if stages.is_empty():
			f.state = "idle"
			f.move = ""
			return
		var st_idx: int = clampi(int(f.throw_stage), 0, stages.size() - 1)
		var st: Dictionary = stages[st_idx]
		f.throw_stage_tick = int(f.throw_stage_tick) + 1
		f.move_frame = int(f.move_frame) + 1
		var atk_dx: int = int(st.get("atk_dx", 0))
		if atk_dx != 0:
			f.x = clampi(int(f.x) + atk_dx * int(f.facing), 50 * SCALE, 910 * SCALE)
		if int(f.throw_stage_tick) >= int(st.get("frames", 12)):
			var raw_dmg: int = int(st.get("damage", 0))
			if raw_dmg > 0:
				var dmg: int = _scaled_damage(i, raw_dmg, false)
				opponent.hp = maxi(0, int(opponent.hp) - dmg)
				opponent.combo = int(opponent.combo) + 1
				state.hitstop = maxi(int(state.hitstop), int(st.get("hitstop", 4)))
				_check_boss_phase2(1 - i)
				events.append({
					"type": "hit", "target": 1 - i, "damage": dmg,
					"move": f.move, "level": "throw",
					"stage": st_idx, "vfx": String(st.get("vfx", "slam")),
					"shake": int(st.get("shake", 8)),
				})
			f.throw_stage = st_idx + 1
			f.throw_stage_tick = 0
			if int(f.throw_stage) >= stages.size():
				var dir: int = int(f.facing)
				var end_dx: int = int(script.get("end_dx", 120)) * SCALE
				var swap: bool = bool(script.get("end_swap", false))
				var mv_name: String = f.move
				opponent.x = clampi(int(f.x) + (-end_dx if swap else end_dx) * dir, 50 * SCALE, 910 * SCALE)
				if absi(int(opponent.x - f.x)) < 4400:
					f.x = clampi(int(opponent.x) + (4400 if swap else -4400) * dir, 50 * SCALE, 910 * SCALE)
				opponent.y = 0
				opponent.vy = 0
				opponent.state = "down"
				opponent.action_timer = int(script.get("knockdown", 38))
				opponent.throw_mode = ""
				opponent.throw_move = ""
				opponent.throw_tech_window = 0
				opponent.invulnerable = 0
				opponent.combo = 0
				f.state = "idle"
				f.move = ""
				f.move_frame = 0
				f.throw_stage = 0
				f.throw_stage_tick = 0
				f.invulnerable = 0
				f.action_timer = 8
				events.append({"type": "sig_throw_end", "target": 1 - i, "attacker": i, "move": mv_name, "swap": swap})
				events.append({"type": "knockdown", "target": 1 - i})
		return
	if f.state == "down" and int(f.pressed) & 3 == 3:
		f.action_timer = mini(int(f.action_timer), 8)
		f.throw_immune = 30
		events.append({"type": "recovery", "target": i})
	if f.action_timer > 0:
		f.action_timer -= 1
		if f.state == "evade" and f.action_timer >= ROLL_MOBILE:
			var was_left: bool = f.x < opponent.x
			f.x = clampi(int(f.x) + int(f.vx), 50 * SCALE, 910 * SCALE)
			if was_left != (f.x < opponent.x):
				events.append({"type": "roll_cross", "target": i})
		elif f.state == "evade" and f.action_timer == ROLL_MOBILE - 1:
			f.facing = 1 if f.x < opponent.x else -1
		elif f.state == "backdash" and f.action_timer >= BACKDASH_RECOVERY:
			f.x = clampi(int(f.x) + int(f.vx), 50 * SCALE, 910 * SCALE)
		if f.action_timer == 0:
			f.state = "idle"
		return
	if f.jump_start > 0:
		f.jump_start -= 1
		if f.jump_start == 0:
			f.vy = int(data[i].jump) if f.input.y < 0 else int(data[i].jump) * 65 / 100
			f.y = -1
			f.state = "jump"
		return
	if f.y < 0 or f.vy < 0:
		var gravity: int = 38 if String(state.get("mutator", "none")) == "moon_dojo" else 55
		f.x += int(f.vx)
		f.y += f.vy
		f.vy += gravity
		if f.y >= 0:
			f.y = 0
			f.vy = 0
			if f.state == "attack" and data[i].moves[f.move].has("landing"):
				f.action_timer = int(data[i].moves[f.move].landing)
				f.state = "idle"
				f.move = ""
				f.armor = 0
				return
	if f.stun > 0:
		f.stun -= 1
		if f.stun == 0:
			f.state = "idle"
			f.combo = 0
		return
	if f.state == "attack":
		f.move_frame += 1
		var current: Dictionary = data[i].moves[f.move]
		var past_active: bool = f.move_frame > int(current.startup) + int(current.active)
		var can_flurry: bool = int(f.get("flurry_left", 1)) > 1 and past_active and ((f.confirmed and opponent.state == "hit") or bool(current.get("always_flurry", false)))
		var can_auto: bool = not can_flurry and current.has("auto_chain") and past_active and ((f.confirmed and opponent.state == "hit") or bool(current.get("always_chain", false)))
		if can_flurry:
			f.flurry_left = int(f.flurry_left) - 1
			f.move_frame = 1
			f.hit = false
			f.confirmed = false
			if opponent.state == "hit" and (bool(current.get("lock_close", false)) or absi(int(opponent.x - f.x)) > 6200):
				opponent.x = clampi(int(f.x) + int(f.facing) * 5400, 50 * SCALE, 910 * SCALE)
				if bool(current.get("lock_close", false)):
					opponent.y = mini(0, maxi(-1600, int(opponent.y)))
					opponent.vy = 0
			events.append({"type": "move_start", "target": i, "move": f.move, "cancelled_from": f.move, "flurry": true})
		elif can_auto:
			var prev_move: String = f.move
			f.move = String(current.auto_chain)
			f.move_frame = 1
			f.hit = false
			f.confirmed = false
			current = data[i].moves[f.move]
			f.flurry_left = int(current.get("flurry_repeats", 1))
			if bool(current.get("grounded_chain", false)):
				f.y = 0
				f.vy = 0
				f.vx = 0
			if opponent.state == "hit" and (bool(current.get("lock_close", false)) or absi(int(opponent.x - f.x)) > 6200):
				opponent.x = clampi(int(f.x) + int(f.facing) * 5400, 50 * SCALE, 910 * SCALE)
				if bool(current.get("lock_close", false)):
					opponent.y = mini(0, maxi(-1600, int(opponent.y)))
					opponent.vy = 0
			events.append({"type": "move_start", "target": i, "move": f.move, "cancelled_from": prev_move, "auto_chain": true})
		if f.y == 0 and current.has("self_lift") and f.move_frame == int(current.startup) + 1:
			f.y = -1
			f.vy = -int(current.self_lift)
			f.vx = int(f.facing) * 125
		if _is_crossup_active(i):
			f.invulnerable = maxi(int(f.invulnerable), 2)
		if f.y == 0 and f.move_frame <= current.startup + current.active:
			var was_left: bool = f.x < opponent.x
			f.x += int(current.get("travel", 0)) * int(f.facing)
			if bool(current.get("crossup_dash", false)) and was_left != (f.x < opponent.x):
				events.append({"type": "roll_cross", "target": i})
		var old: Dictionary = data[i].moves[f.move]
		if f.move_frame > old.startup + old.active + old.recovery:
			if String(old.get("kind", "strike")) == "taunt":
				var before_m: int = int(opponent.meter)
				opponent.meter = maxi(0, before_m - 100)
				events.append({"type": "taunt_done", "target": i, "drained": before_m - int(opponent.meter), "zeroed": before_m > 0 and int(opponent.meter) == 0})
			f.state = "idle"
			f.move = ""
			f.armor = 0
			if bool(old.get("crossup_dash", false)):
				f.facing = 1 if f.x < opponent.x else -1
	var command: Dictionary = f.command
	if not command.is_empty() and command.expires >= state.tick:
		var base: String = command.move
		var is_cheat: bool = bool(command.get("cheat", false))
		var move_name := base
		if base == "ultimate":
			move_name = "climax" if int(f.meter) >= 2000 and data[i].moves.has("climax") else "super"
		elif base == "ranged":
			move_name = String(data[i].get("ranged_move", "ranged"))
		elif base in ["a", "b", "c", "d"]:
			if f.y < 0 and base in ["a", "c"]:
				move_name = "air_" + base
			elif f.input.y > 0:
				move_name = "crouch_" + base
		var permitted: bool = f.state != "attack"
		if is_cheat:
			permitted = f.state not in ["hit", "block", "down", "thrown", "throw_hold"]
		elif not permitted:
			var old: Dictionary = data[i].moves[f.move]
			var chain_map: Dictionary = old.get("chain_map", {})
			if chain_map.has(move_name):
				move_name = String(chain_map[move_name])
			elif chain_map.has(base):
				move_name = String(chain_map[base])
			permitted = f.confirmed and move_name in old.cancels and f.move_frame >= old.cancel_window[0] and f.move_frame <= old.cancel_window[1]
			if base == "evade" and f.move in ["a", "b", "crouch_a"] and f.move_frame <= mini(3, int(old.startup)):
				permitted = true
		if base in ["evade", "burst", "backdash"]:
			if permitted and f.y == 0:
				if base == "backdash":
					f.state = "backdash"
					f.move = ""
					f.action_timer = BACKDASH_TICKS
					f.invulnerable = BACKDASH_INVULN
					f.vx = -int(f.facing) * 850
					f.run = false
					f.command = {}
					events.append({"type": "backdash_start", "target": i})
					return
				elif base == "evade":
					f.state = "evade"
					f.move = ""
					f.action_timer = ROLL_TICKS
					f.invulnerable = 18
					var direction: int = command.get("x", 0)
					if direction == 0: direction = f.facing
					f.vx = direction * (720 if direction == f.facing else 520)
					f.run = false
					f.command = {}
					events.append({"type": "roll_start", "target": i, "direction": direction, "back": direction != f.facing})
					return
				elif f.meter >= 1000:
					f.meter -= 1000
					f.burst = 360
					f.action_timer = 16
					f.state = "burst"
					f.command = {}
					events.append({"type": "burst", "target": i})
					return
			return
		if permitted and f.state != "attack" and move_name == "c" and f.input.x == f.facing and f.y == 0 and absi(int(f.x - opponent.x)) <= int(data[i].get("throw_range", 62)) * SCALE:
			move_name = "throw"
		if not data[i].moves.has(move_name):
			return
		var m: Dictionary = data[i].moves[move_name]
		if is_cheat and permitted and f.y < 0:
			f.y = 0
			f.vy = 0
			f.vx = 0
			f.jump_start = 0
		if f.y < 0 and (m.get("ground_only", false) or m.get("kind", "strike") in ["throw", "command_throw", "sig_throw", "taunt"]):
			permitted = false
		if is_cheat and permitted and int(f.meter) < int(m.cost):
			f.command = {}
			events.append({"type": "meter_short", "target": i, "move": move_name, "need": int(m.cost)})
			return
		if permitted and f.meter >= m.cost:
			var cancelled_from: String = f.move if f.state == "attack" else ""
			f.meter -= int(m.cost)
			f.state = "attack"
			f.move = move_name
			f.move_frame = 1
			f.hit = false
			f.confirmed = false
			f.flurry_left = int(m.get("flurry_repeats", 1))
			f.armor = int(m.get("armor", 0))
			if bool(data[i].get("is_boss", false)) and int(f.phase) >= 2 and move_name in ["special", "special_alt", "special_3", "ranged", "super", "climax"]:
				f.armor = maxi(int(f.armor), 1)
			f.run = false
			f.command = {}
			events.append({"type": "move_start", "target": i, "move": f.move, "cancelled_from": cancelled_from})
	if f.state == "attack":
		return
	var forward: bool = f.input.x == f.facing
	if forward and not f.was_forward:
		if state.tick - f.last_forward <= 12: f.run = true
		f.last_forward = state.tick
	f.was_forward = forward
	if not forward: f.run = false
	var speed: int = int(data[i].speed)
	if String(state.get("mutator", "none")) == "turbo":
		speed = speed * 125 / 100
	if int(f.get("chili_timer", 0)) > 0:
		speed = speed * 125 / 100
	if f.jump_pressed and f.y == 0:
		f.jump_start = 4
		f.vx = int(f.input.x) * speed * (2 if f.run else 1)
		f.state = "prejump"
		return
	f.state = "jump" if f.y < 0 else ("crouch" if f.input.y > 0 else ("walk" if f.input.x != 0 else "idle"))
	if f.state != "crouch" and f.y == 0:
		f.x += int(f.input.x) * speed * (2 if f.run else 1)
		if f.run: f.state = "run"
	f.x = clampi(int(f.x), 50 * SCALE, 910 * SCALE)

func _pushboxes() -> void:
	var a: Dictionary = state.fighters[0]
	var b: Dictionary = state.fighters[1]
	if a.state in ["throw_hold", "thrown"] or b.state in ["throw_hold", "thrown"]:
		return
	if (a.state == "evade" and a.action_timer >= ROLL_MOBILE) or (b.state == "evade" and b.action_timer >= ROLL_MOBILE):
		return
	if _is_crossup_active(0) or _is_crossup_active(1):
		return
	if absi(int(a.y - b.y)) > 7500:
		return
	var distance := absi(int(a.x - b.x))
	if distance < 4200:
		var sign_x := 1 if a.x <= b.x else -1
		var correction := (4200 - distance) / 2
		a.x -= int(correction) * sign_x
		b.x += int(correction) * sign_x
		if a.x < 5000: b.x += 5000 - a.x
		if b.x > 91000: a.x -= b.x - 91000
		if b.x < 5000: a.x += 5000 - b.x
		if a.x > 91000: b.x -= a.x - 91000

func _shield_active(index: int) -> bool:
	var fighter: Dictionary = state.fighters[index]
	if fighter.state != "attack" or fighter.y != 0:
		return false
	var window: Array = data[index].moves[fighter.move].get("guard_window", [])
	return not window.is_empty() and fighter.move_frame >= window[0] and fighter.move_frame <= window[1]

func _wave_destroy_active(index: int) -> bool:
	var fighter: Dictionary = state.fighters[index]
	if fighter.state != "attack" or fighter.move.is_empty():
		return false
	var m: Dictionary = data[index].moves.get(fighter.move, {})
	return bool(m.get("wave_destroy", false)) and fighter.move_frame > int(m.get("startup", 0)) and fighter.move_frame <= int(m.get("startup", 0)) + int(m.get("active", 0))

func _guarding(fighter: Dictionary, level: String, incoming: int) -> bool:
	return fighter.state in ["idle", "walk", "crouch", "block"] and fighter.y == 0 and fighter.input.x == incoming \
		and (level != "low" or fighter.input.y > 0) and (level != "overhead" or fighter.input.y <= 0)

func wave_box(wave: Dictionary) -> Rect2:
	if int(wave.get("power", 1)) >= 2:
		return Rect2(float(wave.x) / SCALE - 36, 420 + float(wave.y) / SCALE - 46, 72, 92)
	return Rect2(float(wave.x) / SCALE - 27, 420 + float(wave.y) / SCALE - 20, 54, 40)

func _step_waves() -> Array:
	var contacts: Array = []
	var moved: Array = []
	for wave in state.waves:
		wave.x += wave.vx
		wave.life -= 1
		if wave.x < 2000 or wave.x > 94000:
			continue
		moved.append(wave)
	var dead: Array[bool] = []
	dead.resize(moved.size())
	dead.fill(false)
	for a_idx in range(moved.size()):
		if dead[a_idx]: continue
		for b_idx in range(a_idx + 1, moved.size()):
			if dead[b_idx]: continue
			var wa: Dictionary = moved[a_idx]
			var wb: Dictionary = moved[b_idx]
			if int(wa.i) == int(wb.i): continue
			if wave_box(wa).intersects(wave_box(wb)):
				var pa: int = int(wa.get("power", 1))
				var pb: int = int(wb.get("power", 1))
				if pa <= pb: dead[a_idx] = true
				if pb <= pa: dead[b_idx] = true
				events.append({"type": "wave_clash", "target": -1, "x": (int(wa.x) + int(wb.x)) / 2})
				if dead[a_idx]: break
	var remaining: Array = []
	for idx in range(moved.size()):
		if dead[idx]: continue
		var wave: Dictionary = moved[idx]
		var target: int = 1 - int(wave.i)
		var defender: Dictionary = state.fighters[target]
		var direction := signi(int(wave.vx))
		if _wave_destroy_active(target) and wave_box(wave).intersects(hurtbox(target).grow(34.0)):
			_gain_meter(defender, 100)
			events.append({"type": "wave_erase", "target": target, "move": defender.move})
			continue
		if defender.invulnerable == 0 and defender.state not in ["down", "thrown", "throw_hold"] and wave_box(wave).intersects(hurtbox(target)):
			var w_level: String = String(data[int(wave.i)].moves[wave.move].get("level", "mid"))
			contacts.append({
				"attacker": wave.i, "move": wave.move, "facing": direction,
				"blocked": _guarding(defender, w_level, direction),
				"shield": w_level == "mid" and _shield_active(target),
				"projectile": true, "counter": defender.state == "attack",
				"punish": _in_recovery(target),
			})
			continue
		if wave.life > 0:
			remaining.append(wave)
	state.waves = remaining
	return contacts

func _in_recovery(index: int) -> bool:
	var fighter: Dictionary = state.fighters[index]
	if fighter.state != "attack":
		return false
	var move: Dictionary = data[index].moves[fighter.move]
	return fighter.move_frame > move.startup + move.active

func _resolve(contact: Dictionary) -> void:
	var i: int = contact.attacker
	var a: Dictionary = state.fighters[i]
	var b: Dictionary = state.fighters[1 - i]
	var m: Dictionary = data[i].moves[contact.move]
	if contact.get("shield", false):
		if not contact.get("projectile", false):
			a.hit = true
			a.confirmed = false
		_gain_meter(b, 110)
		state.hitstop = maxi(int(state.hitstop), 5)
		var def_move: Dictionary = data[1 - i].moves.get(b.move, {})
		if bool(def_move.get("counter_strike", false)):
			var cdmg: int = _scaled_damage(1 - i, int(def_move.get("counter_damage", 95)), false)
			a.hp = maxi(0, int(a.hp) - cdmg)
			a.state = "down"
			a.move = ""
			a.action_timer = 34
			a.stun = 0
			a.x = clampi(int(a.x) - int(a.facing) * 3200, 50 * SCALE, 910 * SCALE)
			_check_boss_phase2(i)
			events.append({"type": "mirror_counter", "target": i, "attacker": 1 - i, "damage": cdmg, "move": b.move})
		else:
			events.append({"type": "shield", "target": 1 - i, "move": contact.move})
		return
	var ckind: String = contact.get("kind", "strike")
	if ckind in ["throw", "command_throw", "sig_throw"]:
		if a.state != "attack" or b.state in ["thrown", "down", "throw_hold"]: return
		a.hit = true
		a.confirmed = false
		b.move = ""
		b.jump_start = 0
		b.invulnerable = 0
		b.armor = 0
		b.throw_attacker = i
		b.throw_damage = _scaled_damage(i, int(m.damage), false)
		if ckind == "sig_throw":
			a.state = "throw_hold"
			a.move = contact.move
			a.move_frame = 1
			a.invulnerable = 2
			a.throw_stage = 0
			a.throw_stage_tick = 0
			b.state = "thrown"
			b.invulnerable = 2
			b.throw_mode = "script"
			b.throw_move = contact.move
			b.throw_tech_window = 7
			b.action_timer = 999
			events.append({"type": "sig_throw_start", "target": 1 - i, "attacker": i, "move": contact.move})
		else:
			b.throw_mode = ""
			b.throw_move = ""
			b.state = "thrown" if ckind == "throw" else "down"
			b.action_timer = 7 if ckind == "throw" else 40
			if ckind == "command_throw":
				b.hp = maxi(0, int(b.hp) - int(b.throw_damage))
				state.hitstop = int(m.hitstop)
				_check_boss_phase2(1 - i)
				events.append({"type": "hit", "target": 1 - i, "damage": b.throw_damage, "move": contact.move, "level": m.level})
		if int(m.cost) == 0 and not m.get("no_meter_gain", false):
			_gain_meter(a, 90)
			_gain_meter(b, 50)
		return
	if not contact.get("projectile", false):
		a.hit = true
		a.confirmed = true
	var was_taunting: bool = b.state == "attack" and not b.move.is_empty() and String(data[1 - i].moves.get(b.move, {}).get("kind", "strike")) == "taunt"
	var damage: int = 0 if contact.blocked else _scaled_damage(i, int(m.damage), true, int(b.combo))
	var counter: bool = not contact.blocked and contact.get("counter", false)
	if counter: damage = damage * 115 / 100
	var critical: bool = false
	if not contact.blocked and bool(state.get("chaos", false)) and int(state.get("rng_seed", 0)) != 0 and int(m.damage) >= 55:
		if (_next_rng() % 100) < 6:
			critical = true
			damage = damage * 125 / 100
	if not contact.blocked and int(b.get("armor", 0)) > 0:
		b.armor = int(b.armor) - 1
		b.hp = maxi(0, int(b.hp) - damage)
		state.hitstop = maxi(int(state.hitstop), 4)
		_check_boss_phase2(1 - i)
		events.append({"type": "armor_absorb", "target": 1 - i, "damage": damage, "move": contact.move})
		return
	b.hp = maxi(0, int(b.hp) - damage)
	b.stun = int(m.blockstun if contact.blocked else m.hitstun)
	b.state = "block" if contact.blocked else "hit"
	b.move = ""
	b.armor = 0
	b.action_timer = 0
	b.jump_start = 0
	b.run = false
	var push: int = int(m.push)
	if contact.blocked:
		push = push * 160 / 100
	var dir_x: int = int(contact.facing)
	var target_bx: int = int(b.x) + push * dir_x
	var clamped_bx: int = clampi(target_bx, 50 * SCALE, 910 * SCALE)
	b.x = clamped_bx
	var overflow: int = absi(target_bx - clamped_bx)
	if overflow > 0 and not contact.get("projectile", false) and a.y == 0:
		a.x = clampi(int(a.x) - overflow * dir_x, 50 * SCALE, 910 * SCALE)
	if not contact.blocked:
		b.combo += 1
		var final_pulse: bool = int(a.get("flurry_left", 1)) <= 1
		if not final_pulse and bool(m.get("lock_close", false)):
			b.x = clampi(int(a.x) + int(a.facing) * 5400, 50 * SCALE, 910 * SCALE)
			b.y = mini(0, maxi(-1600, int(b.y)))
			b.vy = 0
		if final_pulse and m.has("launch"):
			b.y = mini(-1, int(b.y))
			b.vy = -int(m.launch)
			b.vx = int(contact.facing) * 145
		elif final_pulse and m.has("knockdown") and b.y == 0:
			b.state = "down"
			b.stun = 0
			b.action_timer = int(m.knockdown)
			b.combo = 0
			events.append({"type": "knockdown", "target": 1 - i})
		if was_taunting:
			events.append({"type": "taunt_fail", "target": 1 - i})
		_check_boss_phase2(1 - i)
	if int(m.cost) == 0 and not m.get("no_meter_gain", false):
		var gain: int = 40 if contact.blocked else (110 if counter else 85)
		if int(m.get("flurry_repeats", 1)) > 1 and not contact.blocked:
			gain = 40
		_gain_meter(a, gain)
		_gain_meter(b, 30 if contact.blocked else 50)
	state.hitstop = maxi(int(state.hitstop), int(m.hitstop))
	events.append({
		"type": "block" if contact.blocked else "hit",
		"target": 1 - i, "damage": damage, "counter": counter, "critical": critical,
		"move": contact.move, "level": m.level, "punish": contact.get("punish", false),
	})

func hurtbox(i: int) -> Rect2:
	var f: Dictionary = state.fighters[i]
	var crouched: bool = f.state == "crouch" or (f.state == "attack" and data[i].moves[f.move].get("stance") == "crouch")
	var height: float = 52 if crouched else float(data[i].get("height", 88))
	var width: float = data[i].get("width", 38)
	return Rect2(float(f.x) / SCALE - width / 2, 420 + float(f.y) / SCALE - height, width, height)

func hitbox(i: int) -> Rect2:
	var f: Dictionary = state.fighters[i]
	if f.state != "attack":
		return Rect2()
	var m: Dictionary = data[i].moves[f.move]
	if m.has("wave") or String(m.get("kind", "strike")) == "taunt":
		return Rect2()
	if f.move_frame <= m.startup or f.move_frame > m.startup + m.active:
		return Rect2()
	var box: Array = m.hitbox
	if float(box[2]) <= 0 or float(box[3]) <= 0:
		return Rect2()
	var offset: float = box[0] if f.facing == 1 else -box[0] - box[2]
	return Rect2(float(f.x) / SCALE + offset, 420 + float(f.y) / SCALE + box[1], box[2], box[3])
