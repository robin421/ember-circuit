extends RefCounted

const Combat = preload("res://core/combat.gd")
# The poses in each attack clip are ordered startup, active, recovery.
const ATTACK_POSES := {
	"a": [2, 2], "b": [2, 2], "c": [2, 3], "d": [2, 3],
	"special": [3, 2], "special_alt": [3, 2], "super": [4, 3], "throw": [2, 2],
}
const PORTRAITS := "res://assets/portraits.png"
const PREVIEW_CLIPS := ["a","c","crouch_c","air_c","special"]
const PREVIEW_CYCLE := 64
const PREVIEW_IDLE := 18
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

func preview_pose(id: String, tick: int) -> int:
	var clip := preview_move(tick)
	if clip.is_empty():
		return idle_pose(id, tick)
	var frame_count: int = sheets[id].clips[clip][1]
	return _pose(id,clip,_segment(tick % PREVIEW_CYCLE - PREVIEW_IDLE,PREVIEW_CYCLE - PREVIEW_IDLE,frame_count))

func preview_move(tick: int) -> String:
	if tick % PREVIEW_CYCLE < PREVIEW_IDLE:
		return ""
	return PREVIEW_CLIPS[(tick / PREVIEW_CYCLE) % PREVIEW_CLIPS.size()]

func preview_lift(tick: int) -> float:
	if preview_move(tick) != "air_c":
		return 0.0
	var progress := float(tick % PREVIEW_CYCLE - PREVIEW_IDLE) / float(PREVIEW_CYCLE - PREVIEW_IDLE)
	return sin(progress * PI) * 43.0

func combat_pose(fighter: Dictionary, moves: Dictionary, tick: int, landing_frame: int = -1) -> int:
	var id: String = fighter.id
	if landing_frame >= 0 and fighter.state in ["idle", "walk", "run"]:
		return _pose(id, "land", clampi(landing_frame / 2, 0, 2))
	match fighter.state:
		"attack":
			var move: Dictionary = moves[fighter.move]
			var move_name: String = fighter.move
			var clip := move_name
			var stance: String = move.get("stance","")
			if stance == "" and fighter.y < 0 and move.get("kind", "strike") == "strike":
				clip = "air_" + move_name
			var pose_key := move_name if stance == "" else move_name.get_slice("_",1)
			var span: Array = ATTACK_POSES[pose_key]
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
			var elapsed := Combat.ROLL_TICKS - int(fighter.action_timer)
			var pose_count: int = sheets[id].clips.evade[1]
			if elapsed < Combat.ROLL_TICKS - Combat.ROLL_MOBILE:
				return _pose(id,"evade",_segment(elapsed,Combat.ROLL_TICKS - Combat.ROLL_MOBILE,pose_count - 2))
			return _pose(id,"evade",pose_count - 2 + int(fighter.action_timer <= 5))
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
	if move.has("launch"):
		var foot := Vector2(float(fighter.x)/100.0,420+float(fighter.y)/100.0)+shake
		_slash(canvas,foot+Vector2(16*facing,-22),foot+Vector2(96*facing,-172),
			Vector2(76*facing,-25),Color("ff985c"),26)
		_slash(canvas,foot+Vector2(8*facing,-41),foot+Vector2(73*facing,-163),
			Vector2(47*facing,-11),Color("fff0bd"),9)
		return
	if move.get("spin",false):
		var phase := float(fighter.move_frame-int(move.startup)-1)/float(move.active)
		var orbit := Vector2(float(fighter.x)/100.0,420+float(fighter.y)/100.0-77)+shake
		for trail in range(2):
			var path := PackedVector2Array()
			for point in range(19):
				var angle := phase*TAU+float(trail)*PI-float(point)*0.20
				path.append(orbit+Vector2(cos(angle)*102*facing,sin(angle)*30+float(trail)*12))
			canvas.draw_polyline(path,Color(colour,0.70-float(trail)*0.25),9.0-float(trail)*3.0)
			canvas.draw_polyline(path,Color("e4fffc"),2.0)
		return
	var tip := Vector2(far_x, center.y - sweep * 0.17)
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(near_x, center.y + sweep * 0.34),
		Vector2(lerpf(near_x, far_x, 0.45), center.y - sweep * 0.29),
		tip, Vector2(lerpf(near_x, far_x, 0.66), center.y + sweep * 0.32),
	]), Color(colour, 0.78))
	canvas.draw_line(Vector2(lerpf(near_x, far_x, 0.33), center.y + sweep * 0.18), tip, Color("fff1d4"), 2.0)

