extends Node2D
# Presentation-only: banners, super cut-ins, flashes and camera shake.
# Sprite effects (sparks, dust, auras) live in ui/fight_view.gd.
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
var shake_phase := 0.0
var banner_font: Font

func set_font(font: Font, display: Font = null) -> void:
	ui_font = font
	banner_font = display if display != null else font

func reset() -> void:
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
		var climax_hit: bool = type == "hit" and (move_name in ["super", "climax"] or dmg >= 110)
		var heavy: bool = type == "hit" and (dmg >= 60 or climax_hit)
		shake_frames = maxi(shake_frames, 15 if climax_hit else (10 if heavy else (5 if type == "hit" else 3)))
		var ev_target: int = clampi(int(event.get("target", 0)), 0, 1)
		if event.get("counter", false):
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
		shake_frames = maxi(shake_frames, 8)
	elif type == "wave_clash":
		show_banner("WAVE CLASH!", Color("9cf2ff"), 0, 42)
	elif type == "wave_erase":
		show_banner("DARK BARRIER!", Color("d882ff"), clampi(int(event.get("target", 0)), 0, 1), 40)
	elif type == "mirror_counter":
		trigger_impact_flash(location, 5)
		show_banner("MIRROR COUNTER!", Color("a8e8ff"), clampi(int(event.get("attacker", 0)), 0, 1), 46)
	elif type == "boss_phase2":
		trigger_super_flash(location, Color("ff4422"), 2)
		show_banner("烬王觉醒 · PHASE 2!", Color("ff6c3c"), clampi(int(event.get("target", 1)), 0, 1), 68)
	elif type == "armor_absorb":
		show_banner("SUPER ARMOR!", Color("ff9e48"), clampi(int(event.get("target", 1)), 0, 1), 34)
	elif type in ["throw_tech", "recovery"]:
		banner = {"throw_tech": "THROW BREAK", "recovery": "QUICK RISE"}[type]
		banner_color = Color("ffd78a")
		banner_side = clampi(int(event.get("target", 0)), 0, 1)
		banner_frames = 42

var overlay: CanvasItem

func tick() -> void:
	if overlay != null:
		overlay.queue_redraw()
	shake_frames = maxi(0, shake_frames - 1)
	shake_phase += 1.0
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

# Smooth decaying shake: amplitude falls with the remaining shake frames.
func offset() -> Vector2:
	if shake_frames <= 0:
		return Vector2.ZERO
	var amp := pow(minf(float(shake_frames), 16.0) / 16.0, 1.5) * 8.0
	return Vector2(sin(shake_phase * 2.7) * amp, cos(shake_phase * 3.3) * amp * 0.55)

func _draw() -> void:
	if not super_flash.is_empty():
		_draw_super_flash()

	if impact_flash > 0 and not reduced:
		var iprog := float(impact_flash) / 6.0
		var slash_len := 240.0 + (1.0 - iprog) * 120.0
		for ang_deg: float in [-28.0, 28.0, 0.0, 90.0]:
			var dir: Vector2 = Vector2.from_angle(deg_to_rad(ang_deg))
			draw_line(impact_pos - dir * slash_len, impact_pos + dir * slash_len, Color("fff8dc", 0.90 * iprog), 10.0 * iprog)
		draw_circle(impact_pos, 46.0 * iprog, Color("ffffff", 0.85 * iprog))


# Screen-space layer (drawn on the HUD canvas layer, above post-processing).
func draw_overlay(canvas: CanvasItem) -> void:
	if not visible:
		return

	if speed_lines > 0 and not reduced:
		_draw_speed_lines(canvas)

	if impact_flash >= 4 and not reduced:
		canvas.draw_rect(Rect2(0, 0, 960, 540), Color(1.0, 0.96, 0.84, 0.28))

	if not cutin.is_empty():
		_draw_cutin(canvas)

	if banner_frames > 0 and cutin.is_empty():
		var font: Font = banner_font if banner_font != null else ThemeDB.fallback_font
		var bsize := 30
		var b_align := HORIZONTAL_ALIGNMENT_RIGHT if banner_side == 1 else HORIZONTAL_ALIGNMENT_LEFT
		var bx := 640.0 if banner_side == 1 else 38.0
		var by := 130.0
		canvas.draw_string(font, Vector2(bx + 2, by + 2), banner, b_align, 284.0, bsize, Color(0, 0, 0, 0.85))
		canvas.draw_string(font, Vector2(bx, by), banner, b_align, 284.0, bsize, banner_color)



