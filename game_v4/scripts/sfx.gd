extends Node
## The sound system (autoload "Sfx"): effects from a small pool of players, one ambience loop per environment that cross-fades when
## the hero passes a zone gate, two music loops (menu, levels). The master "sound" switch is Settings' bus mute; the "music" switch is
## read here. Files: game_v4/audio (see docs/audio/sound_sources.json). Everything is called through `Snd` (a safe static front that does
## nothing where the autoload is absent, e.g. the headless test robots).

const AMBIENT := {"envA_old": "forest", "envA_new": "forest", "envB": "cave", "envC": "stream", "envD": "night", "envE": "sky",
	"l1_k2_fall": "waterfall_loop_far"}          ## (TASK_41 row 3: behind the falls the far roar is the ambience; the file lives in audio/sfx)
const AMBIENT_DB := -9.0
const MUSIC_DB := -13.0
const VOICE_DB := -2.0
var _pool: Array = []
var _next := 0
var _amb: Array = []
var _amb_name := ""
var _amb_cur := 0
var _music: AudioStreamPlayer
var _music_name := ""
var _music_tw: Tween
var _cache := {}
var _step_i := 0
var _voice: AudioStreamPlayer
var _voice_q: Array = []                ## ids waiting for the line being said (a clip never talks over another)
var _voice_id := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	for i in 2:
		var a := AudioStreamPlayer.new()
		a.volume_db = -80.0
		add_child(a)
		_amb.append(a)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -80.0
	add_child(_music)
	_voice = AudioStreamPlayer.new()
	_voice.finished.connect(_next_voice)
	add_child(_voice)


func _stream(path: String, loop := false) -> AudioStream:
	if not _cache.has(path):
		var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
		if s != null and loop and s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		_cache[path] = s
	return _cache[path]


func play(name: String, vol_db := 0.0, pitch := 1.0) -> void:
	if name == "step":
		_step_i = (_step_i + 1) % 3
		name = "step_%d" % _step_i
		pitch *= randf_range(0.92, 1.08)
	var s := _stream("res://audio/sfx/%s.ogg" % name)
	if s == null:
		return
	var p: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = s
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()


## The ambience of an environment ("envB" ...); cross-fades from the one before. "" = silence.
func ambient(env: String, fade := 1.6) -> void:
	var want: String = String(AMBIENT.get(env, ""))
	if want == _amb_name:
		return
	_amb_name = want
	var old: AudioStreamPlayer = _amb[_amb_cur]
	_amb_cur = 1 - _amb_cur
	var nw: AudioStreamPlayer = _amb[_amb_cur]
	if want != "":
		var ap := "res://audio/ambient/%s.ogg" % want
		nw.stream = _stream(ap if ResourceLoader.exists(ap) else "res://audio/sfx/%s.ogg" % want, true)
		nw.volume_db = -80.0
		nw.play()
		create_tween().tween_property(nw, "volume_db", AMBIENT_DB, fade)
	if old.playing:
		var tw := create_tween()
		tw.tween_property(old, "volume_db", -80.0, fade)
		tw.tween_callback(old.stop)


func music(name: String, fade := 1.2) -> void:
	if _music == null:                # (asked before this node is in the tree: a test run with -s) - nothing to play yet
		return
	if name == _music_name:
		return
	_music_name = name
	if _music_tw != null:
		_music_tw.kill()
	var tw := create_tween()
	_music_tw = tw
	if _music.playing:
		tw.tween_property(_music, "volume_db", -80.0, fade * 0.5)
	tw.tween_callback(func():
		if name == "":
			_music.stop()
			return
		_music.stream = _stream("res://audio/music/%s.ogg" % name, true)
		_music.volume_db = -80.0
		_music.play())
	if name != "":
		tw.tween_property(_music, "volume_db", _music_target(), fade)


func _music_target() -> float:
	return MUSIC_DB if Settings.get_on("music") else -80.0


func _process(_d: float) -> void:
	# the "music" switch works at once (the sound switch is the master bus mute)
	if not _music.playing or _music_name == "" or (_music_tw != null and _music_tw.is_running()):
		return
	_music.volume_db = _music_target()


## The file of a voice line: res://audio/voice/<id with dots as underscores>.ogg (or .mp3/.wav), "" when none was recorded yet.
## The line's id is its strings_fa.json key (ch01.lv02.a.1 -> ch01_lv02_a_1), so the subtitle always exists and the clip is optional.
static func voice_names(id: String) -> Array:
	var n := id.replace(".", "_")
	var out := [n, "vo_" + n]                       # the recorded files are named vo_<speaker>_<id> (docs/audio/L1_VOICE_SCRIPT.md)
	if not n.begins_with("vo_"):
		for who in ["nar", "gf", "ar", "hp", "tam", "qur", "pil"]:
			out.append("vo_%s_%s" % [who, n])
	return out


static func voice_path(id: String) -> String:
	for nm in voice_names(id):
		var base := "res://audio/voice/%s" % nm
		for ext in [".ogg", ".mp3", ".wav"]:
			if ResourceLoader.exists(base + ext):
				return base + ext
	return ""


## Says a line if its clip exists (otherwise nothing: the subtitle is the line). Clips queue one after another; one that is already
## playing or waiting is not queued twice, and at most two wait.
func play_voice(id: String) -> bool:
	if id == "" or id == _voice_id or _voice_q.has(id):
		return false
	if voice_path(id) == "":
		return false
	if _voice.playing:
		if _voice_q.size() < 2:
			_voice_q.append(id)
		return true
	_start_voice(id)
	return true


func _start_voice(id: String) -> void:
	var s := _stream(voice_path(id))
	if s == null:
		_voice_id = ""
		return
	_voice_id = id
	_voice.stream = s
	_voice.volume_db = VOICE_DB
	_voice.play()


func _next_voice() -> void:
	_voice_id = ""
	if not _voice_q.is_empty():
		_start_voice(_voice_q.pop_front())


func stop_voice() -> void:
	_voice_q.clear()
	_voice_id = ""
	if _voice != null:
		_voice.stop()


func stop_all() -> void:
	set_underwater(false)
	stop_voice()
	ambient("", 0.4)
	music("", 0.4)


## TASK_41 row 3: a looping player of a sound effect (a waterfall); the caller adds it to its own node and sets its volume. null: no file.
func make_loop(name: String) -> AudioStreamPlayer:
	var path := "res://audio/sfx/%s.ogg" % name
	var s := _stream(path, true)
	if s == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = -80.0
	return p


## TASK_41 row 3: the head is under water: everything (the music too) goes through a low-pass filter, and the underwater ambience fades in.
var _uw := false
var _uw_player: AudioStreamPlayer
var _uw_fx: AudioEffectLowPassFilter

func set_underwater(on: bool) -> void:
	if on == _uw:
		return
	_uw = on
	if _uw_fx == null:
		_uw_fx = AudioEffectLowPassFilter.new()
		_uw_fx.cutoff_hz = 20500.0
		AudioServer.add_bus_effect(0, _uw_fx)
	if _uw_player == null:
		_uw_player = make_loop("underwater_amb_loop")
		if _uw_player != null:
			add_child(_uw_player)
			_uw_player.play()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_uw_fx, "cutoff_hz", 900.0 if on else 20500.0, 0.25)
	if _uw_player != null:
		tw.tween_property(_uw_player, "volume_db", -9.0 if on else -80.0, 0.4)


func is_underwater() -> bool:
	return _uw
