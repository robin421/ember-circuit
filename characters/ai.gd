extends RefCounted
# Reproducible decisions: no hidden timers/RNG, all choices derive from snapshot.
# Difficulty controls reaction cadence, defense discipline and conversion attempts.
static func input_for(state: Dictionary, index: int, difficulty: int = 1, definitions: Array = []) -> Dictionary:
	var f: Dictionary = state.fighters[index]
	var foe: Dictionary = state.fighters[1-index]
	var distance := absi(int(f.x-foe.x))
	var tick := int(state.tick)
	var cadence: int = [24,14,8][clampi(difficulty,0,2)]
	var decision := (tick + index*5) % cadence
	var desired: int = {"cinder":6500,"vale":4900,"atlas":5200,"nox":13500}.get(f.id,6500)
	var x := int(f.facing) if distance > desired else 0
	var y := 0
	var buttons := 0
	if f.state == "thrown":
		return {"x":0,"y":0,"buttons":4 if difficulty>0 and tick%3==0 else 0}
	if f.state == "down":
		return {"x":0,"y":0,"buttons":3 if difficulty>0 and tick%5==0 else 0}
	# Guard is not omniscient: reaction delay and periodic mistakes are deliberate.
	if foe.state == "attack" and int(foe.move_frame)>[10,6,3][clampi(difficulty,0,2)] and distance<16000 and tick%100 < 55+difficulty*15:
		x = -int(f.facing)
		var level: String = definitions[1-index].moves[foe.move].level if not definitions.is_empty() else ("low" if foe.move=="b" else "mid")
		y = 1 if level=="low" else 0
		return {"x":x,"y":y,"buttons":0}
	if f.id=="nox" and distance<9000:
		x = -int(f.facing)
	if decision==0 and distance<desired+3500:
		var choice := (tick/cadence+index)%4
		buttons = 1 << choice
		if f.id=="atlas" and distance<7600:
			x = int(f.facing)
			buttons = 4
		elif f.id=="nox": buttons = 4 if distance>7000 else 1
		elif foe.state in ["evade","burst"]: buttons = 4
	# Input real quarter-circle motions over six ticks, rather than issuing special commands.
	var cycle := (tick+index*19)%90
	if difficulty>0 and cycle<6 and distance<desired+6000:
		y = 1 if cycle%3<2 else 0
		x = 0 if cycle%3==0 else int(f.facing)
		buttons = (4 if (f.id=="vale" or f.id=="atlas" or f.id=="nox") and (tick / 90) % 2 == 1 else 1) if cycle==5 else 0
	if difficulty > 0 and f.meter >= 1000 and distance < desired + 3000 and tick % 270 < 12:
		var super_tick := tick % 270
		y = 1 if super_tick % 3 < 2 else 0
		x = 0 if super_tick % 3 == 0 else int(f.facing)
		buttons = 4 if super_tick == 11 else 0
	if difficulty>0 and f.state=="attack" and f.confirmed and f.move in ["a","b","c"]:
		var phase := int(state.hitstop)%3
		y = 1 if phase>0 else 0
		x = 0 if phase==2 else int(f.facing)
		buttons = 1 if phase==0 else 0
	if f.id=="vale" and distance>9000 and tick%130==0: y=-1
	return {"x":x,"y":y,"buttons":buttons}
