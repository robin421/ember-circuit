extends SceneTree

const Combat = preload("res://core/combat.gd")
const Main = preload("res://scenes/main.tscn")
const FighterArt = preload("res://ui/fighter_art.gd")
const MatchFlow = preload("res://core/match_flow.gd")
const ROSTER = Combat.ROSTER
const BASE_CLIPS := [
	"idle", "walk", "back", "run", "crouch", "prejump", "jump", "fall", "land", "block", "low_block", "hit",
	"air_hit", "thrown", "down", "rise", "evade", "backdash", "throw_hold", "climax_hold", "victory", "intro",
	"defeat", "timeout_loss",
]
const HITBOX_TOLERANCE := 12.0
const MATCH_TEXTURE_BUDGET := 400 * 1024 * 1024
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var art = FighterArt.new(ROSTER)
	var fighters: Array = ROSTER.duplicate()
	fighters.append("ember")
	var budgets: Array[int] = []
	for id in fighters:
		budgets.append(_check_sheet(art, id))
		_check_move_phases(art, id, false)
		_check_move_phases(art, id, true)
		_check_transitions(art, id)
	budgets.sort()
	var portrait_bytes: int = _texture_bytes(art.roster_portraits)
	var worst_match: int = budgets[-1] + budgets[-2] + portrait_bytes
	_require(worst_match <= MATCH_TEXTURE_BUDGET, "two biggest atlases fit the match texture budget (%d MB)" % (worst_match / 1048576))
	_check_residency(art)
	_check_portraits(art)
	_check_selection()
	print("FIGHTER_ART_QA fighters=", fighters.size(), " worst_match_mb=", worst_match / 1048576, " failures=", failures)
	quit(1 if failures else 0)

func _check_sheet(art, id: String) -> int:
	art.ensure(id)
	var doc: Dictionary = art.sheet(id)
	_require(int(doc.schema) == 2 and int(doc.scale) == 2, id + " atlas is schema 2 at 2x")
	_require(doc.pages.size() == doc.mask_pages.size() and doc.pages.size() >= 1, id + " has colour and rim-mask pages")
	# Pixel checks read the baked PNGs; the imported pages are VRAM-compressed.
	var images: Array[Image] = []
	var bytes := 0
	for index in range(doc.pages.size()):
		var page: Texture2D = art.textures[id][index]
		_require(page != null, id + " atlas page imported")
		if page != null:
			bytes += _texture_bytes(page)
		images.append(Image.load_from_file(ProjectSettings.globalize_path(FighterArt.ATLAS_DIR + String(doc.pages[index]))))
	for mask_name in doc.mask_pages:
		var mask: Texture2D = load(FighterArt.ATLAS_DIR + String(mask_name))
		_require(mask != null, id + " rim mask imported")
		if mask != null:
			bytes += _texture_bytes(mask)
	var data: Dictionary = Combat.new([id, "cinder"]).data[0]
	var required: Array = BASE_CLIPS.duplicate()
	for key in data.moves:
		if data.moves[key].get("kind", "strike") != "throw" or key == "throw":
			required.append(key)
	for clip in required:
		_require(doc.clips.has(clip), "%s has clip %s" % [id, clip])
	for key in data.moves:
		if not doc.clips.has(key):
			continue
		var phase: Array = doc.phases.get(key, [])
		_require(phase.size() == 3 and int(phase[0]) + int(phase[1]) + int(phase[2]) == doc.clips[key].size(),
			"%s %s records startup/active/recovery art phases" % [id, key])
	for index in range(doc.frames.size()):
		var frame: Array = doc.frames[index]
		var image: Image = images[int(frame[0])]
		if image == null:
			continue
		var rect := Rect2i(int(frame[1]), int(frame[2]), int(frame[3]), int(frame[4]))
		_require(Rect2i(Vector2i.ZERO, image.get_size()).encloses(rect), "%s frame %d lies on its page" % [id, index])
		var used := image.get_region(rect).get_used_rect()
		_require(used.has_area(), "%s frame %d is visible" % [id, index])
		_require(used.end.y == int(frame[6]), "%s frame %d: anchor sits on the lowest pixel" % [id, index])
		_require(used.position.x > 0 and used.position.y > 0 and used.end.x < rect.size.x, "%s frame %d keeps a transparent border" % [id, index])
		_require(float(frame[5]) > 0.0 and float(frame[5]) < float(rect.size.x), "%s frame %d anchor x inside the frame" % [id, index])
	var idle_h := _height(art, id, images, "idle")
	_require(_height(art, id, images, "crouch") <= int(float(idle_h) * 0.72), id + " crouch drops below 72% of idle")
	_require(_height(art, id, images, "low_block") <= int(float(idle_h) * 0.74), id + " low guard drops below 74% of idle")
	var last: Array = doc.frames[int(doc.clips.defeat[-1])]
	var ko := images[int(last[0])].get_region(Rect2i(int(last[1]), int(last[2]), int(last[3]), int(last[4]))).get_used_rect()
	_require(ko.size.x >= ko.size.y * 2, id + " final KO pose lies down")
	for key in doc.strikes:
		var move: Dictionary = data.moves.get(key, {})
		if move.is_empty() or move.get("kind", "strike") != "strike" or move.has("wave"):
			continue
		var box := Rect2(float(move.hitbox[0]), float(move.hitbox[1]), float(move.hitbox[2]), float(move.hitbox[3]))
		if not box.has_area():
			continue
		var point := Vector2(float(doc.strikes[key][0]), float(doc.strikes[key][1]))
		_require(box.grow(HITBOX_TOLERANCE).has_point(point), "%s %s: first active frame's strike %s lands in hitbox %s" % [id, key, point, box])
	return bytes

