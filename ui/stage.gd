extends RefCounted
## One stage from stages/<id>.json: parallax layers, stage light for the
## fighter shader, colour grade, weather, flickering glows and lightning.
## Presentation only.

const Combat = preload("res://core/combat.gd")
const VIEW_W := 960.0
const LIGHTNING_PERIOD := 430
const LIGHTNING_PATTERN := [0.55, 0.12, 0.4, 0.22, 0.05]

var id := ""
var doc: Dictionary = {}
var textures: Array = []

static func list_ids() -> Array:
	var ids: Array = []
	var dir := DirAccess.open("res://stages")
	if dir == null:
		return ids
	for file in dir.get_files():
		if file.ends_with(".json"):
			ids.append(file.get_basename())
	ids.sort()
	return ids

func load_stage(stage_id: String) -> bool:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://stages/%s.json" % stage_id))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("stage missing: " + stage_id)
		return false
	id = stage_id
	doc = parsed
	textures.clear()
	for layer in doc.layers:
		textures.append(load(String(layer.texture)))
	return true

func display_name() -> String:
	return String(doc.get("name", id))

func light() -> Dictionary:
	var l: Dictionary = doc.get("light", {})
	return {"ambient": _colour(l.get("ambient", [1, 1, 1])), "rim_left": _colour(l.get("rim_left", [0, 0, 0])),
		"rim_right": _colour(l.get("rim_right", [0, 0, 0]))}

func post() -> Dictionary:
	var p: Dictionary = doc.get("post", {})
	return {"tint": _colour(p.get("tint", [1, 1, 1])), "saturation": float(p.get("saturation", 1.0)),
		"contrast": float(p.get("contrast", 1.0))}

func weather() -> String:
	return String(doc.get("weather", "none"))

func _colour(v: Array) -> Color:
	return Color(float(v[0]), float(v[1]), float(v[2]))

static func layer_width(parallax: float) -> float:
	return VIEW_W + (float(Combat.WORLD_WIDTH) - VIEW_W) * parallax

# Brightness of the current lightning flash (0 when none).
func lightning(ticks: int) -> float:
	if not bool(doc.get("lightning", false)):
		return 0.0
	var phase := ticks % LIGHTNING_PERIOD
	return LIGHTNING_PATTERN[phase] if phase < LIGHTNING_PATTERN.size() else 0.0

func draw_layers(canvas: CanvasItem, cam_left: float, front: bool) -> void:
	for i in range(doc.get("layers", []).size()):
		var layer: Dictionary = doc.layers[i]
		if bool(layer.get("front", false)) != front or textures[i] == null:
			continue
		var p := float(layer.parallax)
		var rect := Rect2(cam_left * (1.0 - p), float(layer.y), layer_width(p), float(layer.height))
		canvas.draw_texture_rect(textures[i], rect, false)

func draw_glows(canvas: CanvasItem, cam_left: float, ticks: int) -> void:
	for glow in doc.get("glows", []):
		var p := float(glow.get("parallax", 1.0))
		var pos := Vector2(cam_left * (1.0 - p) + float(glow.x), float(glow.y))
		var flicker := float(glow.get("flicker", 0.0))
		var pulse := 1.0 - flicker * (0.5 + 0.5 * sin(float(ticks) * 0.11 + pos.x * 0.01)) - flicker * 0.3 * sin(float(ticks) * 0.37)
		var c := _colour(glow.colour)
		var r := float(glow.r)
		for k in range(4):
			var f := 1.0 - float(k) / 4.0
			canvas.draw_circle(pos, r * (0.35 + 0.65 * (1.0 - f)), Color(c, 0.08 * pulse * f))

func draw_weather(canvas: CanvasItem, view: Rect2, ticks: int) -> void:
	match weather():
		"rain":
			var fog := 0.032 + sin(ticks * 0.023) * 0.014
			canvas.draw_colored_polygon(PackedVector2Array([
				Vector2(view.position.x, 300), Vector2(view.end.x, 255), Vector2(view.end.x, 402), Vector2(view.position.x, 395),
			]), Color(0.15, 0.66, 0.71, fog))
			for index in range(40):
				var y: float = fmod(float(index * 89 + ticks * 5), view.size.y) + view.position.y
				var x: float = fmod(float(index * 163 + 9700) - y / 4.0, view.size.x) + view.position.x
				canvas.draw_line(Vector2(x, y), Vector2(x - 6, y + 16), Color(0.56, 0.84, 0.91, 0.18), 1.5)
		"snow":
			for index in range(56):
				var speed := 0.6 + float(index % 5) * 0.18
				var y: float = fmod(float(index * 97) + float(ticks) * speed, view.size.y + 20.0) + view.position.y - 10.0
				var x: float = fmod(float(index * 151 + 3100) + sin(float(ticks) * 0.02 + index) * 18.0, view.size.x) + view.position.x
				canvas.draw_circle(Vector2(x, y), 1.4 + float(index % 3) * 0.7, Color(1, 1, 1, 0.55 + 0.1 * float(index % 4)))
			canvas.draw_rect(Rect2(view.position.x, 330, view.size.x, 70), Color(0.92, 0.9, 1.0, 0.05))
		"embers":
			for index in range(34):
				var speed := 0.5 + float(index % 4) * 0.25
				var y: float = view.end.y - fmod(float(index * 83) + float(ticks) * speed, view.size.y + 30.0)
				var x: float = fmod(float(index * 137 + 520) + sin(float(ticks) * 0.03 + index * 1.7) * 26.0, view.size.x) + view.position.x
				var life := clampf((y - view.position.y) / view.size.y, 0.0, 1.0)
				canvas.draw_circle(Vector2(x, y), 1.2 + float(index % 3) * 0.6, Color(1.0, 0.55 + 0.25 * life, 0.2, 0.75 * life))
