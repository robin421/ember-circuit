extends RefCounted

const Combat = preload("res://core/combat.gd")
# The poses in each attack clip are ordered startup, active, recovery.
const ATTACK_POSES := {
	"a": [2, 2], "b": [2, 2], "c": [2, 3], "d": [2, 3],
	"special": [3, 2], "special_alt": [3, 2], "super": [4, 3], "throw": [2, 2],
	"combo_bridge": [2, 2], "combo_ender": [2, 3], "super_2": [2, 3],
	"climax": [3, 2], "climax_2": [2, 2], "climax_3": [3, 3],
	"rush_fist": [2, 2], "rush_fist_2": [2, 2], "rush_fist_3": [2, 3],
	"rush_kick": [2, 3], "rush_kick_2": [2, 3], "rush_kick_3": [2, 3],
	"cheat_o": [2, 3], "cheat_o_2": [2, 3], "cheat_o_3": [2, 3], "cheat_o_4": [2, 3],
	"cheat_p": [2, 2], "cheat_p_2": [2, 3],
	"cheat_l": [2, 2], "cheat_l_2": [2, 3], "cheat_l_3": [2, 3],
	"ranged": [3, 2], "special_3": [3, 2], "sig_throw": [2, 2], "taunt": [1, 4],
}
const PORTRAITS := "res://assets/portraits.png"
const ROSTER_PORTRAITS := "res://assets/roster_portraits.png"
const BOSS_PORTRAIT := "res://assets/boss_portrait.png"
const PORTRAIT_COLS := 5
const PORTRAIT_ROWS := 4
const PREVIEW_CLIPS := ["a", "combo_ender", "crouch_c", "special", "super", "climax"]
const PREVIEW_CYCLE := 64
const PREVIEW_IDLE := 18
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

var textures: Dictionary = {}
var sheets: Dictionary = {}
var portraits: Texture2D
var roster_portraits: Texture2D
var boss_portrait: Texture2D

func _init(roster: Array) -> void:
	for id in roster:
		textures[id] = load("res://assets/%s.png" % id)
		sheets[id] = JSON.parse_string(FileAccess.get_file_as_string("res://assets/%s.json" % id))
	if not textures.has("ember") and FileAccess.file_exists("res://assets/ember.json"):
		textures["ember"] = load("res://assets/ember.png")
		sheets["ember"] = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ember.json"))
	portraits = load(PORTRAITS)
	roster_portraits = load(ROSTER_PORTRAITS)
	if ResourceLoader.exists(BOSS_PORTRAIT):
		boss_portrait = load(BOSS_PORTRAIT)

func accent(id: String) -> Color:
	return ACCENTS.get(id, Color("ffc06a"))

func idle_pose(id: String, tick: int) -> int:
	return _loop(id, "idle", tick, int(IDLE_TICKS.get(id, 8)))

func preview_pose(id: String, tick: int) -> int:
	var clip := preview_move(tick)
	if clip.is_empty():
		return idle_pose(id, tick)
	var frame_count: int = sheets[id].clips[clip][1]
	return _pose(id, clip, _segment(tick % PREVIEW_CYCLE - PREVIEW_IDLE, PREVIEW_CYCLE - PREVIEW_IDLE, frame_count))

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

func combat_pose(fighter: Dictionary, moves: Dictionary, tick: int, landing_frame: int = -1) -> int:
	var id: String = fighter.id
	if landing_frame >= 0 and fighter.state in ["idle", "walk", "run"]:
		return _pose(id, "land", clampi(landing_frame / 2, 0, 2))
	match fighter.state:
		"attack":
			var move: Dictionary = moves[fighter.move]
			var move_name: String = fighter.move
			if move_name == "taunt":
				var tcount: int = int(sheets[id].clips.taunt[1])
				return _pose(id, "taunt", clampi((int(fighter.move_frame) - 1) * tcount / 42, 0, tcount - 1))
			var clip := move_name
			var stance: String = move.get("stance", "")
			if stance == "" and fighter.y < 0 and move.get("kind", "strike") == "strike" and not move.get("ground_only", false):
				clip = "air_" + move_name
			var pose_key := move_name if stance == "" else move_name.get_slice("_", 1)
			var span: Array = ATTACK_POSES.get(pose_key, [2, 2])
			var frame: int = fighter.move_frame - 1
			var startup: int = int(move.startup)
			var active: int = int(move.active)
			if frame < startup:
				if span[0] > 1 and frame >= mini(2, startup - 1):
					return _pose(id, clip, span[0] - 1)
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
			if String(fighter.get("throw_mode", "")) == "script":
				return _pose(id, "thrown", 1)
			return _pose(id, "thrown", clampi((7 - int(fighter.action_timer)) / 2, 0, 2))
		"throw_hold":
			var hm: Dictionary = moves.get(String(fighter.move), {})
			var sc: Dictionary = hm.get("throw_script", {})
			var stages: Array = sc.get("stages", [])
			var st_idx: int = clampi(int(fighter.get("throw_stage", 0)), 0, maxi(0, stages.size() - 1))
			var af: int = int(stages[st_idx].get("atk_frame", st_idx)) if not stages.is_empty() else 0
			return _pose(id, "sig_throw", clampi(af, 0, int(sheets[id].clips.sig_throw[1]) - 1))
		"backdash":
			var bd_elapsed: int = Combat.BACKDASH_TICKS - int(fighter.action_timer)
			var bd_count: int = int(sheets[id].clips.backdash[1])
			return _pose(id, "backdash", _segment(bd_elapsed, Combat.BACKDASH_TICKS, bd_count))
		"down":
			if fighter.action_timer <= 8:
				return _pose(id, "rise", int(fighter.action_timer <= 4))
			return _pose(id, "down", clampi((32 - int(fighter.action_timer)) / 2, 0, 3))
		"evade":
			var elapsed := Combat.ROLL_TICKS - int(fighter.action_timer)
			var pose_count: int = sheets[id].clips.evade[1]
			if elapsed < Combat.ROLL_TICKS - Combat.ROLL_MOBILE:
				return _pose(id, "evade", _segment(elapsed, Combat.ROLL_TICKS - Combat.ROLL_MOBILE, pose_count - 2))
			return _pose(id, "evade", pose_count - 2 + int(fighter.action_timer <= 5))
		"burst":
			return _pose(id, "burst", clampi((16 - int(fighter.action_timer)) / 5, 0, 2))
	return idle_pose(id, tick)

func result_pose(fighter: Dictionary, index: int, winner: int, tick: int) -> int:
	var id: String = fighter.id
	if winner < 0 and fighter.hp > 0:
		return idle_pose(id, tick)
	if index == winner:
		var win_size: int = sheets[id].clips.victory[1]
		return _pose(id, "victory", mini(tick / 7, win_size - 1))
	var clip := "defeat" if fighter.hp <= 0 else "timeout_loss"
	var size: int = sheets[id].clips[clip][1]
	return _pose(id, clip, mini(tick / 5, size - 1))

func intro_pose(id: String, elapsed: int, total: int) -> int:
	var count: int = int(sheets[id].clips.intro[1])
	return _pose(id, "intro", clampi(elapsed * count / maxi(1, total), 0, count - 1))

func roster_portrait_region(index: int) -> Rect2:
	var safe := clampi(index, 0, PORTRAIT_COLS * PORTRAIT_ROWS - 1)
	var tile := Vector2(floorf(roster_portraits.get_width() / float(PORTRAIT_COLS)),
		floorf(roster_portraits.get_height() / float(PORTRAIT_ROWS)))
	return Rect2(Vector2(safe % PORTRAIT_COLS, safe / PORTRAIT_COLS) * tile, tile)

func draw_portrait(canvas: CanvasItem, index: int, position: Vector2, width: float, tint: Color = Color.WHITE) -> void:
	if index >= 20 and boss_portrait != null:
		canvas.draw_texture_rect(boss_portrait, Rect2(position, Vector2(width, width)), false, tint)
		return
	if index >= 0 and index < 4:
		var tile := Vector2(floorf(portraits.get_width() / 2.0), floorf(portraits.get_height() / 2.0))
		var source := Rect2(Vector2(index % 2, index / 2) * tile, tile).grow(-9.0)
		var destination := Rect2(position, Vector2(width, width * tile.y / tile.x))
		canvas.draw_texture_rect_region(portraits, destination, source, tint)
		return
	var src := roster_portrait_region(index)
	var dst := Rect2(position, Vector2(width, width))
	canvas.draw_texture_rect_region(roster_portraits, dst, src, tint)

func draw_burst_aura(canvas: CanvasItem, pos: Vector2, colour: Color, tick: int, intense: bool = false) -> void:
	var ring_r := (46.0 if intense else 36.0) + sin(float(tick) * 0.25) * 5.0
	canvas.draw_set_transform(pos + Vector2(0, -4), 0.0, Vector2(1.0, 0.26))
	canvas.draw_arc(Vector2.ZERO, ring_r, 0.0, TAU, 24, Color(colour, 0.72), 4.0 if intense else 2.5)
	canvas.draw_arc(Vector2.ZERO, ring_r * 0.72, 0.0, TAU, 20, Color("fff4d4", 0.55), 2.0)
	canvas.draw_set_transform(Vector2.ZERO)
	var flame_count := 12 if intense else 7
	for idx in range(flame_count):
		var phase := float((tick * 5 + idx * 17) % 52) / 52.0
		var ox := sin(float(idx) * 2.1 + float(tick) * 0.14) * (32.0 if intense else 24.0)
		var base := pos + Vector2(ox, -phase * (145.0 if intense else 108.0))
		var h := (18.0 if intense else 12.0) * (1.0 - phase * 0.65)
		var w := (5.0 if intense else 3.5) * (1.0 - phase * 0.5)
		var col := Color(colour, (1.0 - phase) * (0.72 if intense else 0.52))
		canvas.draw_colored_polygon(PackedVector2Array([
			base + Vector2(0, -h), base + Vector2(w, 0), base + Vector2(0, h * 0.35), base + Vector2(-w, 0),
		]), col)

func _visual_move_box(fighter: Dictionary, move: Dictionary) -> Rect2:
	if not move.has("hitbox"):
		return Rect2()
	var box: Array = move.hitbox
	var facing: int = int(fighter.facing)
	var bx: float = float(box[0])
	var by: float = float(box[1])
	var bw: float = float(box[2])
	var bh: float = float(box[3])
	var offset: float = bx if facing == 1 else -bx - bw
	return Rect2(float(fighter.x) / 100.0 + offset, 420.0 + float(fighter.y) / 100.0 + by, bw, bh)

func _draw_charge(canvas: CanvasItem, foot: Vector2, facing: int, colour: Color, bright: Color, charge: float, tier: float, tick: int) -> void:
	var focus := foot + Vector2(12.0 * facing, -78.0)
	var shrink_r := (66.0 - 44.0 * charge) * tier
	canvas.draw_arc(focus, maxf(8.0, shrink_r), 0.0, TAU, 24, Color(colour, 0.45 + 0.45 * charge), 3.2 * tier)
	canvas.draw_arc(focus, maxf(5.0, shrink_r * 0.58), 0.0, TAU, 20, Color(bright, 0.72), 2.0)
	# Gathering star-glint & inward energy streaks
	var glint_r := (12.0 + 18.0 * charge) * tier
	canvas.draw_line(focus - Vector2(glint_r, 0), focus + Vector2(glint_r, 0), Color(bright, 0.92), 2.8)
	canvas.draw_line(focus - Vector2(0, glint_r), focus + Vector2(0, glint_r), Color(bright, 0.92), 2.8)
	for i in range(8):
		var ang := float(i) * TAU / 8.0 + float(tick) * 0.16
		var dist := (58.0 * (1.0 - charge) + 12.0) * tier
		var p0 := focus + Vector2.from_angle(ang) * dist
		var p1 := focus + Vector2.from_angle(ang) * maxf(4.0, dist - 18.0)
		canvas.draw_line(p0, p1, Color(colour if i % 2 == 0 else bright, 0.78), 2.2)

func _draw_lightning_bolt(canvas: CanvasItem, from_pt: Vector2, to_pt: Vector2, colour: Color, bright: Color, seed_val: int, amp: float, alpha: float) -> void:
	var pts := PackedVector2Array([from_pt])
	var dir := to_pt - from_pt
	var perp := dir.normalized().orthogonal() if dir.length() > 1.0 else Vector2.UP
	for seg in range(1, 5):
		var t := float(seg) / 5.0
		var jag := sin(float(seed_val * 19 + seg * 37)) * amp
		pts.append(from_pt.lerp(to_pt, t) + perp * jag)
	pts.append(to_pt)
	canvas.draw_polyline(pts, Color(colour, 0.82 * alpha), 5.5)
	canvas.draw_polyline(pts, Color(bright, 0.96 * alpha), 2.2)

