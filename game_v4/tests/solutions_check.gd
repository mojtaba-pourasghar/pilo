extends "res://tests/v6_base.gd"
## TASK_47 (V6_01 §1.8, «راه دوم سخت‌تر»): from level 4 every puzzle ("puzzle": true) lists its ways in "solutions": at least two,
## each with an id, a role, who does it and a difficulty; the difficulties differ and the easiest is 1; every way's flag is set
## by a job of that level done by that one (so each way can really be taken). Data only: the bots play both ways.
##   godot --headless --path . --fixed-fps 60 -s res://tests/solutions_check.gd


func run() -> void:
	var dir := DirAccess.open("res://data/levels")
	var puzzles := 0
	for f in dir.get_files():
		if not f.ends_with(".json"):
			continue
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/" + f))
		if not bool(data.get("v6", false)) or int(data.get("level_id", 0)) < 4:
			continue
		var jobs := {}
		for p in data.get("props", []):
			if String(p.get("type", "")) == "v6_task":
				jobs[String(p.flag)] = String(p.get("who", "hero"))
		for p in data.get("props", []):
			if not bool(p.get("puzzle", false)):
				continue
			puzzles += 1
			var sols: Array = p.get("solutions", [])
			var diffs := {}
			var whole := true
			for s in sols:
				whole = whole and s.has("id") and s.has("role") and s.has("who") and s.has("difficulty")
				diffs[int(s.get("difficulty", 0))] = true
				var flag := String(s.get("flag", ""))
				ok(flag != "" and jobs.get(flag, "") == String(s.get("who", "")), "%s %s: the way «%s» (%s, difficulty %d) is a job of %s (flag %s)" % [f, p.type, s.get("id", "?"), s.get("role", "?"), int(s.get("difficulty", 0)), s.get("who", "?"), flag])
			ok(sols.size() >= 2 and whole, "%s %s: %d ways, each with id / role / who / difficulty" % [f, p.type, sols.size()])
			ok(diffs.size() == sols.size() and diffs.has(1), "%s %s: the ways differ in difficulty and the easiest is 1 (%s)" % [f, p.type, str(diffs.keys())])
	ok(puzzles >= 1, "%d puzzles from level 4 on" % puzzles)
