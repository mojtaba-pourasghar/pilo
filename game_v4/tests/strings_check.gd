extends SceneTree
## Q159 (CLAUDE.md rule 11): no Latin letter stays in a text the player reads. Every value of data/strings_fa.json, without its
## format tokens ({n}, %s, {t} …); and every text a story card names is there.
##   godot --headless --path game_v4 -s res://tests/strings_check.gd


func _init() -> void:
	var latin := RegEx.create_from_string("[A-Za-z]")
	var tokens := RegEx.create_from_string("\\{[a-z]+\\}|%[0-9]*[sd]")
	var bad: Array = []
	var count := 0
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/strings_fa.json"))
	var texts: Array = []
	_walk(all, "strings", texts)
	# (a story card names its texts by key: every key must exist, so no raw key - Latin - is ever shown)
	var cards: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story_cards.json"))
	for card in cards:
		for part in ["in", "mid", "mid_partial", "out"]:
			for key in (cards[card] as Dictionary).get(part, []):
				if not all.has(String(key)):
					bad.append("card %s: the text %s is missing" % [card, key])
	# (and every chain piece has its name: a missing key would be shown as it is - "piece_P7" on the screen)
	var chain: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/pieces.json"))
	for id in chain.get("pieces", chain):
		if not String(id).begins_with("_") and not all.has("piece_" + String(id)):
			bad.append("piece %s has no name" % id)
	for f in DirAccess.get_files_at("res://data/levels"):          # (TASK_51: every treasure door has its line)
		if f.ends_with(".json"):
			for d in (JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/" + f)) as Dictionary).get("props", []):
				if String(d.get("type", "")) == "v6_treasure" and not all.has("treasure_door_" + String(d.aux)):
					bad.append("%s: treasure_door_%s is missing" % [f, d.aux])
	for t in texts:
		count += 1
		if latin.search(tokens.sub(String(t[1]), "", true)) != null:
			bad.append("%s: %s" % t)
	for b in bad:
		print("LATIN ", b)
	print("strings_check: %d texts, %d with Latin letters" % [count, bad.size()])
	quit(1 if not bad.is_empty() else 0)


## every string of `v`
func _walk(v: Variant, path: String, out: Array) -> void:
	if v is Dictionary:
		for k in v:
			_walk(v[k], path + "." + String(k), out)
	elif v is Array:
		for i in (v as Array).size():
			_walk(v[i], "%s[%d]" % [path, i], out)
	elif v is String:
		out.append([path, v])