func _draw_elemental_overlay(canvas: CanvasItem, id: String, center: Vector2, foot: Vector2, facing: int, colour: Color, bright: Color, tier: float, alpha: float, tick: int) -> void:
	var elem: String = String(ELEMENTS.get(id, "flame"))
	match elem:
		"flame":
			var outer_fire := Color("ff4818", 0.76 * alpha)
			var mid_fire := Color("ff9d2e", 0.88 * alpha)
			var core_fire := Color("fff5c2", 0.94 * alpha)
			var tongues := 9 if tier > 1.15 else 6
			for i in range(tongues):
				var ox := (float(i) - float(tongues - 1) * 0.5) * 16.0 * tier * facing
				var rise := (28.0 + float((i * 17 + tick * 7) % 34)) * tier
				var base := center + Vector2(ox, 18.0 - float(i % 3) * 10.0)
				var w := 11.0 * tier
				canvas.draw_colored_polygon(PackedVector2Array([
					base + Vector2(0, -rise), base + Vector2(w, 0), base + Vector2(0, 10.0), base + Vector2(-w, 0)
				]), outer_fire)
				canvas.draw_colored_polygon(PackedVector2Array([
					base + Vector2(0, -rise * 0.68), base + Vector2(w * 0.55, 0), base + Vector2(0, 6.0), base + Vector2(-w * 0.55, 0)
				]), mid_fire)
				canvas.draw_circle(base + Vector2(0, -rise * 0.82), 2.8, core_fire)
		"lightning":
			var bolt_count := 5 if tier > 1.15 else 3
			for i in range(bolt_count):
				var ang := float(i) * TAU / float(bolt_count) + float(tick) * 0.22
				var p0 := center + Vector2.from_angle(ang) * (14.0 * tier)
				var p1 := center + Vector2.from_angle(ang + 0.35 * facing) * ((68.0 + float((i * 23 + tick * 9) % 32)) * tier)
				_draw_lightning_bolt(canvas, p0, p1, colour, Color("ffffff"), tick + i * 7, 13.0 * tier, alpha)
			canvas.draw_arc(center, 34.0 * tier, 0.0, TAU, 24, Color(bright, 0.65 * alpha), 2.5)
		"shadow":
			var void_col := Color(0.06, 0.02, 0.12, 0.84 * alpha)
			var neon_col := Color("ff4ad8", 0.90 * alpha)
			for i in range(4 if tier > 1.15 else 3):
				var dy := (float(i) - 1.5) * 20.0 * tier
				var a := center + Vector2(-56.0 * facing * tier, dy - 18.0)
				var b := center + Vector2(68.0 * facing * tier, dy + 14.0)
				_slash(canvas, a, b, Vector2(22.0 * facing, -26.0), void_col, 16.0 * tier)
				_slash(canvas, a + Vector2(4 * facing, -2), b, Vector2(22.0 * facing, -26.0), neon_col, 5.5 * tier)
		"gale":
			var wind_col := Color(colour.lightened(0.25), 0.78 * alpha)
			for i in range(6 if tier > 1.15 else 4):
				var ang := float(i) * TAU / 6.0 + float(tick) * 0.26
				var p0 := center + Vector2(cos(ang) * 44.0 * tier, sin(ang) * 26.0 * tier)
				var p1 := p0 + Vector2(-sin(ang) * 34.0 * facing, cos(ang) * 18.0)
				canvas.draw_line(p0, p1, wind_col, 3.6 * tier)
				canvas.draw_line(p0 + Vector2(0, -3), p1, Color(bright, 0.85 * alpha), 1.8)
		"quake":
			var gp := Vector2(center.x, 420.0 + foot.y - 420.0)
			for i in range(7 if tier > 1.15 else 4):
				var sx := gp.x + (float(i) - 3.0) * 22.0 * tier
				var sy := 418.0 - float((i * 19 + tick * 8) % 54) * tier
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(sx, sy - 6.0), Vector2(sx + 6.0, sy), Vector2(sx + 1.0, sy + 6.0), Vector2(sx - 5.0, sy + 2.0)
				]), Color("3b312a", 0.90 * alpha))
				canvas.draw_line(Vector2(sx, sy - 6.0), Vector2(sx + 6.0, sy), Color(colour, 0.95 * alpha), 2.2)

func draw_special(canvas: CanvasItem, fighter: Dictionary, move: Dictionary, _box: Rect2, shake: Vector2, tick: int = 0) -> void:
	var facing: int = int(fighter.facing)
	var foot := Vector2(float(fighter.x) / 100.0, 420.0 + float(fighter.y) / 100.0) + shake
	var colour: Color = accent(fighter.id)
	var deep := colour.darkened(0.32)
	var bright := colour.lightened(0.66)
	var mname: String = String(fighter.move)
	var is_cheat: bool = mname.begins_with("cheat_")
	var is_climax: bool = mname.begins_with("climax") or is_cheat
	var is_super: bool = mname.begins_with("super")
	var tier := 1.55 if is_climax else (1.28 if is_super else 1.08)
	var vfx_type: String = String(move.get("vfx", ""))
	if vfx_type in ["orochinagi_charge", "orochinagi"]:
		colour = Color("ff641e")
		deep = Color("b51f0a")
		bright = Color("fff2a6")
	elif vfx_type in ["yaotome_dash", "yaotome_slash", "yaotome_pillar"]:
		colour = Color("c93cff")
		deep = Color("2d0748")
		bright = Color("ff9df2")
	elif vfx_type in ["tatsumaki", "genei_kick"] and is_cheat:
		colour = Color("4ef2ff")
		deep = Color("165a96")
		bright = Color("fff5c4")
	var mframe: int = int(fighter.move_frame)
	var startup: int = int(move.startup)
	var active: int = int(move.active)

	# Phase 1: Startup charge chi rings & glow (frames 1..startup)
	if mframe <= startup:
		var charge := clampf(float(mframe) / maxf(1.0, float(startup)), 0.0, 1.0)
		_draw_charge(canvas, foot, facing, colour, bright, charge, tier, tick)
		if vfx_type in ["orochinagi_charge", "orochinagi"]:
			var palm := foot + Vector2(24.0 * facing, -88.0)
			canvas.draw_circle(palm, 18.0 + 18.0 * charge, Color("ff4810", 0.55))
			canvas.draw_circle(palm, 10.0 + 10.0 * charge, Color("ffd45e", 0.90))
			canvas.draw_circle(palm, 5.0 + 5.0 * charge, Color("ffffff", 0.96))
		elif vfx_type in ["yaotome_dash", "yaotome_slash", "yaotome_pillar"]:
			var claw := foot + Vector2(18.0 * facing, -74.0)
			canvas.draw_circle(claw, 22.0 + 14.0 * charge, Color(0.08, 0.01, 0.16, 0.68))
			canvas.draw_arc(claw, 26.0 + 10.0 * charge, 0.0, TAU, 22, Color("f04eff", 0.90), 3.4)
		return

	# Phase 2 & 3: Active eruption + extended lingering follow-through fade
	var linger_frames := 34 if is_climax else (24 if is_super else 14)
	if mframe > startup + active + linger_frames:
		return
	var fade := 1.0 if mframe <= startup + active else clampf(1.0 - float(mframe - startup - active) / float(linger_frames + 1), 0.0, 1.0)
	var bloom := tier * (1.0 + (1.0 - fade) * 0.26)

	# Ground shockwave for command throws across active + linger
	if move.get("kind", "strike") == "command_throw":
		_draw_seismic(canvas, foot + Vector2(36.0 * facing, 0), colour, bright, bloom, tick, fade)
		_draw_elemental_overlay(canvas, fighter.id, foot + Vector2(36.0 * facing, -56.0), foot, facing, colour, bright, bloom, fade, tick)
		return

	var box := _visual_move_box(fighter, move)
	if not box.has_area():
		return

	var center := box.get_center() + shake
	var near_x := center.x - float(facing) * box.size.x * 0.45
	var far_x := center.x + float(facing) * box.size.x * 0.54
	var progress := clampf(float(mframe - startup) / maxf(1.0, float(active + 4)), 0.0, 1.0)

	# 0a. Kyo Kusanagi: 里百八式·大蛇薙 (Half-screen roaring crimson/gold flame wall!)
	if vfx_type == "orochinagi":
		_draw_orochinagi_wall(canvas, foot, box, facing, progress, fade, tick)
		return
	if vfx_type == "orochinagi_charge":
		var palm_pt := foot + Vector2(22.0 * facing, -84.0)
		canvas.draw_circle(palm_pt, 32.0 * fade, Color("ff3d0a", 0.55 * fade))
		canvas.draw_circle(palm_pt, 18.0 * fade, Color("ffbe3d", 0.90 * fade))
		canvas.draw_circle(palm_pt, 9.0 * fade, Color("fffbe0", 0.96 * fade))
		_slash(canvas, palm_pt - Vector2(18.0 * facing, -26.0), palm_pt + Vector2(96.0 * facing, -24.0), Vector2(36.0 * facing, -46.0), Color("ff4410", 0.85 * fade), 28.0)
		_slash(canvas, palm_pt - Vector2(10.0 * facing, -16.0), palm_pt + Vector2(88.0 * facing, -18.0), Vector2(28.0 * facing, -34.0), Color("ffe680", 0.96 * fade), 10.0)
		_draw_sparks(canvas, palm_pt + Vector2(44.0 * facing, -8.0), facing, Color("ff621c"), Color("fff2aa"), 14, tick, 82.0, fade)
		return

	# 0b. Iori Yagami: 禁式·八稚女 (Shadow Dash -> X-Claw Frenzy -> Towering Purple Demon-Fire Pillar!)
	if vfx_type == "yaotome_dash":
		_draw_yaotome_dash(canvas, foot, facing, fade, tick)
		return
	if vfx_type == "yaotome_slash":
		_draw_yaotome_slash(canvas, center, facing, progress, fade, tick)
		return
	if vfx_type == "yaotome_pillar":
		_draw_yaotome_pillar(canvas, Vector2(center.x, 420.0 + shake.y), facing, progress, fade, tick)
		return

	# 0c. Ryu: 龙卷旋风脚 (4-ring airborne hurricane cyclone!)
	if vfx_type == "tatsumaki":
		_draw_tatsumaki_vortex(canvas, foot, facing, colour, deep, bright, bloom, progress, fade, tick)
		return

	# 0d. Robert Garcia: 幻影百裂脚 (Fanned supersonic phantom kick barrage!)
	if vfx_type == "genei_kick":
		_draw_genei_kick(canvas, foot, box, facing, colour, deep, bright, bloom, fade, tick)
		return

	# 0e. Full 20-Character KOF Master Signature VFX Dispatch (30 bespoke KOF visuals!)
	if _draw_kof_vfx(canvas, fighter, move, vfx_type, foot, box, center, near_x, far_x, facing, colour, deep, bright, bloom, progress, fade, tick, shake):
		return

	# 1. Spin / Tornado rings
	if vfx_type == "spin" or move.get("spin", false):
		var orbit := foot + Vector2(10.0 * facing, -82.0)
		var rings := 4 if is_climax else (3 if is_super else 2)
		for trail in range(rings):
			var outer := PackedVector2Array()
			var inner := PackedVector2Array()
			var rx := (114.0 + float(trail) * 18.0) * bloom
			var ry := (26.0 + float(trail) * 9.0) * bloom
			for point in range(21):
				var angle := progress * TAU * 1.4 + float(trail) * (TAU / float(rings)) - float(point) * 0.22
				var pt := orbit + Vector2(cos(angle) * rx * facing, sin(angle) * ry + float(trail - 1) * 17.0)
				outer.append(pt)
				if point < 14:
					inner.append(pt + Vector2(0, -3.0))
			canvas.draw_polyline(outer, Color(deep, 0.55 * fade), (18.0 - float(trail) * 2.5) * bloom)
			canvas.draw_polyline(outer, Color(colour, (0.88 - float(trail) * 0.14) * fade), (10.0 - float(trail) * 1.5) * bloom)
			canvas.draw_polyline(inner, Color(bright, 0.94 * fade), 3.2)
		_draw_sparks(canvas, orbit, facing, colour, bright, 14 if is_climax else 8, tick, 102.0 * bloom, fade)
		_draw_elemental_overlay(canvas, fighter.id, orbit, foot, facing, colour, bright, bloom, fade, tick)
		return

	# 2. Rising pillar / Shoryuken flame dragon / meteor dive
	if vfx_type == "pillar" or move.has("launch"):
		canvas.draw_set_transform(foot + Vector2(22.0 * facing, -3.0), 0.0, Vector2(1.0, 0.28))
		canvas.draw_arc(Vector2.ZERO, 48.0 * bloom, 0.0, TAU, 26, Color(colour, 0.82 * fade), 4.8)
		canvas.draw_arc(Vector2.ZERO, 72.0 * bloom, 0.0, TAU, 26, Color(bright, 0.60 * fade), 2.8)
		canvas.draw_set_transform(Vector2.ZERO)
		var p_start := foot + Vector2(14.0 * facing, -10.0)
		var p_end := foot + Vector2(102.0 * facing * bloom, -190.0 * bloom)
		_slash(canvas, p_start, p_end, Vector2(92.0 * facing, -28.0), Color(deep, 0.58 * fade), 38.0 * bloom)
		_slash(canvas, p_start + Vector2(6.0 * facing, -12.0), p_end + Vector2(-8.0 * facing, 8.0), Vector2(70.0 * facing, -18.0), Color(colour, 0.92 * fade), 22.0 * bloom)
		_slash(canvas, p_start + Vector2(10.0 * facing, -24.0), p_end + Vector2(-14.0 * facing, 14.0), Vector2(50.0 * facing, -10.0), Color(bright, 0.98 * fade), 8.0 * bloom)
		if is_climax or is_super or mname == "combo_ender":
			_slash(canvas, p_start + Vector2(36.0 * facing, -4.0), p_end + Vector2(28.0 * facing, 16.0), Vector2(-38.0 * facing, -30.0), Color(colour, 0.80 * fade), 16.0 * bloom)
		_draw_sparks(canvas, center, facing, colour, bright, 14 if is_climax else 8, tick, 86.0 * bloom, fade)
		_draw_elemental_overlay(canvas, fighter.id, center, foot, facing, colour, bright, bloom, fade, tick)
		return

	# 3. Linear thrust lance / Buster Wolf sonic cone
	if vfx_type == "thrust":
		var tip := Vector2(far_x + 22.0 * facing * bloom, center.y)
		var tail := Vector2(near_x - 28.0 * facing, center.y)
		var cone_h := (30.0 if is_climax else 21.0) * bloom
		canvas.draw_colored_polygon(PackedVector2Array([
			tail + Vector2(0, -cone_h), tip, tail + Vector2(0, cone_h), tail + Vector2(30.0 * facing, 0),
		]), Color(deep, 0.48 * fade))
		canvas.draw_colored_polygon(PackedVector2Array([
			tail + Vector2(16.0 * facing, -cone_h * 0.58), tip, tail + Vector2(16.0 * facing, cone_h * 0.58), tail + Vector2(42.0 * facing, 0),
		]), Color(colour, 0.88 * fade))
		canvas.draw_line(tail + Vector2(22.0 * facing, 0), tip + Vector2(16.0 * facing, 0), Color(bright, 0.98 * fade), 5.2 * bloom)
		# Sonic boom shock rings along the lance
		for ring_i in range(3):
			var rx_pt := tail.lerp(tip, 0.35 + float(ring_i) * 0.25)
			canvas.draw_set_transform(rx_pt, 0.0, Vector2(0.32, 1.0))
			canvas.draw_arc(Vector2.ZERO, (24.0 + float(ring_i) * 10.0) * bloom, 0.0, TAU, 20, Color(bright, 0.78 * fade), 2.6)
			canvas.draw_set_transform(Vector2.ZERO)
		for ray in range(8):
			var ang := float(ray) * TAU / 8.0 + float(tick) * 0.14
			var rlen := (38.0 if ray % 2 == 0 else 22.0) * bloom
			canvas.draw_line(tip, tip + Vector2.from_angle(ang) * rlen, Color(bright, 0.96 * fade), 3.4 if ray % 2 == 0 else 2.0)
		_draw_elemental_overlay(canvas, fighter.id, center, foot, facing, colour, bright, bloom, fade, tick)
		return

	# 4. Seismic Power Geyser / heavy grappler impact
	if vfx_type == "seismic" or move.has("knockdown"):
		_draw_seismic(canvas, Vector2(far_x - 16.0 * facing, 420.0 + shake.y), colour, bright, bloom, tick, fade)
		var arc_from := Vector2(near_x, center.y - 92.0 * bloom)
		var arc_to := Vector2(far_x, 418.0 + shake.y)
		_slash(canvas, arc_from, arc_to, Vector2(58.0 * facing, -38.0 * bloom), Color(deep, 0.58 * fade), 34.0 * bloom)
		_slash(canvas, arc_from + Vector2(6.0 * facing, 8.0), arc_to, Vector2(46.0 * facing, -28.0 * bloom), Color(colour, 0.90 * fade), 18.0 * bloom)
		_slash(canvas, arc_from + Vector2(12.0 * facing, 14.0), arc_to, Vector2(36.0 * facing, -18.0 * bloom), Color(bright, 0.98 * fade), 6.0 * bloom)
		_draw_elemental_overlay(canvas, fighter.id, center, foot, facing, colour, bright, bloom, fade, tick)
		return

	# 5. Sweeping multi-ribbon crescent slash wave (KOF/SF blade & strike finishers)
	var from_pt := Vector2(near_x - 14.0 * facing, center.y - box.size.y * 0.76 * bloom)
	var to_pt := Vector2(far_x + 18.0 * facing, center.y + box.size.y * 0.60 * bloom)
	var bend := Vector2(64.0 * facing * bloom, -24.0 * bloom)
	_slash(canvas, from_pt, to_pt, bend, Color(deep, 0.55 * fade), 36.0 * bloom)
	_slash(canvas, from_pt + Vector2(6.0 * facing, 5.0), to_pt, bend * 0.88, Color(colour, 0.90 * fade), 20.0 * bloom)
	_slash(canvas, from_pt + Vector2(12.0 * facing, 10.0), to_pt, bend * 0.75, Color(bright, 0.98 * fade), 6.5 * bloom)
	if is_climax or is_super or mname == "combo_ender":
		var from2 := Vector2(near_x, center.y + box.size.y * 0.66 * bloom)
		var to2 := Vector2(far_x + 22.0 * facing, center.y - box.size.y * 0.68 * bloom)
		_slash(canvas, from2, to2, Vector2(48.0 * facing * bloom, 18.0 * bloom), Color(colour, 0.80 * fade), 16.0 * bloom)
		_slash(canvas, from2 + Vector2(8.0 * facing, -4.0), to2, Vector2(38.0 * facing * bloom, 12.0 * bloom), Color(bright, 0.94 * fade), 4.5 * bloom)
	_draw_sparks(canvas, center, facing, colour, bright, 14 if is_climax else 8, tick, 82.0 * bloom, fade)
	_draw_elemental_overlay(canvas, fighter.id, center, foot, facing, colour, bright, bloom, fade, tick)

