extends SceneTree
## TASK_16 item E: the reactions of Tikkit, one after the other, recorded (frames to OUT, 60 per second):
##   godot --path game_v4 --fixed-fps 60 -s tools/tikkit_reel.gd -- --out=DIR      (under xvfb)
## calm follow (4 s) - point to the goal - secret way - scared - joy - sleepy - light at an enemy - speech bubble
func _init() -> void:
	var out := "user://reel"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	var level: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	for i in 8:
		await process_frame
	level.control.set_process(false)
	var c: Companion = level.companion
	var frame := [0]
	var plan := [["calm", 4.0], ["point", 4.0], ["hidden", 3.5], ["scared", 3.0], ["joy", 3.0], ["sleepy", 6.0], ["light", 3.0]]
	var labels := {}
	for step in plan:
		var mood: String = step[0]
		var secs: float = step[1]
		var t := 0.0
		while t < secs:
			if mood == "calm":
				level.control.run = 1.0 if t > 1.0 else 0.0
			else:
				level.control.run = 0.0
			if t < 0.05 and mood != "calm":
				match mood:
					"point":
						c.mood = "point"
						c._mood_t = secs
					"hidden":
						c.mood = "hidden"
						c._mood_t = secs
					"scared":
						c.scare()
					"joy":
						c.cheer()
					"sleepy":
						c._idle_t = 7.0
					"light":
						c._on_struck(level.hero.global_position + Vector2(300, -60))
				if mood == "sleepy":
					c.mood = "sleepy"
					c._mood_t = 99.0
				if mood == "scared" or mood == "joy" or mood == "point" or mood == "hidden":
					pass
			if mood == "point":
				c.mood = "point"
				c._mood_t = 1.0
			if mood == "hidden":
				c.mood = "hidden"
				c._mood_t = 1.0
			if t > 0.4 and t < 0.5 and mood == "calm":
				c.say(Strings.t("c1_l1b_tikkit_1"), 3.0)
			await process_frame
			var img := root.get_viewport().get_texture().get_image()
			img.save_jpg("%s/f%05d.jpg" % [out, frame[0]], 0.85)
			frame[0] += 1
			t += 1.0 / 60.0
		print("reaction ", mood, " frames up to ", frame[0])
	quit()
