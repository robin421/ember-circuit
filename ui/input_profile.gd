extends RefCounted
const DEFAULT_BINDINGS = [
	[KEY_A,KEY_D,KEY_W,KEY_S,KEY_U,KEY_J,KEY_I,KEY_K,KEY_Y,KEY_H,KEY_T],
	[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_KP_1,KEY_KP_2,KEY_KP_4,KEY_KP_5,KEY_KP_3,KEY_KP_6,KEY_KP_0],
]
const LEGACY_P1 = [KEY_A,KEY_D,KEY_W,KEY_S,KEY_J,KEY_K,KEY_U,KEY_I]
const LABELS = ["左移","右移","跳跃","蹲下","轻拳","轻腿","重拳","重腿","招牌投","远程招","挑衅"]
const DISPLAY_ORDER = [2,0,3,1,4,6,5,7,8,9,10]
var bindings: Array = DEFAULT_BINDINGS.duplicate(true)
var latched_buttons: Array[int] = [0, 0]
var latched_jump: Array[bool] = [false, false]
var latched_cheat: Array[int] = [0, 0]
var latched_macro: Array[int] = [0, 0]

func clear_latches() -> void:
	latched_buttons = [0, 0]
	latched_jump = [false, false]
	latched_cheat = [0, 0]
	latched_macro = [0, 0]

func latch_key(key: int, allow_cheat: bool = false) -> void:
	for p in range(2):
		var keys: Array = bindings[p]
		if key == int(keys[2]):
			latched_jump[p] = true
		for i in range(4):
			if key == int(keys[i + 4]):
				latched_buttons[p] |= 1 << i
		if keys.size() >= 11:
			if key == int(keys[8]):
				latched_macro[p] = 1
			elif key == int(keys[9]):
				latched_macro[p] = 2
			elif key == int(keys[10]):
				latched_macro[p] = 3
	if allow_cheat:
		match key:
			KEY_O: latched_cheat[0] = 1
			KEY_P: latched_cheat[0] = 2
			KEY_L: latched_cheat[0] = 3
			KEY_KP_7: latched_cheat[1] = 1
			KEY_KP_8: latched_cheat[1] = 2
			KEY_KP_9: latched_cheat[1] = 3

func sample(p: int) -> Dictionary:
	var keys: Array = bindings[p]
	var x := int(Input.is_physical_key_pressed(keys[1]))-int(Input.is_physical_key_pressed(keys[0]))
	var y := int(Input.is_physical_key_pressed(keys[3]))-int(Input.is_physical_key_pressed(keys[2]))
	var buttons := 0
	for i in range(4):
		if Input.is_physical_key_pressed(keys[i+4]): buttons |= 1 << i
	if latched_buttons[p] != 0:
		buttons |= latched_buttons[p]
		latched_buttons[p] = 0
	if latched_jump[p]:
		y = -1
		latched_jump[p] = false
	var cheat_id: int = latched_cheat[p]
	latched_cheat[p] = 0
	var macro_id: int = latched_macro[p]
	latched_macro[p] = 0
	var pads := Input.get_connected_joypads()
	if pads.size()>p:
		var pad: int = pads[p]
		var ax := Input.get_joy_axis(pad,JOY_AXIS_LEFT_X)
		var ay := Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y)
		if absf(ax)>0.3: x=1 if ax>0 else -1
		if absf(ay)>0.3: y=1 if ay>0 else -1
		if Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_LEFT): x=-1
		if Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_RIGHT): x=1
		if Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_UP): y=-1
		if Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_DOWN): y=1
		for i in range(4):
			if Input.is_joy_button_pressed(pad,[JOY_BUTTON_X,JOY_BUTTON_A,JOY_BUTTON_Y,JOY_BUTTON_B][i]): buttons |= 1 << i
	var result := {"x":x,"y":y,"buttons":buttons}
	if cheat_id > 0:
		result["cheat"] = cheat_id
	if macro_id > 0:
		result["macro"] = macro_id
	return result

func save_profile(path: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file: file.store_string(JSON.stringify({"version":3,"bindings":bindings}))

func load_profile(path: String) -> void:
	if not FileAccess.file_exists(path): return
	var value = JSON.parse_string(FileAccess.get_file_as_string(path))
	var legacy: bool = value is Array
	var ver: int = 1 if legacy else (int(value.get("version", 0)) if value is Dictionary else 0)
	var rows = value if legacy else (value.get("bindings") if value is Dictionary and ver in [2, 3] else null)
	if not rows is Array or rows.size()!=2: return
	for p in range(2):
		var row = rows[p]
		if not row is Array or (row.size() != 8 and row.size() != 11): return
		for key in row:
			if not (key is float or key is int) or key<=0 or float(key) != float(int(key)): return
		for index in range(row.size()):
			row[index] = int(row[index])
	if legacy and rows[0].slice(0, 8) == LEGACY_P1:
		rows[0] = DEFAULT_BINDINGS[0].duplicate()
	for p in range(2):
		if rows[p].size() == 8:
			rows[p].append_array(DEFAULT_BINDINGS[p].slice(8))
	bindings = rows

func key_label(player_index: int, action_index: int) -> String:
	return OS.get_keycode_string(int(bindings[player_index][action_index]))
