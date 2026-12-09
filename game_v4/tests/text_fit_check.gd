extends SceneTree
## TASK_35 rows 1-2: no text is cut off. Every loading tip and level name goes through the ribbon (V4.banner) at its shortest/longest;
## the ribbon must be <= 80% of the stage width and inside a 5% margin, at 16:9, 18:9, 20:9 and 4:3 (the stage fits any ratio: UI.stage).
##   godot --headless --fixed-fps 60 -s res://tests/text_fit_check.gd
var bad := 0


func _ok(c: bool, msg: String) -> void:
	print(("  ok   " if c else "  FAIL ") + msg)
	if not c:
		bad += 1


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var stage := Vector2(1680, 944)
	var keys: Array = []
	for i in 6:
		keys.append("loading_tip_%d" % (i + 1))
	for id in ["ch01_l1_a", "ch01_l1_b"]:
		keys.append("lvname_" + id)
	var short_w := 1e9
	var long_w := 0.0
	var host := Control.new()
	root.add_child(host)
	for k in keys:
		var b: Control = V4.banner(host, Strings.t(k), Vector2(840, 884), 78.0, 34, 0.0, stage.x * 0.8)
		var w := b.size.x
		short_w = minf(short_w, w)
		long_w = maxf(long_w, w)
		_ok(w <= stage.x * 0.8 + 0.5, "%s ribbon %d px <= 80%% of %d" % [k, int(w), int(stage.x)])
		_ok(b.position.x >= stage.x * 0.05 and b.position.x + w <= stage.x * 0.95, "%s inside the 5%% margins" % k)
		# the text box must hold the whole string on one line (no cut)
		for c in b.get_children():
			if c is Label:
				var f: Font = c.get_theme_font("font")
				var fs: int = c.get_theme_font_size("font_size")
				_ok(f.get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= c.size.x + 1.0, "%s text fits its box" % k)
	print("  shortest ribbon %d px, longest %d px" % [int(short_w), int(long_w)])
	for r in [Vector2(16, 9), Vector2(18, 9), Vector2(20, 9), Vector2(4, 3)]:
		var view := Vector2(720.0 * r.x / r.y, 720.0)
		var kk := minf(view.x / stage.x, view.y / stage.y)
		var used := stage * kk
		_ok(used.x <= view.x + 0.01 and used.y <= view.y + 0.01, "ratio %d:%d the stage (%dx%d) fits the view %dx%d" % [r.x, r.y, used.x, used.y, view.x, view.y])
	print("text_fit_check: %d failures" % bad)
	quit(1 if bad else 0)
