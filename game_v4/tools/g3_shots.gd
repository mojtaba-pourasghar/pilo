extends SceneTree
## TASK_21 group 3 screenshots through the REAL Flow (menu scene -> press the painted buttons). CASE=menu|soon|shop|shop_hearts|shop_buy|daily_new|daily_claimed
## env: OUT dir; EC_PATH / DAILY_PATH / DAILY_DATE / PROGRESS_PATH / PROFILE_PATH point at scratch saves.
func _btns(n: Node, out: Array) -> void:
	if n is Button:
		out.append(n)
	for c in n.get_children():
		_btns(c, out)


func _press(host: Node, design: Vector2) -> void:
	var all := []
	_btns(host, all)
	var best: Button = null
	var bd := 1e9
	for b in all:
		if not b.is_visible_in_tree():
			continue
		var r := Rect2(b.position, b.size)
		var d: float = (b.position + b.size * 0.5).distance_to(design) + (0.0 if r.has_point(design) else 5000.0)
		if d < bd:
			bd = d
			best = b
	best.pressed.emit()


func _shot(name: String, wait := 0.6) -> void:
	await create_timer(wait, true, false, true).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"), name])


func _overlay(menu: Node, klass: String) -> Node:
	for n in menu.get_children():
		if n.get_class() == "CanvasLayer" and n.get_script() != null and n.get_script().get_global_name() == klass:
			return n
	return null


func _init() -> void:
	OS.set_environment("OWNER_MENU", "0")          # Q170: no test menu in the pictures and checks
	DirAccess.make_dir_recursive_absolute(OS.get_environment("OUT"))
	var c := OS.get_environment("CASE")
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	for i in 6:
		await process_frame
	if c == "menu":
		await _shot("menu")
	elif c == "soon":
		_press(menu, Vector2(840, 538))          # crown -> competition: soon
		await _shot("menu_soon", 0.3)
	elif c.begins_with("shop"):
		_press(menu, Vector2(700, 80))           # the coin plate
		await process_frame
		var shop := _overlay(menu, "Shop")
		if c == "shop_hearts":
			_press(shop, Vector2(310, 560))
			await _shot("shop_hearts")
			_press(shop, Vector2(625, 440))      # card 1: a heart for coins
			await _shot("shop_hearts_bought", 0.3)
		elif c == "shop_buy":
			_press(shop, Vector2(625, 440))      # a coin pack -> the parent gate
			await _shot("shop_gate")
		else:
			await _shot("shop")
	elif c.begins_with("daily"):
		_press(menu, Vector2(500, 352))          # the chest
		await process_frame
		var d := _overlay(menu, "DailyReward")
		await _shot(c if c == "daily_new" else "daily_before", 0.4)
		if c != "daily_new":
			_press(d, Vector2(357, 366))         # take today's reward
			await _shot(c, 0.4)
	quit()
