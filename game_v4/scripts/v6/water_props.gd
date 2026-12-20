class_name V6Water
extends RefCounted
## TASK_46 (CH01_L3_PUZZLES_AND_SURVIVAL, L3-A «چرخاندن آب»): the water things of level 3, from the level data (props v6_*):
## OB31 wet stone (v6_wet), OB32 pushing fountain (v6_fountain), OB33 flood of the lever room and the three-lever puzzle
## (v6_levers), OB34 the pool whose level rises with a floating log (v6_pool), OB35 rolling boulder (v6_boulder), OB36 the water
## curtain (v6_curtain). Every danger warns first (rule 16/21) and has a way round. PLACEHOLDER flat drawing (rule 10): the art
## list is docs/art_prompts/CH01_L3_ASSETS_NEEDED.md.


## OB31: shiny wet stones: a landing on them slides ~120 px (no harm). The small gutter lever of S1 dries them ("dry": flag).
class Wet extends V6.Base:
	var _was_floor := true
	var _slide := 0.0
	var slides := 0

	func _ready() -> void:
		z_index = 1
		add_to_group("v6_wet")

	func dry() -> bool:
		return d.has("dry") and st().has(String(d.dry))

	func step(delta: float) -> void:
		var a: HeroBody = st().actor()
		if a == null:
			return
		var inside := a.global_position.x > float(d.x0) and a.global_position.x < float(d.x1) and absf(a.global_position.y - float(d.y)) < 40.0
		var now := a.is_on_floor()
		if inside and now and not _was_floor and not dry():
			_slide = 0.24
			slides += 1
			Snd.play("splash_small", -8.0, 1.2)
		_was_floor = now
		if _slide > 0.0:
			_slide -= delta
			a.velocity.x = (a.facing if absf(a.velocity.x) < 40.0 else signf(a.velocity.x)) * 520.0

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		var shine := 0.0 if dry() else 0.35 + 0.15 * sin(_t * 3.0)
		var rk: Texture2D = L1.tex("stone_b")
		var x := 30.0
		var i := 0
		while x < w - 20.0:
			Props.draw_at(self, rk, Vector2(x, 10), 70.0 + (i % 3) * 12.0, i % 2 == 1, Color(0.8, 0.88, 0.9) if not dry() else Color(1, 1, 1))
			if shine > 0.0:
				draw_line(Vector2(x - 16, -38 - (i % 3) * 8.0), Vector2(x + 10, -44 - (i % 3) * 8.0), Color(0.75, 0.9, 0.95, shine), 4.0)
				draw_circle(Vector2(x + 14, -20 + fmod(_t * 60.0 + i * 17.0, 30.0)), 3.0, Color(0.55, 0.78, 0.85, shine))
			x += 90.0
			i += 1


## OB32: a jet from a crack in the wall: drips 0.8 s, then 2 s on, 2 s off. On, it throws the climber back (and down a floor,
## half a heart). Tamrel's plank ("block": flag) covers it for good.
class Fountain extends V6.Base:
	var pushes := 0
	var _hit_cool := 0.0

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_fountain")

	func phase() -> float:
		return fmod(_t + float(d.get("offset", 0.0)), float(d.get("on", 2.0)) + float(d.get("off", 2.0)))

	func is_on() -> bool:
		return not blocked() and phase() < float(d.get("on", 2.0))

	func warning() -> bool:
		return not blocked() and phase() > float(d.get("on", 2.0)) + float(d.get("off", 2.0)) - 0.8

	func blocked() -> bool:
		return d.has("block") and st().has(String(d.block))

	func step(delta: float) -> void:
		_hit_cool = maxf(0.0, _hit_cool - delta)
		if not is_on() or _hit_cool > 0.0:
			return
		var a: HeroBody = st().actor()
		if a != null and absf(a.global_position.x - global_position.x) < 46.0 and a.global_position.y < global_position.y + 10.0 and a.global_position.y > global_position.y - float(d.get("h", 320.0)):
			_hit_cool = 1.2
			pushes += 1
			a.velocity = Vector2(-float(d.get("dir", 1.0)) * 640.0, -420.0)
			Snd.play("splash_exit", -4.0, 0.8)
			if st().actor_id() == "hero":
				level.call("hurt", global_position.x + float(d.get("dir", 1.0)) * 30.0, "fountain", 1)

	func _draw() -> void:
		var h := float(d.get("h", 320.0))
		draw_rect(Rect2(-22, -10, 44, 14), Color("2c3638"))
		if blocked():
			return
		if is_on():
			var k := minf(1.0, phase() * 4.0)
			for i in 10:
				var y := -h * k * (i / 10.0)
				draw_circle(Vector2(sin(_t * 20.0 + i) * 6.0, y), 22.0 - i, Color(0.25, 0.65, 0.72, 0.75))
			for i in 6:                                   # mist at the top
				draw_circle(Vector2((i - 3) * 16.0, -h * k + sin(_t * 5.0 + i) * 8.0), 20.0, Color(0.79, 0.85, 0.84, 0.35))
		elif warning():
			for i in 3:                                   # the warning: it drips and bubbles before it bursts
				draw_circle(Vector2((i - 1) * 12.0, -14.0 - fmod(_t * 80.0 + i * 11.0, 40.0)), 5.0, Color(0.25, 0.65, 0.72, 0.8))


