extends SceneTree
## TASK_38 row 3 (rule 22): "every level is alive". In each scene of A and B two pictures 3 s apart (hero, companion and HUD hidden); the picture is
## cut into a 6 x 4 grid and every cell whose pixels changed counts; at least 4 cells must change in each scene, and the changing cells are
## listed per scene.
##   godot --path game_v4 --resolution 1280x720 --fixed-fps 60 -s res://tests/alive_check.gd -- [--out=C:/dir] [--only=a|b]
var args := {}
const SCENES := {
	"ch01_l1_a": [["dawn", 1800.0], ["trunk", 11200.0], ["pond", 13000.0], ["dawn_2", 18500.0], ["garden", 22500.0]],
	"ch01_l1_b": [["grey", 1500.0], ["dusk", 6500.0], ["night", 10500.0], ["cage", 12600.0], ["k2_canopy", 22000.0], ["k2_hollow", 27000.0], ["k2_fall", 32000.0]],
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
	while t < sec:
		await process_frame
		t += get_root().get_process_delta_time()


func _grab() -> Image:
	await RenderingServer.frame_post_draw
	return get_root().get_viewport().get_texture().get_image()


func _run() -> void:
	await process_frame
	get_root().size = Vector2i(1280, 720)
	if args.has("out"):
		DirAccess.make_dir_recursive_absolute(String(args.out))
	for id in SCENES:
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
		for sc in SCENES[id]:
			var x: float = sc[1]
			var y := 940.0
			var best := 1e9
			for cp in level.data.checkpoints:
				if absf(float(cp[0]) - x) < best:
					best = absf(float(cp[0]) - x)
					y = float(cp[1])
			hero.global_position = Vector2(x, float(level.call("snap_y", x, y)) - 4.0)
			hero.velocity = Vector2.ZERO
			await _wait(2.5)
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
		current_scene.queue_free()
		await process_frame
	print("ALIVE ", "OK" if failed == 0 else "FAILED %d scenes" % failed)
	quit(1 if failed > 0 else 0)
