extends RefCounted

const Combat = preload("res://core/combat.gd")
# HD cel atlases (schema 2) baked by tools/cel_baker/bake.py.
const ATLAS_DIR := "res://assets/fighters/"
const PORTRAITS := "res://assets/fighters/portraits.png"
const PORTRAIT_COLS := 5
const BOSS_ID := "ember"
const PREVIEW_CLIPS := ["a", "c", "crouch_c", "special", "super", "climax"]
const PREVIEW_CYCLE := 64
const PREVIEW_IDLE := 18
# Recently browsed fighters kept resident on menus; during a match only the
# retained pair (plus whatever was drawn last) stays loaded.
const CACHE_LIMIT := 2
const ARMED_FIGHTERS: Array[String] = []

const IDLE_TICKS := {
	"cinder": 8, "vale": 6, "atlas": 13, "nox": 11, "kofi": 7,
	"suri": 8, "jin": 8, "mei": 7, "akira": 9, "ren": 11,
	"ayu": 6, "rafa": 6, "dae": 13, "celine": 8, "bianca": 9,
	"luana": 6, "amadou": 12, "tariq": 10, "olga": 10, "mateo": 6, "ember": 9,
}

const ACCENTS := {
	"cinder": Color("ffc06a"), "vale": Color("70efe8"), "atlas": Color("eaa467"),
	"nox": Color("e38afa"), "kofi": Color("6ce09a"), "suri": Color("f5aa5c"),
	"jin": Color("7cc8ff"), "mei": Color("ff8078"), "akira": Color("c792f5"),
	"ren": Color("7ea8ff"), "ayu": Color("6de8be"), "rafa": Color("7cb6ff"),
	"dae": Color("ebca6e"), "celine": Color("f786b6"), "bianca": Color("a6d8ff"),
	"luana": Color("ffd25c"), "amadou": Color("f59668"), "tariq": Color("f2be66"),
	"olga": Color("f77c88"), "mateo": Color("5eeeb8"), "ember": Color("ff5c38"),
}

const ELEMENTS := {
	"cinder": "flame", "suri": "flame", "kofi": "flame", "amadou": "flame", "mateo": "flame", "ember": "flame",
	"vale": "lightning", "jin": "lightning", "bianca": "lightning", "celine": "lightning", "rafa": "lightning",
	"nox": "shadow", "akira": "shadow", "ayu": "shadow",
	"luana": "gale", "mei": "gale", "tariq": "gale",
	"atlas": "quake", "ren": "quake", "dae": "quake", "olga": "quake",
}

var roster: Array = []
var sheets: Dictionary = {}
var textures: Dictionary = {}
var masks: Dictionary = {}
var retained: Array = []
var recent: Array = []
var roster_portraits: Texture2D

func _init(fighters: Array) -> void:
	roster = fighters.duplicate()
	roster_portraits = load(PORTRAITS)

# ------------------------------------------------------------- residency
func ensure(id: String) -> void:
	if sheets.has(id):
		recent.erase(id)
		recent.push_back(id)
		return
	var doc = JSON.parse_string(FileAccess.get_file_as_string(ATLAS_DIR + id + ".json"))
	if typeof(doc) != TYPE_DICTIONARY or int(doc.get("schema", 0)) != 2:
		push_error("fighter atlas missing or stale: " + id)
		return
	var pages: Array[Texture2D] = []
	for page in doc.pages:
		pages.append(load(ATLAS_DIR + String(page)))
	sheets[id] = doc
	textures[id] = pages
	recent.push_back(id)
	_trim_cache()

# Keep only these fighters (plus a few recent ones) in memory.
func retain(ids: Array) -> void:
	retained = ids.duplicate()
	for id in ids:
		ensure(id)
	_trim_cache()

func _trim_cache() -> void:
	var spare := CACHE_LIMIT if retained.is_empty() else 0
	for index in range(recent.size() - 2, -1, -1):
		var id: String = recent[index]
		if id in retained:
			continue
		if spare > 0:
			spare -= 1
			continue
		recent.remove_at(index)
		sheets.erase(id)
		textures.erase(id)
		masks.erase(id)

# Rim-light mask for one atlas page (loaded on first use, shares residency).
func mask_page(id: String, page: int) -> Texture2D:
	var doc := sheet(id)
	var loaded: Dictionary = masks.get(id, {})
	if not loaded.has(page) and page < doc.mask_pages.size():
		loaded[page] = load(ATLAS_DIR + String(doc.mask_pages[page]))
		masks[id] = loaded
	return loaded.get(page)

func resident() -> Array:
	return sheets.keys()

