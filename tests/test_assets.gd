extends SceneTree
# Every audio cue the presentation can request must exist, every shipped WAV must be
# reachable, and voice clips must stay short enough not to talk over the next exchange.

const Combat = preload("res://core/combat.gd")
const PERSONAS := ["mh", "mb", "mf", "md", "ff", "fs"]
const SHOUTS := ["light", "heavy", "hit", "ko", "special", "super", "climax"]
const ANNOUNCER := ["round1", "round2", "final", "fight", "ko", "circuit-break", "perfect", "counter", "timeover", "draw", "p1win", "p2win"]
# Mirrors SHOUT_BUDGET in tools/arcade_voice_sfx.py (+0.05s rounding slack).
const VOICE_BUDGET := {"light": 0.95, "heavy": 1.05, "hit": 0.95, "special": 1.35, "super": 1.85, "climax": 2.45, "ko": 1.95}
const SFX := ["climax", "flurry-rush", "flame-pulse", "heavy-hit", "roll", "dash", "shield", "swing-heavy", "swing-kick", "swing-light", "wave"]
var failures := 0

func _initialize() -> void:
	var expected := {}
	for cue in SFX:
		expected[cue] = "sfx"
	for cue in ANNOUNCER:
		expected["announcer-" + cue] = "announcer"
	for persona in PERSONAS:
		for shout in SHOUTS:
			expected["vo-%s-%s" % [persona, shout]] = "voice"
	for id in Combat.ROSTER:
		for move in ["special", "special_alt", "super"]:
			expected["%s-%s" % [id, move]] = "sfx"
	var shipped := {}
	for file in DirAccess.get_files_at("res://assets/audio"):
		if file.ends_with(".wav"):
			shipped[file.get_basename()] = true
	for cue in expected:
		var path := "res://assets/audio/%s.wav" % cue
		_require(shipped.has(cue), "referenced cue %s is shipped" % cue)
		if not shipped.has(cue):
			continue
		var stream: AudioStream = load(path)
		_require(stream != null, "cue %s loads" % cue)
		if stream == null:
			continue
		var seconds: float = stream.get_length()
		var limit: float = 3.0 if expected[cue] == "announcer" else 2.0
		if expected[cue] == "voice":
			limit = VOICE_BUDGET[cue.get_slice("-", 2)]
		_require(seconds >= 0.05 and seconds <= limit, "cue %s lasts %.2fs (limit %.1fs)" % [cue, seconds, limit])
	for cue in shipped:
		_require(expected.has(cue), "shipped WAV %s is referenced by the game" % cue)
	for root_cue in ["hit", "block", "start"]:
		_require(FileAccess.file_exists("res://assets/%s.wav" % root_cue), "root cue %s.wav exists" % root_cue)
	print("ASSET_QA cues=", expected.size(), " failures=", failures)
	quit(1 if failures else 0)

func _require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