func _draw_orochinagi_wall(canvas: CanvasItem, foot: Vector2, box: Rect2, facing: int, progress: float, fade: float, tick: int) -> void:
	var reach := box.size.x * clampf(0.45 + progress * 0.85, 0.45, 1.15)
	var base_x := foot.x + 12.0 * facing
	var ground_y := 420.0 + (foot.y - 420.0) * 0.15
	# Scorched fiery carpet on ground
	canvas.draw_set_transform(Vector2(base_x + reach * 0.52 * facing, ground_y), 0.0, Vector2(1.0, 0.22))
	canvas.draw_arc(Vector2.ZERO, reach * 0.55, 0.0, TAU, 32, Color("ff4810", 0.78 * fade), 8.0)
	canvas.draw_arc(Vector2.ZERO, reach * 0.36, 0.0, TAU, 26, Color("ffe37a", 0.85 * fade), 4.0)
	canvas.draw_set_transform(Vector2.ZERO)
	# Sweeping giant crescent fire wall (4 thermal layers)
	var tip_x := base_x + reach * facing
	var top_y := ground_y - 215.0 * (0.78 + 0.22 * progress)
	var outer_poly := PackedVector2Array([
		Vector2(base_x - 16.0 * facing, ground_y),
		Vector2(base_x + reach * 0.24 * facing, top_y + 12.0),
		Vector2(base_x + reach * 0.68 * facing, top_y - 16.0),
		Vector2(tip_x + 28.0 * facing, ground_y - 96.0),
		Vector2(tip_x + 12.0 * facing, ground_y),
	])
	canvas.draw_colored_polygon(outer_poly, Color("cc1c08", 0.68 * fade))
	var mid_poly := PackedVector2Array([
		Vector2(base_x, ground_y),
		Vector2(base_x + reach * 0.28 * facing, top_y + 34.0),
		Vector2(base_x + reach * 0.66 * facing, top_y + 8.0),
		Vector2(tip_x + 10.0 * facing, ground_y - 72.0),
		Vector2(tip_x - 6.0 * facing, ground_y),
	])
	canvas.draw_colored_polygon(mid_poly, Color("ff6c14", 0.86 * fade))
	var core_poly := PackedVector2Array([
		Vector2(base_x + 14.0 * facing, ground_y),
		Vector2(base_x + reach * 0.34 * facing, top_y + 70.0),
		Vector2(base_x + reach * 0.64 * facing, top_y + 46.0),
		Vector2(tip_x - 14.0 * facing, ground_y - 46.0),
		Vector2(tip_x - 24.0 * facing, ground_y),
	])
	canvas.draw_colored_polygon(core_poly, Color("ffe26a", 0.92 * fade))
	# Roaring forward slash arc + 14 towering flame tongues
	_slash(canvas, Vector2(base_x, ground_y - 26.0), Vector2(tip_x + 18.0 * facing, top_y + 18.0),
		Vector2(66.0 * facing, -54.0), Color("fff9d6", 0.96 * fade), 18.0)
	for i in range(14):
		var ratio := float(i) / 13.0
		var fx := base_x + reach * ratio * facing
		var h := (95.0 + float((i * 29 + tick * 13) % 105)) * (0.65 + 0.45 * sin(ratio * PI))
		var w := 18.0 + float(i % 3) * 6.0
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(fx, ground_y - h), Vector2(fx + w, ground_y - h * 0.3),
			Vector2(fx, ground_y), Vector2(fx - w, ground_y - h * 0.3),
		]), Color("ff5210" if i % 2 == 0 else "ffaa26", 0.78 * fade))
		canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(fx, ground_y - h * 0.72), Vector2(fx + w * 0.45, ground_y - h * 0.2),
			Vector2(fx, ground_y), Vector2(fx - w * 0.45, ground_y - h * 0.2),
		]), Color("fff7cc", 0.88 * fade))
	_draw_sparks(canvas, Vector2(base_x + reach * 0.62 * facing, ground_y - 98.0), facing, Color("ff5e18"), Color("fff8cc"), 20, tick, 145.0, fade)

func _draw_yaotome_dash(canvas: CanvasItem, foot: Vector2, facing: int, fade: float, tick: int) -> void:
	var void_col := Color(0.05, 0.01, 0.11, 0.88 * fade)
	var violet := Color("b42eff", 0.90 * fade)
	var magenta := Color("ff48db", 0.95 * fade)
	var body := foot + Vector2(0.0, -56.0)
	for i in range(5):
		var dy := (float(i) - 2.0) * 16.0
		var p0 := body + Vector2(42.0 * facing, dy)
		var p1 := body + Vector2(-(120.0 + float((i * 23 + tick * 11) % 75)) * facing, dy + sin(float(tick + i)) * 8.0)
		canvas.draw_line(p0, p1, void_col, 16.0 - float(i) * 1.5)
		canvas.draw_line(p0, p1, violet if i % 2 == 0 else magenta, 5.2)
		canvas.draw_line(p0, p0.lerp(p1, 0.55), Color("ffd8ff", 0.92 * fade), 2.2)
	_slash(canvas, foot + Vector2(-46.0 * facing, -88.0), foot + Vector2(88.0 * facing, -36.0),
		Vector2(30.0 * facing, -26.0), magenta, 12.0)
	_draw_sparks(canvas, body + Vector2(20.0 * facing, 0), -facing, Color("c43cff"), Color("ffb8ff"), 12, tick, 78.0, fade)

func _draw_yaotome_slash(canvas: CanvasItem, center: Vector2, facing: int, progress: float, fade: float, tick: int) -> void:
	var void_col := Color(0.05, 0.01, 0.11, 0.90 * fade)
	var violet := Color("b936ff", 0.92 * fade)
	var magenta := Color("ff4ad8", 0.96 * fade)
	var bright := Color("ffe6ff", 0.98 * fade)
	# Criss-crossing demonic X-claw frenzies
	var slashes := [
		[Vector2(-86.0 * facing, -84.0), Vector2(96.0 * facing, 74.0), Vector2(28.0 * facing, -26.0)],
		[Vector2(-78.0 * facing, 78.0), Vector2(98.0 * facing, -82.0), Vector2(26.0 * facing, 28.0)],
		[Vector2(-94.0 * facing, -16.0), Vector2(106.0 * facing, 22.0), Vector2(18.0 * facing, -34.0)],
		[Vector2(-68.0 * facing, -92.0), Vector2(88.0 * facing, 44.0), Vector2(-24.0 * facing, 24.0)],
	]
	for idx in range(slashes.size()):
		var s: Array = slashes[idx]
		var jitter := Vector2(sin(float(tick * 3 + idx * 11)) * 8.0, cos(float(tick * 2 + idx * 7)) * 6.0)
		var a: Vector2 = center + s[0] + jitter
		var b: Vector2 = center + s[1] + jitter
		var c: Vector2 = s[2]
		_slash(canvas, a, b, c, void_col, 30.0)
		_slash(canvas, a, b, c * 0.92, violet if idx % 2 == 0 else magenta, 15.0)
		_slash(canvas, a + Vector2(4.0 * facing, -2.0), b, c * 0.82, bright, 4.8)
	canvas.draw_arc(center, (44.0 + 36.0 * progress), 0.0, TAU, 26, magenta, 4.2)
	_draw_sparks(canvas, center, facing, Color("d448ff"), Color("ffe8ff"), 18, tick, 108.0, fade)

func _draw_yaotome_pillar(canvas: CanvasItem, ground_pt: Vector2, facing: int, progress: float, fade: float, tick: int) -> void:
	var h := 335.0 * clampf(0.45 + progress * 0.72, 0.45, 1.05)
	var w := 88.0 * (1.0 + (1.0 - fade) * 0.25)
	# Expanding ground demonic shock rings
	canvas.draw_set_transform(ground_pt, 0.0, Vector2(1.0, 0.24))
	canvas.draw_arc(Vector2.ZERO, 96.0 + 55.0 * progress, 0.0, TAU, 30, Color("c43cff", 0.90 * fade), 7.5)
	canvas.draw_arc(Vector2.ZERO, 145.0 + 70.0 * progress, 0.0, TAU, 32, Color("ff5ce2", 0.72 * fade), 4.0)
	canvas.draw_set_transform(Vector2.ZERO)
	# Towering dark-core + violet + neon-magenta + white-hot pillar
	canvas.draw_colored_polygon(PackedVector2Array([
		ground_pt + Vector2(-w * 1.15, 0), ground_pt + Vector2(-w * 0.76, -h),
		ground_pt + Vector2(w * 0.76, -h), ground_pt + Vector2(w * 1.15, 0),
	]), Color(0.06, 0.01, 0.14, 0.88 * fade))
	canvas.draw_colored_polygon(PackedVector2Array([
		ground_pt + Vector2(-w * 0.84, 0), ground_pt + Vector2(-w * 0.56, -h * 0.96),
		ground_pt + Vector2(w * 0.56, -h * 0.96), ground_pt + Vector2(w * 0.84, 0),
	]), Color("9e24ff", 0.84 * fade))
	canvas.draw_colored_polygon(PackedVector2Array([
		ground_pt + Vector2(-w * 0.48, 0), ground_pt + Vector2(-w * 0.28, -h * 0.90),
		ground_pt + Vector2(w * 0.28, -h * 0.90), ground_pt + Vector2(w * 0.48, 0),
	]), Color("ff4ee2", 0.92 * fade))
	canvas.draw_colored_polygon(PackedVector2Array([
		ground_pt + Vector2(-w * 0.20, 0), ground_pt + Vector2(-w * 0.10, -h * 0.82),
		ground_pt + Vector2(w * 0.10, -h * 0.82), ground_pt + Vector2(w * 0.20, 0),
	]), Color("fff2ff", 0.96 * fade))
	# 3 rising helical flame rings + jagged demon lightning
	for r_i in range(3):
		var ry := ground_pt.y - (68.0 + float(r_i) * 86.0 + float(tick * 7 % 26))
		canvas.draw_set_transform(Vector2(ground_pt.x, ry), 0.0, Vector2(1.0, 0.28))
		canvas.draw_arc(Vector2.ZERO, w * (1.28 - float(r_i) * 0.12), 0.0, TAU, 26, Color("ff78f0", 0.86 * fade), 4.5)
		canvas.draw_set_transform(Vector2.ZERO)
	for b_i in range(4):
		var bx := ground_pt.x + (float(b_i) - 1.5) * 44.0
		_draw_lightning_bolt(canvas, Vector2(bx, ground_pt.y), Vector2(bx + (float(b_i % 2) * 2.0 - 1.0) * 32.0, ground_pt.y - h * 0.94), Color("c43cff"), Color("ffffff"), tick + b_i * 13, 18.0, fade)
	_draw_sparks(canvas, ground_pt + Vector2(0, -h * 0.45), facing, Color("d448ff"), Color("ffe8ff"), 22, tick, 140.0, fade)

