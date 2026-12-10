extends Control

const WHITE := Color("f3eee6")
const MUTED := Color("b4c6ca")
const AMBER := Color("ffb36f")
const GOLD := Color("ffe17d")
const CYAN := Color("7ce2de")
const INK := Color("0b141d")
const MODES := ["新手教学", "单人街机", "本地双人", "自由训练"]
const DETAILS := ["从四键入门到一回合考核", "五战连闯 + 第六战最终Boss", "二十名斗士同屏对战", "专属连招、帧数与伤害面板"]
const ROLE_LABELS := {
	"BALANCED": "均衡",
	"RUSHDOWN": "突进",
	"GRAPPLER": "投技",
	"ZONER": "牵制",
	"COUNTER": "反击",
	"HYBRID": "全能",
	"BOSS": "最终Boss",
}
var host
var layout_key := ""
var status: Label
var timer: Label
var fighters: Array[Dictionary] = []
var tutorial_title: Label
var tutorial_hint: Label
var notice: Label
var tutorial_keys: Array[Label] = []
var technique: Label
var lab_panel: Panel
var lab_header: Label
var lab_label: Label
var lab_input_label: Label
var round_hint: Label
var preview_started_at := 0

func setup(game_host) -> void:
	host = game_host
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["PingFang SC", "Microsoft YaHei", "Noto Sans CJK SC", "Arial"])
	font.allow_system_fallback = true
	theme = Theme.new()
	theme.default_font = font

func refresh() -> void:
	var key := "%s/%d/%d/%d/%d/%d/%s/%s/%s/%s/%s/%s/%s/%s/%s/%d/%s/%d/%d/%s/%s/%s/%d/%d/%s/%s" % [
		host.screen, host.menu_choice, host.selection, host.opponent_selection, host.selecting_player,
		host.difficulty, host.paused, host.show_moves, host.show_bio, host.remapping, host.game.state.over, host.remap_index, host.dummy_mode,
		host.game.state.fighters[0].id, host.game.state.fighters[1].id,
		host.arcade_stage, host.arcade_cleared, host.session_wins[0], host.session_wins[1],
		host.chaos_mode, host.boss_unlocked, host.secret_unlocked, host.skin_mode[0], host.skin_mode[1],
		host.is_challenger_match, String(host.game.state.get("mutator", "none")),
	]
	if key != layout_key:
		layout_key = key
		_rebuild()
	if is_instance_valid(notice):
		notice.text = host.notice if host.gui_ticks < host.notice_until else ""
	if host.screen == "select" and is_instance_valid(technique):
		var selection: int = host.opponent_selection if host.selecting_player == 1 else host.selection
		var data: Dictionary = host.roster_data[clampi(selection, 0, host.roster_data.size() - 1)]
		var move: String = host.art.preview_move(host.gui_ticks - preview_started_at)
		if move.is_empty():
			technique.text = data.style + "的起手式"
		elif move == "climax":
			technique.text = "★★ 奥义 · " + String(data.moves.climax.name)
		elif move == "combo_ender":
			technique.text = "专属连招终结 · " + String(data.moves.combo_ender.name)
		else:
			technique.text = String(data.moves[move].name)
	var in_super: bool = host._super_tier_in_progress() > 0 or host.super_freeze > 0
	if is_instance_valid(lab_panel):
		lab_panel.visible = not in_super
	if is_instance_valid(lab_header):
		lab_header.visible = not in_super
	if is_instance_valid(lab_label):
		lab_label.visible = not in_super
		var info: Dictionary = host.lab_info
		if String(info.move).is_empty():
			var d0: Dictionary = host.game.data[0]
			lab_label.text = "专属连招：%s (%s)  ·  Y 招牌投 · H 远程 · T 挑衅 · ←← 后撤" % [String(d0.get("combo_hint", "")), String(d0.moves.combo_ender.name)]
		else:
			lab_label.text = "%s  |  %s  |  单次 %d  ·  连段 %d" % [info.move, info.frames, int(info.damage), int(info.combo_damage)]
	if is_instance_valid(lab_input_label):
		lab_input_label.visible = not in_super
		lab_input_label.text = "输入：" + "  ".join(host.lab_inputs) if not host.lab_inputs.is_empty() else ""
	if is_instance_valid(round_hint):
		round_hint.visible = not in_super and int(host.game.state.tick) < 240 and not host.game.state.over and not host.paused
	if is_instance_valid(timer):
		timer.text = "∞" if host.game.state.training else "%02d" % ceili(float(host.game.state.time) / 60.0)
		if host.screen == "tutorial":
			var content: Array = host.tutorial.prompt(host.controls, host.game.state.fighters[0].facing)
			tutorial_title.text = content[0]
			tutorial_hint.text = content[1] if host.tutorial.feedback.is_empty() else host.tutorial.feedback
			status.text = "训练结束" if host.tutorial.done() else "%02d / %02d    %s" % [
				host.tutorial.lesson + 1, host.tutorial.TITLES.size(), host.tutorial.TITLES[host.tutorial.lesson]]
			_update_tutorial_keys()
		for index in range(2):
			var fighter: Dictionary = host.game.state.fighters[index]
			var slot: Dictionary = fighters[index]
			var max_hp: float = maxf(1.0, float(fighter.get("max_hp", host.game.data[index].health)))
			slot.health.value = float(fighter.hp) / max_hp
			var meter: int = int(fighter.meter)
			var stocks: int = meter / 1000
			var cells: Array = slot.cells
			for c in range(3):
				cells[c].value = clampf(float(meter - c * 1000) / 1000.0, 0.0, 1.0)
			slot.stock.text = "MAX" if stocks >= 3 else str(stocks)
			slot.stock.add_theme_color_override("font_color", GOLD if stocks >= 2 else (AMBER if stocks == 1 else MUTED))
			if int(fighter.get("chili_timer", 0)) > 0:
				slot.energy_hint.text = "🌶 魔鬼辣椒狂暴 (+40%伤 +25%速)"
				slot.energy_hint.add_theme_color_override("font_color", Color("ff6438"))
			elif bool(host.game.data[index].get("is_boss", false)) and int(fighter.get("phase", 1)) >= 2:
				slot.energy_hint.text = "🔥 烬王二阶段 · 霸体觉醒 (+10%伤)"
				slot.energy_hint.add_theme_color_override("font_color", Color("ff6a38"))
			elif int(fighter.burst) > 0:
				slot.energy_hint.text = "⚡ 爆气强化中 (+20%)"
				slot.energy_hint.add_theme_color_override("font_color", GOLD)
			elif stocks >= 2:
				slot.energy_hint.text = "★★ I+K 满能奥义就绪！"
				slot.energy_hint.add_theme_color_override("font_color", GOLD if (host.gui_ticks / 12) % 2 == 0 else CYAN)
			elif stocks == 1:
				slot.energy_hint.text = "★ I+K 超必杀 · J+I 爆气"
				slot.energy_hint.add_theme_color_override("font_color", CYAN)
			else:
				slot.energy_hint.text = "能量 %d%%" % (meter / 10)
				slot.energy_hint.add_theme_color_override("font_color", MUTED)
			slot.combo.text = "%d 连击!" % fighter.combo if fighter.combo > 1 else ""
	queue_redraw()

