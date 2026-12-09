extends Node2D
const Combat = preload("res://core/combat.gd")
const AI = preload("res://characters/ai.gd")
var game = Combat.new()
var screen := "menu"
var mode := 0
const ROSTER = ["cinder","vale","atlas","nox"]
const Profile = preload("res://ui/input_profile.gd")
const FighterArt = preload("res://ui/fighter_art.gd")
var art: RefCounted
var controls = Profile.new()
var selection := 0
var opponent_selection := 1
var selecting_player := 0
var difficulty := 1
var dummy_mode := 0
var arcade_stage := 0
var show_moves := false
var move_reference: Dictionary = {}
var remap_player := 0
var remap_index := 0
var remapping := false
var pending_keys: Array = []
var settings_path := "user://controls.json"
var paused := false
var debug := false
var single_step := false
var recording: Array = []
var replay: Array = []
var replay_index := 0
var initial: Dictionary
var anim_frame := 0
var landing_frames := [-1, -1]
var round_animation := 0
var player := AudioStreamPlayer.new()
var fx = preload("res://ui/combat_fx.gd").new()
var flash := 0
var gui_ticks := 0
var smoke := false
var smoke_frames := 0
var showcase_index := -1
const SHOWCASES := [
	["super",["vale","atlas"],[408,562],true,6],
	["wave",["nox","cinder"],[365,690],true,17],
	["spin",["vale","atlas"],[392,542],false,12],
	["launcher",["cinder","vale"],[395,444],false,10],
	["roll",["vale","atlas"],[398,450],false,14],
	["crouch-punch",["atlas","cinder"],[397,486],false,15],
	["air-punch",["cinder","atlas"],[397,481],false,9],
	["style-cinder",["cinder","atlas"],[395,470],false,10],
	["style-vale",["vale","cinder"],[395,465],false,8],
	["style-atlas",["atlas","vale"],[395,475],false,13],
	["style-nox",["nox","cinder"],[380,525],false,14],
]
var smoke_started := false
const Tutorial = preload("res://ui/tutorial.gd")
const FrontEnd = preload("res://ui/front_end.gd")
var tutorial = Tutorial.new()
var menu_choice := 0
var roster_data: Array[Dictionary] = []
var interface = FrontEnd.new()
var world := Node2D.new()
var world_view := SubViewport.new()
var stage_art: Texture2D
var reduce_fx := false
var notice := ""
var notice_until := 0
var replay_path := "user://replay-v%d.json" % Combat.REPLAY_VERSION

func _ready() -> void:
	art = FighterArt.new(ROSTER)
	stage_art = load("res://assets/harbor-night.png")
	for id in ROSTER:
		roster_data.append(JSON.parse_string(FileAccess.get_file_as_string("res://characters/%s.json" % id)))
	add_child(player)
	world_view.size = Vector2i(640, 360)
	world_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(world_view)
	world.scale = Vector2(2.0/3.0, 2.0/3.0)
	world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world_view.add_child(world)
	world.draw.connect(_draw_world)
	world.add_child(fx)
	var picture := TextureRect.new()
	picture.texture = world_view.get_texture()
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.size = Vector2(960, 540)
	add_child(picture)
	add_child(interface)
	interface.setup(self)
	initial = game.snapshot()
	if not DirAccess.dir_exists_absolute(OS.get_user_data_dir()):
		replay_path = "res://builds/replay-v%d.json" % Combat.REPLAY_VERSION
		settings_path = "res://builds/controls.json"
	controls.load_profile(settings_path)
	smoke = "--smoke" in OS.get_cmdline_user_args()
	if smoke:
		replay_path = "res://builds/smoke-replay-v%d.json" % Combat.REPLAY_VERSION
		_smoke_key(KEY_ENTER)
		call_deferred("_smoke_begin")

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_unhandled_key_input(event)
		get_viewport().set_input_as_handled()

func choose_mode(choice: int) -> void:
	menu_choice = choice
	if choice == 0:
		tutorial = Tutorial.new()
		_start_lesson()
		return
	mode = choice - 1
	selecting_player = 0
	arcade_stage = 0
	screen = "select"

func choose_fighter(index: int) -> void:
	var current := opponent_selection if selecting_player == 1 else selection
	if index == current:
		_confirm_fighter()
	elif selecting_player == 0:
		selection = index
	else:
		opponent_selection = index

func _confirm_fighter() -> void:
	if mode == 0:
		opponent_selection = (selection + 1) % ROSTER.size()
		_start()
	elif selecting_player == 0:
		selecting_player = 1
	else:
		_start()

