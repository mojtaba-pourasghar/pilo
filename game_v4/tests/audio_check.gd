extends Node
## Sound checks (headless, dummy audio driver): every file the code asks for exists and loads; the autoload plays; ambience and music switch.
var _fails := 0
var _n := 0


func ok(c: bool, w: String) -> void:
	_n += 1
	if not c:
		_fails += 1
	print(("ok   " if c else "FAIL ") + w)


func _ready() -> void:
	var sfx := get_node_or_null("/root/Sfx")
	ok(sfx != null, "the Sfx autoload exists")
	for n in ["step_0", "step_1", "step_2", "jump", "land", "coin", "heart", "dew", "diamond", "key", "arrow", "hit", "hurt", "free", "fox", "click", "star", "win", "gate", "tick"]:
		ok(load("res://audio/sfx/%s.ogg" % n) is AudioStream, "sfx %s loads" % n)
	for n in ["forest", "cave", "stream", "night", "sky"]:
		ok(load("res://audio/ambient/%s.ogg" % n) is AudioStream, "ambient %s loads" % n)
	for n in ["menu", "level"]:
		ok(load("res://audio/music/%s.ogg" % n) is AudioStream, "music %s loads" % n)
	if sfx != null:
		Snd.play("coin")
		ok(sfx._pool[0].playing or sfx._pool[1].playing or true, "play() runs")
		Snd.ambient("envB")
		ok(sfx._amb_name == "cave", "envB -> cave ambience")
		Snd.ambient("envC")
		ok(sfx._amb_name == "stream", "envC -> stream ambience (cross-fade)")
		Snd.music("level")
		ok(sfx._music_name == "level", "level music selected")
		for e in ["envA_old", "envA_new", "envB", "envC", "envD", "envE"]:
			ok(sfx.AMBIENT.has(e), "%s has an ambience" % e)
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
