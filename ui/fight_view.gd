extends Node2D
## World-space presentation of a fight: stage, shadows, both fighters (with the
## fighter shader), sprite effects and the foreground. Reads combat state only.

const Combat = preload("res://core/combat.gd")
const VfxLibrary = preload("res://ui/vfx_library.gd")
const FIGHTER_SHADER = preload("res://shaders/fighter.gdshader")
const FLOOR := 420.0
const HIT_FLASH_TICKS := 3
const COUNTER_FLASH_TICKS := 4

# Move "vfx" keys -> sprite recipe.
const KIND := {
	"furnace_uppercut": "flame_rise", "flame_uppercut": "flame_rise", "furnace_pillar": "flame_pillar",
	"flame_column": "flame_pillar", "ground_fire_surge": "flame_ground", "flame_wall": "flame_ground",
	"flame_wall_charge": "flame_ground", "harbor_cannon": "flame_blast", "flame_dash": "flame_blast",
	"flame_spin": "flame_ring", "fire_wheel_spin": "flame_ring", "sand_dash": "dust_dash",
	"volt_thrust": "bolt", "volt_orb": "bolt", "volt_storm": "bolt_storm",
	"spin_blade": "gale", "whirlwind_kick": "gale", "flurry_kicks": "gale", "rose_dance": "gale", "spin": "gale",
	"sky_kicks": "gale_rise", "cyclone_upper": "gale_rise", "crescent_launch": "gale_rise",
	"saber_dash": "slash_dash", "cross_dive": "slash_dash",
	"whip_slash": "shade_slash", "shadow_flip": "shade_slash", "claw_frenzy": "shade_slash", "claw_dash": "shade_slash",
	"dark_pillar": "shade_pillar", "violet_pillar": "shade_pillar",
	"ground_quake": "quake", "seismic": "quake", "storm_suplex": "quake", "grab": "quake",
	"drum_jabs": "shock", "megaton_punch": "shock", "thrust": "shock",
	"pillar": "pillar", "star_dive": "pillar", "mirror_clone": "mirror", "sacred_seal": "mirror",
}
const ELEMENT_KIND := {"flame": "flame_blast", "lightning": "bolt", "shadow": "shade_slash", "gale": "gale", "quake": "quake"}
const VIOLET := Color("c27aff")
const EMBER := Color("ff7a2c")

class DrawLayer:
	extends Node2D
	var painter: Callable
	func _draw() -> void:
		if painter.is_valid():
			painter.call(self)

var host
var vfx
var stage: DrawLayer
var aura: DrawLayer
var ghosts: Array = []
var bodies: Array = []
var materials: Array = []
var fx_mix: DrawLayer
var fx_add: DrawLayer
var front: DrawLayer
var shots: Array = []
var flash_ticks := [0, 0]
var flash_colour := [Color.WHITE, Color.WHITE]
# Harbour night: warm dock lamps on the left, cold sea glow on the right.
var light := {"ambient": Color(0.9, 0.94, 1.02), "rim_left": Color(0.95, 0.56, 0.26), "rim_right": Color(0.42, 0.8, 0.98)}

func setup(game_host) -> void:
	host = game_host
	vfx = VfxLibrary.new()
	stage = _layer(_paint_stage)
	aura = _layer(_paint_aura, true)
	for index in range(2):
		ghosts.append(_layer(_paint_ghosts.bind(index)))
		var body := _layer(_paint_body.bind(index))
		var material := ShaderMaterial.new()
		material.shader = FIGHTER_SHADER
		body.material = material
		bodies.append(body)
		materials.append(material)
	fx_mix = _layer(_paint_fx_mix)
	fx_add = _layer(_paint_fx_add, true)
	front = _layer(_paint_front)

func _layer(painter: Callable, additive := false) -> DrawLayer:
	var node := DrawLayer.new()
	node.painter = painter
	if additive:
		var material := CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		node.material = material
	add_child(node)
	return node

func reset() -> void:
	shots.clear()
	flash_ticks = [0, 0]

# ------------------------------------------------------------------ events
func spawn(effect: String, pos: Vector2, scale := 1.0, tint := Color.WHITE, flip := false, rot := 0.0, stretch := Vector2.ONE) -> void:
	if host.reduce_fx and effect not in ["spark_light", "spark_heavy", "spark_counter", "guard"]:
		return
	if vfx.has(effect):
		shots.append({"effect": effect, "pos": pos, "age": 0, "scale": scale, "tint": tint, "flip": flip, "rot": rot, "stretch": stretch})

