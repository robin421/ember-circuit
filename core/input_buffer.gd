extends RefCounted

static func sample(f: Dictionary, raw: Dictionary, tick: int) -> void:
	var x := clampi(int(raw.get("x", 0)), -1, 1)
	var y := clampi(int(raw.get("y", 0)), -1, 1)
	var buttons := int(raw.get("buttons", 0)) & 15
	var pressed := buttons & ~int(f.previous_buttons)
	f.pressed = pressed
	f.jump_pressed = y < 0 and int(f.input.get("y", 0)) >= 0
	f.previous_buttons = buttons
	var relative := x * int(f.facing)
	var direction := 5 + relative - y * 3
	f.history.append({"t":tick,"d":direction,"b":buttons})
	while f.history.size() > 45:
		f.history.pop_front()
	if pressed != 0:
		var move := ""
		if buttons & 3 == 3:
			move = "evade"
		elif buttons & 6 == 6:
			move = "burst"
		elif pressed & 4 and motion(f.history, [2,3,6,2,3,6]):
			move = "super"
		elif pressed & 5 and motion(f.history, [2,3,6]):
			move = "special_alt" if pressed & 4 else "special"
		else:
			for i in range(4):
				if pressed & (1 << i):
					move = ["a","b","c","d"][i]
		f.command = {"move":move,"expires":tick+6}
		if move == "evade":
			f.command.x = x
	f.input = {"x":x,"y":y,"buttons":buttons}

static func motion(history: Array, sequence: Array) -> bool:
	var compressed: Array = []
	for sample_data in history:
		var d := int(sample_data.d)
		if d != 5 and (compressed.is_empty() or compressed.back() != d):
			compressed.append(d)
	if compressed.size() < sequence.size():
		return false
	return compressed.slice(compressed.size()-sequence.size()) == sequence
