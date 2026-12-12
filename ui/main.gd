extends Node2D
const Combat = preload("res://core/combat.gd")
const MatchFlow = preload("res://core/match_flow.gd")
const AI = preload("res://characters/ai.gd")
var game = Combat.new()
# Best-of-three wrapper for arcade / versus; null in training and the tutorial.
var flow = null
var over_animation := 0
var screen := "menu"
var mode := 0
const ROSTER = Combat.ROSTER
const BOSS_ID := "ember"
const BOSS_INDEX := 20
const SELECT_COLS := 5
const ARCADE_STAGES := 6
const Profile = preload("res://ui/input_profile.gd")
const FighterArt = preload("res://ui/fighter_art.gd")
const MatchReview = preload("res://ui/match_review.gd")
var art: RefCounted
var controls = Profile.new()
var review = MatchReview.new()
var selection := 0
var opponent_selection := 1
var selecting_player := 0
var difficulty := 1
var dummy_mode := 0
var arcade_stage := 0
var arcade_ladder: Array[int] = []
var arcade_cleared := false
var boss_unlocked := false
var show_bio := false
var progress_path := "user://progress.json"
var rival_table: Dictionary = {}
var intro_bubbles: Array[String] = ["", ""]
var speech_bubbles: Array[Dictionary] = [{"text": "", "until": 0}, {"text": "", "until": 0}]
var loss_summary: Dictionary = {}
var win_quote_text := ""
var session_wins := [0, 0]
var lab_info: Dictionary = {"move": "", "frames": "", "damage": 0, "combo_damage": 0, "advantage": ""}
var lab_inputs: Array[String] = []
var show_lab := true
# Frame-advantage probe for training: tick at which each side can act again.
var lab_probe: Dictionary = {}
const ACTIONABLE := ["idle", "walk", "crouch", "run", "prejump", "jump"]
var afterimages: Array = [[], []]
var show_moves := false
var move_reference: Dictionary = {}
var remap_player := 0
var remap_index := 0
var remapping := false
var pending_keys: Array = []
var settings_path := "user://controls.json"
var paused := false
var debug := false
var single_step := false
var recording: Array = []
var replay: Array = []
var replay_index := 0
var initial: Dictionary
var anim_frame := 0
var landing_frames := [-1, -1]
var was_running := [false, false]
var round_animation := 0
var last_counter_ann_tick := -999
var last_hit_move := ""
var fx = preload("res://ui/combat_fx.gd").new()
var audio = preload("res://ui/audio_director.gd").new()
var camera = preload("res://ui/fight_camera.gd").new()
var view = preload("res://ui/fight_view.gd").new()
var hud = preload("res://ui/hud.gd").new()
var post := ColorRect.new()
var display_font: Font
var number_font: Font
const POST_SHADER = preload("res://shaders/post.gdshader")
var flash := 0
var super_freeze := 0
var finisher_slowmo := 0
var cam_zoom := 1.0
var cam_focus := Vector2(640.0, 290.0)
var cam_left := 160.0
const VIEW_W := 960.0
const VIEW_H := 540.0
const SUPER_FREEZE := {"super": 12, "climax": 14}
const KO_SLOWMO := 30
var cam_target_side := -1
var gui_ticks := 0
var smoke := false
var smoke_driver
var showcase_index := -1
const Tutorial = preload("res://ui/tutorial.gd")
const FrontEnd = preload("res://ui/front_end.gd")
var tutorial = Tutorial.new()
var menu_choice := 0
var roster_data: Array[Dictionary] = []
var interface = FrontEnd.new()
var world := Node2D.new()
var stage = preload("res://ui/stage.gd").new()
var stage_ids: Array = []
var stage_choice := 0
const ARCADE_STAGE_ROTATION := ["harbor_night", "snow_bridge"]
const BOSS_STAGE := "foundry"
var reduce_fx := false
var infinite_meter := false
const INTRO_TICKS := 120
const INTRO_SKIPPABLE_AFTER := 20
var intro_ticks := 0
var notice := ""
var notice_until := 0
var replay_path := "user://replay-v%d.json" % Combat.REPLAY_VERSION

