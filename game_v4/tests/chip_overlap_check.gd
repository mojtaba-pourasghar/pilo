extends SceneTree
## Q107/Q87: the goal chip does not overlap the hearts' frame, in every goal text of level B (it shrinks its font instead).
func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_chip_deeds.json")
	Flow.level = "ch01_l1_b"
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	_run.call_deferred(lv)


func _run(lv: Node) -> void:
	await create_timer(1.5, true, false, true).timeout
	var bad := 0
	var hr: Rect2 = lv.hud._rect("hearts_frame")
	for key in ["b_goal_light", "b_goal_food", "b_goal_house", "b_goal_night", "b_goal_blade", "b_goal_key1", "b_goal_keeper", "b_goal_cage", "b_goal_gate"]:
		lv._goal_label.text = Strings.t(key)
		lv._place_goal_chip()
		var left: float = (lv._goal_chip.get_global_transform() * Vector2.ZERO).x
		await create_timer(0.3, true, false, true).timeout
		if key == "b_goal_key1":
			DirAccess.make_dir_recursive_absolute("/tmp/chip")
			root.get_viewport().get_texture().get_image().save_png("/tmp/chip/key1.png")
		var ok: bool = left >= hr.end.x
		print(("  ok   " if ok else "  FAIL ") + "%s: chip left %d, hearts end %d" % [key, int(left), int(hr.end.x)])
		if not ok:
			bad += 1
	print("chip_overlap_check: %d FAIL" % bad)
	quit(1 if bad > 0 else 0)