func _start_lesson() -> void:
	game = tutorial.restart()
	single_step = false
	paused = false
	screen = "tutorial"
	_reset_presentation()

func guide_direction() -> String:
	if screen in ["fight","tutorial"] and game.state.fighters[0].facing < 0:
		return "↓ ↙ ←"
	return "↓ ↘ →"

func _notified(message: String) -> void:
	notice = message
	notice_until = gui_ticks + 180

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode
	if remapping:
		if key == KEY_ESCAPE:
			remapping = false
			return
		if key in pending_keys: return
		pending_keys.append(key)
		remap_index += 1
		if remap_index==8:
			for index in range(pending_keys.size()):
				controls.bindings[remap_player][Profile.DISPLAY_ORDER[index]] = pending_keys[index]
			remapping = false
			controls.save_profile(settings_path)
		return
	if key == KEY_F8:
		remap_player = 1 if event.shift_pressed else 0
		remap_index = 0
		pending_keys.clear()
		show_moves = false
		remapping = true
		return
	if key == KEY_F4 or (show_moves and key == KEY_ESCAPE):
		show_moves = not show_moves
		if show_moves:
			var id := _reference_fighter()
			move_reference = JSON.parse_string(FileAccess.get_file_as_string("res://characters/%s.json" % id))
		return
	if show_moves:
		return
	if key == KEY_F7: difficulty = (difficulty+1)%3
	if key == KEY_F9: dummy_mode = (dummy_mode+1)%4
	if key == KEY_F1:
		debug = not debug
	if key == KEY_F10:
		reduce_fx = not reduce_fx
		fx.reduced = reduce_fx
		_notified("已减弱震动和闪光" if reduce_fx else "已恢复完整特效")
	if screen == "menu":
		if key in [KEY_DOWN,controls.bindings[0][3]]: menu_choice = (menu_choice+1)%4
		if key in [KEY_UP,controls.bindings[0][2]]: menu_choice = (menu_choice+3)%4
		if key == KEY_ENTER: choose_mode(menu_choice)
	elif screen == "select":
		if key in [KEY_LEFT,KEY_RIGHT,controls.bindings[0][0],controls.bindings[0][1]]:
			var change := 1 if key in [KEY_RIGHT,controls.bindings[0][1]] else -1
			if selecting_player == 0:
				selection = posmod(selection + change, ROSTER.size())
			else:
				opponent_selection = posmod(opponent_selection + change, ROSTER.size())
		if key == KEY_ENTER:
			_confirm_fighter()
		if key == KEY_ESCAPE:
			if selecting_player == 1:
				selecting_player = 0
			else:
				screen = "menu"
	elif screen == "tutorial":
		if key == KEY_ESCAPE: screen = "menu"
		elif tutorial.done():
			if key == KEY_ENTER: choose_mode(1)
			elif key == KEY_T: choose_mode(3)
		elif key == KEY_R: _start_lesson()
		elif key == KEY_TAB or (key == KEY_ENTER and tutorial.passed()):
			tutorial.next()
			if not tutorial.done(): _start_lesson()
	else:
		if key == KEY_ESCAPE: paused = not paused
		if key == KEY_F2: paused = not paused
		if key == KEY_F3: single_step = true
		if key == KEY_R: _start()
		if key == KEY_ENTER and game.state.over and mode==0 and game.state.winner==0:
			arcade_stage += 1
			if arcade_stage >= 3: screen = "menu"
			else:
				opponent_selection = (selection+arcade_stage+1)%4
				_start()
		if key == KEY_F5: _save_replay()
		if key == KEY_F6: _load_replay()
		if key == KEY_Q and paused: screen = "menu"

func _start() -> void:
	game = Combat.new([ROSTER[selection],ROSTER[opponent_selection]],{"training":mode==2})
	initial = game.snapshot()
	recording.clear()
	replay.clear()
	replay_index = 0
	paused = false
	single_step = false
	_reset_presentation()
	screen = "fight"

func _reset_presentation() -> void:
	anim_frame = 0
	landing_frames = [-1, -1]
	round_animation = 0
	flash = 0
	fx.reset()

func _poll(p: int) -> Dictionary:
	return controls.sample(p)

func _dummy_input() -> Dictionary:
	if dummy_mode==3: return AI.input_for(game.state,1,difficulty,game.data)
	return {"x":-int(game.state.fighters[1].facing) if dummy_mode>0 else 0,"y":1 if dummy_mode==2 else 0,"buttons":0}

