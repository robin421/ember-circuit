extends RefCounted

const Combat = preload("res://core/combat.gd")
const AI = preload("res://characters/ai.gd")
const TITLES := ["四方向移动", "四种普通攻击", "站防与蹲防", "两种必杀", "超必杀", "挡住后反击", "命中确认与连段", "近身投与拆投", "蹲姿与空中攻击", "前滚换边与后滚", "实战考核"]
const TASKS := [["left","right","jump","crouch"], ["a","c","b","d"], ["mid","low"], ["special","special_alt"],
	["super"], ["block","punish"], ["confirm"], ["throw","tech"],
	["crouch_a","crouch_c","air_a","air_c"], ["roll_cross","roll_back"], ["fight"]]
const NEUTRAL := {"x":0,"y":0,"buttons":0}
var lesson := 0
var task := 0
var task_started := 0
var moved_from := 0
var feedback := ""
var feedback_until := 0
var confirmed_cancel := false
var light_connected := false
var failed := false
var under_throw := false

func restart(reset_task: bool = true):
	if reset_task:
		task = 0
	task_started = 0
	feedback = ""
	feedback_until = 0
	confirmed_cancel = false
	light_connected = false
	failed = false
	under_throw = false
	var spawn := [507, 590]
	if lesson == 0 or target() == "fight":
		spawn = [432, 848]
	if lesson == 3 or lesson == 4:
		spawn = [470, 622]
	if lesson == 5:
		spawn = [560, 680]
	moved_from = spawn[0] * 100
	return Combat.new(["cinder", "atlas" if lesson == 5 else "vale"], {"training":target() != "fight", "spawn":spawn, "refill_meter":lesson != 4})

func done() -> bool:
	return lesson >= TITLES.size()

func passed() -> bool:
	return not done() and task >= TASKS[lesson].size()

func target() -> String:
	return "" if done() or passed() else TASKS[lesson][task]

func next() -> void:
	lesson += 1
	task = 0

func opponent(state: Dictionary, definitions: Array) -> Dictionary:
	if target() == "fight":
		return AI.input_for(state,1,0,definitions)
	if passed() or (lesson not in [2,5] and target() != "tech"):
		return NEUTRAL
	var foe: Dictionary = state.fighters[1]
	if foe.state in ["attack", "hit", "block", "down", "thrown"]:
		return NEUTRAL
	if absi(int(foe.x - state.fighters[0].x)) > 8300:
		return {"x":foe.facing,"y":0,"buttons":0}
	var rhythm := int(state.tick) - task_started
	if rhythm % 74 != 32:
		return NEUTRAL
	if target() == "tech":
		return {"x":foe.facing,"y":0,"buttons":4}
	if target() == "low":
		return {"x":0,"y":1,"buttons":2}
	if lesson == 5:
		return {"x":0,"y":1,"buttons":8}
	return {"x":0,"y":0,"buttons":1}

func observe(state: Dictionary, events: Array) -> void:
	if passed() or done():
		return
	var goal := target()
	var matched := false
	var fighter: Dictionary = state.fighters[0]
	under_throw = fighter.state == "thrown"
	if state.tick >= feedback_until:
		feedback = ""
	match goal:
		"left": matched = int(fighter.x) <= moved_from - 1800
		"right": matched = int(fighter.x) >= moved_from + 1800
		"jump": matched = fighter.y < 0
		"crouch": matched = fighter.state == "crouch"
		"fight":
			matched = state.over and state.winner == 0
			failed = state.over and state.winner != 0
	for event in events:
		if event.type == "hit" and event.target == 0 and goal in ["mid","low","block"]:
			feedback = "这次蹲住并按后方向。" if goal == "low" else "受击前先按住后方向。"
			feedback_until = state.tick + 105
		elif event.type == "move_start" and event.target == 0 and goal in ["special","special_alt","super"] and event.move != goal:
			feedback = "刚才出了其他招式。完整输入方向，再按对应攻击键。"
			feedback_until = state.tick + 105
		match goal:
			"a", "b", "c", "d", "crouch_a", "crouch_c", "air_a", "air_c":
				matched = matched or (event.type == "hit" and event.target == 1 and event.get("move") == goal)
			"mid", "low": matched = matched or (event.type == "block" and event.target == 0 and event.level == goal)
			"special", "special_alt": matched = matched or (event.type == "move_start" and event.target == 0 and event.get("move") == goal)
			"super": matched = matched or (event.type == "move_start" and event.target == 0 and event.get("move") == goal)
			"block": matched = matched or (event.type == "block" and event.target == 0)
			"punish": matched = matched or (event.type == "hit" and event.target == 1 and event.get("punish", false))
			"confirm":
				if event.type == "move_start" and event.target == 0:
					if event.move == "a":
						light_connected = false
					confirmed_cancel = light_connected and event.move == "special" and event.get("cancelled_from") == "a"
					if event.move == "special" and not confirmed_cancel:
						feedback = "先确认轻拳命中，在轻拳收招前接必杀。"
						feedback_until = state.tick + 105
				if event.type == "hit" and event.target == 1 and event.get("move") == "a":
					light_connected = true
				matched = matched or (confirmed_cancel and event.type == "hit" and event.target == 1 and event.get("move") == "special")
			"throw": matched = matched or (event.type == "hit" and event.target == 1 and event.get("move") == "throw")
			"tech":
				matched = matched or (event.type == "throw_tech" and event.target == 0)
				if event.type == "hit" and event.target == 0 and event.get("move") == "throw":
					feedback = "要在被抓住时按重拳。等对手再抓一次。"
					feedback_until = state.tick + 105
			"roll_cross": matched = matched or (event.type == "roll_cross" and event.target == 0)
			"roll_back": matched = matched or (event.type == "roll_start" and event.target == 0 and event.back)
	if matched:
		task += 1
		task_started = state.tick
		moved_from = fighter.x
		feedback = ""

