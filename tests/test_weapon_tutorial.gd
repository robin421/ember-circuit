extends SceneTree

const Combat = preload("res://core/combat.gd")
const Tutorial = preload("res://ui/tutorial.gd")
const Main = preload("res://scenes/main.tscn")
const NEUTRAL := {"x":0,"y":0,"buttons":0}
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_check_shield(1, true)
	_check_shield(2, false)
	_check_showcase_moves()
	var game = Combat.new(["nox","cinder"],{"spawn":[400,443]})
	_motion(game,4)
	_require(game.state.fighters[0].move=="special_alt","236+C has its own command")
	var start: int = game.state.fighters[0].x
	for tick in range(5): game.step([NEUTRAL,NEUTRAL])
	_require(game.state.fighters[0].x < start,"Nox hook steps back")
	game = Combat.new(["nox","cinder"],{"spawn":[400,443]})
	_motion(game,1)
	for tick in range(20): game.step([NEUTRAL,NEUTRAL])
	_require(game.state.fighters[1].hp==1000,"Nox long sweep has a dead zone")
	game = Combat.new(["vale","cinder"],{"spawn":[400,455]})
	_motion(game,4)
	var guarded := false
	for tick in range(36):
		game.step([NEUTRAL,{"x":1,"y":1}])
		for event in game.events:
			if event.type == "block": guarded = true
	_require(guarded and game.state.fighters[0].state == "attack" and game.state.fighters[1].stun == 0,"Vale slide is punishable on block")
	game = Combat.new(["atlas","vale"],{"spawn":[400,449]})
	_motion(game,1)
	for tick in range(15): game.step([NEUTRAL,{"y":-1} if tick==0 else NEUTRAL])
	_require(game.state.fighters[1].hp==920,"Atlas command throw can be jumped")
	_check_tutorial()
	print("WEAPON_TUTORIAL_QA failures=",failures)
	quit(1 if failures else 0)

func _motion(game, button: int) -> void:
	for input in [{"y":1},{"x":1,"y":1},{"x":1,"buttons":button}]:
		game.step([input,NEUTRAL])

func _check_showcase_moves() -> void:
	var game = Combat.new(["cinder","vale"],{"spawn":[400,450]})
	_motion(game,1)
	for tick in range(12): game.step([NEUTRAL,NEUTRAL])
	_require(game.state.fighters[1].vy < 0 and game.state.fighters[1].hp < 920,
		"rising axe launches an opponent")
	game = Combat.new(["vale","cinder"],{"spawn":[400,455]})
	_motion(game,1)
	var hits := 0
	for tick in range(45):
		game.step([NEUTRAL,NEUTRAL])
		for event in game.events:
			if event.type == "hit" and event.target == 1:
				hits += 1
	_require(hits == 1,"advancing spin hits only once per activation")
	game = _start_wave(650)
	_require(game.state.waves.size()==1 and game.state.fighters[1].hp==1000,"blade wave travels before reaching target")
	var copy = Combat.new()
	copy.restore(JSON.parse_string(JSON.stringify(game.snapshot())))
	for tick in range(22):
		game.step([NEUTRAL,NEUTRAL])
		copy.step([NEUTRAL,NEUTRAL])
	_require(game.state.waves.is_empty() and game.state.fighters[1].hp < 1000,"blade wave hits and expires once")
	_require(game.snapshot()==copy.snapshot(),"in-flight blade wave survives snapshot restore")
	game = _start_wave(780)
	for tick in range(22): game.step([NEUTRAL,NEUTRAL])
	_require(game.state.waves.is_empty() and game.state.fighters[1].hp==1000,"blade wave has a short maximum travel range")

func _start_wave(opponent_x: int):
	var game = Combat.new(["nox","cinder"],{"training":true,"spawn":[400,opponent_x]})
	for input in [{"y":1},{"x":1,"y":1},{"x":1},{"y":1},{"x":1,"y":1},{"x":1,"buttons":4}]:
		game.step([input,NEUTRAL])
	for tick in range(13): game.step([NEUTRAL,NEUTRAL])
	return game

func _check_shield(button: int, should_defend: bool) -> void:
	var game = Combat.new(["cinder","cinder"],{"spawn":[400,445]})
	game.step([{"y":1},{"buttons":button}])
	game.step([{"x":1,"y":1},NEUTRAL])
	game.step([{"x":1,"buttons":4},NEUTRAL])
	var defended := false
	for tick in range(10):
		game.step([NEUTRAL,NEUTRAL])
		for event in game.events:
			if event.type == "shield": defended = true
	_require(defended == should_defend and (game.state.fighters[0].hp==1000) == should_defend,"shield timing and low bypass")

func _check_tutorial() -> void:
	var main = Main.instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	main._smoke_key(KEY_ENTER)
	_require(main.screen == "tutorial","tutorial is first entry")
	var incomplete: Array = preload("res://tests/tutorial_driver.gd").finish(main)
	_require(incomplete.is_empty(),"six tutorial lessons pass with real input: " + str(incomplete))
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
	main.free()

func _require(test: bool, message: String) -> void:
	if not test:
		failures += 1
		push_error(message)
