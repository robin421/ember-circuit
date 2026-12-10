extends Node2D
# Presentation-only: copied positions/events, never receives mutable combat state.
var sparks: Array = []
var dusts: Array = []
var glints: Array = []
var banner := ""
var banner_frames := 0
var banner_color := Color("ffd78a")
var banner_side := 0
var shake_frames := 0
var reduced := false
var ui_font: Font
var cutin: Dictionary = {}
var super_flash: Dictionary = {}
var impact_flash := 0
var impact_pos := Vector2(480.0, 320.0)
var speed_lines := 0
var speed_col := Color("ffc06a")

func set_font(font: Font) -> void:
	ui_font = font

func reset() -> void:
	sparks.clear()
	dusts.clear()
	glints.clear()
	banner_frames = 0
	banner_side = 0
	shake_frames = 0
	cutin.clear()
	super_flash.clear()
	impact_flash = 0
	speed_lines = 0
	queue_redraw()

func trigger_cutin(side: int, portrait_tex: Texture2D, portrait_region: Rect2, title: String, tier: int, accent_col: Color) -> void:
	cutin = {
		"side": side,
		"tex": portrait_tex,
		"region": portrait_region,
		"title": title,
		"tier": tier,
		"color": accent_col,
		"age": 0,
		"life": 30 if tier >= 2 else 22,
	}
	speed_lines = maxi(speed_lines, 34 if tier >= 2 else 22)
	speed_col = accent_col
	if not reduced:
		shake_frames = maxi(shake_frames, 12 if tier >= 2 else 8)

func trigger_super_flash(pos: Vector2, col: Color, tier: int) -> void:
	super_flash = {
		"pos": pos,
		"color": col,
		"tier": tier,
		"age": 0,
		"life": 24 if tier >= 2 else 18,
	}
	speed_lines = maxi(speed_lines, 34 if tier >= 2 else 22)
	speed_col = col

func trigger_impact_flash(pos: Vector2, frames: int = 5) -> void:
	if reduced:
		return
	impact_flash = maxi(impact_flash, frames)
	impact_pos = pos
	shake_frames = maxi(shake_frames, 16)

func emit_startup_glint(pos: Vector2, col: Color, heavy: bool = false) -> void:
	if reduced:
		return
	glints.append({
		"pos": pos,
		"color": col,
		"heavy": heavy,
		"age": 0,
		"life": 6 if heavy else 4,
	})

func spawn_dust(pos: Vector2, dir: int, heavy: bool = false) -> void:
	if reduced:
		return
	var count := 7 if heavy else 4
	for i in range(count):
		var spread := float(i - count / 2) * (10.0 if heavy else 7.0)
		dusts.append({
			"pos": Vector2(pos.x + spread, 419.0 - float(i % 3) * 3.0),
			"vel": Vector2(float(dir) * (2.2 + float(i % 3) * 1.3) + spread * 0.12, -0.9 - float(i % 3) * 0.55),
			"r": (9.0 if heavy else 6.0) + float(i % 3) * 2.5,
			"age": 0,
			"life": 18 if heavy else 13,
		})

func show_banner(text: String, col: Color, side: int = 0, frames: int = 56) -> void:
	banner = text
	banner_color = col
	banner_side = side
	banner_frames = frames

