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
static func stem(on: CanvasItem, x: float, y0: float, y1: float, top_w: float, _seed_n: float) -> void:
	KitArt.column(on, "old", "trunk_mid", x, y0, y1 - 10.0, top_w * 2.3, Color(1.12, 1.04, 0.94))
	KitArt.box(on, "old", "trunk_base", Rect2(x - top_w * 2.3, y1 - top_w * 3.2, top_w * 4.6, top_w * 3.5), Color(1.1, 1.03, 0.94))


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
		if c != null and c.trail:                              # step 132: it comes out of its egg and walks with them
			level.walk_along(id, global_position)
		elif c != null and Inventory.has_companion(id) and String(c.kind_id) != id and not c.others.has(id):
			c.others.append(id)
		Snd.play("boss_free", -10.0, 1.6)

	func _draw() -> void:
		var broken := st() != null and st().has(String(d.flag))
		KitArt.put(self, "egg_open" if broken else "egg", Vector2(0, 14), 78.0 if broken else 96.0, KitArt.tone(KitArt.world(level)))
		if not broken:
			V6.marker(self, Vector2(0, -104), _t)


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
		var wd := KitArt.world(level)
		if body == null:                                     # the shadow of the cap that did not come
			KitArt.mushroom(self, "cap_red", 0.0, 0.0, w(), h, Color(0.55, 0.8, 1.0, 0.32 + 0.1 * sin(_t * 2.4)), 0.0, wd)
			return
		var sq := 14.0 * clampf(_press / 0.18, 0.0, 1.0)
		var dir := float(d.get("dir", 0.0))
		KitArt.mushroom(self, "cap_red", 0.0, sq, w(), h, KitArt.tone(wd), sq, wd)
		if float(d.get("k", 1.0)) > 1.0:                     # watered in A (deed mushroom_water): it blooms and stands taller
			for s in [-0.38, 0.4]:
				KitArt.put(self, "v3/garden_kit_v3/44", Vector2(w() * s, sq + 8.0), 34.0, Color.WHITE, s > 0.0, sin(_t * 2.0 + s * 9.0) * 0.08)
		if dir != 0.0:                                       # the painted arrow: the way it throws
			KitArt.mid(self, "arrow_right", Vector2(dir * 26.0, -66.0 + 4.0 * sin(_t * 4.0)), 54.0, Color.WHITE, -0.92 if dir > 0.0 else PI + 0.92)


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
		var a := 1.0 if gone < 0.0 else 0.2
		var dx := sin(_t * 40.0) * 4.0 if shake >= 0.0 else 0.0
		KitArt.mushroom(self, "cap_amber", w * 0.5 + dx, 0.0, w + 16.0, h, KitArt.tone(KitArt.world(level), a), 0.0, KitArt.world(level))
		for i in 3:                                           # the wilted leaves on it: the sign that it will not last
			KitArt.mid(self, "v3/atmosphere_v3/08", Vector2(w * (0.22 + 0.28 * i) + dx, 0.0), 24.0, Color(0.8, 0.62, 0.45, a), 0.9 + i)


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
		var wd := KitArt.world(level)
		if body == null:                                      # the root stubs on both banks: where it will grow
			KitArt.mid(self, "art_pass/named/root_in", Vector2(6, 16), 62.0, KitArt.tone(wd))
			KitArt.mid(self, "art_pass/named/root_in", Vector2(w - 6, 16), 62.0, KitArt.tone(wd), 0.0, true)
			if near_actor(w + 200.0, 260.0):
				V6.marker(self, Vector2(w * 0.5, -80), _t, Color(0.56, 0.88, 0.82))
			return
		var pts := PackedVector2Array()
		var n := maxi(4, int(w / 110.0))
		for i in n + 1:
			var u := float(i) / n * _k
			pts.append(Vector2(u * w, 12.0 + sin(u * PI) * 14.0))
		KitArt.along_line(self, "v3/long_branches_v4/00", pts, 40.0, KitArt.tone(wd))
		for i in 5:
			var u := (i + 0.5) / 5.0
			if u <= _k:
				KitArt.put(self, "leaf", Vector2(u * w, 6.0 + sin(u * PI) * 14.0), 24.0, KitArt.tone(wd), i % 2 == 1)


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
		var wd := KitArt.world(level)
		var tone := KitArt.tone(wd)
		var up := _k * 620.0                                  # the stacked caps draw up into the dark as it opens
		var t := KitArt.pic("cap_red")
		var t2 := KitArt.pic("cap_amber")
		for i in range(8, -1, -1):
			var y := -40.0 - i * 74.0 - up
			if y < -700.0:
				continue
			var tx: Texture2D = t if i % 2 == 0 else t2
			var cw := 156.0 - (i % 2) * 22.0
			draw_texture_rect_region(tx, Rect2(-cw * 0.5, y - 36.0, cw, 96.0), Rect2(0, 0, tx.get_width(), tx.get_height() * 0.52), tone)
		if done:
			return
		var key := Vector2(0, -130)                           # the lock: the key sits in it once it was brought
		KitArt.mid(self, "ui/v4/i_lock", key, 66.0, Color(0.8, 0.76, 0.76))
		if armed():
			KitArt.glow(self, key, 60.0, Color(0.56, 0.95, 0.85, 0.8))
			KitArt.mid(self, "ui/v4/i_key", key, 54.0, Color.WHITE, 0.0)
		for i in 3:
			var c := cap_at(i) - o
			var on := is_cap_open(i)
			if st() != null and st().has(String(d.two)) and i < 2:
				KitArt.span(self, "v3/long_branches_v4/02", c, Vector2(c.x - 90.0, 0), 34.0, tone)
			KitArt.span(self, "v3/plants_v3/13", c + Vector2(0, 22), Vector2(0, c.y + 40.0), 24.0, tone)     # each on its own stalk from the wall
			if on:
				KitArt.glow(self, c, 80.0, Color(0.56, 0.95, 0.85, 0.8))
			KitArt.fill(self, "cap_blue" if on else "cap_purple", Rect2(c + Vector2(-50, -34), Vector2(100, 78 if not on else 60)), tone)
			KitArt.mid(self, "orb" if on else "ui/v4/g_ring", c + Vector2(0, -8), 30.0)
			if open_t[i] > 0.0:
				KitArt.progress(self, c, 60.0, open_t[i] / float(d.get("window", 3.0)))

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