func _ready() -> void:
	art = FighterArt.new(ROSTER)
	stage_ids = preload("res://ui/stage.gd").list_ids()
	stage_choice = maxi(0, stage_ids.find("harbor_night"))
	stage.load_stage(stage_ids[stage_choice])
	for id in ROSTER:
		roster_data.append(JSON.parse_string(FileAccess.get_file_as_string("res://characters/%s.json" % id)))
	if FileAccess.file_exists("res://characters/ember.json"):
		roster_data.append(JSON.parse_string(FileAccess.get_file_as_string("res://characters/ember.json")))
	if FileAccess.file_exists("res://assets/lore_rivals.json"):
		rival_table = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lore_rivals.json"))
	add_child(audio)
	# Render world directly on the native 960x540 root viewport (eliminates 1-frame SubViewport copy latency)
	world.scale = Vector2.ONE
	world.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(world)
	world.add_child(view)
	view.setup(self)
	world.add_child(fx)
	# Post-process sits above the world; HUD and menus sit above it.
	var post_layer := CanvasLayer.new()
	post_layer.layer = 1
	add_child(post_layer)
	post.size = Vector2(VIEW_W, VIEW_H)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var post_material := ShaderMaterial.new()
	post_material.shader = POST_SHADER
	post.material = post_material
	post_layer.add_child(post)
	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 2
	add_child(hud_layer)
	interface.setup(self)
	_make_fonts()
	hud.setup(self, display_font, number_font)
	hud_layer.add_child(hud)
	var overlay := preload("res://ui/fight_view.gd").DrawLayer.new()
	overlay.painter = fx.draw_overlay
	hud_layer.add_child(overlay)
	fx.overlay = overlay
	hud_layer.add_child(interface)
	fx.set_font(interface.theme.default_font, display_font)
	_fit_window()
	initial = game.snapshot()
	if not DirAccess.dir_exists_absolute(OS.get_user_data_dir()):
		replay_path = "res://builds/replay-v%d.json" % Combat.REPLAY_VERSION
		settings_path = "res://builds/controls.json"
		progress_path = "res://builds/progress.json"
	controls.load_profile(settings_path)
	smoke = "--smoke" in OS.get_cmdline_user_args()
	if not smoke:
		_load_progress()
	if smoke:
		replay_path = "res://builds/smoke-replay-v%d.json" % Combat.REPLAY_VERSION
		_smoke_key(KEY_ENTER)
		smoke_driver = preload("res://ui/smoke_driver.gd").new(self)
		smoke_driver.begin.call_deferred()

func match_over() -> bool:
	return bool(flow.state.over) if flow != null else bool(game.state.over)

func match_winner() -> int:
	return int(flow.state.winner) if flow != null else int(game.state.winner)

func round_wins() -> Array:
	return flow.state.wins if flow != null else [0, 0]

func _sim_step(inputs: Array) -> void:
	if flow == null:
		game.step(inputs)
		return
	var before = flow.combat
	flow.step(inputs)
	if flow.combat != before:
		game = flow.combat
		_on_new_round()

func _sim_snapshot() -> Dictionary:
	return flow.snapshot() if flow != null else game.snapshot()

func _on_new_round() -> void:
	landing_frames = [-1, -1]
	was_running = [false, false]
	round_animation = 0
	afterimages = [[], []]
	finisher_slowmo = 0
	super_freeze = 0
	cam_target_side = -1
	var round_no: int = int(flow.state.round)
	var final_round: bool = flow.is_final_round()
	fx.show_banner("FINAL ROUND" if final_round else "ROUND %d" % round_no, Color("ffe28a"), 0, MatchFlow.READY_TICKS)
	audio.play_announcer("announcer-final" if final_round else "announcer-round2")

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if screen in ["fight", "tutorial"] and not paused and not show_moves and not remapping:
			controls.latch_key(event.physical_keycode)
		_unhandled_key_input(event)
		get_viewport().set_input_as_handled()

func fighter_id_at(idx: int) -> String:
	return BOSS_ID if idx == BOSS_INDEX else ROSTER[clampi(idx, 0, ROSTER.size() - 1)]

func fighter_index_of(id: String) -> int:
	return BOSS_INDEX if id == BOSS_ID else ROSTER.find(id)

func selectable_count() -> int:
	return 21 if boss_unlocked else 20

func _load_progress() -> void:
	if not FileAccess.file_exists(progress_path):
		return
	var val = JSON.parse_string(FileAccess.get_file_as_string(progress_path))
	if val is Dictionary:
		boss_unlocked = bool(val.get("boss_unlocked", false))

func _save_progress() -> void:
	if smoke or DisplayServer.get_name() == "headless":
		return
	var f := FileAccess.open(progress_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"boss_unlocked": boss_unlocked}))

func choose_mode(choice: int) -> void:
	controls.clear_latches()
	menu_choice = choice
	show_bio = false
	if choice == 0:
		tutorial = Tutorial.new()
		_start_lesson()
		return
	mode = choice - 1
	selecting_player = 0
	arcade_stage = 0
	arcade_cleared = false
	session_wins = [0, 0]
	screen = "select"
	art.retain([])

func choose_fighter(index: int) -> void:
	if index == BOSS_INDEX and not boss_unlocked:
		_notified("通关街机 6 战即可解锁「烬王 EMBER」！")
		return
	var current := opponent_selection if selecting_player == 1 else selection
	if index == current:
		_confirm_fighter()
	elif selecting_player == 0:
		selection = index
	else:
		opponent_selection = index