func spawn_dust(pos: Vector2, direction: int, heavy := false) -> void:
	spawn("dust", Vector2(pos.x, FLOOR), 1.0 if heavy else 0.7, Color.WHITE, direction < 0)

func on_event(event: Dictionary, at: Vector2) -> void:
	var type: String = event.get("type", "")
	var target: int = clampi(int(event.get("target", 0)), 0, 1)
	match type:
		"hit":
			var dmg: int = int(event.get("damage", 0))
			var move_name: String = String(event.get("move", ""))
			var big: bool = move_name in ["super", "climax"] or dmg >= 110
			if bool(event.get("counter", false)):
				spawn("spark_counter", at, 0.9)
				_flash(target, Color("ffd36a"), COUNTER_FLASH_TICKS)
			elif dmg >= 60 or big:
				spawn("spark_heavy", at, 1.1 if big else 0.9)
				spawn("ring", at, 0.8 if big else 0.55, Color(1.0, 0.86, 0.6, 0.9), false, 0.0, Vector2(1.0, 0.7))
				_flash(target, Color.WHITE, HIT_FLASH_TICKS)
			else:
				spawn("spark_light", at, 0.75)
				_flash(target, Color.WHITE, 2)
		"block":
			spawn("guard", at, 0.55, Color("9fe6ff"))
			_flash(target, Color("bfeaff"), 2)
		"shield", "armor_absorb", "wave_erase":
			spawn("guard", at, 0.8, Color("ffcf7a") if type == "armor_absorb" else Color("d58cff"))
		"knockdown":
			spawn_dust(at, 1, true)
			spawn("quake", Vector2(at.x, FLOOR), 0.55)
		"roll_start", "backdash_start", "wave_release":
			spawn_dust(at, -1 if int(event.get("direction", 1)) > 0 else 1, type != "backdash_start")
		"wave_clash":
			var wpos := Vector2(float(event.get("x", 48000)) / 100.0, 360.0)
			spawn("spark_heavy", wpos, 1.1)
			spawn("ring", wpos, 0.9, Color("9cf2ff"))
		"mirror_counter":
			spawn("spark_counter", at, 1.0)
			spawn("guard", at, 0.9, Color("a8e8ff"))
		"boss_phase2":
			spawn("ko", at, 0.8, Color.WHITE)
		"round_end":
			for i in range(2):
				var f: Dictionary = host.game.state.fighters[i]
				if int(f.hp) <= 0:
					spawn("ko", Vector2(float(f.x) / 100.0, FLOOR - 90.0 + float(f.y) / 100.0), 1.0)

func startup_glint(pos: Vector2, colour: Color, heavy: bool) -> void:
	spawn("spark_light", pos, 0.45 if heavy else 0.32, colour)

func _flash(index: int, colour: Color, ticks: int) -> void:
	flash_ticks[index] = ticks
	flash_colour[index] = colour

func tick() -> void:
	for shot in shots:
		shot.age = int(shot.age) + 1
	shots = shots.filter(func(s): return int(s.age) < vfx.duration(String(s.effect)))
	for i in range(2):
		flash_ticks[i] = maxi(0, int(flash_ticks[i]) - 1)

func redraw() -> void:
	var fighters: Array = host.game.state.fighters
	var active_states := ["attack", "evade", "throw_hold"]
	var top := 0 if fighters[0].state in active_states and fighters[1].state not in active_states else 1
	# The fighter acting last is drawn on top.
	var bottom := 1 - top
	move_child(ghosts[bottom], 2)
	move_child(bodies[bottom], 3)
	move_child(ghosts[top], 4)
	move_child(bodies[top], 5)
	if in_fight():
		for index in range(2):
			_bind_material(index)
	for node in get_children():
		node.queue_redraw()

func in_fight() -> bool:
	return host.screen in ["fight", "tutorial"]