## OB34: a pool whose level rises when "flag" is set (the sluice G1). A floating log rides on it (a one-way platform). The hero
## floats up in it (placeholder water, no dive: the real pond with breath is l1_water).
class Pool extends V6.Base:
	var level_y := 0.0                ## the water line now (world y)
	var log_body: StaticBody2D
	var risen := false
	var log_now := 0.0                ## TASK_46 part B: the log boat's x now ("ferry": it carries him over the canal)
	var surged := 0
	var on_board := false             ## the boat goes over only with him on it (and comes back for him when he is on the near bank)

	func _ready() -> void:
		z_index = 6
		add_to_group("v6_pool")
		level_y = float(d.low)
		log_body = Props.one_way_body(self, Vector2(float(d.log_x) - float(d.x0) - float(d.get("log_w", 150.0)) * 0.5, 0), Vector2(float(d.log_x) - float(d.x0) + float(d.get("log_w", 150.0)) * 0.5, 0), 22.0)
		log_body.set_meta("surface", "wood")
		log_body.position.y = level_y - global_position.y - 16.0
		log_now = float(d.log_x)

	## the current gates of B ("surge_by": the levers node's group): a wrong gate sends a surge that pushes the boat back
	func surging() -> bool:
		if not d.has("surge_by"):
			return false
		for lv in get_tree().get_nodes_in_group("v6_levers"):
			return float(lv.reset_t) > 0.0 and not bool(lv.solved)
		return false

	func top() -> float:
		if surging():
			return (float(d.low) + float(d.high)) * 0.5
		if d.has("drain") and st().has(String(d.drain)):     # Q141: the water turned away (levers): the pool runs dry, the stones show
			return float(d.low)
		return float(d.high) if st().has(String(d.flag)) else float(d.low)

	func step(delta: float) -> void:
		var was := level_y
		level_y = move_toward(level_y, top(), delta * float(d.get("speed", 90.0)))
		if level_y != was and not risen and level_y == float(d.high):
			risen = true
		log_body.position.y = level_y - global_position.y - 16.0
		if d.has("ferry"):                                     # the boat: carried by the current (east when solved, back west in a surge)
			var to := float(d.log_x)
			var ac: HeroBody = st().actor()
			var aboard: bool = ac != null and ac.is_on_floor() and absf(ac.global_position.x - log_now) < float(d.get("log_w", 150.0)) * 0.5 + 10.0 \
					and absf(ac.global_position.y - (level_y - 16.0)) < 30.0
			if aboard or (ac != null and ac.global_position.x > float(d.ferry) + 60.0):
				on_board = true                                # (it waits at the near bank for him; it brings him over, then stays there)
			elif ac != null and ac.global_position.x < float(d.log_x) - 80.0:
				on_board = false
			if risen and st().has(String(d.flag)) and not surging() and on_board:
				to = float(d.ferry)
			var was_x := log_now
			log_now = move_toward(log_now, to, delta * float(d.get("ferry_speed", 130.0)))
			log_body.position.x = log_now - float(d.log_x)
			log_body.constant_linear_velocity = Vector2((log_now - was_x) / maxf(delta, 0.001), 0.0)
		var a: HeroBody = st().actor()
		if a != null and a.global_position.x > float(d.x0) and a.global_position.x < float(d.x1) and a.global_position.y > level_y + 30.0 \
				and a.global_position.y < float(d.get("bed", d.low)) + 5.0:          # (Q141: below the bed - the river stones down to the tunnel - is no pool)
			a.velocity.y = minf(a.velocity.y, -320.0)          # it floats him up to the surface
			a.velocity.x *= 0.92
			if surging():
				a.velocity.x = minf(a.velocity.x, -180.0)          # OB40: the surge pushes him back (no harm)
		if a != null and a.global_position.x > float(d.x0) and a.global_position.x < float(d.x1) and absf(a.global_position.y - level_y - 15.0) < 35.0:
			a._coyote = 0.1                                    # treading water at the surface: he can kick up out of it (onto the log)

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		var y := level_y - global_position.y
		var bed := float(d.get("bed", d.low)) - global_position.y + 20.0
		draw_rect(Rect2(0, y, w, maxf(4.0, bed - y)), Color(0.25, 0.65, 0.71, 0.62))
		for i in int(w / 60.0):
			draw_line(Vector2(i * 60.0 + fmod(_t * 30.0, 60.0), y + 3.0), Vector2(i * 60.0 + 26.0 + fmod(_t * 30.0, 60.0), y + 3.0), Color(0.6, 0.85, 0.88, 0.6), 3.0)
		var lx := log_now - float(d.x0)
		var lw := float(d.get("log_w", 150.0))
		var bob := sin(_t * 2.2) * 2.0
		draw_rect(Rect2(lx - lw * 0.5, y - 18.0 + bob, lw, 26), Color("7a5130"))
		draw_rect(Rect2(lx - lw * 0.5, y - 18.0 + bob, lw, 7), Color("a9794a"))
		draw_circle(Vector2(lx - lw * 0.5, y - 5.0 + bob), 13.0, Color("8a5f34"))
		draw_circle(Vector2(lx + lw * 0.5, y - 5.0 + bob), 13.0, Color("8a5f34"))