func _confirm_fighter() -> void:
	show_bio = false
	if mode == 0:
		arcade_ladder.clear()
		var base_sel: int = selection % ROSTER.size()
		for stage in range(ARCADE_STAGES - 1):
			var foe_idx: int = (base_sel + 1 + stage * 4) % ROSTER.size()
			if foe_idx == selection:
				foe_idx = (foe_idx + 1) % ROSTER.size()
			arcade_ladder.append(foe_idx)
		arcade_ladder.append(BOSS_INDEX)
		arcade_stage = 0
		arcade_cleared = false
		opponent_selection = arcade_ladder[0]
		_start()
	elif selecting_player == 0:
		selecting_player = 1
	else:
		session_wins = [0, 0]
		_start()

func _start_lesson() -> void:
	flow = null
	game = tutorial.restart()
	single_step = false
	paused = false
	screen = "tutorial"
	_reset_presentation()

func guide_direction() -> String:
	if screen in ["fight", "tutorial"] and game.state.fighters[0].facing < 0:
		return "↓ ↙ ←"
	return "↓ ↘ →"

func _notified(message: String) -> void:
	notice = message
	notice_until = gui_ticks + 180

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode
	if remapping:
		if key == KEY_ESCAPE:
			remapping = false
			return
		if key in pending_keys:
			return
		pending_keys.append(key)
		remap_index += 1
		if remap_index == Profile.DISPLAY_ORDER.size():
			for index in range(pending_keys.size()):
				controls.bindings[remap_player][Profile.DISPLAY_ORDER[index]] = pending_keys[index]
			remapping = false
			controls.save_profile(settings_path)
		return
	if key == KEY_F8:
		remap_player = 1 if event.shift_pressed else 0
		remap_index = 0
		pending_keys.clear()
		show_moves = false
		remapping = true
		return
	if key == KEY_F4 or (show_moves and key == KEY_ESCAPE):
		show_moves = not show_moves
		controls.clear_latches()
		if show_moves:
			var id := _reference_fighter()
			move_reference = JSON.parse_string(FileAccess.get_file_as_string("res://characters/%s.json" % id))
		return
	if show_moves:
		return
	if key == KEY_F7:
		difficulty = (difficulty + 1) % 3
	if key == KEY_F9:
		dummy_mode = (dummy_mode + 1) % 4
	if key == KEY_TAB and screen == "fight" and mode == 2:
		show_lab = not show_lab
		return
	if key == KEY_F11 and screen == "fight" and mode == 2:
		infinite_meter = not infinite_meter
		_start()
		_notified("无限气：开（训练场已重置）" if infinite_meter else "无限气：关（真实攒气扣气）")
		return
	if key == KEY_F1:
		debug = not debug
	if key == KEY_F10:
		reduce_fx = not reduce_fx
		fx.reduced = reduce_fx
		_notified("已减弱震动和闪光" if reduce_fx else "已恢复完整特效")
	if screen == "menu":
		if key in [KEY_DOWN, controls.bindings[0][3]]:
			menu_choice = (menu_choice + 1) % 4
		if key in [KEY_UP, controls.bindings[0][2]]:
			menu_choice = (menu_choice + 3) % 4
		if key == KEY_ENTER:
			choose_mode(menu_choice)
	elif screen == "select":
		if key == KEY_F2 or (show_bio and key == KEY_ESCAPE):
			show_bio = not show_bio
			return
		if show_bio:
			return
		if key in [KEY_BRACKETLEFT, KEY_BRACKETRIGHT] and mode in [1, 2]:
			cycle_stage(-1 if key == KEY_BRACKETLEFT else 1)
			return
		var total_slots := selectable_count()
		var delta := 0
		if key in [KEY_RIGHT, controls.bindings[0][1]]:
			delta = 1
		elif key in [KEY_LEFT, controls.bindings[0][0]]:
			delta = -1
		elif key in [KEY_DOWN, controls.bindings[0][3]]:
			delta = SELECT_COLS
		elif key in [KEY_UP, controls.bindings[0][2]]:
			delta = -SELECT_COLS
		elif key == KEY_TAB:
			delta = 7 + (gui_ticks % 13)
		if delta != 0:
			if selecting_player == 0:
				selection = posmod(selection + delta, total_slots)
			else:
				opponent_selection = posmod(opponent_selection + delta, total_slots)
		if key == KEY_ENTER:
			_confirm_fighter()
		if key == KEY_ESCAPE:
			if selecting_player == 1:
				selecting_player = 0
			else:
				screen = "menu"
	elif screen == "tutorial":
		if key == KEY_ESCAPE:
			screen = "menu"
		elif tutorial.done():
			if key == KEY_ENTER:
				choose_mode(1)
			elif key == KEY_T:
				choose_mode(3)
		elif key == KEY_R:
			_start_lesson()
		elif key == KEY_TAB or (key == KEY_ENTER and tutorial.passed()):
			tutorial.next()
			if not tutorial.done():
				_start_lesson()
	else:
		if key == KEY_ESCAPE:
			paused = not paused
			controls.clear_latches()
		if key == KEY_F2:
			paused = not paused
			controls.clear_latches()
		if key == KEY_F3:
			single_step = true
		if key == KEY_C and (paused or match_over() or mode == 2):
			paused = false
			arcade_cleared = false
			selecting_player = 0
			screen = "select"
			art.retain([])
			return
		if key == KEY_R:
			if arcade_cleared and not arcade_ladder.is_empty():
				arcade_stage = 0
				arcade_cleared = false
				opponent_selection = arcade_ladder[0]
			_start()
		if key == KEY_ENTER and match_over():
			if mode == 0:
				if arcade_cleared:
					arcade_cleared = false
					screen = "menu"
				elif match_winner() == 0:
					arcade_stage += 1
					if arcade_stage >= ARCADE_STAGES:
						arcade_cleared = true
						boss_unlocked = true
						_save_progress()
					else:
						opponent_selection = arcade_ladder[arcade_stage] if arcade_stage < arcade_ladder.size() else BOSS_INDEX
						_start()
				else:
					_start()
			elif mode == 1:
				_start()
		if key == KEY_F5:
			_save_replay()
		if key == KEY_F6:
			_load_replay()
		if key == KEY_Q and (paused or match_over()):
			paused = false
			arcade_cleared = false
			screen = "menu"