func _style(color: Color, border: Color = Color.TRANSPARENT, radius: int = 9, border_width: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(border_width if border.a > 0.0 else 0)
	style.set_corner_radius_all(radius)
	return style

func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size
	add_child(control)

func _panel(rect: Rect2, color: Color, border: Color = Color.TRANSPARENT, radius: int = 9, border_width: int = 1) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _style(color, border, radius, border_width))
	_place(panel, rect)
	return panel

func _label(value: String, rect: Rect2, font_size: int, color: Color = WHITE, align: int = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP if wrap else VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		label.clip_text = true
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	_place(label, rect)
	return label

func _button(value: String, rect: Rect2, focused: bool, callback: Callable, accent: Color = AMBER, radius: int = 9) -> void:
	var button := Button.new()
	button.text = value
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", WHITE)
	button.add_theme_stylebox_override("normal", _style(Color("243541") if focused else Color("121f29d9"), accent if focused else Color("283b47"), radius, 2 if focused else 1))
	button.add_theme_stylebox_override("hover", _style(Color("314654"), accent, radius, 2))
	button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, accent, radius, 2))
	button.pressed.connect(callback)
	_place(button, rect)
	if focused:
		button.grab_focus()

func _bar(rect: Rect2, tint: Color, reverse: bool = false, radius: int = 3) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if reverse:
		bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	bar.add_theme_stylebox_override("background", _style(Color("1c2933"), Color("324856"), radius, 1))
	bar.add_theme_stylebox_override("fill", _style(tint, Color.TRANSPARENT, radius, 0))
	_place(bar, rect)
	return bar

