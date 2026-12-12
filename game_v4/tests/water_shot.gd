extends SceneTree
## TASK_40 row 1 (rule 26): real pictures of the water for BOTH heroes: the reed zone (reed in the lips, the gauge full with the reed under it),
## the deep zone (reed in the belt, cheeks full, the gauge half = amber), empty air, and the air pocket under the rock arch.
## godot --rendering-driver opengl3 --path game_v4 -s res://tests/water_shot.gd -- --level=ch01_l1_b --out=DIR
var out := "/tmp/water_shot"
var id := "ch01_l1_b"
var level: Node2D
var hero: HeroBody
var hold := Vector2.INF


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--level="):
			id = a.trim_prefix("--level=")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds_w.json")
	physics_frame.connect(func():
		if hero != null and hold != Vector2.INF:
			hero.global_position = hold
			hero.velocity = Vector2.ZERO)
	_run.call_deferred()


func wait(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func shot(n: String) -> void:
	await process_frame
	get_root().get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n])
	print("shot ", n)


func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	DirAccess.make_dir_recursive_absolute(out)
	Flow.play(self, id, false)
	await wait(2.0)
	level = current_scene
	hero = level.hero
	level.control.set_process(false)
	for c in level.get_children():
		if c is L1W.Fish or c is Enemy:
			c.queue_free()
	hero.reed = true
	level.l1["reed"] = true
	level.health = level.HEALTH_MAX
	var water: Node = get_nodes_in_group("l1_water")[0]
	var wy := float(water.d.y)
	var pk: Node2D = get_nodes_in_group("l1_airpocket")[0]
	var deep_x := pk.global_position.x - 230.0 if id == "ch01_l1_b" else pk.global_position.x + 260.0
	var reed_x := float(water.d.x0) + 380.0 if id == "ch01_l1_b" else pk.global_position.x + 260.0
	# 1. the reed zone: just under the surface, the reed in his lips and its tip in the air
	hold = Vector2(reed_x, wy + 70.0 + 150.0)
	hero.global_position = hold
	level.cam.call("snap")
	await wait(2.0)
	await shot("1_reed_zone")
	# 2. deep: the reed goes to the belt, he holds his breath; the gauge counts down (half = amber)
	hold = Vector2(deep_x, wy + 70.0 + HeroBody.REED_LEN + 120.0)
	hero.global_position = hold
	level.cam.call("snap")
	await wait(0.6)
	await shot("2_deep_reed_out")
	hero.breath = HeroBody.BREATH_MAX * 0.4
	await wait(0.4)
	await shot("3_deep_half_amber")
	var rs: Sprite2D = level.rig.get("_reed_sp")
	print("REED ", rs.global_position, " ", rs.scale, " ", rs.visible, " rot ", rs.rotation, " hero ", hero.global_position, " belt ", level.rig.get("_reed_belt"), " out ", hero.reed_out, " z ", rs.z_index, " mod ", rs.modulate)
	hero.breath = 0.05
	await wait(1.6)
	await shot("4_deep_empty")
	# 3. the air pocket under the arch: his head in the trapped air
	level.health = level.HEALTH_MAX
	var pr: Rect2 = pk.call("_air_rect")
	hold = pr.get_center() + Vector2(0, 70.0)
	hero.breath = 1.5
	await wait(0.7)
	await shot("5_air_pocket")
	await wait(1.2)
	await shot("6_air_pocket_full")
	quit()
