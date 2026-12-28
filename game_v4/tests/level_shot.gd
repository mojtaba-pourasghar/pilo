extends SceneTree
## Screenshots OF THE LEVEL ITSELF (TASK_27): godot --path game_v4 -s res://tests/level_shot.gd -- --level=ch01_l1_a --xs=900,2500,5200 --out=C:/dir [--pose=x]
var args := {}


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")          # (the level, not the loading screen: tests/loading_check.gd covers that)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	load("res://tests/safe_save.gd").use("level_shot")      # Q127: never the player's own save
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	_run.call_deferred()


func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1920, 1080) if args.has("hd") else Vector2i(1280, 720)
	if args.has("clear"):                      # coverage_check (rule 25): whatever nothing paints over shows MAGENTA
		RenderingServer.set_default_clear_color(Color8(254, 1, 253))
	var id: String = args.get("level", "ch01_l1_a")
	# (step 113) photos of the whole world: the pieces this level needs are given, else the «trace of time» window pauses the game at
	# the first missing piece and every later photo shows that same spot (L2-B / L3-B / L4-B photos were stuck so)
	for pid in Pieces.table():
		if id in Pieces.table()[pid].get("needed_in", []):
			Pieces.grant(pid)
	# (step 115) and every piece a shadowy place or a job of this level's data asks for (needed_in does not list them all:
	# L4-A, L3-B, L4-B and L5-A photos froze behind such a window and checked the same spot many times)
	var lf := "res://data/levels/%s.json" % id
	if FileAccess.file_exists(lf):
		var ld: Variant = JSON.parse_string(FileAccess.get_file_as_string(lf))
		if ld is Dictionary:
			for d in ld.get("props", []):
				for key in ["need", "pieces"]:                  # (a basket's "need" is a number: only piece lists count)
					if d.get(key) is Array:
						for pid in d[key]:
							Pieces.grant(String(pid))
	# (step 114) and the tools it requires: else the job that wants it opens the shop window and pauses the game (L5-A's gutter maker)
	for n in Inventory.missing(id):
		if String(n.kind) == "tool":
			Economy.add_coins(int(n.coins))
			Inventory.buy_tool(String(n.id))
	if args.has("fixclock"):                   # Q147 (baseline photos): the same random numbers every run (with --fixed-fps 60)
		seed(1147)
	Flow.play(self, id, args.has("intro"))
	if args.has("intro"):                      # the count before a level: a picture of it, then play on
		OS.set_environment("TUTORIAL_PATH", OS.get_user_data_dir() + "/pilo_shot_tutorial.cfg")
		DirAccess.remove_absolute(OS.get_user_data_dir() + "/pilo_shot_tutorial.cfg")
		await create_timer(0.8, true, false, true).timeout
		for c in current_scene.get_children():          # level 1 shows its card first
			if c is GoalCard:
				c._go()
		await create_timer(1.9, true, false, true).timeout
		DirAccess.make_dir_recursive_absolute(String(args.out))
		get_root().get_viewport().get_texture().get_image().save_png("%s/count.png" % args.out)
	await create_timer(float(args.get("intro_wait", "2.0")) if args.has("intro") else 2.0, true, false, true).timeout
	var level: Node2D = current_scene
	var hero: HeroBody = level.hero
	for door in get_nodes_in_group("v6_arena"):          # (step 116: photos of the world, not of a guardian's arena: it would take the screen)
		door.set("freed", true)
	DirAccess.make_dir_recursive_absolute(String(args.out))
	level.control.set_process(false)
	if args.has("key") and level.key_node != null:      # stand beside the time key of this play
		args["xs"] = "%d:%d" % [int(level.key_node.global_position.x - 170.0), int(level.key_node.global_position.y - 20.0)]
	var index: Array = []                      # which part of the world each photo shows (scene_white_check, seam_allow)
	for xs in String(args.get("xs", "300")).split(","):
		var p2 := String(xs).split(":")
		var x := float(p2[0])
		if hero.vine != null:                      # (moved away while hanging: the vine lets go of him)
			hero.vine.call("let_go")
			hero.vine = null
		hero.global_position = Vector2(x, float(p2[1]) if p2.size() > 1 else 400.0)
		hero.velocity = Vector2.ZERO
		if level.get("health") != null:        # (step 115: the drops between photos add up to a defeat, whose window pauses the game)
			level.set("health", level.HEALTH_MAX)
			level.set("_defeated", false)
		if args.has("fixclock"):               # (each photo: its own seed, from where it is, and 2.0 s of game time from here)
			seed(hash(String(xs)))
		if args.has("egg"):
			hero.egg = true
		if args.has("breath"):
			hero.breath = float(args.breath)
		if args.has("run"):
			level.control.run = 1.0
		if args.has("hold"):                       # a finger resting on the screen (climb a vine)
			await create_timer(0.5, true, false, true).timeout
			level.control.holding = true
		if args.has("fixclock"):               # (nothing looks at the frames of this wait: not drawn, the photo is the same and comes many times sooner)
			RenderingServer.render_loop_enabled = false
		await create_timer(float(args.get("wait", "2.0")), true, false, true).timeout
		RenderingServer.render_loop_enabled = true
		if paused:          # (step 116: a way-back window or an arena the hero was put beside paused the game: shut it, look again)
			for w in get_nodes_in_group("trace_window"):
				w.call("close")
			for w in get_nodes_in_group("arena"):
				w.queue_free()
			await process_frame
			paused = false
			await create_timer(1.0, true, false, true).timeout
		if hero.vine != null and not args.has("hold"):   # (the drop caught a vine: a walking picture is taken from the ground)
			hero.vine.call("let_go")
			hero.vine = null
			await create_timer(1.6, true, false, true).timeout
		if args.has("flick"):                      # jump off the vine to the side
			level.control.holding = false
			level.control.jump_power = 1.0
			level.control.jump_dir = 1.0
			level.control.run = 1.0
			await create_timer(float(args.flick), true, false, true).timeout
			level.control.run = 0.0
			await create_timer(0.8, true, false, true).timeout
		if args.has("cloak"):
			hero.cloak = true
			await create_timer(0.4, true, false, true).timeout
		if args.has("pilo"):                       # free Pilo beside the hero and keep one of the moods
			if level.pilo == null:
				level.on_pilo_freed(hero.global_position + Vector2(-110, 0))
			await create_timer(0.3, true, false, true).timeout
			level.pilo.set_mode(String(args.pilo))
			await create_timer(float(args.get("pwait", "1.2")), true, false, true).timeout
		if args.has("dive"):                       # a flick down just before the picture
			hero.velocity.y = 560.0
			await create_timer(float(args.dive), true, false, true).timeout
		if args.has("shoot"):                       # a light arrow to the right, the picture that many seconds later
			hero.shot_requested.emit(hero.global_position + Vector2(420.0, -150.0), null)
			while level.rig.bow._t >= 0.0 and level.rig.bow._t < float(args.shoot):     # that moment of the shot
				await process_frame
		if args.has("ouch"):                       # a knock, the picture that many seconds later
			hero.bumped.emit()
			await create_timer(float(args.ouch), true, false, true).timeout
		if args.has("hit"):                        # a light arrow has reached whatever stands within 500 px
			for n in get_nodes_in_group("strikeable"):
				if n.global_position.distance_to(hero.global_position) < 500.0:
					n.hit(hero)
			await create_timer(float(args.hit), true, false, true).timeout
		if args.has("face"):                       # put the nearest guard 230 px from the shot's x, standing and looking right (1) or left (-1)
			var f := float(args.face)
			var near: Node2D = null
			for g in get_nodes_in_group("l1_guard"):
				if absf(g.position.x - x) < 900.0 and (near == null or absf(g.position.x - x) < absf(near.position.x - x)):
					near = g
			if near != null:
				near.position.x = hero.global_position.x - 230.0 * f
				near.facing = f
				near._wait = 99.0
				near._blind = 99.0
				near._cone.visible = not args.has("nocone")
			await create_timer(0.4, true, false, true).timeout
		if args.has("hide"):                       # debugging: hide every node whose script/class name contains one of these words
			_hide(get_root(), String(args.hide).split("+"))
			await create_timer(0.2, true, false, true).timeout
		if args.has("probe"):                      # debugging: which child of the level changes the pixel at screen x:y
			var pp := String(args.probe).split(":")
			var at := Vector2i(int(pp[0]), int(pp[1]))
			paused = true
			await RenderingServer.frame_post_draw
			var base: Color = get_root().get_viewport().get_texture().get_image().get_pixelv(at)
			var cands: Array = []
			for c in level.get_children():
				cands.append(c)
				if c == hero:
					for g in c.get_children():
						cands.append(g)
						for g2 in g.get_children():
							cands.append(g2)
			for c in cands:
				if not (c is CanvasItem) or not c.visible:
					continue
				c.visible = false
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var now: Color = get_root().get_viewport().get_texture().get_image().get_pixelv(at)
				c.visible = true
				if absf(now.g - base.g) + absf(now.r - base.r) + absf(now.b - base.b) > 0.02:
					var sc: Script = c.get_script()
					print("probe: ", c, " pos ", c.get("position"), " ", sc.resource_path if sc != null else "", " ", sc.get_global_name() if sc != null else &"", " z=", c.get("z_index"), " poly=", c.get("polygon").slice(0, 3) if c is Polygon2D else [], " ", base, " -> ", now)
		if args.has("seq"):                        # a row of pictures while he moves on by himself (a slide): every 0.25 s
			for i in int(args.seq):
				await create_timer(0.25, true, false, true).timeout
				await RenderingServer.frame_post_draw
				get_root().get_viewport().get_texture().get_image().save_png("%s/q_%02d.png" % [args.out, i])
				print("seq %d hero=%s %s" % [i, hero.global_position.round(), hero.state])
		if args.has("nohud"):                      # the WORLD only: no HUD, buttons or banners (their own rows look at them)
			for c in level.get_children():
				if c is CanvasLayer:
					c.visible = false
			for c in level.get_children():               # a bolt in mid flight is a passing flash (additive, the approved effect), not scenery
				if c is Enemy.Shot:
					c.visible = false
		await RenderingServer.frame_post_draw
		if paused:
			push_error("level_shot: the game is paused at x=%d - this photo shows an old frame" % int(x))
		print("shot x=%d hero=%s state=%s" % [int(x), hero.global_position.round(), hero.state])
		var shot := "s_%d%s%s.png" % [int(x), ("_y%d" % int(float(p2[1]))) if p2.size() > 1 and args.has("ytag") else "", "" if not args.has("face") else ("_r" if float(args.face) > 0.0 else "_l")]
		get_root().get_viewport().get_texture().get_image().save_png("%s/%s" % [args.out, shot])
		var w := (get_root().get_final_transform() * get_root().get_canvas_transform()).affine_inverse()
		var tl: Vector2 = w * Vector2.ZERO
		var br: Vector2 = w * Vector2(get_root().size)
		index.append({"nohud": args.has("nohud"), "shot": shot, "level": id, "x0": tl.x, "y0": tl.y, "x1": br.x, "y1": br.y})
	var f := FileAccess.open("%s/index.json" % args.out, FileAccess.WRITE)
	f.store_string(JSON.stringify(index))
	quit()


func _hide(n: Node, words: PackedStringArray) -> void:
	for c in n.get_children():
		var sc: Script = c.get_script()
		var what := c.get_class() + " " + String(c.name)
		if sc != null:
			what += " " + sc.resource_path + " " + String(sc.get_global_name())
			for k in sc.get_instance_base_type().split(" "):
				what += " " + k
		if c is Node2D and c.has_meta("kind"):
			what += " " + String(c.get_meta("kind"))
		for w in words:
			if w in what and c is CanvasItem:
				c.self_modulate.a = 0.0
		_hide(c, words)
