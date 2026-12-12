extends Control
## Fight HUD: slanted health bars with a delayed damage trail, portraits,
## timer plate, round pips, three-stock meter and combo counter.
## Presentation only; reads host state and never writes combat state.

const TRAIL_HOLD := 28
const TRAIL_RATE := 0.012
const COMBO_LINGER := 54
const LOW_HP := 0.25
const INK := Color("0a1119")
const PANEL := Color("0d1822e8")
const GOLD := Color("ffe17d")
const WHITE := Color("f6f1e8")
const MUTED := Color("9fb3b8")
const TRAIL := Color("ff6a5a")

var host
var display_font: Font
var number_font: Font
var trail := [1.0, 1.0]
var trail_hold := [0, 0]
var last_ratio := [1.0, 1.0]
var combo_value := [0, 0]
var combo_damage := [0, 0]
var combo_linger := [0, 0]
var combo_pop := [0, 0]
var combo_start_hp := [0, 0]

func setup(game_host, display: Font, number: Font) -> void:
	host = game_host
	display_font = display
	number_font = number
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(960, 540)

func reset() -> void:
	trail = [1.0, 1.0]
	trail_hold = [0, 0]
	last_ratio = [1.0, 1.0]
	combo_value = [0, 0]
	combo_damage = [0, 0]
	combo_linger = [0, 0]
	combo_pop = [0, 0]
	combo_start_hp = [0, 0]

func showing() -> bool:
	return host.screen in ["fight", "tutorial"] and not host.show_moves and not host.remapping

func ratio(index: int) -> float:
	var f: Dictionary = host.game.state.fighters[index]
	return clampf(float(f.hp) / maxf(1.0, float(f.get("max_hp", host.game.data[index].health))), 0.0, 1.0)

# Advance presentation timers by one tick.
func tick() -> void:
	queue_redraw()
	if not showing():
		return
	var fighters: Array = host.game.state.fighters
	for i in range(2):
		var r := ratio(i)
		if r < float(last_ratio[i]) - 0.0001:
			trail_hold[i] = TRAIL_HOLD
		last_ratio[i] = r
		if r > float(trail[i]):
			trail[i] = r
		elif int(trail_hold[i]) > 0:
			trail_hold[i] = int(trail_hold[i]) - 1
		else:
			trail[i] = move_toward(float(trail[i]), r, TRAIL_RATE)
		var f: Dictionary = fighters[i]
		var foe: Dictionary = fighters[1 - i]
		var combo: int = int(f.combo)
		if combo <= 0:
			combo_start_hp[i] = int(foe.hp)
		if combo >= 2:
			if combo != int(combo_value[i]):
				combo_pop[i] = 8
			combo_value[i] = combo
			combo_damage[i] = maxi(0, int(combo_start_hp[i]) - int(foe.hp))
			combo_linger[i] = COMBO_LINGER
		elif int(combo_linger[i]) > 0:
			combo_linger[i] = int(combo_linger[i]) - 1
		combo_pop[i] = maxi(0, int(combo_pop[i]) - 1)

func _draw() -> void:
	if host == null or not showing():
		return
	_timer_plate()
	for i in range(2):
		_health(i)
		_meter(i)
		_combo(i)

# --------------------------------------------------------------- helpers
func _slant(x0: float, x1: float, y: float, h: float, lean: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0 + lean, y), Vector2(x1 + lean, y), Vector2(x1, y + h), Vector2(x0, y + h)])

func _text(font: Font, pos: Vector2, value: String, size_px: int, colour: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, shadow := true) -> void:
	if shadow:
		draw_string(font, pos + Vector2(2, 2), value, align, width, size_px, Color(0, 0, 0, 0.7 * colour.a))
	draw_string(font, pos, value, align, width, size_px, colour)

