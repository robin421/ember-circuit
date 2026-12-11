extends RefCounted
# Deterministic 60 Hz fighting core (protocol v2, see AGENTS.md). Integer state only;
# coordinates are 1/100 px in a 1280 px wide world whose floor line is y = FLOOR_Y px.
const Buffer = preload("res://core/input_buffer.gd")
const SCALE = 100
const REPLAY_VERSION = 8
const FLOOR_Y = 420
const STAGE_LEFT = 4000
const STAGE_RIGHT = 124000
const WORLD_WIDTH = 1280
const MAX_SEPARATION = 76000
const PUSHBOX = 7000
const CROUCH_HEIGHT = 100
const GRAVITY = 68
const ROLL_TICKS = 28
const ROLL_MOBILE = 12
const ROLL_INVULN = 18
const ROLL_SPEED = [1150, 830]
const BACKDASH_TICKS = 24
const BACKDASH_MOBILE = 12
const BACKDASH_INVULN = 6
const BACKDASH_SPEED = 1250
const KNOCKDOWN_TICKS = 40
const QUICK_RISE_WINDOW = 20
const QUICK_RISE_SAVE = 16
const WAKE_THROW_IMMUNE = 6
const TECH_WINDOW = 12
const JUGGLE_LIMIT = 3
const JUGGLE_POP = 700
const AIR_RESET_POP = 400
const AIR_RESET_TICKS = 8
const SCALING = [100, 100, 80, 70, 60, 50, 40, 30]
const SUPER_SCALE_FLOOR = {"super": 50, "climax": 60}
const COUNTER_DAMAGE = 110
const COUNTER_STUN = {"light": 2, "heavy": 4}
const BLOCK_PUSH = 140
const CHIP_DIVISOR = {"special": 8, "super": 4}
const METER_HIT = 70
const METER_BLOCK = 35
const METER_SPECIAL_HIT = 120
const METER_DEFEND_HIT = 50
const METER_DEFEND_BLOCK = 30
const METER_THROW = [90, 50]
const SPECIALS = ["special", "special_alt", "special_3"]
const LIGHTS = ["a", "b", "crouch_a", "crouch_b", "air_a", "air_b"]
const ROSTER = [
	"cinder", "vale", "atlas", "nox", "kofi",
	"suri", "jin", "mei", "akira", "ren",
	"ayu", "rafa", "dae", "celine", "bianca",
	"luana", "amadou", "tariq", "olga", "mateo",
]
# Keys written by earlier replay versions that restore() discards.
const LEGACY_STATE_KEYS = ["rng_seed", "rng", "chaos", "mutator", "drop_tick", "forced_drop_kind", "drop", "challenger"]
const LEGACY_FIGHTER_KEYS = ["burst", "chili_timer", "flurry_left"]
const FIGHTER_DEFAULTS = {
	"hit_index": 0, "move_serial": 0, "juggle": 0, "juggle_serial": -1, "air_knockdown": false,
	"quick_rise": false, "press_buffer": 0, "press_ticks": [-99, -99, -99, -99], "throw_back": false,
	"cine_scale": 100, "phase": 1, "armor": 0, "throw_mode": "", "throw_move": "", "throw_stage": 0,
	"throw_stage_tick": 0, "throw_tech_window": 0,
}
var data: Array = []
var state: Dictionary
var events: Array = []

func _init(ids: Array = ["cinder","vale"], options: Dictionary = {}) -> void:
	var default_meter: int = 3000 if options.get("training", false) else 0
	var fighters: Array = []
	var spawn: Array = options.get("spawn", [480, 800])
	for i in range(2):
		var definition = JSON.parse_string(FileAccess.get_file_as_string("res://characters/%s.json" % ids[i]))
		data.append(definition)
		var max_hp: int = int(definition.health)
		var init_meter: int = int(options.get("initial_meter_p1" if i == 0 else "initial_meter_p2", options.get("initial_meter", default_meter)))
		var fighter := {
			"id": ids[i],
			"x": int(spawn[i]) * SCALE, "y": 0, "vy": 0,
			"facing": 1 if i == 0 else -1,
			"hp": max_hp, "max_hp": max_hp,
			"meter": clampi(init_meter, 0, 3000),
			"damage_mult": int(definition.get("damage_mult", 100)),
			"state": "idle", "move": "", "move_frame": 0,
			"hit": false, "confirmed": false,
			"stun": 0, "combo": 0,
			"previous_buttons": 0, "pressed": 0,
			"jump_pressed": false, "jump_start": 0,
			"vx": 0, "action_timer": 0, "invulnerable": 0,
			"throw_immune": 0, "throw_attacker": -1, "throw_damage": 0,
			"last_forward": -99, "was_forward": false, "run": false,
			"input": {"x": 0, "y": 0, "buttons": 0}, "history": [], "command": {},
		}
		for key in FIGHTER_DEFAULTS:
			fighter[key] = FIGHTER_DEFAULTS[key].duplicate() if FIGHTER_DEFAULTS[key] is Array else FIGHTER_DEFAULTS[key]
		fighters.append(fighter)
	state = {
		"version": REPLAY_VERSION,
		"training": options.get("training", false),
		"refill_meter": options.get("refill_meter", true),
		"idle_reset": 0, "tick": 0, "time": 99 * 60,
		"hitstop": 0, "winner": -1, "over": false,
		"fighters": fighters, "waves": [],
	}

