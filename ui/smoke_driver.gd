extends RefCounted
## Window smoke test (sh tools/run.sh -- --smoke): drives menus, a fight, a
## replay round-trip and the effect showcases, printing a marker per stage and
## saving screenshots to builds/.

const Combat = preload("res://core/combat.gd")
const AI = preload("res://characters/ai.gd")
const MatchReview = preload("res://ui/match_review.gd")

const SHOWCASES := [
	["super", ["vale", "atlas"], [525, 771], true, 6],
	["wave", ["nox", "cinder"], [456, 976], true, 17],
	["spin", ["vale", "atlas"], [499, 739], false, 12],
	["launcher", ["cinder", "vale"], [504, 582], false, 10],
	["roll", ["vale", "atlas"], [509, 592], false, 14],
	["crouch-punch", ["atlas", "cinder"], [507, 650], false, 15],
	["air-punch", ["cinder", "atlas"], [507, 642], false, 9],
	["style-cinder", ["cinder", "atlas"], [504, 624], false, 10],
	["style-vale", ["vale", "cinder"], [504, 616], false, 8],
	["style-atlas", ["atlas", "vale"], [504, 632], false, 13],
	["style-nox", ["nox", "cinder"], [480, 712], false, 14],
	["style-bianca", ["bianca", "cinder"], [488, 680], false, 14],
	["tariq-wave", ["tariq", "atlas"], [456, 848], false, 17],
	["climax", ["vale", "atlas"], [518, 611], false, 11],
	["crouch-sweep", ["cinder", "vale"], [512, 618], false, 12],
	["heavy-kick", ["cinder", "vale"], [512, 602], false, 18],
	["super-pillar", ["cinder", "atlas"], [448, 704], true, 16],
	["special-clone", ["bianca", "cinder"], [472, 696], false, 13],
	["special-tornado", ["suri", "atlas"], [448, 848], false, 16],
	["kofi-toss", ["kofi", "atlas"], [512, 595], false, 24],
	["ren-roll", ["ren", "cinder"], [512, 602], false, 20],
	["dae-swing", ["dae", "jin"], [576, 648], false, 20],
	["mateo-ride", ["mateo", "atlas"], [512, 595], false, 20],
	["backdash", ["vale", "atlas"], [576, 672], false, 10],
	["boss-phase2", ["cinder", "ember"], [544, 621], false, 6],
	["rival-intro", ["atlas", "ren"], [432, 848], false, 20],
	["stage-snow_bridge", ["luana", "olga"], [504, 624], false, 10],
	["stage-foundry", ["akira", "mateo"], [504, 624], false, 10],
]

var host
var started := false
var frames := 0

func _init(game_host) -> void:
	host = game_host