func emit(event: Dictionary, location: Vector2) -> void:
	var type: String = event.get("type", "")
	if type in ["hit", "block", "shield"]:
		var dmg: int = int(event.get("damage", 0))
		var move_name: String = String(event.get("move", ""))
		var climax_hit: bool = type == "hit" and (move_name.begins_with("climax") or move_name in ["super_2", "cheat_p_2", "cheat_l_3", "cheat_o_4"] or dmg >= 110)
		var heavy: bool = type == "hit" and (dmg >= 60 or climax_hit)
		sparks.append({
			"pos": location, "age": 0, "block": type != "hit",
			"heavy": heavy, "climax": climax_hit,
			"life": 24 if climax_hit else (18 if heavy else 13),
		})
		if heavy:
			spawn_dust(Vector2(location.x, 420.0), 0, climax_hit)
		shake_frames = maxi(shake_frames, 15 if climax_hit else (10 if heavy else (5 if type == "hit" else 3)))
		var ev_target: int = clampi(int(event.get("target", 0)), 0, 1)
		if move_name in ["climax_3", "cheat_p_2", "cheat_l_3", "cheat_o_4"] and type == "hit":
			banner = "SUPER FINISH!"
			banner_color = Color("ffe48a") if move_name != "cheat_l_3" else Color("ff9df2")
			banner_side = 1 - ev_target
			banner_frames = 44
			trigger_impact_flash(location, 6)
		elif event.get("critical", false):
			banner = "CRITICAL!"
			banner_color = Color("ffe866")
			banner_side = 1 - ev_target
			banner_frames = 44
			trigger_impact_flash(location, 5)
		elif event.get("counter", false):
			banner = "COUNTER!"
			banner_color = Color("ffd78a")
			banner_side = 1 - ev_target
			banner_frames = 40
		elif type == "shield":
			banner = "GUARD!"
			banner_color = Color("86e7ff")
			banner_side = ev_target
			banner_frames = 34
		elif type == "hit" and event.get("punish", false):
			banner = "PUNISH!"
			banner_color = Color("ffae70")
			banner_side = 1 - ev_target
			banner_frames = 36
		if event.has("shake"):
			shake_frames = maxi(shake_frames, int(event.get("shake", 8)))
	elif type == "knockdown":
		sparks.append({"pos": Vector2(location.x, 417), "age": 0, "block": false, "heavy": true, "climax": false, "life": 18})
		spawn_dust(Vector2(location.x, 420.0), 0, true)
	elif type in ["roll_start", "wave_release", "backdash_start"]:
		spawn_dust(Vector2(location.x, 420.0), -1 if int(event.get("direction", 1)) > 0 else 1, type != "backdash_start")
	elif type == "clash":
		var cx := float(event.get("x", 48000)) / 100.0
		var pos := Vector2(cx, 352.0)
		sparks.append({"pos": pos, "age": 0, "block": false, "heavy": true, "climax": true, "life": 22})
		trigger_impact_flash(pos, 5)
		show_banner("CLASH!", Color("ffffff"), 0, 44)
	elif type == "wave_clash":
		var wx := float(event.get("x", 48000)) / 100.0
		var wpos := Vector2(wx, 360.0)
		sparks.append({"pos": wpos, "age": 0, "block": true, "heavy": true, "climax": false, "life": 20})
		show_banner("WAVE CLASH!", Color("9cf2ff"), 0, 42)
	elif type == "wave_erase":
		sparks.append({"pos": location, "age": 0, "block": true, "heavy": true, "climax": false, "life": 18})
		show_banner("DARK BARRIER!", Color("d882ff"), clampi(int(event.get("target", 0)), 0, 1), 40)
	elif type == "mirror_counter":
		sparks.append({"pos": location, "age": 0, "block": false, "heavy": true, "climax": true, "life": 22})
		trigger_impact_flash(location, 5)
		show_banner("MIRROR COUNTER!", Color("a8e8ff"), clampi(int(event.get("attacker", 0)), 0, 1), 46)
	elif type == "boss_phase2":
		trigger_super_flash(location, Color("ff4422"), 2)
		show_banner("烬王觉醒 · PHASE 2!", Color("ff6c3c"), clampi(int(event.get("target", 1)), 0, 1), 68)
	elif type == "armor_absorb":
		sparks.append({"pos": location, "age": 0, "block": true, "heavy": true, "climax": false, "life": 16})
		show_banner("SUPER ARMOR!", Color("ff9e48"), clampi(int(event.get("target", 1)), 0, 1), 34)
	elif type == "taunt_done":
		if bool(event.get("zeroed", false)):
			show_banner("HUMILIATION!", Color("ff78b8"), clampi(int(event.get("target", 0)), 0, 1), 54)
		elif int(event.get("drained", 0)) > 0:
			show_banner("TAUNT -100", Color("ffe08a"), clampi(int(event.get("target", 0)), 0, 1), 38)
	elif type == "taunt_fail":
		show_banner("装逼失败!", Color("ff6666"), clampi(int(event.get("target", 0)), 0, 1), 54)
	elif type == "drop_pickup":
		var dk: String = String(event.get("kind", ""))
		var dside: int = clampi(int(event.get("target", 0)), 0, 1)
		match dk:
			"meat": show_banner("大肉回血 +180!", Color("7cff8c"), dside, 50)
			"battery": show_banner("爆气电池 +1500!", Color("76e8ff"), dside, 50)
			"chili": show_banner("魔鬼辣椒狂暴!", Color("ff5c28"), dside, 54)
			"banana": show_banner("SLIP! 踩香蕉皮!", Color("ffe85c"), dside, 54)
		sparks.append({"pos": location, "age": 0, "block": false, "heavy": true, "climax": false, "life": 18})
	elif type in ["throw_tech", "recovery", "burst"]:
		banner = {"throw_tech": "THROW BREAK", "recovery": "QUICK RISE", "burst": "POWER RELEASE"}[type]
		banner_color = Color("7ce2de") if type == "burst" else Color("ffd78a")
		banner_side = clampi(int(event.get("target", 0)), 0, 1)
		banner_frames = 42
		if type == "burst":
			trigger_super_flash(location, Color("7ce2de"), 1)

