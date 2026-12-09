extends RefCounted

# The poses in each attack clip are ordered startup, active, recovery.
const ATTACK_POSES := {
	"a": [2, 2], "b": [2, 2], "c": [2, 3], "d": [2, 3],
	"special": [3, 2], "super": [4, 3], "throw": [2, 2],
}
const PORTRAITS := "res://assets/portraits.png"
const IDLE_TICKS := {"cinder": 8, "vale": 6, "atlas": 13, "nox": 11}
const ACCENTS := {
	"cinder": Color("ffc06a"), "vale": Color("70efe8"),
	"atlas": Color("eaa467"), "nox": Color("e38afa"),
}

var textures: Dictionary = {}
var sheets: Dictionary = {}
var portraits: Texture2D

func _init(roster: Array) -> void:
	for id in roster:
		textures[id] = load("res://assets/%s.png" % id)
		sheets[id] = JSON.parse_string(FileAccess.get_file_as_string("res://assets/%s.json" % id))
	portraits = load(PORTRAITS)

func idle_pose(id: String, tick: int) -> int:
	return _loop(id, "idle", tick, IDLE_TICKS[id])

func combat_pose(fighter: Dictionary, moves: Dictionary, tick: int, landing_frame: int = -1) -> int:
	var id: String = fighter.id
	if landing_frame >= 0 and fighter.state in ["idle", "walk", "run"]:
		return _pose(id, "land", clampi(landing_frame / 2, 0, 2))
	match fighter.state:
		"attack":
			var move: Dictionary = moves[fighter.move]
			var move_name: String = fighter.move
			var clip := move_name
			if fighter.y < 0 and move.get("kind", "strike") == "strike":
				clip = "air_" + move_name
			var span: Array = ATTACK_POSES[move_name]
			var frame: int = fighter.move_frame - 1
			var startup: int = int(move.startup)
			var active: int = int(move.active)
			if frame < startup:
				return _pose(id, clip, _segment(frame, startup, span[0]))
			if frame < startup + active:
				return _pose(id, clip, span[0] + _segment(frame - startup, active, span[1]))
			var recovery_poses: int = int(sheets[id].clips[clip][1]) - span[0] - span[1]
			return _pose(id, clip, span[0] + span[1] + _segment(frame - startup - active, int(move.recovery), recovery_poses))
		"walk":
			var clip := "back" if fighter.input.x == -int(fighter.facing) else "walk"
			return _loop(id, clip, tick, 5)
		"run":
			return _loop(id, "run", tick, 4)
		"crouch":
			return _loop(id, "crouch", tick, 12)
		"prejump":
			return _pose(id, "prejump", clampi(4 - int(fighter.jump_start), 0, 3))
		"jump":
			if fighter.vy < 0:
				return _pose(id, "jump", 1 if fighter.vy < -350 else 2)
			return _pose(id, "fall", int(fighter.vy >= 500))
		"block":
			var clip := "low_block" if fighter.input.y > 0 else "block"
			return _pose(id, clip, int(fighter.stun <= 4))
		"hit":
			var clip := "air_hit" if fighter.y < 0 else "hit"
			return _pose(id, clip, 0 if fighter.stun > 12 else (1 if fighter.stun > 5 else 2))
		"thrown":
			return _pose(id, "thrown", clampi((7 - int(fighter.action_timer)) / 2, 0, 2))
		"down":
			if fighter.action_timer <= 8:
				return _pose(id, "rise", int(fighter.action_timer <= 4))
			return _pose(id, "down", clampi((32 - int(fighter.action_timer)) / 2, 0, 3))
		"evade":
			return _pose(id, "evade", _segment(28 - int(fighter.action_timer), 28, 4))
		"burst":
			return _pose(id, "burst", clampi((16 - int(fighter.action_timer)) / 5, 0, 2))
	return idle_pose(id, tick)

func result_pose(fighter: Dictionary, index: int, winner: int, tick: int) -> int:
	var id: String = fighter.id
	if winner < 0 and fighter.hp > 0:
		return idle_pose(id, tick)
	if index == winner:
		return _pose(id, "victory", mini(tick / 7, 3))
	var clip := "defeat" if fighter.hp <= 0 else "timeout_loss"
	var size: int = sheets[id].clips[clip][1]
	return _pose(id, clip, mini(tick / 5, size - 1))

func draw_portrait(canvas: CanvasItem, index: int, position: Vector2, width: float, tint: Color = Color.WHITE) -> void:
	var tile := Vector2(floorf(portraits.get_width() / 2.0), floorf(portraits.get_height() / 2.0))
	var source := Rect2(Vector2(index % 2, index / 2) * tile, tile).grow(-9.0)
	var destination := Rect2(position, Vector2(width, width * tile.y / tile.x))
	canvas.draw_texture_rect_region(portraits, destination, source, tint)

func draw_special(canvas: CanvasItem, fighter: Dictionary, move: Dictionary, box: Rect2, shake: Vector2) -> void:
	if not box.has_area() or move.get("kind", "strike") != "strike":
		return
	var facing: int = fighter.facing
	var center := box.get_center() + shake
	var near_x := center.x - float(facing) * box.size.x * 0.34
	var far_x := center.x + float(facing) * box.size.x * 0.5
	var power := 1.0 if fighter.move == "super" else 0.65
	var sweep := box.size.y * power
	var colour: Color = ACCENTS[fighter.id]
	var tip := Vector2(far_x, center.y - sweep * 0.17)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(near_x, center.y + sweep * 0.34),
		Vector2(lerpf(near_x, far_x, 0.45), center.y - sweep * 0.29),
		tip, Vector2(lerpf(near_x, far_x, 0.66), center.y + sweep * 0.32),
	]), Color(colour, 0.78))
	canvas.draw_line(Vector2(lerpf(near_x, far_x, 0.33), center.y + sweep * 0.18), tip, Color("fff1d4"), 2.0)

func draw_pose(canvas: CanvasItem, id: String, position: Vector2, facing: int, index: int, tint: Color = Color.WHITE, zoom: float = 1.0) -> void:
	var sheet: Dictionary = sheets[id]
	var cols: int = int(sheet.cols)
	var size := Vector2(float(sheet.cell[0]), float(sheet.cell[1]))
	var source := Rect2(Vector2(index % cols, index / cols) * size, size)
	var destination := Rect2(Vector2(-size.x / 2.0, -float(sheet.frame_feet[index])), size)
	canvas.draw_set_transform(position, 0.0, Vector2(zoom * facing, zoom))
	canvas.draw_texture_rect_region(textures[id], destination, source, tint)
	canvas.draw_set_transform(Vector2.ZERO)

func _loop(id: String, clip: String, tick: int, delay: int) -> int:
	var range_info: Array = sheets[id].clips[clip]
	return int(range_info[0]) + (tick / delay) % int(range_info[1])

func _pose(id: String, clip: String, offset: int = 0) -> int:
	return int(sheets[id].clips[clip][0]) + offset

func _segment(frame: int, duration: int, count: int) -> int:
	return clampi(frame * count / duration, 0, count - 1)