func _start() -> void:
	var options := {"training": mode == 2}
	if mode == 2:
		options["refill_meter"] = infinite_meter
		options["initial_meter"] = 3000 if infinite_meter else 0
	var id0 := fighter_id_at(selection)
	var id1 := fighter_id_at(opponent_selection)
	apply_stage(stage_for_match(id0, id1))
	if mode in [0, 1]:
		flow = MatchFlow.new([id0, id1], options)
		game = flow.combat
	else:
		flow = null
		game = Combat.new([id0, id1], options)
	initial = _sim_snapshot()
	recording.clear()
	replay.clear()
	replay_index = 0
	paused = false
	single_step = false
	_reset_presentation()
	over_animation = 0
	intro_bubbles = MatchReview.rival_lines(id0, id1, rival_table)
	screen = "fight"
	if mode != 2 and not smoke and DisplayServer.get_name() != "headless":
		intro_ticks = INTRO_TICKS
	if mode != 2:
		audio.play_announcer("announcer-round1")

func _reset_presentation() -> void:
	art.retain([String(game.state.fighters[0].id), String(game.state.fighters[1].id)])
	controls.clear_latches()
	review.reset()
	loss_summary.clear()
	win_quote_text = ""
	intro_bubbles = ["", ""]
	speech_bubbles = [{"text": "", "until": 0}, {"text": "", "until": 0}]
	intro_ticks = 0
	anim_frame = 0
	landing_frames = [-1, -1]
	was_running = [false, false]
	round_animation = 0
	flash = 0
	super_freeze = 0
	finisher_slowmo = 0
	last_counter_ann_tick = -999
	last_hit_move = ""
	cam_zoom = 1.0
	cam_focus = Vector2(640.0, 290.0)
	cam_left = 160.0
	cam_target_side = -1
	world.scale = Vector2.ONE
	world.position = Vector2.ZERO
	lab_info = {"move": "", "frames": "", "damage": 0, "combo_damage": 0, "advantage": ""}
	lab_inputs.clear()
	lab_probe.clear()
	afterimages = [[], []]
	fx.reset()
	view.reset()
	hud.reset()

func _update_camera(instant: bool = false) -> void:
	camera.update(self, instant)

func view_rect() -> Rect2:
	return Rect2(cam_left, 270.0 - VIEW_H * 0.5 / cam_zoom, VIEW_W / cam_zoom, VIEW_H / cam_zoom)

func _poll(p: int) -> Dictionary:
	return controls.sample(p)

func _dummy_input() -> Dictionary:
	if dummy_mode == 3:
		return AI.input_for(game.state, 1, difficulty, game.data)
	return {"x": -int(game.state.fighters[1].facing) if dummy_mode > 0 else 0, "y": 1 if dummy_mode == 2 else 0, "buttons": 0}

func _make_fonts() -> void:
	var system: Font = interface.theme.default_font
	var smiley: FontFile = load("res://assets/fonts/SmileySans-Oblique.ttf")
	smiley.fallbacks = [system]
	display_font = smiley
	var teko := FontVariation.new()
	teko.base_font = load("res://assets/fonts/Teko-Variable.ttf")
	teko.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
	teko.fallbacks = [smiley]
	number_font = teko

# Largest standard 16:9 window that fits the screen (smoke runs stay at 720p).
func _fit_window() -> void:
	if DisplayServer.get_name() == "headless" or smoke or "--smoke" in OS.get_cmdline_user_args():
		return
	var usable := DisplayServer.screen_get_usable_rect()
	for candidate in [Vector2i(1920, 1080), Vector2i(1600, 900), Vector2i(1280, 720)]:
		if candidate.x <= int(usable.size.x * 0.94) and candidate.y <= int(usable.size.y * 0.92):
			DisplayServer.window_set_size(candidate)
			DisplayServer.window_set_position(usable.position + (usable.size - candidate) / 2)
			return

