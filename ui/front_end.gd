extends Control

const WHITE := Color("f3eee6")
const MUTED := Color("b4c6ca")
const AMBER := Color("ffb36f")
const CYAN := Color("7ce2de")
const INK := Color("0b141d")
const MODES := ["新手教学", "单人街机", "本地双人", "自由训练"]
const DETAILS := ["从四键入门到一回合考核", "连续挑战三名对手", "同屏对战，双方独立选角", "任选木桩与防御方式"]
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
var preview_started_at := 0

func setup(game_host) -> void:
	host = game_host
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["PingFang SC","Microsoft YaHei","Noto Sans CJK SC","Arial"])
	font.allow_system_fallback = true
	theme = Theme.new()
	theme.default_font = font

func refresh() -> void:
	var key := "%s/%d/%d/%d/%d/%d/%s/%s/%s/%s/%s/%s/%s/%s" % [
		host.screen, host.menu_choice, host.selection, host.opponent_selection, host.selecting_player,
		host.difficulty, host.paused, host.show_moves, host.remapping, host.game.state.over, host.remap_index, host.dummy_mode,
		host.game.state.fighters[0].id, host.game.state.fighters[1].id
	]
	if key != layout_key:
		layout_key = key
		_rebuild()
	if is_instance_valid(notice):
		notice.text = host.notice if host.gui_ticks < host.notice_until else ""
	if host.screen == "select" and is_instance_valid(technique):
		var selection: int = host.opponent_selection if host.selecting_player == 1 else host.selection
		var data: Dictionary = host.roster_data[selection]
		var move: String = host.art.preview_move(host.gui_ticks - preview_started_at)
		technique.text = data.style + "的起手式" if move.is_empty() else data.moves[move].name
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
			var slot := fighters[index]
			slot.health.value = float(fighter.hp) / float(host.game.data[index].health)
			slot.power.value = float(fighter.meter) / 3000.0
			slot.combo.text = "%d 连击" % fighter.combo if fighter.combo > 1 else ""
	queue_redraw()

func _style(color: Color, border: Color = Color.TRANSPARENT, radius: int = 9) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1 if border.a > 0.0 else 0)
	style.set_corner_radius_all(radius)
	return style

func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size
	add_child(control)

func _panel(rect: Rect2, color: Color, border: Color = Color.TRANSPARENT) -> void:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _style(color, border))
	_place(panel, rect)

func _label(value: String, rect: Rect2, font_size: int, color: Color = WHITE, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	_place(label, rect)
	return label

func _button(value: String, rect: Rect2, focused: bool, callback: Callable) -> void:
	var button := Button.new()
	button.text = value
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", WHITE)
	button.add_theme_stylebox_override("normal", _style(Color("243541") if focused else Color("121f29"), AMBER if focused else Color("253641")))
	button.add_theme_stylebox_override("hover", _style(Color("314654"), AMBER))
	button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, AMBER))
	button.pressed.connect(callback)
	_place(button, rect)
	if focused:
		button.grab_focus()

func _bar(rect: Rect2, tint: Color, reverse: bool = false) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if reverse:
		bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	bar.add_theme_stylebox_override("background", _style(Color("25323b"), Color.TRANSPARENT, 3))
	bar.add_theme_stylebox_override("fill", _style(tint, Color.TRANSPARENT, 3))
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
	match host.screen:
		"menu": _menu()
		"select": _select()
		_: _fight()
	if host.show_moves:
		_moves()
	elif host.remapping:
		_panel(Rect2(237,163,486,206), INK, AMBER)
		_label("修改 %dP 键位" % (host.remap_player+1),Rect2(265,187,420,38),28)
		var slot: int = host.controls.DISPLAY_ORDER[host.remap_index]
		_label("按下新键  ·  %s" % host.controls.LABELS[slot],Rect2(265,240,420,38),20)
		_label("Esc 取消",Rect2(265,295,420,24),15,MUTED)
	notice = _label("", Rect2(94,474,772,32), 17, AMBER, HORIZONTAL_ALIGNMENT_CENTER)

func _menu() -> void:
	_panel(Rect2(31,35,438,467),Color("0b141de9"),Color("3c4d57"))
	_label("灰烬擂台",Rect2(63,63,374,62),49)
	_label("EMBER CIRCUIT  /  九号码头",Rect2(67,126,350,31),17,AMBER)
	for index in range(MODES.size()):
		var y := 180 + 66 * index
		_button(MODES[index],Rect2(65,y,139,48),host.menu_choice == index,host.choose_mode.bind(index))
		_label(DETAILS[index],Rect2(216,y,223,48),15,MUTED)
	_label("%s / %s 或 ↑ ↓ 选择    Enter 确认    F10 减弱特效" % [
		host.controls.key_label(0,2),host.controls.key_label(0,3)],Rect2(67,456,363,26),14,MUTED)