func snapshot() -> Dictionary:
	return state.duplicate(true)

func restore(value: Dictionary) -> void:
	state = _normalize(value)
	if not state.has("waves"): state.waves = []
	for legacy in LEGACY_STATE_KEYS:
		state.erase(legacy)
	data.clear()
	for f in state.fighters:
		for legacy in LEGACY_FIGHTER_KEYS:
			f.erase(legacy)
		for key in FIGHTER_DEFAULTS:
			if not f.has(key):
				f[key] = FIGHTER_DEFAULTS[key].duplicate() if FIGHTER_DEFAULTS[key] is Array else FIGHTER_DEFAULTS[key]
		var def = JSON.parse_string(FileAccess.get_file_as_string("res://characters/%s.json" % f.id))
		data.append(def)
		if not f.has("max_hp"): f.max_hp = int(def.health)
		if not f.has("damage_mult"): f.damage_mult = int(def.get("damage_mult", 100))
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

static func clamp_x(x: int) -> int:
	return clampi(x, STAGE_LEFT, STAGE_RIGHT)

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
	var previous_x := [int(state.fighters[0].x), int(state.fighters[1].x)]
	for i in range(2):
		_update(i)
		state.fighters[i].press_buffer = 0
	_pushboxes()
	_limit_separation(previous_x)
	for event in events:
		if event.type == "roll_cross":
			for i in range(2):
				var fighter: Dictionary = state.fighters[i]
				if fighter.state not in ["attack", "evade", "backdash", "throw_hold", "thrown", "air_hit"]:
					fighter.facing = 1 if fighter.x < state.fighters[1 - i].x else -1
	var contacts: Array = []
	for i in range(2):
		var a: Dictionary = state.fighters[i]
		var b: Dictionary = state.fighters[1 - i]
		if a.state == "attack" and not a.hit:
			var m: Dictionary = data[i].moves[a.move]
			if m.has("wave"):
				if a.move_frame == int(m.startup) + 1:
					a.hit = true
					var wy: int = int(m.get("wave_y", -11400))
					var wpower: int = 2 if int(m.get("cost", 0)) >= 1000 else 1
					state.waves.append({
						"i": i, "move": a.move,
						"x": int(a.x) + 5400 * int(a.facing), "y": int(a.y) + wy,
						"vx": int(m.wave[0]) * int(a.facing), "life": int(m.wave[1]),
						"style": String(m.get("wave_style", "blade")),
						"power": wpower,
					})
					events.append({"type": "wave_release", "target": i, "move": a.move})
				continue
			if a.move_frame > m.startup and a.move_frame <= m.startup + m.active:
				var kind: String = m.get("kind", "strike")
				if kind in ["throw", "command_throw"]:
					if a.y == 0 and b.y == 0 and b.throw_immune == 0 and b.invulnerable == 0 and b.stun == 0 and b.state not in ["thrown", "down", "prejump", "throw_hold", "air_hit"] and absi(int(a.x - b.x)) <= int(m.hitbox[2]) * SCALE:
						contacts.append({"attacker": i, "blocked": false, "move": a.move, "facing": a.facing, "kind": kind})
					continue
				var slot := _hit_slot(i)
				if slot < 0:
					continue
				var hb := hitbox(i)
				var hurt := hurtbox(1 - i)
				if b.invulnerable == 0 and b.state not in ["thrown", "down", "throw_hold"] and hb.size.x > 0 and hb.intersects(hurt) and _juggle_allowed(i, slot):
					var guarding := _guarding(b, m.level, -int(b.facing))
					var point := hb.intersection(hurt).get_center()
					contacts.append({
						"attacker": i, "blocked": guarding, "move": a.move, "facing": a.facing,
						"kind": "strike", "slot": slot,
						"counter": b.state == "attack" and not _in_recovery(1 - i),
						"shield": m.level == "mid" and _shield_active(1 - i),
						"punish": _in_recovery(1 - i),
						"x": int(point.x), "y": int(point.y),
					})
	var wave_contacts := _step_waves()
	var both_throw: bool = contacts.size() == 2 and contacts[0].get("kind", "strike") == "throw" and contacts[1].get("kind", "strike") == "throw"
	if both_throw:
		for f in state.fighters:
			f.state = "idle"
			f.move = ""
			f.action_timer = 12
			f.throw_immune = 30
		events.append({"type": "throw_tech", "target": -1})
	else:
		for contact in contacts:
			_resolve(contact)
	for contact in wave_contacts:
		_resolve(contact)
	for f in state.fighters:
		f.x = clamp_x(int(f.x))
	if state.get("training", false):
		var neutral: bool = true
		for f in state.fighters:
			if state.get("refill_meter", true):
				f.meter = 3000
			if f.state in ["attack", "hit", "air_hit", "block", "down", "thrown", "throw_hold"]: neutral = false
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
		events.append({"type": "round_end", "double_ko": double_ko, "timeout": state.fighters[0].hp > 0 and state.fighters[1].hp > 0})

