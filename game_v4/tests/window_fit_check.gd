extends "res://tests/v6_base.gd"
## Q179 row 3: every window of the game, at small and odd window sizes: no word, button or frame leaves the screen, no word leaves the
## frame it stands in, no word is wider than its own place.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/window_fit_check.gd [-- --shots=<dir> --only=trace,prep]

const SIZES := [Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(640, 480), Vector2i(640, 360), Vector2i(480, 216), Vector2i(1600, 720), Vector2i(560, 640)]
const PARTS := ["l2_a", "l2_b", "l3_a", "l3_b", "l4_a", "l4_b", "l5_a", "l5_b", "l6_a", "l6_b", "l7_a", "l7_b", "l8_a", "l8_b"]

var args := {}
var host: Node


func _init() -> void:
	grant_crew = false                       # (nothing bought: every row has its price button, the longest words)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	super()


func _want(name: String) -> bool:
	return not args.has("only") or String(args.only).split(",").has(name.get_slice(" ", 0))


func run() -> void:
	OS.set_environment("NO_AUTO", "1")
	await load_level("ch01_l6_b")
	host = level
	for n in level.get_children():
		if n is PrepWindow or n is Cards:
			n.queue_free()
	await frames(3)
	var all: Array = Pieces.table().keys()
	for id in all:
		var need: Array = [id]
		await _look("trace " + String(id), func(): return _trace(need), id == all[0])
	await _look("trace", func(): return _trace(["l6_water"] if Pieces.table().has("l6_water") else _deepest()))
	await _look("trace whole", func(): return _trace(all.slice(0, 9)))
	for p in PARTS:
		await _look("prep " + p, func():
			var w := PrepWindow.new()
			w.level_id = "ch01_" + p
			return w, p in ["l6_b", "l8_a"])
		await _look("prep more " + p, func():
			var w := PrepWindow.new()
			w.level_id = "ch01_" + p
			w.more = true
			return w, p in ["l6_b"])
		await _look("prep choice " + p, func():
			var w := PrepWindow.new()
			w.level_id = "ch01_" + p
			w.picking = true
			return w, p in ["l6_b"])
	for pair in Cards.data():
		if String(pair).begins_with("ch01"):
			for part in ["in", "mid", "out"]:
				var n := Cards.keys_of(pair, part).size()
				for i in n:
					await _look("cards %s %s %d" % [pair, part, i + 1], func():
						var c := Cards.new()
						c.keys = Cards.keys_of(pair, part).slice(i)
						return c, false)
	await _look("loadout", func(): return Loadout.new())
	await _look("settings", func():
		var w := PauseMenu.new()
		w.settings_only = true
		return w)
	await _look("pause", func():
		var w := PauseMenu.new()
		w.level_id = "ch01_l6_b"
		return w)
	await _look("name", func(): return NameEntry.new())
	await _look("hearts", func(): return HeartsOut.new())
	await _look("parent", func(): return ParentGate.new())
	await _look("daily", func(): return DailyReward.new())
	await _look("ghost", func(): return GhostRace.new())
	for tab in Shop.TABS.size():
		await _look("shop %d" % tab, func():
			var w := Shop.new()
			w.ready.connect(func(): w._pick(tab))
			return w)
	await _look("story", func(): return StoryReel.new())
	await _look("countdown", func(): return Countdown.new())
	await _look("death", func():
		var w := DeathWindow.new()
		w.level_id = "ch01_l6_b"
		return w)
	for p in PARTS:
		await _look("goal " + p, func():
			var w := GoalCard.new()
			w.level_id = "ch01_" + p
			return w, p == "l6_b")
	await _look("result", func():
		var w := ResultScreen.new()
		w.level_id = "ch01_l6_b"
		w.coins = 1250
		w.dew = 128
		w.chapter_end = true
		return w)
	await _look("chapter", func(): return ChapterEnd.new())
	await _look("owner", func(): return load("res://scripts/dev_menu/owner_menu.gd").new())
	await unload()
	OS.set_environment("LEVEL", "")
	Flow.level = ""
	for scene in [["menu", Flow.MENU], ["map", Flow.MAP]]:
		host = root
		await _look(scene[0], func(): return load(scene[1]).instantiate())


func _trace(need: Array) -> Node:
	var w := TraceWindow.new()
	w.level = level
	w.need = need
	return w


## the piece with the longest chain behind it
func _deepest() -> Array:
	var best: Array = []
	for id in Pieces.table():
		if best.is_empty() or Pieces.chain([id]).size() > Pieces.chain(best).size():
			best = [id]
	return best