func sheet(id: String) -> Dictionary:
	ensure(id)
	return sheets[id]

func clip_size(id: String, clip: String) -> int:
	return (sheet(id).clips[_clip_name(id, clip)] as Array).size()

func clip_frame(id: String, clip: String, offset: int = 0) -> int:
	var frames: Array = sheet(id).clips[_clip_name(id, clip)]
	return int(frames[clampi(offset, 0, frames.size() - 1)])

func phases(id: String, clip: String) -> Array:
	return sheet(id).phases.get(_clip_name(id, clip), [])

func _clip_name(id: String, clip: String) -> String:
	if sheets[id].clips.has(clip):
		return clip
	if clip.begins_with("air_") and sheets[id].clips.has(clip.substr(4)):
		return clip.substr(4)
	return "idle"

# ------------------------------------------------------------- poses
func accent(id: String) -> Color:
	return ACCENTS.get(id, Color("ffc06a"))

func idle_pose(id: String, tick: int) -> int:
	return _loop(id, "idle", tick, int(IDLE_TICKS.get(id, 8)))

func preview_pose(id: String, tick: int) -> int:
	var clip := preview_move(tick)
	if clip.is_empty():
		return idle_pose(id, tick)
	return _pose(id, clip, _segment(tick % PREVIEW_CYCLE - PREVIEW_IDLE, PREVIEW_CYCLE - PREVIEW_IDLE, clip_size(id, clip)))

func preview_move(tick: int) -> String:
	if tick % PREVIEW_CYCLE < PREVIEW_IDLE:
		return ""
	return PREVIEW_CLIPS[(tick / PREVIEW_CYCLE) % PREVIEW_CLIPS.size()]

func preview_lift(tick: int) -> float:
	var clip := preview_move(tick)
	if clip not in ["air_c", "climax"]:
		return 0.0
	var progress := float(tick % PREVIEW_CYCLE - PREVIEW_IDLE) / float(PREVIEW_CYCLE - PREVIEW_IDLE)
	return sin(progress * PI) * (24.0 if clip == "climax" else 43.0)

# Attack art is split into startup / active / recovery phases (counts from the atlas).
func attack_pose(id: String, clip: String, move: Dictionary, frame: int) -> int:
	var phase: Array = phases(id, clip)
	var count := clip_size(id, clip)
	if phase.size() != 3:
		return _pose(id, clip, _segment(frame - 1, int(move.startup) + int(move.active) + int(move.recovery), count))
	var startup: int = int(move.startup)
	var active: int = int(move.active)
	var f: int = frame - 1
	if f < startup:
		return _pose(id, clip, _segment(f, startup, int(phase[0])))
	if f < startup + active:
		return _pose(id, clip, int(phase[0]) + _segment(f - startup, active, int(phase[1])))
	return _pose(id, clip, int(phase[0]) + int(phase[1]) + _segment(f - startup - active, int(move.recovery), int(phase[2])))

func combat_pose(fighter: Dictionary, moves: Dictionary, tick: int, landing_frame: int = -1) -> int:
	var id: String = fighter.id
	if landing_frame >= 0 and fighter.state in ["idle", "walk", "run"]:
		return _pose(id, "land", clampi(landing_frame / 2, 0, 2))
	if fighter.state == "land":
		return _pose(id, "land", clampi(2 - int(fighter.action_timer) / 4, 0, 2))
	match fighter.state:
		"attack":
			var move: Dictionary = moves[fighter.move]
			var clip: String = fighter.move
			var stance: String = move.get("stance", "")
			if stance == "" and fighter.y < 0 and move.get("kind", "strike") == "strike" and not move.get("ground_only", false):
				clip = "air_" + clip
			return attack_pose(id, clip, move, int(fighter.move_frame))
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
			return _pose(id, clip, 0 if fighter.stun > 8 else (1 if fighter.stun > 3 else 2))
		"hit":
			var clip := "air_hit" if fighter.y < 0 else "hit"
			return _pose(id, clip, 0 if fighter.stun > 14 else (1 if fighter.stun > 8 else (2 if fighter.stun > 3 else 3)))
		"air_hit":
			return _pose(id, "air_hit", 0 if fighter.vy < -300 else (1 if fighter.vy < 300 else 2))
		"thrown":
			if String(fighter.get("throw_mode", "")) == "script":
				return _pose(id, "thrown", 1)
			return _pose(id, "thrown", clampi((7 - int(fighter.action_timer)) / 2, 0, 2))
		"throw_hold":
			var hm: Dictionary = moves.get(String(fighter.move), {})
			var sc: Dictionary = hm.get("throw_script", hm.get("cinematic", {}))
			var stages: Array = sc.get("stages", [])
			var st_idx: int = clampi(int(fighter.get("throw_stage", 0)), 0, maxi(0, stages.size() - 1))
			var af: int = int(stages[st_idx].get("atk_frame", st_idx)) if not stages.is_empty() else 0
			return _pose(id, "climax_hold" if String(fighter.move) == "climax" else "throw_hold", af)
		"backdash":
			var bd_elapsed: int = Combat.BACKDASH_TICKS - int(fighter.action_timer)
			return _pose(id, "backdash", _segment(bd_elapsed, Combat.BACKDASH_TICKS, clip_size(id, "backdash")))
		"down":
			if fighter.action_timer <= 12:
				return _pose(id, "rise", 0 if fighter.action_timer > 8 else (1 if fighter.action_timer > 4 else 2))
			return _pose(id, "down", clampi((Combat.KNOCKDOWN_TICKS - int(fighter.action_timer)) / 3, 0, clip_size(id, "down") - 1))
		"evade":
			var elapsed := Combat.ROLL_TICKS - int(fighter.action_timer)
			var pose_count: int = clip_size(id, "evade")
			if elapsed < Combat.ROLL_TICKS - Combat.ROLL_MOBILE:
				return _pose(id, "evade", _segment(elapsed, Combat.ROLL_TICKS - Combat.ROLL_MOBILE, pose_count - 2))
			return _pose(id, "evade", pose_count - 2 + int(fighter.action_timer <= 5))
	return idle_pose(id, tick)

