extends SceneTree

const Combat = preload("res://core/combat.gd")
const H = preload("res://tests/helpers.gd")
const NEUTRAL := {"x":0,"y":0,"buttons":0}
var failures := 0

func _initialize() -> void:
	_roll()
	_stances()
	print("ROLL_STANCES_QA failures=",failures)
	quit(1 if failures else 0)

func _roll() -> void:
	for direction in [1,-1]:
		var spawn := H.spawn(85) if direction == 1 else [H.spawn(85)[1], H.spawn(85)[0]]
		var game = Combat.new(["cinder","vale"],{"spawn":spawn})
		var mover: Dictionary = game.state.fighters[0]
		var foe: Dictionary = game.state.fighters[1]
		var initial: int = mover.x
		game.step([{"buttons":1},NEUTRAL])
		game.step([{"buttons":3},NEUTRAL])
		_require(mover.state == "evade","near-simultaneous chord rolls during light startup")
		var cross := false
		for tick in range(16):
			game.step([NEUTRAL,NEUTRAL])
			for event in game.events:
				if event.type == "roll_cross":
					cross = true
		_require(cross and (mover.x-foe.x)*direction>0,"roll passes through from either direction")
		_require(foe.facing==direction,"opponent turns after the side swap")
		var copy = Combat.new()
		copy.restore(JSON.parse_string(JSON.stringify(game.snapshot())))
		for tick in range(12):
			game.step([NEUTRAL,NEUTRAL])
			copy.step([NEUTRAL,NEUTRAL])
		_require(game.snapshot()==copy.snapshot(),"in-roll snapshot preserves side and motion")
		_require(mover.facing==-direction and abs(mover.x-initial)>14000 and mover.invulnerable==0,"roll recovers facing the correct side (%d)" % abs(mover.x-initial))
		var old_x: int = mover.x
		game.step([{"x":direction,"buttons":3},NEUTRAL])
		_require(game.events.any(func(e): return e.type=="roll_start" and e.back),"holding away selects backward roll")
		for tick in range(16): game.step([NEUTRAL,NEUTRAL])
		_require((mover.x-old_x)*direction>=12000,"back roll moves away (%d)" % ((mover.x-old_x)*direction))
	var game = Combat.new(["cinder","vale"],{"spawn":[44,124]})
	game.step([{"x":-1,"buttons":3},NEUTRAL])
	for tick in range(37): game.step([NEUTRAL,NEUTRAL])
	_require(game.state.fighters[0].x==Combat.STAGE_LEFT and game.state.fighters[1].x - game.state.fighters[0].x >= Combat.PUSHBOX,"roll respects wall and separates after recovery")

func _stances() -> void:
	var game = H.game(["cinder","vale"],90)
	var fighter: Dictionary = game.state.fighters[0]
	game.step([{"y":1,"buttons":1},NEUTRAL])
	_require(fighter.move=="crouch_a" and game.hurtbox(0).size.y==float(Combat.CROUCH_HEIGHT),"crouch light has a lower profile")
	for tick in range(6): game.step([NEUTRAL,NEUTRAL])
	_require(game.state.fighters[1].hp < int(game.state.fighters[1].max_hp),"crouch light can connect")
	game = H.game(["cinder","vale"],90)
	game.step([{"x":1,"y":1,"buttons":4},NEUTRAL])
	_require(game.state.fighters[0].move=="crouch_c","crouch heavy takes priority over forward throw")
	for tick in range(16): game.step([NEUTRAL,{"y":1}])
	_require(game.state.fighters[1].hp < int(game.state.fighters[1].max_hp),"crouch heavy hits a crouching opponent")
	for button in [1,4]:
		game = H.game(["cinder","vale"],110)
		for tick in range(5): game.step([{"y":-1} if tick==0 else NEUTRAL,NEUTRAL])
		game.step([{"buttons":button},NEUTRAL])
		var id := "air_a" if button==1 else "air_c"
		_require(game.state.fighters[0].move==id,"jump has independent " + id)
		var hit := false
		var landed := false
		for tick in range(80):
			game.step([NEUTRAL,{"x":1,"y":1}])
			for event in game.events:
				if event.type=="hit" and event.target==1 and event.move==id:
					hit = true
			var jumper: Dictionary = game.state.fighters[0]
			if jumper.y==0:
				landed = true
				_require(jumper.move=="","air attack cannot carry a hitbox onto the floor")
				break
		_require(hit and landed,"air %s is an overhead that beats crouching guard and lands" % id)
	game = Combat.new(["cinder","vale"],{"spawn":[400,900]})
	game.state.fighters[0].y = -100
	game.state.fighters[0].vy = 130
	game.state.fighters[0].move = "air_c"
	game.state.fighters[0].state = "attack"
	game.step([{"buttons":1},NEUTRAL])
	_require(game.state.fighters[0].action_timer==9 and game.state.fighters[0].state=="land" and not game.hitbox(0).has_area(),"landing starts heavy recovery before a new attack")

func _require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