func _draw_tatsumaki_vortex(canvas: CanvasItem, foot: Vector2, facing: int, colour: Color, deep: Color, bright: Color, bloom: float, progress: float, fade: float, tick: int) -> void:
	var orbit := foot + Vector2(6.0 * facing, -88.0)
	# 4 stacked tilted aerodynamic hurricane rings swirling around the spinning kick
	for ring in range(4):
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		var rx := (108.0 + float(ring) * 16.0) * minf(1.25, bloom)
		var ry := (22.0 + float(ring) * 6.0)
		var y_off := (float(ring) - 1.5) * 24.0
		for pt_i in range(24):
			var ang := progress * TAU * 2.2 + float(ring) * 1.45 - float(pt_i) * 0.24
			var pt := orbit + Vector2(cos(ang) * rx * facing, sin(ang) * ry + y_off)
			outer.append(pt)
			if pt_i < 14:
				inner.append(pt + Vector2(0, -3.0))
		canvas.draw_polyline(outer, Color(deep, 0.56 * fade), 15.0 - float(ring) * 2.0)
		canvas.draw_polyline(outer, Color(colour, 0.92 * fade), 8.5 - float(ring) * 1.2)
		canvas.draw_polyline(inner, Color(bright, 0.96 * fade), 3.4)
	# Ground cyclone draft ring under airborne fighter
	canvas.draw_set_transform(Vector2(foot.x, 420.0), 0.0, Vector2(1.0, 0.24))
	canvas.draw_arc(Vector2.ZERO, 68.0 + sin(float(tick) * 0.4) * 12.0, 0.0, TAU, 24, Color(bright, 0.72 * fade), 3.5)
	canvas.draw_set_transform(Vector2.ZERO)
	_draw_sparks(canvas, orbit, facing, colour, bright, 14, tick, 108.0, fade)

func _draw_genei_kick(canvas: CanvasItem, foot: Vector2, box: Rect2, facing: int, colour: Color, deep: Color, bright: Color, bloom: float, fade: float, tick: int) -> void:
	var hip := foot + Vector2(8.0 * facing, -84.0)
	var reach := maxf(118.0, box.size.x * 1.05) * minf(1.22, bloom)
	# 9 fanned high-speed Robert Garcia phantom kick shock cones
	for k in range(9):
		var frac := (float(k) / 8.0) - 0.5
		var ang := frac * 0.92 + sin(float(tick * 5 + k * 7)) * 0.04
		var dir := Vector2(cos(ang) * facing, sin(ang))
		var perp := dir.orthogonal()
		var k_len := reach * (0.82 + 0.24 * cos(frac * PI))
		var tip := hip + dir * k_len
		var base_w := 9.0 if k % 2 == 0 else 6.0
		var col := colour if k % 2 == 0 else colour.lightened(0.28)
		canvas.draw_colored_polygon(PackedVector2Array([
			hip + perp * base_w, tip, hip - perp * base_w, hip + dir * 24.0,
		]), Color(deep, 0.42 * fade))
		canvas.draw_line(hip + dir * 22.0, tip, Color(col, 0.88 * fade), 7.2 if k % 2 == 0 else 4.8)
		canvas.draw_line(hip + dir * 34.0, tip + dir * 8.0, Color(bright, 0.96 * fade), 2.6)
		# Flashing supersonic boot impact flare at alternating tips
		if (k + tick) % 3 == 0:
			canvas.draw_circle(tip, 8.5 * fade, Color(bright, 0.92 * fade))
			canvas.draw_arc(tip, 16.0, 0.0, TAU, 16, Color(colour, 0.85 * fade), 2.6)
	# Twin Mach sonic boom rings perpendicular to the kick barrage
	for r_i in range(2):
		var rx_pt := hip + Vector2((52.0 + float(r_i) * 44.0) * facing, 0.0)
		canvas.draw_set_transform(rx_pt, 0.0, Vector2(0.30, 1.0))
		canvas.draw_arc(Vector2.ZERO, (44.0 + float(r_i) * 14.0), 0.0, TAU, 22, Color(bright, 0.82 * fade), 3.0)
		canvas.draw_set_transform(Vector2.ZERO)
	_draw_sparks(canvas, hip + Vector2(reach * 0.72 * facing, 0.0), facing, colour, bright, 16, tick, 96.0, fade)

func _draw_seismic(canvas: CanvasItem, ground_pt: Vector2, colour: Color, bright: Color, tier: float, tick: int, alpha: float = 1.0) -> void:
	canvas.draw_set_transform(ground_pt, 0.0, Vector2(1.0, 0.26))
	canvas.draw_arc(Vector2.ZERO, 56.0 * tier, 0.0, TAU, 26, Color(colour, 0.88 * alpha), 6.0)
	canvas.draw_arc(Vector2.ZERO, 88.0 * tier, 0.0, TAU, 28, Color(bright, 0.68 * alpha), 3.4)
	canvas.draw_set_transform(Vector2.ZERO)
	# Erupting Terry Power Geyser vertical light column + ground shards
	var col_h := 115.0 * tier * alpha
	canvas.draw_colored_polygon(PackedVector2Array([
		ground_pt + Vector2(-28.0 * tier, 0), ground_pt + Vector2(-10.0 * tier, -col_h),
		ground_pt + Vector2(10.0 * tier, -col_h), ground_pt + Vector2(28.0 * tier, 0)
	]), Color(colour, 0.42 * alpha))
	canvas.draw_colored_polygon(PackedVector2Array([
		ground_pt + Vector2(-12.0 * tier, 0), ground_pt + Vector2(-4.0 * tier, -col_h * 0.85),
		ground_pt + Vector2(4.0 * tier, -col_h * 0.85), ground_pt + Vector2(12.0 * tier, 0)
	]), Color(bright, 0.72 * alpha))
	for shard in range(10):
		var angle := -PI * (0.14 + 0.72 * float(shard) / 9.0)
		var dist := (28.0 + float((shard * 19 + tick * 6) % 52)) * tier
		var pt := ground_pt + Vector2.from_angle(angle) * dist
		canvas.draw_line(ground_pt + Vector2.from_angle(angle) * 12.0, pt, Color(colour, 0.85 * alpha), 3.2)
		canvas.draw_circle(pt, 3.6, Color(bright, 0.92 * alpha))

func _draw_sparks(canvas: CanvasItem, center: Vector2, facing: int, colour: Color, bright: Color, count: int, tick: int, radius: float, alpha: float = 1.0) -> void:
	for idx in range(count):
		var ang := float(idx) * TAU / float(count) + float(tick) * 0.11
		var r0 := radius * (0.35 + float((idx * 13 + tick * 5) % 42) / 80.0)
		var p0 := center + Vector2(cos(ang) * r0 * facing, sin(ang) * r0 * 0.65)
		var p1 := p0 + Vector2(cos(ang) * 18.0 * facing, sin(ang) * 14.0)
		canvas.draw_line(p0, p1, Color(colour if idx % 2 == 0 else bright, 0.92 * alpha), 2.8 if idx % 2 == 0 else 2.0)

func _slash(canvas: CanvasItem, from: Vector2, to: Vector2, curve: Vector2, colour: Color, width: float) -> void:
	var path := PackedVector2Array()
	for index in range(15):
		var progress := float(index) / 14.0
		path.append(from.lerp(to, progress) + curve * sin(progress * PI))
	for index in range(1, path.size()):
		var t := float(index) / float(path.size())
		var w := width * sin(t * PI) + 2.0
		canvas.draw_line(path[index - 1], path[index], colour, w)