func prompt(controls, facing: int) -> Array:
	if passed():
		return ["完成", "Enter 下一课   ·   R 重练   ·   Esc 返回"]
	if done():
		return ["教学完成", "Enter 进入街机选角   ·   T 自由训练"]
	if failed:
		return ["考核未通过", "R 重新挑战   ·   Tab 跳过   ·   Esc 返回"]
	var forward: String = controls.key_label(0, 1 if facing > 0 else 0)
	var back: String = controls.key_label(0, 0 if facing > 0 else 1)
	var down: String = controls.key_label(0, 3)
	var up: String = controls.key_label(0, 2)
	var light: String = controls.key_label(0, 4)
	var heavy: String = controls.key_label(0, 6)
	var low_hand: String = controls.key_label(0, 5)
	var high_hand: String = controls.key_label(0, 7)
	var diagonal := "↘" if facing > 0 else "↙"
	var arrow := "→" if facing > 0 else "←"
	var motion := "↓ %s %s" % [diagonal, arrow]
	var directions := "按 %s，再同时按 %s＋%s，松开 %s。" % [down, down, forward, down]
	match target():
		"left": return ["按 %s 向左移动" % controls.key_label(0,0), "往左走一小段，观察和对手的距离。"]
		"right": return ["按 %s 向右移动" % controls.key_label(0,1), "走回右侧，再练习跳跃。"]
		"jump": return ["按 %s 跳跃" % up, "长按跳得更高，轻点是小跳。"]
		"crouch": return ["落地后按 %s 蹲下" % down, "按住下方向即可蹲下。"]
		"a": return ["靠近对手，按 %s 轻拳" % light, "轻拳起手快，进入近身距离才能命中。"]
		"c": return ["松开方向键，按 %s 重拳" % heavy, "同时按前方向会变成近身投。"]
		"b": return ["按 %s 轻腿" % low_hand, "轻腿出脚快、距离长；蹲下再按才是打低段的扫腿。"]
		"d": return ["按 %s 重腿，命中中段" % high_hand, "重腿高抬下劈，蹲防挡不住，出招更慢但威力大。"]
		"mid": return ["按住 %s（后方向）站防" % back, "等对手出拳，按住背离对手的方向。"]
		"low": return ["按住 %s＋%s 蹲防" % [down, back], "等对手扫腿，继续按住两个方向。"]
		"special": return [motion + " ＋ " + light + "  升炉碎石扣", directions + "同时按 " + light + "。"]
		"special_alt": return [motion + " ＋ " + heavy + "  贴地熔岩冲", directions + "这次按 " + heavy + "。"]
		"super": return [motion + "  " + motion + " ＋ " + heavy, "快速做两次下前方向，最后按重拳。超必杀消耗一格能量。"]
		"block": return ["按住 %s＋%s 蹲防，挡住扫腿" % [down, back], "扫腿打下段，必须蹲着防。"]
		"punish": return ["防住后立刻按 %s 重拳反击" % heavy, "扫腿收招很长，对手还在收招时命中才算成功。"]
		"confirm": return ["%s 轻拳 → %s ＋ %s" % [light,motion,light], "轻拳命中后立刻接升炉碎石扣，两招都命中才算通过。"]
		"throw": return ["贴近对手，按 %s ＋ %s 投技" % [forward,heavy], "保持贴身，按前方向和重拳。"]
		"tech": return ["现在按 %s 拆投！" % heavy, "被抓住后，重拳可以打断普通投。"] if under_throw else ["等对手抓住你，再按 %s" % heavy, "不要提前出重拳。看到拆投提示再按。"]
		"crouch_a": return ["贴近后按 %s ＋ %s，命中蹲轻拳" % [down,light], "先按住下方向，再按轻拳。"]
		"crouch_c": return ["按住 %s 再按 %s，命中蹲重拳" % [down,heavy], "蹲重拳出手低，适合接在蹲轻拳后面。"]
		"air_a": return ["按 %s 跳起，再按 %s 命中跳轻拳" % [up,light], "靠近后轻点跳跃，在空中出拳。"]
		"air_c": return ["按 %s 跳起，再按 %s 命中跳重拳" % [up,heavy], "跳重拳向下劈，落地后有一小段硬直。"]
		"roll_cross": return ["按 %s ＋ %s 滚到对手背后" % [light,low_hand], "贴近并同时按轻拳和轻腿。不按方向默认朝对手翻滚。"]
		"roll_back": return ["按 %s ＋ %s ＋ %s 向后滚" % [back,light,low_hand], "换边后，背离对手的方向也会反过来。"]
		_: return ["实战考核：击败 VALE", "一回合对战。试着用刚学会的格挡、连段和投技。"]