func _slash(canvas: CanvasItem, from: Vector2, to: Vector2, curve: Vector2, colour: Color, width: float) -> void:
	var path := PackedVector2Array()
	for index in range(13):
		var progress := float(index)/12.0
		path.append(from.lerp(to,progress)+curve*sin(progress*PI))
	for index in range(1,path.size()):
		canvas.draw_line(path[index-1],path[index],colour,lerpf(width,2.0,float(index)/float(path.size())))

func draw_wave(canvas: CanvasItem, wave: Dictionary, shake: Vector2, tick: int) -> void:
	var center := Vector2(float(wave.x)/100.0,420+float(wave.y)/100.0)+shake
	var facing := signi(int(wave.vx))
	var pulse := sin(float(tick)*0.43)*4.0
	_slash(canvas,center-Vector2(66*facing,16),center+Vector2(30*facing,13),
		Vector2(24*facing,-28-pulse),Color("a950df75"),24)
	_slash(canvas,center+Vector2(-22*facing,-38),center+Vector2(-16*facing,38),
		Vector2((37+pulse)*facing,0),Color("ef83ee"),20)
	_slash(canvas,center+Vector2(-17*facing,-31),center+Vector2(-12*facing,30),
		Vector2((29+pulse)*facing,0),Color("fff0ff"),6)
	for index in range(7):
		var drift: int = (tick*5+index*19)%84
		canvas.draw_rect(Rect2(center.x-float(drift*facing),center.y+sin(float(index))*28,4,2),Color("d58bea"))

func draw_pose(canvas: CanvasItem, id: String, position: Vector2, facing: int, index: int, tint: Color = Color.WHITE, zoom: float = 1.0, show_weapon: bool = true) -> void:
	var sheet: Dictionary = sheets[id]
	var cols: int = int(sheet.cols)
	var size := Vector2(float(sheet.cell[0]), float(sheet.cell[1]))
	var source := Rect2(Vector2(index % cols, index / cols) * size, size)
	var destination := Rect2(Vector2(-size.x / 2.0, -float(sheet.frame_feet[index])), size)
	canvas.draw_set_transform(position, 0.0, Vector2(zoom * facing, zoom))
	canvas.draw_texture_rect_region(textures[id], destination, source, tint)
	canvas.draw_set_transform(Vector2.ZERO)
	if not show_weapon or not sheet.has("frame_grips"):
		return
	var grip: Array = sheet.frame_grips[index]
	_draw_weapon(canvas, id, grip[0], position, facing, zoom, destination.position)
	if id in ["vale", "cinder"]:
		_draw_weapon(canvas, "shield" if id == "cinder" else id, grip[1], position, facing, zoom, destination.position)

func draw_roll_effect(canvas: CanvasItem, fighter: Dictionary, pos: Vector2, pose: int, tick: int) -> void:
	var facing := signi(int(fighter.vx))
	var amber: Color = ACCENTS[fighter.id]
	draw_pose(canvas,fighter.id,pos-Vector2(27*facing,0),facing,pose,Color(amber,0.23),1.0,false)
	draw_pose(canvas,fighter.id,pos-Vector2(13*facing,0),facing,pose,Color(amber,0.39),1.0,false)
	_slash(canvas,pos-Vector2(57*facing,-2),pos+Vector2(13*facing,0),Vector2(-4,-6),Color(amber,0.46),6)
	for shard in range(7):
		var drift: int = (tick*(2+shard%3)+shard*13)%55
		var splinter := pos - Vector2(facing*(drift+7),shard*2)
		canvas.draw_line(splinter,splinter-Vector2(5*facing,-2),Color(amber,0.48),2)