# ------------------------------------------------------------------ fighter
# Where and how fighter `index` is drawn this frame.
func visual(index: int) -> Dictionary:
	var game = host.game
	var fighter: Dictionary = game.state.fighters[index]
	var shudder := Vector2.ZERO
	if game.state.hitstop > 0 and not host.reduce_fx and fighter.state in ["hit", "block", "thrown"]:
		shudder.x = (1.0 if host.gui_ticks % 2 == 0 else -1.0) * (3.0 if fighter.state == "hit" else 2.0)
	var pos := Vector2(float(fighter.x) / 100.0, FLOOR + float(fighter.y) / 100.0) + shudder
	var rot_deg := 0.0
	if fighter.state == "throw_hold":
		var tv: Dictionary = throw_stage_visual(index)
		pos.y += float(tv.atk_dy)
		if String(fighter.id) == "mateo" and int(fighter.get("throw_stage", 0)) < 4:
			pos.x = float(game.state.fighters[1 - index].x) / 100.0
	elif fighter.state == "thrown" and String(fighter.get("throw_mode", "")) == "script":
		var th_i: int = clampi(int(fighter.throw_attacker), 0, 1)
		var th_f: Dictionary = game.state.fighters[th_i]
		var tv2: Dictionary = throw_stage_visual(th_i)
		if String(th_f.id) == "mateo" and int(th_f.get("throw_stage", 0)) < 4:
			pos.x = float(fighter.x) / 100.0 + sin(float(host.gui_ticks) * 1.4) * 3.0
			pos.y = FLOOR
			rot_deg = float(tv2.vic_rot)
		else:
			pos.x = float(th_f.x) / 100.0 + float(tv2.vic_dx) * float(th_f.facing)
			pos.y = FLOOR + float(tv2.vic_dy)
			rot_deg = float(tv2.vic_rot)
	var art = host.art
	var pose: int = art.combat_pose(fighter, game.data[index].moves, host.anim_frame, host.landing_frames[index])
	if fighter.state == "thrown" and String(fighter.get("throw_mode", "")) == "script":
		var th_check: Dictionary = game.state.fighters[clampi(int(fighter.throw_attacker), 0, 1)]
		if String(th_check.id) == "mateo" and int(th_check.get("throw_stage", 0)) < 4:
			pose = art._pose(fighter.id, "hit", 1)
	if host.intro_ticks > 0:
		pose = art.intro_pose(fighter.id, host.INTRO_TICKS - host.intro_ticks, host.INTRO_TICKS)
	if game.state.over and host.round_animation >= 14:
		pos.y = lerpf(pos.y, FLOOR, clampf(float(host.round_animation - 14) / 12.0, 0.0, 1.0))
		pose = art.result_pose(fighter, index, game.state.winner, host.round_animation - 14)
	var facing: int = fighter.facing
	if fighter.state == "attack":
		var cur_move: Dictionary = game.data[index].moves.get(fighter.move, {})
		if cur_move.get("spin", false):
			var active_tick := int(fighter.move_frame) - int(cur_move.startup)
			if active_tick > 0 and active_tick <= int(cur_move.active) and ((active_tick / 2) % 2 == 1):
				facing *= -1
	var rolling: bool = fighter.state == "evade" and fighter.action_timer >= Combat.ROLL_MOBILE
	if rolling:
		facing = signi(int(fighter.vx))
	return {"pos": pos, "pose": pose, "facing": facing, "rot": rot_deg, "rolling": rolling, "tint": tint(index)}

func tint(index: int) -> Color:
	var game = host.game
	var f: Dictionary = game.state.fighters[index]
	var colour := Color.WHITE
	if index == 1 and String(game.state.fighters[0].id) == String(f.id):
		colour = Color(0.80, 0.94, 1.24)
	if bool(game.data[index].get("is_boss", false)) and int(f.get("phase", 1)) >= 2:
		colour = colour.lerp(Color(1.25, 0.76, 0.68), 0.32)
	return colour

