extends SceneTree
## TASK_34 row 1 / rule 17: what is SOLID. Lists every collision body of the level with the prop it belongs to and fails when a body sits on a
## PLANT (bush, flower, grass, fern, leaves, reeds, lily, vine, small mushroom). Solid may only be: the ground, stone, stump/log/trunk, a thick
## branch, a platform, a wall (and the level's own pieces: gates, lifts).
##   LEVEL=ch01_l1_a godot --headless -s res://tests/collision_visual_check.gd
##   SHOT=/tmp/x.png SHOT_X=3300 (with a display): a picture with the collision shapes drawn (debug collisions) around x
const PLANT_ARTS := ["rock_a", "rock_b", "rock_c", "rock_s", "bush_a", "bush_b", "bush_wide", "reeds", "lily_bud", "moss", "moss_pile", "leaves",
	"leaf_a", "vine_a", "vine_b", "vine_c", "berry_bush", "algae_a", "algae_b", "mush_blue_off", "mush_pink_off", "mush_red_off", "v3_vine", "v3_leaf"]
const PLANT_CLASSES := ["Bush", "Algae", "Mush", "LightShroom"]


func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_coll_deeds.json")
	if OS.get_environment("SHOT") != "":
		debug_collisions_hint = true
	Flow.level = OS.get_environment("LEVEL") if OS.get_environment("LEVEL") != "" else "ch01_l1_a"
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	_run.call_deferred(lv)


func _prop_of(n: Node, lv: Node) -> Node:
	var p := n.get_parent()
	while p != null and p.get_parent() != lv:
		p = p.get_parent()
	return p


func _run(lv: Node) -> void:
	await create_timer(1.5, true, false, true).timeout
	var bad := 0
	var n := 0
	for c in lv.find_children("*", "CollisionObject2D", true, false):
		if c is CharacterBody2D or c is Area2D:
			continue
		n += 1
		var p := _prop_of(c, lv)
		if p == null or p == lv:
			continue
		var d: Variant = p.get("d")
		var art := String((d as Dictionary).get("art", "")) if d is Dictionary else ""
		var sc: Script = p.get_script()
		var cls: String = String(sc.get_global_name()) if sc != null else ""
		var plant := art in PLANT_ARTS
		for k in PLANT_CLASSES:
			if p.get_class() == k or cls == k or String(p.name).begins_with(k):
				plant = true
		if plant:
			bad += 1
			print("  PLANT IS SOLID: %s at (%d, %d) art=%s" % [String((d as Dictionary).get("type", "")) if d is Dictionary else p.name, (c as Node2D).global_position.x, (c as Node2D).global_position.y, art])
	print("collision_visual_check %s: %d bodies, %d on plants -> %s" % [Flow.level, n, bad, "OK" if bad == 0 else "FAIL"])
	if OS.get_environment("SHOT") != "":
		var hero: HeroBody = lv.hero
		lv.control.set_process(false)
		hero.global_position = Vector2(float(OS.get_environment("SHOT_X")), float(OS.get_environment("SHOT_Y")) if OS.get_environment("SHOT_Y") != "" else 700.0)
		await create_timer(1.6, true, false, true).timeout
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT"))
	quit(1 if bad > 0 else 0)
