extends SceneTree
## Pictures of the V3 creature rigs in their moods (a contact sheet, for review):
##   godot --path game_v4 -s res://tests/creature_show.gd -- --out=C:/dir/creatures.png
var out := "user://creatures.png"


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	_run.call_deferred()


func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	var bg := ColorRect.new()
	bg.color = Color(0.44, 0.55, 0.46)
	bg.size = Vector2(1280, 720)
	get_root().add_child(bg)
	var rigs: Array = []
	var x := 130.0
	for m in ["idle", "run", "scared", "eat", "sleep", "ok"]:
		var p := PiloRig.make()
		p.mode = m
		p.speed = 300.0 if m == "run" else 0.0
		p.scale = Vector2(0.36, 0.36)
		p.position = Vector2(x, 230)
		get_root().add_child(p)
		rigs.append(p)
		x += 205.0
	x = 130.0
	for c in [["murkling", "idle"], ["murkling", "alert"], ["guardian", "walk"], ["guardian", "alert"], ["smoke_fish", "idle"], ["smoke_fish", "alert"]]:
		var r := CreatureRig.make(c[0])
		r.mood = c[1]
		r.speed = 80.0 if c[1] != "idle" else 0.0
		r.scale = Vector2(0.4, 0.4)
		r.position = Vector2(x, 480 if c[0] != "smoke_fish" else 460)
		get_root().add_child(r)
		rigs.append(r)
		x += 205.0
	var m2 := CreatureRig.make("murkling")
	for n in m2.bones:
		(m2.bones[n] as Node2D).visible = n == "released"
	m2.scale = Vector2(0.4, 0.4)
	m2.position = Vector2(130, 690)
	get_root().add_child(m2)
	for i in 100:
		for r in rigs:
			r.tick(1.0 / 60.0)
		await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_viewport().get_texture().get_image().save_png(out)
	quit()