func throw_stage_visual(thrower_idx: int) -> Dictionary:
	var game = host.game
	var th: Dictionary = game.state.fighters[thrower_idx]
	var mv: Dictionary = game.data[thrower_idx].moves.get(String(th.move), {})
	var sc: Dictionary = mv.get("throw_script", {})
	var stages: Array = sc.get("stages", [])
	if stages.is_empty():
		return {"atk_dy": 0.0, "vic_dx": 42.0, "vic_dy": -20.0, "vic_rot": 0.0}
	var st_i: int = clampi(int(th.get("throw_stage", 0)), 0, stages.size() - 1)
	var st: Dictionary = stages[st_i]
	var prev: Dictionary = stages[st_i - 1] if st_i > 0 else {"vic_dx": 42.0, "vic_dy": 0.0, "vic_rot": 0.0, "atk_dy": 0.0}
	var t := clampf(float(int(th.get("throw_stage_tick", 0))) / maxf(1.0, float(int(st.get("frames", 12)))), 0.0, 1.0)
	var tid: String = String(th.id)
	var vdx := lerpf(float(prev.get("vic_dx", 42.0)), float(st.get("vic_dx", 42.0)), t)
	var vdy := lerpf(float(prev.get("vic_dy", 0.0)), float(st.get("vic_dy", 0.0)), t)
	var vrot := lerpf(float(prev.get("vic_rot", 0.0)), float(st.get("vic_rot", 0.0)), t)
	var ady := float(st.get("atk_dy", 0.0))
	if tid == "kofi" and st_i < 3:
		vdy = sin(t * PI) * float(st.get("vic_dy", -180.0))
		vdx = float(st.get("vic_dx", 42.0))
		vrot = float(st_i) * 180.0 + t * 180.0
	elif tid == "ren" and st_i < 3:
		vdx = float(st.get("vic_dx", 24.0))
		vdy = float(st.get("vic_dy", -24.0)) - sin(t * PI) * 18.0
		vrot = t * 360.0
	elif tid == "dae":
		vdy = lerpf(-12.0, float(st.get("vic_dy", -12.0)), t) - sin(t * PI) * 130.0
		vrot = lerpf(float(prev.get("vic_rot", 90.0)), float(st.get("vic_rot", -100.0)), t)
	elif tid == "mateo" and st_i < 4:
		ady = float(st.get("atk_dy", -94.0)) - absf(sin(t * PI)) * 18.0
		vdx = 0.0
		vdy = 0.0
		vrot = sin(t * TAU) * 6.0
	return {"atk_dy": ady, "vic_dx": vdx, "vic_dy": vdy, "vic_rot": vrot}

func super_tier() -> int:
	if host.reduce_fx or host.game.state.over:
		return 0
	var tier := 0
	for fighter in host.game.state.fighters:
		if fighter.state == "attack":
			var mv: String = String(fighter.move)
			if mv == "climax":
				tier = maxi(tier, 2)
			elif mv == "super" and int(fighter.move_frame) <= 14:
				tier = maxi(tier, 1)
	return tier

# ------------------------------------------------------------------ painters
func _paint_stage(canvas: CanvasItem) -> void:
	var art_tex: Texture2D = host.stage_art
	var bg_w: float = host.VIEW_W + (float(Combat.WORLD_WIDTH) - host.VIEW_W) * host.BG_PARALLAX
	var bg_h: float = bg_w * float(art_tex.get_height()) / float(art_tex.get_width())
	var top: float = float(Combat.FLOOR_Y) - bg_h * 0.78
	canvas.draw_texture_rect(art_tex, Rect2(host.cam_left * host.BG_PARALLAX, top, bg_w, bg_h), false)
	if not in_fight():
		return
	var view: Rect2 = host.view_rect().grow(40.0)
	var game = host.game
	if String(game.state.fighters[0].id) == host.BOSS_ID or String(game.state.fighters[1].id) == host.BOSS_ID:
		canvas.draw_rect(view, Color(0.32, 0.03, 0.05, 0.36))
	var tier := super_tier()
	if tier > 0 or host.super_freeze > 0:
		canvas.draw_rect(view, Color(0.01, 0.02, 0.08, 0.62 if (tier >= 2 or host.super_freeze > 12) else 0.44))
	for index in range(2):
		var f: Dictionary = game.state.fighters[index]
		var height := clampf(-float(f.y) / 100.0, 0.0, 300.0)
		var spread := 1.0 - height / 420.0
		canvas.draw_set_transform(Vector2(float(f.x) / 100.0, FLOOR + 3.0), 0.0, Vector2(spread, 0.18 * spread))
		canvas.draw_circle(Vector2.ZERO, 44.0, Color(0.01, 0.03, 0.06, 0.62 * spread))
		canvas.draw_set_transform(Vector2.ZERO)

func _paint_aura(canvas: CanvasItem) -> void:
	if not in_fight() or host.reduce_fx:
		return
	var game = host.game
	for index in range(2):
		var f: Dictionary = game.state.fighters[index]
		var boss_p2: bool = bool(game.data[index].get("is_boss", false)) and int(f.get("phase", 1)) >= 2
		var charging: bool = f.state == "attack" and String(f.move) in ["super", "climax"] and int(f.move_frame) <= int(game.data[index].moves[f.move].startup) + 4
		if f.state == "attack" and String(f.move) == "climax":
			charging = true
		if boss_p2 or charging:
			var colour: Color = EMBER if boss_p2 else host.art.accent(String(f.id))
			vfx.draw(canvas, "aura", host.anim_frame + index * 7, visual(index).pos, 0.95, Color(colour, 0.85))

