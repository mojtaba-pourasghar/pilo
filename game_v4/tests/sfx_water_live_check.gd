extends SceneTree
## TASK_41 row 3: the REAL Sfx autoload: the falls' three loops play and follow the hero's distance,
## the underwater low-pass really goes on the master bus and comes off, and the far roar is the ambience of the falls' space.
var fails := 0


func ok(c: bool, what: String) -> void:
	print(("  ok   " if c else "  FAIL ") + what)
	if not c:
		fails += 1


func _init() -> void:
	OS.set_environment("SKIP_LOADING", "1")
	OS.set_environment("KEY_SEED", "1")
	OS.set_environment("PROGRESS_PATH", OS.get_user_data_dir() + "/pilo_swl.json")
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_swl_deeds.json")
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var sfx: Node = root.get_node("Sfx")                  # (the autoload exists by the time a deferred `_run` runs)
	Flow.level = "ch01_l1_b"
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	await create_timer(1.5, true, false, true).timeout
	lv.control.set_process(false)
	var falls := get_nodes_in_group("l1_fall")
	ok(falls.size() == 2, "two falls in level B")
	var f: Node = falls[0]
	var hero: HeroBody = lv.hero
	hero.global_position = f.global_position + Vector2(-100, -4)
	await create_timer(2.5, true, false, true).timeout
	f.set("_t", 0.5)
	await create_timer(1.5, true, false, true).timeout
	ok(f._near != null and f._near.playing and f._far.playing and f._drip.playing, "the three loops play (near, far, drip)")
	var near_close: float = f._near.volume_db
	hero.global_position = f.global_position + Vector2(-1300, -4)
	f.set("_t", 0.5)
	await create_timer(2.0, true, false, true).timeout
	ok(f._near.volume_db < near_close - 15.0, "moving away: the roar fades (%.1f -> %.1f dB)" % [near_close, f._near.volume_db])
	hero.global_position = f.global_position + Vector2(-100, -4)
	f.set("_t", 3.0)                                       # it rests
	await create_timer(1.5, true, false, true).timeout
	ok(f._near.volume_db < -60.0 and f._drip.volume_db > -45.0, "resting: the roar is gone (%.0f dB), the mist drips (%.0f dB)" % [f._near.volume_db, f._drip.volume_db])
	# the low-pass on the master bus
	hero.global_position = f.global_position + Vector2(-100, -4)
	hero.velocity = Vector2.ZERO
	await create_timer(1.0, true, false, true).timeout
	Snd.underwater(true)
	await create_timer(0.6, true, false, true).timeout
	var fx: AudioEffectLowPassFilter = null
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) is AudioEffectLowPassFilter:
			fx = AudioServer.get_bus_effect(0, i)
	ok(fx != null and fx.cutoff_hz < 1200.0 and sfx._uw_player != null and sfx._uw_player.volume_db > -15.0, "under water: the low-pass is on (%s Hz) and the underwater ambience is up" % (str(fx.cutoff_hz) if fx else "?"))
	Snd.underwater(false)
	await create_timer(0.8, true, false, true).timeout
	ok(fx.cutoff_hz > 15000.0 and sfx._uw_player.volume_db < -60.0, "back in the air: the filter is off (%.0f Hz), the ambience is gone" % fx.cutoff_hz)
	sfx.ambient("l1_k2_fall")
	await create_timer(0.3, true, false, true).timeout
	var any := false
	for a in sfx._amb:
		if a.playing and a.stream != null and String(a.stream.resource_path).contains("waterfall_loop_far"):
			any = true
	ok(any, "behind the falls the far roar is the ambience")
	lv.queue_free()
	await process_frame
	print("sfx_water_live_check: ", "OK" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)