## The three levers of S3 (CH01_L3 §معما): lever flags "flags" must be set in the order the fish on the wall show. The order is
## seeded and SHARED with part B ("pair": V6.pair_pick). A wrong lever: a roar and the floor floods for 3 s (OB33: half a heart
## for whoever stays on the floor, the ledges are safe), and after 4 s every lever springs back. Clues: the mural, the elder cub
## sniffs at the next right lever, the grandfather's line, the lamp after 120 s (the HUD).
class Levers extends V6.Base:
	const ORDERS := [[1, 0, 2], [2, 1, 0], [0, 2, 1]]   ## (الف) L2←L1←L3, (ب) L3←L2←L1, (ج) L1←L3←L2 as lever indexes
	var order: Array = []
	var pulled: Array = []            ## lever indexes in the order they were pulled
	var flood := 0.0                  ## > 0: the flood is coming (3 s warning) / up
	var reset_t := 0.0
	var floods := 0
	var solved := false
	var _hurt_done := false
	var wedge_used := false           ## Q143: the grandfather's wedge in the flood hatch holds the water back once

	func _ready() -> void:
		z_index = 1
		add_to_group("v6_levers")
		var pick := V6.pair_pick(String(d.get("pair", "ch01_l3_order")), ORDERS.size(), String(level.get("level_id")).ends_with("_a"))
		order = ORDERS[pick]
		st().flag_set.connect(_on_flag)

	func seed_letter() -> int:
		return ORDERS.find(order)

	func next_index() -> int:
		return int(order[pulled.size()]) if pulled.size() < order.size() else -1

	func lever_task(i: int) -> Node:
		for n in get_tree().get_nodes_in_group("v6_task"):
			if String(n.d.flag) == String(d.flags[i]):
				return n
		return null

	func _on_flag(flag: String) -> void:
		var i: int = (d.flags as Array).find(flag)
		if i < 0 or solved or reset_t > 0.0:
			return
		pulled.append(i)
		if i != int(order[pulled.size() - 1]):            # wrong: the water comes
			floods += 1
			if String(d.get("mode", "flood")) == "current":    # TASK_46 part B (OB40): a surge in the canal pushes the boat back, no harm
				flood = 0.0
				reset_t = 3.0
				_hurt_done = true
				Snd.play("water_flow_loop", -6.0, 1.4)
				level.say_queued(Strings.t("l3b_say_surge"), 3.0, "l3b_say_surge")
				return
			if d.has("wedge") and st().has(String(d.wedge)) and not wedge_used:   # Q143: the wedged hatch: this once no flood, the levers spring back
				wedge_used = true
				flood = 0.0
				reset_t = 3.0
				_hurt_done = true
				Snd.play("wedge_hammer", -4.0, 0.8)
				level.say_queued(Strings.t("l3a_say_wedge_held"), 3.0, "l3a_say_wedge_held")
				return
			flood = 3.0
			reset_t = 4.0
			_hurt_done = false
			Snd.play("collapse", -4.0, 0.6)
			level.say_queued(Strings.t("l3a_say_flood"), 3.0, "l3a_say_flood")
			return
		Snd.play("lever_pull", -4.0, 0.9 + 0.1 * pulled.size())
		if pulled.size() == order.size():
			solved = true
			st().set_flag(String(d.set))

	func step(delta: float) -> void:
		if flood > 0.0:
			flood -= delta
			if flood <= 0.0 and not _hurt_done:
				_hurt_done = true
				var a: HeroBody = st().actor()       # whoever is still on the cave floor is caught by it (the ledges are safe)
				if a != null and a.global_position.x > float(d.x0) and a.global_position.x < float(d.x1) and a.global_position.y > float(d.floor) - 30.0 and st().actor_id() == "hero":
					level.call("hurt", a.global_position.x - 40.0, "flood", 1)
		if reset_t > 0.0:
			reset_t -= delta
			if reset_t <= 0.0:                        # every lever springs back
				pulled.clear()
				for i in (d.flags as Array).size():
					var t := lever_task(i)
					if t != null and t.done:
						t.call("reset")
				Snd.play("gate", -6.0, 0.7)

	func _draw() -> void:
		# the mural: three groups of fish swimming from right to left, each group the sign of a lever (1, 2, 3 fish)
		var m := Vector2(float(d.mural[0]), float(d.mural[1])) - global_position
		var lit := not d.has("mural_needs") or st().has(String(d.mural_needs))   # (B: faint in the dark cave until Pilo's spark)
		if d.has("mural_needs"):                              # (B: the marks are cut in an uneven slab of the cave wall, not a hung board)
			var slab := PackedVector2Array()
			for q in 14:
				var ang := TAU * q / 14.0
				slab.append(m + Vector2(cos(ang) * (205.0 + sin(q * 2.7) * 14.0), -10.0 + sin(ang) * (78.0 + cos(q * 1.9) * 9.0)))
			draw_colored_polygon(slab, Color(0.2, 0.25, 0.25, 0.55) if not lit else Color(0.24, 0.31, 0.3, 0.8))
			if not lit:
				for k0 in 3:
					draw_circle(m + Vector2(120 - k0 * 120, -10), 10.0, Color(0.5, 0.45, 0.3, 0.18))
		elif not lit:
			draw_rect(Rect2(m + Vector2(-190, -70), Vector2(380, 120)), Color("1c2a2e"))
		else:
			draw_rect(Rect2(m + Vector2(-190, -70), Vector2(380, 120)), Color("27393d"))
			draw_rect(Rect2(m + Vector2(-190, -70), Vector2(380, 120)), Color("4e5b5e"), false, 4.0)
		for k in (3 if lit else 0):
			var c := m + Vector2(120 - k * 120, -10)
			var n := int(order[k]) + 1
			for f in n:
				var at := c + Vector2(-12 + f * 14, -18 + f * 18 - (n - 1) * 9)
				draw_colored_polygon(PackedVector2Array([at + Vector2(-14, 0), at + Vector2(6, -8), at + Vector2(14, 0), at + Vector2(6, 8)]), Color("c9932e"))
				draw_colored_polygon(PackedVector2Array([at + Vector2(14, 0), at + Vector2(22, -7), at + Vector2(22, 7)]), Color("c9932e"))
			if k < 2:
				draw_line(c + Vector2(-34, 30), c + Vector2(-84, 30), Color("8fc6c9", 0.7), 3.0)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-90, 30), c + Vector2(-80, 24), c + Vector2(-80, 36)]), Color("8fc6c9", 0.7))
		# the sign over each lever: its number of fish (so the mural can be read)
		for i in (d.flags as Array).size():
			var t := lever_task(i)
			if t == null:
				continue
			var at2: Vector2 = t.global_position - global_position + Vector2(-50, -60)
			for f in i + 1:
				draw_circle(at2 + Vector2(0, -f * 16), 6.0, Color("c9932e"))
			# the elder cub sniffs at the next right lever (a clue): small puffs over it
			var c2: Node2D = level.companion
			if i == next_index() and c2 != null and c2.global_position.distance_to(t.global_position) < 360.0 and reset_t <= 0.0 and not d.has("mural_needs"):
				for p in 3:
					draw_circle(at2 + Vector2(50 + p * 12, -150 - fmod(_t * 40.0 + p * 20.0, 60.0)), 6.0, Color(0.95, 0.82, 0.48, 0.7))
		# OB33: the flood rises over the floor (the roar is the warning)
		if flood > -1.0 and reset_t > 0.0 and String(d.get("mode", "flood")) != "current":
			var up := clampf((3.0 - flood) / 3.0, 0.0, 1.0) * 70.0
			var y := float(d.floor) - global_position.y
			draw_rect(Rect2(float(d.x0) - global_position.x, y - up, float(d.x1) - float(d.x0), up + 30.0), Color(0.25, 0.6, 0.68, 0.7))