func key(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	host._unhandled_key_input(event)

func _select() -> void:
	assert(host.screen == "tutorial")
	var incomplete: Array = load("res://tests/tutorial_driver.gd").finish(host)
	assert(incomplete.is_empty(), str(incomplete))
	key(KEY_ENTER)
	assert(host.screen == "select" and host.mode == 0)
	key(KEY_ENTER)
	assert(host.screen == "fight")
	print("MENU_FLOW_OK")
	key(KEY_ESCAPE)
	key(KEY_Q)
	key(KEY_DOWN)
	key(KEY_ENTER)
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	key(KEY_ENTER)
	assert(host.screen == "select" and host.selecting_player == 1 and host.selection == 2)
	key(KEY_ESCAPE)
	assert(host.screen == "select" and host.selecting_player == 0 and host.selection == 2)
	key(KEY_ENTER)
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	key(KEY_F4)
	assert(host.show_moves and host._reference_fighter() == "nox")
	key(KEY_ESCAPE)
	assert(not host.show_moves and host.opponent_selection == 3)
	key(KEY_DOWN)
	assert(host.opponent_selection == 8 and host._reference_fighter() == "akira")
	key(KEY_UP)
	assert(host.opponent_selection == 3 and host._reference_fighter() == "nox")

func begin() -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	capture("tutorial")
	print("TUTORIAL_WINDOW_OK")
	_select()
	started = true

func tick() -> void:
	if not started:
		return
	frames += 1
	if frames == 12:
		assert(host.screen == "select" and host.selecting_player == 1)
		capture("select")
		key(KEY_ENTER)
		assert(host.screen == "fight" and host.game.state.fighters[0].id == "atlas" and host.game.state.fighters[1].id == "nox")
		print("FOUR_ROSTER_FLOW_OK")
	if host.game.state.tick == 180:
		capture("fight")
	if host.game.state.tick == 240:
		var expected: String = JSON.stringify(host._sim_snapshot())
		host._save_replay()
		host._load_replay()
		for pair in host.replay:
			host._sim_step(pair)
		assert(host.replay.size() == 240 and JSON.stringify(host._sim_snapshot()) == expected)
		print("REPLAY_FILE_OK inputs=", host.replay.size())
		var texture_mb := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0
		print("TEXTURE_MEM_OK mb=%d resident=%s" % [int(texture_mb), str(host.art.resident())])
		assert(texture_mb <= 400.0)
		print("WINDOW_SMOKE_OK tick=", host.game.state.tick)
		host.review.reset()
		host.replay.clear()
		for tick in range(40000):
			if host.match_over():
				break
			host._step_animation([AI.input_for(host.game.state, 0), AI.input_for(host.game.state, 1)])
		assert(host.match_over())

func capture(kind: String) -> void:
	var height := DisplayServer.window_get_size().y
	var saved: int = host.get_viewport().get_texture().get_image().save_png("res://builds/v%d-%s-%d.png" % [Combat.REPLAY_VERSION, kind, height])
	assert(saved == OK)

func showcase() -> void:
	host.showcase_index += 1
	if host.showcase_index >= SHOWCASES.size():
		print("SUPER_ART_OK")
		host.get_tree().quit()
		return
	var shot: Array = SHOWCASES[host.showcase_index]
	host.mode = 2
	var sc_opts := {"training": true, "refill_meter": false, "spawn": shot[2]}
	host.flow = null
	host.game = Combat.new(shot[1], sc_opts)
	var stage_id := "harbor_night"
	if String(shot[0]).begins_with("stage-"):
		stage_id = String(shot[0]).substr(6)
	elif "ember" in shot[1]:
		stage_id = host.BOSS_STAGE
	host.apply_stage(stage_id)
	host._reset_presentation()
	var neutral := {"x": 0, "y": 0, "buttons": 0}
	if shot[0] in ["kofi-toss", "ren-roll", "dae-swing", "mateo-ride"]:
		host._step_animation([{"x": 1, "y": 0, "buttons": 4}, neutral])
		host._play_events()
		host._tick_fx()
		for _t in range(int(shot[4])):
			host._step_animation([neutral, neutral])
			host._play_events()
			host._tick_fx()
		assert(host.game.state.fighters[0].state == "throw_hold", "Showcase %s failed to hold the throw (state=%s)" % [shot[0], host.game.state.fighters[0].state])
	elif shot[0] == "backdash":
		for bd_in in [{"x": -1, "y": 0, "buttons": 0}, neutral, {"x": -1, "y": 0, "buttons": 0}]:
			host._step_animation([bd_in, neutral])
			host._play_events()
			host._tick_fx()
		for _t in range(int(shot[4])):
			host._step_animation([neutral, neutral])
			host._play_events()
			host._tick_fx()
		assert(host.game.state.fighters[0].state == "backdash", "Showcase backdash failed (state=%s)" % host.game.state.fighters[0].state)
	elif shot[0] == "boss-phase2":
		host.game.state.fighters[1].hp = 710
		host._step_animation([{"x": 0, "y": 0, "buttons": 4}, neutral])
		host._play_events()
		host._tick_fx()
		for _t in range(14):
			host._step_animation([neutral, neutral])
			host._play_events()
			host._tick_fx()
		assert(int(host.game.state.fighters[1].phase) == 2, "Showcase boss-phase2 failed to trigger Phase 2")
	elif shot[0] == "rival-intro":
		host.intro_bubbles = MatchReview.rival_lines(shot[1][0], shot[1][1], host.rival_table)
		host.intro_ticks = 45
		for _t in range(int(shot[4])):
			host._step_animation([neutral, neutral])
			host._play_events()
			host._tick_fx()
		assert(not host.intro_bubbles[0].is_empty(), "Showcase rival-intro has no rival lines")
	else:
		var command := [{"y": 1}, {"x": 1, "y": 1}, {"x": 1}]
		if shot[3]:
			command += command.duplicate(true)
		command[-1] = {"x": 1, "buttons": 4 if shot[3] else 1}
		match shot[0]:
			"roll": command = [{"buttons": 3}]
			"crouch-punch": command = [{"y": 1, "buttons": 4}]
			"air-punch": command = [{"y": -1}, neutral, neutral, neutral, neutral, {"buttons": 4}]
			"climax": command = [{"y": 1}, {"x": 1, "y": 1}, {"x": 1}, {"y": 1}, {"x": 1, "y": 1}, {"x": 1, "buttons": 8}]
			"crouch-sweep": command = [{"y": 1, "buttons": 8}]
			"heavy-kick": command = [{"buttons": 8}]
		if String(shot[0]).begins_with("style-") or String(shot[0]).begins_with("stage-"):
			command = [{"buttons": 4}]
		for input in command:
			host._step_animation([input, neutral])
			host._play_events()
			host._tick_fx()
		for tick in range(int(shot[4])):
			host._step_animation([neutral, neutral])
			host._play_events()
			host._tick_fx()
		match shot[0]:
			"super", "super-pillar": assert(host.game.state.fighters[0].move == "super")
			"climax": assert(host.game.state.fighters[0].move == "climax")
			"wave", "tariq-wave", "special-tornado": assert(host.game.state.waves.size() == 1)
			"spin", "special-clone": assert(host.game.state.fighters[0].move == "special")
			"launcher": assert(host.game.state.fighters[1].y < 0)
			"roll": assert(host.game.state.fighters[0].x > host.game.state.fighters[1].x)
			"crouch-punch": assert(host.game.state.fighters[0].move == "crouch_c")
			"crouch-sweep": assert(host.game.state.fighters[0].move == "crouch_d")
			"heavy-kick": assert(host.game.state.fighters[0].move == "d")
			"air-punch": assert(host.game.state.fighters[0].move == "air_c")
			"style-atlas": assert(host.game.state.fighters[1].state == "down")
			"style-cinder", "style-vale", "style-nox", "style-bianca": assert(host.game.state.fighters[1].hp < host.game.data[1].health)
	host._update_camera(true)
	host._refresh_view()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	capture(shot[0])
	showcase.call_deferred()

