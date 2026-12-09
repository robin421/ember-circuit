extends RefCounted
const Buffer = preload("res://core/input_buffer.gd")
const SCALE = 100
const REPLAY_VERSION = 5
const ROLL_TICKS = 28
const ROLL_MOBILE = 12
var data: Array = []
var state: Dictionary
var events: Array = []

func _init(ids: Array = ["cinder","vale"], options: Dictionary = {}) -> void:
	var fighters: Array = []
	var spawn: Array = options.get("spawn", [350, 610])
	for i in range(2):
		var definition = JSON.parse_string(FileAccess.get_file_as_string("res://characters/%s.json" % ids[i]))
		data.append(definition)
		fighters.append({"id":ids[i],"x":int(spawn[i])*SCALE,"y":0,"vy":0,"facing":1 if i==0 else -1,"hp":int(definition.health),"meter":3000 if options.get("training",false) else 0,"state":"idle","move":"","move_frame":0,"hit":false,"confirmed":false,"stun":0,"combo":0,"previous_buttons":0,"pressed":0,"jump_pressed":false,"jump_start":0,"vx":0,"action_timer":0,"invulnerable":0,"burst":0,"throw_immune":0,"throw_attacker":-1,"throw_damage":0,"last_forward":-99,"was_forward":false,"run":false,"input":{"x":0,"y":0,"buttons":0},"history":[],"command":{}})
	state = {"version":REPLAY_VERSION,"training":options.get("training",false),"refill_meter":options.get("refill_meter",true),"idle_reset":0,"tick":0,"time":99*60,"hitstop":0,"winner":-1,"over":false,"fighters":fighters,"waves":[]}

func snapshot() -> Dictionary:
	return state.duplicate(true)

func restore(value: Dictionary) -> void:
	state = _normalize(value)
	if not state.has("waves"):
		state.waves = []
	data.clear()
	for f in state.fighters:
		data.append(JSON.parse_string(FileAccess.get_file_as_string("res://characters/%s.json" % f.id)))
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
	if not state.get("training",false): state.time -= 1
	for i in range(2):
		_update(i)
	_pushboxes()
	for event in events:
		if event.type == "roll_cross":
			for i in range(2):
				var fighter: Dictionary = state.fighters[i]
				if fighter.state not in ["attack","evade"]:
					fighter.facing = 1 if fighter.x < state.fighters[1-i].x else -1
	var contacts: Array = []
	for i in range(2):
		var a: Dictionary = state.fighters[i]
		var b: Dictionary = state.fighters[1-i]
		if a.state == "attack" and not a.hit:
			var m: Dictionary = data[i].moves[a.move]
			if m.has("wave"):
				if a.move_frame == int(m.startup) + 1:
					a.hit = true
					state.waves.append({"i":i,"move":a.move,"x":int(a.x)+3400*int(a.facing),"y":int(a.y)-6000,"vx":int(m.wave[0])*int(a.facing),"life":int(m.wave[1])})
					events.append({"type":"wave_release","target":i,"move":a.move})
				continue
			if a.move_frame > m.startup and a.move_frame <= m.startup + m.active:
				var kind: String = m.get("kind", "strike")
				if kind in ["throw","command_throw"]:
					if a.y == 0 and b.y == 0 and b.throw_immune == 0 and b.stun == 0 and b.state not in ["thrown","down","prejump"] and absi(int(a.x-b.x)) <= int(m.hitbox[2])*SCALE:
						contacts.append({"attacker":i,"blocked":false,"move":a.move,"facing":a.facing,"kind":kind})
					continue
				if b.invulnerable == 0 and b.state not in ["thrown","down"] and hitbox(i).intersects(hurtbox(1-i)):
					var guarding := _guarding(b, m.level, -int(b.facing))
					contacts.append({"attacker":i,"blocked":guarding,"move":a.move,"facing":a.facing,"counter":b.state == "attack","shield":m.level == "mid" and _shield_active(1-i),"punish":_in_recovery(1-i)})
	var wave_contacts := _step_waves()
	if contacts.size() == 2 and contacts[0].get("kind", "strike") == "throw" and contacts[1].get("kind", "strike") == "throw":
		for f in state.fighters:
			f.state = "idle"
			f.move = ""
			f.action_timer = 12
			f.throw_immune = 30
		events.append({"type":"throw_tech","target":-1})
	else:
		for contact in contacts:
			_resolve(contact)
	for contact in wave_contacts:
		_resolve(contact)
	for f in state.fighters:
		f.x = clampi(int(f.x), 50*SCALE, 910*SCALE)
	if state.get("training",false):
		var neutral: bool = true
		for f in state.fighters:
			if state.get("refill_meter",true):
				f.meter = 3000
			if f.state in ["attack","hit","block","down","thrown"]: neutral = false
		state.idle_reset = int(state.idle_reset)+1 if neutral else 0
		if state.idle_reset >= 90 or state.fighters[0].hp<=0 or state.fighters[1].hp<=0:
			for i in range(2): state.fighters[i].hp = int(data[i].health)
		return
	if state.fighters[0].hp <= 0 or state.fighters[1].hp <= 0 or state.time <= 0:
		state.over = true
		# Compare remaining life ratio, not raw HP, for asymmetric maximum health.
		var h0: int = int(state.fighters[0].hp)*int(data[1].health)
		var h1: int = int(state.fighters[1].hp)*int(data[0].health)
		state.winner = -1 if h0==h1 else (0 if h0>h1 else 1)
		events.append({"type":"round_end"})

