extends Node2D
const Combat = preload("res://core/combat.gd")
const AI = preload("res://characters/ai.gd")
var game = Combat.new()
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
const MUTATOR_NAMES := {
	"none": "",
	"hyper_meter": "擂台异变 · 狂热充能 (攒气×1.5)",
	"rage_comeback": "擂台异变 · 残血根性 (≤30%血 攻×1.35)",
	"moon_dojo": "擂台异变 · 月球道馆 (低重力浮空)",
	"turbo": "擂台异变 · 极速对决 (移速×1.25)",
	"hot_start": "擂台异变 · 一触即发 (开局2格气)",
}
const SKIN_TINTS := [Color.WHITE, Color(1.22, 0.96, 0.62), Color(0.76, 1.06, 1.28)]
const SKIN_LABELS := ["原色", "暗金", "赛博"]
const KONAMI_SEQ := [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT]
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
var secret_unlocked := false
var chaos_mode := true
var show_bio := false
var skin_mode: Array[int] = [0, 0]
var konami_buf: Array[int] = []
var arcade_bonus_meter := 0
var arcade_had_perfect := false
var arcade_had_taunt := false
var arcade_max_combo := 0
var challenger_triggered := false
var is_challenger_match := false
var progress_path := "user://progress.json"
var rival_table: Dictionary = {}
var intro_bubbles: Array[String] = ["", ""]
var speech_bubbles: Array[Dictionary] = [{"text": "", "until": 0}, {"text": "", "until": 0}]
var loss_summary: Dictionary = {}
var win_quote_text := ""
var cap_particle: Dictionary = {}
var confetti: Array[Dictionary] = []
var session_wins := [0, 0]
var lab_info: Dictionary = {"move": "", "frames": "", "damage": 0, "combo_damage": 0}
var lab_inputs: Array[String] = []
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
const PERSONAS := {
	"cinder": "mh", "akira": "mh", "kofi": "mh",
	"atlas": "mb", "dae": "mb", "amadou": "mb", "ren": "mb",
	"jin": "mf", "rafa": "mf", "mateo": "mf",
	"nox": "md", "tariq": "md", "ember": "md",
	"suri": "ff", "mei": "ff", "olga": "ff", "luana": "ff",
	"vale": "fs", "ayu": "fs", "celine": "fs", "bianca": "fs",
}
const FEMALE_IDS := ["vale", "suri", "mei", "ayu", "celine", "bianca", "luana", "olga"]
var anim_frame := 0
var landing_frames := [-1, -1]
var was_running := [false, false]
var round_animation := 0
var announcer_player := AudioStreamPlayer.new()
var voice_players: Array[AudioStreamPlayer] = []
var sfx_pool: Array[AudioStreamPlayer] = []
var sfx_cursor := 0
var sfx_cache: Dictionary = {}
var last_counter_ann_tick := -999
var last_hit_move := ""
var fx = preload("res://ui/combat_fx.gd").new()
var flash := 0
var super_freeze := 0
var finisher_slowmo := 0
var cam_zoom := 1.0
var cam_focus := Vector2(480.0, 290.0)
var cam_target_side := -1
var gui_ticks := 0
var smoke := false
var smoke_frames := 0
var showcase_index := -1
const SHOWCASES := [
	["super", ["vale", "atlas"], [408, 562], true, 6],
	["wave", ["nox", "cinder"], [365, 690], true, 17],
	["spin", ["vale", "atlas"], [392, 542], false, 12],
	["launcher", ["cinder", "vale"], [395, 444], false, 10],
	["roll", ["vale", "atlas"], [398, 450], false, 14],
	["crouch-punch", ["atlas", "cinder"], [397, 486], false, 15],
	["air-punch", ["cinder", "atlas"], [397, 481], false, 9],
	["style-cinder", ["cinder", "atlas"], [395, 470], false, 10],
	["style-vale", ["vale", "cinder"], [395, 465], false, 8],
	["style-atlas", ["atlas", "vale"], [395, 475], false, 13],
	["style-nox", ["nox", "cinder"], [380, 525], false, 14],
	["style-bianca", ["bianca", "cinder"], [385, 505], false, 14],
	["tariq-wave", ["tariq", "atlas"], [365, 610], false, 17],
	["climax", ["vale", "atlas"], [404, 462], false, 11],
	["combo-ender", ["cinder", "vale"], [400, 444], false, 0],
	["crouch-sweep", ["cinder", "vale"], [400, 466], false, 12],
	["heavy-kick", ["cinder", "vale"], [400, 456], false, 18],
	["tatsumaki-genei", ["cinder", "vale"], [365, 480], false, 0],
	["orochinagi", ["cinder", "atlas"], [350, 520], false, 0],
	["yaotome", ["akira", "cinder"], [360, 495], false, 0],
	["kof-geyser", ["cinder", "atlas"], [360, 520], true, 16],
	["kof-raikoken", ["rafa", "cinder"], [385, 480], false, 0],
	["kof-clone", ["bianca", "cinder"], [375, 515], false, 13],
	["kof-tornado", ["suri", "atlas"], [360, 610], false, 16],
	["kofi-toss", ["kofi", "atlas"], [400, 456], false, 30],
	["ren-roll", ["ren", "cinder"], [360, 418], false, 20],
	["dae-swing", ["dae", "jin"], [440, 498], false, 20],
	["mateo-ride", ["mateo", "atlas"], [400, 456], false, 20],
	["cinder-ranged", ["cinder", "nox"], [365, 620], false, 16],
	["backdash", ["vale", "atlas"], [440, 500], false, 10],
	["boss-phase2", ["cinder", "ember"], [420, 468], false, 6],
	["rival-drop", ["akira", "ayu"], [350, 610], false, 20],
]
var smoke_started := false
const Tutorial = preload("res://ui/tutorial.gd")
const FrontEnd = preload("res://ui/front_end.gd")
var tutorial = Tutorial.new()
var menu_choice := 0
var roster_data: Array[Dictionary] = []
var interface = FrontEnd.new()
var world := Node2D.new()
var stage_art: Texture2D
var reduce_fx := false
var infinite_meter := false
const INTRO_TICKS := 90
var intro_ticks := 0
var notice := ""
var notice_until := 0
var replay_path := "user://replay-v%d.json" % Combat.REPLAY_VERSION

func _ready() -> void:
	art = FighterArt.new(ROSTER)
	stage_art = load("res://assets/harbor-night.png")
	for id in ROSTER:
		roster_data.append(JSON.parse_string(FileAccess.get_file_as_string("res://characters/%s.json" % id)))
	if FileAccess.file_exists("res://characters/ember.json"):
		roster_data.append(JSON.parse_string(FileAccess.get_file_as_string("res://characters/ember.json")))
	if FileAccess.file_exists("res://assets/lore_rivals.json"):
		rival_table = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lore_rivals.json"))
	announcer_player.volume_db = 2.0
	add_child(announcer_player)
	for _v in range(2):
		var vp := AudioStreamPlayer.new()
		vp.volume_db = 1.5
		add_child(vp)
		voice_players.append(vp)
	for _i in range(6):
		var ap := AudioStreamPlayer.new()
		ap.volume_db = -1.5
		add_child(ap)
		sfx_pool.append(ap)
	_preload_audio()
	# Render world directly on the native 960x540 root viewport (eliminates 1-frame SubViewport copy latency)
	world.scale = Vector2.ONE
	world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(world)
	world.draw.connect(_draw_world)
	world.add_child(fx)
	add_child(interface)
	interface.setup(self)
	fx.set_font(interface.theme.default_font)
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
		call_deferred("_smoke_begin")

func _preload_audio() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for p: String in ["res://assets/hit.wav", "res://assets/block.wav"]:
		if ResourceLoader.exists(p):
			sfx_cache[p] = load(p)
	var dir := DirAccess.open("res://assets/audio")
	if dir != null:
		dir.list_dir_begin()
		var fname := dir.get_next()
		while not fname.is_empty():
			if fname.ends_with(".wav"):
				var full := "res://assets/audio/" + fname
				sfx_cache[full] = load(full)
			fname = dir.get_next()
		dir.list_dir_end()

func _play_sfx(path: String) -> void:
	if DisplayServer.get_name() == "headless" or sfx_pool.is_empty():
		return
	var stream: AudioStream = _get_audio(path)
	if stream == null:
		return
	var ch: AudioStreamPlayer = sfx_pool[sfx_cursor % sfx_pool.size()]
	sfx_cursor = (sfx_cursor + 1) % sfx_pool.size()
	ch.stream = stream
	ch.play()

func _get_audio(path: String) -> AudioStream:
	var stream: AudioStream = sfx_cache.get(path)
	if stream == null and ResourceLoader.exists(path):
		stream = load(path)
		sfx_cache[path] = stream
	return stream

