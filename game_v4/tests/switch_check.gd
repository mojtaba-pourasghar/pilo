extends "res://tests/v6_base.gd"
## Q174 rows 1, 3, 4: nobody follows the hero; at every work place of every "call" level the message names who is needed, he comes in,
## the whole game is his (camera, stick, power button) with no limit of time or distance while the hero stands safe, he does the job,
## the message says to switch to the hero, and he leaves the scene. -- [--level=ch01_l2_a]


func run() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		only = a.trim_prefix("--level=")
	var all := ["ch01_l2_a", "ch01_l2_b", "ch01_l2_b_nodeed"]
	for n in range(3, 9):
		all.append_array(["ch01_l%d_a" % n, "ch01_l%d_b" % n])
	OS.set_environment("NO_AUX", "1")
	OS.set_environment("FOX_STAGE", "2")
	for piece in ["W2", "W3", "W4", "W5", "W6", "W7", "W8", "P2", "P3", "P4", "P5", "P6", "P7", "Q2", "Q3", "Q4", "Q5", "Q6", "Q7"]:
		Pieces.grant(piece)                       # (no window of a missing piece stops the game here)
	for id in all:
		if only == "" or only == id:
			await _level(id)


func others() -> Array:
	return level.get_children().filter(func(n): return (n is HeroBody and n != level.hero) or (n is Companion and n.visible) or (n is AuxMate and n.modulate.a > 0.05))


func _level(id: String) -> void:
	if id == "ch01_l2_b":
		Deeds.set_done("bridge_wedges")
	elif id.ends_with("nodeed"):
		DirAccess.remove_absolute(OS.get_environment("DEEDS_PATH"))
	Inventory.awaken("verdlin")
	Inventory.awaken("verdlin_elder")
	Economy.add_coins(3000)
	Inventory.buy_tool("wedge_rope_kit")
	await load_level(id.trim_suffix("_nodeed"))
	for g in level.get_children():                    # (nor the guardian's door, nor the closed ways)
		if g.get("d") is Dictionary and String(g.d.get("type", "")) == "v6_arena":
			g.queue_free()
	for e in get_nodes_in_group("enemy"):              # (the crossing is not the matter here)
		e.queue_free()
	level.v6.give("pierstone")
	var p: PartyCall = level.v6.party
	var hud: V6Hud = level.v6.get_meta("hud")
	ok(p.posts.size() >= 2 and get_nodes_in_group("v6_task").all(func(t): return String(t.d.get("who", "hero")) == "hero" or t.done or t.d.has("alt_for") or p.posts.any(func(q): return (q.d.get("jobs", []) as Array).has(t.d.flag))),
			"%s: every job of a companion has its work place (%d)" % [id, p.posts.size()])
	# nobody walks behind him
	level.control.run = 1.0
	var alone := true
	for i in 40:
		await process_frame
		alone = alone and others().is_empty()
	level.control.run = 0.0
	ok(alone and p.actor_id() == "hero", "%s: he walks alone: nobody follows" % id)
	var last := {}
	for c in p.posts:
		for f in c.d.get("needs", []):
			level.v6.set_flag(String(f))
		var who := String(c.d.who)
		_open_way(c)
		put(p.place(c).x, p.place(c).y - 120.0)
		await secs(0.4)
		if bool(c.d.get("swim", false)):
			await secs(0.8)
		var ask := p.prompt()
		var said: String = "" if c.d.get("opt", false) else Strings.t("call_who") % Strings.t(String(c.h.name))
		ok(ask == said and p.can_switch() and String(p.near_post().d.id) == String(c.d.id), "%s %s: «%s»%s" % [id, c.d.id, ask, "" if ask != "" else " (only the button: an easier way)"])
		if not p.can_switch() or String(p.near_post().d.id) != String(c.d.id):
			continue
		hud.press_switch()
		await until_phase(p)
		var hero_at: Vector2 = level.hero.global_position
		ok(p.actor_id() == who and p.phase == "work" and level.hero.control == null and level.control.hero == p.body and level.cam.get("hero") == p.body and p.body.control == level.control,
				"%s: %s has the camera, the stick and the buttons" % [c.d.id, who])
		var x0 := p.body.global_position.x
		var dir := 1.0 if id == "ch01_l2_a" and c.d.id == "a1" else -signf(x0 - hero_at.x + 0.01)
		if c.d.get("swim", false) or c.d.has("ask"):
			dir = signf(p.place(c).x - x0 + 0.01)
		level.control.run = dir
		await secs(0.25)
		level.control.run = 0.0
		if absf(p.body.global_position.x - x0) <= 20.0:            # (a wall or an edge on that side: the other way)
			level.control.run = -dir
			await secs(0.25)
			level.control.run = 0.0
		ok(absf(p.body.global_position.x - x0) > 20.0 and level.hero.global_position.distance_to(hero_at) < 3.0, "%s: the stick moves %s, the hero stands" % [c.d.id, who])
		ok(not level.hurt(0.0, "test", 1), "%s: the hero is safe" % c.d.id)
		if last.is_empty():
			await secs(14.0)
			ok(p.is_switched(), "%s: 14 s later the game is still his: no time limit" % c.d.id)
			last = c
		for f in c.d.get("jobs", []):
			var t := _job(String(f), who)
			put(t.global_position.x - 40.0, t.global_position.y - 120.0)
			await secs(0.7)
			ok(not t.done and t.progress == 0.0, "%s: standing there is not enough" % f)
			level.control.fire = true
			for i in 60 * 5:
				if t.done:
					break
				await process_frame
			ok(t.done, "%s: his power button did the job %s" % [who, f])
		if c.d.has("ask"):
			put(p.place(c).x, p.place(c).y - 120.0)
			await secs(0.6)
			level.control.fire = true
			await secs(0.4)
			if String(c.d.ask) == "v6_knots:heavy":                  # (the root under him counts on its beat)
				var kn := prop("v6_knots")
				put(float(kn.d.pads[kn.current()][0]), float(kn.d.y) - 100.0)
				await secs(0.6)
				for i in 200:
					if kn.glowing() and kn.now().y < 0.2:
						break
					await process_frame
				var wrong0: int = kn.wrongs
				level.control.fire = true
				await secs(0.3)
				ok(kn.by.pad == 1 and kn.wrongs == wrong0, "pilo: his power pressed the heavy root on its beat (%s, wrong %d, %s)" % [str(kn.by), kn.wrongs, str(p.body.global_position)])
				kn.pos = kn.order().find(kn.order().filter(func(q): return String(kn.d.pads[q][2]) == "hero")[0])
			ok(p.finished(c), "%s: his power did it (%s)" % [who, c.d.ask])
		ok(p.prompt() == Strings.t("call_back") % p.hero_name(), "%s: «%s»" % [c.d.id, p.prompt()])
		hud.press_switch()
		ok(p.actor_id() == "hero" and level.hero.control == level.control and level.cam.get("hero") == level.hero, "%s: the game is the hero's again" % c.d.id)
		put(hero_at.x)
		await secs(PartyCall.LEAVE_MAX + 0.3)
		ok(others().is_empty() and p.near_post().get("d", {}) != c.d, "%s: %s left the scene" % [c.d.id, who])


