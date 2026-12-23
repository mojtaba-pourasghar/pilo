class_name V6Valley
## TASK_49 part B: L6-B «قارچ‌های بزرگ» (Arsam, Pilo ✦ Verdlin, Quorin, Dravo). PLACEHOLDER art (rule 10): flat shapes until
## CH01_L6_ASSETS_NEEDED. Made by V6.make:
##   Hatch    v6_hatch    S1: once "flag" is set the egg has hatched: "companion" is woken for free and joins ✦
##   Fling    v6_fling    OB59 / OB62: a standing spring mushroom on its stalk; "dir" tilts it (it throws him forward)
##   Crumble  v6_crumble  OB63: a brown-spotted cap that drops 1 s after he lands on it and is back 6 s later
##   Root     v6_root     elder... Verdlin's root bridge: a one-way walk that grows once "flag" is set
##   CapDoor  v6_capdoor  S5: three caps in a wall, all three open at once turn the mushroom key (three ways)

const FLING_V := 1400.0
const FLING_V_PRESS := 1620.0


## a giant mushroom's stem from y0 down to y1: it leans and swells a little and carries grain (no ruled white column: rules 16 / 25)
static func stem(on: CanvasItem, x: float, y0: float, y1: float, top_w: float, seed_n: float) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var grain := PackedVector2Array()
	var n := maxi(8, int((y1 - y0) / 30.0))
	for i in n + 1:
		var u := i / float(n)
		var y := lerpf(y0, y1, u)
		var mid := x + sin(u * 5.0 + seed_n) * 14.0 * sin(u * PI) + sin(y * 0.031 + seed_n) * 7.0
		var half := top_w * (0.8 + 0.55 * u * u + 0.2 * sin(y * 0.047 + seed_n * 3.0))
		left.append(Vector2(mid - half, y))
		right.append(Vector2(mid + half, y))
		grain.append(Vector2(mid + half * 0.35 * sin(u * 9.0 + seed_n), y))
	right.reverse()
	on.draw_colored_polygon(left + right, Color("7d6a52"))
	on.draw_polyline(left, Color(0.42, 0.33, 0.25, 0.6), 6.0, true)
	on.draw_polyline(right, Color(0.42, 0.33, 0.25, 0.6), 6.0, true)
	on.draw_polyline(grain, Color(0.42, 0.33, 0.25, 0.55), 4.0, true)