# Index of the hit slot that is live on this active tick, or -1 when the move is spent.
func _hit_slot(i: int) -> int:
	var f: Dictionary = state.fighters[i]
	var m: Dictionary = data[i].moves[f.move]
	if not m.has("hits"):
		return 0 if int(f.hit_index) == 0 else -1
	var active_tick: int = int(f.move_frame) - int(m.startup)
	var hits: Array = m.hits
	var slot := -1
	for j in range(hits.size()):
		if int(hits[j][0]) <= active_tick:
			slot = j
	return slot if slot >= int(f.hit_index) else -1

func _juggle_allowed(i: int, slot: int) -> bool:
	var a: Dictionary = state.fighters[i]
	var b: Dictionary = state.fighters[1 - i]
	if b.state != "air_hit":
		return true
	if int(b.juggle_serial) == int(a.move_serial) and slot > 0:
		return true
	return int(b.juggle) < JUGGLE_LIMIT

func _check_boss_phase2(idx: int) -> void:
	var b: Dictionary = state.fighters[idx]
	if bool(data[idx].get("is_boss", false)) and int(b.phase) == 1 and int(b.hp) > 0 and int(b.hp) * 2 <= int(b.max_hp):
		b.phase = 2
		state.hitstop = maxi(int(state.hitstop), 10)
		events.append({"type": "boss_phase2", "target": idx})

func _scaled_damage(attacker_idx: int, base_dmg: int, combo_index: int = -1, floor_pct: int = 0) -> int:
	if base_dmg <= 0:
		return 0
	var a: Dictionary = state.fighters[attacker_idx]
	var dmg := base_dmg
	if combo_index >= 0:
		var pct: int = maxi(int(SCALING[mini(combo_index, SCALING.size() - 1)]), floor_pct)
		dmg = maxi(5, base_dmg * pct / 100)
	var mult: int = int(a.get("damage_mult", 100))
	if bool(data[attacker_idx].get("is_boss", false)) and int(a.get("phase", 1)) >= 2:
		mult += 10
	if mult != 100:
		dmg = dmg * mult / 100
	return dmg

func _gain_meter(fighter: Dictionary, amount: int) -> void:
	if amount > 0:
		fighter.meter = mini(3000, int(fighter.meter) + amount)

func _move_script(fighter_index: int, move_name: String) -> Dictionary:
	var m: Dictionary = data[fighter_index].moves.get(move_name, {})
	return m.get("throw_script", m.get("cinematic", {}))

func _start_move(i: int, move_name: String, cancelled_from: String) -> void:
	var f: Dictionary = state.fighters[i]
	var m: Dictionary = data[i].moves[move_name]
	f.meter -= int(m.cost)
	f.state = "attack"
	f.move = move_name
	f.move_frame = 1
	f.hit = false
	f.hit_index = 0
	f.confirmed = false
	f.move_serial = int(f.move_serial) + 1
	f.armor = int(m.get("armor", 0))
	if bool(data[i].get("is_boss", false)) and int(f.phase) >= 2 and move_name in ["special", "special_alt", "special_3", "super", "climax"]:
		f.armor = maxi(int(f.armor), 1)
	_apply_invuln(f, m)
	f.run = false
	f.command = {}
	events.append({"type": "move_start", "target": i, "move": f.move, "cancelled_from": cancelled_from})

func _apply_invuln(f: Dictionary, m: Dictionary) -> void:
	var window: Array = m.get("invuln", [])
	if not window.is_empty() and int(f.move_frame) >= int(window[0]) and int(f.move_frame) <= int(window[1]):
		f.invulnerable = maxi(int(f.invulnerable), 2)

