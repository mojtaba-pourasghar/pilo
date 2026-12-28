extends SceneTree
## TASK_38 row 3 (rule 22): "every level is alive". In each scene of A and B two pictures 3 s apart (hero, companion and HUD hidden); the picture is
## cut into a 6 x 4 grid and every cell whose pixels changed counts; at least 4 cells must change in each scene, and the changing cells are
## listed per scene.
##   godot --path game_v4 --resolution 1280x720 --fixed-fps 60 -s res://tests/alive_check.gd -- [--out=C:/dir] [--only=a|b]
var args := {}
const SCENES := {
	"ch01_l1_a": [["dawn", 1800.0], ["trunk", 11200.0], ["pond", 13000.0], ["dawn_2", 18500.0], ["garden", 22500.0]],
	"ch01_l1_b": [["grey", 1500.0], ["dusk", 6500.0], ["night", 9500.0], ["k2_canopy", 10500.0], ["k2_hollow", 11900.0], ["k2_fall", 13300.0], ["cage", 15050.0]],
}
const V6_SCENES := {       # TASK_45: level 2; its own markers, people and HUD are hidden, only the WORLD may count
	"ch01_l2_a": [["bank", 600.0], ["ravine", 2850.0], ["pool", 4000.0], ["weights", 5150.0], ["far_bank", 7600.0]],
	"ch01_l2_b": [["bank", 600.0], ["spans", 2700.0], ["channel", 5350.0], ["guardian", 5700.0], ["escape", 8300.0]],
	"ch01_l3_a": [["cp1", 120.0, 2680.0], ["cp2", 2760.0, 980.0], ["cp3", 4150.0, 980.0], ["cp4", 5320.0, 980.0]],
	"ch01_l3_b": [["cp1", 120.0, 880.0], ["cp2", 3150.0, 1210.0], ["cp3", 5700.0, 1330.0], ["cp4", 6900.0, 1330.0]],
	"ch01_l4_a": [["cp1", -500.0, 980.0], ["cp2", 1400.0, 1680.0], ["cp3", 3050.0, 1680.0]],
	"ch01_l4_b": [["cp1", 200.0, 3980.0], ["cp2", 1300.0, 2780.0], ["cp3", 3150.0, 1980.0], ["cp4", 3960.0, 1380.0]],
	"ch01_l5_a": [["cp1", 100.0, 780.0], ["cp2", 1300.0, 980.0], ["cp3", 3500.0, 1680.0], ["cp4", 5720.0, 1980.0], ["cp5", 6950.0, 1980.0]],
	"ch01_l5_b": [["cp1", 100.0, 4580.0], ["cp2", 1300.0, 3380.0], ["cp3", 4300.0, 2780.0], ["cp4", 5560.0, 1580.0], ["cp5", 6500.0, 1580.0]],
	"ch01_l6_a": [["cp1", 100.0, 980.0], ["cp2", 1300.0, 980.0], ["cp3", 4500.0, 980.0], ["cp4", 6050.0, 980.0], ["cp5", 7300.0, 980.0]],
	"ch01_l6_b": [["cp1", 100.0, 1980.0], ["cp2", 1450.0, 1980.0], ["cp3", 4500.0, 1980.0], ["cp4", 7230.0, 1980.0], ["cp5", 8200.0, 1980.0]],
	"ch01_l7_a": [["cp1", 1520.0, 2880.0], ["cp2", 2500.0, 2880.0], ["cp3", 2760.0, 1980.0]],
	"ch01_l7_b": [["cp1", 1520.0, 2880.0], ["cp2", 2500.0, 2880.0], ["cp3", 2760.0, 1980.0]],
	"ch01_l8_a": [["cp1", 150.0, 1520.0], ["cp2", 1600.0, 1580.0], ["cp3", 3520.0, 2280.0], ["cp4", 4200.0, 2280.0]],
	"ch01_l8_b": [["cp1", 170.0, 1300.0], ["cp2", 1880.0, 1480.0], ["cp3", 2620.0, 1480.0], ["cp4", 3640.0, 1480.0]],
}
const COLS := 6
const ROWS := 4
var failed := 0


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_shot.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_shot_deeds.json")
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t := 0.0
	RenderingServer.render_loop_enabled = false          # (nobody looks at the frames in between)
	while t < sec:
		await process_frame
		t += get_root().get_process_delta_time()
	RenderingServer.render_loop_enabled = true
	await process_frame
	await process_frame


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	return get_root().get_viewport().get_texture().get_image()


