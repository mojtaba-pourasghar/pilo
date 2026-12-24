extends "res://tests/v6_base.gd"
## Q159: no spoken line lies on the small hub map. Every line of level 7 (both parts) is said with the companion at the left edge,
## in the middle and at the right of the screen; the bubble's rectangle and the map's must not meet.
##   godot --headless --path . --fixed-fps 60 -s res://tests/hub_line_check.gd


func run() -> void:
	OS.set_environment("NO_AUX", "1")
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/strings_fa.json"))
	for id in ["ch01_l7_a", "ch01_l7_b"]:
		await load_level(id)
		var map: Rect2 = level.v6.get_meta("hud").map_rect()
		ok(map.size.x > 0.0, "%s has a hub map %s" % [id, str(map)])
		var keys: Array = all.keys().filter(func(k): return String(k).begins_with(id.substr(5).replace("_", "") + "_say"))
		var c: Companion = level.companion
		var met := 0
		var worst := ""
		for key in keys:
			var view: Vector2 = level.get_viewport().get_visible_rect().size
			for sx in [view.x * 0.03, view.x * 0.2, view.x * 0.5, view.x * 0.9]:
				for sy in [map.position.y + 40.0, map.get_center().y + 40.0, map.end.y + 40.0]:
					# put the companion where its bubble would be drawn at this screen point
					var to_world: Transform2D = level.get_viewport().get_canvas_transform().affine_inverse()
					c.global_position = to_world * Vector2(sx, sy)
					c.say(Strings.t(String(key)), 2.0)
					if c._bubble.get_global_rect().intersects(map):
						met += 1
						worst = "%s at (%d, %d) %s" % [key, sx, sy, str(c._bubble.get_global_rect())]
		ok(keys.size() > 5 and met == 0, "%s: %d lines at 12 places, %d lie on the map %s" % [id, keys.size(), met, worst])
