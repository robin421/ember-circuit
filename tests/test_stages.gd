extends SceneTree
## M7 stages: data, layers, coverage, foreground clearance and selection.

const Stage = preload("res://ui/stage.gd")
const Main = preload("res://scenes/main.tscn")
const WEATHERS := ["rain", "snow", "embers", "none"]
const SHAKE_MARGIN := 10.0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var ids: Array = Stage.list_ids()
	_require(ids.size() >= 3, "at least three stages (%d)" % ids.size())
	for id in ["harbor_night", "foundry", "snow_bridge"]:
		_require(id in ids, "stage %s exists" % id)
	for id in ids:
		_check_stage(String(id))
	_check_lightning()
	_check_selection()
	print("STAGE_QA stages=", ids.size(), " failures=", failures)
	quit(1 if failures else 0)

func _check_stage(id: String) -> void:
	var stage = Stage.new()
	_require(stage.load_stage(id), id + " loads")
	var doc: Dictionary = stage.doc
	for key in ["id", "name", "light", "post", "weather", "layers"]:
		_require(doc.has(key), "%s has %s" % [id, key])
	_require(String(doc.weather) in WEATHERS, id + " weather is known")
	var light: Dictionary = stage.light()
	for key in ["ambient", "rim_left", "rim_right"]:
		_require(light.has(key), "%s light has %s" % [id, key])
	var ambient: Color = light.ambient
	_require(ambient.r > 0.6 and ambient.r < 1.3 and ambient.b > 0.6 and ambient.b < 1.3, id + " ambient stays near neutral")
	var backs := 0
	var fronts := 0
	var top := 1e9
	var bottom := -1e9
	for i in range(doc.layers.size()):
		var layer: Dictionary = doc.layers[i]
		var tex: Texture2D = stage.textures[i]
		_require(tex != null, "%s layer %d texture imported" % [id, i])
		if tex == null:
			continue
		var p := float(layer.parallax)
		var expected := Stage.layer_width(p) / float(layer.height)
		var aspect := float(tex.get_width()) / float(tex.get_height())
		_require(absf(aspect / expected - 1.0) < 0.02, "%s layer %d aspect %.3f matches its world rect %.3f" % [id, i, aspect, expected])
		if bool(layer.front):
			fronts += 1
			_require(p > 1.0, "%s front layer scrolls faster than the fighters" % id)
			_check_clear_band(id, String(layer.texture), float(layer.y), float(layer.height))
		else:
			backs += 1
			_require(p < 1.0, "%s back layer scrolls slower than the fighters" % id)
			top = minf(top, float(layer.y))
			bottom = maxf(bottom, float(layer.y) + float(layer.height))
	_require(backs >= 1 and fronts >= 1, id + " has back and front layers")
	_require(top <= -SHAKE_MARGIN and bottom >= 540.0 + SHAKE_MARGIN, "%s back layers cover the view with shake margin (%.0f..%.0f)" % [id, top, bottom])

# The foreground must not cover the fighting band (centre 56% of the width, y 120..440).
func _check_clear_band(id: String, path: String, layer_y: float, layer_h: float) -> void:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	if image == null:
		_require(false, "%s foreground PNG readable" % id)
		return
	var w := image.get_width()
	var h := image.get_height()
	var y0 := int(clampf((120.0 - layer_y) / layer_h, 0.0, 1.0) * h)
	var y1 := int(clampf((440.0 - layer_y) / layer_h, 0.0, 1.0) * h)
	var covered := 0
	var total := 0
	for y in range(y0, y1, 4):
		for x in range(int(w * 0.22), int(w * 0.78), 4):
			total += 1
			if image.get_pixel(x, y).a > 0.1:
				covered += 1
	_require(total > 0 and float(covered) / float(total) < 0.02, "%s foreground keeps the fighting band clear (%d/%d)" % [id, covered, total])

func _check_lightning() -> void:
	var harbour = Stage.new()
	harbour.load_stage("harbor_night")
	_require(harbour.lightning(0) > 0.0 and harbour.lightning(100) == 0.0, "harbour lightning flashes periodically")
	var foundry = Stage.new()
	foundry.load_stage("foundry")
	for t in range(0, 900, 7):
		_require(foundry.lightning(t) == 0.0, "no lightning indoors")

func _check_selection() -> void:
	var main = Main.instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	main.mode = 0
	main.arcade_stage = 0
	_require(main.stage_for_match("cinder", "vale") == "harbor_night", "arcade fight 1 is the harbour")
	main.arcade_stage = 1
	_require(main.stage_for_match("cinder", "vale") == "snow_bridge", "arcade fight 2 is the snow bridge")
	_require(main.stage_for_match("cinder", "ember") == "foundry", "the boss always fights in the foundry")
	main.mode = 1
	main.screen = "select"
	var before: String = main.stage.id
	var event := InputEventKey.new()
	event.physical_keycode = KEY_BRACKETRIGHT
	event.pressed = true
	main._unhandled_key_input(event)
	_require(main.stage.id != before, "] cycles the versus stage on the select screen")
	var chosen: String = main.stage.id
	main.selection = 0
	main.opponent_selection = 1
	main.screen = "fight"
	main._start()
	_require(main.stage.id == chosen, "the versus fight uses the chosen stage")
	var light: Dictionary = main.stage.light()
	_require(main.view.light.ambient == light.ambient and main.view.light.rim_left == light.rim_left, "stage light reaches the fighter shader")
	main.free()

func _require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