func _play_announcer(cue: String) -> void:
	if DisplayServer.get_name() == "headless" or smoke:
		return
	var stream: AudioStream = _get_audio("res://assets/audio/%s.wav" % cue)
	if stream != null:
		announcer_player.stream = stream
		announcer_player.play()

func _play_voice(fighter_idx: int, cue: String) -> void:
	if DisplayServer.get_name() == "headless" or smoke or voice_players.is_empty():
		return
	var stream: AudioStream = _get_audio("res://assets/audio/%s.wav" % cue)
	if stream != null:
		var vp: AudioStreamPlayer = voice_players[clampi(fighter_idx, 0, voice_players.size() - 1)]
		vp.stream = stream
		vp.play()

func _voice_persona(fid: String) -> String:
	return String(PERSONAS.get(fid, "mh"))

func _gender_suffix(fid: String) -> String:
	return "-f" if fid in FEMALE_IDS else "-m"

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if screen in ["fight", "tutorial"] and not paused and not show_moves and not remapping:
			var allow_cheat: bool = screen == "fight" and not game.state.over
			controls.latch_key(event.physical_keycode, allow_cheat)
		_unhandled_key_input(event)
		get_viewport().set_input_as_handled()

func fighter_id_at(idx: int) -> String:
	return BOSS_ID if idx == BOSS_INDEX else ROSTER[clampi(idx, 0, ROSTER.size() - 1)]

func fighter_index_of(id: String) -> int:
	return BOSS_INDEX if id == BOSS_ID else ROSTER.find(id)

func selectable_count() -> int:
	return 21 if (boss_unlocked or secret_unlocked) else 20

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
	arcade_bonus_meter = 0
	arcade_had_perfect = false
	arcade_had_taunt = false
	arcade_max_combo = 0
	challenger_triggered = false
	is_challenger_match = false
	session_wins = [0, 0]
	screen = "select"

func choose_fighter(index: int) -> void:
	if index == BOSS_INDEX and not (boss_unlocked or secret_unlocked):
		_notified("通关街机 6 战即可解锁「烬王 EMBER」！（或在选角输入 ↑↑↓↓←→ 试用）")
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
		arcade_bonus_meter = 0
		arcade_had_perfect = false
		arcade_had_taunt = false
		arcade_max_combo = 0
		challenger_triggered = false
		is_challenger_match = false
		opponent_selection = arcade_ladder[0]
		_start()
	elif selecting_player == 0:
		selecting_player = 1
	else:
		session_wins = [0, 0]
		_start()

func _start_lesson() -> void:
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
	if key == KEY_F12:
		chaos_mode = not chaos_mode
		_notified("趣味乱斗：开（含异变 / 空投 / 暴击 / 乱入）" if chaos_mode else "纯竞技模式：关（零随机事件）")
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
		# Konami secret code: UP UP DOWN DOWN LEFT RIGHT -> unlock Boss trial + alt skins!
		var k_dir := 0
		if key in [KEY_UP, controls.bindings[0][2]]: k_dir = KEY_UP
		elif key in [KEY_DOWN, controls.bindings[0][3]]: k_dir = KEY_DOWN
		elif key in [KEY_LEFT, controls.bindings[0][0]]: k_dir = KEY_LEFT
		elif key in [KEY_RIGHT, controls.bindings[0][1]]: k_dir = KEY_RIGHT
		if k_dir != 0:
			konami_buf.append(k_dir)
			if konami_buf.size() > KONAMI_SEQ.size():
				konami_buf.pop_front()
			if konami_buf == KONAMI_SEQ and not secret_unlocked:
				secret_unlocked = true
				_notified("SECRET UNLOCKED! 已临时解锁「烬王 EMBER」与全员 V 键异色皮肤！")
				_play_sfx("res://assets/audio/climax.wav")
		if key == KEY_V and (secret_unlocked or boss_unlocked):
			skin_mode[selecting_player] = (skin_mode[selecting_player] + 1) % SKIN_TINTS.size()
			_notified("%dP 配色切换：%s" % [selecting_player + 1, SKIN_LABELS[skin_mode[selecting_player]]])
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
		if key == KEY_C and (paused or game.state.over or mode == 2):
			paused = false
			arcade_cleared = false
			selecting_player = 0
			screen = "select"
			return
		if key == KEY_R:
			if arcade_cleared and not arcade_ladder.is_empty():
				arcade_stage = 0
				arcade_cleared = false
				opponent_selection = arcade_ladder[0]
			_start()
		if key == KEY_ENTER and game.state.over:
			if mode == 0:
				if arcade_cleared:
					arcade_cleared = false
					screen = "menu"
				elif game.state.winner == 0:
					if is_challenger_match:
						is_challenger_match = false
						arcade_bonus_meter = 3000
						arcade_stage += 1
						opponent_selection = arcade_ladder[arcade_stage] if arcade_stage < arcade_ladder.size() else BOSS_INDEX
						_start()
					else:
						# Check for secret Golden Challenger after Stage 3 (arcade_stage == 2 -> 3)
						var can_challenge: bool = arcade_stage == 2 and chaos_mode and not challenger_triggered and not smoke and DisplayServer.get_name() != "headless"
						var earned_challenge: bool = arcade_had_perfect or arcade_had_taunt or arcade_max_combo >= 8 or (randi() % 4 == 0)
						if can_challenge and earned_challenge:
							challenger_triggered = true
							is_challenger_match = true
							opponent_selection = (selection + 3 + (randi() % 11)) % ROSTER.size()
							if opponent_selection == selection:
								opponent_selection = (opponent_selection + 1) % ROSTER.size()
							_start()
							fx.show_banner("⚠ 神秘乱入！黄金暴走挑战者！", Color("ffe466"), 1, 90)
							_notified("⚠ 神秘乱入！击败黄金挑战者，下一战开局满能 3000！")
						else:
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
		if key == KEY_Q and (paused or game.state.over):
			paused = false
			arcade_cleared = false
			screen = "menu"

func _start() -> void:
	var options := {"training": mode == 2}
	if mode == 2:
		options["refill_meter"] = infinite_meter
		options["initial_meter"] = 3000 if infinite_meter else 0
	elif chaos_mode and not smoke and DisplayServer.get_name() != "headless":
		options["seed"] = (randi() & 0x7fffffff) | 1
		options["chaos"] = true
	if mode == 0 and arcade_bonus_meter > 0:
		options["initial_meter_p1"] = arcade_bonus_meter
		arcade_bonus_meter = 0
	if is_challenger_match:
		options["bonus_hp_p2"] = 100
		options["dmg_mult_p2"] = 108
		options["challenger"] = true
	var id0 := fighter_id_at(selection)
	var id1 := fighter_id_at(opponent_selection)
	game = Combat.new([id0, id1], options)
	initial = game.snapshot()
	recording.clear()
	replay.clear()
	replay_index = 0
	paused = false
	single_step = false
	_reset_presentation()
	intro_bubbles = MatchReview.rival_lines(id0, id1, rival_table)
	screen = "fight"
	if mode != 2 and not smoke and DisplayServer.get_name() != "headless":
		intro_ticks = INTRO_TICKS
	if mode != 2:
		var mut: String = String(game.state.get("mutator", "none"))
		if mut != "none" and MUTATOR_NAMES.has(mut):
			_notified(MUTATOR_NAMES[mut])
		var is_first: bool = (mode == 0 and arcade_stage == 0) or (mode == 1 and session_wins[0] == 0 and session_wins[1] == 0)
		_play_announcer("announcer-round1" if is_first else "announcer-fight")

func _reset_presentation() -> void:
	controls.clear_latches()
	review.reset()
	loss_summary.clear()
	win_quote_text = ""
	intro_bubbles = ["", ""]
	speech_bubbles = [{"text": "", "until": 0}, {"text": "", "until": 0}]
	cap_particle.clear()
	confetti.clear()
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
	cam_focus = Vector2(480.0, 290.0)
	cam_target_side = -1
	world.scale = Vector2.ONE
	world.position = Vector2.ZERO
	lab_info = {"move": "", "frames": "", "damage": 0, "combo_damage": 0}
	lab_inputs.clear()
	afterimages = [[], []]
	fx.reset()

