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
var controls = Profile.new()
var selection := 0
var opponent_selection := 1
var selecting_player := 0
var difficulty := 1
var dummy_mode := 0
var arcade_stage := 0
var show_moves := false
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
var textures: Array = []
var sheets: Array = []
var anim_frame := 0
var player := AudioStreamPlayer.new()
var fx = preload("res://ui/combat_fx.gd").new()
var flash := 0
var gui_ticks := 0
var smoke := false
var smoke_frames := 0
var replay_path := "user://replay.json"

func _ready() -> void:
	textures = []
	for id in ROSTER:
		textures.append(load("res://assets/%s.png" % id))
		sheets.append(JSON.parse_string(FileAccess.get_file_as_string("res://assets/%s.json" % id)))
	add_child(player)
	add_child(fx)
	initial = game.snapshot()
	if not DirAccess.dir_exists_absolute(OS.get_user_data_dir()):
		replay_path = "res://builds/replay.json"
		settings_path = "res://builds/controls.json"
	controls.load_profile(settings_path)
	smoke = "--smoke" in OS.get_cmdline_user_args()
	if smoke:
		var confirm := InputEventKey.new()
		confirm.physical_keycode = KEY_ENTER
		confirm.pressed = true
		_unhandled_key_input(confirm)
		assert(screen == "select")
		_unhandled_key_input(confirm)
		assert(screen == "fight")
		print("MENU_FLOW_OK")
		mode = 1
		screen = "select"
		selection = 2
		selecting_player = 0
		_unhandled_key_input(confirm)
		assert(selecting_player==1 and screen=="select")
		opponent_selection = 3
		_unhandled_key_input(confirm)
		assert(game.state.fighters[0].id=="atlas" and game.state.fighters[1].id=="nox")
		print("FOUR_ROSTER_FLOW_OK")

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
	if key == KEY_F4: show_moves = not show_moves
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
			var change := 1 if key==KEY_RIGHT else 3
			if selecting_player==0: selection = (selection+change)%4
			else: opponent_selection = (opponent_selection+change)%4
		if key == KEY_ENTER:
			if mode==0:
				opponent_selection = (selection+1)%4
				_start()
			elif selecting_player==0: selecting_player=1
			else: _start()
		if key == KEY_ESCAPE: screen = "menu"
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
	screen = "fight"

func _poll(p: int) -> Dictionary:
	return controls.sample(p)
func _attack_progress(i: int) -> float:
	var f: Dictionary = game.state.fighters[i]
	if f.state != "attack": return 0.0
	var m: Dictionary = game.data[i].moves[f.move]
	var total: int = int(m.startup) + int(m.active) + int(m.recovery)
	return clampf(float(f.move_frame) / float(maxi(1, total)), 0.0, 0.999)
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
		game.step(inputs)
		for e in game.events:
			var target: int = clampi(int(e.get("target",0)),0,1)
			var f: Dictionary = game.state.fighters[target]
			fx.emit(e,Vector2(float(f.x)/100,360+float(f.y)/100))
			if e.type in ["hit","block"]:
				player.stream = load("res://assets/%s.wav" % e.type)
				player.play()
				flash = 5
	queue_redraw()
	if smoke:
		smoke_frames += 1
		if smoke_frames == 180:
			get_viewport().get_texture().get_image().save_png("res://builds/runtime.png")
		if smoke_frames == 240:
			var expected: String = JSON.stringify(game.snapshot())
			_save_replay()
			_load_replay()
			for pair in replay: game.step(pair)
			assert(JSON.stringify(game.snapshot()) == expected)
			print("REPLAY_FILE_OK inputs=",replay.size())
			print("WINDOW_SMOKE_OK tick=",game.state.tick)
			get_tree().quit()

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
		_sprite("cinder",Vector2(690,422),1,"idle",gui_ticks,Color.WHITE,4.0)
		return
	if screen == "select":
		text(Vector2(45,100),"PLAYER %d / CHOOSE YOUR FIGHTER" % (selecting_player+1),32)
		for i in range(4):
			var x := 35+i*235
			var selected: bool = (selection if selecting_player==0 else opponent_selection)==i
			draw_rect(Rect2(x,140,220,310),Color("203446") if selected else Color("101b2d"))
			text(Vector2(x+20,190),"0%d" % (i+1),38,Color("ef6846"))
			text(Vector2(x+20,250),ROSTER[i].to_upper(),27)
			text(Vector2(x+20,285),ROLES[i],16,Color("ffd78a"))
			text(Vector2(x+20,350),"ART PENDING",15,Color("8295ac"))
			text(Vector2(x+20,405),"READY" if selected else "SELECT",19)
		text(Vector2(45,493),"LEFT / RIGHT  SELECT   ENTER CONFIRM   F4 MOVES   F7 AI: " + ["EASY","NORMAL","HARD"][difficulty],15)
		return
	for i in range(2):
		var f: Dictionary = game.state.fighters[i]
		var pos := Vector2(float(f.x)/100,420+float(f.y)/100)+fx.offset()
		draw_ellipse_shadow(Vector2(pos.x,423))
		_sprite(f.id,pos,int(f.facing),f.state,int(f.move_frame),Color("ffc4a0") if f.state=="hit" else Color.WHITE,1.0,str(f.move),_attack_progress(i))
		if debug:
			draw_rect(game.hurtbox(i),Color(0,1,0,0.2))
			draw_rect(game.hitbox(i),Color(1,0,0,0.45))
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
	if paused or game.state.over:
		draw_rect(Rect2(190,280,580,125),Color(0.02,0.03,0.08,0.95))
		var heading := "PAUSED" if paused else ("DRAW" if game.state.winner==-1 else "PLAYER %d WINS" % (game.state.winner+1))
		text(Vector2(280,333),heading,38,Color("ffd78a"))
		text(Vector2(250,374),"R REMATCH   /   ESC RESUME   /   Q MENU",17)