func _select() -> void:
	var selection: int = host.opponent_selection if host.selecting_player == 1 else host.selection
	var data: Dictionary = host.roster_data[selection]
	var accent: Color = host.art.ACCENTS[data.id]
	_label("选择训练木桩" if host.mode == 2 and host.selecting_player == 1 else "选择 %dP 斗士" % (host.selecting_player+1),Rect2(37,28,521,52),34)
	_panel(Rect2(35,99,399,300),Color("0b141dd9"),Color("314753"))
	_label(data.name,Rect2(62,124,342,56),42)
	_label(data.style + "  /  " + data.weapon,Rect2(65,190,337,33),21,accent)
	_label("擅长   " + data.strength,Rect2(65,247,341,33),19)
	_label("弱点   " + data.weakness,Rect2(65,286,341,33),19)
	_label("生命 %d    移速 %.2f    重击 %d" % [data.health, float(data.speed)/100.0, data.moves.c.damage],Rect2(65,344,341,32),16,MUTED)
	preview_started_at = host.gui_ticks
	technique = _label("",Rect2(490,82,367,31),18,accent,HORIZONTAL_ALIGNMENT_CENTER)
	for index in range(MODES.size()):
		var name: String = host.ROSTER[index].to_upper()
		if host.selecting_player == 1 and host.selection == index:
			name += " · 1P"
		_button(name,Rect2(37+index*223,428,216,46),index==selection,host.choose_fighter.bind(index))
		_portrait(index,Rect2(44+index*223,432,41,38))
	var difficulty: String = "    F7 难度 " + ["简单","普通","困难"][host.difficulty] if host.mode == 0 else ""
	_label("← → 切换    Enter 确认    F4 出招表    Esc 返回" + difficulty,Rect2(37,488,884,34),16,MUTED)