func _update_camera(instant: bool = false) -> void:
	var target_zoom := 1.0
	var target_focus := Vector2(480.0, 270.0)
	if screen in ["fight", "tutorial"] and not reduce_fx and not game.state.fighters.is_empty():
		var f0: Dictionary = game.state.fighters[0]
		var f1: Dictionary = game.state.fighters[1]
		var x0: float = float(f0.x) / 100.0
		var x1: float = float(f1.x) / 100.0
		var mid_x := (x0 + x1) * 0.5
		var mid_y := 326.0 + minf(float(f0.y), float(f1.y)) / 100.0 * 0.35
		var dist := absf(x0 - x1)
		var stier := _super_tier_in_progress()
		if super_freeze > 0 and cam_target_side in [0, 1]:
			var caster: Dictionary = game.state.fighters[cam_target_side]
			target_zoom = 1.24 if stier >= 2 else 1.18
			target_focus = Vector2(float(caster.x) / 100.0, 320.0 + float(caster.y) / 100.0 * 0.4)
		elif stier >= 2 or finisher_slowmo > 0:
			target_zoom = 1.22 if finisher_slowmo > 0 else 1.18
			target_focus = Vector2(mid_x, mid_y)
		elif stier == 1 or f0.move in ["combo_ender", "throw", "sig_throw", "rush_fist_3", "rush_kick", "rush_kick_2", "rush_kick_3"] or f1.move in ["combo_ender", "throw", "sig_throw", "rush_fist_3", "rush_kick", "rush_kick_2", "rush_kick_3"] or f0.state in ["thrown", "throw_hold"] or f1.state in ["thrown", "throw_hold"]:
			target_zoom = 1.13
			target_focus = Vector2(mid_x, mid_y)
		else:
			target_zoom = clampf(1.06 - maxf(0.0, dist - 170.0) / 4800.0, 1.0, 1.06)
			target_focus = Vector2(mid_x, 294.0)
	var rate := 1.0 if instant else (0.28 if super_freeze > 0 else 0.16)
	cam_zoom = lerpf(cam_zoom, target_zoom, rate)
	cam_focus = cam_focus.lerp(target_focus, rate)
	var half_w := 480.0 / cam_zoom
	var half_h := 270.0 / cam_zoom
	var clamped := Vector2(clampf(cam_focus.x, half_w, 960.0 - half_w), clampf(cam_focus.y, half_h, 540.0 - half_h))
	world.scale = Vector2(cam_zoom, cam_zoom)
	world.position = Vector2(480.0, 270.0) - clamped * cam_zoom

func _poll(p: int) -> Dictionary:
	return controls.sample(p)

func _dummy_input() -> Dictionary:
	if dummy_mode == 3:
		return AI.input_for(game.state, 1, difficulty, game.data)
	return {"x": -int(game.state.fighters[1].facing) if dummy_mode > 0 else 0, "y": 1 if dummy_mode == 2 else 0, "buttons": 0}

func _physics_process(_delta: float) -> void:
	gui_ticks += 1
	fx.visible = screen in ["fight", "tutorial"] and not show_moves and not remapping
	if not paused:
		fx.tick()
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
		if intro_ticks == 0:
			controls.clear_latches()
		_update_camera()
		_refresh_view()
		return
	if finisher_slowmo > 0 and not smoke and not paused and not show_moves and not remapping and DisplayServer.get_name() != "headless":
		finisher_slowmo -= 1
		if finisher_slowmo % 3 != 0:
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
		if game.state.over:
			round_animation += 1
			if not cap_particle.is_empty():
				cap_particle.pos = Vector2(cap_particle.pos) + Vector2(cap_particle.vel)
				cap_particle.vel = Vector2(cap_particle.vel) + Vector2(0.0, 0.24)
				cap_particle.rot = float(cap_particle.rot) + 0.24
			for c in confetti:
				c.pos = Vector2(c.pos) + Vector2(c.vel)
				c.rot = float(c.rot) + float(c.spin)
			if round_animation == 1:
				if mode == 1 and game.state.winner in [0, 1]:
					session_wins[game.state.winner] += 1
				if mode == 0 and game.state.winner == 0:
					arcade_max_combo = maxi(arcade_max_combo, int(review.stats[0].max_combo))
					if int(review.stats[0].taunts_done) > 0:
						arcade_had_taunt = true
					if int(game.state.fighters[0].hp) >= int(game.state.fighters[0].max_hp):
						arcade_had_perfect = true
					if not is_challenger_match and arcade_stage + 1 >= ARCADE_STAGES:
						arcade_cleared = true
						boss_unlocked = true
						_save_progress()
				if game.state.winner in [0, 1]:
					var win_i: int = int(game.state.winner)
					var lose_i: int = 1 - win_i
					var w_quotes: Array = game.data[win_i].get("win_quotes", [])
					if not w_quotes.is_empty():
						win_quote_text = String(w_quotes[(int(game.state.tick) + win_i) % w_quotes.size()])
					if (mode == 0 and win_i == 1) or mode == 1:
						loss_summary = review.summarize(lose_i, game.data[win_i], game.state)
					if String(game.state.fighters[win_i].id) == "cinder":
						var wf: Dictionary = game.state.fighters[win_i]
						cap_particle = {
							"pos": Vector2(float(wf.x) / 100.0, 420.0 - 148.0),
							"vel": Vector2(float(wf.facing) * 1.4, -7.8),
							"rot": 0.0,
						}
					var win_f: Dictionary = game.state.fighters[win_i]
					if int(win_f.hp) > 0 and int(win_f.hp) * 100 <= int(win_f.max_hp) * 5:
						fx.show_banner("MIRACLE COMEBACK!", Color("ffe866"), win_i, 90)
						confetti.clear()
						for ci in range(42):
							confetti.append({
								"pos": Vector2(float((ci * 29) % 920 + 20), -float((ci * 17) % 140)),
								"vel": Vector2(sin(float(ci)) * 1.2, 2.2 + float(ci % 4) * 0.65),
								"col": [Color("ff5c5c"), Color("ffe45c"), Color("5cf2ff"), Color("ff78d4"), Color("7cff8c")][ci % 5],
								"rot": float(ci), "spin": 0.14 if ci % 2 == 0 else -0.14,
							})
					elif int(win_f.hp) >= int(win_f.max_hp):
						fx.show_banner("PERFECT!!", Color("ffe878"), win_i, 80)
			_update_camera()
			_refresh_view()
			if smoke and round_animation == 48:
				_capture_smoke("result")
				print("ROUND_ART_OK winner=", game.state.winner)
				_smoke_showcase()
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
	_update_camera()
	_refresh_view()
	if smoke:
		_smoke_tick()

