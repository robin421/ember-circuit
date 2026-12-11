extends SceneTree
const Combat = preload("res://core/combat.gd")
const AI = preload("res://characters/ai.gd")
var count := 0
var failures := 0
func check(value: bool, label: String) -> void:
	count += 1
	if not value:
		failures += 1
		push_error("FAIL: "+label)
	else: print("PASS: "+label)
func neutral() -> Dictionary:
	return {"x":0,"y":0,"buttons":0}
func close_game():
	var g = Combat.new(["cinder","cinder"])
	g.state.fighters[0].x = 40000
	g.state.fighters[1].x = 44600
	return g
func _initialize() -> void:
	var g = Combat.new()
	for t in range(100): g.step([{"x":-1}, {"x":1}])
	check(g.state.fighters[0].x >= 5000 and g.state.fighters[1].x <= 91000,"stage boundaries")
	g = close_game()
	g.step([{"buttons":1},neutral()])
	for t in range(3): g.step([neutral(),neutral()])
	check(g.state.fighters[1].hp == 1000,"startup has no hitbox")
	g.step([neutral(),neutral()])
	check(g.state.fighters[1].hp == 965,"active frame deals configured damage")
	var x = g.state.fighters[0].x
	var frame = g.state.fighters[0].move_frame
	g.step([{"x":1},neutral()])
	check(g.state.fighters[0].x==x and g.state.fighters[0].move_frame==frame,"hitstop freezes movement and move frame")
	for t in range(40): g.step([neutral(),neutral()])
	check(g.state.fighters[1].hp==965,"one hit per attack")
	g = close_game()
	for t in range(5): g.step([{"buttons":1 if t==0 else 0},{"x":1}])
	check(g.state.fighters[1].hp==1000 and g.state.fighters[1].state=="block","hold back blocks mid")
	g = close_game()
	for t in range(7): g.step([{"buttons":2 if t==0 else 0},{"x":1}])
	check(g.state.fighters[1].hp<1000,"low defeats standing guard")
	g = close_game()
	for t in range(7): g.step([{"buttons":2 if t==0 else 0},{"x":1,"y":1}])
	check(g.state.fighters[1].hp==1000,"crouching guard blocks low")
	g = close_game()
	for t in range(5): g.step([{"buttons":1 if t==0 else 0},{"buttons":1 if t==0 else 0}])
	check(g.state.fighters[0].hp<1000 and g.state.fighters[1].hp<1000,"simultaneous attacks trade")
	g = Combat.new()
	g.step([{"y":-1},neutral()])
	for t in range(50): g.step([neutral(),neutral()])
	check(g.state.fighters[0].y==0,"jump lands")
	g = Combat.new()
	for input in [{"y":1},{"x":1,"y":1},{"x":1,"buttons":1}]: g.step([input,neutral()])
	check(g.state.fighters[0].move=="special","236+A motion")
	g = Combat.new()
	g.state.fighters[0].meter = 1000
	for input in [{"y":1},{"x":1,"y":1},{"x":1},{"y":1},{"x":1,"y":1},{"x":1,"buttons":4}]: g.step([input,neutral()])
	check(g.state.fighters[0].move=="super" and g.state.fighters[0].meter==0,"double quarter circle and super meter cost")
	g = close_game()
	for t in range(5): g.step([{"buttons":1 if t==0 else 0},neutral()])
	for input in [{"y":1},{"x":1,"y":1},{"x":1,"buttons":1}]: g.step([input,neutral()])
	for t in range(5): g.step([neutral(),neutral()])
	check(g.state.fighters[0].move=="special","confirmed normal cancels into buffered special during hitstop")
	g = close_game()
	g.state.fighters[0].stun=3
	g.state.fighters[0].state="hit"
	g.step([{"buttons":1},neutral()])
	for t in range(3): g.step([neutral(),neutral()])
	check(g.state.fighters[0].move=="a","six frame buffer survives stun")
	g = Combat.new()
	g.state.fighters[0].x=60000
	g.state.fighters[1].x=40000
	g.step([neutral(),neutral()])
	check(g.state.fighters[0].facing==-1 and g.state.fighters[1].facing==1,"facing updates after side switch")
	g = close_game()
	for t in range(100): g.step([{"x":1},{"x":-1}])
	check(absi(g.state.fighters[0].x-g.state.fighters[1].x)>=4200,"pushboxes prevent grounded crossing")
	g = Combat.new()
	var inputs: Array = []
	for t in range(300):
		var pair := [AI.input_for(g.state,0),AI.input_for(g.state,1)]
		inputs.append(pair)
		g.step(pair)
	var serialized: String = JSON.stringify(g.snapshot())
	var h = Combat.new()
	for pair in inputs: h.step(pair)
	check(JSON.stringify(h.snapshot())==serialized,"input replay deterministic")
	var restored = Combat.new()
	restored.restore(JSON.parse_string(serialized))
	for t in range(100):
		var pair := [AI.input_for(g.state,0),AI.input_for(g.state,1)]
		g.step(pair)
		restored.step(pair)
	check(JSON.stringify(g.snapshot())==JSON.stringify(restored.snapshot()),"JSON snapshot restore reproduces future")
	g = close_game()
	g.state.fighters[1].hp=1
	for t in range(5): g.step([{"buttons":1 if t==0 else 0},neutral()])
	check(g.state.over and g.state.winner==0,"KO resolves winner")
	g = Combat.new()
	g.state.time=1
	g.step([neutral(),neutral()])
	check(g.state.over and g.state.winner==-1,"timeout draw")
	g = Combat.new()
	g.step([{"y":-1},neutral()])
	check(g.state.fighters[0].state=="prejump","v02 four frame jump startup")
	for t in range(12): g.step([neutral(),neutral()])
	var hop_y: int = g.state.fighters[0].y
	var full = Combat.new()
	full.step([{"y":-1},neutral()])
	for t in range(12): full.step([{"y":-1},neutral()])
	check(full.state.fighters[0].y < hop_y,"v02 held jump higher than tap hop")
	g = Combat.new()
	g.step([{"x":1},neutral()])
	g.step([neutral(),neutral()])
	g.step([{"x":1},neutral()])
	check(g.state.fighters[0].state=="run","v02 double forward runs")
	g = Combat.new()
	g.step([{"buttons":3},neutral()])
	check(g.state.fighters[0].state=="evade" and g.state.fighters[0].invulnerable>0,"v02 AB evasive startup")
	for t in range(20): g.step([neutral(),neutral()])
	check(g.state.fighters[0].state=="evade" and g.state.fighters[0].invulnerable==0,"v02 evade recovery is punishable")
	g = Combat.new()
	g.state.fighters[0].meter=1000
	g.step([{"buttons":6},neutral()])
	check(g.state.fighters[0].meter==1000 and g.state.fighters[0].state!="burst","v2 removed burst: LK+HP spends no meter")
	g = Combat.new()
	var plain = Combat.new()
	for t in range(40):
		var extra := {"x":1 if t < 20 else 0,"y":0,"buttons":4 if t == 21 else 0,"cheat":(t % 3) + 1,"macro":(t % 3) + 1}
		g.step([extra,neutral()])
		plain.step([{"x":extra.x,"y":0,"buttons":extra.buttons},neutral()])
	check(JSON.stringify(g.snapshot())==JSON.stringify(plain.snapshot()),"v2 protocol ignores legacy cheat/macro input keys")
	g = Combat.new()
	g.state.hitstop=12
	g.step([{"buttons":1},neutral()])
	for t in range(12): g.step([neutral(),neutral()])
	check(g.state.fighters[0].move=="a","v02 hitstop preserves command buffer")
	g = Combat.new()
	g = close_game()
	for t in range(4): g.step([{"x":1,"buttons":4 if t==0 else 0},neutral()])
	check(g.state.fighters[1].state=="thrown" and g.state.fighters[0].state=="throw_hold","forward HP starts the scripted close throw")
	g.step([neutral(),{"buttons":4}])
	check(g.state.fighters[1].state=="idle" and g.state.fighters[1].hp==1000,"HP breaks the close throw inside the tech window")
	g = close_game()
	var throw_total := 0
	for stage in g.data[0].moves.throw.throw_script.stages: throw_total += int(stage.damage)
	for t in range(140):
		g.step([{"x":1,"buttons":4 if t==0 else 0},neutral()])
		if g.state.fighters[1].state=="down": break
	check(g.state.fighters[1].state=="down" and g.state.fighters[1].hp==1000-throw_total and throw_total==130,"unteched throw plays every stage, deals 130 and knocks down")
	while g.state.hitstop > 0: g.step([neutral(),neutral()])
	g.step([neutral(),{"buttons":3}])
	check(g.state.fighters[1].action_timer<=8,"v02 AB quick recovery")
	g = Combat.new(["atlas","nox"])
	check(g.data[0].moves.special.kind=="command_throw" and g.data[1].moves.special.hitbox[0]+g.data[1].moves.special.hitbox[2]>=190,"v02 grappler and zoner distinct move archetypes")
	g.state.fighters[0].x=40000
	g.state.fighters[1].x=45000
	for input in [{"y":1},{"x":1,"y":1},{"x":1,"buttons":1}]: g.step([input,{"x":1}])
	for t in range(7): g.step([neutral(),{"x":1}])
	check(g.state.fighters[1].hp<950,"v02 command throw defeats guard")
	g = Combat.new()
	g = Combat.new(["atlas","vale"],{"training":true})
	g.state.fighters[1].hp=100
	for t in range(100): g.step([neutral(),neutral()])
	check(g.state.time==5940 and g.state.fighters[1].hp==920 and g.state.fighters[0].meter==3000,"v02 training infinite timer resources and idle healing")
	var training_restore = Combat.new()
	training_restore.restore(JSON.parse_string(JSON.stringify(g.snapshot())))
	training_restore.step([neutral(),neutral()])
	g.step([neutral(),neutral()])
	check(JSON.stringify(g.snapshot())==JSON.stringify(training_restore.snapshot()),"v02 training rules preserved in serialized state")
	g = close_game()
	for t in range(4): g.step([{"x":1,"buttons":4 if t==0 else 0},{"x":-1,"buttons":4 if t==0 else 0}])
	check(g.state.fighters[0].hp==1000 and g.state.fighters[1].hp==1000 and g.state.fighters[0].throw_immune>0,"v02 simultaneous normal throws tech without side advantage")
	g = Combat.new()
	var start := Time.get_ticks_usec()
	for t in range(10000):
		if g.state.over: g=Combat.new()
		g.step([AI.input_for(g.state,0),AI.input_for(g.state,1)])
	print("BENCHMARK 10000 ticks usec=",Time.get_ticks_usec()-start)
	print("RESULT ",count-failures,"/",count," passed")
	quit(1 if failures else 0)