func _tick_fx() -> void:
	fx.tick()
	view.tick()

# Arcade rotates stages, the boss always fights in the foundry, versus and
# training use the stage picked on the select screen ([ and ]).
func stage_for_match(id0: String, id1: String) -> String:
	if id0 == BOSS_ID or id1 == BOSS_ID:
		return BOSS_STAGE
	if mode == 0:
		return ARCADE_STAGE_ROTATION[arcade_stage % ARCADE_STAGE_ROTATION.size()]
	return String(stage_ids[clampi(stage_choice, 0, stage_ids.size() - 1)])

func apply_stage(stage_id: String) -> void:
	if stage.id != stage_id:
		stage.load_stage(stage_id)
	view.light = stage.light()

func cycle_stage(step: int) -> void:
	stage_choice = posmod(stage_choice + step, stage_ids.size())
	apply_stage(String(stage_ids[stage_choice]))

func _update_post() -> void:
	var material: ShaderMaterial = post.material
	var grade: Dictionary = stage.post()
	material.set_shader_parameter("tint", Vector3(grade.tint.r, grade.tint.g, grade.tint.b))
	material.set_shader_parameter("saturation", grade.saturation)
	material.set_shader_parameter("contrast", grade.contrast)
	var calm: bool = reduce_fx or screen not in ["fight", "tutorial"]
	var freeze := 0.0 if calm else (0.5 if super_freeze > 0 or view.super_tier() > 0 else 0.0)
	material.set_shader_parameter("desaturate", freeze)
	material.set_shader_parameter("aberration", 0.0 if calm else float(finisher_slowmo) / float(KO_SLOWMO))
	material.set_shader_parameter("vignette", 0.18 if calm else 0.30)

func _physics_process(_delta: float) -> void:
	gui_ticks += 1
	fx.visible = screen in ["fight", "tutorial"] and not show_moves and not remapping
	if not paused:
		_tick_fx()
		hud.tick()
	if flash > 0:
		flash -= 1
	if showcase_index >= 0:
		_update_camera(true)
		_refresh_view()
		return
	if super_freeze > 0 and not smoke and not paused and not show_moves and not remapping:
		super_freeze -= 1
		anim_frame += 1
		_update_camera()
		_refresh_view()
		return
	if intro_ticks > 0 and screen == "fight" and not paused and not show_moves and not remapping:
		intro_ticks -= 1
		anim_frame += 1
		var skip_pressed: bool = (controls.sample(0).buttons | controls.sample(1).buttons) != 0
		if INTRO_TICKS - intro_ticks > INTRO_SKIPPABLE_AFTER and skip_pressed:
			intro_ticks = 0
		if intro_ticks == 0:
			controls.clear_latches()
		_update_camera()
		_refresh_view()
		return
	if finisher_slowmo > 0 and not smoke and not paused and not show_moves and not remapping and DisplayServer.get_name() != "headless":
		finisher_slowmo -= 1
		if finisher_slowmo % 2 != 0:
			_update_camera()
			_refresh_view()
			return
	if screen == "tutorial":
		if game.state.over:
			round_animation += 1
		elif not show_moves and not remapping and not tutorial.done() and not tutorial.passed():
			_step_lesson(_poll(0))
	if screen == "fight" and not show_moves and not remapping and (not paused or single_step):
		single_step = false
		if match_over():
			round_animation += 1
			over_animation += 1
			if over_animation == 1:
				var winner: int = match_winner()
				if mode == 1 and winner in [0, 1]:
					session_wins[winner] += 1
				if mode == 0 and winner == 0:
					if arcade_stage + 1 >= ARCADE_STAGES:
						arcade_cleared = true
						boss_unlocked = true
						_save_progress()
				if winner in [0, 1]:
					var win_i: int = winner
					var lose_i: int = 1 - win_i
					var w_quotes: Array = game.data[win_i].get("win_quotes", [])
					if not w_quotes.is_empty():
						win_quote_text = String(w_quotes[(int(game.state.tick) + win_i) % w_quotes.size()])
					if (mode == 0 and win_i == 1) or mode == 1:
						loss_summary = review.summarize(lose_i, game.data[win_i], game.state)
					var win_f: Dictionary = game.state.fighters[win_i]
					if int(win_f.hp) >= int(win_f.max_hp):
						fx.show_banner("PERFECT!!", Color("ffe878"), win_i, 80)
			_update_camera()
			_refresh_view()
			if smoke and over_animation == 48:
				smoke_driver.capture("result")
				print("ROUND_ART_OK winner=", match_winner(), " rounds=", flow.state.results if flow != null else [])
				smoke_driver.showcase()
			return
		var inputs: Array
		if not replay.is_empty():
			if replay_index >= replay.size():
				paused = true
				_update_camera()
				_refresh_view()
				return
			inputs = replay[replay_index]
			replay_index += 1
		else:
			inputs = [_poll(0), _poll(1) if mode == 1 else (AI.input_for(game.state, 1, difficulty, game.data) if mode == 0 else _dummy_input())]
			if smoke:
				inputs = [AI.input_for(game.state, 0), AI.input_for(game.state, 1)]
			recording.append(inputs.duplicate(true))
		_step_animation(inputs)
		_play_events()
		if game.state.over:
			round_animation += 1
	_update_camera()
	_refresh_view()
	if smoke:
		smoke_driver.tick()