func _update(i: int) -> void:
	var f: Dictionary = state.fighters[i]
	var opponent: Dictionary = state.fighters[1 - i]
	if f.state not in ["attack", "evade", "backdash", "throw_hold", "thrown", "air_hit"]:
		f.facing = 1 if f.x < opponent.x else -1
	f.invulnerable = maxi(0, int(f.invulnerable) - 1)
	f.throw_immune = maxi(0, int(f.throw_immune) - 1)
	if f.state == "thrown":
		if String(f.get("throw_mode", "")) == "script":
			f.invulnerable = 2
			if int(f.get("throw_tech_window", 0)) > 0:
				if (int(f.press_buffer) & 4) != 0:
					_tech_script_throw(i)
					return
				f.throw_tech_window = int(f.throw_tech_window) - 1
		return
	if f.state == "throw_hold":
		_update_throw_hold(i)
		return
	if f.state == "down":
		if (int(f.press_buffer) & 15) != 0 and not bool(f.quick_rise) and int(f.action_timer) > KNOCKDOWN_TICKS - QUICK_RISE_WINDOW:
			f.action_timer = int(f.action_timer) - QUICK_RISE_SAVE
			f.quick_rise = true
			events.append({"type": "recovery", "target": i})
		f.action_timer = int(f.action_timer) - 1
		if f.action_timer <= 0:
			f.state = "idle"
			f.action_timer = 0
			f.quick_rise = false
			f.throw_immune = WAKE_THROW_IMMUNE
		return
	if f.state == "air_hit":
		f.x = clamp_x(int(f.x) + int(f.vx))
		f.y += f.vy
		f.vy += GRAVITY
		if f.y >= 0:
			f.y = 0
			f.vy = 0
			f.vx = 0
			f.stun = 0
			f.juggle = 0
			f.juggle_serial = -1
			f.combo = 0
			if bool(f.air_knockdown):
				f.state = "down"
				f.action_timer = KNOCKDOWN_TICKS
				f.quick_rise = false
				events.append({"type": "knockdown", "target": i})
			else:
				f.state = "land"
				f.action_timer = AIR_RESET_TICKS
			f.air_knockdown = false
		return
	if f.action_timer > 0:
		f.action_timer -= 1
		if f.state == "evade" and f.action_timer >= ROLL_MOBILE:
			var was_left: bool = f.x < opponent.x
			f.x = clamp_x(int(f.x) + int(f.vx))
			if was_left != (f.x < opponent.x):
				events.append({"type": "roll_cross", "target": i})
		elif f.state == "evade" and f.action_timer == ROLL_MOBILE - 1:
			f.facing = 1 if f.x < opponent.x else -1
		elif f.state == "backdash" and f.action_timer >= BACKDASH_MOBILE:
			f.x = clamp_x(int(f.x) + int(f.vx))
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
		f.x = clamp_x(int(f.x) + int(f.vx))
		f.y += f.vy
		f.vy += GRAVITY
		if f.y >= 0:
			f.y = 0
			f.vy = 0
			f.vx = 0
			if f.state == "attack" and data[i].moves[f.move].has("landing"):
				f.action_timer = int(data[i].moves[f.move].landing)
				f.state = "land"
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
		_apply_invuln(f, current)
		if f.y == 0 and current.has("self_lift") and f.move_frame == int(current.startup) + 1:
			f.y = -1
			f.vy = -int(current.self_lift)
			f.vx = int(f.facing) * 200
		if _is_crossup_active(i):
			f.invulnerable = maxi(int(f.invulnerable), 2)
		if f.y == 0 and f.move_frame <= current.startup + current.active:
			var was_left: bool = f.x < opponent.x
			f.x += int(current.get("travel", 0)) * int(f.facing)
			if bool(current.get("crossup_dash", false)) and was_left != (f.x < opponent.x):
				events.append({"type": "roll_cross", "target": i})
		if f.move_frame > current.startup + current.active + current.recovery:
			f.state = "idle"
			f.move = ""
			f.armor = 0
			if bool(current.get("crossup_dash", false)):
				f.facing = 1 if f.x < opponent.x else -1
	if f.state == "land":
		f.state = "idle"
	var command: Dictionary = f.command
	if not command.is_empty() and command.expires >= state.tick:
		var base: String = command.move
		var move_name := base
		if base in ["a", "b", "c", "d"]:
			if f.y < 0:
				move_name = "air_" + base
			elif f.input.y > 0:
				move_name = "crouch_" + base
		var permitted: bool = f.state != "attack"
		if not permitted:
			var old: Dictionary = data[i].moves[f.move]
			permitted = f.confirmed and move_name in old.cancels and f.move_frame >= old.cancel_window[0] and f.move_frame <= old.cancel_window[1]
			if base == "evade" and f.move in ["a", "b", "crouch_a"] and f.move_frame <= mini(3, int(old.startup)):
				permitted = true
		if base in ["evade", "backdash"]:
			if permitted and f.y == 0:
				if base == "backdash":
					f.state = "backdash"
					f.move = ""
					f.action_timer = BACKDASH_TICKS
					f.invulnerable = BACKDASH_INVULN
					f.vx = -int(f.facing) * BACKDASH_SPEED
					f.run = false
					f.command = {}
					events.append({"type": "backdash_start", "target": i})
					return
				f.state = "evade"
				f.move = ""
				f.action_timer = ROLL_TICKS
				f.invulnerable = ROLL_INVULN
				var direction: int = command.get("x", 0)
				if direction == 0: direction = f.facing
				f.vx = direction * (ROLL_SPEED[0] if direction == f.facing else ROLL_SPEED[1])
				f.run = false
				f.command = {}
				events.append({"type": "roll_start", "target": i, "direction": direction, "back": direction != f.facing})
				return
			return
		if permitted and f.state != "attack" and move_name == "c" and f.input.x != 0 and f.y == 0 and absi(int(f.x - opponent.x)) <= int(data[i].get("throw_range", 90)) * SCALE:
			move_name = "throw"
			f.throw_back = f.input.x != f.facing
		if not data[i].moves.has(move_name):
			return
		var m: Dictionary = data[i].moves[move_name]
		if f.y < 0 and (m.get("ground_only", false) or m.get("kind", "strike") in ["throw", "command_throw"]):
			permitted = false
		if permitted and f.meter >= m.cost:
			_start_move(i, move_name, f.move if f.state == "attack" else "")
	if f.state == "attack":
		return
	var forward: bool = f.input.x == f.facing
	if forward and not f.was_forward:
		if state.tick - f.last_forward <= 12: f.run = true
		f.last_forward = state.tick
	f.was_forward = forward
	if not forward: f.run = false
	var speed: int = int(data[i].speed)
	if f.jump_pressed and f.y == 0:
		f.jump_start = 4
		f.vx = int(f.input.x) * int(data[i].get("jump_speed", speed)) * (14 if f.run else 10) / 10
		f.state = "prejump"
		return
	f.state = "jump" if f.y < 0 else ("crouch" if f.input.y > 0 else ("walk" if f.input.x != 0 else "idle"))
	if f.state != "crouch" and f.y == 0:
		var step_speed: int = speed * 2 if f.run else (speed if forward else int(data[i].get("back_speed", speed)))
		f.x += int(f.input.x) * step_speed
		if f.run: f.state = "run"
	f.x = clamp_x(int(f.x))