## OB35: a stone rolls down from the top of the falls every ~8 s inside x0..x1: 1 s of rumble and falling grit where it will
## land (over the climber), then it falls; half a heart unless he is under an overhang ("shelters": [[x0, x1], ...]).
class Boulder extends V6.Base:
	var t := 0.0
	var target := 0.0
	var falling := -1.0
	var falls := 0
	var hits := 0
	var _rng := RandomNumberGenerator.new()

	func _ready() -> void:
		z_index = 8
		add_to_group("v6_boulder")
		_rng.seed = hash(Dev.env("KEY_SEED") + "boulder" + str(d.x0))
		t = 3.0 + _rng.randf() * 3.0

	func sheltered(x: float) -> bool:
		for s in d.get("shelters", []):
			if x > float(s[0]) and x < float(s[1]):
				return true
		return false

	func step(delta: float) -> void:
		var a: HeroBody = st().actor()
		if a == null:
			return
		if falling >= 0.0:
			falling += delta
			if falling >= 1.0 + 0.45:
				falling = -1.0
				falls += 1
				Snd.play("collapse", -6.0, 1.3)
				if absf(a.global_position.x - target) < 70.0 and not sheltered(a.global_position.x) and a.global_position.y > float(d.y) - 600.0:
					hits += 1
					level.call("hurt", target, "boulder", 1)
			return
		var inside := a.global_position.x > float(d.x0) and a.global_position.x < float(d.x1)
		if not inside:
			return
		t -= delta
		if t <= 0.0:
			t = float(d.get("every", 8.0)) + _rng.randf_range(-1.0, 1.0)
			target = a.global_position.x
			falling = 0.0
			Snd.play("rock_roll", -8.0)

	func _draw() -> void:
		if falling < 0.0:
			return
		var fx := target - global_position.x
		var floor_y: float = level.floor_below(target, global_position.y - 700.0) - global_position.y
		if falling < 1.0:                                  # the warning: grit falls where it will land
			for i in 6:
				draw_circle(Vector2(fx + sin(i * 2.1) * 30.0, floor_y - 500.0 + fmod(_t * 500.0 + i * 70.0, 500.0)), 4.0, Color(0.6, 0.52, 0.4, 0.8))
			draw_arc(Vector2(fx, floor_y), 60.0, PI, TAU, 16, Color("c0392b", 0.7), 4.0)
		else:
			var k := (falling - 1.0) / 0.45
			Props.draw_at(self, L1.tex("stone_b"), Vector2(fx, floor_y - 600.0 * (1.0 - k)), 70.0)


