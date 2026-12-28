extends "res://tests/v6_base.gd"
## TASK_44 row 1: the party. The helper waits at its post (never follows); ⇄ only in the post's zone; control, camera and body
## go to the helper and come back (button, time, distance) with a cooldown; the hero cannot be hurt meanwhile. Every placeholder
## helper and the elder Pilo are real part rigs that move (rule 27). Role gates: the wrong one cannot do a job.


## Step 129 (Q174): the posts are the OLD model; until the owner approves the new one they live on in L3-L8 (new model: switch_check).
func run() -> void:
	_rigs()
	await load_level("ch01_l3_a")
	var p: Party = level.v6.party
	ok(p != null and p.posts.size() == 2, "L3-A has 2 helper posts (got %d)" % (p.posts.size() if p else 0))
	put(700.0, 2380.0)
	await secs(0.5)
	ok(not p.can_switch() and not p.switch_to_near(), "no switch away from a post")
	var post_at: Vector2 = p.posts[0].node.global_position
	put(2000.0, 2380.0)
	await secs(1.0)
	ok(p.posts[0].node.global_position.distance_to(post_at) < 1.0, "the helper stays at its post (it does not follow)")
	put(1540.0, 2380.0)
	await secs(0.6)
	ok(p.can_switch(), "in the post's zone the switch is offered")
	ok(p.switch_to_near() and p.actor_id() == "tamrel" and level.hero.control == null and level.control.hero == p.body and level.cam.get("hero") == p.body,
		"⇄ gives control and camera to Tamrel")
	var h0: int = level.health
	ok(not level.hurt(0.0, "test", 1) and level.health == h0, "the hero is safe while the helper works")
	var x0: float = level.hero.global_position.x
	level.control.run = 1.0
	await secs(0.4)
	level.control.run = 0.0
	ok(p.body.global_position.x > p.posts[0].node.global_position.x + 60.0 and absf(level.hero.global_position.x - x0) < 5.0, "the finger moves the helper, not the hero")
	put(1600.0, 2380.0)
	await secs(2.6)
	ok(level.v6.has("s2_plank"), "Tamrel does its job (the plank)")
	ok(p.switch_to_near() == false, "no second switch while switched")
	p.switch_back("button")
	await secs(0.2)
	ok(p.actor_id() == "hero" and level.hero.control == level.control and level.control.hero == level.hero and level.cam.get("hero") == level.hero,
		"control and camera come back to the hero")
	put(1540.0, 2380.0)
	await secs(0.3)
	ok(not p.can_switch() and p.cooldown > 0.0, "a cooldown after the switch (%.1f s)" % p.cooldown)
	await secs(6.2)
	ok(p.switch_to_near(), "after the cooldown he can switch again")
	await secs(12.4)
	ok(not p.is_switched(), "the helper's time runs out (%.0f s) and control comes back" % float(p.cfg.switch.work_seconds))
	await secs(6.2)
	put(1540.0, 2380.0)
	await secs(0.4)
	p.switch_to_near()
	put(1540.0 + float(p.cfg.switch.work_radius) + 60.0, 2380.0)
	await secs(0.3)
	ok(not p.is_switched(), "farther than the work radius: control comes back")
	await unload()


func _rigs() -> void:
	for who in BlankRig.db():
		var r := BlankRig.make(who)
		root.add_child(r)
		var parts: int = BlankRig.db()[who].parts.size()
		var moving := {}
		var rest := {}
		for pose in ["idle", "walk", "run", "jump", "work", "attack", "special", "hurt", "down", "happy"]:
			r.pose = pose
			for i in 30:
				r.tick(1.0 / 60.0, 320.0 if pose in ["walk", "run"] else 0.0)
				if r.paint != null and r.paint.has_method("_process"):        # (a painted person moves in his own _process)
					r.paint._process(1.0 / 60.0)
				for n in r.bones:
					var a := r.angle_of(n)
					if not rest.has(n):
						rest[n] = a
					elif absf(a - float(rest[n])) > 0.05:
						moving[n] = true
		if BlankRig.PAINT.has(who):                       # step 129: painted: its own part sheet (Verdlin's golem has 8 pieces)
			parts = r.bones.size()
		ok(r.bones.size() == parts and parts >= (8 if who == "verdlin_elder" else 12) and moving.size() >= (4 if who == "verdlin_elder" else 6), "rig %s: %d jointed parts, %d of them turn across 10 poses" % [who, r.bones.size(), moving.size()])
		r.queue_free()
