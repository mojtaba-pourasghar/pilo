extends SceneTree
## TASK_34 row 7: Pilo's shadow carried off by the smoke (level B, x 8800). OUT=/dir: frames 0.3 s apart from the moment it starts.
func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_sign_deeds.json")
	_run.call_deferred()


func _run() -> void:
	Flow.level = "ch01_l1_b"
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	await create_timer(2.0, true, false, true).timeout
	var hero: HeroBody = lv.hero
	lv.control.set_process(false)
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	hero.global_position = Vector2(8400, 930)
	lv.cam.call("snap")
	await create_timer(1.0, true, false, true).timeout
	hero.global_position = Vector2(8580, 930)
	lv.cam.call("snap")
	for i in 14:
		await create_timer(0.3, true, false, true).timeout
		root.get_viewport().get_texture().get_image().save_png("%s/sign_%02d.png" % [out, i])
		for c in lv.get_children():
			if c.get("d") is Dictionary and String(c.d.get("type", "")) == "l1_sign" and String(c.d.get("kind", "")) == "shadow":
				print("t=%.1f rig x=%.0f a=%.2f done=%s" % [0.3 * (i + 1), c._rig.global_position.x, c._rig.modulate.a, str(c._done)])
	quit()