func _texture_bytes(texture: Texture2D) -> int:
	var image := texture.get_image()
	return image.get_data().size() if image != null else texture.get_width() * texture.get_height() * 4

func _height(art, id: String, images: Array[Image], clip: String) -> int:
	var frame: Array = art.sheet(id).frames[art.clip_frame(id, clip, 0)]
	return images[int(frame[0])].get_region(Rect2i(int(frame[1]), int(frame[2]), int(frame[3]), int(frame[4]))).get_used_rect().size.y

func _check_residency(art) -> void:
	art.retain(["cinder", "atlas"])
	for id in ["vale", "nox", "kofi", "suri", "jin", "mei", "akira", "ren"]:
		art.ensure(id)
	var resident: Array = art.resident()
	_require(resident.has("cinder") and resident.has("atlas"), "match fighters stay resident")
	_require(resident.size() <= 2 + FighterArt.CACHE_LIMIT, "browsing the roster keeps at most %d atlases resident (%d)" % [2 + FighterArt.CACHE_LIMIT, resident.size()])

func _check_portraits(art) -> void:
	var texture: Texture2D = art.roster_portraits
	_require(texture != null, "portrait sheet imported")
	if texture == null:
		return
	var image := Image.load_from_file(ProjectSettings.globalize_path(FighterArt.PORTRAITS))
	for index in range(21):
		var region: Rect2 = art.roster_portrait_region(index)
		_require(image.get_region(Rect2i(region.position, region.size)).get_used_rect().has_area(), "portrait %d is drawn" % index)

