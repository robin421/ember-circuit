extends RefCounted

const NEUTRAL := {"x":0,"y":0,"buttons":0}
const AI = preload("res://characters/ai.gd")

static func finish(main) -> Array[String]:
	var tutorial = main.tutorial
	var incomplete: Array[String] = []
	for lesson in range(tutorial.TITLES.size()):
		var rhythm := 0
		var motion_step := 0
		var previous: String = tutorial.target()
		for tick in range(7200 if tutorial.target()=="fight" else 750):
			if tutorial.passed() or tutorial.failed: break
			var goal: String = tutorial.target()
			if goal != previous:
				rhythm = 0
				previous = goal
			var game = main.game
			var fighter: Dictionary = game.state.fighters[0]
			var foe: Dictionary = game.state.fighters[1]
			var x: int = fighter.facing
			var distance := absi(int(fighter.x - foe.x))
			var input: Dictionary = NEUTRAL
			match goal:
				"left": input = {"x":-1}
				"right": input = {"x":1}
				"jump": input = {"y":-1} if rhythm == 0 else NEUTRAL
				"crouch": input = {"y":1}
				"a", "b", "c", "d":
					var button: int = [1,2,4,8][["a","b","c","d"].find(goal)]
					input = {"x":x} if distance > 7680 else {"buttons":button if rhythm%2==0 else 0}
				"mid", "low", "block":
					input = {"x":-x,"y":0 if goal=="mid" else 1} if foe.state=="attack" or fighter.state=="block" else NEUTRAL
				"special", "special_alt", "super":
					var sequence := [{"y":1},{"x":x,"y":1},{"x":x}]
					if goal == "super": sequence += sequence.duplicate(true)
					sequence[-1] = {"x":x,"buttons":1 if goal=="special" else 4}
					input = sequence[rhythm] if rhythm < sequence.size() else NEUTRAL
				"punish":
					if foe.state == "attack" and foe.move == "crouch_d" and fighter.state == "idle":
						input = {"buttons":4 if rhythm%2==0 else 0}
					elif fighter.state == "block":
						input = {"x":-x,"y":1}
					else:
						input = {"x":-x,"y":1} if foe.state == "attack" else NEUTRAL
				"confirm":
					if fighter.state == "attack" and fighter.move == "a" and fighter.confirmed and motion_step < 3:
						input = [{"y":1},{"x":x,"y":1},{"x":x,"buttons":1}][motion_step]
						motion_step += 1
					elif fighter.state == "idle" or fighter.state == "walk":
						motion_step = 0
						input = {"x":x} if distance > 9120 else {"buttons":1 if rhythm%2==0 else 0}
				"throw":
					input = {"x":x,"buttons":4 if rhythm%2==0 else 0}
				"tech":
					input = {"buttons":4} if fighter.state=="thrown" and int(fighter.throw_tech_window) == 4 else NEUTRAL
				"crouch_a","crouch_c":
					input = {"x":x} if distance > 9440 else {"y":1,"buttons":(1 if goal=="crouch_a" else 4) if rhythm%2==0 else 0}
				"air_a","air_c":
					if fighter.state=="idle" or fighter.state=="walk":
						input = {"x":x} if distance > 9920 else {"y":-1}
					elif fighter.state=="jump":
						input = {"buttons":1 if goal=="air_a" else 4}
				"roll_cross":
					input = {"x":x} if distance > 9600 else {"buttons":3 if rhythm%2==0 else 0}
				"roll_back":
					input = {"x":-x,"buttons":3 if fighter.state!="evade" and rhythm%2==0 else 0}
				"fight":
					input = AI.input_for(game.state,0,2,game.data)
			main._step_lesson(input)
			rhythm += 1
		if not tutorial.passed():
			incomplete.append("%d / %s" % [lesson + 1,tutorial.target()])
			main._smoke_key(KEY_TAB)
		else:
			main._smoke_key(KEY_ENTER)
	return incomplete
