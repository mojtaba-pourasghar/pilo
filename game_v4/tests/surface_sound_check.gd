extends SceneTree
## TASK_34 row 9 (CLAUDE.md rule 17): every surface has its sounds, a licence line, and the level knows what the hero stands on.
##   1. files: step_<s>_0..2 + land_<s> for each surface of Level.SURFACES, swim_0..2, splash - they load and are not empty/silent-short
##   2. licence: docs/audio/sound_sources.json has the "surfaces" entry (source + licence)
##   3. in the levels: the hero dropped on grass, a rock, a stump, a bridge, a log, in the shallows and in deep water - surface_under() and swimming
## Prints a report; exit code 1 on any failure.
var fails := 0


func ok(c: bool, what: String) -> void:
	print(("  ok   " if c else "  FAIL ") + what)
	if not c:
		fails += 1


func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_surf_deeds.json")
	_run.call_deferred()


func _run() -> void:
	var lvs: GDScript = load("res://scripts/level.gd")
	var surfaces: Array = lvs.get_script_constant_map()["SURFACES"]
	for s in surfaces:
		var names := ["step_%s_0" % s, "step_%s_1" % s, "step_%s_2" % s, "land_%s" % s]
		var good := true
		var lens := []
		for n in names:
			var st: AudioStream = load("res://audio/sfx/%s.ogg" % n) if ResourceLoader.exists("res://audio/sfx/%s.ogg" % n) else null
			if st == null or st.get_length() < 0.08:
				good = false
			lens.append(snappedf(st.get_length(), 0.01) if st else 0.0)
		ok(good, "%s: 3 steps + landing %s" % [s, str(lens)])
	for n in ["swim_0", "swim_1", "swim_2", "splash"]:
		var st: AudioStream = load("res://audio/sfx/%s.ogg" % n) if ResourceLoader.exists("res://audio/sfx/%s.ogg" % n) else null
		ok(st != null and st.get_length() > 0.1, "swim: %s" % n)
	var src := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/audio/sound_sources.json"))
	var js = JSON.parse_string(src)
	var surf_entry = js.get("game_v4", {}).get("surfaces", null) if js is Dictionary else null
	ok(surf_entry is Dictionary and String(surf_entry.get("license", "")) != "" and String(surf_entry.get("source", "")) != "", "licence: sound_sources.json game_v4.surfaces")
	# in the levels
	var only := OS.get_environment("LEVEL")
	OS.unset_environment("LEVEL")
	var cases: Array = [["ch01_l1_a", [["grass", Vector2(2000, 700)], ["stone", Vector2(1150, 500)], ["wood", Vector2(8600, 450)], ["wood", Vector2(19400, 850)],
			["water", Vector2(16640, 1430)], ["swim", Vector2(14000, 1550)]]],
			["ch01_l1_b", [["grass", Vector2(2000, 700)], ["stone", Vector2(1200, 600)], ["wood", Vector2(16750, 380)], ["dirt", Vector2(17450, 800)]]]]
	var v6_cases := {
		"ch01_l2_a": [["grass", Vector2(250, 900)], ["wood", Vector2(575, 900)], ["wood", Vector2(2300, 800)], ["stone", Vector2(4000, 1040)], ["swim", Vector2(3560, 1300)],
				["grass", Vector2(6800, 840)]],
		"ch01_l2_b": [["grass", Vector2(600, 900)], ["wood", Vector2(5840, 650)], ["stone", Vector2(4470, 840)], ["swim", Vector2(4950, 1300)],
				["grass", Vector2(8300, 860)]],
	}
	if v6_cases.has(only):
		cases = [[only, v6_cases[only]]]
		load("res://tests/safe_save.gd").use("surface")
		OS.set_environment("NO_INTRO", "1")
	for case in cases:
		Flow.level = case[0]
		var lv: Node = load("res://scenes/main.tscn").instantiate()
		root.add_child(lv)
		await create_timer(1.5, true, false, true).timeout
		var hero: HeroBody = lv.hero
		lv.control.set_process(false)
		if lv.v6 != null:
			lv.v6.set_flag("s2_platform")          # the plank over the ravine lies (the wood case)
		for c in case[1]:
			hero.global_position = c[1]
			hero.velocity = Vector2.ZERO
			hero.frozen = String(c[0]) == "water"          # (the banks of these ponds are steep: no wading strip; the feet held just under the surface)
			for i in 90:
				await physics_frame
			var got: String = "swim" if hero.swimming else String(lv.call("surface_under"))
			hero.frozen = false
			ok(got == String(c[0]), "%s at %s: %s (want %s) floor=%s" % [case[0], str(c[1]), got, c[0], str(hero.is_on_floor())])
		lv.queue_free()
		await process_frame
	print("surface_sound_check: ", "OK" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)
