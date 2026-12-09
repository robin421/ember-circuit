extends RefCounted
var bindings: Array = [[KEY_A,KEY_D,KEY_W,KEY_S,KEY_J,KEY_K,KEY_U,KEY_I],[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_KP_1,KEY_KP_2,KEY_KP_4,KEY_KP_5]]
const LABELS = ["左移","右移","跳跃","蹲下","轻击","低击","重击","上段"]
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
	if file: file.store_string(JSON.stringify(bindings))
func load_profile(path: String) -> void:
	if not FileAccess.file_exists(path): return
	var value = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not value is Array or value.size()!=2: return
	for row in value:
		if not row is Array or row.size()!=8: return
		for key in row:
			if not (key is float or key is int) or key<=0: return
	bindings=value

func key_label(player_index: int, action_index: int) -> String:
	return OS.get_keycode_string(int(bindings[player_index][action_index]))
