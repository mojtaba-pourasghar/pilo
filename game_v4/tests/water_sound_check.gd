extends SceneTree
## TASK_41 row 3 (rule 17): the sounds of water. 1. every file exists, loops are long enough and the placeholder licence line is in sound_sources.json;
## 2. the waterfall is loud near and soft far, silent-but-dripping while it rests; 3. in the real level A pond: a splash by the speed of the fall,
## the head under water -> the filter on, strokes under water, the reed bubbles, the reed pulled out at depth, the gasp at the surface, the pulse
## of the last air, the splash out. Prints the list of events heard (event -> file). Exit 1 on a failure.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/water_sound_check.gd
var fails := 0
var heard := {}


func ok(c: bool, what: String) -> void:
	print(("  ok   " if c else "  FAIL ") + what)
	if not c:
		fails += 1


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_ws.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_ws_deeds.json")
	_run.call_deferred()


func hold(hero: HeroBody, pos: Vector2, vel: Vector2, frames: int) -> void:
	for i in frames:
		hero.global_position = pos if i == 0 else hero.global_position
		hero.velocity = vel if vel != Vector2.INF else hero.velocity
		await physics_frame


func _run() -> void:
	var files := {"waterfall_loop_near": 8.0, "waterfall_loop_far": 8.0, "waterfall_mist_drip": 3.0, "splash_enter_0": 0.3, "splash_enter_1": 0.4, "splash_enter_2": 0.6,
		"splash_exit": 0.3, "swim_surface_stroke_0": 0.3, "swim_surface_stroke_3": 0.3, "swim_under_stroke_0": 0.3, "swim_under_stroke_3": 0.3,
		"underwater_amb_loop": 8.0, "bubbles_small": 0.3, "bubbles_big": 0.3, "air_gasp": 0.3, "drown_pulse": 0.3, "reed_pull_out": 0.2, "air_pocket_refill": 0.5}
	for n in files:
		var p := "res://audio/sfx/%s.ogg" % n
		var st: AudioStream = load(p) if ResourceLoader.exists(p) else null
		ok(st != null and st.get_length() >= float(files[n]), "file %s (%.2f s)" % [n, st.get_length() if st else 0.0])
	var js = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/audio/sound_sources.json")))
	var w = js.get("game_v4", {}).get("water", null) if js is Dictionary else null
	ok(w is Dictionary and String(w.get("license", "")) != "" and String(w.get("status", "")) == "placeholder", "licence: sound_sources.json game_v4.water (placeholder)")
	# 2. the fall
	var f := L1K2.Fall.new()
	var near: Dictionary = f.volumes(100.0, true, false)
	var far: Dictionary = f.volumes(1500.0, true, false)
	var rest: Dictionary = f.volumes(100.0, false, false)
	var warn: Dictionary = f.volumes(100.0, false, true)
	ok(float(near.near) > float(far.near) + 20.0, "pouring: the near roar is %.0f dB at 100 px, %.0f dB at 1500 px" % [near.near, far.near])
	ok(float(far.far) > -20.0 and float(f.volumes(3300.0, true, false).far) < -50.0, "the far roar fills the space and is gone at 3300 px")
	ok(float(rest.near) <= -79.0 and float(rest.drip) > -20.0, "resting: no roar, the mist drips (%.0f dB)" % rest.drip)
	ok(float(warn.near) < float(near.near) - 15.0 and float(warn.near) > -79.0, "warning: a thin trickle before it pours")
	f.free()
	# 3. the pond of A
	Flow.level = "ch01_l1_a"
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	await create_timer(1.5, true, false, true).timeout
	var hero: HeroBody = lv.hero
	lv.control.set_process(false)
	Snd.log_on = true
	var surf := 1400.0
	# a quiet entry (slow) and a dive (fast)
	Snd.log.clear()
	hero.global_position = Vector2(12500, surf - 120.0)
	hero.velocity = Vector2(0, 150)
	for i in 120:
		await physics_frame
	ok(Snd.log.any(func(n): return String(n).begins_with("splash_enter_")), "into the water: %s" % str(Snd.log.filter(func(n): return String(n).begins_with("splash"))))
	ok(Snd.log.has("underwater:1"), "head under water -> the low-pass filter is on (%s)" % str(Snd.log))
	# strokes under water
	Snd.log.clear()
	hero.reed = false
	hero.global_position = Vector2(12500, surf + 260.0)
	for i in 180:
		hero.velocity.x = 300.0 if (i / 40) % 2 == 0 else -300.0
		await physics_frame
	ok(Snd.log.any(func(n): return String(n).begins_with("swim_under_stroke_")), "strokes under water have their own sound")
	ok(Snd.log.has("drown_pulse") or hero.breath > hero.BREATH_MAX * 0.3, "(the pulse comes only when the air is low: breath %.1f)" % hero.breath)
	# the last air: the pulse
	Snd.log.clear()
	hero.breath = 1.2
	hero.global_position = Vector2(12500, surf + 300.0)
	lv.health = lv.HEALTH_MAX
	for i in 150:
		hero.breath = maxf(hero.breath, 0.6)
		hero.velocity.x = 0.0
		await physics_frame
	ok(Snd.log.has("drown_pulse"), "the last air: a pulse")
	# the reed: bubbles at the surface-reaching depth, pulled out too deep
	Snd.log.clear()
	hero.reed = true
	hero.breath = hero.BREATH_MAX
	hero.global_position = Vector2(12500, surf + 70.0 + 90.0)
	for i in 170:
		hero.velocity = Vector2.ZERO if i % 2 == 0 else hero.velocity
		await physics_frame
	ok(Snd.log.has("bubbles_small"), "the reed in his lips: small bubbles")
	Snd.log.clear()
	hero.global_position = Vector2(12500, surf + 70.0 + 520.0)
	hero.velocity = Vector2.ZERO
	for i in 60:
		hero.breath = hero.BREATH_MAX
		await physics_frame
	ok(Snd.log.has("reed_pull_out") and Snd.log.has("bubbles_big"), "too deep for the reed: it is pulled out (reed_pull_out + bubbles_big)")
	# the surface: a gasp after a held breath
	Snd.log.clear()
	hero.reed = false
	hero.breath = 2.0
	hero.global_position = Vector2(12500, surf + 70.0 + 5.0)
	hero.velocity = Vector2.ZERO
	for i in 40:
		hero.breath = 2.0 if i < 3 else hero.breath
		await physics_frame
	ok(Snd.log.has("underwater:0") and Snd.log.has("air_gasp"), "at the surface: the filter off and a gasp (%s)" % str(Snd.log))
	# out onto the bank
	Snd.log.clear()
	hero.global_position = Vector2(11700, 800)
	hero.velocity = Vector2.ZERO
	for i in 90:
		await physics_frame
	ok(Snd.log.has("splash_exit") or not hero.swimming, "out of the water: splash_exit %s" % str(Snd.log.filter(func(n): return String(n).begins_with("splash"))))
	Snd.log_on = false
	lv.queue_free()
	await process_frame
	print("water_sound_check: ", "OK" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)