func _paint_ghosts(canvas: CanvasItem, index: int) -> void:
	if not in_fight():
		return
	var game = host.game
	var fighter: Dictionary = game.state.fighters[index]
	var art = host.art
	var v: Dictionary = visual(index)
	if not host.reduce_fx:
		var boss_p2: bool = bool(game.data[index].get("is_boss", false)) and int(fighter.get("phase", 1)) >= 2
		var base_tint: Color = art.accent(fighter.id)
		var neon := EMBER if boss_p2 else (Color("5cf6ff") if index == 0 else Color("ff6be8"))
		var trail: Array = host.afterimages[index]
		for g_idx in range(trail.size()):
			var ghost: Dictionary = trail[g_idx]
			var ratio := float(g_idx + 1) / float(maxi(1, trail.size()))
			art.draw_pose(canvas, fighter.id, ghost.pos, int(ghost.facing), int(ghost.pose), Color(neon.lerp(base_tint, ratio), 0.10 + 0.30 * ratio * ratio))
		if v.rolling:
			var amber: Color = art.accent(fighter.id)
			var dir: int = int(v.facing)
			art.draw_pose(canvas, fighter.id, v.pos - Vector2(27 * dir, 0), dir, int(v.pose), Color(amber, 0.25))
			art.draw_pose(canvas, fighter.id, v.pos - Vector2(13 * dir, 0), dir, int(v.pose), Color(amber, 0.42))
	if fighter.state == "attack" and not game.state.over:
		var move: Dictionary = game.data[index].moves[fighter.move]
		if _kind(fighter, move) == "mirror":
			var age := int(fighter.move_frame) - int(move.startup)
			if age >= 0 and age <= int(move.active) + 6:
				var fade := 1.0 if age <= int(move.active) else 1.0 - float(age - int(move.active)) / 7.0
				var clone: int = art._pose(fighter.id, "special", int(art.phases(fighter.id, "special")[0]))
				var facing: int = int(fighter.facing)
				art.draw_pose(canvas, fighter.id, v.pos + Vector2(40.0 * facing, 0.0), facing, clone, Color(0.68, 0.94, 1.0, 0.6 * fade))
				art.draw_pose(canvas, fighter.id, v.pos + Vector2(72.0 * facing, 0.0), facing, clone, Color(0.55, 0.84, 1.0, 0.3 * fade))

# Shader inputs for this frame: rim mask of the drawn page, facing, stage light, hit flash.
func _bind_material(index: int) -> void:
	var v: Dictionary = visual(index)
	var art = host.art
	var fighter: Dictionary = host.game.state.fighters[index]
	var material: ShaderMaterial = materials[index]
	var frame: Array = art.sheet(fighter.id).frames[int(v.pose)]
	var mask: Texture2D = art.mask_page(fighter.id, int(frame[0]))
	material.set_shader_parameter("rim_mask", mask)
	material.set_shader_parameter("has_mask", 1.0 if mask != null and not host.reduce_fx else 0.0)
	material.set_shader_parameter("facing", float(v.facing))
	material.set_shader_parameter("ambient", light.ambient)
	material.set_shader_parameter("rim_left", light.rim_left)
	material.set_shader_parameter("rim_right", light.rim_right)
	var amount := 0.0
	if int(flash_ticks[index]) > 0 and not host.reduce_fx:
		amount = 0.55 + 0.25 * float(flash_ticks[index]) / float(COUNTER_FLASH_TICKS)
	var fc: Color = flash_colour[index]
	material.set_shader_parameter("flash", Color(fc.r, fc.g, fc.b, amount))

func _paint_body(canvas: CanvasItem, index: int) -> void:
	if not in_fight():
		return
	var v: Dictionary = visual(index)
	var fighter: Dictionary = host.game.state.fighters[index]
	host.art.draw_pose(canvas, fighter.id, v.pos, int(v.facing), int(v.pose), v.tint, 1.0, true, float(v.rot))
	if host.debug:
		var game = host.game
		canvas.draw_rect(game.hurtbox(index), Color(0, 1, 0, 0.22))
		canvas.draw_rect(game.hitbox(index), Color(1, 0, 0, 0.44))

