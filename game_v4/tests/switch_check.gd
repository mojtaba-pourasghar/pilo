extends "res://tests/v6_base.gd"
## Q174 rows 1, 3, 4: nobody follows the hero; at every work place of every "call" level the message names who is needed, he comes in,
## the whole game is his (camera, stick, power button) with no limit of time or distance while the hero stands safe, he does the job,
## the message says to switch to the hero, and he leaves the scene. -- [--level=ch01_l2_a]


func run() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		only = a.trim_prefix("--level=")
	for id in ["ch01_l2_a", "ch01_l2_b", "ch01_l2_b_nodeed"]:
		if only == "" or only == id:
			await _level(id)


func others() -> Array:
	return level.get_children().filter(func(n): return (n is HeroBody and n != level.hero) or (n is Companion and n.visible) or (n is AuxMate and n.modulate.a > 0.05))


func _level(id: String) -> void:
	if id == "ch01_l2_b":
		Deeds.set_done("bridge_wedges")
	elif id.ends_with("nodeed"):
		DirAccess.remove_absolute(OS.get_environment("DEEDS_PATH"))
	Pieces.grant("W2")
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
	ok(p.posts.size() >= 5 and get_nodes_in_group("v6_task").all(func(t): return String(t.d.get("who", "hero")) == "hero" or t.done or t.d.has("alt_for") or p.posts.any(func(q): return q.d.jobs.has(t.d.flag))),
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
		put(p.place(c).x, p.place(c).y - 120.0)
		await secs(0.4)
		var ask := p.prompt()
		ok(ask == Strings.t("call_who") % Strings.t(String(c.h.name)) and p.can_switch(), "%s %s: «%s»" % [id, c.d.id, ask])
		hud.press_switch()
		await until_phase(p)
		var hero_at: Vector2 = level.hero.global_position
		ok(p.actor_id() == who and p.phase == "work" and level.hero.control == null and level.control.hero == p.body and level.cam.get("hero") == p.body and p.body.control == level.control,
				"%s: %s has the camera, the stick and the buttons" % [c.d.id, who])
		var x0 := p.body.global_position.x
		var dir := 1.0 if id == "ch01_l2_a" and c.d.id == "a1" else -signf(x0 - hero_at.x + 0.01)
		level.control.run = dir
		await secs(0.25)
		level.control.run = 0.0
		ok(absf(p.body.global_position.x - x0) > 20.0 and level.hero.global_position.distance_to(hero_at) < 3.0, "%s: the stick moves %s, the hero stands" % [c.d.id, who])
		ok(not level.hurt(0.0, "test", 1), "%s: the hero is safe" % c.d.id)
		if last.is_empty():
			await secs(14.0)
			ok(p.is_switched(), "%s: 14 s later the game is still his: no time limit" % c.d.id)
			last = c
		for f in c.d.jobs:
			var t := task(String(f))
			put(t.global_position.x - 40.0, t.global_position.y - 120.0)
			await secs(0.7)
			ok(not t.done and t.progress == 0.0, "%s: standing there is not enough" % f)
			level.control.fire = true
			for i in 60 * 5:
				if t.done:
					break
				await process_frame
			ok(t.done, "%s: his power button did the job %s" % [who, f])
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