func _fight() -> void:
	timer = _label("",Rect2(433,18,94,44),32,WHITE,HORIZONTAL_ALIGNMENT_CENTER)
	for index in range(2):
		var reverse := index == 1
		var x := 538 if reverse else 33
		var id: String = host.game.state.fighters[index].id
		var color: Color = host.art.ACCENTS[id]
		_panel(Rect2(x,16,389,60),Color("0b141deb"),Color("354651"))
		_portrait(host.ROSTER.find(id),Rect2(x+7,20,47,49))
		_label(id.to_upper() + "   " + host.game.data[index].weapon,Rect2(x+61,20,318,22),16,color)
		var health := _bar(Rect2(x+61,46,315,17), color,reverse)
		var power := _bar(Rect2(x+11,501,367,9),color,reverse)
		for segment in [1,2]:
			_panel(Rect2(x+11+122*segment,501,2,9), INK)
		var combo := _label("",Rect2(x+12,79,364,31),20,color,HORIZONTAL_ALIGNMENT_RIGHT if reverse else HORIZONTAL_ALIGNMENT_LEFT)
		fighters.append({"health":health,"power":power,"combo":combo})
	if host.screen == "tutorial":
		_panel(Rect2(141,91,678,110),Color("0b141def"),Color("46606b"))
		status = _label("",Rect2(161,96,638,22),13,AMBER,HORIZONTAL_ALIGNMENT_CENTER)
		tutorial_title = _label("",Rect2(155,121,650,41),27,WHITE,HORIZONTAL_ALIGNMENT_CENTER)
		tutorial_hint = _label("",Rect2(155,163,650,25),15,MUTED,HORIZONTAL_ALIGNMENT_CENTER)
		for index in range(host.controls.DISPLAY_ORDER.size()):
			var slot: int = host.controls.DISPLAY_ORDER[index]
			var x := 92 + index*98
			_panel(Rect2(x,451,90,30),Color("0b141def"),Color("46606b"))
			tutorial_keys.append(_label("",Rect2(x+2,452,86,28),14,MUTED,HORIZONTAL_ALIGNMENT_CENTER))
		_label("R 重练    Tab 跳过    F4 出招表    Esc 返回",Rect2(172,516,616,22),13,MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	elif host.game.state.over or host.paused:
		_panel(Rect2(275,124,410,116),Color("0b141df0"),AMBER)
		var heading := "已暂停"
		if host.game.state.over:
			heading = "平局" if host.game.state.winner < 0 else "%dP 获胜" % (host.game.state.winner+1)
		_label(heading,Rect2(292,139,376,43),33,WHITE,HORIZONTAL_ALIGNMENT_CENTER)
		var action := "R 重赛    Esc 继续    Q 返回"
		if host.game.state.over and host.mode == 0 and host.game.state.winner == 0:
			action = "Enter 下一位挑战者     R 重赛"
		_label(action,Rect2(294,189,372,27),16,AMBER,HORIZONTAL_ALIGNMENT_CENTER)
	elif host.mode == 2:
		_label("F9 木桩   " + ["静止","站防","蹲防","电脑"][host.dummy_mode],Rect2(370,80,220,27),15,MUTED,HORIZONTAL_ALIGNMENT_CENTER)

func _update_tutorial_keys() -> void:
	var input: Dictionary = host.game.state.fighters[0].input
	var held := [input.x < 0,input.x > 0,input.y < 0,input.y > 0,
		(input.buttons & 1) != 0,(input.buttons & 2) != 0,(input.buttons & 4) != 0,(input.buttons & 8) != 0]
	for index in range(tutorial_keys.size()):
		var slot: int = host.controls.DISPLAY_ORDER[index]
		var label := tutorial_keys[index]
		label.text = "%s  %s" % [host.controls.key_label(0,slot),host.controls.LABELS[slot]]
		label.add_theme_color_override("font_color", AMBER if held[slot] else MUTED)

func _portrait(index: int, rect: Rect2) -> void:
	var image := AtlasTexture.new()
	image.atlas = host.art.portraits
	var tile := Vector2(floorf(image.atlas.get_width() / 2.0), floorf(image.atlas.get_height() / 2.0))
	image.region = Rect2(Vector2(index % 2,index / 2) * tile + Vector2(205,18),Vector2(320,330))
	image.filter_clip = true
	var portrait := TextureRect.new()
	portrait.texture = image
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(portrait,rect)

func _moves() -> void:
	_panel(Rect2(108,56,744,420),Color("0b141dfc"),AMBER)
	_label(host.move_reference.name + "  /  出招表",Rect2(140,76,681,55),31)
	var forward: String = host.guide_direction()
	var player: int = 1 if host.screen == "select" and host.selecting_player == 1 and host.mode == 1 else 0
	var light: String = host.controls.key_label(player,4)
	var heavy: String = host.controls.key_label(player,6)
	var entries := [
		[host.move_reference.moves.a.name + " / " + host.move_reference.moves.c.name, light + " 轻拳 / " + heavy + " 重拳"],
		[host.move_reference.moves.b.name + " / " + host.move_reference.moves.d.name, host.controls.key_label(player,5) + " 低段 / " + host.controls.key_label(player,7) + " 上段"],
		[host.move_reference.moves.special.name, forward + " ＋ " + light],
		[host.move_reference.moves.special_alt.name, forward + " ＋ " + heavy],
		[host.move_reference.moves.super.name, forward + "  " + forward + " ＋ " + heavy + "  ·  一格能量"],
		["近身投", "前 ＋ " + heavy],
		["翻滚（朝按住的方向）", light + " ＋ " + host.controls.key_label(player,5)],
		["蹲拳 / 跳拳", "蹲下或跳起后 ＋ " + light + " / " + heavy],
	]
	for index in range(entries.size()):
		var y := 137 + index*36
		_label(entries[index][0],Rect2(143,y,305,30),19)
		_label(entries[index][1],Rect2(455,y,352,30),17,AMBER)
	_label("F4 / Esc 关闭　　F8 修改键位",Rect2(143,429,668,29),15,MUTED)

func _draw() -> void:
	if host == null:
		return
	if host.screen == "menu":
		host.art.draw_portrait(self, 0, Vector2(490, 54), 427)
	elif host.screen == "select":
		var index: int = host.opponent_selection if host.selecting_player == 1 else host.selection
		var id: String = host.ROSTER[index]
		draw_circle(Vector2(686, 372), 96, Color("1d283225"))
		var tick: int = host.gui_ticks - preview_started_at
		host.art.draw_pose(self,id,Vector2(659,388-host.art.preview_lift(tick)),1,host.art.preview_pose(id,tick),Color.WHITE,1.27)