func _physics_process(_delta: float) -> void:
	gui_ticks += 1
	fx.visible = screen in ["fight","tutorial"] and not show_moves and not remapping
	if not paused: fx.tick()
	if flash > 0: flash -= 1
	if showcase_index >= 0:
		_refresh_view()
		return
	if screen == "tutorial":
		if game.state.over:
			round_animation += 1
		elif not show_moves and not remapping and not tutorial.done() and not tutorial.passed():
			_step_lesson(_poll(0))
	if screen == "fight" and not show_moves and not remapping and (not paused or single_step):
		single_step = false
		if game.state.over:
			round_animation += 1
			_refresh_view()
			if smoke and round_animation == 48:
				_capture_smoke("result")
				print("ROUND_ART_OK winner=", game.state.winner)
				_smoke_showcase()
			return
		var inputs: Array
		if not replay.is_empty():
			if replay_index >= replay.size():
				paused = true
				_refresh_view()
				return
			inputs = replay[replay_index]
			replay_index += 1
		else:
			inputs = [_poll(0),_poll(1) if mode==1 else (AI.input_for(game.state,1,difficulty,game.data) if mode==0 else _dummy_input())]
			if smoke: inputs = [AI.input_for(game.state,0),AI.input_for(game.state,1)]
			recording.append(inputs.duplicate(true))
		_step_animation(inputs)
		_play_events()
	_refresh_view()
	if smoke:
		_smoke_tick()

func _refresh_view() -> void:
	world.queue_redraw()
	interface.refresh()

func _step_lesson(input: Dictionary) -> void:
	var previous: String = tutorial.target()
	_step_animation([input, tutorial.opponent(game.state,game.data)])
	tutorial.observe(game.state, game.events)
	_play_events()
	if (previous == "special" and tutorial.target() == "special_alt") or (previous == "throw" and tutorial.target() == "tech"):
		game = tutorial.restart(false)
		_reset_presentation()

func _play_events() -> void:
	for event in game.events:
		var target: int = clampi(int(event.get("target",0)),0,1)
		fx.emit(event, game.hurtbox(target).get_center())
		var sound: String = event.type
		if event.type == "roll_start":
			sound = "roll"
		elif event.type == "hit" and int(event.get("damage",0)) >= 60:
			sound = "heavy-hit"
		if event.type == "move_start" and event.move in ["special","special_alt","super"]:
			sound = "%s-%s" % [game.state.fighters[target].id, event.move]
		if sound in ["hit","block","shield","roll","heavy-hit"] or event.get("move") in ["special","special_alt","super"] and event.type == "move_start":
			var path := "res://assets/%s.wav" % sound if sound in ["hit","block"] else "res://assets/audio/%s.wav" % sound
			if DisplayServer.get_name() != "headless" and ResourceLoader.exists(path):
				player.stream = load(path)
				player.play()
			if event.type in ["hit","block","shield"] or event.get("move") == "super":
				flash = 5

func _step_animation(inputs: Array) -> void:
	var players: Array = game.state.fighters
	var was_airborne := [players[0].y < 0, players[1].y < 0]
	var advances: bool = game.state.hitstop == 0
	game.step(inputs)
	if not advances:
		return
	anim_frame += 1
	for index in range(2):
		if was_airborne[index] and players[index].y == 0:
			landing_frames[index] = 0
		elif landing_frames[index] >= 0:
			landing_frames[index] += 1
			if landing_frames[index] >= 6 or players[index].y < 0:
				landing_frames[index] = -1