func _look(name: String, make: Callable, every := true) -> void:
	if not _want(name):
		return
	var bad: Array = []
	for size in (SIZES if every else [SIZES[1], SIZES[3]]):
		root.size = size
		await frames(2)
		var n: Node = make.call()
		host.add_child(n)
		paused = true
		if n is CanvasLayer or n.get_script() != null:
			n.process_mode = Node.PROCESS_MODE_ALWAYS
		await frames(100 if name in ["result", "chapter", "countdown"] else 40)
		var found := _outside(n)
		for f in found:
			bad.append("%dx%d %s" % [size.x, size.y, f])
		if args.has("shots") and every:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%dx%d.png" % [args.shots, name.replace(" ", "_"), size.x, size.y])
		n.queue_free()
		paused = false
		await frames(2)
	ok(bad.is_empty(), "%s fits at every size%s" % [name, "" if bad.is_empty() else ": " + " | ".join(bad.slice(0, 6)) + (" … %d in all" % bad.size() if bad.size() > 6 else "")])


func _outside(top: Node) -> Array:
	var out: Array = []
	var written: Array = []
	var view := Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(2.0)
	for c in top.find_children("*", "Control", true, false):
		var q := c as Control
		if not q.is_visible_in_tree() or q.is_queued_for_deletion() or _faded(q):
			continue
		var words := ""
		var box := Rect2(Vector2.ZERO, q.size)
		if q is Label:
			words = (q as Label).text
			if words.strip_edges() == "":
				continue
			var l := q as Label
			var f := l.get_theme_font("font")
			var fs := l.get_theme_font_size("font_size")
			if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
				var need := Vector2.ZERO
				for one in words.split("\\n"):
					need = Vector2(maxf(need.x, f.get_string_size(one, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x), need.y + f.get_height(fs))
				if need.x > q.size.x + 1.0:
					out.append("«%s» is %d wide in a place of %d" % [words, need.x, q.size.x])
				var x := (q.size.x - need.x) * 0.5
				if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
					x = q.size.x - need.x
				elif l.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT:
					x = 0.0
				box = Rect2(Vector2(x, maxf((q.size.y - need.y) * 0.5, 0.0) if l.vertical_alignment == VERTICAL_ALIGNMENT_CENTER else 0.0), need)
			else:
				var high := l.get_line_count() * float(l.get_line_height())
				if high > q.size.y + 6.0:
					out.append("«%s» is %d high in a place of %d" % [words, high, q.size.y])
		elif q is Button:
			words = (q as Button).text
			if words != "" and words != "×":
				var need_x := q.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, q.get_theme_font_size("font_size")).x
				if need_x > q.size.x - 8.0:
					out.append("button «%s» is %d wide in %d" % [words, need_x, q.size.x])
			else:
				words = "button " + String(q.name)
		elif not q is Panel:
			continue
		var r: Rect2 = q.get_global_transform_with_canvas() * box
		if _clipped(q, r) or (top.scene_file_path == Flow.MAP and (r.end.y < 0.0 or r.position.y > view.size.y)):       # (the map scrolls up and down)
			continue
		if not view.encloses(r):
			out.append("%s leaves the screen: %s in %s" % [words if words != "" else String(q.name), Rect2i(r), Vector2i(view.size)])
		if q is Label:
			var ink: Rect2 = q.get_global_transform_with_canvas() * box if (q as Label).autowrap_mode == TextServer.AUTOWRAP_OFF else _ink(q as Label)
			ink = ink.grow_individual(-1.0, -ink.size.y * 0.2, -1.0, -ink.size.y * 0.2)
			for o in written:                                          # (two lines of words over each other)
				if (o[1] as Rect2).intersects(ink) and (o[1] as Rect2).intersection(ink).size.x > 2.0:
					out.append("«%s» lies over «%s»" % [words, o[0]])
			written.append([words, ink])
		var p := q.get_parent()
		if (q is Label or q is Button) and p is Panel:
			var frame: Rect2 = (p as Control).get_global_transform_with_canvas() * Rect2(Vector2.ZERO, (p as Control).size)
			if not frame.grow(3.0).encloses(r):
				out.append("%s leaves its frame: %s in %s" % [words, Rect2i(r), Rect2i(frame)])
	return out


## where the words of a label of several lines are (its widest line, in the middle)
func _ink(l: Label) -> Rect2:
	var f := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	var wide := minf(l.size.x, f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var high := l.get_line_count() * float(l.get_line_height())
	return l.get_global_transform_with_canvas() * Rect2(Vector2((l.size.x - wide) * 0.5, maxf(0.0, (l.size.y - high) * 0.5) if l.vertical_alignment == VERTICAL_ALIGNMENT_CENTER else 0.0), Vector2(wide, high))


func _faded(c: Control) -> bool:
	var n: Node = c
	while n is CanvasItem:
		if (n as CanvasItem).modulate.a < 0.05:
			return true
		n = n.get_parent()
	return false


## inside something that clips or scrolls: it is cut there on purpose
func _clipped(c: Control, _r: Rect2) -> bool:
	var n := c.get_parent()
	while n is Control:
		if (n as Control).clip_contents or n is ScrollContainer:
			return true
		n = n.get_parent()
	return false
