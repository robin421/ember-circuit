extends SceneTree
## M6 presentation: sprite effects, fight view, HUD, shaders, fonts and the
## training frame-advantage probe. Presentation must never write combat state.

const Combat = preload("res://core/combat.gd")
const Main = preload("res://scenes/main.tscn")
const FightView = preload("res://ui/fight_view.gd")
const VfxLibrary = preload("res://ui/vfx_library.gd")
const HUD = preload("res://ui/hud.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_check_library()
	_check_vfx_keys()
	var main = Main.instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	_check_fonts_and_shaders(main)
	_check_view_purity(main)
	_check_hud_trail(main)
	_check_advantage_probe(main)
	main.free()
	print("PRESENTATION_QA failures=", failures)
	quit(1 if failures else 0)

func _check_library() -> void:
	var vfx = VfxLibrary.new()
	_require(vfx.index.size() >= 16, "16 baked sprite effects are indexed (%d)" % vfx.index.size())
	for effect in vfx.index:
		_require(vfx.has(effect), "%s sheet imported" % effect)
		var e: Dictionary = vfx.index[effect]
		_require(int(e.frames) >= 6 and vfx.duration(effect) > 0, "%s has frames and a duration" % effect)
		if not bool(e.get("loop", false)):
			_require(vfx.frame_at(effect, vfx.duration(effect) + 1) == -1, "%s one-shot ends" % effect)
		else:
			_require(vfx.frame_at(effect, 10000) >= 0, "%s loops" % effect)
	for effect in ["spark_light", "spark_heavy", "spark_counter", "guard", "slash", "dust", "ko"]:
		_require(vfx.has(effect), "core effect %s exists" % effect)

func _check_vfx_keys() -> void:
	var fighters: Array = Combat.ROSTER.duplicate()
	fighters.append("ember")
	for id in fighters:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://characters/%s.json" % id))
		for key in data.moves:
			var vfx_key: String = String(data.moves[key].get("vfx", ""))
			if not vfx_key.is_empty():
				_require(FightView.KIND.has(vfx_key), "%s %s effect '%s' has a sprite recipe" % [id, key, vfx_key])

func _check_fonts_and_shaders(main) -> void:
	_require(main.display_font != null and main.display_font.has_char("灰".unicode_at(0)), "display font covers Chinese")
	_require(main.number_font != null and main.number_font.has_char("9".unicode_at(0)), "number font loaded")
	_require(load("res://shaders/fighter.gdshader") is Shader and load("res://shaders/post.gdshader") is Shader, "shaders load")
	_require(main.post.material is ShaderMaterial, "post-process pass installed")
	_require(main.view.materials.size() == 2 and main.view.materials[0] is ShaderMaterial, "each fighter has its own shader material")

func _start_fight(main, p1: int, p2: int, mode: int) -> void:
	main.mode = mode
	main.selection = p1
	main.opponent_selection = p2
	main.screen = "fight"
	main._start()
	main.intro_ticks = 0

func _check_view_purity(main) -> void:
	_start_fight(main, 0, 2, 2)
	var game = main.game
	game.state.fighters[0].x = 60000
	game.state.fighters[1].x = 66000
	var neutral := {"x": 0, "y": 0, "buttons": 0}
	var hit_seen := false
	for tick in range(40):
		var press := {"x": 0, "y": 0, "buttons": 4 if tick == 0 else 0}
		main._step_animation([press, neutral])
		var before := JSON.stringify(game.snapshot())
		for event in game.events:
			if event.type == "hit":
				hit_seen = true
		main._play_events()
		main.view.redraw()
		main.hud.tick()
		main._tick_fx()
		_require(JSON.stringify(game.snapshot()) == before, "presentation leaves combat state untouched (tick %d)" % tick)
		if hit_seen and main.view.shots.is_empty() and tick < 3:
			_require(false, "a hit spawns a sprite effect")
	_require(hit_seen, "the showcase heavy punch connects")
	var material: ShaderMaterial = main.view.materials[0]
	_require(float(material.get_shader_parameter("has_mask")) == 1.0, "fighter shader receives the rim mask")
	for _i in range(120):
		main.view.tick()
	_require(main.view.shots.is_empty(), "one-shot sprite effects expire")
	main.view.on_event({"type": "hit", "target": 1, "damage": 20, "counter": true}, Vector2(600, 300))
	_require(int(main.view.flash_ticks[1]) == FightView.COUNTER_FLASH_TICKS and main.view.flash_colour[1] != Color.WHITE,
		"counter hits flash the victim gold")

func _check_hud_trail(main) -> void:
	var hud = main.hud
	hud.reset()
	var fighter: Dictionary = main.game.state.fighters[1]
	fighter.hp = fighter.max_hp
	hud.tick()
	fighter.hp = int(fighter.max_hp) / 2
	hud.tick()
	var held: float = hud.trail[1]
	_require(absf(held - 1.0) < 0.001, "damage trail holds the old health first")
	for _i in range(HUD.TRAIL_HOLD):
		hud.tick()
	for _i in range(200):
		hud.tick()
	_require(absf(float(hud.trail[1]) - 0.5) < 0.02, "damage trail catches up to current health")
	fighter.hp = fighter.max_hp
	hud.tick()
	_require(absf(float(hud.trail[1]) - 1.0) < 0.001, "healing snaps the trail up")

func _check_advantage_probe(main) -> void:
	# Cinder's standing light punch against a standing dummy: M3 band is +2..+4 on hit.
	_start_fight(main, 0, 2, 2)
	main.dummy_mode = 0
	var game = main.game
	game.state.fighters[0].x = 60000
	game.state.fighters[1].x = 66500
	var neutral := {"x": 0, "y": 0, "buttons": 0}
	for tick in range(60):
		main._step_animation([{"x": 0, "y": 0, "buttons": 1 if tick == 0 else 0}, neutral])
		if not String(main.lab_info.get("advantage", "")).is_empty():
			break
	var text: String = String(main.lab_info.get("advantage", ""))
	_require(text.begins_with("命中"), "probe reports a hit advantage (%s)" % text)
	var value := int(text.get_slice(" ", 1))
	_require(value >= 2 and value <= 4, "light punch advantage %d is inside the +2..+4 band" % value)

func _require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
