class_name V6Crown
extends RefCounted
## TASK_48 part B (L5-B «تاج درخت»): the crown's own things. PLACEHOLDER drawing (rule 10): CH01_L5_ASSETS_NEEDED.md.
##   Branch  S2 the bridge branch: whole only with its piece (W5); without it a shadow (the v6_trace beside it offers the way back)
##   Bend    OB55 the thin branch: the fallen fruit ("needs") bends it within reach; "delay" s after he stands on it, it flings him up
##   Hold    S4 Pilo form 2 told «بمان» on the knot holds the root platform "secs" s; then it lets go («بیا», and again)
##   Gears   S3 the leaf man's puzzle: the water went spring -> wheel -> sapling; the three gears in that order (seeded places).
##           Way 1: Dravo forged the broken gear ("forged"): Arsam sets them from the floor stands. Way 2: Pilo form 2 told
##           «بمان» on the axle plate, then three arrows on the tabs inside "window" s. A wrong one locks them "lock" s.

const WOOD := Color("6e4b2f")


class Branch extends V6.Base:
	var body: StaticBody2D

	func _ready() -> void:
		z_index = 2
		add_to_group("v6_branch")
		if whole():
			body = Props.one_way_body(self, Vector2.ZERO, Vector2(float(d.x1) - float(d.x0), 0.0), 26.0)
			body.set_meta("surface", "wood")

	func whole() -> bool:
		return Pieces.has_all(d.get("pieces", []))

	func step(_delta: float) -> void:
		if body == null and whole():                     # (taken at the trace window: the branch is there now)
			_ready()

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		var a := 1.0 if body != null else 0.25
		draw_rect(Rect2(-20, 0, w + 40, 30), Color(V6Crown.WOOD, a))
		draw_rect(Rect2(-20, 0, w + 40, 7), Color("8a6440", a))
		for i in int(w / 90.0):
			var x := 40.0 + i * 90.0
			draw_line(Vector2(x, 26), Vector2(x + 26, 58), Color(V6Crown.WOOD, a), 6.0)
			draw_circle(Vector2(x + 30, 66), 16.0, Color(0.55, 0.75, 0.35, a))


class Bend extends V6.Base:
	var body: StaticBody2D
	var col: CollisionShape2D
	var bent := false
	var load_t := 0.0
	var flings := 0
	var _k := 0.0

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_bend")
		body = Props.one_way_body(self, Vector2.ZERO, Vector2(float(d.x1) - float(d.x0), 0.0), 18.0)
		body.set_meta("surface", "wood")
		col = body.get_child(0)
		bent = st().all_of(d.get("needs", []))
		col.set_deferred("disabled", not bent)

	func step(delta: float) -> void:
		if not bent and st().all_of(d.get("needs", [])):
			bent = true
			col.set_deferred("disabled", false)
			Snd.play("log_creak", -4.0)
		_k = move_toward(_k, 1.0 if bent else 0.0, delta * 2.0)
		var a: HeroBody = st().actor()
		var on := bent and a != null and a.is_on_floor() and a.global_position.x > global_position.x - 10.0 \
			and a.global_position.x < global_position.x + float(d.x1) - float(d.x0) + 10.0 and absf(a.global_position.y - global_position.y) < 24.0
		if not on:
			load_t = 0.0
			return
		load_t += delta
		if load_t >= float(d.get("delay", 2.0)):
			load_t = 0.0
			flings += 1
			a.bounce(float(d.get("power", 1500.0)))
			Snd.play("log_creak", -2.0, 1.5)

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		var up := (1.0 - _k) * float(d.get("rise", 220.0))          # before the fruit falls it sits high, out of reach
		var sag := 22.0 * load_t / float(d.get("delay", 2.0))
		var pts := PackedVector2Array()
		for i in 9:
			var u := i / 8.0
			pts.append(Vector2(u * w, -up * u + sag * u * u + 8.0))
		draw_polyline(pts, V6Crown.WOOD, 16.0)
		draw_polyline(pts, Color("8a6440"), 5.0)
		if load_t > 0.0:                                            # the telegraph: it creaks and trembles before it flings
			draw_arc(Vector2(w * 0.5, -10), 20.0, -PI / 2, -PI / 2 + TAU * load_t / float(d.get("delay", 2.0)), 24, Color("ffd27a"), 5.0)