func _refresh_view() -> void:
	world.queue_redraw()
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
		fx.emit(event, game.hurtbox(target).get_center())
		var sound: String = event.type
		var ev_move: String = String(event.get("move", ""))
		var is_flurry: bool = bool(event.get("flurry", false))
		if event.type == "meter_short":
			var is_human: bool = target == 0 or mode == 1
			if is_human:
				_notified("%dP 能量不足：需要 %d 格能量" % [target + 1, int(event.get("need", 1000)) / 1000])
			continue
		if event.type == "roll_start" or event.type == "backdash_start":
			sound = "roll" if event.type == "roll_start" else "dash"
		elif event.type == "wave_release":
			sound = "wave"
		elif event.type in ["clash", "wave_clash", "wave_erase", "mirror_counter", "armor_absorb"]:
			sound = "shield" if event.type in ["wave_erase", "armor_absorb"] else "heavy-hit"
		elif event.type == "boss_phase2":
			sound = "climax"
		elif event.type == "drop_pickup":
			sound = "combo-end" if String(event.get("kind", "")) != "banana" else "roll"
		elif event.type == "taunt_done":
			if bool(event.get("zeroed", false)):
				speech_bubbles[1 - target] = {"text": "!!!", "until": gui_ticks + 75}
			sound = "shield"
		elif event.type == "taunt_fail":
			speech_bubbles[target] = {"text": "痛！", "until": gui_ticks + 50}
		elif event.type == "sig_throw_start":
			sound = "heavy-hit"
			var att_i: int = int(event.get("attacker", 0))
			_play_voice(att_i, "vo-%s-heavy" % _voice_persona(String(game.state.fighters[att_i].id)))
		elif event.type == "hit":
			last_hit_move = ev_move
			if int(event.get("damage", 0)) >= 55 or ev_move.begins_with("cheat_") or ev_move.begins_with("climax") or ev_move.begins_with("super"):
				sound = "heavy-hit"
			var victim: Dictionary = game.state.fighters[target]
			var attacker: Dictionary = game.state.fighters[1 - target]
			if bool(event.get("counter", false)) and gui_ticks - last_counter_ann_tick > 90:
				last_counter_ann_tick = gui_ticks
				_play_announcer("announcer-counter")
			if int(victim.hp) > 0 and (int(victim.combo) % 3 == 1):
				_play_voice(target, "vo-%s-hit" % _voice_persona(String(victim.id)))
			if ev_move in ["climax_3", "super_2", "cheat_o_4", "cheat_p_2", "cheat_l_3"] and int(attacker.get("flurry_left", 1)) <= 1:
				if not smoke and not reduce_fx:
					finisher_slowmo = maxi(finisher_slowmo, 26)
		if event.type == "round_end":
			var mid_x := (float(game.state.fighters[0].x) + float(game.state.fighters[1].x)) * 0.005
			fx.trigger_impact_flash(Vector2(mid_x, 330.0), 6)
			if bool(event.get("double_ko", false)):
				fx.show_banner("DOUBLE KO!!", Color("ff6688"), 0, 88)
			var f0_end: Dictionary = game.state.fighters[0]
			var f1_end: Dictionary = game.state.fighters[1]
			if int(f0_end.hp) <= 0 or int(f1_end.hp) <= 0:
				if not smoke and not reduce_fx and DisplayServer.get_name() != "headless":
					finisher_slowmo = maxi(finisher_slowmo, 26)
				var loser_idx: int = 0 if int(f0_end.hp) <= 0 else 1
				var winner_idx: int = 1 - loser_idx
				_play_voice(loser_idx, "vo-%s-ko" % _voice_persona(String(game.state.fighters[loser_idx].id)))
				if last_hit_move.begins_with("cheat_") or last_hit_move.begins_with("climax") or last_hit_move.begins_with("super"):
					_play_announcer("announcer-super-finish")
				elif int(game.state.fighters[winner_idx].hp) >= int(game.state.fighters[winner_idx].max_hp):
					_play_announcer("announcer-perfect")
				else:
					_play_announcer("announcer-ko")
			else:
				_play_announcer("announcer-timeover")
		if event.type == "move_start":
			var caster: Dictionary = game.state.fighters[target]
			var fid: String = caster.id
			var persona: String = _voice_persona(fid)
			var g_suf: String = _gender_suffix(fid)
			var roster_idx: int = fighter_index_of(fid)
			var cut_tex: Texture2D = art.boss_portrait if (fid == BOSS_ID and art.boss_portrait != null) else art.roster_portraits
			var cut_reg: Rect2 = Rect2(0, 0, cut_tex.get_width(), cut_tex.get_height()) if (fid == BOSS_ID and art.boss_portrait != null) else art.roster_portrait_region(roster_idx)
			var caster_chest := Vector2(float(caster.x) / 100.0, 336.0 + float(caster.y) / 100.0)
			var glint_col: Color = art.accent(fid)
			if ev_move.begins_with("cheat_p"):
				glint_col = Color("ff641e")
			elif ev_move.begins_with("cheat_l"):
				glint_col = Color("d042ff")
			elif ev_move.begins_with("cheat_o"):
				glint_col = Color("4ef2ff")
			var heavy_glint: bool = ev_move in ["c", "d", "crouch_c", "crouch_d", "air_c", "combo_ender", "special", "special_alt", "special_3", "ranged", "super", "climax"] or ev_move.begins_with("rush_") or ev_move.begins_with("cheat_")
			fx.emit_startup_glint(caster_chest + Vector2(24.0 * int(caster.facing), -4.0), glint_col, heavy_glint)
			if ev_move == "taunt":
				var tline: String = String(game.data[target].get("taunt_line", "来啊！"))
				speech_bubbles[target] = {"text": tline, "until": gui_ticks + 75}
				_play_voice(target, "vo-%s-special" % persona)
			elif ev_move == "climax":
				sound = "climax"
				if not is_flurry:
					_play_voice(target, "vo-%s-climax" % persona)
					var cname: String = String(game.data[target].moves.climax.name)
					fx.trigger_cutin(target, cut_tex, cut_reg, "★★ 满能奥义 · " + cname, 2, art.accent(fid))
					fx.trigger_super_flash(caster_chest, art.accent(fid), 2)
					cam_target_side = target
					if not smoke and not reduce_fx:
						super_freeze = 28
				fx.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), true)
				flash = 10
			elif ev_move in ["climax_2", "climax_3"]:
				sound = "swing-heavy" if ev_move == "climax_2" else "climax"
				fx.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), ev_move == "climax_3")
			elif ev_move == "super":
				sound = "climax" if fid == BOSS_ID else ("%s-super" % fid)
				if not is_flurry:
					_play_voice(target, "vo-%s-super" % persona)
					var sname: String = String(game.data[target].moves.super.name)
					fx.trigger_cutin(target, cut_tex, cut_reg, "★ 超必杀 · " + sname, 1, art.accent(fid))
					fx.trigger_super_flash(caster_chest, art.accent(fid), 1)
					cam_target_side = target
					if not smoke and not reduce_fx:
						super_freeze = 20
				fx.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), true)
				flash = 7
			elif ev_move == "super_2":
				sound = "combo-end"
				fx.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), true)
			elif ev_move == "cheat_o":
				sound = "tatsumaki" if not is_flurry else "swing-kick"
				if not is_flurry:
					_play_voice(target, "vo-tatsumaki" + g_suf)
					fx.trigger_cutin(target, cut_tex, cut_reg, "⚡ 秘传 · 龙卷幻影破", 2, Color("4ef2ff"))
					fx.trigger_super_flash(caster_chest, Color("4ef2ff"), 2)
					cam_target_side = target
					if not smoke and not reduce_fx:
						super_freeze = 28
				fx.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), true)
				flash = 9
			elif ev_move in ["cheat_o_2", "cheat_o_3"]:
				sound = "genei-flurry"
				if ev_move == "cheat_o_2" and not is_flurry:
					_play_voice(target, "vo-genei" + g_suf)
				fx.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), false)
			elif ev_move == "cheat_o_4":
				sound = "tatsumaki"
				if not is_flurry:
					_play_voice(target, "vo-hien" + g_suf)
				fx.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), true)
			elif ev_move == "cheat_p":
				sound = "orochinagi-pulse"
				if not is_flurry:
					_play_voice(target, "vo-aragami" + g_suf)
					fx.trigger_cutin(target, cut_tex, cut_reg, "🔥 秘传 · 里百八式·大蛇薙", 2, Color("ff641e"))
					fx.trigger_super_flash(caster_chest, Color("ff641e"), 2)
					cam_target_side = target
					if not smoke and not reduce_fx:
						super_freeze = 28
				fx.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), true)
				flash = 9
			elif ev_move == "cheat_p_2":
				sound = "orochinagi" if not is_flurry else "orochinagi-pulse"
				if not is_flurry:
					_play_voice(target, "vo-orochinagi" + g_suf)
				fx.spawn_dust(Vector2(caster_chest.x, 420.0), int(caster.facing), true)
				flash = 8
			elif ev_move == "cheat_l":
				sound = "dash"
				if not is_flurry:
					_play_voice(target, "vo-yaotome1" + g_suf)
					fx.trigger_cutin(target, cut_tex, cut_reg, "🟣 秘传 · 禁式·八稚女", 2, Color("d042ff"))
					fx.trigger_super_flash(caster_chest, Color("d042ff"), 2)
					cam_target_side = target
					if not smoke and not reduce_fx:
						super_freeze = 28
				fx.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), true)
				flash = 9
			elif ev_move == "cheat_l_2":
				sound = "yaotome-claw"
				if not is_flurry:
					_play_voice(target, "vo-yaotome2" + g_suf)
			elif ev_move == "cheat_l_3":
				sound = "yaotome" if not is_flurry else "orochinagi-pulse"
				if not is_flurry:
					_play_voice(target, "vo-yaotome3" + g_suf)
				fx.spawn_dust(Vector2(caster_chest.x, 420.0), 0, true)
				flash = 9
			elif ev_move == "rush_kick":
				sound = "tatsumaki"
				_play_voice(target, "vo-rush-kick" + g_suf)
				fx.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), true)
			elif ev_move in ["rush_kick_2", "rush_kick_3"]:
				sound = "genei-flurry" if ev_move == "rush_kick_2" else "swing-kick"
				fx.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), ev_move == "rush_kick_3")
			elif ev_move == "rush_fist":
				sound = "dash"
				_play_voice(target, "vo-rush-fist" + g_suf)
				fx.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), true)
			elif ev_move in ["rush_fist_2", "rush_fist_3"]:
				sound = "swing-heavy"
				fx.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), ev_move == "rush_fist_3")
			elif ev_move == "combo_ender":
				sound = "combo-end"
				_play_voice(target, "vo-%s-heavy" % persona)
				fx.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), true)
			elif ev_move in ["special", "special_alt", "special_3", "ranged"]:
				if fid == BOSS_ID or ev_move in ["special_3", "ranged"]:
					sound = "wave" if ev_move == "ranged" else "orochinagi-pulse"
				else:
					sound = "genei-flurry" if is_flurry else ("%s-%s" % [fid, ev_move])
				if not is_flurry:
					_play_voice(target, "vo-%s-special" % persona)
				fx.spawn_dust(Vector2(caster_chest.x, 420.0), -int(caster.facing), false)
			elif ev_move in ["b", "d", "crouch_b", "crouch_d"]:
				sound = "swing-kick"
				if ev_move in ["d", "crouch_d"] and (int(game.state.tick) + target) % 2 == 0:
					_play_voice(target, "vo-%s-heavy" % persona)
				elif ev_move in ["b", "crouch_b"] and (int(game.state.tick) + target) % 3 == 0:
					_play_voice(target, "vo-%s-light" % persona)
				if ev_move == "crouch_d":
					fx.spawn_dust(Vector2(caster_chest.x, 420.0), int(caster.facing), true)
			elif ev_move in ["c", "crouch_c", "air_c", "combo_bridge", "throw", "sig_throw"]:
				sound = "swing-heavy"
				if (int(game.state.tick) + target) % 2 == 0:
					_play_voice(target, "vo-%s-heavy" % persona)
			elif ev_move in ["a", "crouch_a", "air_a"]:
				sound = "swing-light"
				if (int(game.state.tick) + target) % 3 == 0:
					_play_voice(target, "vo-%s-light" % persona)
		var play_now: bool = sound in [
			"hit", "block", "shield", "roll", "heavy-hit", "wave", "climax", "combo-end",
			"swing-light", "swing-heavy", "swing-kick", "dash", "tatsumaki", "genei-flurry",
			"orochinagi", "orochinagi-pulse", "yaotome", "yaotome-claw",
		] or (ev_move in ["special", "special_alt", "super"] and event.type == "move_start" and String(game.state.fighters[target].id) != BOSS_ID)
		if play_now:
			var path := "res://assets/%s.wav" % sound if sound in ["hit", "block"] else "res://assets/audio/%s.wav" % sound
			_play_sfx(path)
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
	elif etype == "hit" and int(event.get("target", -1)) == 1:
		var dmg: int = int(event.get("damage", 0))
		lab_info.damage = dmg
		if int(game.state.fighters[1].combo) <= 1:
			lab_info.combo_damage = dmg
		else:
			lab_info.combo_damage = int(lab_info.combo_damage) + dmg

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
		if lab_inputs.size() > 8:
			lab_inputs.pop_front()