func _draw_moves() -> void:
	draw_rect(Rect2(30,50,900,440),Color("101b2d"))
	text(Vector2(55,90),ROSTER[selection].to_upper()+" / COMMAND REFERENCE",28)
	var definition = JSON.parse_string(FileAccess.get_file_as_string("res://characters/%s.json" % ROSTER[selection]))
	text(Vector2(55,125),"MOVE             START / ACTIVE / RECOVERY     DAMAGE",17,Color("ffd78a"))
	var row := 0
	for key in ["a","b","c","d","special","super","throw"]:
		var m: Dictionary = definition.moves[key]
		text(Vector2(55,158+row*27),"%-15s  %02d / %02d / %02d                 %03d" % [key.to_upper(),m.startup,m.active,m.recovery,m.damage],18)
		row += 1
	text(Vector2(55,370),"236+A/C SPECIAL | 236236+C SUPER | FORWARD+C THROW | C THROW TECH",16)
	text(Vector2(55,400),"AB EVADE / QUICK RISE | BC POWER | DOUBLE FORWARD RUN | TAP UP HOP",16)
	text(Vector2(55,440),"F4 CLOSE  /  F8 REBIND P1  /  SHIFT+F8 P2  /  F9 LAB DUMMY",16)

func draw_ellipse_shadow(pos: Vector2) -> void:
	draw_set_transform(pos,0,Vector2(1,0.22))
	draw_circle(Vector2.ZERO,39,Color(0,0,0,0.45))
	draw_set_transform(Vector2.ZERO)

func _sprite(id: String, pos: Vector2, facing: int, state_name: String, frame: int, tint: Color, scale_value: float = 1.0, move: String = "", progress: float = 0.0) -> void:
	var idx: int = ROSTER.find(id)
	if idx < 0: idx = 0
	var sheet_meta: Dictionary = sheets[idx]
	var clip: String = "idle"
	match state_name:
		"walk": clip = "walk"
		"run": clip = "run"
		"crouch": clip = "crouch"
		"jump": clip = "jump"
		"prejump": clip = "jump"
		"block": clip = "block"
		"hit": clip = "hit"
		"down": clip = "down"
		"evade": clip = "evade"
		"burst": clip = "burst"
	if state_name == "attack" and move != "" and sheet_meta.clips.has(move):
		clip = move
	var start: int = 0
	var count: int = 1
	if sheet_meta.clips.has(clip):
		start = int(sheet_meta.clips[clip][0])
		count = int(sheet_meta.clips[clip][1])
	var local: int = 0
	if state_name == "attack" and clip == move:
		local = clampi(int(progress * float(count)), 0, count - 1)
	elif clip in ["idle","walk","run"]:
		local = (int(frame) / 9) % count
	elif clip in ["block","hit","down","evade","burst","crouch","jump"]:
		local = clampi(int(frame) / 5, 0, count - 1)
	else:
		local = clampi(int(anim_frame_safe(frame)), 0, count - 1)
	local = (local % count + count) % count
	var index: int = start + local
	var cols: int = int(sheet_meta.cols)
	var cw: float = float(sheet_meta.cell[0])
	var ch: float = float(sheet_meta.cell[1])
	var feet: float = float(sheet_meta.feet)
	var src := Rect2(float(index % cols) * cw, float(index / cols) * ch, cw, ch)
	var origin := pos + fx.offset()
	if facing < 0:
		draw_texture_rect_region(textures[idx], Rect2(origin.x - cw / 2.0, origin.y - feet, cw, ch), Rect2(src.position.x + cw, src.position.y, -cw, ch), tint)
	else:
		draw_texture_rect_region(textures[idx], Rect2(origin.x - cw / 2.0, origin.y - feet, cw, ch), src, tint)

func anim_frame_safe(frame: int) -> int:
	return frame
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
