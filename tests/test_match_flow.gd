extends SceneTree
# Best-of-three MatchFlow: round results, draws, meter carry-over and determinism.
const MatchFlow = preload("res://core/match_flow.gd")
const AI = preload("res://characters/ai.gd")
const NEUTRAL := {"x": 0, "y": 0, "buttons": 0}
var failures := 0

func _initialize() -> void:
	_two_nil()
	_two_one()
	_draws()
	_meter_carry()
	_snapshots()
	_ai_replay()
	print("MATCH_FLOW_QA failures=", failures)
	quit(1 if failures else 0)

# Ends the current round with `loser` (0, 1 or -1 for a double KO) and advances to the next fight.
func _finish_round(flow, loser: int) -> void:
	if loser == -1:
		flow.combat.state.fighters[0].hp = 0
		flow.combat.state.fighters[1].hp = 0
	else:
		flow.combat.state.fighters[loser].hp = 0
	flow.step([NEUTRAL, NEUTRAL])
	var guard := 0
	while not flow.state.over and flow.state.phase != "fight" and guard < 400:
		flow.step([NEUTRAL, NEUTRAL])
		guard += 1

func _two_nil() -> void:
	var flow = MatchFlow.new(["cinder", "vale"])
	_finish_round(flow, 1)
	_require(not flow.state.over and int(flow.state.round) == 2 and flow.state.wins == [1, 0], "after one round the score is 1-0 and round 2 starts")
	_require(int(flow.combat.state.fighters[1].hp) == int(flow.combat.data[1].health), "health resets for the next round")
	_finish_round(flow, 1)
	_require(flow.state.over and int(flow.state.winner) == 0 and flow.state.results == [0, 0], "2-0 ends the match for P1")

func _two_one() -> void:
	var flow = MatchFlow.new(["atlas", "nox"])
	_finish_round(flow, 1)
	_finish_round(flow, 0)
	_require(flow.is_final_round() and not flow.state.over, "1-1 makes the next round the final round")
	_finish_round(flow, 0)
	_require(flow.state.over and int(flow.state.winner) == 1 and flow.state.results == [0, 1, 1], "2-1 comeback wins the match for P2")

func _draws() -> void:
	var flow = MatchFlow.new(["cinder", "vale"])
	for i in range(MatchFlow.MAX_ROUNDS):
		_finish_round(flow, -1)
	_require(flow.state.over and int(flow.state.winner) == -1 and flow.state.results.size() == MatchFlow.MAX_ROUNDS, "five drawn rounds end in a drawn match")
	flow = MatchFlow.new(["cinder", "vale"])
	_finish_round(flow, -1)
	_require(not flow.state.over and flow.state.wins == [0, 0] and int(flow.state.round) == 2, "a double KO awards no round")

func _meter_carry() -> void:
	var flow = MatchFlow.new(["cinder", "vale"])
	flow.combat.state.fighters[0].meter = 1500
	flow.combat.state.fighters[1].meter = 400
	_finish_round(flow, 1)
	_require(int(flow.combat.state.fighters[0].meter) == 1500 and int(flow.combat.state.fighters[1].meter) == 400, "meter carries over between rounds")

func _snapshots() -> void:
	for phase in ["round_end", "ready", "fight"]:
		var flow = MatchFlow.new(["kofi", "suri"])
		flow.combat.state.fighters[1].hp = 0
		var guard := 0
		flow.step([NEUTRAL, NEUTRAL])
		while flow.state.phase != phase and guard < 400:
			flow.step([NEUTRAL, NEUTRAL])
			guard += 1
		var copy = MatchFlow.new()
		copy.restore(JSON.parse_string(JSON.stringify(flow.snapshot())))
		for t in range(240):
			var pair := [AI.input_for(flow.combat.state, 0, 1, flow.combat.data), AI.input_for(flow.combat.state, 1, 1, flow.combat.data)]
			flow.step(pair)
			copy.step(pair)
		_require(JSON.stringify(flow.snapshot()) == JSON.stringify(copy.snapshot()), "snapshot restore during %s reproduces the future" % phase)

func _ai_replay() -> void:
	var flow = MatchFlow.new(["cinder", "atlas"])
	var inputs: Array = []
	var ticks := 0
	while not flow.state.over and ticks < 40000:
		var pair := [AI.input_for(flow.combat.state, 0, 2, flow.combat.data), AI.input_for(flow.combat.state, 1, 1, flow.combat.data)]
		inputs.append(pair)
		flow.step(pair)
		ticks += 1
	_require(flow.state.over and flow.state.results.size() >= 2, "an AI match finishes as best of three (%d rounds, %d ticks)" % [flow.state.results.size(), ticks])
	var again = MatchFlow.new(["cinder", "atlas"])
	for pair in inputs:
		again.step(pair)
	_require(JSON.stringify(again.snapshot()) == JSON.stringify(flow.snapshot()), "one continuous input stream replays every round identically")

func _require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
