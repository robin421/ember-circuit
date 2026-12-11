extends RefCounted
# Best-of-three match wrapper around single-round Combat instances.
# Deterministic and JSON-serialisable like Combat: one continuous input stream drives
# every round, round transitions are fixed-length phases, meter carries over.
const Combat = preload("res://core/combat.gd")
const WINS_NEEDED = 2
const MAX_ROUNDS = 5
const ROUND_END_TICKS = 120
const READY_TICKS = 60

var combat
var state: Dictionary

func _init(ids: Array = ["cinder", "vale"], options: Dictionary = {}) -> void:
	state = {
		"ids": ids.duplicate(), "options": options.duplicate(true),
		"round": 1, "wins": [0, 0], "results": [],
		"phase": "fight", "phase_timer": 0, "over": false, "winner": -1,
	}
	combat = Combat.new(ids, options)

func step(inputs: Array) -> void:
	if state.over:
		return
	match String(state.phase):
		"fight":
			combat.step(inputs)
			if combat.state.over:
				var winner: int = int(combat.state.winner)
				if winner >= 0:
					state.wins[winner] = int(state.wins[winner]) + 1
				state.results.append(winner)
				state.phase = "round_end"
				state.phase_timer = ROUND_END_TICKS
		"round_end":
			# The finished round keeps animating (KO fall, victory pose) but its logic is frozen.
			combat.events.clear()
			state.phase_timer = int(state.phase_timer) - 1
			if int(state.phase_timer) <= 0:
				_after_round()
		"ready":
			combat.events.clear()
			state.phase_timer = int(state.phase_timer) - 1
			if int(state.phase_timer) <= 0:
				state.phase = "fight"

func _after_round() -> void:
	var wins: Array = state.wins
	var decided: bool = int(wins[0]) >= WINS_NEEDED or int(wins[1]) >= WINS_NEEDED
	if decided or int(state.round) >= MAX_ROUNDS:
		state.over = true
		state.phase = "over"
		state.winner = 0 if int(wins[0]) > int(wins[1]) else (1 if int(wins[1]) > int(wins[0]) else -1)
		return
	state.round = int(state.round) + 1
	var options: Dictionary = state.options.duplicate(true)
	options["initial_meter_p1"] = int(combat.state.fighters[0].meter)
	options["initial_meter_p2"] = int(combat.state.fighters[1].meter)
	combat = Combat.new(state.ids, options)
	state.phase = "ready"
	state.phase_timer = READY_TICKS

func is_final_round() -> bool:
	return int(state.wins[0]) == WINS_NEEDED - 1 and int(state.wins[1]) == WINS_NEEDED - 1

func match_point(index: int) -> bool:
	return int(state.wins[index]) == WINS_NEEDED - 1

func snapshot() -> Dictionary:
	return {"flow": state.duplicate(true), "combat": combat.snapshot()}

func restore(value: Dictionary) -> void:
	state = _normalize(value.flow)
	combat = Combat.new(state.ids, state.options)
	combat.restore(value.combat)

func _normalize(value):
	if value is float:
		return int(value)
	if value is Dictionary:
		var result := {}
		for key in value: result[key] = _normalize(value[key])
		return result
	if value is Array:
		var result: Array = []
		for item in value: result.append(_normalize(item))
		return result
	return value