func _update(i: int) -> void:
	var f: Dictionary = state.fighters[i]
	var opponent: Dictionary = state.fighters[1-i]
	if f.state not in ["attack","evade"]:
		f.facing = 1 if f.x < opponent.x else -1
	f.invulnerable = maxi(0, int(f.invulnerable)-1)
	f.burst = maxi(0, int(f.burst)-1)
	f.throw_immune = maxi(0, int(f.throw_immune)-1)
	if f.state == "thrown":
		if int(f.pressed) & 4:
			f.state = "idle"
			f.action_timer = 12
			f.throw_immune = 30
			var thrower: Dictionary = state.fighters[int(f.throw_attacker)]
			thrower.state = "idle"
			thrower.move = ""
			thrower.action_timer = 12
			thrower.x -= int(thrower.facing)*1800
			events.append({"type":"throw_tech","target":i})
			return
		f.action_timer -= 1
		if f.action_timer <= 0:
			f.hp = maxi(0,int(f.hp)-int(f.throw_damage))
			f.state = "down"
			f.action_timer = 32
			f.x -= int(f.facing)*2400
			events.append({"type":"hit","target":i,"damage":f.throw_damage,"move":"throw","level":"throw"})
		return
	if f.state == "down" and int(f.pressed) & 3 == 3:
		f.action_timer = mini(int(f.action_timer),8)
		f.throw_immune = 30
		events.append({"type":"recovery","target":i})
	if f.action_timer > 0:
		f.action_timer -= 1
		if f.state == "evade" and f.action_timer >= ROLL_MOBILE:
			var was_left: bool = f.x < opponent.x
			f.x = clampi(int(f.x) + int(f.vx),50*SCALE,910*SCALE)
			if was_left != (f.x < opponent.x):
				events.append({"type":"roll_cross","target":i})
		elif f.state == "evade" and f.action_timer == ROLL_MOBILE - 1:
			f.facing = 1 if f.x < opponent.x else -1
		if f.action_timer == 0: f.state = "idle"
		return
	if f.jump_start > 0:
		f.jump_start -= 1
		if f.jump_start == 0:
			f.vy = int(data[i].jump) if f.input.y < 0 else int(data[i].jump)*65/100
			f.y = -1
			f.state = "jump"
		return
	if f.y < 0 or f.vy < 0:
		f.x += int(f.vx)
		f.y += f.vy
		f.vy += 55
		if f.y >= 0:
			f.y = 0
			f.vy = 0
			if f.state == "attack" and data[i].moves[f.move].has("landing"):
				f.action_timer = int(data[i].moves[f.move].landing)
				f.state = "idle"
				f.move = ""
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
		if f.y == 0 and current.has("self_lift") and f.move_frame == int(current.startup) + 1:
			f.y = -1
			f.vy = -int(current.self_lift)
			f.vx = int(f.facing) * 125
		if f.y == 0 and f.move_frame <= current.startup + current.active:
			f.x += int(current.get("travel",0))*int(f.facing)
		var old: Dictionary = data[i].moves[f.move]
		if f.move_frame > old.startup + old.active + old.recovery:
			f.state = "idle"
			f.move = ""
	var command: Dictionary = f.command
	if not command.is_empty() and command.expires >= state.tick:
		var base: String = command.move
		var move_name := base
		if base in ["a","c"]:
			if f.y < 0:
				move_name = "air_" + base
			elif f.input.y > 0:
				move_name = "crouch_" + base
		var permitted: bool = f.state != "attack"
		if not permitted:
			var old: Dictionary = data[i].moves[f.move]
			permitted = f.confirmed and move_name in old.cancels and f.move_frame >= old.cancel_window[0] and f.move_frame <= old.cancel_window[1]
			if base == "evade" and f.move in ["a","b","crouch_a"] and f.move_frame <= mini(3,int(old.startup)):
				permitted = true
		if base in ["evade","burst"]:
			if permitted and f.y == 0:
				if base == "evade":
					f.state = "evade"
					f.move = ""
					f.action_timer = ROLL_TICKS
					f.invulnerable = 18
					var direction: int = command.get("x",0)
					if direction == 0: direction = f.facing
					f.vx = direction * (720 if direction == f.facing else 520)
					f.run = false
					f.command = {}
					events.append({"type":"roll_start","target":i,"direction":direction,"back":direction != f.facing})
					return
				elif f.meter >= 1000:
					f.meter -= 1000
					f.burst = 360
					f.action_timer = 16
					f.state = "burst"
					f.command = {}
					events.append({"type":"burst","target":i})
					return
			return
		if permitted and move_name == "c" and f.input.x == f.facing and f.y == 0 and absi(int(f.x-opponent.x)) <= int(data[i].get("throw_range",62))*SCALE:
			move_name = "throw"
		var m: Dictionary = data[i].moves[move_name]
		if f.y < 0 and (m.get("ground_only",false) or m.get("kind","strike") in ["throw","command_throw"]): permitted = false
		if permitted and f.meter >= m.cost:
			var cancelled_from: String = f.move if f.state == "attack" else ""
			f.meter -= int(m.cost)
			f.state = "attack"
			f.move = move_name
			f.move_frame = 1
			f.hit = false
			f.confirmed = false
			f.command = {}
			events.append({"type":"move_start","target":i,"move":f.move,"cancelled_from":cancelled_from})
	if f.state == "attack":
		return
	var forward: bool = f.input.x == f.facing
	if forward and not f.was_forward:
		if state.tick - f.last_forward <= 12: f.run = true
		f.last_forward = state.tick
	f.was_forward = forward
	if not forward: f.run = false
	if f.jump_pressed and f.y == 0:
		f.jump_start = 4
		f.vx = int(f.input.x) * int(data[i].speed) * (2 if f.run else 1)
		f.state = "prejump"
		return
	f.state = "jump" if f.y < 0 else ("crouch" if f.input.y > 0 else ("walk" if f.input.x != 0 else "idle"))
	if f.state != "crouch" and f.y == 0:
		f.x += int(f.input.x) * int(data[i].speed) * (2 if f.run else 1)
		if f.run: f.state = "run"
	f.x = clampi(int(f.x), 50*SCALE, 910*SCALE)