func _smoke_key(key: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	_unhandled_key_input(event)

func _smoke_select() -> void:
	assert(screen == "tutorial")
	var incomplete: Array = load("res://tests/tutorial_driver.gd").finish(self)
	assert(incomplete.is_empty(), str(incomplete))
	_smoke_key(KEY_ENTER)
	assert(screen == "select" and mode == 0)
	_smoke_key(KEY_ENTER)
	assert(screen == "fight")
	print("MENU_FLOW_OK")
	_smoke_key(KEY_ESCAPE)
	_smoke_key(KEY_Q)
	_smoke_key(KEY_DOWN)
	_smoke_key(KEY_ENTER)
	_smoke_key(KEY_RIGHT)
	_smoke_key(KEY_RIGHT)
	_smoke_key(KEY_ENTER)
	assert(screen == "select" and selecting_player == 1 and selection == 2)
	_smoke_key(KEY_ESCAPE)
	assert(screen == "select" and selecting_player == 0 and selection == 2)
	_smoke_key(KEY_ENTER)
	_smoke_key(KEY_RIGHT)
	_smoke_key(KEY_RIGHT)
	_smoke_key(KEY_F4)
	assert(show_moves and _reference_fighter() == "nox")
	_smoke_key(KEY_ESCAPE)
	assert(not show_moves and opponent_selection == 3)

func _smoke_begin() -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_capture_smoke("tutorial")
	print("TUTORIAL_WINDOW_OK")
	_smoke_select()
	smoke_started = true

func _smoke_tick() -> void:
	if not smoke_started:
		return
	smoke_frames += 1
	if smoke_frames == 12:
		assert(screen == "select" and selecting_player == 1)
		_capture_smoke("select")
		_smoke_key(KEY_ENTER)
		assert(screen == "fight" and game.state.fighters[0].id == "atlas" and game.state.fighters[1].id == "nox")
		print("FOUR_ROSTER_FLOW_OK")
	if game.state.tick == 180:
		_capture_smoke("fight")
	if game.state.tick == 240:
		var expected: String = JSON.stringify(game.snapshot())
		_save_replay()
		_load_replay()
		for pair in replay:
			game.step(pair)
		assert(replay.size() == 240 and JSON.stringify(game.snapshot()) == expected)
		print("REPLAY_FILE_OK inputs=", replay.size())
		print("WINDOW_SMOKE_OK tick=", game.state.tick)
		for tick in range(9000):
			if game.state.over:
				break
			game.step([AI.input_for(game.state, 0), AI.input_for(game.state, 1)])
		assert(game.state.over)

func _capture_smoke(kind: String) -> void:
	var height := DisplayServer.window_get_size().y
	var saved := get_viewport().get_texture().get_image().save_png("res://builds/v%d-%s-%d.png" % [Combat.REPLAY_VERSION,kind,height])
	assert(saved == OK)

func _smoke_showcase() -> void:
	showcase_index += 1
	if showcase_index >= SHOWCASES.size():
		print("SUPER_ART_OK")
		get_tree().quit()
		return
	var shot: Array = SHOWCASES[showcase_index]
	mode = 2
	game = Combat.new(shot[1], {"training":true,"refill_meter":false,"spawn":shot[2]})
	_reset_presentation()
	var neutral := {"x":0,"y":0,"buttons":0}
	var command := [{"y":1},{"x":1,"y":1},{"x":1}]
	if shot[3]:
		command += command.duplicate(true)
	command[-1] = {"x":1,"buttons":4 if shot[3] else 1}
	match shot[0]:
		"roll": command = [{"buttons":3}]
		"crouch-punch": command = [{"y":1,"buttons":4}]
		"air-punch": command = [{"y":-1},neutral,neutral,neutral,neutral,{"buttons":4}]
	if String(shot[0]).begins_with("style-"):
		command = [{"buttons":4}]
	for input in command:
		_step_animation([input,neutral])
	for tick in range(int(shot[4])):
		_step_animation([neutral,neutral])
	match shot[0]:
		"super": assert(game.state.fighters[0].move == "super")
		"wave": assert(game.state.waves.size() == 1)
		"spin": assert(game.state.fighters[0].move == "special")
		"launcher": assert(game.state.fighters[1].y < 0)
		"roll": assert(game.state.fighters[0].x > game.state.fighters[1].x)
		"crouch-punch": assert(game.state.fighters[0].move == "crouch_c")
		"air-punch": assert(game.state.fighters[0].move == "air_c")
		"style-atlas": assert(game.state.fighters[1].state == "down")
		"style-cinder", "style-vale", "style-nox": assert(game.state.fighters[1].hp < game.data[1].health)
	_refresh_view()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_capture_smoke(shot[0])
	_smoke_showcase.call_deferred()

func _save_replay() -> void:
	var file := FileAccess.open(replay_path,FileAccess.WRITE)
	if file == null:
		push_warning("Replay save failed: " + str(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({"version":Combat.REPLAY_VERSION,"initial":initial,"inputs":recording}))

func _load_replay() -> void:
	if not FileAccess.file_exists(replay_path):
		var folder := replay_path.get_base_dir()
		var has_legacy := false
		for filename in ["replay-v4.json","replay-v3.json","replay.json"]:
			if FileAccess.file_exists(folder.path_join(filename)):
				has_legacy = true
				break
		_notified("旧版录像已保留，无法在本版播放" if has_legacy else "暂无本版录像")
		return
	var value = JSON.parse_string(FileAccess.get_file_as_string(replay_path))
	if not value is Dictionary or value.get("version") != Combat.REPLAY_VERSION or not value.get("initial") is Dictionary or not value.get("inputs") is Array:
		_notified("无法读取录像")
		return
	game.restore(value.initial)
	replay = value.inputs
	replay_index = 0
	paused = false
	_reset_presentation()

func _draw_world() -> void:
	world.draw_texture_rect(stage_art,Rect2(0,0,960,540),false)
	if not reduce_fx:
		_draw_weather()
	if screen not in ["fight","tutorial"]:
		return
	if _super_in_progress():
		world.draw_rect(Rect2(0,0,960,540),Color(0.01,0.03,0.08,0.35))
	var shake: Vector2 = Vector2.ZERO if reduce_fx else fx.offset()
	var fighters: Array = game.state.fighters
	var active_states := ["attack","evade"]
	var order := [1,0] if fighters[0].state in active_states and fighters[1].state not in active_states else [0,1]
	for index in order:
		var fighter: Dictionary = game.state.fighters[index]
		var pos := Vector2(float(fighter.x)/100.0,420+float(fighter.y)/100.0)
		world.draw_set_transform(Vector2(pos.x,423) + shake,0,Vector2(1,0.18))
		world.draw_circle(Vector2.ZERO,39,Color(0.01,0.03,0.06,0.68))
		world.draw_set_transform(Vector2.ZERO)
		var pose: int = art.combat_pose(fighter,game.data[index].moves,anim_frame,landing_frames[index])
		if game.state.over and round_animation >= 14:
			pos.y = lerpf(pos.y,420.0,clampf(float(round_animation-14)/12.0,0.0,1.0))
			pose = art.result_pose(fighter,index,game.state.winner,round_animation-14)
		var visual_facing: int = fighter.facing
		if fighter.id == "vale" and fighter.state == "attack" and fighter.move == "special" and fighter.move_frame in [12,13,14,17,18]:
			visual_facing *= -1
		var rolling: bool = fighter.state == "evade" and fighter.action_timer >= Combat.ROLL_MOBILE
		if rolling:
			visual_facing = signi(int(fighter.vx))
			if not reduce_fx:
				art.draw_roll_effect(world,fighter,pos+shake,pose,anim_frame)
		art.draw_pose(world,fighter.id,pos+shake,visual_facing,pose,Color.WHITE,1.0,not rolling)
		if not game.state.over and fighter.state == "attack":
			if fighter.move in ["special","special_alt","super"]:
				art.draw_special(world,fighter,game.data[index].moves[fighter.move],game.hitbox(index),shake)
			elif not reduce_fx:
				art.draw_normal_effect(world,fighter,game.hitbox(index),shake)
		if debug:
			world.draw_set_transform(shake)
			world.draw_rect(game.hurtbox(index),Color(0,1,0,0.22))
			world.draw_rect(game.hitbox(index),Color(1,0,0,0.44))
			world.draw_set_transform(Vector2.ZERO)
	for wave in game.state.waves:
		art.draw_wave(world,wave,shake,anim_frame)
	if not reduce_fx and flash > 0:
		world.draw_rect(Rect2(0,0,960,540),Color(1,0.79,0.61,0.025*float(flash)))

func _draw_weather() -> void:
	var fog := 0.032 + sin(gui_ticks*0.023)*0.014
	world.draw_colored_polygon(PackedVector2Array([Vector2(0,284),Vector2(960,235),Vector2(960,382),Vector2(0,375)]),Color(0.15,0.66,0.71,fog))
	var lamp_x := 865 + sin(gui_ticks*0.016)*19
	world.draw_colored_polygon(PackedVector2Array([Vector2(lamp_x,155),Vector2(942,377),Vector2(740,377)]),Color(0.95,0.52,0.14,0.035))
	for index in range(29):
		var y: int = (index*89+gui_ticks*5)%540
		var x: int = (index*163+9700-y/4)%960
		world.draw_line(Vector2(x,y),Vector2(x-6,y+16),Color(0.56,0.84,0.91,0.15),1.5)

func _super_in_progress() -> bool:
	if reduce_fx or game.state.over:
		return false
	for fighter in game.state.fighters:
		if fighter.state == "attack" and fighter.move == "super" and fighter.move_frame <= 12:
			return true
	return false

func _reference_fighter() -> String:
	if screen in ["fight","tutorial"]:
		return game.state.fighters[0].id
	return ROSTER[opponent_selection if screen == "select" and selecting_player == 1 else selection]
