extends SceneTree
## Baseline row 18 (step 121): photos of the title, the loading screens, the story cards and the preparation windows of chapter 1.
##   OUT=<folder> xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 60 --path game_v4 -s res://tests/row18_shot.gd

var out := OS.get_environment("OUT")


func _initialize() -> void:
	OS.set_environment("OWNER_MENU", "0")          # Q170: no test menu in the pictures and checks
	run()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + name + ".png")


func run() -> void:
	await frames(3)
	var menu = load("res://scripts/ui/menu.gd").new()
	root.add_child(menu)
	await frames(90)
	await snap("l0_title")
	menu.queue_free()
	await frames(5)
	for n in range(1, 9):
		for p in ["a", "b"]:
			Flow.level = "ch01_l%d_%s" % [n, p]
			var l = load("res://scripts/ui/loading.gd").new()
			root.add_child(l)
			l.process_mode = Node.PROCESS_MODE_DISABLED
			await frames(20)
			await snap("l%d_load_%s" % [n, p])
			l.queue_free()
			await frames(3)
		for part in ["in", "mid", "out"]:
			var c = Cards.open(root, "ch01_l%d" % n, part)
			if c == null:
				continue
			for i in c.keys.size():
				await frames(30)
				c._text.visible_ratio = 1.0
				await frames(2)
				await snap("l%d_card_%s_%d" % [n, part, i])
				if i < c.keys.size() - 1:
					c.advance()
			c.queue_free()
			paused = false
			await frames(3)
		if n >= 2:
			var w = PrepWindow.new()
			w.level_id = "ch01_l%d_a" % n
			root.add_child(w)
			await frames(40)
			await snap("l%d_prep" % n)
			w.queue_free()
			paused = false
			await frames(3)
	quit()
