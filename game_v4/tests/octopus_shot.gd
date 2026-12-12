extends SceneTree
## TASK_40 row 4: real pictures of the octopus of the lair: lurking by the key, the tell, seized with the rings of mist, the cuts 1-3, the release in ink, the key.
## the ring (the keeper flees), the blade taken, the cut button in the HUD, the swing with its arc of light.
## godot --rendering-driver opengl3 --path game_v4 -s res://tests/octopus_shot.gd -- --out=DIR
var out := "/tmp/octopus_shot"
var level: Node2D
var hero: HeroBody
var hold := Vector2.INF


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	OS.set_environment("KEY_SEED", "1")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds_bl.json")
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
	Flow.play(self, "ch01_l1_b", false)
	await wait(2.0)
	level = current_scene
	hero = level.hero
	level.control.set_process(false)
	var o: Node2D = get_first_node_in_group("l1_octo")
	var key: Node2D
	for k in get_nodes_in_group("l1_ckey"):
		if int(k.get("slot")) == 1:
			key = k
	hero.reed = true
	level.l1["reed"] = true
	hero.blade = true
	# 1. the lair from above: the octopus lurks, the key in the niche
	hold = Vector2(6180, 1330)
	hero.global_position = hold
	level.cam.call("snap")
	await wait(2.2)
	await shot("1_lair_lurking")
	# 2. coming near: the tell
	hold = key.global_position + Vector2(110, -110)
	await wait(0.45)
	await shot("2_tell")
	hold = Vector2.INF
	await wait(1.0)
	for r in get_nodes_in_group("l1_bladeable"):
		print("ring ", r.global_position, " vis=", r.is_visible_in_tree(), " z=", r.z_index, " hero=", hero.global_position, " octo=", o.global_position, " state=", o.state)
	await wait(2.2)
	for r in get_nodes_in_group("l1_bladeable"):
		print("ring ", r.global_position, " vis=", r.is_visible_in_tree(), " z=", r.z_index, " hero=", hero.global_position, " octo=", o.global_position, " state=", o.state)
	for q in 8:
		await wait(0.25)
		print("  t state ", o.state, " st=", o._st, " ht=", o._ht, " swim=", hero.swimming)
	print("state ", o.state, " swim=", hero.swimming, " pos=", hero.global_position, " key=", key.global_position)
	await shot("3_seized_rings")
	# 4-6 the timed cuts
	for i in 3:
		o.set("_ht", 0.8 * float(i) + 0.3)
		await wait(0.08)
		await shot("4_ring_%d_lit" % (i + 1))
		hero.slash_t = 0.0
		hero.slash()
		await wait(0.12)
		await shot("5_cut_%d" % (i + 1))
	await wait(0.5)
	await shot("6_released_ink")
	await wait(2.0)
	if is_instance_valid(key):
		hold = key.global_position + Vector2(0, -10)
	await wait(0.8)
	await shot("7_key")
	await wait(0.3)
	quit()
