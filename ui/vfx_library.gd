extends RefCounted
## Sprite effects baked by tools/vfx_baker.py (assets/vfx). Drawing is
## stateless: the caller passes an effect's age in ticks, so effects tied to a
## move or projectile follow the authoritative combat state exactly.

const DIR := "res://assets/vfx/"

var index: Dictionary = {}
var textures: Dictionary = {}

func _init() -> void:
	var doc = JSON.parse_string(FileAccess.get_file_as_string(DIR + "vfx.json"))
	if typeof(doc) != TYPE_DICTIONARY:
		push_error("assets/vfx/vfx.json missing; run tools/vfx_baker.py")
		return
	index = doc
	for name in index:
		textures[name] = load(DIR + String(name) + ".png")

func has(effect: String) -> bool:
	return index.has(effect) and textures.get(effect) != null

func is_additive(effect: String) -> bool:
	return String(index.get(effect, {}).get("blend", "add")) == "add"

func ticks_per_frame(effect: String) -> float:
	return 60.0 / float(index[effect].get("fps", 30))

# Ticks a one-shot effect lasts (looping effects never end on their own).
func duration(effect: String) -> int:
	return ceili(float(index[effect].frames) * ticks_per_frame(effect))

func frame_at(effect: String, age: int) -> int:
	var e: Dictionary = index[effect]
	var frame := int(float(maxi(0, age)) / ticks_per_frame(effect))
	if bool(e.get("loop", false)):
		return frame % int(e.frames)
	return frame if frame < int(e.frames) else -1

# Draws one frame; returns false once a one-shot effect has finished.
func draw(canvas: CanvasItem, effect: String, age: int, pos: Vector2, scale := 1.0, tint := Color.WHITE,
		flip := false, rot := 0.0, stretch := Vector2.ONE) -> bool:
	if not has(effect):
		return false
	var frame := frame_at(effect, age)
	if frame < 0:
		return false
	var e: Dictionary = index[effect]
	var size := Vector2(float(e.size[0]), float(e.size[1]))
	var cols: int = int(e.cols)
	var source := Rect2(Vector2(frame % cols, frame / cols) * size, size)
	var pivot := Vector2(float(e.pivot[0]), float(e.pivot[1]))
	var colour := tint if bool(e.get("tint", false)) else Color(1, 1, 1, tint.a)
	canvas.draw_set_transform(pos, rot, Vector2(scale * stretch.x * (-1.0 if flip else 1.0), scale * stretch.y))
	canvas.draw_texture_rect_region(textures[effect], Rect2(-pivot, size), source, colour)
	canvas.draw_set_transform(Vector2.ZERO)
	return true