func _timer_plate() -> void:
	var game = host.game
	var plate := PackedVector2Array([Vector2(436, 12), Vector2(524, 12), Vector2(536, 40), Vector2(524, 68), Vector2(436, 68), Vector2(424, 40)])
	draw_colored_polygon(plate, PANEL)
	draw_polyline(plate + PackedVector2Array([plate[0]]), Color("3a5260"), 2.0)
	var label := "∞" if game.state.training else "%02d" % ceili(float(game.state.time) / 60.0)
	var low: bool = not game.state.training and int(game.state.time) <= 600 and not game.state.over
	var colour := Color("ff7a5c") if low and (host.gui_ticks / 15) % 2 == 0 else WHITE
	_text(number_font, Vector2(436, 62), label, 50, colour, HORIZONTAL_ALIGNMENT_CENTER, 88.0)
	if host.flow != null:
		var wins: Array = host.round_wins()
		for i in range(2):
			for k in range(2):
				var cx := 410.0 - k * 16.0 if i == 0 else 550.0 + k * 16.0
				var pip := PackedVector2Array([Vector2(cx, 54), Vector2(cx + 6, 60), Vector2(cx, 66), Vector2(cx - 6, 60)])
				draw_colored_polygon(pip, GOLD if int(wins[i]) > k else Color("1d2a33"))
				draw_polyline(pip + PackedVector2Array([pip[0]]), Color("ffe9a8") if int(wins[i]) > k else Color("43586a"), 1.5)

func _health(i: int) -> void:
	var game = host.game
	var f: Dictionary = game.state.fighters[i]
	var id: String = String(f.id)
	var accent: Color = host.art.accent(id)
	var right := i == 1
	var x0 := 74.0 if not right else 538.0
	var x1 := 422.0 if not right else 886.0
	var y := 22.0
	var h := 22.0
	var lean := 10.0 if not right else -10.0
	draw_colored_polygon(_slant(x0 - 4, x1 + 4, y - 4, h + 8, lean), INK)
	draw_colored_polygon(_slant(x0, x1, y, h, lean), Color("1b2730"))
	var r := ratio(i)
	var tr: float = trail[i]
	var span := x1 - x0
	if tr > r:
		var t0 := x1 - span * tr if right else x0 + span * r
		var t1 := x1 - span * r if right else x0 + span * tr
		draw_colored_polygon(_slant(t0, t1, y, h, lean), TRAIL)
	if r > 0.0:
		var f0 := x1 - span * r if right else x0
		var f1 := x1 if right else x0 + span * r
		var fill := accent
		if r <= LOW_HP and (host.gui_ticks / 8) % 2 == 0:
			fill = accent.lerp(Color("ff4a3a"), 0.6)
		draw_colored_polygon(_slant(f0, f1, y, h, lean), fill)
		draw_colored_polygon(_slant(f0, f1, y, h * 0.38, lean), Color(1, 1, 1, 0.22))
	draw_polyline(_slant(x0, x1, y, h, lean) + PackedVector2Array([_slant(x0, x1, y, h, lean)[0]]), Color(accent, 0.8), 1.6)
	# Portrait frame at the outer end.
	var pr := Rect2(8, 10, 60, 60) if not right else Rect2(892, 10, 60, 60)
	var frame := PackedVector2Array([pr.position + Vector2(6, 0), Vector2(pr.end.x, pr.position.y), pr.end - Vector2(6, 0), Vector2(pr.position.x, pr.end.y)])
	draw_colored_polygon(frame, Color("142230"))
	host.art.draw_portrait(self, host.art.portrait_index(id), pr.position + Vector2(2, 2), 56.0)
	draw_polyline(frame + PackedVector2Array([frame[0]]), Color("ff5c38") if id == host.BOSS_ID else accent, 2.0)
	var name_pos := Vector2(x0 + 4, y + h + 26) if not right else Vector2(x1 - 304, y + h + 26)
	var align := HORIZONTAL_ALIGNMENT_LEFT if not right else HORIZONTAL_ALIGNMENT_RIGHT
	_text(number_font, name_pos, String(game.data[i].name), 28, WHITE, align, 300.0)
	var style_pos := name_pos + Vector2(0, 18)
	_text(display_font, style_pos, String(game.data[i].style), 14, Color(accent, 0.95), align, 300.0)

