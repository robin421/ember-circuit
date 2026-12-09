extends Node2D
const Combat = preload("res://core/combat.gd")
const AI = preload("res://characters/ai.gd")
var game = Combat.new()
var font = ThemeDB.fallback_font
var screen := "menu"
var mode := 0
const ROSTER = ["cinder","vale","atlas","nox"]
const ROLES = ["BALANCED","RUSHDOWN","GRAPPLER","ZONER"]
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
var replay_path := "user://replay.json"

func _ready() -> void:
	art = FighterArt.new(ROSTER)
	add_child(player)
	add_child(fx)
	initial = game.snapshot()
	if not DirAccess.dir_exists_absolute(OS.get_user_data_dir()):
		replay_path = "res://builds/replay.json"
		settings_path = "res://builds/controls.json"
	controls.load_profile(settings_path)
	smoke = "--smoke" in OS.get_cmdline_user_args()
	if smoke:
		replay_path = "res://builds/smoke-replay.json"
		_smoke_select()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode
	if remapping:
		if key == KEY_ESCAPE:
			remapping = false
			return
		if key in controls.bindings[remap_player]: return
		controls.bindings[remap_player][remap_index] = key
		remap_index += 1
		if remap_index==8:
			remapping = false
			controls.save_profile(settings_path)
		return
	if key == KEY_F8:
		remap_player = 1 if event.shift_pressed else 0
		remap_index = 0
		remapping = true
		paused = true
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
	if screen == "menu":
		if key == KEY_DOWN: mode = (mode+1)%3
		if key == KEY_UP: mode = (mode+2)%3
		if key == KEY_ENTER:
			screen = "select"
			selecting_player = 0
			arcade_stage = 0
	elif screen == "select":
		if key in [KEY_LEFT,KEY_RIGHT]:
			var change := 1 if key == KEY_RIGHT else -1
			if selecting_player == 0:
				selection = posmod(selection + change, ROSTER.size())
			else:
				opponent_selection = posmod(opponent_selection + change, ROSTER.size())
		if key == KEY_ENTER:
			if mode==0:
				opponent_selection = (selection+1)%4
				_start()
			elif selecting_player==0: selecting_player=1
			else: _start()
		if key == KEY_ESCAPE:
			if selecting_player == 1:
				selecting_player = 0
			else:
				screen = "menu"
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
	if dummy_mode==3: return AI.input_for(game.state,1,difficulty)
	return {"x":-int(game.state.fighters[1].facing) if dummy_mode>0 else 0,"y":1 if dummy_mode==2 else 0,"buttons":0}

func _physics_process(_delta: float) -> void:
	gui_ticks += 1
	fx.visible = screen=="fight" and not show_moves and not remapping
	if not paused: fx.tick()
	if flash > 0: flash -= 1
	if screen == "fight" and not show_moves and not remapping and (not paused or single_step):
		single_step = false
		if game.state.over:
			round_animation += 1
			queue_redraw()
			if smoke and round_animation == 48:
				var saved := get_viewport().get_texture().get_image().save_png("res://builds/smoke-result.png")
				assert(saved == OK)
				print("ROUND_ART_OK winner=", game.state.winner)
				get_tree().quit()
			return
		var inputs: Array
		if not replay.is_empty():
			if replay_index >= replay.size():
				paused = true
				queue_redraw()
				return
			inputs = replay[replay_index]
			replay_index += 1
		else:
			inputs = [_poll(0),_poll(1) if mode==1 else (AI.input_for(game.state,1,difficulty) if mode==0 else _dummy_input())]
			if smoke: inputs = [AI.input_for(game.state,0),AI.input_for(game.state,1)]
			recording.append(inputs.duplicate(true))
		_step_animation(inputs)
		for e in game.events:
			var target: int = clampi(int(e.get("target",0)),0,1)
			var center: Vector2 = game.hurtbox(target).get_center()
			fx.emit(e, center)
			if e.type in ["hit","block"]:
				player.stream = load("res://assets/%s.wav" % e.type)
				player.play()
				flash = 5
	queue_redraw()
	if smoke:
		_smoke_tick()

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
	_smoke_key(KEY_ENTER)
	assert(screen == "select")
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