class Hatch extends V6.Base:
	var done := false

	func _ready() -> void:
		z_index = 2
		add_to_group("v6_hatch")
		drop_to_floor.call_deferred()

	func step(_delta: float) -> void:
		if done or not st().has(String(d.flag)):
			return
		done = true
		var id := String(d.get("companion", "verdlin"))
		Inventory.awaken(id)                                  # free: the egg of Q5 (from L5-B)
		var c: Companion = level.companion
		if c != null and Inventory.has_companion(id) and String(c.kind_id) != id and not c.others.has(id):
			c.others.append(id)
		Snd.play("boss_free", -10.0, 1.6)

	func _draw() -> void:
		var broken := st() != null and st().has(String(d.flag))
		for i in 7:
			draw_circle(Vector2(-42 + i * 14, -4), 9.0, Color("6f4a26"))
		if broken:
			draw_colored_polygon(PackedVector2Array([Vector2(-34, -6), Vector2(-26, -30), Vector2(-14, -14), Vector2(-6, -6)]), Color("7fae58"))
			draw_colored_polygon(PackedVector2Array([Vector2(8, -6), Vector2(18, -18), Vector2(30, -28), Vector2(34, -6)]), Color("7fae58"))
		else:
			draw_set_transform(Vector2(0, -28), 0.0, Vector2(0.8, 1.0))
			draw_circle(Vector2.ZERO, 28.0, Color("7fae58"))
			draw_circle(Vector2(-8, -8), 6.0, Color("b9d88a"))
			draw_circle(Vector2(9, 6), 8.0, Color("5f8f3a"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			V6.marker(self, Vector2(0, -90), _t)


## a spring mushroom that is already there. "x", "y": its cap's top; "base": the floor its stalk stands on; "dir": 0 straight up,
## +-1 tilted (a lit arrow shows the way: OB62); "vx": the forward speed it gives; "k": power (A's deed: 1.095 = 20 % higher)
class Fling extends V6.Base:
	var body: StaticBody2D
	var bounces := 0
	var _press := 0.0
	var _pressed := false

	func _ready() -> void:
		z_index = 2
		add_to_group("v6_fling")
		_stand()

	## ("needs_piece": it is only there with that piece - W6's three seeds planted in the old world)
	func there() -> bool:
		return not d.has("needs_piece") or Pieces.has(String(d.needs_piece))

	func _stand() -> void:
		if body == null and there():
			body = Props.one_way_body(self, Vector2(-w() * 0.5, 0), Vector2(w() * 0.5, 0))
			body.set_meta("surface", "wood")

	func w() -> float:
		return float(d.get("w", 130.0))

	func step(delta: float) -> void:
		var a: HeroBody = st().actor()
		_stand()
		if a == null or body == null:
			return
		var top := global_position
		if _press > 0.0:
			_press -= delta
			if a.velocity.y < -200.0:                  # jump pressed while it is squashed: it throws higher
				_pressed = true
			if _press <= 0.0 and absf(a.global_position.x - top.x) < w() and a.global_position.y > top.y - 110.0:
				var k := float(d.get("k", 1.0))
				a.velocity.y = -(V6Valley.FLING_V_PRESS if _pressed else V6Valley.FLING_V) * k
				var dir := float(d.get("dir", 0.0))
				if dir != 0.0:
					a.velocity.x = dir * float(d.get("vx", 420.0))
				a.state = "jump"
				bounces += 1
				Snd.play("jump", -3.0, 0.55 + 0.5 * (130.0 / w()))       # (each size its own pitch)
			return
		if a.is_on_floor() and absf(a.global_position.x - top.x) < w() * 0.5 + 10.0 and absf(a.global_position.y - top.y) < 14.0:
			_press = 0.18
			_pressed = false

	func _draw() -> void:
		var h := float(d.get("base", d.y)) - float(d.y)
		if body == null:                                     # the shadow of the cap that did not come
			var ghost := Color(0.6, 0.82, 0.95, 0.3 + 0.1 * sin(_t * 2.4))
			var shade := PackedVector2Array()
			for i in 13:
				var ang := PI + PI * i / 12.0
				shade.append(Vector2(cos(ang) * w() * 0.5, sin(ang) * 26.0 + 16.0))
			draw_colored_polygon(shade, ghost)
			draw_rect(Rect2(-14, 16, 28, h - 16), Color(ghost.r, ghost.g, ghost.b, ghost.a * 0.5))
			return
		var sq := 14.0 * clampf(_press / 0.18, 0.0, 1.0)
		var dir := float(d.get("dir", 0.0))
		V6Valley.stem(self, 0.0, 14.0 + sq, h, 16.0, global_position.x)
		var cap := PackedVector2Array()
		for i in 13:
			var ang := PI + PI * i / 12.0
			cap.append(Vector2(cos(ang) * w() * 0.5, sin(ang) * (26.0 - sq * 0.6) + 16.0 + sq + cos(ang) * dir * 8.0))
		draw_colored_polygon(cap, Color("c8553d"))
		draw_line(Vector2(-w() * 0.5, sq), Vector2(w() * 0.5, sq), Color("e7a23b"), 12.0)
		for s in [-0.25, 0.08, 0.3]:
			draw_circle(Vector2(w() * s, sq + 10.0), 6.0, Color(1.0, 0.86, 0.55))
		if float(d.get("k", 1.0)) > 1.0:                     # watered in A (deed mushroom_water): it blooms and stands taller
			for s in [-0.38, -0.12, 0.2, 0.42]:
				var f := Vector2(w() * s, sq - 4.0)
				draw_line(f + Vector2(0, 6), f + Vector2(sin(_t * 2.0 + s * 9.0) * 3.0, -12), Color("5f8f3a"), 3.0)
				draw_circle(f + Vector2(sin(_t * 2.0 + s * 9.0) * 3.0, -14), 6.0, Color("8fe0d0"))
		if dir != 0.0:                                       # the arrow of light
			var p := Vector2(dir * 26.0, -60.0 + 4.0 * sin(_t * 4.0))
			var u := Vector2(dir * 0.6, -0.8)
			draw_line(p - u * 26.0, p + u * 14.0, Color("8fe0d0"), 7.0)
			draw_colored_polygon(PackedVector2Array([p + u * 30.0, p + u.orthogonal() * 12.0 + u * 8.0, p - u.orthogonal() * 12.0 + u * 8.0]), Color("8fe0d0"))


class Crumble extends V6.Base:
	var body: StaticBody2D
	var col: CollisionShape2D
	var shake := -1.0
	var gone := -1.0
	var falls := 0

	func _ready() -> void:
		z_index = 2
		add_to_group("v6_crumble")
		body = Props.one_way_body(self, Vector2.ZERO, Vector2(float(d.x1) - float(d.x0), 0.0), 20.0)
		body.set_meta("surface", "wood")
		col = body.get_child(0)

	func step(delta: float) -> void:
		var w := float(d.x1) - float(d.x0)
		if gone >= 0.0:
			gone -= delta
			if gone < 0.0:
				col.set_deferred("disabled", false)
			return
		if shake >= 0.0:
			shake -= delta
			if shake < 0.0:
				falls += 1
				gone = float(d.get("back", 6.0))
				col.set_deferred("disabled", true)
				Snd.play("log_creak", -5.0, 0.7)
			return
		var a: HeroBody = st().actor()
		if a != null and a.is_on_floor() and a.global_position.x > global_position.x - 8.0 and a.global_position.x < global_position.x + w + 8.0 \
				and absf(a.global_position.y - global_position.y) < 14.0:
			shake = float(d.get("delay", 1.0))
			Snd.play("log_creak", -9.0, 1.3)

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		var h := float(d.get("base", float(d.y) + 900.0)) - float(d.y)
		V6Valley.stem(self, w * 0.5, 16.0, h, 17.0, global_position.x)
		var a := 1.0 if gone < 0.0 else 0.2
		var dx := sin(_t * 40.0) * 4.0 if shake >= 0.0 else 0.0
		var cap := PackedVector2Array()
		for i in 13:
			var ang := PI + PI * i / 12.0
			cap.append(Vector2(w * 0.5 + dx + cos(ang) * (w * 0.5 + 8.0), sin(ang) * 22.0 + 20.0))
		draw_colored_polygon(cap, Color(0.906, 0.635, 0.231, a))
		draw_rect(Rect2(dx, 0, w, 12), Color(0.95, 0.73, 0.34, a))
		for s in [0.22, 0.55, 0.8]:                           # the brown spots: the sign that it will not last
			draw_circle(Vector2(w * s + dx, 10), 8.0, Color(0.36, 0.22, 0.1, a))


class Root extends V6.Base:
	var body: StaticBody2D
	var _k := 0.0

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_root")

	func step(delta: float) -> void:
		if not st().has(String(d.flag)):
			return
		if body == null:
			body = Props.one_way_body(self, Vector2.ZERO, Vector2(float(d.x1) - float(d.x0), 0.0), 20.0)
			body.set_meta("surface", "wood")
			Snd.play("wood_work", -6.0, 0.8)
		_k = minf(1.0, _k + delta * 1.6)

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		if body == null:                                      # the root stubs on both banks: where it will grow
			draw_line(Vector2(-10, 10), Vector2(36, 26), Color("5f7a3a"), 10.0)
			draw_line(Vector2(w + 10, 10), Vector2(w - 36, 26), Color("5f7a3a"), 10.0)
			if near_actor(w + 200.0, 260.0):
				V6.marker(self, Vector2(w * 0.5, -80), _t, Color(0.56, 0.88, 0.82))
			return
		var pts := PackedVector2Array()
		for i in 17:
			var u := i / 16.0 * _k
			pts.append(Vector2(u * w, 10.0 + sin(u * PI) * 14.0))
		draw_polyline(pts, Color("5f4126"), 22.0)
		draw_polyline(pts, Color("7fae58"), 6.0)
		for i in 6:
			var u := (i + 0.5) / 6.0
			if u <= _k:
				draw_circle(Vector2(u * w, 2.0 + sin(u * PI) * 14.0), 9.0, Color("8dbf5a"))


## S5 «درِ کلاهی»: three caps on the wall; all three open at once turn the key ("needs": it has to be in the lock).
## "caps": [[x, y] x3] (the third is high: it is hit only from the air, off the spring). An arrow opens one for "window" s.
## "two": flag of Verdlin's roots (holds caps 0 and 1 open), "lever": flag of Dravo's lever (opens all three), "set": the door.
class CapDoor extends V6.Base:
	var open_t := [0.0, 0.0, 0.0]
	var done := false
	var way := ""
	var hits := 0
	var low_hits := 0            ## arrows that reached the high cap from the floor (they glance off)
	var body: StaticBody2D
	var _k := 0.0
	var _wait := 0.0

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_capdoor")
		body = StaticBody2D.new()
		body.set_meta("no_climb", true)
		var col := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(70.0, 1300.0)
		col.shape = rect
		col.position = Vector2(0, -650.0)
		body.add_child(col)
		add_child(body)
		for i in 3:
			var k := CapTarget.new()
			k.door = self
			k.i = i
			add_child(k)
			k.position = cap_at(i) - Vector2(float(d.x), float(d.y))

	func cap_at(i: int) -> Vector2:
		return Vector2(float(d.caps[i][0]), float(d.caps[i][1]))

	func armed() -> bool:
		return st().all_of(d.get("needs", []))

	func is_cap_open(i: int) -> bool:
		if done or st().has(String(d.lever)):
			return true
		if i < 2 and st().has(String(d.two)):
			return true
		return open_t[i] > 0.0

	func shot(i: int) -> void:
		if done:
			return
		if not armed():
			level.say_queued(Strings.t(String(d.why)), 2.6, String(d.why))
			return
		var a: HeroBody = level.hero
		if i == 2 and a.is_on_floor() and not st().has(String(d.two)):       # (with Verdlin holding two, the third is easy)
			low_hits += 1
			level.say_queued(Strings.t("l6b_say_cap_high"), 2.6, "l6b_say_cap_high")
			return
		hits += 1
		open_t[i] = float(d.get("window", 3.0))
		Snd.play("wood_work", -5.0, 1.0 + 0.2 * i)

	func step(delta: float) -> void:
		if done:
			_k = minf(1.0, _k + delta * 1.4)
			return
		_wait = maxf(0.0, _wait - delta)
		for i in 3:
			open_t[i] = maxf(0.0, open_t[i] - delta)
		var h: HeroBody = level.hero
		if armed() and _wait <= 0.0 and h.ranged and h.ammo < 1.0 and near_actor(700.0, 500.0):
			_wait = 4.0
			h.ammo = 3.0
			level.say_queued(Strings.t("v6_arrows_given"), 2.6, "v6_arrows_given")
		if armed() and is_cap_open(0) and is_cap_open(1) and is_cap_open(2):
			done = true
			way = "helper" if st().has(String(d.lever)) else ("companion" if st().has(String(d.two)) else "hero")
			body.queue_free()
			st().set_flag(String(d.set))
			Snd.play("gate_fall", -3.0, 1.1)
			level.say_queued(Strings.t("l6b_say_door"), 3.0, "l6b_say_door")

	func _draw() -> void:
		var o := Vector2(float(d.x), float(d.y))
		var up := _k * 620.0                                  # the stacked caps draw up into the dark as it opens
		for i in 9:
			var y := -40.0 - i * 74.0 - up
			if y < -700.0:
				continue
			var cap := PackedVector2Array()
			for j in 13:
				var ang := PI + PI * j / 12.0
				cap.append(Vector2(cos(ang) * (64.0 - (i % 2) * 12.0), sin(ang) * 44.0 + y + 30.0))
			draw_colored_polygon(cap, Color("c8553d") if i % 2 == 0 else Color("e7a23b"))
		if done:
			return
		var key := Vector2(0, -130)                           # the lock: the key sits in it once it was brought
		draw_circle(key, 30.0, Color("3a2a1a"))
		if armed():
			draw_circle(key + Vector2(0, -8), 12.0, Color("8fe0d0"))
			draw_rect(Rect2(key + Vector2(-4, -2), Vector2(8, 24)), Color("8fe0d0"))
		for i in 3:
			var c := cap_at(i) - o
			var on := is_cap_open(i)
			draw_line(c + Vector2(0, 22), Vector2(0, c.y + 40.0), Color("e8dcc0"), 10.0)     # each on its own stalk from the wall
			draw_set_transform(c, 0.0, Vector2(1.0, 1.0 if not on else 0.5))
			var cp := PackedVector2Array()
			for j in 13:
				var ang := PI + PI * j / 12.0
				cp.append(Vector2(cos(ang) * 44.0, sin(ang) * 36.0 + 14.0))
			draw_colored_polygon(cp, Color("8fe0d0") if on else Color("8a3a6a"))
			draw_circle(Vector2(0, 0), 10.0, Color("fff0c0") if on else Color(1.0, 0.82, 0.38))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if st() != null and st().has(String(d.two)) and i < 2:
				draw_line(c, Vector2(c.x - 90.0, 0), Color("5f7a3a"), 8.0)
			elif open_t[i] > 0.0:
				draw_arc(c, 54.0, -PI * 0.5, -PI * 0.5 + TAU * open_t[i] / float(d.get("window", 3.0)), 24, Color("ffd27a"), 5.0)

	func labels() -> Array:
		if done or level == null or not near_actor(420.0, 500.0):
			return []
		return [[Vector2(0, -760), Strings.t("l6b_tag_door") if armed() else Strings.t(String(d.why)), 22, Color("fff6dc")]]


class CapTarget extends Node2D:
	var door: CapDoor
	var i := 0

	func _ready() -> void:
		add_to_group("strikeable")

	func hit_center() -> Vector2:
		return global_position

	func hit(by: Variant) -> void:
		if by is Companion:
			return
		door.shot(i)
