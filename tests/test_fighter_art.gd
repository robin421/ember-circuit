extends SceneTree

const Combat = preload("res://core/combat.gd")
const Main = preload("res://scenes/main.tscn")
const FighterArt = preload("res://ui/fighter_art.gd")
const ROSTER = ["cinder", "vale", "atlas", "nox"]
const FIRST_ACTIVE_POSE = {"a": 2, "b": 2, "c": 2, "d": 2, "special": 3, "super": 4, "throw": 2}
const FIRST_RECOVERY_POSE = {"a": 4, "b": 4, "c": 5, "d": 5, "special": 5, "super": 7, "throw": 4}
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var art = FighterArt.new(ROSTER)
	for id in ROSTER:
		_check_sheet(art, id)
		_check_move_phases(art, id)
	_check_selection()
	print("FIGHTER_ART_QA fighters=", ROSTER.size(), " failures=", failures)
	quit(1 if failures else 0)

func _check_sheet(art, id: String) -> void:
	var texture: Texture2D = art.textures[id]
	var sheet: Dictionary = art.sheets[id]
	var size := Vector2i(int(sheet.cell[0]), int(sheet.cell[1]))
	_require(texture != null, id + " sheet texture imported")
	if texture == null:
		return
	_require(texture.get_size() == Vector2(size * Vector2i(int(sheet.cols), int(sheet.rows))), id + " sheet dimensions")
	_require(sheet.frame_feet.size() == int(sheet.frame_count), id + " one foot anchor per pose")
	var pixels := texture.get_image()
	var cols: int = sheet.cols
	for clip in sheet.clips:
		var span: Array = sheet.clips[clip]
		for index in range(int(span[0]), int(span[0]) + int(span[1])):
			var origin := Vector2i(index % cols, index / cols) * size
			var bounds := pixels.get_region(Rect2i(origin, size)).get_used_rect()
			_require(bounds.has_area(), "%s %s pose %d is visible" % [id, clip, index])
			_require(bounds.end.y == int(sheet.frame_feet[index]), "%s %s pose %d foot alignment" % [id, clip, index])

func _check_move_phases(art, id: String) -> void:
	var game = Combat.new([id, "cinder"])
	var fighter: Dictionary = game.state.fighters[0]
	var moves: Dictionary = game.data[0].moves
	var clips: Dictionary = art.sheets[id].clips
	fighter.state = "attack"
	for key in moves:
		fighter.move = key
		var move: Dictionary = moves[key]
		var clip: String = "throw" if move.get("kind") == "command_throw" else key
		var start: int = clips[clip][0]
		var count: int = clips[clip][1]
		var first_active: int = start + FIRST_ACTIVE_POSE[clip]
		var first_recovery: int = start + FIRST_RECOVERY_POSE[clip]
		var startup: int = move.startup
		var active: int = move.active
		var recovery: int = move.recovery
		for frame in range(1, startup + active + recovery + 1):
			fighter.move_frame = frame
			var pose: int = art.combat_pose(fighter, moves, 0)
			var label := "%s %s frame %d" % [id, key, frame]
			if frame <= startup:
				_require(pose >= start and pose < first_active, label + " uses startup pose")
			elif frame <= startup + active:
				_require(pose >= first_active and pose < first_recovery, label + " uses active pose")
			else:
				_require(pose >= first_recovery and pose < start + count, label + " uses recovery pose")
			_require(pose == art.combat_pose(fighter, moves, 60), label + " pose follows combat frame")
	fighter.state = "walk"
	_require(art.combat_pose(fighter, moves, 0) != art.combat_pose(fighter, moves, 5), id + " walk cycle animates")
	fighter.state = "jump"
	fighter.vy = 1
	_require(art.combat_pose(fighter, moves, 0) == int(clips.fall[0]), id + " descending jump uses fall clip")
	fighter.state = "down"
	fighter.action_timer = 4
	_require(art.combat_pose(fighter, moves, 0) == int(clips.rise[0]) + 1, id + " down recovery uses rise clip")

func _check_selection() -> void:
	var main = Main.instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	for key in [KEY_DOWN, KEY_ENTER, KEY_RIGHT, KEY_RIGHT, KEY_ENTER, KEY_RIGHT, KEY_RIGHT]:
		_press(main, key)
	_require(main.screen == "select" and main.selecting_player == 1, "local mode reaches P2 selection")
	_press(main, KEY_F4)
	_require(main.show_moves and main._reference_fighter() == "nox", "move list follows focused P2")
	_press(main, KEY_LEFT)
	_require(main.opponent_selection == 3, "move list prevents selection behind the overlay")
	_press(main, KEY_ESCAPE)
	_require(not main.show_moves and main.selecting_player == 1, "escape first closes move list")
	_press(main, KEY_ESCAPE)
	_require(main.selecting_player == 0 and main.selection == 2, "escape then returns to P1 choice")
	_press(main, KEY_ENTER)
	_press(main, KEY_ENTER)
	_require(main.screen == "fight" and main.game.state.fighters[0].id == "atlas" and main.game.state.fighters[1].id == "nox", "confirmed roster reaches the fight")
	main.free()

func _press(main, key: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	main._unhandled_key_input(event)

func _require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