func _paint_fx_mix(canvas: CanvasItem) -> void:
	_paint_shots(canvas, false)
	if in_fight() and not host.reduce_fx:
		_paint_moves(canvas, false)

func _paint_fx_add(canvas: CanvasItem) -> void:
	_paint_shots(canvas, true)
	if in_fight() and not host.reduce_fx:
		_paint_moves(canvas, true)

func _paint_shots(canvas: CanvasItem, additive: bool) -> void:
	for shot in shots:
		var effect: String = shot.effect
		if vfx.is_additive(effect) == additive:
			vfx.draw(canvas, effect, int(shot.age), shot.pos, float(shot.scale), shot.tint, bool(shot.flip), float(shot.rot), shot.stretch)

func _paint_front(canvas: CanvasItem) -> void:
	if not host.reduce_fx:
		_paint_weather(canvas)
	if not in_fight():
		return
	_paint_speech(canvas)
	if not host.reduce_fx and host.flash > 0:
		canvas.draw_rect(host.view_rect().grow(40.0), Color(1, 0.82, 0.64, 0.026 * float(host.flash)))

func _paint_weather(canvas: CanvasItem) -> void:
	var view: Rect2 = host.view_rect()
	var ticks: int = host.gui_ticks
	var fog := 0.032 + sin(ticks * 0.023) * 0.014
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(view.position.x, 300), Vector2(view.end.x, 255), Vector2(view.end.x, 402), Vector2(view.position.x, 395),
	]), Color(0.15, 0.66, 0.71, fog))
	for index in range(36):
		var y: float = fmod(float(index * 89 + ticks * 5), view.size.y) + view.position.y
		var x: float = fmod(float(index * 163 + 9700) - y / 4.0, view.size.x) + view.position.x
		canvas.draw_line(Vector2(x, y), Vector2(x - 6, y + 16), Color(0.56, 0.84, 0.91, 0.18), 1.5)

func _paint_speech(canvas: CanvasItem) -> void:
	var font: Font = host.display_font
	for i in range(2):
		var msg := ""
		if host.intro_ticks > 0 and not String(host.intro_bubbles[i]).is_empty():
			msg = host.intro_bubbles[i]
		elif host.gui_ticks < int(host.speech_bubbles[i].until) and not String(host.speech_bubbles[i].text).is_empty():
			msg = String(host.speech_bubbles[i].text)
		if msg.is_empty():
			continue
		var f: Dictionary = host.game.state.fighters[i]
		var bx := clampf(float(f.x) / 100.0, host.cam_left + 120.0, host.cam_left + host.VIEW_W / host.cam_zoom - 120.0)
		var by := clampf(FLOOR + float(f.y) / 100.0 - 196.0, 92.0, 320.0)
		var tw := clampf(font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 24.0, 74.0, 280.0)
		var rect := Rect2(bx - tw * 0.5, by - 28.0, tw, 30.0)
		var accent: Color = host.art.accent(String(f.id))
		canvas.draw_colored_polygon(PackedVector2Array([rect.position + Vector2(8, 0), Vector2(rect.end.x, rect.position.y),
			rect.end - Vector2(8, 0), Vector2(rect.position.x, rect.end.y)]), Color(0.05, 0.08, 0.13, 0.94))
		canvas.draw_line(rect.position + Vector2(8, 0), Vector2(rect.end.x, rect.position.y), accent, 2.0)
		canvas.draw_string(font, Vector2(rect.position.x + 12.0, rect.position.y + 21.0), msg, HORIZONTAL_ALIGNMENT_LEFT, tw - 20.0, 15, Color("fff6e8"))

# ------------------------------------------------------------------ move effects
func _kind(fighter: Dictionary, move: Dictionary) -> String:
	var key: String = String(move.get("vfx", ""))
	if KIND.has(key):
		return KIND[key]
	return ELEMENT_KIND.get(host.art.ELEMENTS.get(String(fighter.id), "flame"), "shock")

func _paint_moves(canvas: CanvasItem, additive: bool) -> void:
	var game = host.game
	if game.state.over:
		return
	for index in range(2):
		var fighter: Dictionary = game.state.fighters[index]
		if fighter.state != "attack":
			continue
		var move: Dictionary = game.data[index].moves[fighter.move]
		if move.has("wave") or move.get("kind", "strike") != "strike":
			continue
		if String(fighter.move) in ["special", "special_alt", "special_3", "super", "climax"]:
			_paint_special(canvas, additive, index, fighter, move)
		elif additive:
			_paint_normal(canvas, index, fighter, move)
	for wave in game.state.waves:
		_paint_wave(canvas, additive, wave)