func result_pose(fighter: Dictionary, index: int, winner: int, tick: int) -> int:
	var id: String = fighter.id
	if winner < 0 and fighter.hp > 0:
		return idle_pose(id, tick)
	if index == winner:
		return _pose(id, "victory", mini(tick / 7, clip_size(id, "victory") - 1))
	var clip := "defeat" if fighter.hp <= 0 else "timeout_loss"
	return _pose(id, clip, mini(tick / 5, clip_size(id, clip) - 1))

func intro_pose(id: String, elapsed: int, total: int) -> int:
	var count: int = clip_size(id, "intro")
	return _pose(id, "intro", clampi(elapsed * count / maxi(1, total), 0, count - 1))

# ------------------------------------------------------------- portraits
func portrait_index(id: String) -> int:
	return 20 if id == BOSS_ID else roster.find(id)

func roster_portrait_region(index: int) -> Rect2:
	var tile := float(roster_portraits.get_width()) / float(PORTRAIT_COLS)
	var safe := clampi(index, 0, 20)
	return Rect2(Vector2(safe % PORTRAIT_COLS, safe / PORTRAIT_COLS) * tile, Vector2(tile, tile))

func draw_portrait(canvas: CanvasItem, index: int, position: Vector2, width: float, tint: Color = Color.WHITE) -> void:
	canvas.draw_texture_rect_region(roster_portraits, Rect2(position, Vector2(width, width)), roster_portrait_region(index), tint)

func draw_pose(canvas: CanvasItem, id: String, position: Vector2, facing: int, index: int, tint: Color = Color.WHITE, zoom: float = 1.0, _show_weapon: bool = true, rot_deg: float = 0.0) -> void:
	var doc := sheet(id)
	var frame: Array = doc.frames[clampi(index, 0, doc.frames.size() - 1)]
	var texel := 1.0 / float(doc.scale)
	var source := Rect2(float(frame[1]), float(frame[2]), float(frame[3]), float(frame[4]))
	var destination := Rect2(Vector2(-float(frame[5]), -float(frame[6])) * texel, source.size * texel)
	var page: Texture2D = textures[id][int(frame[0])]
	if absf(rot_deg) > 0.01:
		var pivot := Vector2(0.0, -64.0 * zoom)
		destination.position.y += 64.0
		canvas.draw_set_transform(position + pivot, deg_to_rad(rot_deg * facing), Vector2(zoom * facing, zoom))
	else:
		canvas.draw_set_transform(position, 0.0, Vector2(zoom * facing, zoom))
	canvas.draw_texture_rect_region(page, destination, source, tint)
	canvas.draw_set_transform(Vector2.ZERO)

func _loop(id: String, clip: String, tick: int, delay: int) -> int:
	return clip_frame(id, clip, (tick / delay) % clip_size(id, clip))

func _pose(id: String, clip: String, offset: int = 0) -> int:
	return clip_frame(id, clip, offset)

func _segment(frame: int, duration: int, count: int) -> int:
	return clampi(frame * count / maxi(1, duration), 0, count - 1)