# A broken throw leaves both fighters briefly staggered and pushed apart.
func _tech_script_throw(i: int) -> void:
	var f: Dictionary = state.fighters[i]
	var thrower: Dictionary = state.fighters[int(f.throw_attacker)]
	for fighter in [f, thrower]:
		fighter.state = "block"
		fighter.stun = 12
		fighter.action_timer = 0
		fighter.move = ""
		fighter.move_frame = 0
		fighter.throw_immune = 30
		fighter.invulnerable = 0
		fighter.command = {}
	f.throw_mode = ""
	f.throw_move = ""
	f.throw_tech_window = 0
	thrower.throw_stage = 0
	thrower.throw_stage_tick = 0
	thrower.throw_back = false
	thrower.x = clamp_x(int(thrower.x) - int(thrower.facing) * 3000)
	f.x = clamp_x(int(f.x) + int(thrower.facing) * 1500)
	events.append({"type": "throw_tech", "target": i})

func _update_throw_hold(i: int) -> void:
	var f: Dictionary = state.fighters[i]
	var opponent: Dictionary = state.fighters[1 - i]
	f.invulnerable = 2
	var script: Dictionary = _move_script(i, String(f.move))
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
		f.x = clamp_x(int(f.x) + atk_dx * int(f.facing))
	if int(f.throw_stage_tick) < int(st.get("frames", 12)):
		return
	var raw_dmg: int = int(st.get("damage", 0))
	var cinematic: bool = String(f.move) == "climax"
	if raw_dmg > 0:
		var dmg: int = _scaled_damage(i, raw_dmg)
		if cinematic:
			dmg = maxi(5, dmg * int(f.cine_scale) / 100)
		opponent.hp = maxi(0, int(opponent.hp) - dmg)
		opponent.combo = int(opponent.combo) + 1
		state.hitstop = maxi(int(state.hitstop), int(st.get("hitstop", 4)))
		_check_boss_phase2(1 - i)
		events.append({
			"type": "hit", "target": 1 - i, "damage": dmg,
			"move": f.move, "level": "cinematic" if cinematic else "throw",
			"stage": st_idx, "vfx": String(st.get("vfx", "slam")),
			"shake": int(st.get("shake", 8)), "combo": int(opponent.combo),
			"x": int(opponent.x) / SCALE, "y": FLOOR_Y - 90,
		})
	f.throw_stage = st_idx + 1
	f.throw_stage_tick = 0
	if int(f.throw_stage) < stages.size():
		return
	var dir: int = int(f.facing)
	var end_dx: int = int(script.get("end_dx", 190)) * SCALE
	var swap: bool = bool(script.get("end_swap", false)) != bool(f.throw_back)
	var mv_name: String = f.move
	opponent.x = clamp_x(int(f.x) + (-end_dx if swap else end_dx) * dir)
	if absi(int(opponent.x - f.x)) < PUSHBOX:
		f.x = clamp_x(int(opponent.x) + (PUSHBOX if swap else -PUSHBOX) * dir)
	opponent.y = 0
	opponent.vy = 0
	opponent.vx = 0
	opponent.state = "down"
	opponent.action_timer = KNOCKDOWN_TICKS
	opponent.quick_rise = false
	opponent.throw_mode = ""
	opponent.throw_move = ""
	opponent.throw_tech_window = 0
	opponent.invulnerable = 0
	opponent.combo = 0
	opponent.juggle = 0
	opponent.air_knockdown = false
	f.move = ""
	f.move_frame = 0
	f.throw_stage = 0
	f.throw_stage_tick = 0
	f.throw_back = false
	f.invulnerable = 0
	f.action_timer = 8
	f.state = "land"
	events.append({"type": "climax_end" if cinematic else "throw_end", "target": 1 - i, "attacker": i, "move": mv_name, "swap": swap})
	events.append({"type": "knockdown", "target": 1 - i})