func _rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	fighters.clear()
	tutorial_keys.clear()
	technique = null
	timer = null
	lab_panel = null
	lab_header = null
	lab_label = null
	lab_input_label = null
	round_hint = null
	match host.screen:
		"menu": _menu()
		"select": _select()
		_: _fight()
	if host.show_moves:
		_moves()
	elif host.show_bio and host.screen == "select":
		_bio_overlay()
	elif host.remapping:
		_panel(Rect2(237, 155, 486, 214), INK, AMBER)
		_label("修改 %dP 键位 (%d / %d)" % [host.remap_player + 1, host.remap_index + 1, host.controls.DISPLAY_ORDER.size()], Rect2(265, 180, 420, 38), 26)
		var slot: int = host.controls.DISPLAY_ORDER[host.remap_index]
		_label("按下新键  ·  %s" % host.controls.LABELS[slot], Rect2(265, 236, 420, 38), 20, GOLD)
		_label("Esc 取消", Rect2(265, 294, 420, 24), 15, MUTED)
	notice = _label("", Rect2(94, 444, 772, 28), 15, AMBER, HORIZONTAL_ALIGNMENT_CENTER)

func _menu() -> void:
	_panel(Rect2(31, 35, 438, 467), Color("0b141de9"), Color("3c4d57"))
	_label("灰烬擂台", Rect2(63, 60, 374, 62), 49)
	_label("EMBER CIRCUIT  /  二十名斗士 · 最终Boss · 彩蛋乱斗", Rect2(67, 122, 384, 30), 14, AMBER)
	for index in range(MODES.size()):
		var y := 172 + 64 * index
		_button(MODES[index], Rect2(65, y, 139, 48), host.menu_choice == index, host.choose_mode.bind(index))
		_label(DETAILS[index], Rect2(216, y, 236, 48), 14, MUTED)
	var chaos_tag: String = "趣味乱斗：开" if host.chaos_mode else "纯竞技：关"
	_label("F12 切换规则 [%s]    F10 减弱特效" % chaos_tag, Rect2(67, 434, 374, 24), 13, GOLD if host.chaos_mode else CYAN)
	_label("%s / %s 或 ↑ ↓ 选择    Enter 确认" % [
		host.controls.key_label(0, 2), host.controls.key_label(0, 3)], Rect2(67, 462, 370, 26), 14, MUTED)

func _short_tag(data: Dictionary) -> String:
	var style_text: String = String(data.get("style", ""))
	if "·" in style_text:
		return style_text.get_slice("·", 1).strip_edges()
	return String(data.get("weapon", ""))