func _draw_super_flash() -> void:
	var pos: Vector2 = super_flash.pos
	var col: Color = super_flash.color
	var tier: int = int(super_flash.tier)
	var age: int = int(super_flash.age)
	var life: int = int(super_flash.life)
	var t := clampf(float(age) / maxf(1.0, float(life)), 0.0, 1.0)
	var alpha := clampf(1.0 - t * 0.92, 0.0, 1.0)
	var outer_r := maxf(8.0, (135.0 if tier >= 2 else 98.0) * (1.0 - t * 0.85))
	var inner_r := 14.0 + (155.0 if tier >= 2 else 110.0) * t
	draw_arc(pos, outer_r, 0.0, TAU, 32, Color(col, 0.88 * alpha), 6.0 if tier >= 2 else 4.0)
	draw_arc(pos, inner_r, 0.0, TAU, 32, Color(col.lightened(0.55), 0.92 * alpha), 4.5 if tier >= 2 else 3.0)
	draw_arc(pos, inner_r * 0.65, 0.0, TAU, 24, Color("ffffff", 0.78 * alpha), 2.2)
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

func _draw_speed_lines(canvas: CanvasItem) -> void:
	var alpha := clampf(float(speed_lines) / 14.0, 0.0, 0.65)
	var center := Vector2(480.0, 270.0)
	for i in range(28):
		var ang := float(i) * TAU / 28.0 + float(speed_lines % 3) * 0.035
		var dir := Vector2.from_angle(ang)
		var r_in := 305.0 + float((i * 31 + speed_lines * 17) % 85)
		var r_out := 590.0
		var col := speed_col.lightened(0.35) if i % 2 == 0 else Color("ffffff")
		canvas.draw_line(center + dir * r_in, center + dir * r_out, Color(col, alpha * (0.65 if i % 2 == 0 else 0.45)), 2.8 if i % 3 == 0 else 1.6)

func _draw_cutin(canvas: CanvasItem) -> void:
	# Diagonal full-width banner across the upper-middle screen; slides in from the caster's side.
	var age: int = int(cutin.age)
	var life: int = int(cutin.life)
	var tier: int = int(cutin.tier)
	var side: int = int(cutin.side)
	var col: Color = cutin.color
	var enter := clampf(float(age) / 5.0, 0.0, 1.0)
	var exit := clampf(float(life - age) / 6.0, 0.0, 1.0)
	var alpha := minf(enter, exit)
	var dir := 1.0 if side == 0 else -1.0
	var slide := (1.0 - enter) * 520.0 * -dir + (1.0 - exit) * 260.0 * dir
	var y := 168.0
	var h := 104.0 if tier >= 2 else 88.0
	var skew := 48.0 * dir
	var band := PackedVector2Array([
		Vector2(-60 + slide, y + skew * 0.5), Vector2(1020 + slide, y - skew * 0.5),
		Vector2(1020 + slide, y + h - skew * 0.5), Vector2(-60 + slide, y + h + skew * 0.5),
	])
	canvas.draw_colored_polygon(band, Color(0.02, 0.04, 0.08, 0.86 * alpha))
	var stripe := PackedVector2Array([band[0], band[1], band[1] + Vector2(0, 5), band[0] + Vector2(0, 5)])
	canvas.draw_colored_polygon(stripe, Color(col, 0.95 * alpha))
	var lower := PackedVector2Array([band[3] - Vector2(0, 4), band[2] - Vector2(0, 4), band[2], band[3]])
	canvas.draw_colored_polygon(lower, Color(col.lightened(0.4), 0.85 * alpha))
	for k in range(6):
		var lx := fmod(float(age * 38 + k * 173), 1200.0) - 120.0
		if dir < 0:
			lx = 960.0 - lx
		canvas.draw_line(Vector2(lx + slide, y + 18 + k * 13), Vector2(lx + slide + 90.0 * dir, y + 18 + k * 13), Color(col, 0.25 * alpha), 2.0)
	var tex: Texture2D = cutin.tex
	var px := 70.0 if side == 0 else 960.0 - 70.0 - 150.0
	if tex != null:
		var ps := h + 18.0
		canvas.draw_texture_rect_region(tex, Rect2(Vector2(px + slide + (150.0 - ps) * 0.5, y - 12.0), Vector2(ps, ps)), cutin.region, Color(1, 1, 1, alpha))
	var font: Font = banner_font if banner_font != null else ThemeDB.fallback_font
	var full_title := String(cutin.title)
	var tag := "★★ 满能奥义" if tier >= 2 else "★ 超必杀"
	var short_title := full_title
	if " · " in full_title:
		tag = full_title.get_slice(" · ", 0)
		short_title = full_title.get_slice(" · ", 1)
	var tx := (px + 170.0 if side == 0 else 70.0) + slide
	var tw := 960.0 - 300.0
	var align := HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	canvas.draw_string(font, Vector2(tx, y + 32.0), tag, align, tw, 20, Color(col.lightened(0.4), alpha))
	var size_px := 48 if tier >= 2 else 40
	canvas.draw_string(font, Vector2(tx + 3.0, y + h - 14.0), short_title, align, tw, size_px, Color(0, 0, 0, 0.8 * alpha))
	canvas.draw_string(font, Vector2(tx, y + h - 17.0), short_title, align, tw, size_px, Color("fff6e4", alpha))
