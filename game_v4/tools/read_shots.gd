extends SceneTree
## Readability check: a level with the companion bubble + a hint line + the goal bar. LEVEL=<id> OUT=file.png (NO_CARD=1)
func _init() -> void:
	var level: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	for i in 40:
		await physics_frame
	level.control.set_process(false)
	if level.companion != null:
		level.companion.say(Strings.t("c1_l1b_tikkit_1"), 30.0)
	var hb: Node = null
	for n in root.find_children("*", "PanelContainer", true, false):
		if n is HintBar:
			hb = n
	if hb != null:
		hb.call("_show", "jump")
	for i in 40:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	quit()