func _select() -> void:
	var selection: int = host.opponent_selection if host.selecting_player == 1 else host.selection
	var data: Dictionary = host.roster_data[clampi(selection, 0, host.roster_data.size() - 1)]
	var accent: Color = host.art.accent(data.id)
	var role_cn: String = ROLE_LABELS.get(String(data.get("role", "BALANCED")), "均衡")
	var heading := "选择训练木桩" if host.mode == 2 and host.selecting_player == 1 else "选择 %dP 斗士" % (host.selecting_player + 1)
	_label(heading, Rect2(32, 8, 340, 34), 26)
	var badge := "%02d / %02d   [%s]" % [selection + 1, host.selectable_count(), role_cn]
	if host.selecting_player == 1:
		badge = "1P 已选：%s    ·    %s" % [host.fighter_id_at(host.selection).to_upper(), badge]
	if host.secret_unlocked or host.boss_unlocked:
		badge += "  ·  配色:" + host.SKIN_LABELS[host.skin_mode[host.selecting_player]]
	_label(badge, Rect2(360, 10, 568, 30), 15, CYAN if host.selecting_player == 1 else MUTED, HORIZONTAL_ALIGNMENT_RIGHT)

	_panel(Rect2(32, 46, 448, 250), Color("0b141de0"), Color("314753"))
	_label(data.name, Rect2(52, 50, 240, 36), 30)
	_label(String(data.get("country", "")) + " · " + role_cn, Rect2(246, 56, 214, 24), 13, accent, HORIZONTAL_ALIGNMENT_RIGHT)
	_label("「%s」" % String(data.get("tagline", data.style)), Rect2(52, 88, 410, 24), 13, GOLD)
	_label(data.style + "  |  生命 %d  移速 %.2f" % [data.health, float(data.speed) / 100.0], Rect2(52, 114, 410, 22), 13, accent)
	_label("擅长  " + data.strength, Rect2(52, 138, 410, 22), 13)
	_label("弱点  " + data.weakness, Rect2(52, 160, 410, 22), 13, MUTED)
	_label("Y 招牌投：%s  |  H 远程：%s" % [String(data.moves.sig_throw.name), String(data.moves.ranged.name)], Rect2(52, 184, 410, 22), 12, Color("ff9df2"))
	_label("↓↙←+拳 第三必杀：%s  |  T 挑衅" % String(data.moves.special_3.name), Rect2(52, 206, 410, 22), 12, AMBER)
	_label("专属四连：%s (%s)" % [String(data.get("combo_hint", "")), String(data.moves.combo_ender.name)], Rect2(52, 228, 410, 22), 12, GOLD)
	_label("1格 %s  |  2格 %s" % [data.moves.super.name, data.moves.climax.name], Rect2(52, 250, 410, 20), 12, CYAN)
	_label("按 F2 查看完整背景故事 · F4 完整出招表 · ←← 快速后撤", Rect2(52, 272, 410, 18), 11, MUTED)

	preview_started_at = host.gui_ticks
	technique = _label("", Rect2(500, 48, 420, 26), 16, accent, HORIZONTAL_ALIGNMENT_CENTER)

	var cols: int = host.SELECT_COLS
	var cell_w := 174
	var cell_h := 37
	var gap_x := 6
	var gap_y := 3
	var start_x := 32
	var start_y := 302
	for index in range(host.ROSTER.size()):
		var col := index % cols
		var row := index / cols
		var bx := start_x + col * (cell_w + gap_x)
		var by := start_y + row * (cell_h + gap_y)
		var entry: Dictionary = host.roster_data[index]
		var entry_accent: Color = host.art.accent(entry.id)
		var is_focused: bool = index == selection
		var is_p1: bool = host.selecting_player == 1 and host.selection == index
		var border_col: Color = entry_accent if is_focused else (CYAN if is_p1 else Color("283b47"))
		_button("", Rect2(bx, by, cell_w, cell_h), is_focused, host.choose_fighter.bind(index), border_col, 7)
		_portrait(index, Rect2(bx + 4, by + 2, 32, 32))
		var title: String = entry.name + (" · 1P" if is_p1 else "")
		_label(title, Rect2(bx + 41, by + 2, 128, 17), 13, WHITE if is_focused else Color("dce4e8"))
		_label(_short_tag(entry), Rect2(bx + 41, by + 18, 128, 16), 11, entry_accent if is_focused else MUTED)

	# 21st Boss Slot below the 5x4 roster grid
	var boss_y := start_y + 4 * (cell_h + gap_y) + 2
	var boss_open: bool = host.boss_unlocked or host.secret_unlocked
	var boss_focused: bool = selection == host.BOSS_INDEX
	var boss_border: Color = Color("ff5c38") if boss_focused else (Color("a83a28") if boss_open else Color("2a3640"))
	_button("", Rect2(start_x + 220, boss_y, 454, 34), boss_focused, host.choose_fighter.bind(host.BOSS_INDEX), boss_border, 7)
	if boss_open:
		_portrait(host.BOSS_INDEX, Rect2(start_x + 226, boss_y + 2, 30, 30))
		_label("★ 最终Boss · 烬王 EMBER", Rect2(start_x + 264, boss_y + 2, 220, 30), 14, GOLD if boss_focused else Color("ff9268"))
		_label("灰烬王座 · 二阶段霸体 [已解锁]", Rect2(start_x + 476, boss_y + 4, 190, 26), 12, CYAN, HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		_label("???  ·  最终Boss（通关街机 6 战解锁 · 听说有隐藏秘技）", Rect2(start_x + 232, boss_y + 4, 430, 26), 13, MUTED, HORIZONTAL_ALIGNMENT_CENTER)

	var extra_hint := ""
	if host.mode == 0:
		extra_hint += "  F7 难度:" + ["简单", "普通", "困难"][host.difficulty]
	if boss_open:
		extra_hint += "  V 换肤"
	extra_hint += "  F12 " + ("乱斗:开" if host.chaos_mode else "纯竞技")
	_label("↑↓←→ 选角  Enter 确认  F2 故事  F4 出招表  Tab 随机" + extra_hint, Rect2(32, 504, 896, 28), 13, MUTED)

func _bio_overlay() -> void:
	var idx: int = host.opponent_selection if host.selecting_player == 1 else host.selection
	var d: Dictionary = host.roster_data[clampi(idx, 0, host.roster_data.size() - 1)]
	var accent: Color = host.art.accent(d.id)
	_panel(Rect2(108, 66, 744, 396), Color("0b141df8"), accent, 12, 2)
	_portrait(idx, Rect2(138, 96, 136, 136))
	_label(String(d.name), Rect2(296, 94, 420, 42), 34, WHITE)
	_label("%s  ·  %s" % [String(d.get("country", "")), String(d.style)], Rect2(296, 138, 520, 28), 17, accent)
	_label("口头禅：「%s」" % String(d.get("tagline", "")), Rect2(296, 170, 530, 28), 15, GOLD)
	_label("挑衅台词：「%s」" % String(d.get("taunt_line", "")), Rect2(296, 200, 530, 26), 14, CYAN)
	_panel(Rect2(138, 248, 684, 114), Color("12212ce8"), Color("304856"), 8)
	_label(String(d.get("bio", "")), Rect2(154, 258, 652, 96), 16, WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
	var quotes: Array = d.get("win_quotes", [])
	if not quotes.is_empty():
		_label("胜利台词：「%s」" % String(quotes[0]), Rect2(142, 372, 676, 30), 14, AMBER)
	_label("F2 / Esc 返回选角界面", Rect2(142, 418, 676, 28), 14, MUTED, HORIZONTAL_ALIGNMENT_CENTER)

func _fight() -> void:
	timer = _label("", Rect2(433, 16, 94, 42), 32, WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	if host.screen == "fight":
		if host.mode == 0:
			var st_text := "第 %d / %d 战" % [host.arcade_stage + 1, host.ARCADE_STAGES]
			var st_col := AMBER
			if host.is_challenger_match:
				st_text = "⚠ 神秘乱入！"
				st_col = GOLD
			elif host.arcade_stage + 1 >= host.ARCADE_STAGES:
				st_text = "最终战 · 烬王"
				st_col = Color("ff6444")
			_label(st_text, Rect2(406, 56, 148, 20), 12, st_col, HORIZONTAL_ALIGNMENT_CENTER)
		elif host.mode == 1:
			_label("%d  :  %d" % [host.session_wins[0], host.session_wins[1]], Rect2(420, 56, 120, 20), 13, CYAN, HORIZONTAL_ALIGNMENT_CENTER)
		var mut: String = String(host.game.state.get("mutator", "none"))
		if mut != "none" and host.MUTATOR_NAMES.has(mut):
			_panel(Rect2(290, 78, 380, 22), Color("1a0e1ce0"), GOLD, 5)
			_label(host.MUTATOR_NAMES[mut], Rect2(294, 78, 372, 22), 11, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	for index in range(2):
		var reverse := index == 1
		var x := 538 if reverse else 33
		var id: String = host.game.state.fighters[index].id
		var color: Color = host.art.accent(id)
		_panel(Rect2(x, 16, 389, 60), Color("0b141deb"), Color("ff5c38") if id == host.BOSS_ID else Color("354651"))
		_portrait(host.fighter_index_of(id), Rect2(x + 7, 20, 47, 49))
		var title_name: String = String(host.game.data[index].name) + (" ★乱入" if (index == 1 and bool(host.game.state.get("challenger", false))) else "")
		_label(title_name + "   " + String(host.game.data[index].style), Rect2(x + 61, 20, 318, 22), 15, color)
		var health := _bar(Rect2(x + 61, 46, 315, 17), color, reverse)

		# Prominent 3-stock segmented energy gauge at bottom
		var meter_y := 496
		_panel(Rect2(x, meter_y, 389, 32), Color("0b141de6"), Color("385060"), 7)
		var badge_x := x + 334 if reverse else x + 5
		_panel(Rect2(badge_x, meter_y + 4, 50, 24), Color("162430"), color, 5)
		var stock_lbl := _label("0", Rect2(badge_x, meter_y + 4, 50, 24), 14, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		var cells: Array = []
		var bar_origin := x + 8 if reverse else x + 62
		for c in range(3):
			var visual_slot := (2 - c) if reverse else c
			var cell_tint := color.lightened(0.18 * float(c))
			cells.append(_bar(Rect2(bar_origin + visual_slot * 107, meter_y + 8, 102, 16), cell_tint, reverse, 4))
		var energy_hint := _label("", Rect2(x + 6, meter_y - 20, 377, 18), 12, MUTED, HORIZONTAL_ALIGNMENT_RIGHT if reverse else HORIZONTAL_ALIGNMENT_LEFT)
		var combo := _label("", Rect2(x + 12, 79, 364, 34), 23, GOLD, HORIZONTAL_ALIGNMENT_RIGHT if reverse else HORIZONTAL_ALIGNMENT_LEFT)
		fighters.append({"health": health, "cells": cells, "stock": stock_lbl, "energy_hint": energy_hint, "combo": combo})

	if host.screen == "tutorial":
		_panel(Rect2(141, 91, 678, 110), Color("0b141def"), Color("46606b"))
		status = _label("", Rect2(161, 96, 638, 22), 13, AMBER, HORIZONTAL_ALIGNMENT_CENTER)
		tutorial_title = _label("", Rect2(155, 121, 650, 41), 27, WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		tutorial_hint = _label("", Rect2(155, 163, 650, 25), 15, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		for index in range(8):
			var x := 92 + index * 98
			_panel(Rect2(x, 444, 90, 28), Color("0b141def"), Color("46606b"))
			tutorial_keys.append(_label("", Rect2(x + 2, 445, 86, 26), 13, MUTED, HORIZONTAL_ALIGNMENT_CENTER))
		_label("R 重练    Tab 跳过    F4 出招表    Esc 返回", Rect2(172, 474, 616, 20), 12, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	elif host.paused:
		_panel(Rect2(236, 128, 488, 134), Color("0b141df0"), AMBER)
		_label("已暂停", Rect2(252, 144, 456, 44), 31, WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		_label("Esc 继续    R 重赛    C 重新选角    Q 主菜单    F12 切换乱斗", Rect2(246, 204, 468, 28), 14, AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	elif host.game.state.over:
		_result_panel()
	elif host.mode == 2:
		lab_panel = _panel(Rect2(150, 78, 660, 46), Color("0b141db8"), Color("314753"), 7)
		lab_header = _label("F9 木桩 " + ["静止", "站防", "蹲防", "电脑"][host.dummy_mode] + "  ·  F11 无限气 " + ("开" if host.infinite_meter else "关") + "  ·  Y 招牌投 · H 远程 · T 挑衅 · ←← 后撤", Rect2(158, 80, 644, 20), 11, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		lab_label = _label("", Rect2(158, 100, 644, 20), 12, CYAN, HORIZONTAL_ALIGNMENT_CENTER)
		lab_input_label = _label("", Rect2(36, 452, 520, 22), 13, AMBER)
	elif host.screen == "fight":
		var cheat_strip := "Y 招牌投 · H 远程招 · ↓↙←+拳 第三必杀 · T 挑衅 · ←← 后撤  |  O/P/L 大招 (1/2/2格)"
		if host.mode == 1:
			cheat_strip = "1P Y/H/T · 2P 小键盘 3/6/0 (投/远程/挑衅)  |  ←← 快速后撤  |  F12 乱斗开关"
		round_hint = _label(cheat_strip, Rect2(140, 474, 680, 18), 11, GOLD, HORIZONTAL_ALIGNMENT_CENTER)

func _result_panel() -> void:
	if host.arcade_cleared:
		var p1_def: Dictionary = host.game.data[0]
		_panel(Rect2(136, 98, 688, 276), Color("0b141df6"), GOLD, 12, 2)
		_label("街机制霸！六战全胜 · 击败烬王！", Rect2(156, 114, 648, 42), 28, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		_label("★ 已永久解锁第 21 位隐藏角色「烬王 EMBER」！", Rect2(156, 158, 648, 26), 16, Color("ff8c58"), HORIZONTAL_ALIGNMENT_CENTER)
		_panel(Rect2(166, 192, 628, 116), Color("13232fe8"), Color("385060"), 8)
		_label("%s 结局" % String(p1_def.name), Rect2(184, 200, 592, 24), 15, CYAN)
		_label(String(p1_def.get("ending", "")), Rect2(184, 228, 592, 72), 16, WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		_label("Enter 返回主菜单    C 重新选角（去试玩烬王！）    R 重新挑战", Rect2(156, 324, 648, 30), 15, AMBER, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var show_review: bool = not host.loss_summary.is_empty() and ((host.mode == 0 and host.game.state.winner == 1) or (host.mode == 1 and host.game.state.winner in [0, 1]))
	if show_review:
		var win_i: int = int(host.game.state.winner)
		var win_def: Dictionary = host.game.data[win_i]
		var st: Dictionary = host.loss_summary.stats
		var tips: Array = host.loss_summary.tips
		_panel(Rect2(126, 96, 708, 336), Color("0b141df5"), Color("ff7860") if host.mode == 0 else AMBER, 12, 2)
		var title := "你输给了 %s（%s）" % [String(win_def.name), String(win_def.style)] if host.mode == 0 else "%dP %s 获胜 · 败者复盘" % [win_i + 1, String(win_def.name)]
		_label(title, Rect2(148, 108, 664, 36), 24, WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		if not String(host.win_quote_text).is_empty():
			_label("「%s」" % host.win_quote_text, Rect2(148, 146, 664, 24), 14, CYAN, HORIZONTAL_ALIGNMENT_CENTER)
		var stat_line := "伤害 %d / 承伤 %d    最大连击 %d    防御 %d    被投 %d (拆投 %d)" % [
			int(st.dmg_dealt), int(st.dmg_taken), int(st.max_combo), int(st.blocks), int(st.throws_eaten), int(st.throws_teched),
		]
		_panel(Rect2(152, 176, 656, 34), Color("142430e8"), Color("334c5c"), 6)
		_label(stat_line, Rect2(160, 178, 640, 30), 14, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		_label("改进建议", Rect2(156, 218, 200, 24), 15, AMBER)
		for t_idx in range(tips.size()):
			_label("%d. %s" % [t_idx + 1, String(tips[t_idx])], Rect2(156, 246 + t_idx * 42, 648, 40), 14, WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		_label("Enter / R 再战    C 重新选角    Q 主菜单", Rect2(148, 392, 664, 28), 15, AMBER, HORIZONTAL_ALIGNMENT_CENTER)
		return
	_panel(Rect2(186, 114, 588, 174), Color("0b141df0"), AMBER, 10, 2)
	var heading := "平局" if host.game.state.winner < 0 else "%dP 获胜" % (host.game.state.winner + 1)
	_label(heading, Rect2(204, 126, 552, 42), 30, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	if not String(host.win_quote_text).is_empty():
		_label("「%s」" % host.win_quote_text, Rect2(204, 174, 552, 30), 15, CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	if host.mode == 0 and host.is_challenger_match and host.game.state.winner == 0:
		_label("★ 击败黄金乱入者！奖励：下一战开局满能 3000！", Rect2(204, 206, 552, 24), 14, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	var action := "Enter / R 再战    C 重新选角    Q 主菜单"
	if host.mode == 0 and host.game.state.winner == 0:
		action = "Enter 下一位挑战者    C 重新选角    R 重赛"
	_label(action, Rect2(204, 242, 552, 28), 15, AMBER, HORIZONTAL_ALIGNMENT_CENTER)

func _update_tutorial_keys() -> void:
	var input: Dictionary = host.game.state.fighters[0].input
	var held := [input.x < 0, input.x > 0, input.y < 0, input.y > 0,
		(input.buttons & 1) != 0, (input.buttons & 2) != 0, (input.buttons & 4) != 0, (input.buttons & 8) != 0]
	for index in range(tutorial_keys.size()):
		var slot: int = host.controls.DISPLAY_ORDER[index]
		var label := tutorial_keys[index]
		label.text = "%s  %s" % [host.controls.key_label(0, slot), host.controls.LABELS[slot]]
		label.add_theme_color_override("font_color", AMBER if held[slot] else MUTED)

func _portrait(index: int, rect: Rect2) -> void:
	var portrait := TextureRect.new()
	if index >= 20 and host.art.boss_portrait != null:
		portrait.texture = host.art.boss_portrait
	else:
		var image := AtlasTexture.new()
		image.atlas = host.art.roster_portraits
		image.region = host.art.roster_portrait_region(index)
		image.filter_clip = true
		portrait.texture = image
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(portrait, rect)

func _move_tags(m: Dictionary) -> String:
	var tags: Array[String] = []
	if String(m.get("kind", "strike")) == "command_throw":
		tags.append("指令投")
	elif String(m.get("kind", "strike")) == "sig_throw":
		tags.append("多段招牌投")
	elif m.has("wave"):
		tags.append("飞行波")
	if m.get("wave_destroy", false):
		tags.append("消波")
	if m.get("crossup_dash", false):
		tags.append("无敌换边")
	if m.get("counter_strike", false):
		tags.append("当身反击")
	elif m.has("guard_window"):
		tags.append("护架")
	if m.has("launch"):
		tags.append("挑空")
	if m.has("knockdown"):
		tags.append("击倒")
	if m.get("spin", false):
		tags.append("旋击")
	var level := String(m.get("level", "mid"))
	if level == "low":
		tags.append("低段")
	elif level == "overhead":
		tags.append("上段")
	var prefix := ("[" + "/".join(tags) + "] ") if not tags.is_empty() else ""
	return "%s%d伤 · %df" % [prefix, int(m.damage), int(m.startup)]

func _moves() -> void:
	_panel(Rect2(54, 24, 852, 488), Color("0b141dfc"), AMBER)
	var role_cn: String = ROLE_LABELS.get(String(host.move_reference.get("role", "BALANCED")), "均衡")
	_label("%s  ·  %s  [%s]" % [host.move_reference.name, host.move_reference.style, role_cn], Rect2(80, 34, 796, 36), 22)
	var forward: String = host.guide_direction()
	var back_qcb := "↓ ↘ →" if forward == "↓ ↙ ←" else "↓ ↙ ←"
	var player: int = 1 if host.screen == "select" and host.selecting_player == 1 and host.mode == 1 else 0
	var light: String = host.controls.key_label(player, 4)
	var heavy: String = host.controls.key_label(player, 6)
	var low_btn: String = host.controls.key_label(player, 5)
	var high_btn: String = host.controls.key_label(player, 7)
	var throw_k: String = host.controls.key_label(player, 8)
	var ranged_k: String = host.controls.key_label(player, 9)
	var taunt_k: String = host.controls.key_label(player, 10)
	var mv: Dictionary = host.move_reference.moves
	var entries := [
		["★ 招牌投 · " + String(mv.sig_throw.name), throw_k + " (近身多段演出投)", "前 7f 可按重拳拆投 · 远处会投空"],
		["★ 远程招 · " + String(mv.ranged.name), ranged_k + " (一键发波 / 突进 / 震地)", _move_tags(mv.ranged)],
		["★ 第三必杀 · " + String(mv.special_3.name), back_qcb + " ＋ " + light + " 或 " + heavy, _move_tags(mv.special_3)],
		["专属四连招 · " + String(mv.combo_ender.name), String(host.move_reference.get("combo_hint", "")), "4段连击 · 可取消接必杀/大招"],
		["疾步连招 · 荒咬拳 / 龙卷幻影腿", "前前 + " + light + "/" + heavy + " 或 前前 + " + low_btn + "/" + high_btn, "突进3段自动派生 · 龙卷→幻影百裂脚"],
		["三大绝技 (耗能量)", "O 龙卷破(1格) · P 大蛇薙(2格) · L 八稚女(2格)", "2P 小键盘 7/8/9 · 全角色通用"],
		[mv.special.name + " / " + mv.special_alt.name, forward + " ＋ " + light + " 或 " + heavy, _move_tags(mv.special) + " | " + _move_tags(mv.special_alt)],
		["★ " + String(mv.super.name), forward + " " + forward + " ＋ " + heavy + " 或 1格 " + heavy + "+" + high_btn, "1格能量 · " + ("2段连斩" if mv.super.has("auto_chain") else _move_tags(mv.super))],
		["★★ " + String(mv.climax.name), forward + " " + forward + " ＋ " + high_btn + " 或 ≥2格 " + heavy + "+" + high_btn, "2格满能奥义 · 3段特写终结"],
		["挑衅 / 后撤 / 翻滚 / 爆气", taunt_k + " 挑衅 · ←← 后撤 · " + light + "+" + low_btn + " 翻滚 · " + low_btn + "+" + heavy + " 爆气", "挑衅完扣敌100气 · 后撤前7f无敌"],
		["基本拳脚 & 普通投", light + "/" + heavy + " 拳 · " + low_btn + "/" + high_btn + " 腿 · 前+" + heavy + " 快投", "蹲下/跳起改变拳脚 · 扫堂重腿击倒"],
	]
	for index in range(entries.size()):
		var y := 76 + index * 36
		var title_col := Color("ff9df2") if index in [0, 1, 2] else (GOLD if index in [3, 5, 8] else WHITE)
		_label(entries[index][0], Rect2(80, y, 256, 30), 14, title_col)
		_label(entries[index][1], Rect2(340, y, 286, 30), 12, AMBER)
		_label(entries[index][2], Rect2(630, y, 256, 30), 11, CYAN)
	_label("F4 / Esc 关闭　　F8 修改 1P 键位 (11键)　　Shift+F8 修改 2P 键位　　F12 乱斗开关", Rect2(80, 476, 800, 26), 13, MUTED)

func _draw() -> void:
	if host == null:
		return
	if host.screen == "menu":
		host.art.draw_portrait(self, 0, Vector2(490, 54), 427)
	elif host.screen == "select":
		var index: int = host.opponent_selection if host.selecting_player == 1 else host.selection
		var id: String = host.fighter_id_at(index)
		var tint: Color = host.SKIN_TINTS[clampi(host.skin_mode[host.selecting_player], 0, host.SKIN_TINTS.size() - 1)]
		draw_circle(Vector2(704, 286), 78, Color("1d283225"))
		var tick: int = host.gui_ticks - preview_started_at
		host.art.draw_pose(self, id, Vector2(704, 296 - host.art.preview_lift(tick)), 1, host.art.preview_pose(id, tick), tint, 0.96)