func _check_move_phases(art, id: String, airborne: bool) -> void:
	var game = Combat.new([id, "cinder"])
	var fighter: Dictionary = game.state.fighters[0]
	var moves: Dictionary = game.data[0].moves
	fighter.state = "attack"
	fighter.y = -1000 if airborne else 0
	for key in moves:
		fighter.move = key
		var move: Dictionary = moves[key]
		var stance: String = move.get("stance", "")
		if airborne and (move.get("kind", "strike") != "strike" or move.get("ground_only", false)):
			continue
		if not airborne and stance == "air":
			continue
		var clip: String = "air_" + key if airborne and stance == "" else key
		var frames: Array = []
		for value in art.sheet(id).clips[art._clip_name(id, clip)]:
			frames.append(int(value))
		var phase: Array = art.phases(id, clip)
		var startup_set: Array = frames.slice(0, int(phase[0]))
		var active_set: Array = frames.slice(int(phase[0]), int(phase[0]) + int(phase[1]))
		var recovery_set: Array = frames.slice(int(phase[0]) + int(phase[1]))
		var startup: int = move.startup
		var active: int = move.active
		var recovery: int = move.recovery
		for frame in range(1, startup + active + recovery + 1):
			fighter.move_frame = frame
			var pose: int = art.combat_pose(fighter, moves, 0)
			var label := "%s %s frame %d" % [id, clip, frame]
			if frame <= startup:
				_require(pose in startup_set, label + " uses a startup pose")
			elif frame <= startup + active:
				_require(pose in active_set, label + " uses an active pose")
			else:
				_require(pose in recovery_set, label + " uses a recovery pose")
			_require(pose == art.combat_pose(fighter, moves, 60), label + " pose follows combat frame")
		fighter.move_frame = startup + active + recovery
		_require(art.combat_pose(fighter, moves, 0) == int(frames[-1]), "%s %s ends on its last recovery frame" % [id, clip])

func _check_transitions(art, id: String) -> void:
	var game = Combat.new([id, id])
	var fighter: Dictionary = game.state.fighters[0]
	var moves: Dictionary = game.data[0].moves
	fighter.state = "walk"
	_require(art.combat_pose(fighter, moves, 0) != art.combat_pose(fighter, moves, 5), id + " walk cycle animates")
	fighter.input.x = -int(fighter.facing)
	_require(art.combat_pose(fighter, moves, 0) == art.clip_frame(id, "back", 0), id + " retreat uses backstep")
	fighter.state = "prejump"
	fighter.jump_start = 3
	_require(art.combat_pose(fighter, moves, 0) == art.clip_frame(id, "prejump", 1), id + " takeoff uses its own clip")
	fighter.state = "jump"
	fighter.vy = 1
	_require(art.combat_pose(fighter, moves, 0) == art.clip_frame(id, "fall", 0), id + " descending jump uses fall clip")
	fighter.state = "down"
	fighter.action_timer = 4
	_require(art.combat_pose(fighter, moves, 0) == art.clip_frame(id, "rise", 2), id + " down recovery uses rise clip")
	fighter.state = "block"
	fighter.input.y = 1
	fighter.stun = 6
	_require(art.combat_pose(fighter, moves, 0) == art.clip_frame(id, "low_block", 1), id + " low guard uses its own clip")
	fighter.state = "thrown"
	fighter.action_timer = 3
	_require(art.combat_pose(fighter, moves, 0) == art.clip_frame(id, "thrown", 2), id + " throw victim uses its own clip")
	fighter.state = "idle"
	_require(art.combat_pose(fighter, moves, 0, 2) == art.clip_frame(id, "land", 1), id + " landing uses its own clip")
	_require(art.result_pose(fighter, 0, 0, 14) == art.clip_frame(id, "victory", 2), id + " winning pose")
	_require(art.result_pose(fighter, 0, 1, 0) == art.clip_frame(id, "timeout_loss", 0), id + " timeout loss pose")
	fighter.hp = 0
	_require(art.result_pose(fighter, 0, 1, 0) == art.clip_frame(id, "defeat", 0), id + " KO pose")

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
	main.flow.state.wins = [1, 0]
	main.game.state.fighters[1].hp = 500
	main.game.state.time = 1
	main._physics_process(0.0)
	var final_tick: int = main.game.state.tick
	_require(main.game.state.over and main.round_animation == 1 and not main.match_over(), "time over ends the round; the match waits for the round-end phase")
	for tick in range(MatchFlow.ROUND_END_TICKS + 2):
		main._physics_process(0.0)
	_require(main.match_over() and main.match_winner() == 0 and main.game.state.tick == final_tick and main.over_animation >= 1,
		"best-of-three decided: the combat clock stays stopped and the result animation advances")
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
