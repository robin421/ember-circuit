extends Node2D
# Presentation-only: copied positions/events, never receives mutable combat state.
var sparks: Array = []
var banner := ""
var banner_frames := 0
var shake_frames := 0
var reduced := false

func reset() -> void:
	sparks.clear()
	banner_frames = 0
	shake_frames = 0
	queue_redraw()

func emit(event: Dictionary, location: Vector2) -> void:
	var type: String = event.get("type","")
	if type in ["hit","block","shield"]:
		var heavy: bool = type == "hit" and int(event.get("damage",0)) >= 60
		sparks.append({"pos":location,"age":0,"block":type!="hit","heavy":heavy,"life":17 if heavy else 12})
		shake_frames = 9 if heavy else (5 if type=="hit" else 3)
		if event.get("counter",false):
			banner="COUNTER!"
			banner_frames=45
	elif type == "knockdown":
		sparks.append({"pos":Vector2(location.x,417),"age":0,"block":false,"heavy":true,"life":17})
	elif type in ["throw_tech","recovery","burst"]:
		banner={"throw_tech":"THROW BREAK","recovery":"QUICK RISE","burst":"POWER RELEASE"}[type]
		banner_frames=45
func tick() -> void:
	for spark in sparks: spark.age += 1
	sparks = sparks.filter(func(s): return s.age<s.life)
	shake_frames=maxi(0,shake_frames-1)
	banner_frames=maxi(0,banner_frames-1)
	queue_redraw()
func offset() -> Vector2:
	return Vector2((1 if shake_frames%2==0 else -1)*mini(shake_frames,4),0) if shake_frames>0 else Vector2.ZERO
func _draw() -> void:
	for spark in sparks:
		var pos: Vector2 = spark.pos
		var age: int = spark.age
		var color := Color("86e7ff") if spark.block else Color("ffdd87")
		var strong: bool = spark.heavy and not reduced
		var progress := float(age)/float(spark.life)
		color.a = 1.0-progress
		var count := 13 if strong else 7
		for i in range(count):
			var angle := float(i)*TAU/float(count) + 0.23*float(i%3)
			var ray := Vector2.from_angle(angle)
			var side := ray.orthogonal()
			var start := pos + ray*(3+age*(2+i%3))
			var tip := start+ray*(23 if strong else 13)*(1.0-progress*0.62)
			var width := (3.5 if strong else 1.9)*(1.0-progress)
			draw_colored_polygon(PackedVector2Array([start-side*width,tip,start+side*width,start-ray*5]),color)
		if strong:
			draw_set_transform(pos,0,Vector2(1.0,0.62))
			draw_arc(Vector2.ZERO,14.0+6.0*float(age),0,TAU,23,Color(color,0.72*(1.0-progress)),2.0)
			draw_set_transform(Vector2.ZERO)
		if age<4: draw_circle(pos,9-age if strong else 6-age,Color("fff4d9"))
	if banner_frames>0:
		draw_string(ThemeDB.fallback_font,Vector2(365,165),banner,HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("ffd78a"))