func _strike_box(index: int, fighter: Dictionary, move: Dictionary) -> Rect2:
	var box: Rect2 = host.game.hitbox(index)
	if box.has_area():
		return box
	var raw: Array = move.get("hitbox", [0, -150, 90, 120])
	var facing: int = int(fighter.facing)
	var offset: float = float(raw[0]) if facing == 1 else -float(raw[0]) - float(raw[2])
	return Rect2(float(fighter.x) / 100.0 + offset, FLOOR + float(fighter.y) / 100.0 + float(raw[1]), float(raw[2]), float(raw[3]))

func _paint_normal(canvas: CanvasItem, index: int, fighter: Dictionary, move: Dictionary) -> void:
	var age := int(fighter.move_frame) - int(move.startup) - 1
	if age < 0 or age > int(move.active) + 10:
		return
	var box := _strike_box(index, fighter, move)
	var facing: int = int(fighter.facing)
	var name: String = String(fighter.move)
	var heavy := name in ["c", "d", "crouch_c", "crouch_d", "air_c", "air_d"]
	var rot := 0.0
	if name in ["b", "crouch_b", "crouch_d"]:
		rot = 0.45 * facing
	elif name == "d":
		rot = -0.35 * facing
	var accent: Color = host.art.accent(String(fighter.id))
	var scale := clampf(box.size.x / 170.0, 0.45, 1.3) * (1.15 if heavy else 0.85)
	vfx.draw(canvas, "slash", age, Vector2(box.get_center().x - box.size.x * 0.25 * facing, box.get_center().y), scale,
		Color(accent.lightened(0.45), 0.8 if heavy else 0.55), facing < 0, rot)

