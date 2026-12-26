class_name V6Lair
extends RefCounted
## TASK_51 part A (CH01_L8_PUZZLES_AND_SURVIVAL, L8-A «رقص نور»): the lair's own things, all from the level's JSON.
## PLACEHOLDER drawings (rule 10) until the art of docs/art_prompts/CH01_L8_ASSETS_NEEDED.md; every movement is joint by joint.


## OB69 a sleeping Antlet (baby). Inside its faint hearing circle a runner wakes it at once and a walker slowly (the drowsy
## ring fills); the spread cloak, standing still, lets it sink back to sleep. Woken = back to the start of this part ("back"),
## nothing is lost (HIDE).
class Antlet extends V6.Base:
	var alert := 0.0
	var wakes := 0
	var awake := 0.0
	var rig: BlankRig
	var _said := false

	func _ready() -> void:
		z_index = 4
		add_to_group("v6_antlet")
		drop_to_floor()
		rig = BlankRig.make("antlet")
		rig.facing = -1.0
		add_child(rig)

	func radius() -> float:
		return float(d.get("r", 220.0))

	func step(delta: float) -> void:
		awake = maxf(0.0, awake - delta)
		rig.pose = "happy" if awake > 0.0 else "down"
		rig.tick(delta * (1.0 if awake > 0.0 else 0.45))          # (it breathes slowly in its sleep: rule 22)
		var a: HeroBody = st().actor()
		if a == null or a.frozen:
			return
		var dist := a.global_position.distance_to(global_position)
		if dist > radius() + 200.0:
			alert = maxf(0.0, alert - delta)
			return
		if not _said:
			_said = true
			level.say_queued(Strings.t("l8a_say_antlet"), 3.4, "l8a_say_antlet")
		if dist > radius() or awake > 0.0:
			alert = maxf(0.0, alert - delta * 0.8)
			return
		var v := absf(a.velocity.x)
		if a.unseen:
			alert = maxf(0.0, alert - delta * 1.4)
		elif v > float(d.get("run", 260.0)) or (not a.is_on_floor() and v > 120.0):
			alert += delta * 4.0
		elif v > 30.0:
			alert += delta * float(d.get("walk_rise", 0.62))
		else:
			alert = maxf(0.0, alert - delta * 0.2)
		if alert >= 1.0:
			wake(a)

	func wake(a: HeroBody) -> void:
		wakes += 1
		alert = 0.0
		awake = 1.6
		Snd.play("guard_alert", -8.0, 1.7)
		var back: Array = d.back
		level.call("fade_blink")
		a.global_position = Vector2(float(back[0]), float(back[1]) - 4.0)
		a.velocity = Vector2.ZERO
		level.say_queued(Strings.t("l8a_say_woke"), 2.6, "l8a_say_woke")

	func _draw() -> void:
		var r := radius()
		var c := Color("f2c46b")
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, r, Color(c.r, c.g, c.b, 0.07))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(c.r, c.g, c.b, 0.22), 6.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if awake > 0.0:
			V6.marker(self, Vector2(0, -110), _t, Color(1.0, 0.45, 0.3))
			return
		for i in 3:                                              # the sleep bubbles over its head
			var k := fmod(_t * 0.4 + i * 0.33, 1.0)
			draw_arc(Vector2(-18 - 26 * k, -78 - 70 * k), 6.0 + 9.0 * k, 0.0, TAU, 14, Color(0.72, 0.86, 0.95, 0.7 * (1.0 - k)), 3.0)
		if alert > 0.01:                                         # how awake it is getting
			draw_arc(Vector2(0, -130), 20.0, -PI / 2, -PI / 2 + TAU * alert, 24, Color("ff9a5a"), 7.0)