class Hold extends V6.Base:
	var body: StaticBody2D
	var col: CollisionShape2D
	var held_t := 0.0
	var holds := 0
	var tired := false

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_hold")
		add_to_group("v6_power")
		body = Props.one_way_body(self, Vector2.ZERO, Vector2(float(d.x1) - float(d.x0), 0.0), 20.0)
		body.set_meta("surface", "wood")
		col = body.get_child(0)
		col.set_deferred("disabled", true)

	## step 130: Pilo is called to the knot, ties the branch down and goes; the platform stays
	func call_open(_key: String) -> bool:
		return not st().has("hold_tied")

	func power_by(who: String, body: HeroBody) -> bool:
		if who != "pilo" or st().has("hold_tied") or absf(body.global_position.x - float(d.knot[0])) > 90.0 or absf(body.global_position.y - float(d.knot[1])) > 110.0:
			return false
		st().set_flag("hold_tied")
		return true

	func on_knot() -> bool:
		if st().party is PartyCall:
			return st().has("hold_tied")
		var c: Companion = level.companion
		return c != null and c.order_stay and c.current_form() >= 2 and absf(c.global_position.x - float(d.knot[0])) < 60.0 \
			and absf(c.global_position.y - float(d.knot[1])) < 90.0

	func step(delta: float) -> void:
		var on := on_knot()
		if not on:
			tired = false
		if held_t > 0.0:
			held_t -= 0.0 if st().party is PartyCall else delta
			if held_t <= 0.0:
				tired = on                                   # it let go: «بیا», then «بمان» again
				col.set_deferred("disabled", true)
				Snd.play("log_creak", -6.0, 0.8)
		elif on and not tired:
			held_t = float(d.get("secs", 3.0))
			holds += 1
			col.set_deferred("disabled", false)
			Snd.play("lever_pull", -6.0)

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		var k := Vector2(float(d.knot[0]), float(d.knot[1])) - global_position
		draw_circle(k + Vector2(0, -8), 20.0, Color("5a5a52"))
		draw_arc(k + Vector2(0, -8), 26.0, 0.0, TAU, 24, Color("c9932e"), 3.0)
		draw_line(k + Vector2(0, -20), Vector2(w * 0.5, 14), Color("8a6440", 0.7), 6.0)
		var a := 1.0 if held_t > 0.0 else 0.22
		draw_rect(Rect2(0, 0, w, 20), Color(0.31, 0.48, 0.23, a))
		draw_rect(Rect2(0, 0, w, 20), Color(0.31, 0.48, 0.23, 0.6), false, 2.0)
		if held_t > 0.0:
			draw_rect(Rect2(0, -12, w * held_t / float(d.get("secs", 3.0)), 6), Color("ffd27a"))
		elif on_knot() == false:
			V6.marker(self, k + Vector2(0, -90), _t)

	func labels() -> Array:
		if held_t > 0.0 or level == null or not near_actor(520.0, 400.0):
			return []
		return [[Vector2(float(d.knot[0]), float(d.knot[1])) - global_position + Vector2(0, -130), Strings.t("l5b_tag_hold"), 22, Color("fff6dc")]]


## the order: the water went from the spring, over the wheel, to the sapling
const ORDER := ["spring", "wheel", "sapling"]


