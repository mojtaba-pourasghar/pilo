extends SceneTree
## TASK_17-ب: 4 frames of the birth cutscene (LEVEL=ch01_l1_b OUT=dir; xvfb)
func _find(n: Node, cls: String) -> Node:
	if n.get_script() != null and n.get_class() == "Control" and str(n.get_script().resource_path).ends_with("guidance.gd") == false and n.has_signal("finished"):
		return n
	for c in n.get_children():
		var r := _find(c, cls)
		if r != null:
			return r
	return null
func _init() -> void:
	var out := OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var level: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	for i in 12:
		await process_frame
	for k in 4:
		await create_timer(1.45, true, false, true).timeout
		root.get_viewport().get_texture().get_image().save_png("%s/birth_%d.png" % [out, k + 1])
	quit()
