extends Node2D
# Presentation-only: copied positions/events, never receives mutable combat state.
var sparks: Array = []
var banner := ""
var banner_frames := 0
var shake_frames := 0

func reset() -> void:
	sparks.clear()
	banner_frames = 0
	shake_frames = 0
	queue_redraw()

func emit(event: Dictionary, location: Vector2) -> void:
	var type: String = event.get("type","")
	if type in ["hit","block"]:
		sparks.append({"pos":location,"age":0,"block":type=="block"})
		shake_frames = 7 if type=="hit" else 3
		if event.get("counter",false):
			banner="COUNTER!"
			banner_frames=45
	elif type in ["throw_tech","recovery","burst"]:
		banner={"throw_tech":"THROW BREAK","recovery":"QUICK RISE","burst":"POWER RELEASE"}[type]
		banner_frames=45
func tick() -> void:
	for spark in sparks: spark.age += 1
	sparks = sparks.filter(func(s): return s.age<12)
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
		color.a=1.0-float(age)/12
		for i in range(8):
			var ray := Vector2.from_angle(i*PI/4)
			draw_line(pos+ray*(4+age),pos+ray*(22+age*2),color,3)
		if age<4: draw_circle(pos,7-age,Color.WHITE)
	if banner_frames>0:
		draw_string(ThemeDB.fallback_font,Vector2(365,165),banner,HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("ffd78a"))