func _step_animation(inputs: Array) -> void:
	var players: Array = game.state.fighters
	var was_airborne := [players[0].y < 0, players[1].y < 0]
	var advances: bool = game.state.hitstop == 0
	if mode == 2 and not inputs.is_empty():
		_record_lab_input(inputs[0])
	game.step(inputs)
	review.observe(game.state, game.events)
	if mode == 2:
		for event in game.events:
			_observe_lab_event(event)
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
			_play_sfx("res://assets/audio/dash.wav")
			fx.spawn_dust(Vector2(float(f.x) / 100.0, 420.0), -int(f.facing), false)
		was_running[index] = now_running
		var fm: String = String(f.move)
		var flashy: bool = (f.state == "attack" and (fm in ["combo_bridge", "combo_ender", "special", "special_alt", "special_3", "ranged", "super", "super_2", "climax", "climax_2", "climax_3"] or fm.begins_with("rush_") or fm.begins_with("cheat_"))) or f.state == "backdash" or now_running or int(f.burst) > 0 or (index == 1 and bool(game.state.get("challenger", false))) or (int(f.get("phase", 1)) >= 2)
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

func _smoke_select() -> void:
	assert(screen == "tutorial")
	var incomplete: Array = load("res://tests/tutorial_driver.gd").finish(self)
	assert(incomplete.is_empty(), str(incomplete))
	_smoke_key(KEY_ENTER)
	assert(screen == "select" and mode == 0)
	_smoke_key(KEY_ENTER)
	assert(screen == "fight")
	print("MENU_FLOW_OK")
	_smoke_key(KEY_ESCAPE)
	_smoke_key(KEY_Q)
	_smoke_key(KEY_DOWN)
	_smoke_key(KEY_ENTER)
	_smoke_key(KEY_RIGHT)
	_smoke_key(KEY_RIGHT)
	_smoke_key(KEY_ENTER)
	assert(screen == "select" and selecting_player == 1 and selection == 2)
	_smoke_key(KEY_ESCAPE)
	assert(screen == "select" and selecting_player == 0 and selection == 2)
	_smoke_key(KEY_ENTER)
	_smoke_key(KEY_RIGHT)
	_smoke_key(KEY_RIGHT)
	_smoke_key(KEY_F4)
	assert(show_moves and _reference_fighter() == "nox")
	_smoke_key(KEY_ESCAPE)
	assert(not show_moves and opponent_selection == 3)
	_smoke_key(KEY_DOWN)
	assert(opponent_selection == 8 and _reference_fighter() == "akira")
	_smoke_key(KEY_UP)
	assert(opponent_selection == 3 and _reference_fighter() == "nox")

func _smoke_begin() -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_capture_smoke("tutorial")
	print("TUTORIAL_WINDOW_OK")
	_smoke_select()
	smoke_started = true

func _smoke_tick() -> void:
	if not smoke_started:
		return
	smoke_frames += 1
	if smoke_frames == 12:
		assert(screen == "select" and selecting_player == 1)
		_capture_smoke("select")
		_smoke_key(KEY_ENTER)
		assert(screen == "fight" and game.state.fighters[0].id == "atlas" and game.state.fighters[1].id == "nox")
		print("FOUR_ROSTER_FLOW_OK")
	if game.state.tick == 180:
		_capture_smoke("fight")
	if game.state.tick == 240:
		var expected: String = JSON.stringify(game.snapshot())
		_save_replay()
		_load_replay()
		for pair in replay:
			game.step(pair)
		assert(replay.size() == 240 and JSON.stringify(game.snapshot()) == expected)
		print("REPLAY_FILE_OK inputs=", replay.size())
		print("WINDOW_SMOKE_OK tick=", game.state.tick)
		for tick in range(9000):
			if game.state.over:
				break
			game.step([AI.input_for(game.state, 0), AI.input_for(game.state, 1)])
		assert(game.state.over)

func _capture_smoke(kind: String) -> void:
	var height := DisplayServer.window_get_size().y
	var saved := get_viewport().get_texture().get_image().save_png("res://builds/v%d-%s-%d.png" % [Combat.REPLAY_VERSION, kind, height])
	assert(saved == OK)