func tick() -> void:
	for spark in sparks:
		spark.age += 1
	sparks = sparks.filter(func(s): return s.age < s.life)
	for dust in dusts:
		dust.age += 1
		dust.pos = dust.pos + dust.vel
		dust.vel = dust.vel * 0.88
	dusts = dusts.filter(func(d): return d.age < d.life)
	for g in glints:
		g.age += 1
	glints = glints.filter(func(g): return g.age < g.life)
	shake_frames = maxi(0, shake_frames - 1)
	banner_frames = maxi(0, banner_frames - 1)
	impact_flash = maxi(0, impact_flash - 1)
	speed_lines = maxi(0, speed_lines - 1)
	if not cutin.is_empty():
		cutin.age = int(cutin.age) + 1
		if int(cutin.age) >= int(cutin.life):
			cutin.clear()
	if not super_flash.is_empty():
		super_flash.age = int(super_flash.age) + 1
		if int(super_flash.age) >= int(super_flash.life):
			super_flash.clear()
	queue_redraw()

func offset() -> Vector2:
	return Vector2((1 if shake_frames % 2 == 0 else -1) * mini(shake_frames, 7), (1 if shake_frames % 3 == 0 else -1) * mini(shake_frames / 3, 3)) if shake_frames > 0 else Vector2.ZERO

