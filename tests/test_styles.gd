extends SceneTree

const Combat = preload("res://core/combat.gd")
const NEUTRAL := {"x":0,"y":0,"buttons":0}
var failures := 0

func _initialize() -> void:
	_check_cinder()
	_check_vale()
	_check_atlas()
	_check_nox()
	print("STYLE_QA failures=",failures)
	quit(1 if failures else 0)

func _check_cinder() -> void:
	var game = Combat.new(["cinder","vale"],{"spawn":[400,448]})
	var shield := false
	for tick in range(20):
		game.step([{"buttons":4 if tick==0 else 0},{"buttons":1 if tick==2 else 0}])
		shield = shield or game.events.any(func(event): return event.type=="shield")
	_require(shield and game.state.fighters[0].hp == 1000,"Cinder shoulder braces against an incoming mid")
	game = Combat.new(["cinder","vale"],{"spawn":[400,448]})
	for tick in range(14):
		game.step([{"buttons":4 if tick==0 else 0},{"buttons":2 if tick==1 else 0}])
	_require(game.state.fighters[0].hp < 1000,"low attack bypasses the shoulder guard")

func _check_vale() -> void:
	var game = Combat.new(["vale","cinder"],{"spawn":[400,445]})
	game.step([{"y":1,"buttons":1},NEUTRAL])
	for tick in range(3): game.step([{"y":1},NEUTRAL])
	game.step([{"y":1,"buttons":4},NEUTRAL])
	var cancelled := false
	for tick in range(15):
		game.step([{"y":1},NEUTRAL])
		cancelled = cancelled or game.events.any(func(event):
			return event.type=="move_start" and event.move=="crouch_c" and event.cancelled_from=="crouch_a")
	_require(cancelled,"Vale converts crouching light into crouching heavy")

func _check_atlas() -> void:
	var game = Combat.new(["atlas","vale"],{"spawn":[400,470]})
	game.step([{"buttons":4},NEUTRAL])
	for tick in range(12): game.step([NEUTRAL,NEUTRAL])
	_require(game.state.fighters[1].state=="down" and game.state.fighters[1].hp<920,"Atlas heavy knocks grounded opponent down")
	game = Combat.new(["atlas","vale"],{"spawn":[400,443]})
	game.step([{"buttons":4},{"x":1}])
	for tick in range(12): game.step([NEUTRAL,{"x":1}])
	_require(game.state.fighters[1].state!="down" and game.state.fighters[1].hp==920,"a blocked Atlas heavy cannot knock down")

func _check_nox() -> void:
	for spawn in [445,545]:
		var game = Combat.new(["nox","cinder"],{"spawn":[400,spawn]})
		game.step([{"buttons":4},NEUTRAL])
		for tick in range(22): game.step([NEUTRAL,NEUTRAL])
		_require((game.state.fighters[1].hp<1000) == (spawn>500),"Nox point thrust rewards range and has a close blind spot")

func _require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