func _refresh_view() -> void:
	view.redraw()
	_update_post()
	interface.refresh()

func _step_lesson(input: Dictionary) -> void:
	var previous: String = tutorial.target()
	_step_animation([input, tutorial.opponent(game.state, game.data)])
	tutorial.observe(game.state, game.events)
	_play_events()
	if (previous == "special" and tutorial.target() == "special_alt") or (previous == "throw" and tutorial.target() == "tech"):
		game = tutorial.restart(false)
		_reset_presentation()

func _play_events() -> void:
	for event in game.events:
		var target: int = clampi(int(event.get("target", 0)), 0, 1)
		var at: Vector2 = Vector2(float(event.x), float(event.y)) if event.has("x") and event.has("y") else game.hurtbox(target).get_center()
		fx.emit(event, at)
		view.on_event(event, at)
		var sound: String = event.type
		var ev_move: String = String(event.get("move", ""))
		var is_flurry: bool = bool(event.get("flurry", false))
		if event.type == "roll_start" or event.type == "backdash_start":
			sound = "roll" if event.type == "roll_start" else "dash"
		elif event.type == "wave_release":
			sound = "wave"
		elif event.type in ["wave_clash", "wave_erase", "mirror_counter", "armor_absorb"]:
			sound = "shield" if event.type in ["wave_erase", "armor_absorb"] else "heavy-hit"
		elif event.type == "boss_phase2":
			sound = "climax"
		elif event.type == "throw_start":
			sound = "heavy-hit"
			var att_i: int = int(event.get("attacker", 0))
			audio.play_voice(att_i, "vo-%s-heavy" % audio.persona(String(game.state.fighters[att_i].id)))
		elif event.type == "hit":
			last_hit_move = ev_move
			if int(event.get("damage", 0)) >= 55 or ev_move in ["super", "climax"]:
				sound = "heavy-hit"
			var victim: Dictionary = game.state.fighters[target]
			var attacker: Dictionary = game.state.fighters[1 - target]
			if bool(event.get("counter", false)) and gui_ticks - last_counter_ann_tick > 90:
				last_counter_ann_tick = gui_ticks
				audio.play_announcer("announcer-counter")
			if int(victim.hp) > 0 and (int(victim.combo) % 3 == 1):
				audio.play_voice(target, "vo-%s-hit" % audio.persona(String(victim.id)))
		if event.type == "round_end":
			var mid_x := (float(game.state.fighters[0].x) + float(game.state.fighters[1].x)) * 0.005
			fx.trigger_impact_flash(Vector2(mid_x, 330.0), 6)
			if bool(event.get("double_ko", false)):
				fx.show_banner("DOUBLE KO!!", Color("ff6688"), 0, 88)
			var f0_end: Dictionary = game.state.fighters[0]
			var f1_end: Dictionary = game.state.fighters[1]
			var decisive: bool = flow == null or int(round_wins()[0]) >= MatchFlow.WINS_NEEDED or int(round_wins()[1]) >= MatchFlow.WINS_NEEDED
			if int(f0_end.hp) <= 0 or int(f1_end.hp) <= 0:
				if decisive and not smoke and not reduce_fx and DisplayServer.get_name() != "headless":
					finisher_slowmo = KO_SLOWMO
				var loser_idx: int = 0 if int(f0_end.hp) <= 0 else 1
				var winner_idx: int = 1 - loser_idx
				audio.play_voice(loser_idx, "vo-%s-ko" % audio.persona(String(game.state.fighters[loser_idx].id)))
				if last_hit_move in ["super", "climax"]:
					audio.play_announcer("announcer-circuit-break")
				elif int(game.state.fighters[winner_idx].hp) >= int(game.state.fighters[winner_idx].max_hp):
					audio.play_announcer("announcer-perfect")
				else:
					audio.play_announcer("announcer-ko")
			else:
				audio.play_announcer("announcer-timeover")
		if event.type == "move_start":
			var caster: Dictionary = game.state.fighters[target]
			var fid: String = caster.id
			var persona: String = audio.persona(fid)
			var roster_idx: int = fighter_index_of(fid)
			var cut_tex: Texture2D = art.roster_portraits
			var cut_reg: Rect2 = art.roster_portrait_region(roster_idx)
			var caster_chest := Vector2(float(caster.x) / 100.0, 336.0 + float(caster.y) / 100.0)
			var glint_col: Color = art.accent(fid)
			var heavy_glint: bool = ev_move in ["c", "d", "crouch_c", "crouch_d", "air_c", "special", "special_alt", "special_3", "super", "climax"]
			view.startup_glint(caster_chest + Vector2(24.0 * int(caster.facing), -4.0), glint_col, heavy_glint)
			if ev_move == "climax":
				sound = "climax"
				if not is_flurry:
					audio.play_voice(target, "vo-%s-climax" % persona)
					var cname: String = String(game.data[target].moves.climax.name)
					fx.trigger_cutin(target, cut_tex, cut_reg, "★★ 满能奥义 · " + cname, 2, art.accent(fid))
					fx.trigger_super_flash(caster_chest, art.accent(fid), 2)
					cam_target_side = target
					if not smoke and not reduce_fx:
						super_freeze = SUPER_FREEZE.climax
				view.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), true)
				flash = 10
			elif ev_move == "super":
				sound = "climax" if fid == BOSS_ID else ("%s-super" % fid)
				if not is_flurry:
					audio.play_voice(target, "vo-%s-super" % persona)
					var sname: String = String(game.data[target].moves.super.name)
					fx.trigger_cutin(target, cut_tex, cut_reg, "★ 超必杀 · " + sname, 1, art.accent(fid))
					fx.trigger_super_flash(caster_chest, art.accent(fid), 1)
					cam_target_side = target
					if not smoke and not reduce_fx:
						super_freeze = SUPER_FREEZE.super
				view.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), true)
				flash = 7
			elif ev_move in ["special", "special_alt", "special_3"]:
				if fid == BOSS_ID or ev_move == "special_3":
					sound = "flame-pulse"
				else:
					sound = "flurry-rush" if is_flurry else ("%s-%s" % [fid, ev_move])
				if not is_flurry:
					audio.play_voice(target, "vo-%s-special" % persona)
				view.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), false)
			elif ev_move in ["b", "d", "crouch_b", "crouch_d"]:
				sound = "swing-kick"
				if ev_move in ["d", "crouch_d"] and (int(game.state.tick) + target) % 2 == 0:
					audio.play_voice(target, "vo-%s-heavy" % persona)
				elif ev_move in ["b", "crouch_b"] and (int(game.state.tick) + target) % 3 == 0:
					audio.play_voice(target, "vo-%s-light" % persona)
				if ev_move == "crouch_d":
					view.spawn_dust(Vector2(caster_chest.x, 420.0), int(caster.facing), true)
			elif ev_move in ["c", "crouch_c", "air_c", "throw"]:
				sound = "swing-heavy"
				if (int(game.state.tick) + target) % 2 == 0:
					audio.play_voice(target, "vo-%s-heavy" % persona)
			elif ev_move in ["a", "crouch_a", "air_a"]:
				sound = "swing-light"
				if (int(game.state.tick) + target) % 3 == 0:
					audio.play_voice(target, "vo-%s-light" % persona)
		var play_now: bool = sound in [
			"hit", "block", "shield", "roll", "heavy-hit", "wave", "climax", "combo-end",
			"swing-light", "swing-heavy", "swing-kick", "dash", "flurry-rush", "flame-pulse",
		] or (ev_move in ["special", "special_alt", "super"] and event.type == "move_start" and String(game.state.fighters[target].id) != BOSS_ID)
		if play_now:
			var path := "res://assets/%s.wav" % sound if sound in ["hit", "block"] else "res://assets/audio/%s.wav" % sound
			audio.play_sfx(path)
			if event.type in ["hit", "block", "shield"]:
				flash = maxi(flash, 5)