## OB36: the water curtain before S5: thick 2.5 s, thin 1.5 s (it thins visibly). Walking into it while thick throws him back
## (half a heart); while thin he goes through.
class Curtain extends V6.Base:
	var pushes := 0
	var _cool := 0.0

	func _ready() -> void:
		z_index = 9
		add_to_group("v6_curtain")

	func phase() -> float:
		return fmod(_t, float(d.get("thick", 2.5)) + float(d.get("thin", 1.5)))

	func thin() -> bool:
		return phase() >= float(d.get("thick", 2.5))

	func step(delta: float) -> void:
		_cool = maxf(0.0, _cool - delta)
		var a: HeroBody = st().actor()
		if a == null or thin() or _cool > 0.0:
			return
		if absf(a.global_position.x - global_position.x) < 36.0 and a.global_position.y > global_position.y - float(d.get("h", 600.0)) and a.global_position.y < global_position.y + 40.0:
			_cool = 1.2
			pushes += 1
			a.global_position.x = global_position.x - 60.0
			level.call("hurt", global_position.x + 40.0, "curtain", 1)

	func _draw() -> void:
		var h := float(d.get("h", 600.0))
		var w := 26.0 if thin() else 64.0
		var al := 0.32 if thin() else 0.8
		draw_rect(Rect2(-w * 0.5, -h, w, h), Color(0.25, 0.65, 0.71, al))
		for i in 8:
			var x := -w * 0.5 + fmod(i * 13.0 + _t * 20.0, w)
			draw_line(Vector2(x, -h), Vector2(x, 0), Color(0.6, 0.85, 0.88, al * 0.6), 2.0)
		for i in 5:                                        # foam where it hits the ground
			draw_circle(Vector2((i - 2) * 16.0, -6.0 + sin(_t * 6.0 + i) * 4.0), 14.0, Color(0.79, 0.85, 0.84, 0.5))