func _draw() -> void:
	# --- World-space FX (zooms dynamically with camera) ---
	for dust in dusts:
		var prog := float(dust.age) / float(dust.life)
		var r: float = float(dust.r) * (0.75 + prog * 1.15)
		draw_circle(dust.pos, r, Color(0.76, 0.84, 0.90, 0.36 * (1.0 - prog)))
		draw_circle(dust.pos + Vector2(0, -r * 0.25), r * 0.55, Color(0.92, 0.95, 0.98, 0.25 * (1.0 - prog)))

	for g in glints:
		var gp: Vector2 = g.pos
		var gcol: Color = g.color
		var gprog := float(g.age) / float(g.life)
		var galpha := 1.0 - gprog
		var glen := (28.0 if g.heavy else 18.0) * (1.0 - gprog * 0.45)
		draw_arc(gp, (8.0 + 18.0 * gprog) * (1.3 if g.heavy else 1.0), 0.0, TAU, 16, Color(gcol, 0.78 * galpha), 2.4)
		draw_line(gp - Vector2(glen, 0), gp + Vector2(glen, 0), Color("ffffff", 0.94 * galpha), 2.8 if g.heavy else 2.0)
		draw_line(gp - Vector2(0, glen), gp + Vector2(0, glen), Color(gcol.lightened(0.45), 0.92 * galpha), 2.4 if g.heavy else 1.8)
		draw_circle(gp, (6.0 if g.heavy else 4.0) * galpha, Color("ffffff", 0.95 * galpha))

	for spark in sparks:
		var pos: Vector2 = spark.pos
		var age: int = spark.age
		var is_climax: bool = spark.get("climax", false) and not reduced
		var color := Color("86e7ff") if spark.block else (Color("fff0a0") if is_climax else Color("ffdd87"))
		var strong: bool = spark.heavy and not reduced
		var progress := float(age) / float(spark.life)
		color.a = 1.0 - progress
		var count := 20 if is_climax else (14 if strong else 8)
		for i in range(count):
			var angle := float(i) * TAU / float(count) + 0.23 * float(i % 3)
			var ray := Vector2.from_angle(angle)
			var side := ray.orthogonal()
			var start := pos + ray * (4.0 + float(age) * (3.4 if is_climax else 2.2 + float(i % 3)))
			var tip := start + ray * (44.0 if is_climax else (26.0 if strong else 14.0)) * (1.0 - progress * 0.55)
			var width := (5.4 if is_climax else (3.8 if strong else 2.0)) * (1.0 - progress)
			draw_colored_polygon(PackedVector2Array([start - side * width, tip, start + side * width, start - ray * 6.0]), color)
		if strong:
			draw_set_transform(pos, 0, Vector2(1.0, 0.62))
			draw_arc(Vector2.ZERO, 18.0 + 8.5 * float(age), 0, TAU, 26, Color(color, 0.82 * (1.0 - progress)), 3.5 if is_climax else 2.4)
			if is_climax:
				draw_arc(Vector2.ZERO, 30.0 + 13.0 * float(age), 0, TAU, 28, Color("ff9e58", 0.68 * (1.0 - progress)), 3.0)
			draw_set_transform(Vector2.ZERO)
		if age < 6:
			var core_r := (18.0 if is_climax else (11.0 if strong else 6.0)) - float(age) * 1.4
			if core_r > 1.0:
				draw_circle(pos, core_r, Color("fffbe8"))
			if strong and age < 4:
				var cross_len := (64.0 if is_climax else 36.0) * (1.0 - float(age) * 0.18)
				draw_line(pos - Vector2(cross_len, 0), pos + Vector2(cross_len, 0), Color("ffffff", 0.92), 3.6 if is_climax else 2.2)
				draw_line(pos - Vector2(0, cross_len), pos + Vector2(0, cross_len), Color("ffffff", 0.92), 3.6 if is_climax else 2.2)

	if not super_flash.is_empty():
		_draw_super_flash()

	if impact_flash > 0 and not reduced:
		var iprog := float(impact_flash) / 6.0
		var slash_len := 240.0 + (1.0 - iprog) * 120.0
		for ang_deg: float in [-28.0, 28.0, 0.0, 90.0]:
			var dir: Vector2 = Vector2.from_angle(deg_to_rad(ang_deg))
			draw_line(impact_pos - dir * slash_len, impact_pos + dir * slash_len, Color("fff8dc", 0.90 * iprog), 10.0 * iprog)
		draw_circle(impact_pos, 46.0 * iprog, Color("ffffff", 0.85 * iprog))

	# --- Screen-space FX (exact 960x540 viewport space, unaffected by camera zoom) ---
	var parent_node := get_parent() as Node2D
	var z := parent_node.scale.x if parent_node != null and parent_node.scale.x > 0.01 else 1.0
	var screen_off := -parent_node.position / z if parent_node != null else Vector2.ZERO
	draw_set_transform(screen_off, 0.0, Vector2(1.0 / z, 1.0 / z))

	if speed_lines > 0 and not reduced:
		_draw_speed_lines()

	if impact_flash >= 4 and not reduced:
		draw_rect(Rect2(0, 0, 960, 540), Color(1.0, 0.96, 0.84, 0.28))

	if not cutin.is_empty():
		_draw_cutin()

	if banner_frames > 0 and cutin.is_empty():
		var font: Font = ui_font if ui_font != null else ThemeDB.fallback_font
		var bsize := 20
		var b_align := HORIZONTAL_ALIGNMENT_RIGHT if banner_side == 1 else HORIZONTAL_ALIGNMENT_LEFT
		var bx := 640.0 if banner_side == 1 else 38.0
		var by := 130.0
		draw_string(font, Vector2(bx + 2, by + 2), banner, b_align, 284.0, bsize, Color(0, 0, 0, 0.85))
		draw_string(font, Vector2(bx, by), banner, b_align, 284.0, bsize, banner_color)

	draw_set_transform(Vector2.ZERO)