func _observe_lab_event(event: Dictionary) -> void:
	var etype: String = String(event.get("type", ""))
	if etype == "move_start" and int(event.get("target", -1)) == 0:
		var mname: String = String(event.get("move", ""))
		if game.data[0].moves.has(mname):
			var m: Dictionary = game.data[0].moves[mname]
			lab_info.move = String(m.get("name", mname))
			lab_info.frames = "启动%df · 持续%df · 收招%df" % [int(m.startup), int(m.active), int(m.recovery)]
	if etype in ["hit", "block"] and int(event.get("target", -1)) == 1:
		lab_probe = {"att": -1, "def": -1, "kind": "命中" if etype == "hit" else "被防"}
	if etype == "hit" and int(event.get("target", -1)) == 1:
		var dmg: int = int(event.get("damage", 0))
		lab_info.damage = dmg
		if int(game.state.fighters[1].combo) <= 1:
			lab_info.combo_damage = dmg
		else:
			lab_info.combo_damage = int(lab_info.combo_damage) + dmg

# Advantage = frames until the defender can act minus frames until the attacker can.
func _probe_advantage() -> void:
	if lab_probe.is_empty():
		return
	var tick: int = int(game.state.tick)
	var keys := ["att", "def"]
	for side in range(2):
		var f: Dictionary = game.state.fighters[side]
		if int(lab_probe[keys[side]]) < 0 and String(f.state) in ACTIONABLE:
			lab_probe[keys[side]] = tick
	if int(lab_probe.att) >= 0 and int(lab_probe["def"]) >= 0:
		var adv: int = int(lab_probe["def"]) - int(lab_probe.att)
		lab_info.advantage = "%s %s%d" % [lab_probe.kind, "+" if adv > 0 else "", adv]
		lab_probe.clear()
	elif int(lab_probe.att) >= 0 and tick - int(lab_probe.att) > 90:
		lab_info.advantage = "%s 击倒" % lab_probe.kind
		lab_probe.clear()