func _pushboxes() -> void:
	var a: Dictionary = state.fighters[0]
	var b: Dictionary = state.fighters[1]
	if a.state in ["throw_hold", "thrown"] or b.state in ["throw_hold", "thrown"]:
		return
	if (a.state == "evade" and a.action_timer >= ROLL_MOBILE) or (b.state == "evade" and b.action_timer >= ROLL_MOBILE):
		return
	if _is_crossup_active(0) or _is_crossup_active(1):
		return
	if absi(int(a.y - b.y)) > 14000:
		return
	var distance := absi(int(a.x - b.x))
	if distance < PUSHBOX:
		var sign_x := 1 if a.x <= b.x else -1
		var correction := (PUSHBOX - distance) / 2
		a.x -= int(correction) * sign_x
		b.x += int(correction) * sign_x
		if a.x < STAGE_LEFT: b.x += STAGE_LEFT - a.x
		if b.x > STAGE_RIGHT: a.x -= b.x - STAGE_RIGHT
		if b.x < STAGE_LEFT: a.x += STAGE_LEFT - b.x
		if a.x > STAGE_RIGHT: b.x -= a.x - STAGE_RIGHT

# The camera shows 960 px: fighters cannot walk or be pushed further apart than that.
func _limit_separation(previous_x: Array) -> void:
	var a: Dictionary = state.fighters[0]
	var b: Dictionary = state.fighters[1]
	var excess: int = absi(int(a.x - b.x)) - MAX_SEPARATION
	if excess <= 0:
		return
	var away: Array = []
	for k in range(2):
		var f: Dictionary = state.fighters[k]
		var other: Dictionary = state.fighters[1 - k]
		var moved_away: int = (int(f.x) - int(previous_x[k])) * (1 if f.x > other.x else -1)
		away.append(maxi(0, moved_away))
	var total: int = int(away[0]) + int(away[1])
	var share0: int = excess / 2 if total == 0 else excess * int(away[0]) / total
	var shares := [share0, excess - share0]
	var a_right: bool = a.x > b.x
	a.x = clamp_x(int(a.x) - int(shares[0]) * (1 if a_right else -1))
	b.x = clamp_x(int(b.x) - int(shares[1]) * (-1 if a_right else 1))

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
		return Rect2(float(wave.x) / SCALE - 58, FLOOR_Y + float(wave.y) / SCALE - 88, 116, 176)
	return Rect2(float(wave.x) / SCALE - 43, FLOOR_Y + float(wave.y) / SCALE - 38, 86, 76)