func draw_normal_effect(canvas: CanvasItem, fighter: Dictionary, box: Rect2, shake: Vector2) -> void:
	if not box.has_area():
		return
	var move: String = fighter.move
	var facing: int = fighter.facing
	var heavy := move in ["c","crouch_c","air_c","d"]
	var tint: Color = ACCENTS[fighter.id]
	var behind := box.position.x if facing > 0 else box.end.x
	var tip := box.end.x if facing > 0 else box.position.x
	var center := box.get_center() + shake
	var drop := box.size.y*0.65 if move.begins_with("air_") else box.size.y*0.28
	var flare := box.size.y*0.33 if heavy else box.size.y*0.18
	var origin := Vector2(behind + float(facing)*6,center.y - drop) + Vector2(shake.x,0)
	var destination := Vector2(tip,center.y + drop*0.48) + Vector2(shake.x,0)
	match fighter.id:
		"nox":
			_slash(canvas,origin,destination,Vector2(3*facing,-3),Color(tint,0.86),8.0 if heavy else 4.0)
			canvas.draw_line(destination-Vector2(9*facing,3),destination+Vector2(5*facing,2),Color("fce6ff"),2.5)
			return
		"vale":
			_slash(canvas,origin-Vector2(0,3),destination,Vector2(6*facing,-flare),Color(tint,0.89),8.0)
			_slash(canvas,origin+Vector2(-6*facing,12),destination+Vector2(-11*facing,5),Vector2(4*facing,7),Color("defbf2"),4.0)
			return
		"atlas":
			if heavy:
				origin.y -= 27
				destination.y += 11
				flare *= 1.6
	_slash(canvas,origin,destination,Vector2(7*facing,-flare),Color(tint,0.84),13.0 if heavy else 6.0)
	if heavy:
		_slash(canvas,origin+Vector2(-8*facing,9),destination+Vector2(-12*facing,3),Vector2(4*facing,-4),Color("fff4c6"),4.0)

func _draw_weapon(canvas: CanvasItem, id: String, grip: Array, origin: Vector2, facing: int, zoom: float, offset: Vector2) -> void:
	var pos := (offset + Vector2(float(grip[0]),float(grip[1]))) * zoom
	pos.x *= facing
	canvas.draw_set_transform(origin + pos, deg_to_rad(float(grip[2])) * facing, Vector2(zoom * facing, zoom))
	var edge := Color("d4e6e7")
	var metal := Color("577582")
	match id:
		"cinder":
			canvas.draw_line(Vector2(-22,0), Vector2(40,0), Color("171d24"), 9)
			canvas.draw_line(Vector2(-21,-1), Vector2(37,-1), Color("cc8b50"), 4)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(21,-6),Vector2(35,-22),Vector2(56,-18),Vector2(55,3),Vector2(39,11)]), metal)
			canvas.draw_line(Vector2(56,-18), Vector2(55,3), edge, 5)
		"shield":
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-11,-16),Vector2(19,-19),Vector2(32,-3),Vector2(20,16),Vector2(-13,12)]), Color("2a333e"))
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-7,-10),Vector2(18,-14),Vector2(25,-3),Vector2(18,10),Vector2(-8,8)]), Color("b96737"))
			canvas.draw_line(Vector2(18,-14), Vector2(25,-3), edge, 3)
		"vale":
			canvas.draw_line(Vector2(-13,0),Vector2(10,0),Color("142a31"),8)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(8,-6),Vector2(38,-4),Vector2(53,-10),Vector2(41,6),Vector2(12,7)]), edge)
			canvas.draw_line(Vector2(18,1),Vector2(40,1),Color("4db3b7"),3)
		"atlas":
			canvas.draw_line(Vector2(-33,0),Vector2(66,0),Color("16212a"),12)
			canvas.draw_line(Vector2(-29,-2),Vector2(62,-2),metal,5)
			canvas.draw_rect(Rect2(48,-24,40,48),Color("151c24"))
			canvas.draw_rect(Rect2(51,-21,34,42),metal)
			canvas.draw_rect(Rect2(53,-21,8,42),Color("e99251"))
			canvas.draw_line(Vector2(84,-19),Vector2(84,19),edge,4)
		"nox":
			canvas.draw_line(Vector2(-48,0),Vector2(86,0),Color("131923"),9)
			canvas.draw_line(Vector2(-48,-2),Vector2(87,-2),Color("9b78b0"),3)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(74,2),Vector2(88,-13),Vector2(114,-12),Vector2(103,5),Vector2(89,14),Vector2(92,0)]), edge)
			canvas.draw_line(Vector2(88,-13),Vector2(111,-12),Color("ef87d6"),3)
	canvas.draw_set_transform(Vector2.ZERO)

func _loop(id: String, clip: String, tick: int, delay: int) -> int:
	var range_info: Array = sheets[id].clips[clip]
	return int(range_info[0]) + (tick / delay) % int(range_info[1])

func _pose(id: String, clip: String, offset: int = 0) -> int:
	return int(sheets[id].clips[clip][0]) + offset

func _segment(frame: int, duration: int, count: int) -> int:
	return clampi(frame * count / duration, 0, count - 1)
