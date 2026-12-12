extends Node
## Sound effects, announcer and per-fighter voice playback (presentation only).

const PERSONAS := {
	"cinder": "mh", "akira": "mh", "kofi": "mh",
	"atlas": "mb", "dae": "mb", "amadou": "mb", "ren": "mb",
	"jin": "mf", "rafa": "mf", "mateo": "mf",
	"nox": "md", "tariq": "md", "ember": "md",
	"suri": "ff", "mei": "ff", "olga": "ff", "luana": "ff",
	"vale": "fs", "ayu": "fs", "celine": "fs", "bianca": "fs",
}
var quiet := false
var announcer_player := AudioStreamPlayer.new()
var voice_players: Array[AudioStreamPlayer] = []
var sfx_pool: Array[AudioStreamPlayer] = []
var sfx_cursor := 0
var sfx_cache: Dictionary = {}

func _ready() -> void:
	quiet = "--smoke" in OS.get_cmdline_user_args()
	announcer_player.volume_db = 2.0
	add_child(announcer_player)
	for _v in range(2):
		var vp := AudioStreamPlayer.new()
		vp.volume_db = 1.5
		add_child(vp)
		voice_players.append(vp)
	for _i in range(6):
		var ap := AudioStreamPlayer.new()
		ap.volume_db = -1.5
		add_child(ap)
		sfx_pool.append(ap)
	preload_audio()

func preload_audio() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for p: String in ["res://assets/hit.wav", "res://assets/block.wav"]:
		if ResourceLoader.exists(p):
			sfx_cache[p] = load(p)
	var dir := DirAccess.open("res://assets/audio")
	if dir != null:
		dir.list_dir_begin()
		var fname := dir.get_next()
		while not fname.is_empty():
			if fname.ends_with(".wav"):
				var full := "res://assets/audio/" + fname
				sfx_cache[full] = load(full)
			fname = dir.get_next()
		dir.list_dir_end()

func play_sfx(path: String) -> void:
	if DisplayServer.get_name() == "headless" or sfx_pool.is_empty():
		return
	var stream: AudioStream = get_audio(path)
	if stream == null:
		return
	var ch: AudioStreamPlayer = sfx_pool[sfx_cursor % sfx_pool.size()]
	sfx_cursor = (sfx_cursor + 1) % sfx_pool.size()
	ch.stream = stream
	ch.play()

func get_audio(path: String) -> AudioStream:
	var stream: AudioStream = sfx_cache.get(path)
	if stream == null and ResourceLoader.exists(path):
		stream = load(path)
		sfx_cache[path] = stream
	return stream

func play_announcer(cue: String) -> void:
	if DisplayServer.get_name() == "headless" or quiet:
		return
	var stream: AudioStream = get_audio("res://assets/audio/%s.wav" % cue)
	if stream != null:
		announcer_player.stream = stream
		announcer_player.play()

func play_voice(fighter_idx: int, cue: String) -> void:
	if DisplayServer.get_name() == "headless" or quiet or voice_players.is_empty():
		return
	var stream: AudioStream = get_audio("res://assets/audio/%s.wav" % cue)
	if stream != null:
		var vp: AudioStreamPlayer = voice_players[clampi(fighter_idx, 0, voice_players.size() - 1)]
		vp.stream = stream
		vp.play()

func persona(fid: String) -> String:
	return String(PERSONAS.get(fid, "mh"))
