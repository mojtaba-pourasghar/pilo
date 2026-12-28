extends "res://tests/v6_base.gd"
## Q132 6: while the hero swims the companion waits on the dry bank (it never floats over the pond), sitting; when he comes out on
## the other side it joins him. Both parts of level 2, L3-A (S5) and L3-B (the deep pool of S5, without the deed). A window run may add -- --out=<dir> for a picture of each part.


func run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	# step 129 (Q174): in the levels of the new model nobody follows, so nobody waits at the water either: the companion is out of sight
	for id in ["ch01_l2_a", "ch01_l2_b"]:
		Economy._ensure()
		Inventory.awaken("pilo_elder")
		await load_level(String(id))
		put(4000.0 if id == "ch01_l2_a" else 4520.0, 700.0)
		await secs(1.0)
		ok(level.companion.parked and not level.companion.visible, "%s: no companion follows the hero (parked, not drawn)" % id)
	for spec in [["ch01_l3_a", 4240.0, 4620.0, 5250.0], ["ch01_l3_b", 5700.0, 6100.0, 6700.0]]:
		Economy._ensure()
		Inventory.awaken("pilo_elder")
		await load_level(String(spec[0]))
		var c: Companion = level.companion
		var hero: HeroBody = level.hero
		put(float(spec[1]), 700.0)
		c.global_position = hero.global_position + Vector2(-60, 0)
		await secs(1.0)
		var bank := hero.global_position
		hero.global_position = Vector2(float(spec[2]), bank.y + 260.0)
		hero.velocity = Vector2.ZERO
		await secs(3.5)
		ok(hero.swimming and c.waiting, "%s: he swims, the companion waits" % spec[0])
		ok(not c._in_water(c.global_position) and c.global_position.distance_to(bank) < 60.0,
				"%s: it is on the dry bank (%.0f px from where he left it)" % [spec[0], c.global_position.distance_to(bank)])
		ok(c._anim == "sit", "%s: it sits (%s)" % [spec[0], c._anim])
		if out != "":
			DirAccess.make_dir_recursive_absolute(out)
			var look := Camera2D.new()                 # (a camera of its own: the bank and the water below it in one picture)
			look.zoom = level.cam.zoom
			level.add_child(look)
			look.global_position = c.global_position + Vector2(0, 40)
			look.make_current()
			await frames(4)
			root.get_viewport().get_texture().get_image().save_png("%s/wait_%s.png" % [out, String(spec[0]).right(1)])
			look.queue_free()
			level.cam.make_current()
		put(float(spec[3]), 700.0)
		await secs(2.0)
		ok(not c.waiting and c._anim != "sit" and c.global_position.distance_to(hero.global_position) < 220.0,
				"%s: out on the other bank, it is beside him again (%.0f px)" % [spec[0], c.global_position.distance_to(hero.global_position)])