func _smoke_showcase() -> void:
	showcase_index += 1
	if showcase_index >= SHOWCASES.size():
		print("SUPER_ART_OK")
		get_tree().quit()
		return
	var shot: Array = SHOWCASES[showcase_index]
	mode = 2
	var sc_opts := {"training": true, "refill_meter": false, "spawn": shot[2]}
	if shot[0] == "rival-drop":
		sc_opts["seed"] = 1337
		sc_opts["chaos"] = true
		sc_opts["drop_tick"] = 1
		sc_opts["drop_kind"] = "meat"
	game = Combat.new(shot[1], sc_opts)
	_reset_presentation()
	var neutral := {"x": 0, "y": 0, "buttons": 0}
	if shot[0] in ["kofi-toss", "ren-roll", "dae-swing", "mateo-ride"]:
		_step_animation([{"x": 0, "y": 0, "buttons": 0, "macro": 1}, neutral])
		_play_events()
		fx.tick()
		for _t in range(int(shot[4])):
			_step_animation([neutral, neutral])
			_play_events()
			fx.tick()
		assert(game.state.fighters[0].state == "throw_hold", "Showcase %s failed to hold sig_throw (state=%s)" % [shot[0], game.state.fighters[0].state])
	elif shot[0] == "cinder-ranged":
		_step_animation([{"x": 0, "y": 0, "buttons": 0, "macro": 2}, neutral])
		_play_events()
		fx.tick()
		for _t in range(int(shot[4])):
			_step_animation([neutral, neutral])
			_play_events()
			fx.tick()
		assert(game.state.waves.size() == 1, "Showcase cinder-ranged failed to spawn wave")
	elif shot[0] == "backdash":
		for bd_in in [{"x": -1, "y": 0, "buttons": 0}, neutral, {"x": -1, "y": 0, "buttons": 0}]:
			_step_animation([bd_in, neutral])
			_play_events()
			fx.tick()
		for _t in range(int(shot[4])):
			_step_animation([neutral, neutral])
			_play_events()
			fx.tick()
		assert(game.state.fighters[0].state == "backdash", "Showcase backdash failed (state=%s)" % game.state.fighters[0].state)
	elif shot[0] == "boss-phase2":
		game.state.fighters[1].hp = 710
		_step_animation([{"x": 0, "y": 0, "buttons": 4}, neutral])
		_play_events()
		fx.tick()
		for _t in range(14):
			_step_animation([neutral, neutral])
			_play_events()
			fx.tick()
		assert(int(game.state.fighters[1].phase) == 2, "Showcase boss-phase2 failed to trigger Phase 2")
	elif shot[0] == "rival-drop":
		intro_bubbles = MatchReview.rival_lines(shot[1][0], shot[1][1], rival_table)
		intro_ticks = 45
		for _t in range(int(shot[4])):
			_step_animation([neutral, neutral])
			_play_events()
			fx.tick()
		assert(not game.state.drop.is_empty(), "Showcase rival-drop failed to spawn drop")
	elif shot[0] == "combo-ender":
		var key_mask := {"a": 1, "b": 2, "c": 4, "d": 8}
		var keys: Array = game.data[0].combo_keys
		var stage := 0
		for tick in range(120):
			var inp := neutral
			var f0: Dictionary = game.state.fighters[0]
			if stage == 0 and f0.state == "idle":
				inp = {"buttons": key_mask[keys[0]]}
				stage = 1
			elif stage < 4 and f0.state == "attack" and f0.confirmed and game.state.hitstop == 0:
				inp = {"buttons": key_mask[keys[stage]]}
				stage += 1
			_step_animation([inp, neutral])
			_play_events()
			fx.tick()
			if game.state.fighters[0].move == "combo_ender" and game.state.fighters[0].move_frame == int(game.data[0].moves.combo_ender.startup) + 2:
				break
		assert(game.state.fighters[0].move == "combo_ender")
	elif shot[0] == "kof-raikoken":
		_step_animation([{"buttons": 12}, neutral])
		_play_events()
		fx.tick()
		for _t in range(280):
			_step_animation([neutral, neutral])
			_play_events()
			fx.tick()
			var f0_r: Dictionary = game.state.fighters[0]
			if f0_r.move == "climax_3" and int(f0_r.move_frame) == int(game.data[0].moves.climax_3.startup) + 3:
				break
		assert(game.state.fighters[0].move == "climax_3", "Showcase kof-raikoken failed to reach climax_3 (got %s)" % game.state.fighters[0].move)
	elif shot[0] in ["tatsumaki-genei", "orochinagi", "yaotome"]:
		var cheat_id := 1 if shot[0] == "tatsumaki-genei" else (2 if shot[0] == "orochinagi" else 3)
		var target_move := "cheat_o_2" if cheat_id == 1 else ("cheat_p_2" if cheat_id == 2 else "cheat_l_3")
		_step_animation([{"x": 0, "y": 0, "buttons": 0, "cheat": cheat_id}, neutral])
		_play_events()
		fx.tick()
		for _t in range(280):
			_step_animation([neutral, neutral])
			_play_events()
			fx.tick()
			var f0_s: Dictionary = game.state.fighters[0]
			if f0_s.move == target_move and int(f0_s.move_frame) == int(game.data[0].moves[target_move].startup) + 3:
				break
		assert(game.state.fighters[0].move == target_move, "Showcase %s failed to reach %s (got %s)" % [shot[0], target_move, game.state.fighters[0].move])
	else:
		var command := [{"y": 1}, {"x": 1, "y": 1}, {"x": 1}]
		if shot[3]:
			command += command.duplicate(true)
		command[-1] = {"x": 1, "buttons": 4 if shot[3] else 1}
		match shot[0]:
			"roll": command = [{"buttons": 3}]
			"crouch-punch": command = [{"y": 1, "buttons": 4}]
			"air-punch": command = [{"y": -1}, neutral, neutral, neutral, neutral, {"buttons": 4}]
			"climax": command = [{"buttons": 12}]
			"crouch-sweep": command = [{"y": 1, "buttons": 8}]
			"heavy-kick": command = [{"buttons": 8}]
		if String(shot[0]).begins_with("style-"):
			command = [{"buttons": 4}]
		for input in command:
			_step_animation([input, neutral])
			_play_events()
			fx.tick()
		for tick in range(int(shot[4])):
			_step_animation([neutral, neutral])
			_play_events()
			fx.tick()
		match shot[0]:
			"super", "kof-geyser": assert(game.state.fighters[0].move == "super")
			"climax": assert(game.state.fighters[0].move == "climax")
			"wave", "tariq-wave", "kof-tornado": assert(game.state.waves.size() == 1)
			"spin", "kof-clone": assert(game.state.fighters[0].move == "special")
			"launcher": assert(game.state.fighters[1].y < 0)
			"roll": assert(game.state.fighters[0].x > game.state.fighters[1].x)
			"crouch-punch": assert(game.state.fighters[0].move == "crouch_c")
			"crouch-sweep": assert(game.state.fighters[0].move == "crouch_d")
			"heavy-kick": assert(game.state.fighters[0].move == "d")
			"air-punch": assert(game.state.fighters[0].move == "air_c")
			"style-atlas": assert(game.state.fighters[1].state == "down")
			"style-cinder", "style-vale", "style-nox", "style-bianca": assert(game.state.fighters[1].hp < game.data[1].health)
	_update_camera(true)
	_refresh_view()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_capture_smoke(shot[0])
	_smoke_showcase.call_deferred()

