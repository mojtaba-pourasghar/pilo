extends SceneTree
## TASK_39 row 4 / rule 25: the head of the young grandfather in five poses (stand, run, swim, jump, talk/ouch), five frames each, enlarged: hair, headband,
## goggles, ponytail and eyes must sit on the face (axis, size, colour, edge). godot --path game_v4 --resolution 1920x1080 -s res://tests/part_shot.gd -- --out=C:/dir
var args := {}


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec:
		await process_frame
		t += get_root().get_process_delta_time()


func _head_crop(tag: String, level: Node2D, hero: HeroBody) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_viewport().get_texture().get_image()
	var c := hero.get_global_transform_with_canvas().origin + Vector2(0, -110)
	var pr: PartRig = level.rig.rig
	if pr != null and pr.bones.has("head"):
		c = (pr.bones["head"] as Node2D).get_global_transform_with_canvas().origin
	var half := int(args.get("half", "110"))
	c = c * Vector2(img.get_size()) / get_root().get_visible_rect().size            # (canvas units -> picture pixels)
	var r := Rect2i(Vector2i(int(c.x) - half, int(c.y) - half), Vector2i(half * 2, half * 2))
	r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var crop := img.get_region(r)
	crop.resize(440, 440, Image.INTERPOLATE_LANCZOS)
	crop.save_png("%s/%s.png" % [args.out, tag])


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(String(args.out))
	Flow.play(self, "ch01_l1_a", false)
	await _wait(2.0)
	var level: Node2D = current_scene
	var hero: HeroBody = level.hero
	level.control.set_process(false)
	for n in get_nodes_in_group("l1_chaser"):
		n.queue_free()
	var gx := 3000.0
	var gy := float(level.call("snap_y", gx, 900.0)) - 4.0
	var poses := ["stand", "run", "swim", "jump", "talk"]
	for p in poses:
		hero.global_position = Vector2(gx, gy)
		hero.velocity = Vector2.ZERO
		level.control.run = 0.0
		await _wait(0.6)
		if p == "swim":
			hero.global_position = Vector2(13000.0, 1480.0)
			await _wait(0.5)
		if p == "run":
			level.control.run = 1.0
		for k in 5:
			if p == "jump" and k == 0:
				level.control.jump_power = 1.0
			if p == "swim":
				hero.global_position = Vector2(13000.0, 1480.0)
				hero.velocity = Vector2.ZERO
			if p == "talk":
				hero.pose = "ar_think" if false else ""
				var rig = level.rig.rig
				if rig != null and "ouch_t" in rig:
					rig.ouch_t = 0.5
			await _wait(0.12)
			await _head_crop("%s_%d" % [p, k], level, hero)
		level.control.run = 0.0
	quit()