func _draw_kof_vfx(canvas: CanvasItem, fighter: Dictionary, _move: Dictionary, vfx_type: String, foot: Vector2, box: Rect2, center: Vector2, near_x: float, far_x: float, facing: int, colour: Color, deep: Color, bright: Color, bloom: float, progress: float, fade: float, tick: int, shake: Vector2) -> bool:
	var ground_y := 420.0 + shake.y
	match vfx_type:
		"power_geyser":
			# Terry Bogard: 3-stage towering golden-crimson fire geyser columns erupting progressively!
			for col_i in range(3):
				var stage_t := clampf(0.68 + progress * 1.35 - float(col_i) * 0.28, 0.0, 1.0)
				if stage_t <= 0.05:
					continue
				var gx := foot.x + (64.0 + float(col_i) * 66.0) * facing
				var gp := Vector2(gx, ground_y)
				var gh := (235.0 + float(col_i) * 34.0) * stage_t
				var gw := (46.0 + float(col_i) * 10.0) * (1.0 + (1.0 - fade) * 0.22)
				canvas.draw_set_transform(gp, 0.0, Vector2(1.0, 0.24))
				canvas.draw_arc(Vector2.ZERO, gw * 1.45, 0.0, TAU, 24, Color("ff5814", 0.85 * fade), 6.5)
				canvas.draw_arc(Vector2.ZERO, gw * 0.92, 0.0, TAU, 20, Color("fff09e", 0.92 * fade), 3.4)
				canvas.draw_set_transform(Vector2.ZERO)
				canvas.draw_colored_polygon(PackedVector2Array([
					gp + Vector2(-gw, 0), gp + Vector2(-gw * 0.36, -gh * 0.72),
					gp + Vector2(0, -gh), gp + Vector2(gw * 0.36, -gh * 0.72), gp + Vector2(gw, 0),
				]), Color("e83a0c", 0.74 * fade))
				canvas.draw_colored_polygon(PackedVector2Array([
					gp + Vector2(-gw * 0.64, 0), gp + Vector2(-gw * 0.20, -gh * 0.65),
					gp + Vector2(0, -gh * 0.92), gp + Vector2(gw * 0.20, -gh * 0.65), gp + Vector2(gw * 0.64, 0),
				]), Color("ffa828", 0.88 * fade))
				canvas.draw_colored_polygon(PackedVector2Array([
					gp + Vector2(-gw * 0.28, 0), gp + Vector2(0, -gh * 0.80), gp + Vector2(gw * 0.28, 0),
				]), Color("fff9d4", 0.96 * fade))
			_draw_sparks(canvas, Vector2(foot.x + 125.0 * facing, ground_y - 110.0), facing, Color("ff781c"), Color("fff7c4"), 20, tick, 132.0, fade)
			return true
		"ground_fire_surge":
			# Terry Burn Knuckle / Power Wave: low fiery lava wave skimming across floor + fist streak
			var lead_x := far_x + 28.0 * facing
			for i in range(7):
				var fx := lerpf(foot.x + 18.0 * facing, lead_x, float(i) / 6.0)
				var fh := (42.0 + float((i * 19 + tick * 9) % 44)) * (0.55 + 0.5 * float(i) / 6.0)
				var fw := 18.0 + float(i) * 2.2
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(fx - fw, ground_y), Vector2(fx + 6.0 * facing, ground_y - fh), Vector2(fx + fw, ground_y),
				]), Color("ff4c12", 0.80 * fade))
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(fx - fw * 0.45, ground_y), Vector2(fx + 4.0 * facing, ground_y - fh * 0.68), Vector2(fx + fw * 0.45, ground_y),
				]), Color("ffea8a", 0.94 * fade))
			_slash(canvas, foot + Vector2(8.0 * facing, -68.0), Vector2(lead_x, ground_y - 42.0), Vector2(46.0 * facing, -26.0), Color("ff8a24", 0.88 * fade), 20.0)
			_draw_sparks(canvas, Vector2(lead_x, ground_y - 34.0), facing, Color("ff6618"), Color("fff4bd"), 14, tick, 84.0, fade)
			return true
		"power_dunk":
			# Terry Rising Tackle / Power Dunk: spiraling golden-fire rising dragon + smash arc
			var base := foot + Vector2(18.0 * facing, -12.0)
			var top := foot + Vector2(84.0 * facing, -182.0 * bloom)
			_slash(canvas, base, top, Vector2(74.0 * facing, -24.0), Color("e63e0e", 0.65 * fade), 36.0 * bloom)
			_slash(canvas, base + Vector2(6.0 * facing, -8.0), top, Vector2(58.0 * facing, -18.0), Color("ffae2e", 0.94 * fade), 20.0 * bloom)
			_slash(canvas, base + Vector2(10.0 * facing, -14.0), top, Vector2(42.0 * facing, -12.0), Color("fff7ce", 0.98 * fade), 7.5)
			for r_i in range(3):
				var ry := lerpf(base.y - 24.0, top.y + 24.0, float(r_i) / 2.0)
				canvas.draw_set_transform(Vector2(lerpf(base.x, top.x, float(r_i) / 2.0), ry), 0.0, Vector2(1.0, 0.30))
				canvas.draw_arc(Vector2.ZERO, (36.0 + float(r_i) * 14.0), 0.0, TAU, 22, Color("ffd45e", 0.86 * fade), 3.6)
				canvas.draw_set_transform(Vector2.ZERO)
			_draw_sparks(canvas, center, facing, Color("ff7a20"), Color("fff6c8"), 14, tick, 92.0, fade)
			return true
		"buster_wolf":
			# Terry Buster Wolf: crimson-gold blazing wolf-fang sonic lance + 4 Mach shock rings!
			var tail := foot + Vector2(8.0 * facing, -76.0)
			var tip := Vector2(far_x + 42.0 * facing * bloom, tail.y)
			var cone_h := 38.0 * bloom
			canvas.draw_colored_polygon(PackedVector2Array([
				tail + Vector2(0, -cone_h), tip + Vector2(16.0 * facing, 0), tail + Vector2(0, cone_h), tail + Vector2(36.0 * facing, 0),
			]), Color("d92b0a", 0.62 * fade))
			canvas.draw_colored_polygon(PackedVector2Array([
				tail + Vector2(18.0 * facing, -cone_h * 0.56), tip, tail + Vector2(18.0 * facing, cone_h * 0.56), tail + Vector2(48.0 * facing, 0),
			]), Color("ff9e24", 0.90 * fade))
			canvas.draw_line(tail + Vector2(20.0 * facing, 0), tip + Vector2(22.0 * facing, 0), Color("fff9d4", 0.98 * fade), 7.0)
			for ring_i in range(4):
				var rpt := tail.lerp(tip, 0.24 + float(ring_i) * 0.22)
				canvas.draw_set_transform(rpt, 0.0, Vector2(0.30, 1.0))
				canvas.draw_arc(Vector2.ZERO, (28.0 + float(ring_i) * 11.0) * bloom, 0.0, TAU, 22, Color("ffde73" if ring_i % 2 == 0 else "ff6418", 0.88 * fade), 3.8)
				canvas.draw_set_transform(Vector2.ZERO)
			canvas.draw_circle(tip, 24.0 * fade, Color("ff5814", 0.56 * fade))
			canvas.draw_circle(tip, 12.0 * fade, Color("fffbe0", 0.96 * fade))
			_draw_sparks(canvas, tip, facing, Color("ff6c18"), Color("fff5be"), 18, tick, 118.0, fade)
			return true
		"moon_slasher":
			# Leona Moon Slasher: crisp luminous cyan-white 180-degree crescent blade arc
			var p_c := foot + Vector2(24.0 * facing, -72.0)
			var p_a := p_c + Vector2(-46.0 * facing, 56.0)
			var p_b := p_c + Vector2(88.0 * facing, -92.0)
			var curve := Vector2(96.0 * facing, 18.0)
			_slash(canvas, p_a, p_b, curve, Color("0d6478", 0.62 * fade), 42.0 * bloom)
			_slash(canvas, p_a + Vector2(6.0 * facing, -4.0), p_b, curve * 0.90, Color("38f4ea", 0.94 * fade), 24.0 * bloom)
			_slash(canvas, p_a + Vector2(12.0 * facing, -8.0), p_b, curve * 0.80, Color("eaffff", 0.98 * fade), 8.0)
			_draw_sparks(canvas, center, facing, Color("4cf7ee"), Color("ffffff"), 14, tick, 96.0, fade)
			return true
		"saber_dash":
			# Leona / Shermie low streaking horizontal blade dash
			var y_low := ground_y - 34.0
			var a := Vector2(foot.x - 42.0 * facing, y_low)
			var b := Vector2(far_x + 34.0 * facing, y_low - 14.0)
			canvas.draw_line(a, b, Color(deep, 0.58 * fade), 24.0)
			canvas.draw_line(a, b, Color(colour, 0.92 * fade), 11.0)
			canvas.draw_line(a + Vector2(12.0 * facing, -2.0), b + Vector2(16.0 * facing, 0), Color(bright, 0.98 * fade), 4.2)
			for i in range(4):
				var sy := y_low - 22.0 + float(i) * 14.0
				canvas.draw_line(Vector2(a.x - float(i) * 14.0 * facing, sy), Vector2(b.x - 24.0 * facing, sy), Color(bright, 0.72 * fade), 2.0)
			return true
		"revolver_spark":
			# Leona Revolver Spark: piercing plasma lance + spherical crimson-cyan time-bomb detonation
			var core := Vector2(far_x, center.y)
			canvas.draw_line(foot + Vector2(16.0 * facing, -76.0), core, Color("48f5ee", 0.90 * fade), 10.0)
			var rad := (42.0 + 48.0 * progress) * bloom
			canvas.draw_circle(core, rad * 0.72, Color("ff3658", 0.36 * fade))
			canvas.draw_arc(core, rad, 0.0, TAU, 28, Color("ff486c", 0.92 * fade), 6.0)
			canvas.draw_arc(core, rad * 0.68, 0.0, TAU, 24, Color("56fff5", 0.94 * fade), 3.6)
			canvas.draw_circle(core, 16.0 * fade, Color("ffffff", 0.96 * fade))
			_draw_sparks(canvas, core, facing, Color("ff4e6e"), Color("78fff6"), 18, tick, 118.0, fade)
			return true
		"v_slasher":
			# Leona V-Slasher: ICONIC GIANT CYAN & CRIMSON 'V' ENERGY SLASH ACROSS SCREEN!
			var apex := Vector2(center.x + 12.0 * facing, ground_y - 26.0)
			var left_top := apex + Vector2(-118.0 * facing, -208.0)
			var right_top := apex + Vector2(118.0 * facing, -198.0)
			for arm_pt: Array in [[left_top, Color("3df5eb")], [right_top, Color("ff4268")]]:
				var pt_top: Vector2 = arm_pt[0]
				var col_arm: Color = arm_pt[1]
				canvas.draw_line(pt_top, apex, Color(col_arm.darkened(0.42), 0.68 * fade), 34.0)
				canvas.draw_line(pt_top, apex, Color(col_arm, 0.94 * fade), 17.0)
				canvas.draw_line(pt_top, apex, Color("ffffff", 0.98 * fade), 5.5)
			canvas.draw_circle(apex, 38.0 * fade, Color("ff4a70", 0.52 * fade))
			canvas.draw_circle(apex, 20.0 * fade, Color("ffffff", 0.98 * fade))
			canvas.draw_arc(apex, (54.0 + 44.0 * progress), 0.0, TAU, 28, Color("56fff6", 0.88 * fade), 4.5)
			_draw_sparks(canvas, apex + Vector2(0, -56.0), facing, Color("4cf7ee"), Color("ff6686"), 20, tick, 134.0, fade)
			return true
		"jirai_quake":
			# Daimon Jirai Shin & Chang Quake: full-floor seismic fissure + erupting rock pillars!
			var start_x := foot.x + 22.0 * facing
			var span := maxf(240.0, box.size.x * 1.15)
			canvas.draw_line(Vector2(start_x - 30.0 * facing, ground_y), Vector2(start_x + span * facing, ground_y), Color("362820", 0.92 * fade), 10.0)
			canvas.draw_line(Vector2(start_x - 20.0 * facing, ground_y), Vector2(start_x + span * facing, ground_y), Color(colour, 0.95 * fade), 4.5)
			for rock_i in range(8):
				var frac := float(rock_i) / 7.0
				var rx := start_x + span * frac * facing
				var rh := (58.0 + float((rock_i * 23 + tick * 7) % 68)) * (0.65 + 0.45 * sin(frac * PI)) * fade
				var rw := 16.0 + float(rock_i % 3) * 5.0
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(rx - rw, ground_y), Vector2(rx - rw * 0.25, ground_y - rh),
					Vector2(rx + rw * 0.35, ground_y - rh * 0.82), Vector2(rx + rw, ground_y),
				]), Color("45362c", 0.92 * fade))
				canvas.draw_line(Vector2(rx - rw * 0.25, ground_y - rh), Vector2(rx + rw, ground_y), Color(bright, 0.90 * fade), 3.0)
			_draw_seismic(canvas, Vector2(start_x + span * 0.38 * facing, ground_y), colour, bright, bloom * 1.1, tick, fade)
			return true
		"genocide_cutter":
			# Rugal Genocide Cutter: GIANT 220° CRIMSON-VIOLET OVERHEAD SAW-BLADE CRESCENT!
			var hub := foot + Vector2(18.0 * facing, -88.0)
			var p0 := hub + Vector2(68.0 * facing, 78.0)
			var p1 := hub + Vector2(36.0 * facing, -124.0)
			var curve := Vector2(128.0 * facing, -16.0)
			_slash(canvas, p0, p1, curve, Color(0.10, 0.01, 0.16, 0.84 * fade), 52.0 * bloom)
			_slash(canvas, p0, p1, curve * 0.92, Color("ff1e4d", 0.94 * fade), 28.0 * bloom)
			_slash(canvas, p0 + Vector2(6.0 * facing, -4.0), p1, curve * 0.84, Color("ffd8f4", 0.98 * fade), 9.0)
			_draw_lightning_bolt(canvas, p0, p1, Color("c43cff"), Color("ffffff"), tick, 18.0, fade)
			_draw_sparks(canvas, hub + Vector2(56.0 * facing, -20.0), facing, Color("ff285a"), Color("ffb8f0"), 16, tick, 114.0, fade)
			return true
		"whip_slash":
			# Yamazaki Hebi Tsukai: snaking crimson-violet serpent whip energy lash!
			var w0 := foot + Vector2(16.0 * facing, -78.0)
			var w1 := Vector2(far_x + 36.0 * facing, center.y - 6.0)
			var pts := PackedVector2Array()
			for seg in range(10):
				var t := float(seg) / 9.0
				var wave_y := sin(t * TAU * 1.6 + float(tick) * 0.55) * (26.0 * (1.0 - t * 0.35))
				pts.append(w0.lerp(w1, t) + Vector2(0.0, wave_y))
			canvas.draw_polyline(pts, Color(0.08, 0.01, 0.16, 0.88 * fade), 22.0)
			canvas.draw_polyline(pts, Color("d838ff", 0.92 * fade), 10.5)
			canvas.draw_polyline(pts, Color("ffd8ff", 0.98 * fade), 3.6)
			canvas.draw_circle(w1, 16.0 * fade, Color("ff3688", 0.85 * fade))
			_draw_sparks(canvas, w1, facing, Color("e642ff"), Color("ffffff"), 12, tick, 78.0, fade)
			return true
		"dark_pillar":
			# Rugal Gigantic Pressure / Dark Barrier: obsidian-crimson boss pillar + red lightning!
			var gp := Vector2(center.x, ground_y)
			var h := 320.0 * clampf(0.45 + progress * 0.72, 0.45, 1.05)
			var w := 82.0
			canvas.draw_colored_polygon(PackedVector2Array([
				gp + Vector2(-w * 1.1, 0), gp + Vector2(-w * 0.7, -h), gp + Vector2(w * 0.7, -h), gp + Vector2(w * 1.1, 0),
			]), Color(0.08, 0.01, 0.10, 0.90 * fade))
			canvas.draw_colored_polygon(PackedVector2Array([
				gp + Vector2(-w * 0.65, 0), gp + Vector2(-w * 0.35, -h * 0.94), gp + Vector2(w * 0.35, -h * 0.94), gp + Vector2(w * 0.65, 0),
			]), Color("d91a44", 0.88 * fade))
			canvas.draw_colored_polygon(PackedVector2Array([
				gp + Vector2(-w * 0.22, 0), gp + Vector2(-w * 0.10, -h * 0.84), gp + Vector2(w * 0.10, -h * 0.84), gp + Vector2(w * 0.22, 0),
			]), Color("ffdef0", 0.96 * fade))
			for b_i in range(4):
				var bx := gp.x + (float(b_i) - 1.5) * 42.0
				_draw_lightning_bolt(canvas, Vector2(bx, gp.y), Vector2(bx + (float(b_i % 2) * 2.0 - 1.0) * 28.0, gp.y - h * 0.92), Color("ff285a"), Color("ffffff"), tick + b_i * 11, 16.0, fade)
			return true
		"vulcan_punch":
			# Ralf Vulcan Punch: machine-gun rapid fist shock-cones + muzzle-flash starbursts!
			var sh := foot + Vector2(12.0 * facing, -88.0)
			for p_i in range(7):
				var dy := (float(p_i) - 3.0) * 14.0 + sin(float(tick * 7 + p_i * 11)) * 5.0
				var reach := (88.0 + float((p_i * 19 + tick * 13) % 52)) * bloom
				var tip := sh + Vector2(reach * facing, dy)
				canvas.draw_line(sh + Vector2(10.0 * facing, dy * 0.4), tip, Color("ff6414", 0.78 * fade), 10.0 if p_i % 2 == 0 else 6.5)
				canvas.draw_line(sh + Vector2(24.0 * facing, dy * 0.5), tip + Vector2(8.0 * facing, 0), Color("fff4b8", 0.96 * fade), 3.4)
				if (p_i + tick) % 2 == 0:
					canvas.draw_circle(tip, 11.0 * fade, Color("ffbe3d", 0.90 * fade))
					canvas.draw_arc(tip, 18.0, 0.0, TAU, 16, Color("ff4810", 0.85 * fade), 2.8)
			_draw_sparks(canvas, sh + Vector2(96.0 * facing, 0), facing, Color("ff7a20"), Color("fff8cc"), 16, tick, 92.0, fade)
			return true
		"galactica_phantom":
			# Ralf Galactica Phantom: NUCLEAR MEGATON PUNCH! Blinding starburst + twin shock cones!
			var fist := foot + Vector2(44.0 * facing, -84.0)
			var blast_r := (56.0 + 78.0 * progress) * bloom
			canvas.draw_circle(fist + Vector2(36.0 * facing, 0), blast_r, Color("ff3d0a", 0.44 * fade))
			canvas.draw_circle(fist + Vector2(36.0 * facing, 0), blast_r * 0.64, Color("ffae24", 0.76 * fade))
			canvas.draw_circle(fist + Vector2(36.0 * facing, 0), blast_r * 0.34, Color("fffbe0", 0.96 * fade))
			canvas.draw_arc(fist + Vector2(36.0 * facing, 0), blast_r * 1.15, 0.0, TAU, 32, Color("ffe270", 0.90 * fade), 6.0)
			for r_i in range(12):
				var ang := float(r_i) * TAU / 12.0 + float(tick) * 0.08
				var rlen := (136.0 if r_i % 2 == 0 else 86.0) * bloom
				canvas.draw_line(fist + Vector2(36.0 * facing, 0), fist + Vector2(36.0 * facing, 0) + Vector2.from_angle(ang) * rlen, Color("fff6c4" if r_i % 2 == 0 else "ff6a18", 0.92 * fade), 5.0 if r_i % 2 == 0 else 3.0)
			return true
		"screw_upper":
			# Joe Higashi Screw Upper: FULL-HEIGHT 290px SCREW-UPPER HURRICANE TORNADO!
			var base := Vector2(foot.x + 86.0 * facing, ground_y)
			var h := 295.0 * clampf(0.5 + progress * 0.65, 0.5, 1.05)
			for ring in range(9):
				var frac := float(ring) / 8.0
				var ry := base.y - frac * h
				var rx := (34.0 + frac * 78.0) * (1.0 + sin(float(tick) * 0.35 + float(ring)) * 0.12)
				canvas.draw_set_transform(Vector2(base.x + sin(float(tick) * 0.3 + frac * 5.0) * 10.0, ry), 0.0, Vector2(1.0, 0.26))
				canvas.draw_arc(Vector2.ZERO, rx, 0.0, TAU, 26, Color("f59b2e" if ring % 2 == 0 else "74f2ff", 0.84 * fade), 6.5 - frac * 1.8)
				canvas.draw_arc(Vector2.ZERO, rx * 0.66, 0.0, TAU, 20, Color("fff9d6", 0.88 * fade), 2.8)
				canvas.draw_set_transform(Vector2.ZERO)
			_draw_sparks(canvas, base + Vector2(0, -h * 0.5), facing, Color("ffaa38"), Color("d8ffff"), 20, tick, 138.0, fade)
			return true
		"hienzan":
			# Kim Kaphwan Hienzan: razor vertical sky-blue-white twin-blade rising crescent kick!
			var p0 := foot + Vector2(20.0 * facing, 4.0)
			var p1 := foot + Vector2(58.0 * facing, -206.0 * bloom)
			var curve := Vector2(78.0 * facing, -20.0)
			_slash(canvas, p0, p1, curve, Color("1a5cb8", 0.62 * fade), 40.0 * bloom)
			_slash(canvas, p0 + Vector2(6.0 * facing, -8.0), p1, curve * 0.90, Color("6ce0ff", 0.94 * fade), 22.0 * bloom)
			_slash(canvas, p0 + Vector2(12.0 * facing, -16.0), p1, curve * 0.80, Color("ffffff", 0.98 * fade), 7.5)
			_draw_sparks(canvas, center, facing, Color("6ce0ff"), Color("ffffff"), 14, tick, 96.0, fade)
			return true
		"phoenix_kick":
			# Kim Hou'ou Kyaku: blazing cyan-gold soaring Phoenix wings + fanned kick barrage!
			_draw_genei_kick(canvas, foot, box, facing, Color("6ce0ff"), Color("184ea8"), Color("fff8c8"), bloom, fade, tick)
			var hub := foot + Vector2(0.0, -96.0)
			for side_s: float in [-1.0, 1.0]:
				var w_tip := hub + Vector2(side_s * 124.0, -92.0)
				_slash(canvas, hub, w_tip, Vector2(side_s * 34.0, -56.0), Color("ffd84a", 0.86 * fade), 22.0)
				_slash(canvas, hub, w_tip, Vector2(side_s * 24.0, -40.0), Color("fffbe0", 0.96 * fade), 7.0)
			return true
		"flame_spin":
			# Mai Ryu En Bu: swirling crimson-gold fiery kimono vortex + floating fire petals!
			var orbit := foot + Vector2(12.0 * facing, -80.0)
			for ring in range(3):
				var pts := PackedVector2Array()
				var rx := (104.0 + float(ring) * 18.0) * bloom
				var ry := (26.0 + float(ring) * 8.0)
				for pt_i in range(22):
					var ang := progress * TAU * 1.8 + float(ring) * 2.1 - float(pt_i) * 0.24
					pts.append(orbit + Vector2(cos(ang) * rx * facing, sin(ang) * ry + float(ring - 1) * 18.0))
				canvas.draw_polyline(pts, Color("d42214", 0.62 * fade), 18.0)
				canvas.draw_polyline(pts, Color("ff7a20", 0.92 * fade), 9.5)
				canvas.draw_polyline(pts, Color("fff3b0", 0.96 * fade), 3.4)
			_draw_sparks(canvas, orbit, facing, Color("ff4c1c"), Color("ffe894"), 16, tick, 112.0, fade)
			return true
		"shinobi_bee":
			# Mai Chou Hissatsu Shinobi Bachi: blazing horizontal phoenix-flame torpedo cone!
			var nose := foot + Vector2(96.0 * facing, -82.0)
			var back := foot + Vector2(-132.0 * facing, -82.0)
			var h := 54.0 * bloom
			canvas.draw_colored_polygon(PackedVector2Array([
				back + Vector2(0, -h), nose + Vector2(22.0 * facing, 0), back + Vector2(0, h), back + Vector2(36.0 * facing, 0),
			]), Color("cc1c10", 0.68 * fade))
			canvas.draw_colored_polygon(PackedVector2Array([
				back + Vector2(24.0 * facing, -h * 0.62), nose, back + Vector2(24.0 * facing, h * 0.62), back + Vector2(54.0 * facing, 0),
			]), Color("ff801e", 0.90 * fade))
			canvas.draw_colored_polygon(PackedVector2Array([
				back + Vector2(52.0 * facing, -h * 0.28), nose - Vector2(8.0 * facing, 0), back + Vector2(52.0 * facing, h * 0.28),
			]), Color("fff7cc", 0.96 * fade))
			_draw_sparks(canvas, nose - Vector2(40.0 * facing, 0), -facing, Color("ff5818"), Color("fff4b4"), 18, tick, 118.0, fade)
			return true
		"oniyaki":
			# Kyo Oniyaki: crimson-gold spiraling rising flame dragon pillar!
			var base := foot + Vector2(18.0 * facing, -12.0)
			var top := foot + Vector2(72.0 * facing, -205.0 * bloom)
			_slash(canvas, base, top, Vector2(82.0 * facing, -18.0), Color("cc200c", 0.68 * fade), 42.0 * bloom)
			_slash(canvas, base + Vector2(6.0 * facing, -10.0), top, Vector2(62.0 * facing, -14.0), Color("ff7a18", 0.94 * fade), 24.0 * bloom)
			_slash(canvas, base + Vector2(12.0 * facing, -18.0), top, Vector2(44.0 * facing, -10.0), Color("fff6c4", 0.98 * fade), 8.0)
			for i in range(6):
				var t := float(i) / 5.0
				var fp := base.lerp(top, t) + Vector2(sin(t * TAU + float(tick) * 0.35) * 28.0, 0)
				canvas.draw_circle(fp, 14.0 * (1.0 - t * 0.4) * fade, Color("ff5c12", 0.78 * fade))
				canvas.draw_circle(fp, 6.5 * fade, Color("fff8cc", 0.94 * fade))
			return true
		"mushiki":
			# Kyo Mushiki: sweeping crimson solar inferno + towering golden aura rings!
			_draw_orochinagi_wall(canvas, foot, box, facing, progress, fade, tick)
			var hub := foot + Vector2(28.0 * facing, -96.0)
			canvas.draw_arc(hub, 66.0 * bloom, 0.0, TAU, 28, Color("ffdc5c", 0.88 * fade), 5.0)
			return true
		"raijinken":
			# Benimaru Raijinken: intense high-voltage palm plasma orb + 8 crackling lightning bolts!
			var palm := foot + Vector2(58.0 * facing, -88.0)
			canvas.draw_circle(palm, 38.0 * bloom * fade, Color("2e8eff", 0.44 * fade))
			canvas.draw_circle(palm, 22.0 * bloom * fade, Color("8cf6ff", 0.84 * fade))
			canvas.draw_circle(palm, 11.0 * fade, Color("ffffff", 0.98 * fade))
			for i in range(8):
				var ang := float(i) * TAU / 8.0 + float(tick) * 0.28
				var p1 := palm + Vector2.from_angle(ang) * (76.0 + float((i * 19 + tick * 11) % 34)) * bloom
				_draw_lightning_bolt(canvas, palm, p1, Color("56c8ff"), Color("ffffff"), tick + i * 7, 14.0, fade)
			return true
		"raikoken":
			# Benimaru Raikoken: GIANT ELECTRIC SPHERE + 6 SKY-TO-GROUND THUNDERBOLT PILLARS!
			var hub := foot + Vector2(68.0 * facing, -98.0)
			var r_orb := (58.0 + sin(float(tick) * 0.6) * 8.0) * minf(1.30, bloom)
			canvas.draw_circle(hub, r_orb * 1.22, Color("2878ff", 0.30 * fade))
			canvas.draw_circle(hub, r_orb * 0.82, Color("72e8ff", 0.56 * fade))
			canvas.draw_circle(hub, r_orb * 0.38, Color("ffffff", 0.88 * fade))
			canvas.draw_arc(hub, r_orb * 1.34, 0.0, TAU, 32, Color("ffe86c", 0.90 * fade), 4.8)
			for b_i in range(6):
				var bx := hub.x + (float(b_i) - 2.5) * 44.0
				_draw_lightning_bolt(canvas, Vector2(bx, 18.0), Vector2(bx + sin(float(tick + b_i)) * 18.0, ground_y), Color("58ccff" if b_i % 2 == 0 else "ffe460"), Color("ffffff"), tick + b_i * 13, 22.0, fade)
			canvas.draw_set_transform(Vector2(hub.x, ground_y), 0.0, Vector2(1.0, 0.24))
			canvas.draw_arc(Vector2.ZERO, 128.0, 0.0, TAU, 28, Color("7cecff", 0.88 * fade), 5.5)
			canvas.draw_set_transform(Vector2.ZERO)
			return true
		"mirror_clone":
			# Chizuru Kagura (Bianca): HOLOGRAPHIC PHANTOM CLONE LUNGING AHEAD + SACRED MIRROR HALO!
			var clone_pos := foot + Vector2(88.0 * facing, 0.0)
			var mirror_c := foot + Vector2(44.0 * facing, -92.0)
			# Sacred octagonal mirror halo behind real Bianca & her forward clone
			var oct := PackedVector2Array()
			for v in range(9):
				var ang := float(v) * TAU / 8.0 + float(tick) * 0.06
				oct.append(mirror_c + Vector2(cos(ang) * 58.0, sin(ang) * 76.0))
			canvas.draw_polyline(oct, Color("78d8ff", 0.86 * fade), 4.5)
			canvas.draw_arc(mirror_c, 42.0, 0.0, TAU, 24, Color("eefaff", 0.78 * fade), 2.4)
			# Real translucent mirror-image clone rendered ahead!
			var clone_pose: int = _pose(fighter.id, "special", 3)
			draw_pose(canvas, fighter.id, clone_pos, facing, clone_pose, Color(0.68, 0.94, 1.0, 0.76 * fade), 1.0, true)
			draw_pose(canvas, fighter.id, clone_pos + Vector2(26.0 * facing, 0.0), facing, clone_pose, Color(0.55, 0.84, 1.0, 0.36 * fade), 1.0, false)
			_slash(canvas, foot + Vector2(18.0 * facing, -84.0), clone_pos + Vector2(76.0 * facing, -84.0), Vector2(28.0 * facing, -20.0), Color("a6ecff", 0.92 * fade), 14.0)
			return true
		"sacred_seal":
			# Chizuru San Rai no Fudou: giant sacred octagonal floor seal + twin clones + silver light pillar!
			var gp := Vector2(center.x, ground_y)
			canvas.draw_set_transform(gp, 0.0, Vector2(1.0, 0.25))
			canvas.draw_arc(Vector2.ZERO, 138.0, 0.0, TAU, 8, Color("9ce8ff", 0.92 * fade), 6.0)
			canvas.draw_arc(Vector2.ZERO, 96.0, 0.0, TAU, 8, Color("ffffff", 0.86 * fade), 3.6)
			canvas.draw_set_transform(Vector2.ZERO)
			var h := 295.0 * clampf(0.45 + progress * 0.7, 0.45, 1.0)
			canvas.draw_colored_polygon(PackedVector2Array([
				gp + Vector2(-72.0, 0), gp + Vector2(-46.0, -h), gp + Vector2(46.0, -h), gp + Vector2(72.0, 0),
			]), Color("6ecaff", 0.38 * fade))
			canvas.draw_colored_polygon(PackedVector2Array([
				gp + Vector2(-28.0, 0), gp + Vector2(-14.0, -h * 0.92), gp + Vector2(14.0, -h * 0.92), gp + Vector2(28.0, 0),
			]), Color("eefaff", 0.82 * fade))
			var sp_pose: int = _pose(fighter.id, "climax_3", 3)
			draw_pose(canvas, fighter.id, gp + Vector2(-58.0, 0), 1, sp_pose, Color(0.70, 0.94, 1.0, 0.54 * fade), 1.0, false)
			draw_pose(canvas, fighter.id, gp + Vector2(58.0, 0), -1, sp_pose, Color(0.70, 0.94, 1.0, 0.54 * fade), 1.0, false)
			return true
		"heat_drive":
			# K' Heat Drive / Chain Drive: blazing crimson rocket trail + huge crimson-gold X-explosion!
			var tail := foot + Vector2(-120.0 * facing, -78.0)
			var tip := Vector2(far_x + 28.0 * facing, foot.y - 78.0)
			canvas.draw_line(tail, tip, Color("c41808", 0.76 * fade), 34.0)
			canvas.draw_line(tail + Vector2(18.0 * facing, 0), tip, Color("ff6e14", 0.92 * fade), 18.0)
			canvas.draw_line(tail + Vector2(36.0 * facing, 0), tip + Vector2(12.0 * facing, 0), Color("fff6c4", 0.98 * fade), 6.0)
			var x_sz := 68.0 * bloom
			canvas.draw_line(tip + Vector2(-x_sz, -x_sz), tip + Vector2(x_sz, x_sz), Color("ff3b10", 0.90 * fade), 14.0)
			canvas.draw_line(tip + Vector2(-x_sz, x_sz), tip + Vector2(x_sz, -x_sz), Color("ff3b10", 0.90 * fade), 14.0)
			canvas.draw_line(tip + Vector2(-x_sz * 0.85, -x_sz * 0.85), tip + Vector2(x_sz * 0.85, x_sz * 0.85), Color("fff8cc", 0.96 * fade), 5.0)
			canvas.draw_line(tip + Vector2(-x_sz * 0.85, x_sz * 0.85), tip + Vector2(x_sz * 0.85, -x_sz * 0.85), Color("fff8cc", 0.96 * fade), 5.0)
			_draw_sparks(canvas, tip, facing, Color("ff5818"), Color("fff5be"), 18, tick, 118.0, fade)
			return true
		"fire_wheel_spin":
			# Billy Kane Super Fire Wheel: massive spinning 360° blazing flame wheel + 6 fiery spokes!
			var hub := foot + Vector2(22.0 * facing, -88.0)
			var r_w := 106.0 * minf(1.25, bloom)
			canvas.draw_arc(hub, r_w, 0.0, TAU, 32, Color("cc200c", 0.72 * fade), 24.0)
			canvas.draw_arc(hub, r_w, 0.0, TAU, 32, Color("ff8c20", 0.94 * fade), 12.0)
			canvas.draw_arc(hub, r_w, 0.0, TAU, 32, Color("fff7cc", 0.98 * fade), 4.0)
			for sp_i in range(6):
				var ang := float(sp_i) * TAU / 6.0 + float(tick) * 0.42 * facing
				var tip := hub + Vector2.from_angle(ang) * r_w
				canvas.draw_line(hub, tip, Color("ff6216", 0.84 * fade), 8.0)
				canvas.draw_line(hub, tip, Color("fff4bd", 0.92 * fade), 3.0)
			_draw_sparks(canvas, hub, facing, Color("ff6818"), Color("fff6c4"), 16, tick, 128.0, fade)
			return true
		"rose_dance":
			# King Illusion Dance: magenta-pink rose petal whirlwind + fanned savate kick slashes!
			_draw_genei_kick(canvas, foot, box, facing, Color("ff66b2"), Color("8e1a58"), Color("fff0fa"), bloom, fade, tick)
			for p_i in range(14):
				var ang := float(p_i) * TAU / 14.0 + float(tick) * 0.16
				var rad := 48.0 + float((p_i * 23 + tick * 7) % 86)
				var pt := center + Vector2(cos(ang) * rad * facing, sin(ang) * rad * 0.68)
				canvas.draw_colored_polygon(PackedVector2Array([
					pt + Vector2(0, -7.0), pt + Vector2(5.5, 0), pt + Vector2(0, 7.0), pt + Vector2(-5.5, 0),
				]), Color("ff5ca8" if p_i % 2 == 0 else "ffc2e2", 0.92 * fade))
			return true
		"thunder_carnival":
			# Shermie Thunder Carnival: towering crimson-gold-purple thunderstorm bolts crashing down!
			var gp := Vector2(center.x, ground_y)
			for b_i in range(5):
				var bx := gp.x + (float(b_i) - 2.0) * 44.0
				_draw_lightning_bolt(canvas, Vector2(bx, 22.0), Vector2(bx, ground_y), Color("ff52a8" if b_i % 2 == 0 else "ffd84a"), Color("ffffff"), tick + b_i * 11, 20.0, fade)
			canvas.draw_set_transform(gp, 0.0, Vector2(1.0, 0.26))
			canvas.draw_arc(Vector2.ZERO, 98.0 * bloom, 0.0, TAU, 28, Color("ff5ea8", 0.88 * fade), 6.0)
			canvas.draw_arc(Vector2.ZERO, 62.0 * bloom, 0.0, TAU, 24, Color("ffe87a", 0.92 * fade), 3.6)
			canvas.draw_set_transform(Vector2.ZERO)
			_draw_sparks(canvas, gp + Vector2(0, -72.0), facing, Color("ff68b4"), Color("fff8cc"), 18, tick, 122.0, fade)
			return true
		"crystal_phoenix":
			# Athena/Tizoc Shining Crystal Bit + Eagle Phoenix Bomb: 6 orbiting crystal spheres + emerald wings!
			var hub := foot + Vector2(10.0 * facing, -88.0)
			for orb_i in range(6):
				var ang := float(orb_i) * TAU / 6.0 + float(tick) * 0.24
				var pos := hub + Vector2(cos(ang) * 96.0, sin(ang) * 58.0)
				canvas.draw_circle(pos, 15.0 * fade, Color("48f0b8", 0.48 * fade))
				canvas.draw_circle(pos, 9.0 * fade, Color("98ffe0", 0.90 * fade))
				canvas.draw_circle(pos, 4.5 * fade, Color("ffffff", 0.98 * fade))
			for side_s: float in [-1.0, 1.0]:
				var w_tip := hub + Vector2(side_s * 118.0, -76.0)
				_slash(canvas, hub, w_tip, Vector2(side_s * 30.0, -44.0), Color("5ef2be", 0.86 * fade), 20.0)
				_slash(canvas, hub, w_tip, Vector2(side_s * 22.0, -30.0), Color("fff9d6", 0.95 * fade), 6.5)
			return true
	return false

