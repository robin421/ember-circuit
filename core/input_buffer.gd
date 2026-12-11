extends RefCounted

static func sample(f: Dictionary, raw: Dictionary, tick: int) -> void:
	var x := clampi(int(raw.get("x", 0)), -1, 1)
	var y := clampi(int(raw.get("y", 0)), -1, 1)
	var buttons := int(raw.get("buttons", 0)) & 15
	var pressed := buttons & ~int(f.previous_buttons)
	var prev_relative: int = int(f.input.get("x", 0)) * int(f.facing)
	f.pressed = pressed
	# Presses that land during hitstop still count for tech / quick rise on the next live tick.
	f.press_buffer = int(f.get("press_buffer", 0)) | pressed
	f.jump_pressed = y < 0 and int(f.input.get("y", 0)) >= 0
	f.previous_buttons = buttons
	var relative := x * int(f.facing)
	var direction := 5 + relative - y * 3
	f.history.append({"t":tick,"d":direction,"b":buttons})
	while f.history.size() > 45:
		f.history.pop_front()
	if pressed != 0:
		var move := ""
		if _chord(f, pressed, tick):
			move = "evade"
		elif pressed & 8 and int(f.get("meter", 0)) >= 2000 and motion(f.history, [2,3,6,2,3,6], DOUBLE_MOTION_WINDOW, tick):
			move = "climax"
		elif pressed & 4 and int(f.get("meter", 0)) >= 1000 and motion(f.history, [2,3,6,2,3,6], DOUBLE_MOTION_WINDOW, tick):
			move = "super"
		elif pressed & 5 and qcf_motion(f.history, tick):
			move = "special_alt" if pressed & 4 else "special"
		elif pressed & 5 and qcb_motion(f.history, tick):
			move = "special_3"
		else:
			for i in range(4):
				if pressed & (1 << i):
					move = ["a","b","c","d"][i]
		f.command = {"move":move,"expires":tick+8}
		if move == "evade":
			f.command.x = x
		var ticks: Array = f.get("press_ticks", [-99, -99, -99, -99])
		for bit in range(4):
			if pressed & (1 << bit):
				ticks[bit] = tick
		f.press_ticks = ticks
	elif y == 0 and relative == -1 and prev_relative != -1 and backdash_motion(f.history, tick):
		f.command = {"move": "backdash", "expires": tick + 6}
	f.input = {"x":x,"y":y,"buttons":buttons}

# Roll = LP + LK pressed together or within CHORD_WINDOW ticks; holding one and pressing the other later is two normals.
const CHORD_WINDOW = 3
# Two separate quarter-circle specials must not merge into a super: the double motion has to fit in 24 ticks,
# and supers are only read when affordable (otherwise the same input stays a special).
const DOUBLE_MOTION_WINDOW = 24

static func _chord(f: Dictionary, pressed: int, tick: int) -> bool:
	if pressed & 3 == 3:
		return true
	var ticks: Array = f.get("press_ticks", [-99, -99, -99, -99])
	if pressed & 1 and tick - int(ticks[1]) <= CHORD_WINDOW:
		return true
	if pressed & 2 and tick - int(ticks[0]) <= CHORD_WINDOW:
		return true
	return false

static func motion(history: Array, sequence: Array, max_age: int = 26, tick: int = -1) -> bool:
	var compressed: Array = []
	for sample_data in history:
		if tick >= 0 and int(sample_data.t) < tick - max_age:
			continue
		var d := int(sample_data.d)
		if d != 5 and (compressed.is_empty() or compressed.back() != d):
			compressed.append(d)
	if compressed.size() < sequence.size():
		return false
	return compressed.slice(compressed.size()-sequence.size()) == sequence

static func qcf_motion(history: Array, tick: int) -> bool:
	return motion(history, [2, 3, 6], 24, tick) or motion(history, [2, 6], 8, tick)

static func qcb_motion(history: Array, tick: int) -> bool:
	return motion(history, [2, 1, 4], 24, tick) or motion(history, [2, 4], 8, tick)

static func backdash_motion(history: Array, tick: int) -> bool:
	return _double_tap(history, tick, 4)

static func _double_tap(history: Array, tick: int, dir_code: int) -> bool:
	var stage := 0
	for idx in range(history.size() - 1, -1, -1):
		var s: Dictionary = history[idx]
		if tick >= 0 and int(s.t) < tick - 16:
			break
		var d: int = int(s.d)
		if stage == 0:
			if d == dir_code:
				stage = 1
			else:
				return false
		elif stage == 1:
			if d == dir_code:
				continue
			elif d == 5:
				stage = 2
			else:
				return false
		elif stage == 2:
			if d == 5:
				continue
			elif d == dir_code:
				return true
			else:
				return false
	return false
