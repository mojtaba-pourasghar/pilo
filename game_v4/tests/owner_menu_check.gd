extends Node
## Q168 / Q170: the owner's test menu (debug builds only): on by default, off with OWNER_MENU=0; coins; deeds on/off; a jump finishes the
## parts before it and hands over their story rewards (and no more); «open everything»; the hero screen shows both worlds; the fonts have the game's few signs without a system font.
##   godot --headless --path game_v4 --fixed-fps 60 res://tests/owner_menu_check.tscn
var fails := 0
var checks := 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)


func _ready() -> void:
	for k in ["PROGRESS_PATH", "EC_PATH", "DEEDS_PATH", "PIECES_PATH", "PROFILE_PATH"]:
		var f := OS.get_user_data_dir() + "/owner_%s.json" % k.to_lower()
		DirAccess.remove_absolute(f)
		OS.set_environment(k, f)
	Economy._ready_done = false
	OS.unset_environment("OWNER_MENU")
	ok(Dev.owner_menu(), "on by default in a debug run from the editor")
	OS.set_environment("OWNER_MENU", "0")
	ok(not Dev.owner_menu(), "off for the robots (OWNER_MENU=0)")
	ok(await _menu_button() == null, "no button on the main menu for the robots")
	OS.unset_environment("OWNER_MENU")
	ok(await _menu_button() != null, "the button is on the main menu by default")
	var m: CanvasLayer = load("res://scripts/dev_menu/owner_menu.gd").new()
	add_child(m)
	var buttons := m.find_children("*", "Button", true, false)
	ok(Flow.LEVELS.size() * 2 == buttons.filter(func(b): return String(b.name).begins_with("ch01_l")).size(), "a button for each of the 16 parts")
	var coins := Economy.coins()
	(m.find_child("Money", true, false) as Button).pressed.emit()
	ok(Economy.coins() == coins + 5000, "test coins (%d -> %d)" % [coins, Economy.coins()])
	var d: Button = m.find_child("song_stone", true, false)
	d.pressed.emit()
	ok(Deeds.has("song_stone"), "a deed switched on")
	d.pressed.emit()
	ok(not Deeds.has("song_stone"), "and off again")
	await _rewards(m)
	for f in [load("res://fonts/candidates/Lalezar-Regular.ttf"), load("res://fonts/candidates/Estedad-ExtraBold.ttf"), load("res://fonts/Vazirmatn-FD-Bold.ttf")]:
		var font: FontFile = f
		var has := true
		for c in "✓✦⇄←":
			has = has and (font.has_char(c.unicode_at(0)) or (not font.fallbacks.is_empty() and font.fallbacks[0].has_char(c.unicode_at(0))))
		ok(has, "%s draws the game's signs without a system font" % font.resource_path.get_file())
	print("owner_menu_check: %d checks, %d failed" % [checks, fails])
	get_tree().quit(1 if fails > 0 else 0)


## what the player holds on arrival at a part: [tools], {companion: stage}, [story helpers open], [still dark]
const ARRIVE := {
	"ch01_l1_a": [[], {"pilo": 1, "pilo_elder": 1}, [], ["verdlin_elder", "verdlin", "tamrel", "quorin", "fenwyl", "dravo"]],
	"ch01_l2_a": [[], {"pilo": 1, "pilo_elder": 1}, [], ["tamrel", "quorin", "fenwyl", "dravo", "kimar", "perin"]],
	"ch01_l3_a": [["wedge_rope_kit"], {"pilo": 2, "pilo_elder": 1}, ["tamrel", "quorin"], ["fenwyl", "dravo", "verdlin_elder"]],
	"ch01_l5_b": [["wedge_rope_kit", "lever_hook", "rhythm_hammer", "gutter_kit"], {"pilo": 2, "pilo_elder": 2}, ["tamrel", "fenwyl", "quorin"], ["dravo", "verdlin_elder", "zago"]],
	"ch01_l7_a": [["seed_pouch"], {"pilo": 2, "pilo_elder": 2, "verdlin_elder": 1, "verdlin": 1}, ["tamrel", "fenwyl", "quorin", "dravo"], ["tasho", "kimar"]],
	"ch01_l8_b": [["lantern_bell", "song_mark"], {"pilo": 2, "pilo_elder": 3, "verdlin_elder": 1, "verdlin": 1}, ["dravo"], ["perin"]],
}


func _fresh() -> void:
	for k in ["PROGRESS_PATH", "EC_PATH", "PIECES_PATH"]:
		DirAccess.remove_absolute(OS.get_environment(k))
	Economy._ready_done = false
	Economy._ensure()


func _rewards(m: CanvasLayer) -> void:
	for id in ARRIVE:
		_fresh()
		m._finish_before(id)
		var want: Array = ARRIVE[id]
		var bad: Array = []
		for t in want[0]:
			if Inventory.tool_level(t) != 1:
				bad.append(t)
		for c in want[1]:
			if Inventory.stage(c) != int(want[1][c]):
				bad.append("%s stage %d" % [c, Inventory.stage(c)])
		for h in want[2]:
			if not Loadout.is_open(h):
				bad.append(h)
		for x in want[3]:
			if Loadout.is_open(x):
				bad.append("too early: " + x)
		var before := true
		for pair in Flow.LEVELS:
			for part in pair:
				before = before and part != id
				if (Flow.stars(part) > 0) != before:
					bad.append("stars " + part)
				if before and not Inventory.missing(part).is_empty():
					bad.append("missing for " + part)
		for p in Pieces.table():
			if Pieces.has(p) != (Flow.stars(String(Pieces.table()[p].made_in)) > 0):
				bad.append("piece " + p)
		ok(bad.is_empty() and Inventory.bow_rank() == 1, "arriving at %s: the rewards of the parts before it, no more %s" % [id, bad])
	# the hero screen: both worlds; the dark ones say where they are found
	_fresh()
	var l := await _screen()
	ok(l.slots.size() == 14 and l.slots.has("grandfather") and l.slots.has("arsam"), "the hero screen has both heroes and 12 places (%d)" % l.slots.size())
	var dark: Array = l.slots.keys().filter(func(k): return not l.slots[k].open)
	ok(dark.size() == 10 and dark.all(func(k): return String(l.slots[k].where).length() > 4), "a new player: 10 dark places, each with its sign (%d)" % dark.size())
	l._pick("kimar")
	ok(l._desc.text.contains(String(l.slots.kimar.where)), "a dark place tells it in the frame: " + l._desc.text)
	l.free()
	(m.find_child("UnlockAll", true, false) as Button).pressed.emit()
	l = await _screen()
	ok(l.slots.values().all(func(s): return s.open), "open everything: nobody is dark")
	for k in l.slots:
		l._pick(k)
		ok(not l._desc.text.contains("{") and l._desc.text.length() > 15 and l._desc.get_line_count() <= 3, "%s: %s" % [k, l._desc.text])
	l.free()
	var all_open := true
	for n in 8:
		all_open = all_open and Flow.open(n, 0) and Flow.open(n, 1)
	ok(all_open and Flow.stars("ch01_l8_b") > 0, "all 16 parts are open on the map")
	ok(Inventory.aux_ids().all(func(a): return Inventory.has_aux(a)) and Inventory.bow_rank() == 2 and Inventory.stage("pilo") == 3, "the aux companions, the bow's rank 2, Pilo's last form")


func _menu_button() -> Node:
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	var b := menu.find_child("OwnerMenuButton", true, false)
	menu.queue_free()
	return b


func _screen() -> Loadout:
	var l := Loadout.new()
	add_child(l)
	await get_tree().process_frame
	return l
