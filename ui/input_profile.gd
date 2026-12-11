extends RefCounted
# Binding order per player: left, right, jump, down, LP, LK, HP, HK.
# Button bits sent to Combat: LP=1 (U), LK=2 (J), HP=4 (I), HK=8 (K).
const DEFAULT_BINDINGS = [
	[KEY_A,KEY_D,KEY_W,KEY_S,KEY_U,KEY_J,KEY_I,KEY_K],
	[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_KP_4,KEY_KP_1,KEY_KP_5,KEY_KP_2],
]
const PROFILE_VERSION = 4
const LEGACY_P1 = [KEY_A,KEY_D,KEY_W,KEY_S,KEY_J,KEY_K,KEY_U,KEY_I]
# v1.x P2 default put punches on the bottom numpad row; it is rewritten to the mirrored grid.
const LEGACY_P2 = [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_KP_1,KEY_KP_2,KEY_KP_4,KEY_KP_5]
const LABELS = ["左移","右移","跳跃","蹲下","轻拳","轻腿","重拳","重腿"]
const DISPLAY_ORDER = [2,0,3,1,4,6,5,7]
var bindings: Array = DEFAULT_BINDINGS.duplicate(true)
var latched_buttons: Array[int] = [0, 0]
var latched_jump: Array[bool] = [false, false]

func clear_latches() -> void:
	latched_buttons = [0, 0]
	latched_jump = [false, false]

func latch_key(key: int) -> void:
	for p in range(2):
		var keys: Array = bindings[p]
		if key == int(keys[2]):
			latched_jump[p] = true
		for i in range(4):
			if key == int(keys[i + 4]):
				latched_buttons[p] |= 1 << i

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
	return {"x":x,"y":y,"buttons":buttons}

func save_profile(path: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file: file.store_string(JSON.stringify({"version":PROFILE_VERSION,"bindings":bindings}))

func load_profile(path: String) -> void:
	if not FileAccess.file_exists(path): return
	var value = JSON.parse_string(FileAccess.get_file_as_string(path))
	var legacy: bool = value is Array
	var ver: int = 1 if legacy else (int(value.get("version", 0)) if value is Dictionary else 0)
	var rows = value if legacy else (value.get("bindings") if value is Dictionary and ver in [2, 3, PROFILE_VERSION] else null)
	if not rows is Array or rows.size()!=2: return
	var parsed: Array = []
	for p in range(2):
		var row = rows[p]
		# v1.3 profiles stored 11 keys (with Y/H/T macros); only the first 8 are still used.
		if not row is Array or (row.size() != 8 and row.size() != 11): return
		var keys: Array = []
		for index in range(8):
			var key = row[index]
			if not (key is float or key is int) or key<=0 or float(key) != float(int(key)): return
			keys.append(int(key))
		parsed.append(keys)
	if parsed[0] == LEGACY_P1:
		parsed[0] = DEFAULT_BINDINGS[0].duplicate()
	if ver < PROFILE_VERSION and parsed[1] == LEGACY_P2:
		parsed[1] = DEFAULT_BINDINGS[1].duplicate()
	bindings = parsed

func key_label(player_index: int, action_index: int) -> String:
	return OS.get_keycode_string(int(bindings[player_index][action_index]))