func _draw_super_flash() -> void:
	var pos: Vector2 = super_flash.pos
	var col: Color = super_flash.color
	var tier: int = int(super_flash.tier)
	var age: int = int(super_flash.age)
	var life: int = int(super_flash.life)
	var t := clampf(float(age) / maxf(1.0, float(life)), 0.0, 1.0)
	var alpha := clampf(1.0 - t * 0.92, 0.0, 1.0)
	# Contracting outer ring + exploding inner KOF plasma ring
	var outer_r := maxf(8.0, (135.0 if tier >= 2 else 98.0) * (1.0 - t * 0.85))
	var inner_r := 14.0 + (155.0 if tier >= 2 else 110.0) * t
	draw_arc(pos, outer_r, 0.0, TAU, 32, Color(col, 0.88 * alpha), 6.0 if tier >= 2 else 4.0)
	draw_arc(pos, inner_r, 0.0, TAU, 32, Color(col.lightened(0.55), 0.92 * alpha), 4.5 if tier >= 2 else 3.0)
	draw_arc(pos, inner_r * 0.65, 0.0, TAU, 24, Color("ffffff", 0.78 * alpha), 2.2)
	# Signature KOF/SF 4-point cross-star & diagonal sunburst
	var star_len := (168.0 if tier >= 2 else 118.0) * sin(minf(1.0, t * 2.2) * PI * 0.5) * (1.0 - t * 0.45)
	var diag_len := star_len * 0.58
	var w := (9.0 if tier >= 2 else 6.0) * alpha
	for dir: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var side: Vector2 = dir.orthogonal()
		draw_colored_polygon(PackedVector2Array([
			pos + side * w, pos + dir * star_len, pos - side * w, pos - dir * 12.0
		]), Color("ffffff", 0.94 * alpha))
	for ang_deg: float in [45.0, 135.0, 225.0, 315.0]:
		var d: Vector2 = Vector2.from_angle(deg_to_rad(ang_deg))
		draw_line(pos, pos + d * diag_len, Color(col.lightened(0.4), 0.85 * alpha), 3.4 * alpha)
	if age < 9:
		draw_circle(pos, (28.0 if tier >= 2 else 20.0) * (1.0 - float(age) / 10.0), Color("ffffff", 0.96))

func _draw_speed_lines() -> void:
	var alpha := clampf(float(speed_lines) / 14.0, 0.0, 0.65)
	var center := Vector2(480.0, 270.0)
	for i in range(28):
		var ang := float(i) * TAU / 28.0 + float(speed_lines % 3) * 0.035
		var dir := Vector2.from_angle(ang)
		var r_in := 305.0 + float((i * 31 + speed_lines * 17) % 85)
		var r_out := 590.0
		var col := speed_col.lightened(0.35) if i % 2 == 0 else Color("ffffff")
		draw_line(center + dir * r_in, center + dir * r_out, Color(col, alpha * (0.65 if i % 2 == 0 else 0.45)), 2.8 if i % 3 == 0 else 1.6)

func _draw_cutin() -> void:
	# Sleek outer-corner badge under the caster's HP bar (never covers the center combat stage!)
	var age: int = int(cutin.age)
	var life: int = int(cutin.life)
	var tier: int = int(cutin.tier)
	var side: int = int(cutin.side)
	var col: Color = cutin.color
	var enter := clampf(float(age) / 4.0, 0.0, 1.0)
	var exit := clampf(float(life - age) / 6.0, 0.0, 1.0)
	var alpha := minf(enter, exit)
	var card_w := 286.0
	var card_h := 62.0
	var slide := (1.0 - enter) * 64.0 + (1.0 - exit) * 32.0
	var x0 := (33.0 - slide) if side == 0 else (927.0 - card_w + slide)
	var y0 := 80.0
	var rect := Rect2(x0, y0, card_w, card_h)
	draw_rect(rect, Color(0.03, 0.06, 0.12, 0.74 * alpha), true)
	draw_rect(rect, Color(col, 0.92 * alpha), false, 2.2)
	draw_line(Vector2(x0, y0 + 2.0), Vector2(x0 + card_w, y0 + 2.0), Color(col.lightened(0.45), 0.75 * alpha), 2.0)
	var tex: Texture2D = cutin.tex
	if tex != null:
		var psize := 54.0
		var px := (x0 + 5.0) if side == 0 else (x0 + card_w - psize - 5.0)
		var py := y0 + 4.0
		draw_texture_rect_region(tex, Rect2(Vector2(px, py), Vector2(psize, psize)), cutin.region, Color(1, 1, 1, alpha))
	var font: Font = ui_font if ui_font != null else ThemeDB.fallback_font
	var full_title := String(cutin.title)
	var tag := "★★ 满能奥义" if tier >= 2 else "★ 超必杀"
	var short_title := full_title
	if " · " in full_title:
		tag = full_title.get_slice(" · ", 0)
		short_title = full_title.get_slice(" · ", 1)
	var tx := (x0 + 66.0) if side == 0 else (x0 + 10.0)
	var tw := card_w - 74.0
	var t_align := HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	draw_string(font, Vector2(tx, y0 + 22.0), tag, t_align, tw, 12, Color(col.lightened(0.35), 0.95 * alpha))
	draw_string(font, Vector2(tx + 1.5, y0 + 48.5), short_title, t_align, tw, 18, Color(0, 0, 0, 0.85 * alpha))
	draw_string(font, Vector2(tx, y0 + 47.0), short_title, t_align, tw, 18, Color("fff8e8", alpha))