func _record_lab_input(inp: Dictionary) -> void:
	var x: int = int(inp.get("x", 0))
	var y: int = int(inp.get("y", 0))
	var btns: int = int(inp.get("buttons", 0))
	if x == 0 and y == 0 and btns == 0:
		return
	var arrows := ["↖", "↑", "↗", "←", "", "→", "↙", "↓", "↘"]
	var token: String = arrows[(y + 1) * 3 + (x + 1)]
	var btn_names := ["U", "J", "I", "K"]
	for b in range(4):
		if (btns & (1 << b)) != 0:
			token += ("+" if not token.is_empty() else "") + btn_names[b]
	if token.is_empty():
		return
	if lab_inputs.is_empty() or lab_inputs[-1] != token:
		lab_inputs.append(token)
		if lab_inputs.size() > 12:
			lab_inputs.pop_front()

func _step_animation(inputs: Array) -> void:
	var players: Array = game.state.fighters
	var was_airborne := [players[0].y < 0, players[1].y < 0]
	var advances: bool = game.state.hitstop == 0
	if mode == 2 and not inputs.is_empty():
		_record_lab_input(inputs[0])
	_sim_step(inputs)
	players = game.state.fighters
	review.observe(game.state, game.events)
	if mode == 2:
		for event in game.events:
			_observe_lab_event(event)
		_probe_advantage()
	if not advances:
		return
	anim_frame += 1
	for index in range(2):
		var f: Dictionary = players[index]
		if was_airborne[index] and f.y == 0:
			landing_frames[index] = 0
		elif landing_frames[index] >= 0:
			landing_frames[index] += 1
			if landing_frames[index] >= 6 or f.y < 0:
				landing_frames[index] = -1
		var now_running: bool = f.state == "run"
		if now_running and not was_running[index]:
			audio.play_sfx("res://assets/audio/dash.wav")
			view.spawn_dust(Vector2(float(f.x) / 100.0, 420.0), -int(f.facing), false)
		was_running[index] = now_running
		var fm: String = String(f.move)
		var flashy: bool = (f.state == "attack" and fm in ["special", "special_alt", "special_3", "super", "climax"]) or f.state == "backdash" or now_running or (int(f.get("phase", 1)) >= 2)
		if flashy:
			var trail: Array = afterimages[index]
			trail.append({
				"pos": Vector2(float(f.x) / 100.0, 420.0 + float(f.y) / 100.0),
				"facing": int(f.facing),
				"pose": art.combat_pose(f, game.data[index].moves, anim_frame, landing_frames[index]),
			})
			if trail.size() > 6:
				trail.pop_front()
		elif not afterimages[index].is_empty():
			afterimages[index].pop_front()

func _smoke_key(key: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	_unhandled_key_input(event)

func _save_replay() -> void:
	var file := FileAccess.open(replay_path, FileAccess.WRITE)
	if file == null:
		push_warning("Replay save failed: " + str(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({"version": Combat.REPLAY_VERSION, "flow": flow != null, "initial": initial, "inputs": recording}))

func _load_replay() -> void:
	if not FileAccess.file_exists(replay_path):
		_notified("暂无本版录像")
		return
	var value = JSON.parse_string(FileAccess.get_file_as_string(replay_path))
	if not value is Dictionary or value.get("version") != Combat.REPLAY_VERSION or not value.get("initial") is Dictionary or not value.get("inputs") is Array:
		_notified("无法读取录像（旧版录像不能在本版播放）")
		return
	if bool(value.get("flow", false)):
		flow = MatchFlow.new()
		flow.restore(value.initial)
		game = flow.combat
	else:
		flow = null
		game.restore(value.initial)
	replay = value.inputs
	replay_index = 0
	paused = false
	over_animation = 0
	_reset_presentation()

func _super_tier_in_progress() -> int:
	return view.super_tier()

func _reference_fighter() -> String:
	if screen in ["fight", "tutorial"]:
		return game.state.fighters[0].id
	return fighter_id_at(opponent_selection if screen == "select" and selecting_player == 1 else selection)