func _pushboxes() -> void:
	var a: Dictionary = state.fighters[0]
	var b: Dictionary = state.fighters[1]
	if (a.state == "evade" and a.action_timer >= ROLL_MOBILE) or (b.state == "evade" and b.action_timer >= ROLL_MOBILE):
		return
	if absi(int(a.y-b.y)) > 7500:
		return
	var distance := absi(int(a.x-b.x))
	if distance < 4200:
		var sign_x := 1 if a.x <= b.x else -1
		var correction := (4200-distance)/2
		a.x -= int(correction)*sign_x
		b.x += int(correction)*sign_x
		if a.x < 5000:
			b.x += 5000-a.x
		if b.x > 91000:
			a.x -= b.x-91000
		if b.x < 5000:
			a.x += 5000-b.x
		if a.x > 91000:
			b.x -= a.x-91000

func _shield_active(index: int) -> bool:
	var fighter: Dictionary = state.fighters[index]
	if fighter.state != "attack" or fighter.y != 0:
		return false
	var window: Array = data[index].moves[fighter.move].get("guard_window", [])
	return not window.is_empty() and fighter.move_frame >= window[0] and fighter.move_frame <= window[1]

func _guarding(fighter: Dictionary, level: String, incoming: int) -> bool:
	return fighter.state in ["idle","walk","crouch","block"] and fighter.y == 0 and fighter.input.x == incoming \
		and (level != "low" or fighter.input.y > 0) and (level != "overhead" or fighter.input.y <= 0)

func wave_box(wave: Dictionary) -> Rect2:
	return Rect2(float(wave.x)/SCALE-27,420+float(wave.y)/SCALE-20,54,40)