func draw_wave(canvas: CanvasItem, wave: Dictionary, shake: Vector2, tick: int, owner_id: String = "nox") -> void:
	var center := Vector2(float(wave.x) / 100.0, 420.0 + float(wave.y) / 100.0) + shake
	var facing := signi(int(wave.vx))
	var pulse := sin(float(tick) * 0.45) * 6.0
	var primary := accent(owner_id)
	var deep := primary.darkened(0.32)
	deep.a = 0.62
	var bright := primary.lightened(0.68)
	var style: String = String(wave.get("style", "blade"))
	var ground_y := 420.0 + shake.y

	match style:
		"ground_violet":
			# Iori Yami Barai: low crawling dark-violet & neon-magenta demon fire hugging the floor!
			for i in range(6):
				var fx := center.x - float(i) * 16.0 * facing
				var fh := (56.0 - float(i) * 6.5) + sin(float(tick * 5 + i * 9)) * 10.0
				var fw := 18.0 - float(i) * 1.5
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(fx - fw, ground_y), Vector2(fx + 6.0 * facing, ground_y - fh), Vector2(fx + fw, ground_y),
				]), Color(0.08, 0.01, 0.16, 0.90))
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(fx - fw * 0.65, ground_y), Vector2(fx + 4.0 * facing, ground_y - fh * 0.78), Vector2(fx + fw * 0.65, ground_y),
				]), Color("c43cff" if i % 2 == 0 else "ff4ad8", 0.92))
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(fx - fw * 0.28, ground_y), Vector2(fx + 2.0 * facing, ground_y - fh * 0.48), Vector2(fx + fw * 0.28, ground_y),
				]), Color("ffe8ff", 0.96))
			return
		"tornado":
			# Joe Higashi Hurricane Upper: towering spinning golden-cyan cyclone funnel!
			for ring in range(6):
				var frac := float(ring) / 5.0
				var ry := ground_y - 16.0 - frac * 158.0
				var rx := 22.0 + frac * 40.0 + sin(float(tick) * 0.4 + float(ring)) * 5.0
				canvas.draw_set_transform(Vector2(center.x + sin(float(tick) * 0.35 + frac * 4.0) * 6.0, ry), 0.0, Vector2(1.0, 0.28))
				canvas.draw_arc(Vector2.ZERO, rx, 0.0, TAU, 22, Color("f59e30" if ring % 2 == 0 else "78f2ff", 0.88), 5.5 - frac * 1.2)
				canvas.draw_arc(Vector2.ZERO, rx * 0.64, 0.0, TAU, 18, Color("fff8cc", 0.92), 2.5)
				canvas.draw_set_transform(Vector2.ZERO)
			return
		"flame_fan":
			# Mai Kachousen: spinning open crimson-gold flame fan + trailing petal fire ribbon!
			var spin_ang := float(tick) * 0.48 * facing
			var fan_r := 30.0
			canvas.draw_circle(center, fan_r * 1.25, Color("ff4818", 0.38))
			var fan_pts := PackedVector2Array([center])
			for s_i in range(7):
				var a := spin_ang + (float(s_i) - 3.0) * 0.36
				fan_pts.append(center + Vector2.from_angle(a) * fan_r)
			canvas.draw_colored_polygon(fan_pts, Color("ff3222", 0.94))
			canvas.draw_polyline(fan_pts, Color("ffe278", 0.96), 2.8)
			canvas.draw_line(center, center - Vector2(74.0 * facing, 0), Color("ff7820", 0.78), 8.0)
			canvas.draw_line(center, center - Vector2(54.0 * facing, 0), Color("fff4b4", 0.92), 3.0)
			return
		"venom":
			# King Venom Strike: razor glowing magenta-gold flying kick crescent + twin shock rings!
			_slash(canvas, center + Vector2(-22.0 * facing, -46.0), center + Vector2(-14.0 * facing, 46.0), Vector2((52.0 + pulse) * facing, 0), Color("ff4ca8", 0.92), 24.0)
			_slash(canvas, center + Vector2(-14.0 * facing, -36.0), center + Vector2(-8.0 * facing, 36.0), Vector2((40.0 + pulse) * facing, 0), Color("fff0fa", 0.98), 8.0)
			canvas.draw_set_transform(center - Vector2(26.0 * facing, 0), 0.0, Vector2(0.32, 1.0))
			canvas.draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 20, Color("ff88c8", 0.82), 3.0)
			canvas.draw_set_transform(Vector2.ZERO)
			return
		"haoh_orb":
			# Ryo/Kyo Ko-ou Ken: fiery golden-orange comet plasma sphere!
			canvas.draw_circle(center, 34.0 + pulse * 0.4, Color("ff4c12", 0.48))
			canvas.draw_circle(center, 22.0 + pulse * 0.3, Color("ffaa24", 0.90))
			canvas.draw_circle(center, 12.0, Color("fffbe0", 0.98))
			canvas.draw_line(center, center - Vector2(78.0 * facing, 0), Color("ff6c18", 0.78), 16.0)
			canvas.draw_line(center, center - Vector2(56.0 * facing, 0), Color("fff4b8", 0.92), 6.0)
			return
		"haoh":
			# Ryo/Robert Haoh Shokoken: MASSIVE blazing golden-white dragon mega-orb + twin Mach rings!
			var r_h := 66.0 + pulse * 0.8
			canvas.draw_circle(center, r_h * 1.18, Color("ff4410", 0.44))
			canvas.draw_circle(center, r_h * 0.86, Color("ffae24", 0.88))
			canvas.draw_circle(center, r_h * 0.50, Color("fffbe0", 0.98))
			canvas.draw_line(center, center - Vector2(142.0 * facing, 0), Color("ff6c18", 0.72), 42.0)
			canvas.draw_line(center, center - Vector2(106.0 * facing, 0), Color("fff6c4", 0.90), 16.0)
			for r_i in range(2):
				canvas.draw_set_transform(center - Vector2((32.0 + float(r_i) * 44.0) * facing, 0), 0.0, Vector2(0.30, 1.0))
				canvas.draw_arc(Vector2.ZERO, r_h * (1.05 + float(r_i) * 0.18), 0.0, TAU, 24, Color("ffe87a", 0.88), 4.2)
				canvas.draw_set_transform(Vector2.ZERO)
			return
		"kaiser":
			# Rugal Kaiser Wave: MASSIVE twin-winged crimson-violet-gold boss juggernaut crescent!
			var kh := 76.0
			_slash(canvas, center + Vector2(-38.0 * facing, -kh), center + Vector2(-28.0 * facing, kh), Vector2((82.0 + pulse) * facing, 0), Color(0.08, 0.01, 0.14, 0.86), 54.0)
			_slash(canvas, center + Vector2(-28.0 * facing, -kh * 0.92), center + Vector2(-20.0 * facing, kh * 0.92), Vector2((70.0 + pulse) * facing, 0), Color("ff285a", 0.94), 30.0)
			_slash(canvas, center + Vector2(-18.0 * facing, -kh * 0.80), center + Vector2(-12.0 * facing, kh * 0.80), Vector2((58.0 + pulse) * facing, 0), Color("ffe6a8", 0.98), 11.0)
			_draw_lightning_bolt(canvas, center + Vector2(-14.0 * facing, -kh), center + Vector2(-10.0 * facing, kh), Color("d442ff"), Color("ffffff"), tick, 18.0, 1.0)
			return
		"fire_wheel", "fire_wheel_super":
			# Billy Kane Fire Wheel / Super Fire Wheel: whirling blazing flame-spoked hoop!
			var rw := 58.0 if style == "fire_wheel_super" else 36.0
			canvas.draw_arc(center, rw, 0.0, TAU, 26, Color("cc1c0c", 0.72), 18.0 if style == "fire_wheel_super" else 12.0)
			canvas.draw_arc(center, rw, 0.0, TAU, 26, Color("ff8c1c", 0.94), 9.0 if style == "fire_wheel_super" else 6.0)
			canvas.draw_arc(center, rw, 0.0, TAU, 26, Color("fff8cc", 0.98), 3.2)
			for sp_i in range(4):
				var a := float(sp_i) * PI * 0.5 + float(tick) * 0.45 * facing
				canvas.draw_line(center - Vector2.from_angle(a) * rw, center + Vector2.from_angle(a) * rw, Color("ffae2e", 0.88), 4.0)
			return
		"power_wave":
			# Terry Power Wave: blazing orange-gold surging ground fire crest!
			for i in range(6):
				var fx := center.x - float(i) * 16.0 * facing
				var fh := (64.0 - float(i) * 8.0) + sin(float(tick * 6 + i * 7)) * 10.0
				var fw := 20.0 - float(i) * 1.6
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(fx - fw, ground_y), Vector2(fx + 10.0 * facing, ground_y - fh), Vector2(fx + fw, ground_y),
				]), Color("e8380c", 0.86))
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(fx - fw * 0.55, ground_y), Vector2(fx + 6.0 * facing, ground_y - fh * 0.72), Vector2(fx + fw * 0.55, ground_y),
				]), Color("ffbc2e", 0.94))
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(fx - fw * 0.25, ground_y), Vector2(fx + 3.0 * facing, ground_y - fh * 0.42), Vector2(fx + fw * 0.25, ground_y),
				]), Color("fff9d4", 0.98))
			return
		"earth_quake":
			# Daimon Jirai Shin / Boss Quake: jagged seismic rock-amber floor eruption!
			for i in range(5):
				var rx := center.x - float(i) * 20.0 * facing
				var rh := (54.0 - float(i) * 7.0) + absf(sin(float(tick * 4 + i * 11))) * 12.0
				var rw_e := 18.0 - float(i) * 1.5
				canvas.draw_colored_polygon(PackedVector2Array([
					Vector2(rx - rw_e, ground_y), Vector2(rx - rw_e * 0.3, ground_y - rh),
					Vector2(rx + rw_e * 0.4, ground_y - rh * 0.78), Vector2(rx + rw_e, ground_y),
				]), Color("5c3d28", 0.94))
				canvas.draw_line(Vector2(rx - rw_e * 0.3, ground_y - rh), Vector2(rx + rw_e * 0.4, ground_y - rh * 0.78), Color("ffaa42", 0.96), 3.4)
			canvas.draw_line(Vector2(center.x - 95.0 * facing, ground_y - 2.0), Vector2(center.x + 28.0 * facing, ground_y - 2.0), Color("ff7828", 0.90), 5.0)
			return
		"baltic_beam":
			# Leona Baltic Launcher: teal-cyan crackling plasma beam sphere + twin orbit rings!
			canvas.draw_circle(center, 34.0 + pulse * 0.5, Color("18c8cc", 0.45))
			canvas.draw_circle(center, 20.0, Color("6cf8f4", 0.92))
			canvas.draw_circle(center, 10.0, Color("ffffff", 0.98))
			canvas.draw_arc(center, 28.0, float(tick) * 0.3, float(tick) * 0.3 + PI * 1.4, 20, Color("70fff6", 0.92), 3.5)
			_draw_lightning_bolt(canvas, center - Vector2(68.0 * facing, 0), center + Vector2(22.0 * facing, 0), Color("36f0ec"), Color("ffffff"), tick, 10.0, 0.95)
			return
		"raijin_bolt":
			# Benimaru Raijinken burst: high-voltage crackling sphere + wild lightning forks!
			canvas.draw_circle(center, 38.0 + pulse * 0.6, Color("3888ff", 0.46))
			canvas.draw_circle(center, 22.0, Color("90d8ff", 0.90))
			canvas.draw_circle(center, 11.0, Color("ffffff", 0.98))
			for b_i in range(4):
				var ang := float(b_i) * PI * 0.5 + float(tick) * 0.32
				_draw_lightning_bolt(canvas, center, center + Vector2.from_angle(ang) * 44.0, Color("66b8ff"), Color("ffffff"), tick + b_i * 7, 11.0, 0.96)
			return
		"mirror_ring":
			# Chizuru sacred silver-cyan rotating diamond mirror halo!
			var mr := 34.0 + pulse * 0.3
			var rot := float(tick) * 0.28 * facing
			var pts := PackedVector2Array()
			for k in range(4):
				pts.append(center + Vector2.from_angle(rot + float(k) * PI * 0.5) * mr)
			canvas.draw_colored_polygon(pts, Color("86d4ff", 0.42))
			pts.append(pts[0])
			canvas.draw_polyline(pts, Color("dff6ff", 0.96), 4.0)
			canvas.draw_arc(center, mr * 0.62, 0.0, TAU, 22, Color("a4e0ff", 0.92), 3.0)
			canvas.draw_circle(center, 8.0, Color("ffffff", 0.98))
			return
		"ryugeki":
			# Robert Ryugekiken: golden-emerald soaring dragon crescent!
			_slash(canvas, center + Vector2(-24.0 * facing, -46.0), center + Vector2(-16.0 * facing, 46.0), Vector2((54.0 + pulse) * facing, 0), Color("36d888", 0.88), 26.0)
			_slash(canvas, center + Vector2(-14.0 * facing, -34.0), center + Vector2(-8.0 * facing, 34.0), Vector2((42.0 + pulse) * facing, 0), Color("ffe866", 0.96), 10.0)
			canvas.draw_circle(center, 12.0, Color("fffbe0", 0.98))
			return
		"ein_flame":
			# K' Ein Trigger fiery dart with dark smoke wake!
			canvas.draw_line(center, center - Vector2(88.0 * facing, 0), Color(0.14, 0.04, 0.06, 0.72), 18.0)
			canvas.draw_line(center, center - Vector2(68.0 * facing, 0), Color("ff4418", 0.90), 10.0)
			canvas.draw_colored_polygon(PackedVector2Array([
				center + Vector2(30.0 * facing, 0), center + Vector2(-16.0 * facing, -22.0),
				center + Vector2(-8.0 * facing, 0), center + Vector2(-16.0 * facing, 22.0),
			]), Color("ff6620", 0.95))
			canvas.draw_circle(center + Vector2(4.0 * facing, 0), 10.0, Color("fff4b8", 0.98))
			return
		"crystal_orb":
			# Athena/Mateo Psycho Ball: sparkling emerald-violet orbiting psychic sphere!
			canvas.draw_circle(center, 32.0 + pulse * 0.5, Color("46e8b4", 0.44))
			canvas.draw_circle(center, 20.0, Color("96ffe0", 0.90))
			canvas.draw_circle(center, 10.0, Color("ffffff", 0.98))
			for o_i in range(3):
				var oa := float(tick) * 0.35 + float(o_i) * TAU / 3.0
				canvas.draw_circle(center + Vector2.from_angle(oa) * 28.0, 5.5, Color("ff80df", 0.92))
			return
		"ember_wave":
			# Boss EMBER sovereign dark-crimson & molten-gold crescent!
			var eh := 62.0
			_slash(canvas, center + Vector2(-34.0 * facing, -eh), center + Vector2(-24.0 * facing, eh), Vector2((74.0 + pulse) * facing, 0), Color(0.16, 0.02, 0.04, 0.88), 44.0)
			_slash(canvas, center + Vector2(-24.0 * facing, -eh * 0.88), center + Vector2(-16.0 * facing, eh * 0.88), Vector2((62.0 + pulse) * facing, 0), Color("ff3a1c", 0.95), 24.0)
			_slash(canvas, center + Vector2(-14.0 * facing, -eh * 0.72), center + Vector2(-8.0 * facing, eh * 0.72), Vector2((50.0 + pulse) * facing, 0), Color("ffe478", 0.98), 9.0)
			return

	# Default glowing plasma crescent + ground wake
	canvas.draw_circle(center - Vector2(6.0 * facing, 0), 22.0 + pulse * 0.4, Color(primary, 0.42))
	canvas.draw_circle(center, 12.0 + pulse * 0.25, Color(bright, 0.92))
	_slash(canvas, center - Vector2(88.0 * facing, 22.0), center + Vector2(40.0 * facing, 18.0),
		Vector2(30.0 * facing, -36.0 - pulse), deep, 32.0)
	_slash(canvas, center + Vector2(-26.0 * facing, -50.0), center + Vector2(-18.0 * facing, 50.0),
		Vector2((48.0 + pulse) * facing, 0), primary, 26.0)
	_slash(canvas, center + Vector2(-18.0 * facing, -40.0), center + Vector2(-12.0 * facing, 40.0),
		Vector2((38.0 + pulse) * facing, 0), bright, 9.0)
	canvas.draw_set_transform(Vector2(center.x, ground_y), 0.0, Vector2(1.0, 0.25))
	canvas.draw_arc(Vector2.ZERO, 34.0 + pulse, 0.0, TAU, 18, Color(primary, 0.62), 3.0)
	canvas.draw_set_transform(Vector2.ZERO)
	for index in range(12):
		var drift: int = (tick * 7 + index * 19) % 108
		var py := center.y + sin(float(index) * 1.3 + float(tick) * 0.14) * 36.0
		canvas.draw_line(Vector2(center.x - float(drift * facing), py), Vector2(center.x - float((drift + 16) * facing), py), Color(bright if index % 2 == 0 else primary, 0.88), 2.6)

