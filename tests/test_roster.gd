extends SceneTree
const Combat = preload("res://core/combat.gd")
const AI = preload("res://characters/ai.gd")
const IDS = Combat.ROSTER
var failures := 0

func require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var results: Array = []
	var max_combo := 0
	for p1_idx in range(IDS.size()):
		var first: String = IDS[p1_idx]
		for p2_idx in range(IDS.size()):
			var second: String = IDS[p2_idx]
			var difficulty: int = (p1_idx + p2_idx) % 3
			var g = Combat.new([first, second])
			var restored = Combat.new([first, second])
			var count := 0
			var longest_stun := 0
			var stun_run := [0, 0]
			while not g.state.over and count < 9000:
				var inputs := [AI.input_for(g.state, 0, difficulty, g.data), AI.input_for(g.state, 1, difficulty, g.data)]
				g.step(inputs)
				if count == 300:
					restored.restore(JSON.parse_string(JSON.stringify(g.snapshot())))
				elif count > 300 and count <= 540:
					restored.step(inputs)
					if count % 120 == 0:
						require(JSON.stringify(g.snapshot()) == JSON.stringify(restored.snapshot()), "snapshot divergence " + first + " vs " + second)
				for i in range(2):
					var f: Dictionary = g.state.fighters[i]
					require(f.x >= 5000 and f.x <= 91000, "boundary invariant")
					require(f.hp >= 0 and f.hp <= g.data[i].health, "health invariant")
					require(f.meter >= 0 and f.meter <= 3000, "meter invariant")
					max_combo = maxi(max_combo, int(f.combo))
					stun_run[i] = int(stun_run[i]) + 1 if f.state in ["hit", "block", "down", "thrown"] else 0
					longest_stun = maxi(longest_stun, int(stun_run[i]))
				count += 1
			results.append({"p1": first, "p2": second, "difficulty": difficulty, "ticks": count, "winner": g.state.winner, "over": g.state.over, "max_control_lock_ticks": longest_stun})
			require(g.state.over, "match failed to terminate " + first + " vs " + second)
	# Acyclic cancel graph prevents cancel loops; does not prove all possible links finite.
	for id in IDS:
		var g = Combat.new([id, id])
		for key in g.data[0].moves:
			var m: Dictionary = g.data[0].moves[key]
			require(m.startup > 0 and m.active > 0 and m.recovery > 0, "invalid frame data " + id + "/" + key)
			require(not _cycle(g.data[0].moves, key, []), "cancel cycle " + id + "/" + key)
	var report := {
		"fighters": IDS.size(),
		"matches": results,
		"max_observed_combo": max_combo,
		"failures": failures,
		"scope": "400 ordered 20x20 deterministic AI matches across all 3 difficulty tiers; sampled snapshot restore and cancel graph checks",
	}
	var file := FileAccess.open("res://builds/roster_report.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  "))
	print("ROSTER_QA matches=", results.size(), " failures=", failures, " max_combo=", max_combo)
	quit(1 if failures else 0)

func _cycle(moves: Dictionary, key: String, trail: Array) -> bool:
	if key in trail:
		return true
	var next := trail.duplicate()
	next.append(key)
	var edges: Array = moves[key].cancels.duplicate()
	for mapped in moves[key].get("chain_map", {}).values():
		if mapped not in edges:
			edges.append(mapped)
	if moves[key].has("auto_chain"):
		edges.append(moves[key].auto_chain)
	for cancel in edges:
		if _cycle(moves, cancel, next):
			return true
	return false
