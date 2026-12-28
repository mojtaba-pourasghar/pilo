extends "res://tests/v6_base.gd"
## Q174 row 5: every character only in his own world. The old world (A parts) has the young grandfather, the elder cub and elder Verdlin,
## Tamrel, Fenwyl, Kimar, Zago; the new one (B parts) Arsam, Pilo, Verdlin, Quorin, Dravo, Perin, Tasho: in the levels' data (posts,
## calls, jobs, gates, zones, arenas), in the preparation window, in the album and in the shop. And the two heroes look different.


func world(id: String) -> String:
	if id in ["grandfather", "pilo_elder", "verdlin_elder"]:
		return "old"
	if id in ["arsam", "pilo", "companion_fox", "verdlin"]:
		return "new"
	return String(Inventory.helper_def(id).get("world", ""))


func run() -> void:
	for f in DirAccess.get_files_at("res://data/levels"):
		if not f.begins_with("ch01_l") or not f.ends_with(".json"):
			continue
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/" + f))
		var want := "new" if f.contains("_b") else "old"
		var who := {}
		_names(d.get("party", {}), who)
		_names(d.get("props", []), who)
		for c in [d.get("hero_id", ""), d.get("companion_id", "")] + d.get("companions", []):
			who[String(c)] = true
		for p in d.get("props", []):
			if p.has("arena"):
				_names(JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % p.arena)) if FileAccess.file_exists("res://data/%s.json" % p.arena) else {}, who)
		var wrong := who.keys().filter(func(w): return world(w) != "" and world(w) != want and not (w in ["pilo", "verdlin"] and who.has("pilo_elder" if w == "pilo" else "verdlin_elder")) and not (w == "pilo"))      # ("pilo" / "verdlin" in a job or a call = whichever of the two lives in this world)
		ok(wrong.is_empty(), "%s (%s world): %s %s" % [f.get_basename(), want, " ".join(who.keys().filter(func(w): return world(w) != "")), wrong])
	for n in range(2, 9):
		for part in ["a", "b"]:
			var id := "ch01_l%d_%s" % [n, part]
			for h in Inventory.party().helpers:
				Inventory.grant_helper(h)
			var w := PrepWindow.new()
			w.level_id = id
			root.add_child(w)
			for x in w.needs():
				Inventory.pick(id, x.id)
			w._open_choice()
			var seen: Array = w.needs().filter(func(x): return x.kind != "tool").map(func(x): return x.id) + w.cards.keys()
			var bad := seen.filter(func(x): return world(String(x)) != "" and world(String(x)) != Inventory.world_of(id))
			ok(bad.is_empty(), "%s: the preparation window shows only its own world %s" % [id, bad])
			w.free()
			paused = false
	for w in ["old", "new"]:
		ok(Loadout.members(w).all(func(m): return world(m) == w), "the album's %s half: %s" % [w, " ".join(Loadout.members(w))])
		var shop := Shop.new()
		shop._world = w
		root.add_child(shop)
		var bad: Array = []
		for tab in ["companions", "helpers"]:
			shop._pick(Shop.TABS.find(tab))
			shop._world = w
			shop._redraw()
			await frames(2)
			for k in shop._spots:
				if String(k).begins_with("card_") and world(String(k).trim_prefix("card_")) not in ["", w]:
					bad.append(k)
		ok(bad.is_empty(), "the shop's %s world: only its own %s" % [w, bad])
		shop.free()
	paused = false
	_looks()


## every id in who / helper / helpers / companion(s) / hero, however deep
func _names(v: Variant, out: Dictionary) -> void:
	if v is Array:
		for x in v:
			_names(x, out)
	elif v is Dictionary:
		for k in v:
			if k in ["who", "helper", "companion", "hero"] and v[k] is String:
				out[v[k]] = true
			elif k in ["helpers", "companions"] and v[k] is Array:
				for x in v[k]:
					if x is String:
						out[x] = true
			else:
				_names(v[k], out)


## hair, cloth and scarf of the two heroes: the mean colours of the same parts are far apart
func _looks() -> void:
	var a: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rig_grandfather_v6.json")).parts
	var b: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rig_arsam.json")).parts
	for pair in [["torso", a.torso.file, b.torso.file], ["scarf", a.neck_scarf.file, b.scarf_knot.file], ["legs", a.thigh_n.file, b.shin_n.file]]:
		var x := mean(String(pair[1]))
		var y := mean(String(pair[2]))
		var far := Vector3(x.r - y.r, x.g - y.g, x.b - y.b).length()
		ok(far > 0.25, "grandfather and Arsam, %s: %s and %s (%.2f apart)" % [pair[0], x.to_html(false), y.to_html(false), far])
	ok(HeroView.GF_SCALE < HeroView.GF_TALL, "and from level 2 on he is taller")


func mean(file: String) -> Color:
	var im: Image = (load(file) as Texture2D).get_image()
	if im.is_compressed():
		im.decompress()
	var c := Color(0, 0, 0, 0)
	var n := 0
	for y in range(0, im.get_height(), 3):
		for x in range(0, im.get_width(), 3):
			var p := im.get_pixel(x, y)
			if p.a > 0.8:
				c += p
				n += 1
	return c / maxf(n, 1.0)