func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	if args.has("out"):
		DirAccess.make_dir_recursive_absolute(String(args.out))
	var only := OS.get_environment("LEVEL")
	OS.unset_environment("LEVEL")
	var scenes: Dictionary = SCENES
	if V6_SCENES.has(only):
		scenes = {only: V6_SCENES[only]}
		load("res://tests/safe_save.gd").use("alive")
		OS.set_environment("NO_INTRO", "1")
	for id in scenes:
		if args.has("only") and not id.ends_with("_" + String(args.only)):
			continue
		Flow.play(self, id, false)
		await _wait(2.0)
		var level: Node2D = current_scene
		var hero: HeroBody = level.hero
		level.control.set_process(false)
		hero.visible = false
		if level.companion != null:
			level.companion.visible = false
		level.hud.get_parent().visible = false
		if V6_SCENES.has(id):
			for n in level.get_children():
				var d: Variant = n.get("d")
				if n is CanvasLayer or n is Enemy or n is Party or n.is_in_group("pickup") or (d is Dictionary and String(d.get("type", "")).begins_with("v6_")) or (n is HeroBody):
					n.set("visible", false)
		for sc in scenes[id]:
			var x: float = sc[1]
			var y := 940.0
			var best := 1e9
			for cp in level.data.checkpoints:
				if absf(float(cp[0]) - x) < best:
					best = absf(float(cp[0]) - x)
					y = float(cp[1])
			if sc.size() > 2:                          # (levels on several storeys name the height too)
				y = float(sc[2])
			hero.global_position = Vector2(x, float(level.call("snap_y", x, y)) - 4.0)
			hero.velocity = Vector2.ZERO
			await _wait(2.5)
			if V6_SCENES.has(id):                    # a camera still easing would change every cell: hold it, only the world may move
				level.cam.process_mode = Node.PROCESS_MODE_DISABLED
				await _wait(0.2)
			var a: Image = await _grab()
			await _wait(3.0)
			var b: Image = await _grab()
			var changed: Array = []
			var cw := a.get_width() / COLS
			var ch := a.get_height() / ROWS
			for r in ROWS:
				for c in COLS:
					var diff := 0.0
					var n := 0
					for yy in range(r * ch, (r + 1) * ch, 4):
						for xx in range(c * cw, (c + 1) * cw, 4):
							var pa := a.get_pixel(xx, yy)
							var pb := b.get_pixel(xx, yy)
							diff += absf(pa.r - pb.r) + absf(pa.g - pb.g) + absf(pa.b - pb.b)
							n += 1
					if diff / float(n) > 0.006:
						changed.append("%d,%d" % [c, r])
			var ok: bool = changed.size() >= 4
			if not ok:
				failed += 1
			print("%s %-7s x=%5d  changed cells %2d/%d  %s  %s" % [id, sc[0], int(x), changed.size(), COLS * ROWS, "OK" if ok else "FAIL", ",".join(changed)])
			if args.has("out"):
				a.save_png("%s/%s_%s_0.png" % [args.out, id.right(1), sc[0]])
				b.save_png("%s/%s_%s_1.png" % [args.out, id.right(1), sc[0]])
			if V6_SCENES.has(id):
				level.cam.process_mode = Node.PROCESS_MODE_INHERIT
		current_scene.queue_free()
		await process_frame
	print("ALIVE ", "OK" if failed == 0 else "FAILED %d scenes" % failed)
	quit(1 if failed > 0 else 0)
