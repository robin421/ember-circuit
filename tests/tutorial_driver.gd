extends RefCounted

const NEUTRAL := {"x":0,"y":0,"buttons":0}

static func finish(main) -> Array[String]:
	var tutorial = main.tutorial
	var incomplete: Array[String] = []
	for lesson in range(6):
		var rhythm := 0
		var previous: String = tutorial.target()
		for tick in range(750):
			if tutorial.passed(): break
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
				"walk": input = {"x":x}
				"jump": input = {"y":-1} if rhythm == 0 else NEUTRAL
				"a", "c":
					input = {"x":x} if distance > 4800 else {"buttons":(1 if goal=="a" else 4) if rhythm%2==0 else 0}
				"mid", "low", "block":
					input = {"x":-x,"y":1 if goal=="low" else 0} if foe.state=="attack" or fighter.state=="block" else NEUTRAL
				"special", "special_alt", "super":
					var sequence := [{"y":1},{"x":x,"y":1},{"x":x}]
					if goal == "super": sequence += sequence.duplicate(true)
					sequence[-1] = {"x":x,"buttons":1 if goal=="special" else 4}
					input = sequence[rhythm] if rhythm < sequence.size() else NEUTRAL
				"punish":
					input = {"x":x} if distance > 5600 else {"buttons":1 if rhythm%2==0 else 0}
			main._step_lesson(input)
			rhythm += 1
		if not tutorial.passed():
			incomplete.append("%d / %s" % [lesson + 1,tutorial.target()])
			main._smoke_key(KEY_TAB)
		else:
			main._smoke_key(KEY_ENTER)
	return incomplete