func _smoke_tick() -> void:
	smoke_frames += 1
	if smoke_frames == 12:
		assert(screen == "select" and selecting_player == 1)
		var saved := get_viewport().get_texture().get_image().save_png("res://builds/smoke-select.png")
		assert(saved == OK)
		_smoke_key(KEY_ENTER)
		assert(screen == "fight" and game.state.fighters[0].id == "atlas" and game.state.fighters[1].id == "nox")
		print("FOUR_ROSTER_FLOW_OK")
	if game.state.tick == 180:
		var saved := get_viewport().get_texture().get_image().save_png("res://builds/smoke-fight.png")
		assert(saved == OK)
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

func _save_replay() -> void:
	var file := FileAccess.open(replay_path,FileAccess.WRITE)
	if file == null:
		push_warning("Replay save failed: " + str(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({"version":2,"initial":initial,"inputs":recording}))

func _load_replay() -> void:
	if not FileAccess.file_exists(replay_path): return
	var value = JSON.parse_string(FileAccess.get_file_as_string(replay_path))
	if not value is Dictionary or value.get("version") != 2: return
	game.restore(value.initial)
	replay = value.inputs
	replay_index = 0
	paused = false
	_reset_presentation()

func text(at: Vector2, content: String, size: int = 20, color: Color = Color.WHITE) -> void:
	draw_string(font,at,content,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _draw() -> void:
	_stage()
	if remapping:
		text(Vector2(80,170),"P%d KEYBOARD SETUP" % (remap_player+1),40)
		text(Vector2(80,240),"PRESS A NEW KEY FOR: " + Profile.LABELS[remap_index],24)
		text(Vector2(80,300),"ESC CANCEL / duplicate assigned keys ignored",18)
		return
	if show_moves:
		_draw_moves()
		return
	if screen == "menu":
		text(Vector2(70,110),"INDEPENDENT ARCADE / 001",18,Color("ef6846"))
		text(Vector2(65,185),"EMBER",78)
		text(Vector2(65,257),"CIRCUIT",78,Color("ef6846"))
		text(Vector2(70,299),"THE HARBOR NEVER SLEEPS.",18,Color("9fb2c5"))
		for i in range(3):
			text(Vector2(72,350+i*35),(" > " if i==mode else "   ")+["ARCADE / VS CPU","LOCAL / VERSUS","LAB / TRAINING"][i],23,Color("ffd78a") if mode==i else Color("91a1b6"))
		text(Vector2(72,496),"UP / DOWN   SELECT       ENTER   CONFIRM",16)
		art.draw_pose(self, "cinder", Vector2(690, 422), -1, art.idle_pose("cinder", gui_ticks), Color.WHITE, 1.25)
		return
	if screen == "select":
		_draw_selection()
		return
	var shake: Vector2 = fx.offset()
	for i in range(2):
		var f: Dictionary = game.state.fighters[i]
		var pos := Vector2(float(f.x)/100,420+float(f.y)/100)
		draw_ellipse_shadow(Vector2(pos.x,423) + shake)
		var pose: int = art.combat_pose(f, game.data[i].moves, anim_frame, landing_frames[i])
		if game.state.over and round_animation >= 14:
			var progress := clampf(float(round_animation - 14) / 12.0, 0.0, 1.0)
			pos.y = lerpf(pos.y, 420.0, progress)
			pose = art.result_pose(f, i, game.state.winner, round_animation - 14)
		art.draw_pose(self, f.id, pos + shake, f.facing, pose, Color("ffc4a0") if f.state=="hit" else Color.WHITE)
		if not game.state.over and f.state == "attack" and f.move in ["special", "super"]:
			art.draw_special(self, f, game.data[i].moves[f.move], game.hitbox(i), shake)
		if debug:
			draw_set_transform(shake)
			draw_rect(game.hurtbox(i),Color(0,1,0,0.2))
			draw_rect(game.hitbox(i),Color(1,0,0,0.45))
			draw_set_transform(Vector2.ZERO)
		var bar_x := 45 if i==0 else 535
		text(Vector2(bar_x,41),f.id.to_upper(),24)
		draw_rect(Rect2(bar_x,55,380,18),Color("382b3d"))
		draw_rect(Rect2(bar_x,55,380*float(f.hp)/float(game.data[i].health),18),Color("ed8152") if i==0 else Color("43c9bb"))
		text(Vector2(bar_x,96),"%04d HP" % f.hp,15,Color("b7c5d3"))
		draw_rect(Rect2(bar_x,473,380,9),Color("233146"))
		draw_rect(Rect2(bar_x,473,380*float(f.meter)/3000,9),Color("ffd78a"))
		text(Vector2(bar_x,506),"POWER  %d / 3" % (int(f.meter)/1000),16)
		if f.combo > 1: text(Vector2(bar_x,148),"%d HIT COMBO" % f.combo,25,Color("ffd78a"))
	text(Vector2(450,75),str(ceili(float(game.state.time)/60)),34)
	text(Vector2(337,26),"HARBOR 09  /  NIGHT SHIFT",15,Color("8ca1b7"))
	if mode==2: text(Vector2(310,112),"LAB / " + ["IDLE","STAND GUARD","LOW GUARD","CPU"][dummy_mode]+" / F9",16,Color("ffd78a"))
	if mode==0: text(Vector2(370,112),"CHALLENGE %d / 3" % (arcade_stage+1),16)
	if game.state.tick<75: text(Vector2(355,230),"ENGAGE!",42,Color("ffd78a"))
	if game.state.over and mode==0 and game.state.winner==0: text(Vector2(280,430),"ENTER / NEXT CHALLENGER",22,Color("ffd78a"))
	if flash > 0: draw_rect(Rect2(0,0,960,540),Color(1,0.8,0.6,0.04))
	if debug:
		draw_rect(Rect2(12,155,936,117),Color(0.01,0.02,0.05,0.85))
		text(Vector2(22,175),"TICK %d | STOP %d | F2 PAUSE / F3 STEP | F5 SAVE / F6 REPLAY" % [game.state.tick,game.state.hitstop],15)
		for i in range(2):
			var f: Dictionary = game.state.fighters[i]
			text(Vector2(22,198+i*25),"P%d %s %s F:%d / stun:%d | inputs: %s" % [i+1,f.state,f.move,f.move_frame,f.stun,str(f.history.slice(maxi(0,f.history.size()-7)))],13)
	text(Vector2(45,530),"P1 WASD + J K U I   |   P2 ARROWS + NUM 1 2 4 5   |   F1 DEBUG   |   ESC PAUSE",13,Color("8295ac"))
	if game.state.over:
		draw_rect(Rect2(270,124,420,87),Color(0.02,0.03,0.08,0.95))
		var heading := "DRAW" if game.state.winner == -1 else "PLAYER %d WINS" % (game.state.winner + 1)
		text(Vector2(302,165),heading,34,Color("ffd78a"))
		text(Vector2(302,192),"R REMATCH   /   ESC THEN Q MENU",15)
	elif paused:
		draw_rect(Rect2(190,280,580,125),Color(0.02,0.03,0.08,0.95))
		text(Vector2(280,333),"PAUSED",38,Color("ffd78a"))
		text(Vector2(250,374),"R REMATCH   /   ESC RESUME   /   Q MENU",17)

func _draw_selection() -> void:
	var heading := "CHOOSE YOUR FIGHTER" if mode == 0 else "PLAYER %d / CHOOSE A FIGHTER" % (selecting_player + 1)
	if mode == 2 and selecting_player == 1:
		heading = "CHOOSE A TRAINING DUMMY"
	text(Vector2(40, 91), heading, 34)
	var focused := selection if selecting_player == 0 else opponent_selection
	for i in range(ROSTER.size()):
		var id: String = ROSTER[i]
		var x := 40 + i * 224
		var card := Rect2(x, 118, 208, 326)
		var is_focused := i == focused
		var p1_locked := selecting_player == 1 and i == selection
		draw_rect(card, Color("203446") if is_focused else Color("101b2d"))
		draw_rect(card, Color("ffd78a") if is_focused else Color("384d64"), false, 3.0 if is_focused else 1.0)
		var accent: Color = FighterArt.ACCENTS[id]
		draw_rect(Rect2(x + 10, 350, 188, 3), accent)
		art.draw_portrait(self, i, Vector2(x + 9, 176), 190.0, Color.WHITE if is_focused else Color("e4e9f0"))
		var label := ""
		if p1_locked:
			label = "P1 LOCKED"
		if is_focused:
			var cursor := "DUMMY" if mode == 2 and selecting_player == 1 else "P%d" % (selecting_player + 1)
			label = label + "  /  > " + cursor if p1_locked else "> " + cursor
		if not label.is_empty():
			draw_rect(Rect2(x + 2, 120, 204, 32), Color("090f21"))
			text(Vector2(x + 14, 142), label, 16, Color("ffd78a"))
		text(Vector2(x + 16, 395), id.to_upper(), 28)
		text(Vector2(x + 16, 420), ROLES[i], 16, Color("b7c5d3"))
	text(Vector2(40, 491), "LEFT / RIGHT  SELECT     ENTER  CONFIRM     ESC  BACK     F4  MOVES", 16)
	if mode == 0:
		text(Vector2(746, 491), "F7  AI  /  " + ["EASY", "NORMAL", "HARD"][difficulty], 16, Color("ffd78a"))

func _reference_fighter() -> String:
	if screen == "fight":
		return game.state.fighters[0].id
	return ROSTER[opponent_selection if screen == "select" and selecting_player == 1 else selection]

func _draw_moves() -> void:
	draw_rect(Rect2(30,50,900,440),Color("101b2d"))
	text(Vector2(55,90),_reference_fighter().to_upper()+" / COMMAND REFERENCE",28)
	text(Vector2(55,125),"MOVE             START / ACTIVE / RECOVERY     DAMAGE",17,Color("ffd78a"))
	var row := 0
	for key in ["a","b","c","d","special","super","throw"]:
		var m: Dictionary = move_reference.moves[key]
		var name: String = key.to_upper()
		if m.get("kind") == "command_throw":
			name += " THROW"
		text(Vector2(55,158+row*27),"%-15s  %02d / %02d / %02d                 %03d" % [name,m.startup,m.active,m.recovery,m.damage],18)
		row += 1
	text(Vector2(55,370),"236+A/C SPECIAL | 236236+C SUPER | FORWARD+C THROW | C THROW TECH",16)
	text(Vector2(55,400),"AB EVADE / QUICK RISE | BC POWER | DOUBLE FORWARD RUN | TAP UP HOP",16)
	text(Vector2(55,440),"F4 / ESC CLOSE",16)

func draw_ellipse_shadow(pos: Vector2) -> void:
	draw_set_transform(pos,0,Vector2(1,0.22))
	draw_circle(Vector2.ZERO,39,Color(0,0,0,0.45))
	draw_set_transform(Vector2.ZERO)

func _stage() -> void:
	draw_rect(Rect2(0,0,960,540),Color("090f21"))
	draw_circle(Vector2(764,158),50,Color("d9bfa2"))
	for i in range(15):
		var h := 60+(i*43)%125
		draw_rect(Rect2(i*70,290-h,57,h),Color("17273b"))
		for j in range(4):
			draw_rect(Rect2(i*70+10+j*11,300-h,4,5),Color("aa815c"))
	draw_rect(Rect2(0,291,960,129),Color("102834"))
	for i in range(24):
		draw_rect(Rect2((i*137+gui_ticks/4)%960,310+(i*23)%100,20+i%5*9,2),Color("25515b"))
	for x in [90,870]:
		draw_rect(Rect2(x,170,8,253),Color("39465a"))
		draw_line(Vector2(x,170),Vector2(x+80,170),Color("39465a"),7)
		draw_rect(Rect2(x+58,170,30,6),Color("f6b56c"))
	draw_rect(Rect2(0,420,960,120),Color("243043"))
	draw_rect(Rect2(0,420,960,4),Color("bd9261"))
	for i in range(16):
		draw_line(Vector2(i*64,424),Vector2(i*84-150,540),Color("334359"),2)
	draw_line(Vector2(0,458),Vector2(960,458),Color("334359"),2)
