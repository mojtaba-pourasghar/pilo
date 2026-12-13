extends "res://tests/v6_base.gd"
## TASK_44 row 3: the whole dependency table is read and every row is coherent; for the levels that exist, the thing is really
## made where the table says (a prop that grants it) and really asked for where it is needed.


func run() -> void:
	var t: Dictionary = Pieces.table()
	var bad: Array = []
	for id in t:
		var p: Dictionary = t[id]
		var made := String(p.made_in)
		for need in p.needed_in:
			if not (String(need) > made):
				bad.append("%s needed before made" % id)
	ok(bad.is_empty() and t.size() == 21, "%d pieces: each is needed only after the part that makes it %s" % [t.size(), str(bad)])
	for level_id in ["ch01_l2_a", "ch01_l2_b"]:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/%s.json" % level_id))
		var grants := {}
		var asks := {}
		for d in data.props:
			if String(d.type) == "v6_piece":
				grants[String(d.id)] = (d.spots as Array).size()
			if d.has("grant"):
				grants[String(d.grant)] = 1
			if String(d.type) == "v6_trace":
				for n in d.need:
					asks[String(n)] = true
		for id in t:
			var p: Dictionary = t[id]
			if String(p.made_in) == level_id:
				ok(grants.has(id), "%s is made in %s" % [id, level_id])
				if String(p.type) != "W":
					ok(int(grants.get(id, 0)) == 3, "%s hides in one of 3 places" % id)
			if (p.needed_in as Array).has(level_id):
				ok(String(p.get("auto", "")) == level_id or asks.has(id), "%s is needed in %s: given on entry, or the way asks for it" % [id, level_id])