func until_phase(p: PartyCall) -> void:
	for i in 60 * 4:
		if p.phase == "work":
			return
		await process_frame


func _job(flag: String, who: String) -> Node2D:
	for n in get_nodes_in_group("v6_task"):
		if String(n.d.flag) == flag and String(n.d.who) == who:
			return n
	return null


## what a player has done before this work place (the thing carried, the roles won, the puzzle at the step that wants him)
func _open_way(c: Dictionary) -> void:
	level.v6.carry["cap_key"] = 1
	for f in c.d.get("jobs", []):
		var t := _job(String(f), String(c.d.who))
		if t != null:
			level.v6.flags.erase(String(f))            # (an earlier one who can do the same job)
			for n in t.d.get("needs", []):
				if not (c.d.jobs as Array).has(n):
					level.v6.set_flag(String(n))
	match String(c.d.get("ask", "")):
		"v6_emblems:grow", "v6_emblems:small":
			var em := prop("v6_emblems")
			var role := String(c.d.ask).get_slice(":", 1)
			level.v6.set_flag(String(em.socket(role).has))
			em.placed.clear()
			em.order = [role, "strike", "grow" if role == "small" else "small"]
		"v6_soil:g1":
			level.v6.set_flag("verdlin_out")
		"v6_soil:s4v":
			level.v6.set_flag("vine_down")
		"v6_soil:wake":
			for n in get_nodes_in_group("v6_soil"):
				for f in n.d.get("needs", []):
					level.v6.set_flag(String(f))
		"v6_knots:heavy":
			var kn := prop("v6_knots")
			kn.pos = kn.order().find(kn.order().filter(func(q): return String(kn.d.pads[q][2]) == "heavy")[0])
		"v6_gears:axle":
			level.v6.set_flag("leaf_awake")
		"v6_lullaby:spark", "v6_lullaby:grow":
			for f in prop("v6_lullaby").d.get("needs", []):
				level.v6.set_flag(String(f))