## OB70 horn splinters from the cave's ceiling: a shadow 0.8 s where the hero is, then it falls; under it = half a heart.
class Splinter extends V6.Base:
	var t := 0.0
	var at := Vector2.INF
	var falls := 0
	var hits := 0
	var _crash := 0.0
	var _crash_at := Vector2.ZERO

	func _ready() -> void:
		z_index = 7
		add_to_group("v6_splinter")
		t = float(d.get("first", 1.6))

	func step(delta: float) -> void:
		_crash = maxf(0.0, _crash - delta)
		var a: HeroBody = st().actor()
		if a == null or a.global_position.x < float(d.x0) or a.global_position.x > float(d.x1) \
				or a.global_position.y < float(d.y0) or a.global_position.y > float(d.y1) or st().actor_id() != "hero":
			at = Vector2.INF
			return
		t -= delta
		if at == Vector2.INF:
			for s in d.get("safe", []):                 # (the side ledges are too small to step aside on: nothing falls there)
				if a.global_position.distance_to(Vector2(float(s[0]), float(s[1]))) < 170.0:
					return
			if t <= 0.0:
				var y: float = level.floor_below(a.global_position.x, a.global_position.y - 20.0)
				at = Vector2(a.global_position.x, y if y < 1e8 else a.global_position.y)
				t = 0.8
				Snd.play("tele_push", -12.0, 1.4)
			return
		if t <= 0.0:
			falls += 1
			_crash = 0.35
			_crash_at = at
			Snd.play("log_break", -10.0, 1.5)
			if absf(a.global_position.x - at.x) < 60.0 and absf(a.global_position.y - at.y) < 140.0 and level.call("hurt", at.x + 4.0, "splinter", 1):
				hits += 1
			t = float(d.get("every", 3.6))
			at = Vector2.INF

	func _draw() -> void:
		var horn := Color("c9a46a")
		if at != Vector2.INF:
			var p := at - global_position
			var k := 1.0 - clampf(t / 0.8, 0.0, 1.0)
			draw_set_transform(p, 0.0, Vector2(1.0, 0.3))
			draw_circle(Vector2.ZERO, 30.0 + 34.0 * k, Color(0.1, 0.07, 0.05, 0.25 + 0.35 * k))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var tip := p + Vector2(0, -430.0 * (1.0 - k * k))
			draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-13, -64), tip + Vector2(15, -58)]), horn)
		if _crash > 0.0:
			var q := _crash_at - global_position
			for i in 7:
				var an := PI + PI * i / 6.0
				draw_circle(q + Vector2.from_angle(an) * (90.0 * (1.0 - _crash / 0.35) + 8.0), 7.0, Color(horn.r, horn.g, horn.b, _crash * 2.4))


