extends SceneTree

const Combat = preload("res://core/combat.gd")
const Tutorial = preload("res://ui/tutorial.gd")
const Main = preload("res://scenes/main.tscn")
const Profile = preload("res://ui/input_profile.gd")
const NEUTRAL := {"x":0,"y":0,"buttons":0}
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_check_keyboard()
	_check_latch_input()
	_check_shield(1, true)
	_check_shield(2, false)
	_check_showcase_moves()
	var game = Combat.new(["nox","cinder"],{"spawn":[512,588]})
	_motion(game,4)
	_require(game.state.fighters[0].move=="special_alt","236+C has its own command")
	var start: int = game.state.fighters[0].x
	for tick in range(5): game.step([NEUTRAL,NEUTRAL])
	_require(game.state.fighters[0].x < start,"Nox hook steps back")
	game = Combat.new(["nox","cinder"],{"spawn":[512,588]})
	_motion(game,1)
	for tick in range(20): game.step([NEUTRAL,NEUTRAL])
	_require(game.state.fighters[1].hp == int(game.state.fighters[1].max_hp),"Nox long sweep has a dead zone")
	game = Combat.new(["vale","cinder"],{"spawn":[512,600]})
	_motion(game,4)
	var guarded := false
	var punishable := false
	for tick in range(70):
		game.step([NEUTRAL,{"x":1,"y":1}])
		for event in game.events:
			if event.type == "block": guarded = true
		if guarded and game.state.fighters[1].stun == 0 and game.state.hitstop == 0:
			punishable = game.state.fighters[0].state == "attack"
			break
	_require(guarded and punishable,"Vale slide is punishable on block")
	game = Combat.new(["atlas","vale"],{"spawn":[512,590]})
	_motion(game,1)
	for tick in range(15): game.step([NEUTRAL,{"y":-1} if tick==0 else NEUTRAL])
	_require(game.state.fighters[1].hp == int(game.state.fighters[1].max_hp),"Atlas command throw can be jumped")
	_check_tutorial()
	print("WEAPON_TUTORIAL_QA failures=",failures)
	quit(1 if failures else 0)

func _check_keyboard() -> void:
	var controls = Profile.new()
	_require(Profile.LABELS[5] == "轻腿" and Profile.LABELS[7] == "重腿", "J/K labels match light and heavy kick")
	for row in [[KEY_U,1,4],[KEY_I,4,6],[KEY_J,2,5],[KEY_K,8,7]]:
		var key: int = row[0]
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = true
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		_require(controls.sample(0).buttons == row[1],"physical input " + OS.get_keycode_string(key))
		_require(controls.key_label(0,row[2]) == OS.get_keycode_string(key),"label matches input")
		event = event.duplicate()
		event.pressed = false
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	for row in [[KEY_W,0,-1],[KEY_A,-1,0],[KEY_S,0,1],[KEY_D,1,0]]:
		var event := InputEventKey.new()
		event.physical_keycode = row[0]
		event.keycode = row[0]
		event.pressed = true
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		var sampled: Dictionary = controls.sample(0)
		_require(sampled.x==row[1] and sampled.y==row[2],"WASD physical direction")
		event = event.duplicate()
		event.pressed = false
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	var path := "res://builds/qa-controls-%d.json" % Time.get_ticks_usec()
	_store_controls(path,[Profile.LEGACY_P1, Profile.LEGACY_P2])
	controls.load_profile(path)
	_require(controls.bindings[0]==Profile.DEFAULT_BINDINGS[0] and controls.bindings[0].size()==8,"oldest default P1 migrates to 8-key UIJK")
	_require(controls.bindings[1]==Profile.DEFAULT_BINDINGS[1],"old P2 numpad default migrates to the mirrored 4/5 over 1/2 grid")
	var customized: Array = Profile.LEGACY_P1.duplicate()
	customized[2] = KEY_T
	_store_controls(path,[customized, Profile.DEFAULT_BINDINGS[1]])
	controls.load_profile(path)
	_require(controls.bindings[0]==customized,"custom 8-key bindings stay intact")
	var eleven: Array = Profile.DEFAULT_BINDINGS[0].duplicate()
	eleven[4] = KEY_G
	eleven.append_array([KEY_Y, KEY_H, KEY_T])
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"version":3,"bindings":[eleven, Profile.LEGACY_P2 + [KEY_KP_3, KEY_KP_6, KEY_KP_0]]}))
	file = null
	controls.load_profile(path)
	_require(controls.bindings[0]==eleven.slice(0, 8) and controls.bindings[1]==Profile.DEFAULT_BINDINGS[1],"v1.3 11-key profile drops Y/H/T and keeps custom keys")
	controls.bindings[1] = Profile.LEGACY_P2.duplicate()
	controls.save_profile(path)
	controls.load_profile(path)
	_require(controls.bindings[1]==Profile.LEGACY_P2,"a v4 profile that deliberately uses the old P2 layout is not migrated again")
	DirAccess.remove_absolute(path)

func _store_controls(path: String, rows: Array) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(rows))

func _check_latch_input() -> void:
	var controls = Profile.new()
	# Fast tap latched before sample() must survive even when key is no longer physically held
	controls.latch_key(KEY_U)
	var first: Dictionary = controls.sample(0)
	var second: Dictionary = controls.sample(0)
	_require(first.buttons == 1 and first.keys().size() == 3 and second.buttons == 0, "fast button tap is latched for next physics tick and cleared")
	controls.latch_key(KEY_KP_5)
	_require(controls.sample(1).buttons == 4, "P2 numpad 5 is heavy punch")
	for key in [KEY_O, KEY_P, KEY_L, KEY_Y, KEY_H, KEY_T, KEY_KP_7, KEY_KP_3]:
		controls.latch_key(key)
		var res: Dictionary = controls.sample(0)
		var res2: Dictionary = controls.sample(1)
		_require(res.keys().size() == 3 and res.buttons == 0 and res2.buttons == 0, "removed key %s produces no input" % OS.get_keycode_string(key))

