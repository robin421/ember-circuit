extends RefCounted

# The poses in each attack clip are ordered startup, active, recovery.
const ATTACK_POSES := {
	"a": [2, 2], "b": [2, 2], "c": [2, 3], "d": [2, 3],
	"special": [3, 2], "super": [4, 3], "throw": [2, 2],
}

var textures: Dictionary = {}
var sheets: Dictionary = {}

func _init(roster: Array) -> void:
	for id in roster:
		textures[id] = load("res://assets/%s.png" % id)
		sheets[id] = JSON.parse_string(FileAccess.get_file_as_string("res://assets/%s.json" % id))

func idle_pose(id: String, tick: int) -> int:
	return _loop(id, "idle", tick, 9)

func combat_pose(fighter: Dictionary, moves: Dictionary, tick: int) -> int:
	var id: String = fighter.id
	match fighter.state:
		"attack":
			var move: Dictionary = moves[fighter.move]
			var clip: String = "throw" if move.get("kind") == "command_throw" else fighter.move
			var span: Array = ATTACK_POSES[clip]
			var frame: int = fighter.move_frame - 1
			var startup: int = int(move.startup)
			var active: int = int(move.active)
			if frame < startup:
				return _pose(id, clip, _segment(frame, startup, span[0]))
			if frame < startup + active:
				return _pose(id, clip, span[0] + _segment(frame - startup, active, span[1]))
			var recovery_poses: int = int(sheets[id].clips[clip][1]) - span[0] - span[1]
			return _pose(id, clip, span[0] + span[1] + _segment(frame - startup - active, int(move.recovery), recovery_poses))
		"walk", "run":
			return _loop(id, fighter.state, tick, 5)
		"crouch":
			return _loop(id, "crouch", tick, 12)
		"prejump":
			return _pose(id, "jump")
		"jump":
			if fighter.vy < 0:
				return _pose(id, "jump", 1 if fighter.vy < -350 else 2)
			return _pose(id, "fall", int(fighter.vy >= 500))
		"block":
			return _pose(id, "block", int(fighter.stun <= 4))
		"hit":
			return _pose(id, "hit", 0 if fighter.stun > 12 else (1 if fighter.stun > 5 else 2))
		"thrown":
			return _pose(id, "hit", 1)
		"down":
			if fighter.action_timer <= 8:
				return _pose(id, "rise", int(fighter.action_timer <= 4))
			return _pose(id, "down", clampi((32 - int(fighter.action_timer)) / 2, 0, 3))
		"evade":
			return _pose(id, "evade", int(fighter.action_timer <= 12))
		"burst":
			return _pose(id, "burst", clampi((16 - int(fighter.action_timer)) / 5, 0, 2))
	return idle_pose(id, tick)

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
