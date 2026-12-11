extends SceneTree
# 20 x 20 ordered pairings, Normal vs Normal, two AI decision streams (760 rounds):
# invariants, sampled snapshot restores, an acyclic cancel graph and the v2 balance targets.
const Combat = preload("res://core/combat.gd")
const AI = preload("res://characters/ai.gd")
const IDS = Combat.ROSTER
const SEEDS := [0, 1]
var failures := 0

func require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var results: Array = []
	var wins := {}
	var games := {}
	var sides := [0, 0, 0]
	var ticks_total := 0
	var max_combo := 0
	var max_combo_pct := 0
	var supers := 0
	for seed in SEEDS:
		for p1_idx in range(IDS.size()):
			for p2_idx in range(IDS.size()):
				var first: String = IDS[p1_idx]
				var second: String = IDS[p2_idx]
				var g = Combat.new([first, second])
				var restored = Combat.new([first, second])
				var count := 0
				var combo_damage := [0, 0]
				while not g.state.over and count < 9000:
					var inputs := [AI.input_for(g.state, 0, 1, g.data, seed), AI.input_for(g.state, 1, 1, g.data, seed)]
					g.step(inputs)
					if seed == 0 and p1_idx == p2_idx:
						if count == 300:
							restored.restore(JSON.parse_string(JSON.stringify(g.snapshot())))
						elif count > 300 and count <= 540:
							restored.step(inputs)
							if count % 120 == 0:
								require(JSON.stringify(g.snapshot()) == JSON.stringify(restored.snapshot()), "snapshot divergence " + first)
					for e in g.events:
						if e.type == "move_start" and e.move in ["super", "climax"]:
							supers += 1
						elif e.type == "hit":
							var t: int = int(e.target)
							if int(e.get("combo", 1)) <= 1:
								combo_damage[t] = 0
							combo_damage[t] += int(e.damage)
							max_combo = maxi(max_combo, int(e.get("combo", 1)))
							max_combo_pct = maxi(max_combo_pct, combo_damage[t] * 100 / int(g.state.fighters[t].max_hp))
					for i in range(2):
						var f: Dictionary = g.state.fighters[i]
						require(f.x >= Combat.STAGE_LEFT and f.x <= Combat.STAGE_RIGHT, "boundary invariant")
						require(f.hp >= 0 and f.hp <= f.max_hp, "health invariant")
						require(f.meter >= 0 and f.meter <= 3000, "meter invariant")
					count += 1
				require(g.state.over, "match failed to terminate " + first + " vs " + second)
				results.append({"seed": seed, "p1": first, "p2": second, "ticks": count, "winner": g.state.winner})
				if first == second:
					continue
				ticks_total += count
				var w: int = int(g.state.winner)
				sides[w if w >= 0 else 2] += 1
				games[first] = games.get(first, 0) + 1
				games[second] = games.get(second, 0) + 1
				if w >= 0:
					var winner_id: String = first if w == 0 else second
					wins[winner_id] = wins.get(winner_id, 0) + 1
	for id in IDS:
		var g = Combat.new([id, id])
		for key in g.data[0].moves:
			var m: Dictionary = g.data[0].moves[key]
			require(m.startup > 0 and m.active > 0 and m.recovery > 0, "invalid frame data " + id + "/" + key)
			require(not _cycle(g.data[0].moves, key, []), "cancel cycle " + id + "/" + key)
	var rounds: int = sides[0] + sides[1] + sides[2]
	var p1_rate: int = sides[0] * 100 / rounds
	var mean_ticks: int = ticks_total / rounds
	var supers_per_round: float = float(supers) / float(results.size())
	var rates := {}
	for id in games:
		rates[id] = wins.get(id, 0) * 100 / games[id]
		require(rates[id] >= 35 and rates[id] <= 65, "%s wins %d%% (target 35-65%%)" % [id, rates[id]])
	require(p1_rate >= 45 and p1_rate <= 55, "P1 wins %d%% of rounds (target 45-55%%)" % p1_rate)
	require(mean_ticks >= 1800 and mean_ticks <= 3600, "mean round %d ticks (target 1800-3600)" % mean_ticks)
	require(max_combo <= 12 and max_combo_pct <= 55, "longest combo %d hits / %d%% health (target <= 12 / 55%%)" % [max_combo, max_combo_pct])
	require(supers_per_round >= 0.6 and supers_per_round <= 1.5, "%.2f supers per round (target 0.6-1.5)" % supers_per_round)
	var report := {
		"fighters": IDS.size(), "seeds": SEEDS, "rounds": results.size(), "p1_rate": p1_rate, "mean_ticks": mean_ticks,
		"max_observed_combo": max_combo, "max_combo_health_pct": max_combo_pct, "supers_per_round": supers_per_round,
		"win_rates": rates, "failures": failures, "matches": results,
	}
	var file := FileAccess.open("res://builds/roster_report.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  "))
	print("ROSTER_QA matches=", results.size(), " failures=", failures, " p1=", p1_rate, "% mean_ticks=", mean_ticks, " max_combo=", max_combo)
	quit(1 if failures else 0)

func _cycle(moves: Dictionary, key: String, trail: Array) -> bool:
	if key in trail:
		return true
	var next := trail.duplicate()
	next.append(key)
	for cancel in moves[key].cancels:
		if _cycle(moves, cancel, next):
			return true
	return false
