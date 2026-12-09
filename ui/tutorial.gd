extends RefCounted

const Combat = preload("res://core/combat.gd")
const TITLES := ["移动与跳跃", "轻击与重击", "站防与蹲防", "两种必杀", "超必杀", "挡住后反击"]
const TASKS := [["walk","jump"], ["a","c"], ["mid","low"], ["special","special_alt"], ["super"], ["block","punish"]]
const NEUTRAL := {"x":0,"y":0,"buttons":0}
var lesson := 0
var task := 0
var task_started := 0
var moved_from := 0
var feedback := ""
var feedback_until := 0

func restart(reset_task: bool = true):
	if reset_task:
		task = 0
	task_started = 0
	feedback = ""
	var spawn := [397, 449]
	if lesson == 0:
		spawn = [350, 610]
	if lesson == 3 or lesson == 4:
		spawn = [374, 469]
	if lesson == 5:
		spawn = [68, 120]
	moved_from = spawn[0] * 100
	return Combat.new(["cinder", "atlas" if lesson == 5 else "vale"], {"training":true, "spawn":spawn, "refill_meter":lesson != 4})

func done() -> bool:
	return lesson >= TITLES.size()

func passed() -> bool:
	return not done() and task >= TASKS[lesson].size()

func target() -> String:
	return "" if done() or passed() else TASKS[lesson][task]

func next() -> void:
	lesson += 1
	task = 0

func opponent(state: Dictionary) -> Dictionary:
	if passed() or lesson not in [2, 5]:
		return NEUTRAL
	var foe: Dictionary = state.fighters[1]
	if foe.state in ["attack", "hit", "block", "down", "thrown"]:
		return NEUTRAL
	if absi(int(foe.x - state.fighters[0].x)) > 5200:
		return {"x":foe.facing,"y":0,"buttons":0}
	var rhythm := int(state.tick) - task_started
	if rhythm % 74 != 32:
		return NEUTRAL
	return {"x":0,"y":0,"buttons":8 if lesson == 5 else (2 if target() == "low" else 1)}

func observe(state: Dictionary, events: Array) -> void:
	if passed() or done():
		return
	var goal := target()
	var matched := false
	var fighter: Dictionary = state.fighters[0]
	if state.tick >= feedback_until:
		feedback = ""
	match goal:
		"walk": matched = absi(int(fighter.x) - moved_from) >= 2500
		"jump": matched = fighter.y < 0
	for event in events:
		if event.type == "hit" and event.target == 0 and goal in ["mid","low","block"]:
			feedback = "这次蹲住并按后方向。" if goal == "low" else "受击前先按住后方向。"
			feedback_until = state.tick + 105
		elif event.type == "move_start" and event.target == 0 and goal in ["special","special_alt","super"] and event.move != goal:
			feedback = "刚才出了其他招式。完整输入方向，再按对应攻击键。"
			feedback_until = state.tick + 105
		match goal:
			"a", "c": matched = matched or (event.type == "hit" and event.target == 1 and event.get("move") == goal)
			"mid", "low": matched = matched or (event.type == "block" and event.target == 0 and event.level == goal)
			"special", "special_alt": matched = matched or (event.type == "move_start" and event.target == 0 and event.get("move") == goal)
			"super": matched = matched or (event.type == "move_start" and event.target == 0 and event.get("move") == goal)
			"block": matched = matched or (event.type == "block" and event.target == 0)
			"punish": matched = matched or (event.type == "hit" and event.target == 1 and event.get("punish", false))
	if matched:
		task += 1
		task_started = state.tick
		feedback = ""

func prompt(controls, facing: int) -> Array:
	if passed():
		return ["完成", "Enter 下一课   ·   R 重练   ·   Esc 返回"]
	if done():
		return ["教学完成", "Enter 进入街机选角   ·   T 自由训练"]
	var forward: String = controls.key_label(0, 1 if facing > 0 else 0)
	var back: String = controls.key_label(0, 0 if facing > 0 else 1)
	var down: String = controls.key_label(0, 3)
	var up: String = controls.key_label(0, 2)
	var light: String = controls.key_label(0, 4)
	var heavy: String = controls.key_label(0, 6)
	var diagonal := "↘" if facing > 0 else "↙"
	var arrow := "→" if facing > 0 else "←"
	var motion := "↓ %s %s" % [diagonal, arrow]
	var directions := "按 %s，再同时按 %s＋%s，松开 %s。" % [down, down, forward, down]
	match target():
		"walk": return ["按 %s 或 %s 移动" % [back, forward], "试着往任一方向移动一小段。"]
		"jump": return ["按 %s 跳跃" % up, "长按跳得更高，轻点是小跳。"]
		"a": return ["靠近对手，按 %s 轻击" % light, "轻击起手快，进入近身距离才能命中。"]
		"c": return ["松开方向键，按 %s 重击" % heavy, "同时按前方向会变成近身投。"]
		"mid": return ["按住 %s（后方向）站防" % back, "等对手出拳，按住背离对手的方向。"]
		"low": return ["按住 %s＋%s 蹲防" % [down, back], "等对手扫腿，继续按住两个方向。"]
		"special": return [motion + " ＋ " + light + "  升炉斧", directions + "同时按 " + light + "。"]
		"special_alt": return [motion + " ＋ " + heavy + "  炉门反击", directions + "这次按 " + heavy + "。"]
		"super": return [motion + "  " + motion + " ＋ " + heavy, "快速做两次下前方向，最后按重击。超必杀消耗一格能量。"]
		"block": return ["按住 %s，挡住重锤" % back, "重锤从头顶落下，用站防挡住。"]
		_: return ["靠近后按 %s 反击" % light, "对手还在收招时命中才算成功。等下一次重砸也可以。"]