func _meter(i: int) -> void:
	var game = host.game
	var f: Dictionary = game.state.fighters[i]
	var accent: Color = host.art.accent(String(f.id))
	var right := i == 1
	var meter: int = int(f.meter)
	var stocks := meter / 1000
	var y := 500.0
	var bx := 22.0 if not right else 888.0
	var badge := PackedVector2Array([Vector2(bx + 8, y - 6), Vector2(bx + 50, y - 6), Vector2(bx + 42, y + 30), Vector2(bx, y + 30)])
	draw_colored_polygon(badge, INK)
	var glow: bool = stocks >= 3 or (stocks >= 2 and (host.gui_ticks / 10) % 2 == 0)
	draw_polyline(badge + PackedVector2Array([badge[0]]), GOLD if glow else Color(accent, 0.8), 2.0)
	_text(number_font, Vector2(bx, y + 26), "MAX" if stocks >= 3 else str(stocks), 30 if stocks < 3 else 24, GOLD if stocks >= 2 else WHITE, HORIZONTAL_ALIGNMENT_CENTER, 50.0)
	for c in range(3):
		var slot := c if not right else 2 - c
		var sx := 80.0 + slot * 118.0 if not right else 532.0 + slot * 118.0
		var cell := _slant(sx, sx + 110.0, y + 4, 16.0, 6.0 if not right else -6.0)
		draw_colored_polygon(cell, Color("15222b"))
		var fill := clampf(float(meter - c * 1000) / 1000.0, 0.0, 1.0)
		if fill > 0.0:
			var c0 := sx + 110.0 * (1.0 - fill) if right else sx
			var c1 := sx + 110.0 if right else sx + 110.0 * fill
			draw_colored_polygon(_slant(c0, c1, y + 4, 16.0, 6.0 if not right else -6.0), GOLD if fill >= 1.0 else accent.lightened(0.15 * c))
		draw_polyline(cell + PackedVector2Array([cell[0]]), Color("3b5161"), 1.2)
	var hint := ""
	var hint_col := MUTED
	if bool(game.data[i].get("is_boss", false)) and int(f.get("phase", 1)) >= 2:
		hint = "烬王二阶段 · 霸体觉醒"
		hint_col = Color("ff6a38")
	elif stocks >= 2:
		hint = "★★ 满能奥义就绪"
		hint_col = GOLD
	elif stocks == 1:
		hint = "★ 超必杀就绪"
		hint_col = Color("7ce2de")
	if not hint.is_empty():
		var hx := 82.0 if not right else 532.0
		_text(display_font, Vector2(hx, y - 8), hint, 16, hint_col, HORIZONTAL_ALIGNMENT_LEFT if not right else HORIZONTAL_ALIGNMENT_RIGHT, 346.0)

func _combo(i: int) -> void:
	if int(combo_linger[i]) <= 0 or int(combo_value[i]) < 2:
		return
	var right := i == 1
	var alpha := clampf(float(combo_linger[i]) / 14.0, 0.0, 1.0)
	var pop := 1.0 + float(combo_pop[i]) * 0.04
	var accent: Color = host.art.accent(String(host.game.state.fighters[i].id))
	var x := 36.0 if not right else 924.0
	var align := HORIZONTAL_ALIGNMENT_LEFT if not right else HORIZONTAL_ALIGNMENT_RIGHT
	var origin := Vector2(x if not right else x - 260.0, 168.0)
	draw_set_transform(origin + Vector2(0 if not right else 260.0, 0), 0.0, Vector2(pop, pop))
	var local := Vector2(0 if not right else -260.0, 0)
	_text(number_font, local, str(combo_value[i]), 72, Color(GOLD, alpha), align, 260.0)
	draw_set_transform(Vector2.ZERO)
	_text(number_font, origin + Vector2(0, 26), "HITS", 26, Color(accent.lightened(0.3), alpha), align, 260.0)
	_text(display_font, origin + Vector2(0, 50), "%d 伤害" % int(combo_damage[i]), 17, Color(WHITE, alpha), align, 260.0)
