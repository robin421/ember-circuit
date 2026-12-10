extends SceneTree

const Combat = preload("res://core/combat.gd")
const Main = preload("res://scenes/main.tscn")
const FighterArt = preload("res://ui/fighter_art.gd")
const ROSTER = Combat.ROSTER
const FIRST_ACTIVE_POSE = {
	"a": 2, "b": 2, "c": 2, "d": 2, "special": 3, "special_alt": 3, "super": 4, "throw": 2,
	"combo_bridge": 2, "combo_ender": 2, "super_2": 2, "climax": 3, "climax_2": 2, "climax_3": 3,
	"rush_fist": 2, "rush_fist_2": 2, "rush_fist_3": 2,
	"rush_kick": 2, "rush_kick_2": 2, "rush_kick_3": 2,
	"cheat_o": 2, "cheat_o_2": 2, "cheat_o_3": 2, "cheat_o_4": 2,
	"cheat_p": 2, "cheat_p_2": 2,
	"cheat_l": 2, "cheat_l_2": 2, "cheat_l_3": 2,
	"ranged": 3, "special_3": 3, "sig_throw": 2,
}
const FIRST_RECOVERY_POSE = {
	"a": 4, "b": 4, "c": 5, "d": 5, "special": 5, "special_alt": 5, "super": 7, "throw": 4,
	"combo_bridge": 4, "combo_ender": 5, "super_2": 5, "climax": 5, "climax_2": 4, "climax_3": 6,
	"rush_fist": 4, "rush_fist_2": 4, "rush_fist_3": 5,
	"rush_kick": 5, "rush_kick_2": 5, "rush_kick_3": 5,
	"cheat_o": 5, "cheat_o_2": 5, "cheat_o_3": 5, "cheat_o_4": 5,
	"cheat_p": 4, "cheat_p_2": 5,
	"cheat_l": 4, "cheat_l_2": 5, "cheat_l_3": 5,
	"ranged": 5, "special_3": 5, "sig_throw": 4,
}
const STYLE_CLIPS := [
	"a", "b", "c", "d", "crouch_a", "crouch_b", "crouch_c", "crouch_d", "air_a", "air_c", "throw", "special", "special_alt", "super",
	"combo_bridge", "combo_ender", "super_2", "climax", "climax_2", "climax_3",
]
var failures := 0
var style_grips: Dictionary = {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var art = FighterArt.new(ROSTER)
	var silhouettes: Array[PackedByteArray] = []
	for id in ROSTER:
		var silhouette := _check_sheet(art, id)
		_require(silhouette not in silhouettes, id + " has its own idle silhouette")
		silhouettes.append(silhouette)
		_check_move_phases(art, id, false)
		_check_move_phases(art, id, true)
		_check_transitions(art, id)
	_check_portraits(art)
	_check_selection()
	print("FIGHTER_ART_QA fighters=", ROSTER.size(), " failures=", failures)
	quit(1 if failures else 0)

func _check_sheet(art, id: String) -> PackedByteArray:
	var texture: Texture2D = art.textures[id]
	var sheet: Dictionary = art.sheets[id]
	var size := Vector2i(int(sheet.cell[0]), int(sheet.cell[1]))
	_require(texture != null, id + " sheet texture imported")
	if texture == null:
		return PackedByteArray()
	_require(texture.get_size() == Vector2(size * Vector2i(int(sheet.cols), int(sheet.rows))), id + " sheet dimensions")
	_require(sheet.frame_feet.size() == int(sheet.frame_count), id + " one foot anchor per pose")
	_require(sheet.frame_grips.size() == int(sheet.frame_count), id + " one grip pair per pose")
	var pixels := texture.get_image()
	var cols: int = sheet.cols
	for clip in STYLE_CLIPS:
		var pose_key: String = clip.get_slice("_", 1) if clip.begins_with("air_") or clip.begins_with("crouch_") else clip
		var first_active: int = int(sheet.clips[clip][0]) + FIRST_ACTIVE_POSE[pose_key]
		var grip: Array = sheet.frame_grips[first_active]
		var signature := [int(grip[0][2]), int(grip[1][2]), int(grip[0][0]) - int(grip[1][0])]
		var known: Array = style_grips.get(clip, [])
		_require(signature not in known, "%s %s has an independent contact pose" % [id, clip])
		known.append(signature)
		style_grips[clip] = known
	for clip in sheet.clips:
		var span: Array = sheet.clips[clip]
		for index in range(int(span[0]), int(span[0]) + int(span[1])):
			var origin := Vector2i(index % cols, index / cols) * size
			var bounds := pixels.get_region(Rect2i(origin, size)).get_used_rect()
			_require(bounds.has_area(), "%s %s pose %d is visible" % [id, clip, index])
			_require(bounds.end.y == int(sheet.frame_feet[index]), "%s %s pose %d foot alignment" % [id, clip, index])
			_require(bounds.position.x > 0 and bounds.position.y > 0 and bounds.end.x < size.x and bounds.end.y < size.y,
				"%s %s pose %d stays within the tile" % [id, clip, index])
			if clip == "defeat" and index == int(span[0]) + int(span[1]) - 1:
				_require(bounds.size.x >= bounds.size.y * 2, id + " final KO pose lies down")
	var idle := pixels.get_region(Rect2i(Vector2i.ZERO, size))
	var idle_h: int = idle.get_used_rect().size.y
	var crouch_idx: int = int(sheet.clips.crouch[0])
	var crouch_origin := Vector2i(crouch_idx % cols, crouch_idx / cols) * size
	var crouch_h: int = pixels.get_region(Rect2i(crouch_origin, size)).get_used_rect().size.y
	_require(crouch_h <= int(float(idle_h) * 0.72), "%s crouch height %d must drop below 72%% of idle %d" % [id, crouch_h, idle_h])
	var lb_idx: int = int(sheet.clips.low_block[0])
	var lb_origin := Vector2i(lb_idx % cols, lb_idx / cols) * size
	var lb_h: int = pixels.get_region(Rect2i(lb_origin, size)).get_used_rect().size.y
	_require(lb_h <= int(float(idle_h) * 0.74), "%s low_block height %d must drop below 74%% of idle %d" % [id, lb_h, idle_h])
	var mask := PackedByteArray()
	for y in range(size.y):
		for x in range(size.x):
			mask.append(int(idle.get_pixel(x, y).a > 0.5))
	return mask

func _check_portraits(art) -> void:
	var texture: Texture2D = art.portraits
	_require(texture != null, "menu portrait atlas imported")
	if texture != null:
		var picture := texture.get_image()
		var tile := picture.get_size() / 2
		for index in range(4):
			var origin := Vector2i(index % 2, index / 2) * tile
			_require(picture.get_region(Rect2i(origin, tile)).get_used_rect().has_area(), ROSTER[index] + " has a legacy portrait")
	var roster_tex: Texture2D = art.roster_portraits
	_require(roster_tex != null, "20-fighter roster portrait atlas imported")
	if roster_tex == null:
		return
	var roster_img := roster_tex.get_image()
	for index in range(ROSTER.size()):
		var region: Rect2 = art.roster_portrait_region(index)
		_require(roster_img.get_region(Rect2i(region.position, region.size)).get_used_rect().has_area(),
			ROSTER[index] + " has a roster portrait")

func _check_move_phases(art, id: String, airborne: bool) -> void:
	var game = Combat.new([id, "cinder"])
	var fighter: Dictionary = game.state.fighters[0]
	var moves: Dictionary = game.data[0].moves
	var clips: Dictionary = art.sheets[id].clips
	fighter.state = "attack"
	fighter.y = -1000 if airborne else 0
	for key in moves:
		if key == "taunt":
			continue
		fighter.move = key
		var move: Dictionary = moves[key]
		var stance: String = move.get("stance", "")
		if airborne and (move.get("kind", "strike") != "strike" or move.get("ground_only", false)):
			continue
		if not airborne and stance == "air":
			continue
		var clip: String = "air_" + key if airborne and stance == "" else key
		var pose_key: String = key if stance == "" else key.get_slice("_", 1)
		var start: int = clips[clip][0]
		var count: int = clips[clip][1]
		var first_active: int = start + FIRST_ACTIVE_POSE[pose_key]
		var first_recovery: int = start + FIRST_RECOVERY_POSE[pose_key]
		var startup: int = move.startup
		var active: int = move.active
		var recovery: int = move.recovery
		for frame in range(1, startup + active + recovery + 1):
			fighter.move_frame = frame
			var pose: int = art.combat_pose(fighter, moves, 0)
			var label := "%s %s frame %d" % [id, clip, frame]
			if frame <= startup:
				_require(pose >= start and pose < first_active, label + " uses startup pose")
			elif frame <= startup + active:
				_require(pose >= first_active and pose < first_recovery, label + " uses active pose")
			else:
				_require(pose >= first_recovery and pose < start + count, label + " uses recovery pose")
			_require(pose == art.combat_pose(fighter, moves, 60), label + " pose follows combat frame")

func _check_transitions(art, id: String) -> void:
	var game = Combat.new([id, id])
	var fighter: Dictionary = game.state.fighters[0]
	var moves: Dictionary = game.data[0].moves
	var clips: Dictionary = art.sheets[id].clips
	fighter.state = "walk"
	_require(art.combat_pose(fighter, moves, 0) != art.combat_pose(fighter, moves, 5), id + " walk cycle animates")
	fighter.input.x = -int(fighter.facing)
	_require(art.combat_pose(fighter, moves, 0) == int(clips.back[0]), id + " retreat uses backstep")
	fighter.state = "prejump"
	fighter.jump_start = 3
	_require(art.combat_pose(fighter, moves, 0) == int(clips.prejump[0]) + 1, id + " takeoff uses its own clip")
	fighter.state = "jump"
	fighter.vy = 1
	_require(art.combat_pose(fighter, moves, 0) == int(clips.fall[0]), id + " descending jump uses fall clip")
	fighter.state = "down"
	fighter.action_timer = 4
	_require(art.combat_pose(fighter, moves, 0) == int(clips.rise[0]) + 1, id + " down recovery uses rise clip")
	fighter.state = "block"
	fighter.input.y = 1
	fighter.stun = 6
	_require(art.combat_pose(fighter, moves, 0) == int(clips.low_block[0]), id + " low guard uses its own clip")
	fighter.state = "thrown"
	fighter.action_timer = 3
	_require(art.combat_pose(fighter, moves, 0) == int(clips.thrown[0]) + 2, id + " throw victim uses its own clip")
	fighter.state = "idle"
	_require(art.combat_pose(fighter, moves, 0, 2) == int(clips.land[0]) + 1, id + " landing uses its own clip")
	_require(art.result_pose(fighter, 0, 0, 14) == int(clips.victory[0]) + 2, id + " winning pose")
	_require(art.result_pose(fighter, 0, 1, 0) == int(clips.timeout_loss[0]), id + " timeout loss pose")
	fighter.hp = 0
	_require(art.result_pose(fighter, 0, 1, 0) == int(clips.defeat[0]), id + " KO pose")

func _check_selection() -> void:
	var main = Main.instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	for key in [KEY_DOWN, KEY_DOWN, KEY_ENTER, KEY_RIGHT, KEY_RIGHT, KEY_ENTER, KEY_RIGHT, KEY_RIGHT]:
		_press(main, key)
	_require(main.screen == "select" and main.selecting_player == 1, "local mode reaches P2 selection")
	_press(main, KEY_F4)
	_require(main.show_moves and main._reference_fighter() == "nox", "move list follows focused P2")
	_press(main, KEY_LEFT)
	_require(main.opponent_selection == 3, "move list prevents selection behind the overlay")
	_press(main, KEY_ESCAPE)
	_require(not main.show_moves and main.selecting_player == 1, "escape first closes move list")
	_press(main, KEY_DOWN)
	_require(main.opponent_selection == 8 and main._reference_fighter() == "akira", "down moves across 5-column roster row")
	_press(main, KEY_UP)
	_require(main.opponent_selection == 3 and main._reference_fighter() == "nox", "up returns across 5-column roster row")
	_press(main, KEY_ESCAPE)
	_require(main.selecting_player == 0 and main.selection == 2, "escape then returns to P1 choice")
	_press(main, KEY_ENTER)
	_press(main, KEY_ENTER)
	_require(main.screen == "fight" and main.game.state.fighters[0].id == "atlas" and main.game.state.fighters[1].id == "nox", "confirmed roster reaches the fight")
	var neutral := {"x": 0, "y": 0, "buttons": 0}
	var jump := {"x": 0, "y": -1, "buttons": 0}
	main._step_animation([jump, neutral])
	var landed := false
	for tick in range(90):
		main._step_animation([neutral, neutral])
		if main.landing_frames[0] == 0:
			landed = true
			break
	_require(landed, "real combat landing triggers the presentation")
	for tick in range(6):
		main._step_animation([neutral, neutral])
	_require(main.landing_frames[0] == -1, "landing returns to normal poses")
	main.game.state.time = 1
	main._physics_process(0.0)
	var final_tick: int = main.game.state.tick
	main._physics_process(0.0)
	_require(main.game.state.over and main.round_animation == 1 and main.game.state.tick == final_tick,
		"round result animation advances after the combat clock stops")
	_press(main, KEY_C)
	_require(main.screen == "select" and main.selecting_player == 0, "C key returns from round over to 20-fighter select")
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
