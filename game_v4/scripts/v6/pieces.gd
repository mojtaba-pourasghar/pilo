class_name Pieces
extends RefCounted
## TASK_44 row 3 (V6_03): the required past works (W) and puzzle pieces (P in the old world, Q in the new), kept in the player's
## save (user://pieces.json; PIECES_PATH for tests; PIECES=none|W2,Q1 overrides). Table: data/pieces.json.
## "back": where to return after finishing a missing work in the past; "resume": where that level then starts again.

const DEFAULT_PATH := "user://pieces.json"
static var _table := {}


static func table() -> Dictionary:
	if _table.is_empty():
		_table = JSON.parse_string(FileAccess.get_file_as_string("res://data/pieces.json")).pieces
	return _table


static func _path() -> String:
	var p := OS.get_environment("PIECES_PATH")
	return p if p != "" else DEFAULT_PATH


static func _state() -> Dictionary:
	if not FileAccess.file_exists(_path()):
		return {"have": {}}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path()))
	return v if v is Dictionary else {"have": {}}


static func _save(s: Dictionary) -> void:
	var f := FileAccess.open(_path(), FileAccess.WRITE)
	f.store_string(JSON.stringify(s))


static func has(id: String) -> bool:
	var ov := Dev.env("PIECES")
	if ov != "":
		return ov != "none" and (ov.split(",") as Array).has(id)
	return bool(_state().have.get(id, false))


static func has_all(ids: Array) -> bool:
	for id in ids:
		if not has(String(id)):
			return false
	return true


static func grant(id: String) -> void:
	var s := _state()
	s.have[id] = true
	_save(s)


static func clear() -> void:
	if FileAccess.file_exists(_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_path()))


## the ids this level needs and the player has not (the automatic ones are granted on entry and never missing)
static func missing(level_id: String) -> Array:
	var out: Array = []
	for id in table():
		var p: Dictionary = table()[id]
		if (p.needed_in as Array).has(level_id) and String(p.get("auto", "")) != level_id and not has(id):
			out.append(id)
	return out


## the work behind the work (two hops and more): every missing id with what has to be done before it, the deepest first.
## A piece is "before" id when the level where id is made needs it (and does not hand it over by itself).
static func chain(need: Array, _seen: Array = []) -> Array:
	var out: Array = []
	for id in need:
		if has(String(id)) or out.has(String(id)) or _seen.has(String(id)) or not table().has(String(id)):
			continue
		_seen.append(String(id))
		for before in chain(missing(String(table()[String(id)].made_in)), _seen):
			if not out.has(before):
				out.append(before)
		out.append(String(id))
	return out


## §3.7: what a level hands over when it is entered; returns the ids newly given
static func on_enter(level_id: String) -> Array:
	var got: Array = []
	if Dev.env("NO_AUTO") != "":                    # (tests: a player without the L1 pieces)
		return got
	for id in table():
		if String(table()[id].get("auto", "")) == level_id and not bool(_state().have.get(id, false)):
			grant(id)
			got.append(id)
	return got


static func set_back(level_id: String, x: float) -> void:
	var s := _state()
	s["back"] = {"level": level_id, "x": x}
	_save(s)


static func back() -> Dictionary:
	return _state().get("back", {})


static func clear_back() -> void:
	var s := _state()
	s.erase("back")
	_save(s)


static func set_resume(level_id: String, x: float) -> void:
	var s := _state()
	s["resume"] = {"level": level_id, "x": x}
	_save(s)


## where the level `level_id` starts again after a trip to the past (INF = its start); taken once
static func take_resume(level_id: String) -> float:
	var s := _state()
	var r: Dictionary = s.get("resume", {})
	if String(r.get("level", "")) != level_id:
		return INF
	s.erase("resume")
	_save(s)
	return float(r.x)
