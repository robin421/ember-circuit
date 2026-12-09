extends RefCounted
const DEFAULT_BINDINGS = [[KEY_A,KEY_D,KEY_W,KEY_S,KEY_U,KEY_J,KEY_I,KEY_K],[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_KP_1,KEY_KP_2,KEY_KP_4,KEY_KP_5]]
const LEGACY_P1 = [KEY_A,KEY_D,KEY_W,KEY_S,KEY_J,KEY_K,KEY_U,KEY_I]
const LABELS = ["左移","右移","跳跃","蹲下","轻拳","轻手","重拳","重手"]
const DISPLAY_ORDER = [2,0,3,1,4,6,5,7]
var bindings: Array = DEFAULT_BINDINGS.duplicate(true)
func sample(p: int) -> Dictionary:
	var keys: Array = bindings[p]
	var x := int(Input.is_physical_key_pressed(keys[1]))-int(Input.is_physical_key_pressed(keys[0]))
	var y := int(Input.is_physical_key_pressed(keys[3]))-int(Input.is_physical_key_pressed(keys[2]))
	var buttons := 0
	for i in range(4):
		if Input.is_physical_key_pressed(keys[i+4]): buttons |= 1 << i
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
	if file: file.store_string(JSON.stringify({"version":2,"bindings":bindings}))
func load_profile(path: String) -> void:
	if not FileAccess.file_exists(path): return
	var value = JSON.parse_string(FileAccess.get_file_as_string(path))
	var legacy: bool = value is Array
	var rows = value if legacy else (value.get("bindings") if value is Dictionary and value.get("version") == 2 else null)
	if not rows is Array or rows.size()!=2: return
	for row in rows:
		if not row is Array or row.size()!=8: return
		for key in row:
			if not (key is float or key is int) or key<=0 or float(key) != float(int(key)): return
		for index in range(row.size()):
			row[index] = int(row[index])
	if legacy and rows[0] == LEGACY_P1:
		rows[0] = DEFAULT_BINDINGS[0].duplicate()
	bindings = rows

func key_label(player_index: int, action_index: int) -> String:
	return OS.get_keycode_string(int(bindings[player_index][action_index]))