func draw_pose(canvas: CanvasItem, id: String, position: Vector2, facing: int, index: int, tint: Color = Color.WHITE, zoom: float = 1.0, _show_weapon: bool = true, rot_deg: float = 0.0) -> void:
	var sheet: Dictionary = sheets[id]
	var cols: int = int(sheet.cols)
	var size := Vector2(float(sheet.cell[0]), float(sheet.cell[1]))
	var source := Rect2(Vector2(index % cols, index / cols) * size, size)
	if absf(rot_deg) > 0.01:
		var pivot := Vector2(0.0, -64.0 * zoom)
		var dest_centered := Rect2(Vector2(-size.x / 2.0, -float(sheet.frame_feet[index]) + 64.0), size)
		canvas.draw_set_transform(position + pivot, deg_to_rad(rot_deg * facing), Vector2(zoom * facing, zoom))
		canvas.draw_texture_rect_region(textures[id], dest_centered, source, tint)
		canvas.draw_set_transform(Vector2.ZERO)
		return
	var destination := Rect2(Vector2(-size.x / 2.0, -float(sheet.frame_feet[index])), size)
	canvas.draw_set_transform(position, 0.0, Vector2(zoom * facing, zoom))
	canvas.draw_texture_rect_region(textures[id], destination, source, tint)
	canvas.draw_set_transform(Vector2.ZERO)

