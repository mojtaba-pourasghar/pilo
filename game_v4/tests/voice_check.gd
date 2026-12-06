extends Node
## Voice-line checks (headless): every line id the game shows is in strings_fa.json and in data/voice/voice_lines.json with the SAME
## text; no line is longer than 12 words or says the hero's name; the level files only use ids that exist; play_voice is silent (and
## harmless) when there is no clip. With env VOICE_CLIP_TEST=1 (the clip res://audio/voice/ch01_lv01_a_1.ogg made and imported by the
## caller) the clip is found, played and queued.
var _fails := 0
var _n := 0


func ok(c: bool, w: String) -> void:
	_n += 1
	if not c:
		_fails += 1
	print(("ok   " if c else "FAIL ") + w)


func _ready() -> void:
	var vl: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/voice/voice_lines.json"))
	var ids := {}
	for l in vl.lines:
		ids[l.id] = l
		ok(Strings.raw(String(l.id)) == String(l.text), "%s: the subtitle (strings_fa.json) is the voice text" % l.id)
		ok(String(l.text).replace("…", " ").split(" ", false).size() <= 12, "%s: at most 12 words" % l.id)
		ok(not String(l.text).contains("آرسام") and not String(l.spoken).contains("آرسام"), "%s: the hero's name is never said" % l.id)
		ok(vl.characters.has(l.who), "%s: speaker %s has a voice" % [l.id, l.who])
	for f in DirAccess.get_files_at("res://data/levels"):
		if not f.begins_with("ch01_l") or not f.ends_with(".json"):
			continue
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/" + f))
		for ev in d.get("story_events", []):
			ok(ids.has(ev.line), "%s: story line %s is a voice line" % [f, ev.line])
			if ev.has("cue"):
				var found := false
				for c in vl.cues:
					found = found or c.id == ev.cue
				ok(found, "%s: cue %s exists" % [f, ev.cue])
		for p in d.get("props", []):
			if p.get("line", "") != "":
				ok(ids.has(p.line), "%s: npc line %s is a voice line" % [f, p.line])
	ok(Sfx.voice_path("ch01.lv99.a.1") == "", "no clip -> empty path")
	ok(not Snd.voice_ok("ch01.lv99.a.1"), "play_voice of a missing clip is a harmless false")
	if OS.get_environment("VOICE_CLIP_TEST") != "":
		ok(Sfx.voice_path("ch01.lv01.a.1").ends_with("ch01_lv01_a_1.ogg"), "the clip is found by id (dots -> underscores)")
		ok(Snd.voice_ok("ch01.lv01.a.1"), "play_voice starts it")
		ok(not Snd.voice_ok("ch01.lv01.a.1"), "the same line is not started twice")
		ok(Snd.voice_ok("ch01.lv01.a.2") == (Sfx.voice_path("ch01.lv01.a.2") != ""), "a second line queues only if it has a clip")
		Snd.voice_stop()
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
