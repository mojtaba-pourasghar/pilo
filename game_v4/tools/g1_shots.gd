extends SceneTree
## TASK_21 group 1 screenshots through the REAL Flow paths. CASE=result1|result3|hearts_map|gate|hearts_death  OUT=dir
## env: EC_PATH / PROGRESS_PATH point to scratch saves (set by the caller).
func _btns(n: Node, out: Array) -> void:
	if n is Button:
		out.append(n)
	for c in n.get_children():
		_btns(c, out)


func _press_at(design: Vector2) -> void:
	var all := []
	_btns(root, all)
	var best: Button = null
	var bd := 1e9
	for b in all:
		var d: float = (b.position + b.size * 0.5).distance_to(design)
		if d < bd:
			bd = d
			best = b
	best.pressed.emit()


func _shot(name: String) -> void:
	await create_timer(0.5, true, false, true).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"), name])


func _init() -> void:
	OS.set_environment("OWNER_MENU", "0")          # Q170: no test menu in the pictures and checks
	DirAccess.make_dir_recursive_absolute(OS.get_environment("OUT"))
	var c := OS.get_environment("CASE")
	if c.begins_with("result") or c == "hearts_death":
		Flow.level = "ch01_l1_b" if c.begins_with("result") else "ch01_l2_a"
		var level: Node2D = load("res://scenes/main.tscn").instantiate()
		root.add_child(level)
		for i in 20:
			await process_frame
		if c == "hearts_death":
			level.respawn()
			level.respawn()
			await _shot("hearts_death")
		else:
			level.dew_total = 100
			level.dew = 95 if c == "result3" else 60
			level.clockets = 3 if c == "result3" else 0
			level.finish()
			await create_timer(2.4, true, false, true).timeout
			await _shot(c)
	elif c == "goal" or c == "pause":
		Flow.level = "ch01_l2_a"
		var lv: Node2D = load("res://scenes/main.tscn").instantiate()
		root.add_child(lv)
		for i in 25:
			await process_frame
		if c == "pause":
			var pm := PauseMenu.new()
			pm.level_id = "ch01_l2_a"
			lv.add_child(pm)
		await _shot(c)
	elif c == "name" or c == "pause_menu":
		var m: Node = load("res://scenes/menu.tscn").instantiate()
		root.add_child(m)
		for i in 5:
			await process_frame
		if c == "name":
			_press_at(Vector2(1082, 206))
		await _shot(c)
	elif c == "hearts_map" or c == "gate":
		var map: Node = load("res://scenes/map.tscn").instantiate()
		root.add_child(map)
		for i in 5:
			await process_frame
		_press_at(Vector2(441, 336) )            # the level 2 old part's node (design coords of the 1680x944 stage)
		await _shot("hearts_map")
		if c == "gate":
			_press_at(Vector2(845, 622))          # the heart-pack row
			await _shot("gate_empty")
			for k in [7, 8, 9]:                    # wrong on purpose? no: type the right answer found from the label
				pass
			var q := ""
			var all := []
			_btns(root, all)
			var lab: Label = null
			for n in root.find_children("*", "Label", true, false):
				if "×" in n.text:
					lab = n
			var parts: PackedStringArray = lab.text.split(" ")
			var fa := "۰۱۲۳۴۵۶۷۸۹"
			var a := fa.find(parts[0])
			var b := fa.find(parts[2])
			var ans := str(a * b)
			var kx := [658.0, 778.0, 898.0, 1020.0]
			var ky := [438.0, 543.0, 650.0]
			for ch in ans:
				var d := int(ch)
				var idx := d - 1 if d > 0 else 9
				_press_at(Vector2(kx[idx % 4], ky[idx / 4]))
				await process_frame
			await _shot("gate_typed")
			_press_at(Vector2(715, 772))
			await _shot("gate_ok")
	quit()