## W8: the two side song stones (2 of 3 seeded places, behind the side horn bridges): standing still by one lights it; both =
## the chain piece W8 (L8-B phase 3). The cue: a faint amber light and the grandfather's line.
class SideStones extends V6.Base:
	var active: Array = []
	var lit: Array = []
	var _hold := 0.0
	var _said := false

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_sidestones")
		var skip := V6.pair_pick("ch01_l8_w8", (d.spots as Array).size(), true)
		for i in (d.spots as Array).size():
			if i != skip:
				active.append(i)

	func spot(i: int) -> Vector2:
		return Vector2(float(d.spots[i][0]), float(d.spots[i][1]))

	func done() -> bool:
		return lit.size() >= active.size()

	func step(delta: float) -> void:
		var a: HeroBody = st().actor()
		if a == null or done():
			return
		var near := -1
		for i in active:
			if not lit.has(i) and a.global_position.distance_to(spot(i)) < float(d.get("r", 80.0)):
				near = i
			if not _said and a.global_position.distance_to(spot(i)) < 460.0:
				_said = true
				level.say_queued(Strings.t("l8a_say_side"), 3.4, "l8a_say_side")
		if near < 0 or st().actor_id() != "hero" or not a.is_on_floor() or absf(a.velocity.x) > 40.0:
			_hold = 0.0
			return
		_hold += delta
		if _hold >= float(d.get("hold", 0.8)):
			_hold = 0.0
			lit.append(near)
			Snd.play("bell_ring", -5.0, 0.8 + 0.2 * lit.size())
			if done():
				Pieces.grant(String(d.get("grant", "W8")))
				st().set_flag(String(d.flag))
				level.call("_banner", Strings.t("piece_got") % Strings.t("piece_" + String(d.get("grant", "W8"))))
				level.say_queued(Strings.t("l8a_say_side_done"), 3.0, "l8a_say_side_done")
			else:
				level.say_queued(Strings.t("l8a_say_side_one"), 2.6, "l8a_say_side_one")

	func _draw() -> void:
		var amber := Color("e09a3c")
		for i in (d.spots as Array).size():
			var p := spot(i) - global_position
			var on := lit.has(i)
			if not active.has(i):                                # the empty place: a broken stump of stone
				draw_colored_polygon(PackedVector2Array([p + Vector2(-26, 0), p + Vector2(-18, -20), p + Vector2(2, -12), p + Vector2(20, -24), p + Vector2(28, 0)]), Color("4a4038"))
				continue
			var glow := 0.6 if on else 0.2 + 0.08 * sin(_t * 2.0 + i)
			draw_texture_rect(BowShot._soft_dot(), Rect2(p + Vector2(-90, -150), Vector2(180, 180)), false, Color(amber.r, amber.g, amber.b, glow))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-30, 0), p + Vector2(-24, -62), p + Vector2(0, -84), p + Vector2(24, -60), p + Vector2(30, 0)]), Color("4a4038"))
			for k in 3:
				draw_arc(p + Vector2(0, -44), 9.0 + 7.0 * k, -PI * 0.8, -PI * 0.2, 10, Color("f2c46b") if on else Color(0.42, 0.34, 0.24), 4.0)


## S4: the lair lights up: the great horns take their glow, the elder cub grows its third evolution in front of the player
## (the reward, free), the Antlet's card comes. Sets "flag" when the show is over.
class Show extends V6.Base:
	var glow := 0.0
	var t := -1.0
	var _grown := false

	func _ready() -> void:
		z_index = 1
		add_to_group("v6_lairshow")
		if st().has(String(d.flag)):
			glow = 1.0

	func step(delta: float) -> void:
		if st().has(String(d.flag)):
			glow = minf(1.0, glow + delta)
			return
		if not st().all_of(d.get("needs", [])):
			return
		if t < 0.0:
			t = 0.0
			Snd.play("boss_free", -6.0, 1.3)
			level.say_queued(Strings.t("l8a_say_horns"), 3.0, "l8a_say_horns")
		t += delta
		glow = clampf(t / 2.5, 0.0, 1.0)
		var c: Node = level.companion
		if not _grown and t > 2.0 and c != null:
			_grown = true
			if String(c.get("kind_id")) != "pilo_elder":
				c.call("become", "pilo_elder", 1)
			c.call("evolve", 3)
			Snd.play("piece_found", -4.0, 0.7)
			level.say_queued(Strings.t("l8a_say_evolved"), 3.0, "l8a_say_evolved")
		if t > float(d.get("secs", 6.0)):
			st().set_flag(String(d.flag))
			level.call("_banner", Strings.t("l8a_card_antlet"))

	func _draw() -> void:
		var horn := Color("6b5a44").lerp(Color("f2c46b"), glow)
		for s in [-1.0, 1.0]:                                    # two great branching horns grown out of the lair's floor
			var base := Vector2(s * float(d.get("half", 420.0)), 0)
			var top := base + Vector2(-s * 60.0, -360.0 + sin(_t * 0.9 + s) * 4.0)
			var mid := base.lerp(top, 0.55) + Vector2(s * 50.0, 0)
			draw_polyline(PackedVector2Array([base, mid, top]), horn.darkened(0.25), 26.0, true)
			draw_polyline(PackedVector2Array([base, mid, top]), horn, 14.0, true)
			for b in [[0.45, 110.0, -130.0], [0.75, -70.0, -120.0], [0.9, 70.0, -70.0]]:
				var from := base.lerp(top, float(b[0])) + Vector2(s * 30.0, 0)
				draw_line(from, from + Vector2(s * float(b[1]), float(b[2])), horn, 11.0, true)
			if glow > 0.0:
				draw_texture_rect(BowShot._soft_dot(), Rect2(top - Vector2(150, 150), Vector2(300, 300)), false, Color(0.95, 0.77, 0.42, 0.4 * glow))