func _step_waves() -> Array:
	var contacts: Array = []
	var moved: Array = []
	for wave in state.waves:
		wave.x += wave.vx
		wave.life -= 1
		if wave.x < STAGE_LEFT - 3000 or wave.x > STAGE_RIGHT + 3000:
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
		if _wave_destroy_active(target) and wave_box(wave).intersects(hurtbox(target).grow(54.0)):
			_gain_meter(defender, 100)
			events.append({"type": "wave_erase", "target": target, "move": defender.move})
			continue
		var hurt := hurtbox(target)
		var juggle_full: bool = defender.state == "air_hit" and int(defender.juggle) >= JUGGLE_LIMIT
		if defender.invulnerable == 0 and not juggle_full and defender.state not in ["down", "thrown", "throw_hold"] and wave_box(wave).intersects(hurt):
			var w_level: String = String(data[int(wave.i)].moves[wave.move].get("level", "mid"))
			var point := wave_box(wave).intersection(hurt).get_center()
			contacts.append({
				"attacker": wave.i, "move": wave.move, "facing": direction,
				"blocked": _guarding(defender, w_level, direction),
				"shield": w_level == "mid" and _shield_active(target),
				"projectile": true, "counter": defender.state == "attack" and not _in_recovery(target),
				"punish": _in_recovery(target), "slot": 0,
				"x": int(point.x), "y": int(point.y),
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

func _move_tier(move_name: String) -> String:
	if move_name in ["super", "climax"]:
		return "super"
	if move_name in SPECIALS:
		return "special"
	return "normal"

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
			var cdmg: int = _scaled_damage(1 - i, int(def_move.get("counter_damage", 95)))
			a.hp = maxi(0, int(a.hp) - cdmg)
			a.state = "down"
			a.move = ""
			a.action_timer = KNOCKDOWN_TICKS
			a.quick_rise = false
			a.stun = 0
			a.x = clamp_x(int(a.x) - int(a.facing) * 5000)
			_check_boss_phase2(i)
			events.append({"type": "mirror_counter", "target": i, "attacker": 1 - i, "damage": cdmg, "move": b.move})
		else:
			events.append({"type": "shield", "target": 1 - i, "move": contact.move})
		return
	var ckind: String = contact.get("kind", "strike")
	if ckind in ["throw", "command_throw"]:
		if a.state != "attack" or b.state in ["thrown", "down", "throw_hold"]: return
		a.hit = true
		a.confirmed = false
		b.move = ""
		b.jump_start = 0
		b.invulnerable = 0
		b.armor = 0
		b.throw_attacker = i
		b.throw_damage = _scaled_damage(i, int(m.damage))
		if m.has("throw_script"):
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
			b.throw_tech_window = TECH_WINDOW
			b.action_timer = 999
			events.append({"type": "throw_start", "target": 1 - i, "attacker": i, "move": contact.move})
		else:
			b.throw_mode = ""
			b.throw_move = ""
			b.state = "down"
			b.action_timer = KNOCKDOWN_TICKS
			b.quick_rise = false
			b.hp = maxi(0, int(b.hp) - int(b.throw_damage))
			state.hitstop = int(m.hitstop)
			_check_boss_phase2(1 - i)
			events.append({"type": "hit", "target": 1 - i, "damage": b.throw_damage, "move": contact.move, "level": m.level,
				"combo": 1, "x": int(b.x) / SCALE, "y": FLOOR_Y - 90})
		if int(m.cost) == 0 and not m.get("no_meter_gain", false):
			_gain_meter(a, METER_THROW[0])
			_gain_meter(b, METER_THROW[1])
		return
	var slot: int = int(contact.get("slot", 0))
	var hits: Array = m.get("hits", [])
	var multi: bool = not hits.is_empty()
	var final_hit: bool = not multi or slot >= hits.size() - 1
	var raw: int = int(hits[slot][1]) if multi else int(m.damage)
	var tier := _move_tier(String(contact.move))
	if not contact.get("projectile", false):
		a.hit_index = slot + 1
		a.hit = final_hit
		a.confirmed = true
	var counter: bool = not contact.blocked and contact.get("counter", false)
	var damage: int = 0
	var chip: int = 0
	if contact.blocked:
		var divisor: int = int(CHIP_DIVISOR.get(tier, 0))
		if divisor > 0:
			chip = maxi(1, raw / divisor)
	else:
		damage = _scaled_damage(i, raw, int(b.combo), int(SUPER_SCALE_FLOOR.get(String(contact.move), 0)))
		if counter: damage = damage * COUNTER_DAMAGE / 100
	if not contact.blocked and int(b.get("armor", 0)) > 0:
		b.armor = int(b.armor) - 1
		b.hp = maxi(0, int(b.hp) - damage)
		state.hitstop = maxi(int(state.hitstop), 4)
		_check_boss_phase2(1 - i)
		events.append({"type": "armor_absorb", "target": 1 - i, "damage": damage, "move": contact.move, "x": contact.get("x", 0), "y": contact.get("y", 0)})
		return
	var hp_before: int = int(b.hp)
	if contact.blocked:
		# Special chip cannot finish a round; super and climax chip can.
		var floor_hp: int = 0 if tier == "super" else 1
		b.hp = maxi(mini(floor_hp, hp_before), hp_before - chip)
	else:
		b.hp = maxi(0, hp_before - damage)
	var stun_list: Array = m.get("block_stun" if contact.blocked else "hit_stun", [])
	var stun: int = int(stun_list[slot]) if multi and not final_hit and slot < stun_list.size() else int(m.blockstun if contact.blocked else m.hitstun)
	if counter:
		stun += int(COUNTER_STUN["light" if String(contact.move) in LIGHTS else "heavy"])
	var airborne: bool = b.y < 0 or b.state == "air_hit"
	var was_juggled: bool = b.state == "air_hit"
	b.move = ""
	b.armor = 0
	b.action_timer = 0
	b.jump_start = 0
	b.run = false
	var push: int = int(m.get("multi_push", 150)) if multi and not final_hit else int(m.push)
	if contact.blocked:
		push = push * BLOCK_PUSH / 100
	var dir_x: int = int(contact.facing)
	var target_bx: int = int(b.x) + push * dir_x
	var clamped_bx: int = clamp_x(target_bx)
	if not airborne or contact.blocked:
		b.x = clamped_bx
	var overflow: int = absi(target_bx - clamped_bx)
	if overflow > 0 and not contact.get("projectile", false) and a.y == 0:
		a.x = clamp_x(int(a.x) - overflow * dir_x)
	if contact.blocked:
		b.stun = stun
		b.state = "block"
	else:
		b.combo += 1
		var new_move: bool = int(b.juggle_serial) != int(a.move_serial) or contact.get("projectile", false)
		if m.has("cinematic") and b.hp > 0:
			_start_cinematic(i)
		elif airborne or (final_hit and m.has("launch")):
			if was_juggled and new_move:
				b.juggle = int(b.juggle) + 1
			b.juggle_serial = int(a.move_serial)
			b.state = "air_hit"
			b.stun = 0
			b.y = mini(-1, int(b.y))
			var lift: int = int(m.launch) if final_hit and m.has("launch") else (JUGGLE_POP if was_juggled else AIR_RESET_POP)
			b.vy = mini(int(b.vy), -lift) if airborne else -lift
			b.vx = dir_x * (230 if final_hit else 120)
			b.air_knockdown = bool(b.air_knockdown) or m.has("launch") or m.has("knockdown") or int(b.juggle) > 0 or int(b.combo) >= 2
		elif final_hit and m.has("knockdown"):
			b.state = "down"
			b.stun = 0
			b.action_timer = KNOCKDOWN_TICKS
			b.quick_rise = false
			events.append({"type": "knockdown", "target": 1 - i})
		else:
			b.stun = stun
			b.state = "hit"
		_check_boss_phase2(1 - i)
	if int(m.cost) == 0 and not m.get("no_meter_gain", false):
		if contact.blocked:
			_gain_meter(a, METER_BLOCK)
		elif tier == "special":
			_gain_meter(a, METER_SPECIAL_HIT if slot == 0 else 0)
		else:
			_gain_meter(a, METER_HIT)
		_gain_meter(b, METER_DEFEND_BLOCK if contact.blocked else METER_DEFEND_HIT)
	var stop: int = int(m.get("final_hitstop", m.hitstop)) if final_hit else int(m.hitstop)
	if counter:
		stop += 3
	state.hitstop = maxi(int(state.hitstop), stop)
	events.append({
		"type": "block" if contact.blocked else "hit",
		"target": 1 - i, "damage": damage if not contact.blocked else hp_before - int(b.hp), "chip": contact.blocked and chip > 0,
		"counter": counter, "move": contact.move, "level": m.level, "punish": contact.get("punish", false),
		"combo": int(b.combo), "final": final_hit, "x": contact.get("x", int(b.x) / SCALE), "y": contact.get("y", FLOOR_Y - 90),
	})

func _start_cinematic(i: int) -> void:
	var a: Dictionary = state.fighters[i]
	var b: Dictionary = state.fighters[1 - i]
	a.cine_scale = maxi(int(SUPER_SCALE_FLOOR.climax), int(SCALING[clampi(int(b.combo) - 1, 0, SCALING.size() - 1)]))
	a.state = "throw_hold"
	a.move = "climax"
	a.move_frame = 1
	a.invulnerable = 2
	a.throw_stage = 0
	a.throw_stage_tick = 0
	a.throw_back = false
	a.hit = true
	b.state = "thrown"
	b.stun = 0
	b.invulnerable = 2
	b.throw_mode = "script"
	b.throw_move = "climax"
	b.throw_tech_window = 0
	b.throw_attacker = i
	b.action_timer = 999
	b.air_knockdown = false
	events.append({"type": "climax_start", "target": 1 - i, "attacker": i, "move": "climax"})

func hurtbox(i: int) -> Rect2:
	var f: Dictionary = state.fighters[i]
	var crouched: bool = f.state == "crouch" or (f.state == "attack" and data[i].moves[f.move].get("stance") == "crouch") \
		or (f.state == "block" and f.input.y > 0)
	var height: float = CROUCH_HEIGHT if crouched else float(data[i].get("height", 167))
	var width: float = data[i].get("width", 63)
	return Rect2(float(f.x) / SCALE - width / 2, FLOOR_Y + float(f.y) / SCALE - height, width, height)

func hitbox(i: int) -> Rect2:
	var f: Dictionary = state.fighters[i]
	if f.state != "attack":
		return Rect2()
	var m: Dictionary = data[i].moves[f.move]
	if m.has("wave"):
		return Rect2()
	if f.move_frame <= m.startup or f.move_frame > m.startup + m.active:
		return Rect2()
	var box: Array = m.hitbox
	if float(box[2]) <= 0 or float(box[3]) <= 0:
		return Rect2()
	var offset: float = box[0] if f.facing == 1 else -box[0] - box[2]
	return Rect2(float(f.x) / SCALE + offset, FLOOR_Y + float(f.y) / SCALE + box[1], box[2], box[3])