func _save_replay() -> void:
	var file := FileAccess.open(replay_path, FileAccess.WRITE)
	if file == null:
		push_warning("Replay save failed: " + str(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({"version": Combat.REPLAY_VERSION, "initial": initial, "inputs": recording}))

func _load_replay() -> void:
	if not FileAccess.file_exists(replay_path):
		var folder := replay_path.get_base_dir()
		var has_legacy := false
		for filename in ["replay-v4.json", "replay-v3.json", "replay.json"]:
			if FileAccess.file_exists(folder.path_join(filename)):
				has_legacy = true
				break
		_notified("旧版录像已保留，无法在本版播放" if has_legacy else "暂无本版录像")
		return
	var value = JSON.parse_string(FileAccess.get_file_as_string(replay_path))
	if not value is Dictionary or value.get("version") != Combat.REPLAY_VERSION or not value.get("initial") is Dictionary or not value.get("inputs") is Array:
		_notified("无法读取录像")
		return
	game.restore(value.initial)
	replay = value.inputs
	replay_index = 0
	paused = false
	_reset_presentation()

func _throw_stage_visual(thrower_idx: int) -> Dictionary:
	var th: Dictionary = game.state.fighters[thrower_idx]
	var mv: Dictionary = game.data[thrower_idx].moves.get(String(th.move), {})
	var sc: Dictionary = mv.get("throw_script", {})
	var stages: Array = sc.get("stages", [])
	if stages.is_empty():
		return {"atk_dy": 0.0, "vic_dx": 42.0, "vic_dy": -20.0, "vic_rot": 0.0}
	var st_i: int = clampi(int(th.get("throw_stage", 0)), 0, stages.size() - 1)
	var st: Dictionary = stages[st_i]
	var prev: Dictionary = stages[st_i - 1] if st_i > 0 else {"vic_dx": 42.0, "vic_dy": 0.0, "vic_rot": 0.0, "atk_dy": 0.0}
	var t := clampf(float(int(th.get("throw_stage_tick", 0))) / maxf(1.0, float(int(st.get("frames", 12)))), 0.0, 1.0)
	var tid: String = String(th.id)
	var vdx := lerpf(float(prev.get("vic_dx", 42.0)), float(st.get("vic_dx", 42.0)), t)
	var vdy := lerpf(float(prev.get("vic_dy", 0.0)), float(st.get("vic_dy", 0.0)), t)
	var vrot := lerpf(float(prev.get("vic_rot", 0.0)), float(st.get("vic_rot", 0.0)), t)
	var ady := float(st.get("atk_dy", 0.0))
	if tid == "kofi" and st_i < 3:
		vdy = sin(t * PI) * float(st.get("vic_dy", -180.0))
		vdx = float(st.get("vic_dx", 42.0))
		vrot = float(st_i) * 180.0 + t * 180.0
	elif tid == "ren" and st_i < 3:
		vdx = float(st.get("vic_dx", 24.0))
		vdy = float(st.get("vic_dy", -24.0)) - sin(t * PI) * 18.0
		vrot = t * 360.0
	elif tid == "dae":
		vdy = lerpf(-12.0, float(st.get("vic_dy", -12.0)), t) - sin(t * PI) * 130.0
		vrot = lerpf(float(prev.get("vic_rot", 90.0)), float(st.get("vic_rot", -100.0)), t)
	elif tid == "mateo" and st_i < 4:
		ady = float(st.get("atk_dy", -94.0)) - absf(sin(t * PI)) * 18.0
		vdx = 0.0
		vdy = 0.0
		vrot = sin(t * TAU) * 6.0
	return {"atk_dy": ady, "vic_dx": vdx, "vic_dy": vdy, "vic_rot": vrot}

func _fighter_tint(index: int) -> Color:
	var f: Dictionary = game.state.fighters[index]
	var tint: Color = SKIN_TINTS[clampi(skin_mode[index], 0, SKIN_TINTS.size() - 1)]
	if index == 1 and skin_mode[1] == 0 and String(game.state.fighters[0].id) == String(f.id):
		tint = Color(0.80, 0.94, 1.24)
	if index == 1 and bool(game.state.get("challenger", false)):
		tint = Color(1.26, 1.06, 0.56)
	elif int(f.get("chili_timer", 0)) > 0:
		tint = tint.lerp(Color(1.30, 0.72, 0.56), 0.45)
	elif bool(game.data[index].get("is_boss", false)) and int(f.get("phase", 1)) >= 2:
		tint = tint.lerp(Color(1.25, 0.76, 0.68), 0.32)
	return tint

func _draw_world() -> void:
	world.draw_texture_rect(stage_art, Rect2(0, 0, 960, 540), false)
	var is_boss_fight: bool = screen == "fight" and (String(game.state.fighters[0].id) == BOSS_ID or String(game.state.fighters[1].id) == BOSS_ID)
	if is_boss_fight:
		world.draw_rect(Rect2(0, 0, 960, 540), Color(0.32, 0.03, 0.05, 0.36))
	if not reduce_fx:
		if screen == "fight":
			_draw_bg_easter_eggs()
		_draw_weather()
	if screen not in ["fight", "tutorial"]:
		return
	var super_tier := _super_tier_in_progress()
	if super_tier > 0 or super_freeze > 0:
		world.draw_rect(Rect2(0, 0, 960, 540), Color(0.01, 0.02, 0.08, 0.62 if (super_tier >= 2 or super_freeze > 12) else 0.44))
	var shake: Vector2 = Vector2.ZERO if reduce_fx else fx.offset()
	var fighters: Array = game.state.fighters
	var active_states := ["attack", "evade", "throw_hold"]
	var order := [1, 0] if fighters[0].state in active_states and fighters[1].state not in active_states else [0, 1]
	for index in order:
		var fighter: Dictionary = game.state.fighters[index]
		var shudder := Vector2.ZERO
		if game.state.hitstop > 0 and not reduce_fx and fighter.state in ["hit", "block", "thrown"]:
			shudder.x = (1.0 if gui_ticks % 2 == 0 else -1.0) * (6.0 if fighter.state == "hit" else 3.0)
		var pos := Vector2(float(fighter.x) / 100.0, 420 + float(fighter.y) / 100.0) + shudder
		var rot_deg := 0.0
		if fighter.state == "throw_hold":
			var tv := _throw_stage_visual(index)
			pos.y += float(tv.atk_dy)
			if String(fighter.id) == "mateo" and int(fighter.get("throw_stage", 0)) < 4:
				pos.x = float(game.state.fighters[1 - index].x) / 100.0
		elif fighter.state == "thrown" and String(fighter.get("throw_mode", "")) == "script":
			var th_i: int = clampi(int(fighter.throw_attacker), 0, 1)
			var th_f: Dictionary = game.state.fighters[th_i]
			var tv2 := _throw_stage_visual(th_i)
			if String(th_f.id) == "mateo" and int(th_f.get("throw_stage", 0)) < 4:
				pos.x = float(fighter.x) / 100.0 + sin(float(gui_ticks) * 1.4) * 3.0
				pos.y = 420.0
				rot_deg = float(tv2.vic_rot)
			else:
				pos.x = float(th_f.x) / 100.0 + float(tv2.vic_dx) * float(th_f.facing)
				pos.y = 420.0 + float(tv2.vic_dy)
				rot_deg = float(tv2.vic_rot)
		if game.state.over and round_animation >= 14 and index == game.state.winner and String(fighter.id) == "kofi":
			# Ghana coffin-dance victory step Easter egg!
			pos.x += sin(float(round_animation) * 0.28) * 12.0
			pos.y -= absf(sin(float(round_animation) * 0.28)) * 10.0
		world.draw_set_transform(Vector2(pos.x, 423) + shake, 0, Vector2(1, 0.18))
		world.draw_circle(Vector2.ZERO, 41, Color(0.01, 0.03, 0.06, 0.72))
		world.draw_set_transform(Vector2.ZERO)
		var mstr: String = String(fighter.move)
		var is_climax: bool = fighter.state == "attack" and (mstr.begins_with("climax") or mstr.begins_with("cheat_"))
		var is_boss_p2: bool = bool(game.data[index].get("is_boss", false)) and int(fighter.get("phase", 1)) >= 2
		var is_gold_chal: bool = index == 1 and bool(game.state.get("challenger", false))
		var is_chili: bool = int(fighter.get("chili_timer", 0)) > 0
		var is_rage: bool = String(game.state.get("mutator", "none")) == "rage_comeback" and int(fighter.hp) * 100 <= int(fighter.max_hp) * 30
		if not reduce_fx and (int(fighter.burst) > 0 or is_climax or is_boss_p2 or is_gold_chal or is_chili or is_rage):
			var aura_col: Color = Color("ff4418") if (is_boss_p2 or is_chili or is_rage) else (Color("ffe054") if is_gold_chal else (Color("ff641e") if mstr.begins_with("cheat_p") else (Color("d042ff") if mstr.begins_with("cheat_l") else (Color("4ef2ff") if mstr.begins_with("cheat_o") else art.accent(fighter.id)))))
			art.draw_burst_aura(world, pos + shake, aura_col, anim_frame, is_climax or is_boss_p2)
		if not reduce_fx:
			var trail: Array = afterimages[index]
			var base_tint: Color = Color("ffe054") if is_gold_chal else art.accent(fighter.id)
			var neon_tint := Color("ff4418") if is_boss_p2 else (Color("5cf6ff") if index == 0 else Color("ff6be8"))
			if fighter.state == "attack":
				if mstr.begins_with("cheat_p"):
					base_tint = Color("ff9e32")
					neon_tint = Color("ff3b10")
				elif mstr.begins_with("cheat_l"):
					base_tint = Color("ff62e6")
					neon_tint = Color("7b1eff")
				elif mstr.begins_with("cheat_o") or mstr.begins_with("rush_kick"):
					base_tint = Color("fff2a6")
					neon_tint = Color("3eeeff")
			for g_idx in range(trail.size()):
				var ghost: Dictionary = trail[g_idx]
				var t_ratio := float(g_idx + 1) / float(maxi(1, trail.size()))
				var ghost_col := neon_tint.lerp(base_tint, t_ratio)
				var alpha := 0.10 + 0.34 * t_ratio * t_ratio
				art.draw_pose(world, fighter.id, ghost.pos + shake, int(ghost.facing), int(ghost.pose), Color(ghost_col, alpha), 1.0, false)
		var pose: int = art.combat_pose(fighter, game.data[index].moves, anim_frame, landing_frames[index])
		if fighter.state == "thrown" and String(fighter.get("throw_mode", "")) == "script":
			var th_check: Dictionary = game.state.fighters[clampi(int(fighter.throw_attacker), 0, 1)]
			if String(th_check.id) == "mateo" and int(th_check.get("throw_stage", 0)) < 4:
				pose = art._pose(fighter.id, "hit", 1)
		if intro_ticks > 0:
			pose = art.intro_pose(fighter.id, INTRO_TICKS - intro_ticks, INTRO_TICKS)
		if game.state.over and round_animation >= 14:
			pos.y = lerpf(pos.y, 420.0, clampf(float(round_animation - 14) / 12.0, 0.0, 1.0))
			pose = art.result_pose(fighter, index, game.state.winner, round_animation - 14)
		var visual_facing: int = fighter.facing
		if fighter.state == "attack":
			var cur_move: Dictionary = game.data[index].moves.get(fighter.move, {})
			if cur_move.get("spin", false):
				var active_tick := int(fighter.move_frame) - int(cur_move.startup)
				if active_tick > 0 and active_tick <= int(cur_move.active) and ((active_tick / 2) % 2 == 1):
					visual_facing *= -1
		var rolling: bool = fighter.state == "evade" and fighter.action_timer >= Combat.ROLL_MOBILE
		if rolling:
			visual_facing = signi(int(fighter.vx))
			if not reduce_fx:
				art.draw_roll_effect(world, fighter, pos + shake, pose, anim_frame)
		art.draw_pose(world, fighter.id, pos + shake, visual_facing, pose, _fighter_tint(index), 1.0, not rolling, rot_deg)
		if not game.state.over and fighter.state == "attack":
			var is_special_fx: bool = fighter.move in ["combo_ender", "special", "special_alt", "special_3", "ranged", "super", "super_2", "climax", "climax_2", "climax_3"] or mstr.begins_with("rush_") or mstr.begins_with("cheat_")
			if is_special_fx:
				art.draw_special(world, fighter, game.data[index].moves[fighter.move], game.hitbox(index), shake, anim_frame)
			elif not reduce_fx and fighter.move != "taunt":
				art.draw_normal_effect(world, fighter, game.data[index].moves[fighter.move], shake, anim_frame)
		if debug:
			world.draw_set_transform(shake)
			world.draw_rect(game.hurtbox(index), Color(0, 1, 0, 0.22))
			world.draw_rect(game.hitbox(index), Color(1, 0, 0, 0.44))
			world.draw_set_transform(Vector2.ZERO)
	for wave in game.state.waves:
		var owner_id: String = game.state.fighters[clampi(int(wave.i), 0, 1)].id
		art.draw_wave(world, wave, shake, anim_frame, owner_id)
	_draw_drop(shake)
	_draw_cap_particle(shake)
	_draw_speech_bubbles(shake)
	for c in confetti:
		var cp: Vector2 = c.pos
		world.draw_set_transform(cp, float(c.rot))
		world.draw_rect(Rect2(-4, -2, 8, 4), Color(c.col))
		world.draw_set_transform(Vector2.ZERO)
	if not reduce_fx and flash > 0:
		world.draw_rect(Rect2(0, 0, 960, 540), Color(1, 0.82, 0.64, 0.026 * float(flash)))

func _draw_drop(shake: Vector2) -> void:
	var drop: Dictionary = game.state.get("drop", {})
	if drop.is_empty():
		return
	var pos := Vector2(float(drop.x) / 100.0, 420.0 + float(drop.y) / 100.0) + shake
	var kind: String = String(drop.get("kind", "meat"))
	var bob := sin(float(gui_ticks) * 0.18) * 4.0 if bool(drop.get("grounded", false)) else 0.0
	var p := pos + Vector2(0, -18.0 + bob)
	var glow_col: Color = {"meat": Color("7cff8c"), "battery": Color("6ceeff"), "chili": Color("ff5424"), "banana": Color("ffe84a")}.get(kind, Color.WHITE)
	world.draw_circle(p, 22.0 + sin(float(gui_ticks) * 0.25) * 3.0, Color(glow_col, 0.26))
	world.draw_arc(p, 19.0, 0.0, TAU, 20, Color(glow_col, 0.85), 2.2)
	match kind:
		"meat":
			world.draw_line(p - Vector2(14, 0), p + Vector2(14, 0), Color("f8f2e4"), 5.0)
			world.draw_circle(p, 11.0, Color("c85a28"))
			world.draw_circle(p + Vector2(-2, -3), 5.0, Color("f09458"))
		"battery":
			world.draw_rect(Rect2(p.x - 9, p.y - 12, 18, 24), Color("1e3a4c"))
			world.draw_rect(Rect2(p.x - 5, p.y - 16, 10, 4), Color("d8eef8"))
			world.draw_colored_polygon(PackedVector2Array([p + Vector2(2, -9), p + Vector2(-5, 1), p + Vector2(0, 1), p + Vector2(-2, 9), p + Vector2(5, -1), p + Vector2(0, -1)]), Color("ffe44a"))
		"chili":
			world.draw_colored_polygon(PackedVector2Array([p + Vector2(-10, -4), p + Vector2(4, -10), p + Vector2(12, 6), p + Vector2(0, 10)]), Color("e82418"))
			world.draw_line(p + Vector2(4, -10), p + Vector2(10, -15), Color("44cc48"), 3.0)
		"banana":
			world.draw_arc(p + Vector2(0, 4), 12.0, PI * 1.1, PI * 1.9, 12, Color("ffe238"), 6.0)
			world.draw_line(p + Vector2(-12, 6), p + Vector2(12, 6), Color("ffd022"), 3.5)

func _draw_cap_particle(shake: Vector2) -> void:
	if cap_particle.is_empty():
		return
	var cp := Vector2(cap_particle.pos) + shake
	world.draw_set_transform(cp, float(cap_particle.rot))
	world.draw_colored_polygon(PackedVector2Array([Vector2(-12, 2), Vector2(-10, -8), Vector2(8, -8), Vector2(12, 2)]), Color("e84820"))
	world.draw_rect(Rect2(-2, -6, 8, 6), Color("f6f2ea"))
	world.draw_line(Vector2(6, 2), Vector2(20, 3), Color("b82a10"), 3.5)
	world.draw_set_transform(Vector2.ZERO)

func _draw_speech_bubbles(shake: Vector2) -> void:
	var font: Font = interface.theme.default_font
	if font == null:
		return
	for i in range(2):
		var msg := ""
		if intro_ticks > 0 and not intro_bubbles[i].is_empty():
			msg = intro_bubbles[i]
		elif gui_ticks < int(speech_bubbles[i].until) and not String(speech_bubbles[i].text).is_empty():
			msg = String(speech_bubbles[i].text)
		if msg.is_empty():
			continue
		var f: Dictionary = game.state.fighters[i]
		var bx := clampf(float(f.x) / 100.0 + shake.x, 120.0, 840.0)
		var by := clampf(420.0 + float(f.y) / 100.0 - 196.0 + shake.y, 92.0, 320.0)
		var tw := clampf(font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 22.0, 74.0, 260.0)
		var rect := Rect2(bx - tw * 0.5, by - 26.0, tw, 28.0)
		world.draw_rect(rect, Color(0.06, 0.10, 0.15, 0.92))
		world.draw_rect(rect, art.accent(String(f.id)), false, 1.8)
		world.draw_string(font, Vector2(rect.position.x + 10.0, rect.position.y + 19.0), msg, HORIZONTAL_ALIGNMENT_LEFT, tw - 18.0, 13, Color("fff6e8"))

func _draw_bg_easter_eggs() -> void:
	# 1. Distant blinking neon billboard: "月球跆拳道馆 招生" (KIM/JIN Korea moon-dojo meme!)
	var font: Font = interface.theme.default_font
	var neon_phase := (gui_ticks / 45) % 9
	if font != null and neon_phase in [0, 1, 2]:
		var alpha := 0.55 if (gui_ticks / 8) % 2 == 0 else 0.32
		world.draw_rect(Rect2(676, 108, 138, 22), Color(0.05, 0.08, 0.16, 0.55))
		world.draw_rect(Rect2(676, 108, 138, 22), Color(0.45, 0.85, 1.0, alpha), false, 1.2)
		world.draw_string(font, Vector2(682, 124), "月球跆拳道馆 招生", HORIZONTAL_ALIGNMENT_LEFT, 130, 11, Color(0.68, 0.94, 1.0, alpha + 0.18))
	# 2. Periodic UFO flying saucer across upper harbor sky (TARIQ pyramid alien meme!)
	var ufo_cycle := gui_ticks % 1100
	if ufo_cycle < 220:
		var ux := lerpf(-40.0, 1000.0, float(ufo_cycle) / 220.0)
		var uy := 66.0 + sin(float(ufo_cycle) * 0.09) * 10.0
		world.draw_colored_polygon(PackedVector2Array([Vector2(ux - 16, uy), Vector2(ux + 16, uy), Vector2(ux + 8, uy + 24), Vector2(ux - 8, uy + 24)]), Color(0.42, 1.0, 0.65, 0.12))
		world.draw_set_transform(Vector2(ux, uy), 0.0, Vector2(1.0, 0.36))
		world.draw_circle(Vector2.ZERO, 20.0, Color("7c8ea0"))
		world.draw_set_transform(Vector2.ZERO)
		world.draw_arc(Vector2(ux, uy - 2.0), 8.0, PI, TAU, 12, Color("86ffe0", 0.90), 3.0)
		for lx in [-10.0, 0.0, 10.0]:
			world.draw_circle(Vector2(ux + lx, uy + 1.0), 1.8, Color("ffe866"))
	# 3. Periodic shooting star across night sky
	var star_cycle := (gui_ticks + 420) % 720
	if star_cycle < 32:
		var st_t := float(star_cycle) / 32.0
		var sx := lerpf(210.0, 490.0, st_t)
		var sy := lerpf(36.0, 118.0, st_t)
		world.draw_line(Vector2(sx, sy), Vector2(sx - 38.0, sy - 11.0), Color(0.95, 0.98, 1.0, (1.0 - st_t) * 0.72), 2.0)

func _draw_weather() -> void:
	var fog := 0.032 + sin(gui_ticks * 0.023) * 0.014
	world.draw_colored_polygon(PackedVector2Array([Vector2(0, 284), Vector2(960, 235), Vector2(960, 382), Vector2(0, 375)]), Color(0.15, 0.66, 0.71, fog))
	var lamp_x := 865 + sin(gui_ticks * 0.016) * 19
	world.draw_colored_polygon(PackedVector2Array([Vector2(lamp_x, 155), Vector2(942, 377), Vector2(740, 377)]), Color(0.95, 0.52, 0.14, 0.035))
	for index in range(29):
		var y: int = (index * 89 + gui_ticks * 5) % 540
		var x: int = (index * 163 + 9700 - y / 4) % 960
		world.draw_line(Vector2(x, y), Vector2(x - 6, y + 16), Color(0.56, 0.84, 0.91, 0.15), 1.5)

func _super_tier_in_progress() -> int:
	if reduce_fx or game.state.over:
		return 0
	var tier := 0
	for fighter in game.state.fighters:
		if fighter.state == "attack":
			var mv: String = String(fighter.move)
			if mv.begins_with("climax") or mv.begins_with("cheat_"):
				tier = maxi(tier, 2)
			elif mv in ["super", "super_2"] and int(fighter.move_frame) <= 14:
				tier = maxi(tier, 1)
	return tier

func _reference_fighter() -> String:
	if screen in ["fight", "tutorial"]:
		return game.state.fighters[0].id
	return fighter_id_at(opponent_selection if screen == "select" and selecting_player == 1 else selection)