## TASK_51 part B (L8-B S1): the horn note-writer (Q7) writes on the ground where the three notes of the lullaby will lie: a
## small map of the lair (7 x 4) with the three places the arena will use (the same draw, V6.pair_pick). "flag" once read.
class NoteShow extends V6.Base:
	var places: Array = []
	var t := 0.0

	func _ready() -> void:
		z_index = 1
		add_to_group("v6_noteshow")
		drop_to_floor()
		places = Arena.note_places(Arena.load_data(String(d.arena)).lullaby)

	func step(delta: float) -> void:
		if not Pieces.has_all(["Q7"]):
			return
		if t <= 0.0 and not (near_actor(float(d.get("r", 120.0)), 260.0) and st().actor_id() == "hero"):
			return
		if t == 0.0:
			Snd.play("piece_found", -6.0, 1.4)
			level.say_queued(Strings.t("l8b_say_notes"), 3.4, "l8b_say_notes")
		t += delta
		if t >= float(d.get("secs", 2.5)) and not st().has(String(d.flag)):
			st().set_flag(String(d.flag))

	func _draw() -> void:
		var w := 280.0
		var h := 160.0
		var o := Vector2(-w * 0.5, -h - 130.0)
		draw_rect(Rect2(o, Vector2(w, h)), Color(0.18, 0.15, 0.22, 0.85))
		draw_rect(Rect2(o, Vector2(w, h)), Color("c9a46a"), false, 5.0)
		for x in [-w * 0.5 + 24.0, w * 0.5 - 24.0]:                       # it stands on two stakes (nothing floats)
			draw_line(Vector2(x, 4.0), Vector2(x, -130.0), Color("6a4a2c"), 12.0)
		if t <= 0.0:
			draw_circle(o + Vector2(w, h) * 0.5, 12.0, Color(0.6, 0.82, 0.95, 0.4))
			return
		for i in places.size():
			if t < 0.4 * i:
				continue
			var p: Vector2 = o + Vector2((places[i] as Vector2).x / Arena.W * w, (places[i] as Vector2).y / Arena.H * h)
			draw_circle(p, 13.0 + 2.0 * sin(_t * 4.0 + i), Color("f0a13a"))
			draw_line(p + Vector2(11, 0), p + Vector2(11, -34), Color("ffd27a"), 5.0)
			for n in i + 1:
				draw_line(p + Vector2(11, -34 + 9 * n), p + Vector2(26, -26 + 9 * n), Color("ffd27a"), 5.0)


## TASK_51 part B (S4): once the guardian is freed the morning light (#FFE2A8) comes over the cleansed lair, slowly (rule 16)
class Morning extends V6.Base:
	var k := 0.0

	func _ready() -> void:
		z_index = -1
		add_to_group("v6_morning")

	func step(delta: float) -> void:
		if st().all_of(d.get("needs", [])):
			k = move_toward(k, 1.0, delta / float(d.get("secs", 4.0)))

	func _draw() -> void:
		if k <= 0.0:
			return
		var dot := BowShot._soft_dot()
		for i in 7:
			var at := Vector2((i - 3) * 320.0, -560.0 + 50.0 * sin(i * 1.9) + 10.0 * sin(_t * 0.8 + i))
			draw_texture_rect(dot, Rect2(at - Vector2(420, 420), Vector2(840, 840)), false, Color(1.0, 0.886, 0.66, 0.2 * k))
		for i in 24:                                                       # motes rising in it
			var p := Vector2(fmod(i * 197.0, 1500.0) - 750.0, -fmod(_t * 34.0 + i * 71.0, 520.0))
			draw_circle(p, 4.0, Color(0.95, 0.76, 0.42, 0.7 * k))