func _step_waves() -> Array:
	var contacts: Array = []
	var remaining: Array = []
	for wave in state.waves:
		wave.x += wave.vx
		wave.life -= 1
		if wave.x < 2000 or wave.x > 94000:
			continue
		var target: int = 1 - int(wave.i)
		var defender: Dictionary = state.fighters[target]
		var direction := signi(int(wave.vx))
		if defender.invulnerable == 0 and defender.state not in ["down","thrown"] and wave_box(wave).intersects(hurtbox(target)):
			contacts.append({"attacker":wave.i,"move":wave.move,"facing":direction,"blocked":_guarding(defender,"mid",direction),
				"shield":_shield_active(target),"projectile":true,"counter":defender.state=="attack","punish":_in_recovery(target)})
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
	var b: Dictionary = state.fighters[1-i]
	var m: Dictionary = data[i].moves[contact.move]
	if contact.get("shield", false):
		if not contact.get("projectile", false):
			a.hit = true
			a.confirmed = false
		state.hitstop = maxi(int(state.hitstop), 5)
		events.append({"type":"shield","target":1-i,"move":contact.move})
		return
	if contact.get("kind", "strike") in ["throw","command_throw"]:
		# Captured contacts are resolved in a dedicated branch, without guard or strike invulnerability.
		if a.state != "attack" or b.state in ["thrown","down"]: return
		a.hit = true
		a.confirmed = false
		b.move = ""
		b.jump_start = 0
		b.invulnerable = 0
		b.throw_attacker = i
		b.throw_damage = int(m.damage)
		b.state = "thrown" if contact.kind == "throw" else "down"
		b.action_timer = 7 if contact.kind == "throw" else 40
		if contact.kind == "command_throw":
			b.hp = maxi(0,int(b.hp)-int(m.damage))
			state.hitstop = int(m.hitstop)
			events.append({"type":"hit","target":1-i,"damage":m.damage,"move":contact.move,"level":m.level})
		a.meter = mini(3000,int(a.meter)+100)
		return
	if not contact.get("projectile", false):
		a.hit = true
		a.confirmed = true
	var damage: int = 0 if contact.blocked else maxi(10, int(m.damage)*(100-mini(int(b.combo)*10,60))/100)
	if a.burst > 0: damage = damage * 120 / 100
	var counter: bool = not contact.blocked and contact.get("counter", false)
	if counter: damage = damage * 115 / 100
	b.hp = maxi(0,int(b.hp)-damage)
	b.stun = int(m.blockstun if contact.blocked else m.hitstun)
	b.state = "block" if contact.blocked else "hit"
	b.move = ""
	b.action_timer = 0
	b.jump_start = 0
	b.run = false
	b.x += int(m.push)*int(contact.facing)
	if not contact.blocked:
		b.combo += 1
		if m.has("launch"):
			b.y = mini(-1,int(b.y))
			b.vy = -int(m.launch)
			b.vx = int(contact.facing) * 145
		elif m.has("knockdown") and b.y == 0:
			b.state = "down"
			b.stun = 0
			b.action_timer = int(m.knockdown)
			b.combo = 0
			events.append({"type":"knockdown","target":1-i})
	a.meter = mini(3000,int(a.meter)+120)
	b.meter = mini(3000,int(b.meter)+70)
	state.hitstop = maxi(int(state.hitstop),int(m.hitstop))
	events.append({"type":"block" if contact.blocked else "hit","target":1-i,"damage":damage,"counter":counter,"move":contact.move,"level":m.level,"punish":contact.get("punish",false)})

func hurtbox(i: int) -> Rect2:
	var f: Dictionary = state.fighters[i]
	var crouched: bool = f.state == "crouch" or (f.state == "attack" and data[i].moves[f.move].get("stance") == "crouch")
	var height: float = 52 if crouched else float(data[i].get("height",88))
	var width: float = data[i].get("width",38)
	return Rect2(float(f.x)/SCALE-width/2,420+float(f.y)/SCALE-height,width,height)

func hitbox(i: int) -> Rect2:
	var f: Dictionary = state.fighters[i]
	if f.state != "attack":
		return Rect2()
	var m: Dictionary = data[i].moves[f.move]
	if m.has("wave"):
		return Rect2()
	if f.move_frame <= m.startup or f.move_frame > m.startup+m.active:
		return Rect2()
	var box: Array = m.hitbox
	var offset: float = box[0] if f.facing==1 else -box[0]-box[2]
	return Rect2(float(f.x)/SCALE+offset,420+float(f.y)/SCALE+box[1],box[2],box[3])