func draw_roll_effect(canvas: CanvasItem, fighter: Dictionary, pos: Vector2, pose: int, tick: int) -> void:
	var facing := signi(int(fighter.vx))
	var amber: Color = accent(fighter.id)
	draw_pose(canvas, fighter.id, pos - Vector2(27 * facing, 0), facing, pose, Color(amber, 0.25), 1.0, false)
	draw_pose(canvas, fighter.id, pos - Vector2(13 * facing, 0), facing, pose, Color(amber, 0.42), 1.0, false)
	_slash(canvas, pos - Vector2(57 * facing, -2), pos + Vector2(13 * facing, 0), Vector2(-4, -6), Color(amber, 0.55), 7)
	for shard in range(7):
		var drift: int = (tick * (2 + shard % 3) + shard * 13) % 55
		var splinter := pos - Vector2(facing * (drift + 7), shard * 2)
		canvas.draw_line(splinter, splinter - Vector2(5 * facing, -2), Color(amber, 0.54), 2)

func draw_normal_effect(canvas: CanvasItem, fighter: Dictionary, move_def: Dictionary, shake: Vector2, tick: int = 0) -> void:
	var mframe: int = int(fighter.move_frame)
	var startup: int = int(move_def.startup)
	var active: int = int(move_def.active)
	var move: String = String(fighter.move)
	var heavy := move in ["c", "crouch_c", "crouch_d", "air_c", "d", "combo_bridge"]
	var linger := 9 if heavy else 5
	if mframe <= startup or mframe > startup + active + linger:
		return
	var box := _visual_move_box(fighter, move_def)
	if not box.has_area():
		return
	var fade := 1.0 if mframe <= startup + active else clampf(1.0 - float(mframe - startup - active) / float(linger + 1), 0.0, 1.0)
	var facing: int = int(fighter.facing)
	var tint: Color = accent(fighter.id)
	var deep := tint.darkened(0.30)
	var bright := tint.lightened(0.65)
	var behind := box.position.x if facing > 0 else box.end.x
	var tip := box.end.x if facing > 0 else box.position.x
	var center := box.get_center() + shake
	# Dedicated lingering kick wind-arc trails
	if move == "d":
		var hi_origin := Vector2(behind - float(facing) * 10.0, center.y - 74.0) + Vector2(shake.x, 0)
		var hi_dest := Vector2(tip + float(facing) * 14.0, center.y + 20.0) + Vector2(shake.x, 0)
		_slash(canvas, hi_origin, hi_dest, Vector2(34.0 * facing, -38.0), Color(deep, 0.50 * fade), 28.0)
		_slash(canvas, hi_origin, hi_dest, Vector2(30.0 * facing, -34.0), Color(tint, 0.92 * fade), 18.0)
		_slash(canvas, hi_origin + Vector2(4.0 * facing, 8.0), hi_dest, Vector2(22.0 * facing, -22.0), Color(bright, 0.98 * fade), 6.5)
		_draw_sparks(canvas, center, facing, tint, bright, 6, tick, 48.0, fade)
		return
	if move in ["b", "crouch_b", "crouch_d"]:
		var is_sweep := move == "crouch_d"
		var lo_origin := Vector2(behind - float(facing) * 8.0, center.y + 4.0) + Vector2(shake.x, 0)
		var lo_dest := Vector2(tip + float(facing) * (16.0 if is_sweep else 8.0), center.y + 6.0) + Vector2(shake.x, 0)
		_slash(canvas, lo_origin, lo_dest, Vector2(14.0 * facing, -20.0 if is_sweep else -10.0), Color(deep, 0.48 * fade), 24.0 if is_sweep else 12.0)
		_slash(canvas, lo_origin, lo_dest, Vector2(12.0 * facing, -16.0 if is_sweep else -8.0), Color(tint, 0.94 * fade), 16.0 if is_sweep else 8.0)
		if is_sweep:
			_slash(canvas, lo_origin + Vector2(4.0 * facing, -4.0), lo_dest + Vector2(6.0 * facing, 0), Vector2(10.0 * facing, -10.0), Color(bright, 0.98 * fade), 6.0)
			canvas.draw_line(Vector2(lo_dest.x - 28.0 * facing, 418.0 + shake.y), Vector2(lo_dest.x + 16.0 * facing, 415.0 + shake.y), Color(bright, 0.85 * fade), 3.0)
		return
	var drop := box.size.y * 0.68 if move.begins_with("air_") else box.size.y * 0.36
	var flare := box.size.y * 0.42 if heavy else box.size.y * 0.26
	var origin := Vector2(behind + float(facing) * 4.0, center.y - drop) + Vector2(shake.x, 0)
	var destination := Vector2(tip + float(facing) * 10.0, center.y + drop * 0.52) + Vector2(shake.x, 0)
	match fighter.id:
		"nox", "bianca", "tariq":
			_slash(canvas, origin, destination, Vector2(8.0 * facing, -8.0), Color(deep, 0.48 * fade), 18.0 if heavy else 8.0)
			_slash(canvas, origin, destination, Vector2(6.0 * facing, -6.0), Color(tint, 0.92 * fade), 11.0 if heavy else 5.5)
			canvas.draw_line(destination - Vector2(20.0 * facing, 3.0), destination + Vector2(12.0 * facing, 2.0), Color(bright, 0.98 * fade), 3.6)
			return
		"vale", "rafa", "ayu":
			_slash(canvas, origin - Vector2(0, 4.0), destination, Vector2(12.0 * facing, -flare), Color(tint, 0.94 * fade), 13.0 if heavy else 7.0)
			_slash(canvas, origin + Vector2(-6.0 * facing, 14.0), destination + Vector2(-10.0 * facing, 6.0), Vector2(8.0 * facing, 10.0), Color(bright, 0.92 * fade), 5.0)
			return
		"atlas", "dae", "amadou", "olga":
			if heavy:
				origin.y -= 30.0
				destination.y += 14.0
				flare *= 1.65
	_slash(canvas, origin, destination, Vector2(12.0 * facing, -flare), Color(deep, 0.48 * fade), 24.0 if heavy else 11.0)
	_slash(canvas, origin, destination, Vector2(10.0 * facing, -flare), Color(tint, 0.90 * fade), 16.0 if heavy else 7.5)
	if heavy:
		_slash(canvas, origin + Vector2(-6.0 * facing, 8.0), destination + Vector2(-8.0 * facing, 2.0), Vector2(6.0 * facing, -4.0), Color(bright, 0.98 * fade), 5.2)
		_draw_sparks(canvas, center, facing, tint, bright, 5, tick, 44.0, fade)

func _loop(id: String, clip: String, tick: int, delay: int) -> int:
	var range_info: Array = sheets[id].clips[clip]
	return int(range_info[0]) + (tick / delay) % int(range_info[1])

func _pose(id: String, clip: String, offset: int = 0) -> int:
	return int(sheets[id].clips[clip][0]) + offset

func _segment(frame: int, duration: int, count: int) -> int:
	return clampi(frame * count / duration, 0, count - 1)