class Gears extends V6.Base:
	var placed := 0                 ## how many are in, in order
	var lock_t := 0.0
	var wrongs := 0
	var done := false
	var by := {"stand": 0, "arrow": 0}
	var window_t := 0.0
	var _dwell := 0.0
	var _left := -1

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_gears")
		add_to_group("v6_power")
		for i in 3:
			var k := GearTab.new()
			k.owner_gears = self
			k.i = i
			add_child(k)
			k.position = tab_at(i) - global_position

	## which gear (0 spring, 1 wheel, 2 sapling) sits in place i: the pair's seed (all six orders)
	func gear_at(i: int) -> int:
		var perms := [[0, 1, 2], [1, 2, 0], [2, 0, 1], [0, 2, 1], [2, 1, 0], [1, 0, 2]]
		return int(perms[V6.pair_pick("ch01_l5_b_gears", 6, false)][i])

	## the place that holds gear g
	func place_of(g: int) -> int:
		for i in 3:
			if gear_at(i) == g:
				return i
		return 0

	func stand_at(i: int) -> Vector2:
		return Vector2(float(d.stands[i]), float(d.y))

	func tab_at(i: int) -> Vector2:
		return Vector2(float(d.stands[i]), float(d.y) - float(d.get("tab_h", 250.0)))

	func forged() -> bool:
		return st().has(String(d.forged))

	## Pilo form 2 holds the axle (way 2)
	func axle_held() -> bool:
		if st().party is PartyCall:
			return st().has("axle_held")

		var c: Companion = level.companion
		return c != null and c.visible and c.order_stay and c.current_form() >= 2 and absf(c.global_position.x - float(d.axle)) < 60.0

	## step 130: Pilo is called to the axle and wedges it for good
	func call_open(_key: String) -> bool:
		return not done and awake() and not st().has("axle_held")

	func power_by(who: String, body: HeroBody) -> bool:
		if who != "pilo" or not call_open("") or absf(body.global_position.x - float(d.axle)) > 80.0 or absf(body.global_position.y - float(d.y)) > 140.0:
			return false
		st().set_flag("axle_held")
		Snd.play("lever_pull", -4.0, 0.8)
		return true

	func awake() -> bool:
		return st().all_of(d.get("needs", []))

	func _set_gear(i: int, how: String) -> void:
		if done or lock_t > 0.0 or i < 0 or not awake():
			return
		var g := gear_at(i)
		if g < placed:
			return                                      # already in
		if g != placed:
			wrongs += 1
			placed = 0
			window_t = 0.0
			lock_t = float(d.get("lock", 3.0))
			Snd.play("wood_work", -4.0, 0.5)
			level.say_queued(Strings.t("l5b_say_gear_wrong"), 2.6, "l5b_say_gear_wrong")
			return
		placed += 1
		by[how] += 1
		Snd.play("wood_work", -4.0, [1.0, 1.2, 1.4][placed - 1])
		if placed >= 3:
			done = true
			window_t = 0.0
			Snd.play("gate", -2.0, 1.2)
			st().set_flag(String(d.get("set", "gears_ok")))
			level.say_queued(Strings.t("l5b_say_gears_done"), 3.2, "l5b_say_gears_done")

	func tab_hit(i: int) -> void:
		if done or lock_t > 0.0 or not awake():
			return
		if forged():                                    # the forged gear locks them: they are set from the stands
			return
		if not axle_held():
			level.say_queued(Strings.t("l5b_say_axle"), 2.6, "l5b_say_axle")
			return
		if window_t <= 0.0:
			window_t = float(d.get("window", 8.0))
		_set_gear(i, "arrow")

	func step(delta: float) -> void:
		lock_t = maxf(0.0, lock_t - delta)
		if done:
			return
		if window_t > 0.0:
			window_t -= delta
			if window_t <= 0.0 and not forged():         # too slow: the gears spin back (no lock)
				placed = 0
				level.say_queued(Strings.t("l5b_say_gear_slow"), 2.4, "l5b_say_gear_slow")
		if not forged():
			var h: HeroBody = level.hero                     # way 2 needs arrows: handed over at the axle (rule 20)
			if awake() and axle_held() and h.ranged and h.ammo < 1.0 and near_actor(600.0, 400.0):
				h.ammo = 3.0
				level.say_queued(Strings.t("v6_arrows_given"), 2.6, "v6_arrows_given")
			return
		var a: HeroBody = st().actor()
		var at := -1
		if a != null and st().actor_id() == "hero" and a.is_on_floor() and absf(a.velocity.x) < 40.0:
			for i in 3:
				if absf(a.global_position.x - stand_at(i).x) < 50.0 and absf(a.global_position.y - stand_at(i).y) < 30.0:
					at = i
		if at != _left:
			_left = at
			_dwell = 0.0
		if at >= 0 and gear_at(at) >= placed and lock_t <= 0.0:
			_dwell += delta
			if _dwell >= float(d.get("hold", 0.9)):
				_dwell = -1.0                            # (step off and on again for another try)
				_set_gear(at, "stand")

	func _draw() -> void:
		var o := global_position
		var y := float(d.y)
		# the three carved boards the leaf man shows: the water's way, in order (rule 16: the clue is in view)
		var bx := Vector2(float(d.boards[0]), float(d.boards[1])) - o
		for k in 3:
			var c := bx + Vector2(k * 110.0, 0)
			draw_rect(Rect2(c - Vector2(46, 46), Vector2(92, 92)), Color("8a6440"))
			_icon(c, k, 1.0)
			if k < 2:
				draw_colored_polygon(PackedVector2Array([c + Vector2(50, -8), c + Vector2(62, 0), c + Vector2(50, 8)]), Color("3fa7b5"))
		for i in 3:
			var g := gear_at(i)
			var t := tab_at(i) - o
			var spin := _t * 1.4 if done or g < placed else 0.0
			var col := Color("ffd27a") if done or g < placed else Color("9a8a6a")
			if lock_t > 0.0:
				col = Color("7a3a2a")
			draw_line(t, Vector2(t.x, y - o.y), Color("4a3524"), 8.0)                    # its shaft stands on the floor (rule 17)
			for j in 8:
				draw_line(t, t + Vector2.from_angle(spin + j * PI / 4.0) * 44.0, col, 9.0)
			draw_circle(t, 34.0, col)
			_icon(t, g, 0.7)
			var s := stand_at(i) - o
			draw_rect(Rect2(s + Vector2(-42, -10), Vector2(84, 10)), Color("c9932e") if forged() else Color("5a4e3a"))
			if forged() and not done and g >= placed:
				draw_arc(s + Vector2(0, -40), 16.0, -PI / 2, -PI / 2 + TAU * clampf(_dwell / float(d.get("hold", 0.9)), 0.0, 1.0), 20, Color("fff6dc"), 5.0)
		var ax := Vector2(float(d.axle), y) - o                                          # the axle plate (way 2)
		draw_rect(Rect2(ax + Vector2(-44, -12), Vector2(88, 12)), Color("5a5a52"))
		draw_arc(ax + Vector2(0, -30), 14.0, 0.0, TAU, 20, Color("c9932e"), 4.0)
		if window_t > 0.0:
			draw_rect(Rect2(tab_at(0) - o + Vector2(-44, -80), Vector2(360.0 * window_t / float(d.get("window", 8.0)), 8)), Color("ffd27a"))

	func _icon(c: Vector2, g: int, k: float) -> void:
		var ink := Color("2a1d12")
		match g:
			0:                                       # the spring: a drop
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -26) * k, c + Vector2(14, 4) * k, c + Vector2(-14, 4) * k]), Color("3fa7b5"))
				draw_circle(c + Vector2(0, 8) * k, 14.0 * k, Color("3fa7b5"))
			1:                                       # the water wheel
				draw_arc(c, 24.0 * k, 0.0, TAU, 20, ink, 5.0 * k)
				for i in 4:
					draw_line(c, c + Vector2.from_angle(i * PI / 2.0) * 24.0 * k, ink, 4.0 * k)
			_:                                       # the sapling
				draw_line(c + Vector2(0, 26) * k, c + Vector2(0, -8) * k, ink, 6.0 * k)
				draw_circle(c + Vector2(-10, -12) * k, 12.0 * k, Color("5f8f3a"))
				draw_circle(c + Vector2(10, -18) * k, 12.0 * k, Color("8dbf5a"))

	## (Q150) the chamber holds several jobs: each of the gears' lines shows only where it is used, and nothing before the leaf man wakes
	func labels() -> Array:
		if done or level == null or not near_actor(700.0, 400.0):
			return []
		for n in d.get("needs", []):
			if not st().has(String(n)):
				return []
		var y := float(d.y) - global_position.y
		var out: Array = []
		var a: HeroBody = st().actor()
		if a == null:
			return out
		var ax := absf(a.global_position.x - float(d.axle))
		if ax < 150.0 and not forged():
			out.append([Vector2(float(d.axle) - global_position.x, y - 120.0), Strings.t("l5b_tag_axle"), 22, Color("ffd27a")])
		elif near_actor(260.0, 200.0):
			out.append([Vector2(float(d.boards[0]) - global_position.x + 110.0, float(d.boards[1]) - global_position.y - 76.0), Strings.t("l5b_ask_water"), 24, Color("fff6dc")])
			if forged():
				out.append([Vector2(float(d.axle) - global_position.x, y - 120.0), Strings.t("l5b_tag_stand"), 22, Color("ffd27a")])
		return out


class GearTab extends Node2D:
	var owner_gears: Gears
	var i := 0

	func _ready() -> void:
		add_to_group("strikeable")

	func hit_center() -> Vector2:
		return global_position

	func hit(by: Variant) -> void:
		if by is Companion:
			return
		owner_gears.tab_hit(i)


## the leaf man: asleep against the chamber wall until the talisman leaf (Q4) wakes him ("flag"); a PLACEHOLDER rig (rule 27)
class LeafMan extends V6.Base:
	var rig: BlankRig

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_leafman")
		rig = BlankRig.make("leaf_man")
		rig.scale = Vector2(-1, 1)
		add_child(rig)

	func step(delta: float) -> void:
		var awake := st().has(String(d.flag))
		rig.pose = "happy" if awake else "idle"
		rig.rotation = move_toward(rig.rotation, 0.0 if awake else 0.3, delta)
		rig.tick(delta, 0.0)