func _motion(game, button: int) -> void:
	for input in [{"y":1},{"x":1,"y":1},{"x":1,"buttons":button}]:
		game.step([input,NEUTRAL])

func _check_showcase_moves() -> void:
	var game = Combat.new(["cinder","vale"],{"spawn":[512,592]})
	_motion(game,1)
	for tick in range(12): game.step([NEUTRAL,NEUTRAL])
	_require(game.state.fighters[1].vy < 0 and game.state.fighters[1].hp < int(game.state.fighters[1].max_hp),
		"rising axe launches an opponent")
	game = Combat.new(["vale","cinder"],{"spawn":[512,600]})
	_motion(game,1)
	var hits := 0
	for tick in range(45):
		game.step([NEUTRAL,NEUTRAL])
		for event in game.events:
			if event.type == "hit" and event.target == 1:
				hits += 1
	_require(hits == 1,"advancing spin hits only once per activation")
	game = _start_wave(650)
	_require(game.state.waves.size()==1 and game.state.fighters[1].hp == int(game.state.fighters[1].max_hp),"blade wave travels before reaching target")
	var copy = Combat.new()
	copy.restore(JSON.parse_string(JSON.stringify(game.snapshot())))
	for tick in range(22):
		game.step([NEUTRAL,NEUTRAL])
		copy.step([NEUTRAL,NEUTRAL])
	_require(game.state.waves.is_empty() and game.state.fighters[1].hp < int(game.state.fighters[1].max_hp),"blade wave hits and expires once")
	_require(game.snapshot()==copy.snapshot(),"in-flight blade wave survives snapshot restore")
	game = _start_wave(780)
	for tick in range(22): game.step([NEUTRAL,NEUTRAL])
	_require(game.state.waves.is_empty() and game.state.fighters[1].hp == int(game.state.fighters[1].max_hp),"blade wave has a short maximum travel range")

func _start_wave(opponent_x: int):
	var game = Combat.new(["nox","cinder"],{"training":true,"spawn":[512,round(640 + (opponent_x - 480) * 1.6)]})
	for input in [{"y":1},{"x":1,"y":1},{"x":1},{"y":1},{"x":1,"y":1},{"x":1,"buttons":4}]:
		game.step([input,NEUTRAL])
	for tick in range(13): game.step([NEUTRAL,NEUTRAL])
	return game

func _check_shield(button: int, should_defend: bool) -> void:
	var game = Combat.new(["cinder","cinder"],{"spawn":[512,588]})
	game.step([{"y":1},{"y":1 if button == 2 else 0,"buttons":button}])
	game.step([{"x":1,"y":1},NEUTRAL])
	game.step([{"x":1,"buttons":4},NEUTRAL])
	var defended := false
	for tick in range(10):
		game.step([NEUTRAL,NEUTRAL])
		for event in game.events:
			if event.type == "shield": defended = true
	_require(defended == should_defend and (game.state.fighters[0].hp == int(game.state.fighters[0].max_hp)) == should_defend,"shield timing and low bypass")

func _check_tutorial() -> void:
	var main = Main.instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	main._smoke_key(KEY_S)
	_require(main.menu_choice==1,"S navigates the main menu down")
	main._smoke_key(KEY_W)
	_require(main.menu_choice==0,"W navigates the main menu up")
	main._smoke_key(KEY_ENTER)
	_require(main.screen == "tutorial","tutorial is first entry")
	var incomplete: Array = preload("res://tests/tutorial_driver.gd").finish(main)
	_require(incomplete.is_empty(),"all tutorial lessons pass with real input: " + str(incomplete))
	_require(main.tutorial.done(),"all lessons reach end")
	main._smoke_key(KEY_ENTER)
	_require(main.screen == "select" and main.mode==0,"tutorial offers arcade path")
	main._smoke_key(KEY_ESCAPE)
	main.choose_mode(0)
	main._smoke_key(KEY_TAB)
	main._smoke_key(KEY_R)
	_require(main.tutorial.lesson==1 and main.game.state.tick == 0,"skip and retry")
	main.tutorial.lesson = 3
	main.controls.bindings[0][0] = KEY_F
	var prompt: Array = main.tutorial.prompt(main.controls,-1)
	_require("↙" in prompt[0] and "F" in prompt[1],"left-facing prompt picks the current remapped key")
	main.tutorial.lesson = 6
	main.tutorial.task = 0
	main.game = main.tutorial.restart()
	main.tutorial.observe(main.game.state,[
		{"type":"move_start","target":0,"move":"special","cancelled_from":""},
		{"type":"hit","target":1,"move":"special"},
	])
	_require(not main.tutorial.passed(),"raw special does not qualify as a hit-confirm combo")
	var previous: Array = main.controls.bindings.duplicate(true)
	main._smoke_key(KEY_F8)
	main._smoke_key(KEY_Y)
	main._smoke_key(KEY_ESCAPE)
	_require(main.controls.bindings == previous,"cancelling a partial rebind preserves controls")
	main.free()

func _require(test: bool, message: String) -> void:
	if not test:
		failures += 1
		push_error(message)