func _paint_special(canvas: CanvasItem, additive: bool, index: int, fighter: Dictionary, move: Dictionary) -> void:
	var age := int(fighter.move_frame) - int(move.startup) - 1
	var active: int = int(move.active)
	if age < 0 or age > active + 12:
		return
	var alpha := 1.0 if age <= active else 1.0 - float(age - active) / 13.0
	var box := _strike_box(index, fighter, move)
	var facing: int = int(fighter.facing)
	var big := 1.35 if String(fighter.move) in ["super", "climax"] else 1.0
	var accent: Color = host.art.accent(String(fighter.id))
	var centre := box.get_center()
	var base := Vector2(centre.x, minf(box.end.y, FLOOR))
	var span := maxf(box.size.x, box.size.y)
	var fit := clampf(span / 200.0, 0.5, 2.0) * big
	var tinted := Color(accent.lightened(0.35), alpha)
	var tick: int = host.anim_frame
	match _kind(fighter, move):
		"flame_rise":
			if additive:
				vfx.draw(canvas, "flame", tick, base, fit * 0.8, Color(1, 1, 1, alpha * 0.85))
				vfx.draw(canvas, "spark_light", age, centre, 0.6 * big, Color(1, 1, 1, alpha))
		"flame_pillar", "pillar", "shade_pillar", "gale_rise":
			if additive:
				var kind := _kind(fighter, move)
				var col := EMBER if kind == "flame_pillar" else (VIOLET if kind == "shade_pillar" else accent)
				vfx.draw(canvas, "pillar", tick, base, fit, Color(col.lightened(0.25), alpha * 0.9), false, 0.0, Vector2(1.0, clampf(box.size.y / 300.0, 0.6, 1.6)))
				if kind == "flame_pillar":
					vfx.draw(canvas, "flame", tick + 3, base, fit * 0.6, Color(1, 1, 1, alpha * 0.8))
				elif kind == "gale_rise":
					vfx.draw(canvas, "gale", tick, centre, fit * 0.8, tinted)
			elif _kind(fighter, move) == "shade_pillar":
				vfx.draw(canvas, "shade", tick, centre, fit, Color(1, 1, 1, alpha))
		"flame_ground":
			if additive:
				for k in range(3):
					vfx.draw(canvas, "flame", tick + k * 3, Vector2(box.position.x + box.size.x * (0.2 + 0.3 * k), FLOOR), fit * 0.75, Color(1, 1, 1, alpha))
		"flame_blast", "flame_ring":
			if additive:
				vfx.draw(canvas, "flame", tick, centre + Vector2(-20.0 * facing, 0.0), fit, Color(1, 1, 1, alpha), false, PI * 0.5 * facing)
				if _kind(fighter, move) == "flame_ring":
					vfx.draw(canvas, "gale", tick, centre, fit * 0.8, Color(EMBER, alpha))
				vfx.draw(canvas, "ring", age, centre + Vector2(box.size.x * 0.3 * facing, 0.0), 0.6 * big, Color(1.0, 0.7, 0.4, alpha))
		"dust_dash":
			if additive:
				vfx.draw(canvas, "slash", age, centre, fit, Color(Color("f0c890"), alpha), facing < 0)
			else:
				vfx.draw(canvas, "dust", age, Vector2(float(fighter.x) / 100.0 - 30.0 * facing, FLOOR), 0.9, Color(1, 1, 1, alpha), facing < 0)
		"bolt", "bolt_storm":
			if additive:
				vfx.draw(canvas, "bolt", tick, centre, fit, tinted, facing < 0)
				if _kind(fighter, move) == "bolt_storm":
					vfx.draw(canvas, "bolt", tick + 2, centre + Vector2(0, -box.size.y * 0.3), fit * 0.8, tinted, facing > 0)
					vfx.draw(canvas, "orb", tick, centre, fit * 0.6, tinted)
		"gale":
			if additive:
				vfx.draw(canvas, "gale", tick, centre, fit, tinted, facing < 0)
		"slash_dash":
			if additive:
				vfx.draw(canvas, "slash", age, centre, fit * 1.2, tinted, facing < 0, 0.0, Vector2(1.4, 0.8))
		"shade_slash":
			if additive:
				vfx.draw(canvas, "slash", age, centre, fit, Color(VIOLET.lightened(0.3), alpha), facing < 0)
			else:
				vfx.draw(canvas, "shade", tick, centre, fit * 0.9, Color(1, 1, 1, alpha))
		"quake":
			var feet := Vector2(float(fighter.x) / 100.0 + 60.0 * facing, FLOOR)
			if additive:
				vfx.draw(canvas, "ring", age, feet, fit, Color(Color("ffd08a"), alpha), false, 0.0, Vector2(1.0, 0.3))
			else:
				vfx.draw(canvas, "quake", age, feet, fit * 0.9, Color(1, 1, 1, alpha))
		"mirror":
			if additive:
				vfx.draw(canvas, "guard", tick, centre, fit * 0.8, Color(Color("bfe9ff"), alpha))
		_:
			if additive:
				vfx.draw(canvas, "ring", age, centre + Vector2(box.size.x * 0.25 * facing, 0.0), 0.7 * big, tinted)
				vfx.draw(canvas, "spark_light", age, centre + Vector2(box.size.x * 0.3 * facing, 0.0), 0.7 * big, Color(1, 1, 1, alpha))

func _paint_wave(canvas: CanvasItem, additive: bool, wave: Dictionary) -> void:
	var game = host.game
	var owner: int = clampi(int(wave.i), 0, 1)
	var owner_id: String = String(game.state.fighters[owner].id)
	var box: Rect2 = game.wave_box(wave)
	var centre := box.get_center()
	var dir := 1 if int(wave.vx) >= 0 else -1
	var accent: Color = host.art.accent(owner_id)
	var element: String = host.art.ELEMENTS.get(owner_id, "flame")
	var fit := box.size.x / 110.0
	var tick: int = host.anim_frame
	if additive:
		vfx.draw(canvas, "orb", tick, centre, fit, Color(accent.lightened(0.3), 0.95), dir < 0)
		match element:
			"flame":
				vfx.draw(canvas, "flame", tick, centre - Vector2(30.0 * dir, 0.0), fit * 0.7, Color.WHITE, false, -PI * 0.5 * dir)
			"lightning":
				vfx.draw(canvas, "bolt", tick, centre, fit * 0.7, Color(accent.lightened(0.4), 0.9))
			"gale":
				vfx.draw(canvas, "gale", tick, centre, fit * 0.8, Color(accent.lightened(0.4), 0.8), dir < 0)
	elif element in ["shadow", "quake"]:
		vfx.draw(canvas, "shade" if element == "shadow" else "dust", tick, centre, fit * 0.8, Color.WHITE)
