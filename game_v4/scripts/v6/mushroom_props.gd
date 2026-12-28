class_name V6Mush
## TASK_49: level 6 «درهٔ قارچ‌ها», data-driven. PLACEHOLDER art (rule 10): flat shapes until CH01_L6_ASSETS_NEEDED. Made by V6.make:
##   Soil       v6_soil      one planting place of one soil ("wet" -> timed platform, "dry" -> spring mushroom, "glow" -> roof)
##   Bed        v6_soil_bed  a row of columns, two mounds each (one wet), the wet side seeded ("layouts") - S2's mushroom bridge
##   Rings      v6_rings     S4 the W6 pattern: three of five rings glow (seeded); planting on the three (with P5) is W6
##   SporeFall  v6_sporefall OB60: a purple shadow 1 s, then a spore cloud: drowsy 2 s unless under a mushroom roof
##   Spork      v6_spork     OB61: a small hopping mushroom: gathers 0.5 s, hops, half a heart; one blow (or a stomp) frees it

const GROW := 15.0           ## seconds a seed needs
const PLATFORM_LIFE := 20.0  ## seconds a mushroom platform stands
const BLINK := 3.0           ## its last seconds blink
const VERDLIN_EXTRA := 8.0   ## elder Verdlin beside it: grown at once, and it stands this much longer
const VERDLIN_R := 420.0
const SPRING_V := 1400.0
const SPRING_V_PRESS := 1620.0

static var COL := {"wet": Color("4a3a26"), "dry": Color("a58f66"), "glow": Color("3c5a52")}


## the second companion is elder Verdlin and it is the one walking with him, near this place
static func verdlin_here(level: Node, at: Vector2) -> bool:
	if level.get("v6") != null and level.v6.party is PartyCall:      # step 130: it was called here once and woke this ground
		for p in level.get_meta("verdlin_woke", []):
			if (p as Vector2).distance_to(at) < VERDLIN_R:
				return true
		return false
	var c: Node2D = level.get("companion")
	return c != null and String(c.get("kind_id")).begins_with("verdlin") and c.global_position.distance_to(at) < VERDLIN_R


## PLACEHOLDER cap (rule 10) on a guardian's rig: a flat mushroom cap with spots, never white. It SITS on the body (rule 25, Q155):
## it is a child of the body bone, its underside sunk CAP_SINK texture px below the body picture's top, so it leans and breathes with it.
const CAP_SINK := 46.0


static func attach_cap(rig: PartRig, col: Color) -> Node2D:
	var body := rig.bones.get("body") as Node2D
	var sp: Sprite2D = null
	if body != null:
		for c in body.get_children():
			if c is Sprite2D:
				sp = c
				break
	var cap := cap_shape(col)
	if sp == null or sp.texture == null:
		rig.add_child(cap)
		return cap
	var used := sp.texture.get_image().get_used_rect()
	var at := sp.transform * (Vector2(used.position) + Vector2(used.size.x * 0.5, CAP_SINK) + sp.offset)
	cap.position = at
	cap.z_index = 20
	body.add_child(cap)
	return cap


## the cap's picture, its underside's middle at (0, 0)
static func cap_shape(col: Color) -> Node2D:
	var n := Node2D.new()
	n.name = "cap"
	n.z_index = 20
	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 17:
		var ang := PI + PI * i / 16.0
		pts.append(Vector2(cos(ang) * 190.0, sin(ang) * 130.0))
	for i in range(1, 8):                                  # the underside hugs the crown of the head (no ruled line)
		var u := i / 8.0
		pts.append(Vector2(190.0 - 380.0 * u, 34.0 * sin(u * PI)))
	poly.polygon = pts
	poly.color = col
	n.add_child(poly)
	for s in [[-95.0, -50.0, 22.0], [6.0, -92.0, 28.0], [104.0, -46.0, 18.0]]:
		var dot := Polygon2D.new()
		var dp := PackedVector2Array()
		for i in 12:
			dp.append(Vector2(s[0], s[1]) + Vector2.from_angle(TAU * i / 12.0) * s[2])
		dot.polygon = dp
		dot.color = Color(1.0, 0.86, 0.55)
		n.add_child(dot)
	return n


## ------------------------------------------------------------------------------------------------ one planting place
## "soil": wet | dry | glow, "cap_y": absolute height of a platform's cap, "cap_w": its width, "flag": set when first grown,
## "tool": the shop tool that plants (seed_pouch: the role gate). Held still beside it for "hold" s, the grandfather plants.
class Soil extends V6.Base:
	var soil := "wet"
	var state := "bare"          ## bare | growing | grown
	var t := 0.0                 ## growth 0..GROW, or the platform's seconds left
	var progress := 0.0
	var body: StaticBody2D
	var held := false            ## Tamrel's beams: the platform stays
	var quick := false           ## grown by elder Verdlin
	var plants := 0              ## times planted (tests)
	var bounces := 0
	var _press := 0.0            ## the spring's compression
	var _why := ""

	func _ready() -> void:
		z_index = 2
		add_to_group("v6_soil")
		add_to_group("v6_power")
		soil = String(d.get("soil", "wet"))
		if not bool(d.get("on_ledge", false)):         # (on a one-way ledge its y is given: the ray would look through it)
			drop_to_floor.call_deferred()

	func cap_at() -> Vector2:
		match soil:
			"wet":
				return Vector2(global_position.x, float(d.get("cap_y", global_position.y - 240.0)))
			"dry":
				return global_position + Vector2(0, -52.0)
		return global_position + Vector2(0, -float(d.get("roof_h", 200.0)))

	func cap_w() -> float:
		return float(d.get("cap_w", 120.0 if soil == "wet" else (110.0 if soil == "dry" else 240.0)))

	func missing() -> String:
		if not st().all_of(d.get("needs", [])):
			return "needs"
		if Inventory.tool_level(String(d.get("tool", "seed_pouch"))) <= 0:
			return "tool"
		return ""

	## step 130 (Q177): is Verdlin wanted here ("grow": it alone can grow this; "wake": its breath makes his own seeds quick)
	func call_open(key: String) -> bool:
		if key != String(d.get("id", "")) and key != "wake":
			return false
		if key == "wake":
			return String(d.get("by", "")) != "verdlin" and soil == "wet" and not V6Mush.verdlin_here(level, global_position)
		return state == "bare" and st().all_of(d.get("needs", []))

	func power_by(who: String, body: HeroBody) -> bool:
		var by_it := String(d.get("by", "")) == "verdlin"
		if who != "verdlin" or absf(body.global_position.x - global_position.x) > (float(d.get("r", 160.0)) + 30.0 if by_it else 460.0) \
				or absf(body.global_position.y - global_position.y) > (260.0 if by_it else 460.0) or not st().all_of(d.get("needs", [])):
			return false
		if not by_it and not call_open("wake"):
			return false
		var woke: Array = level.get_meta("verdlin_woke", [])
		woke.append(global_position)
		if not by_it:                                 # (its breath runs through the whole wet meadow)
			for n in get_tree().get_nodes_in_group("v6_soil"):
				if String(n.d.get("by", "")) != "verdlin" and String(n.soil) == "wet":
					woke.append((n as Node2D).global_position)
		level.set_meta("verdlin_woke", woke)
		if by_it and state == "bare":
			plant()
			held = soil == "wet"                     # (it goes away again: what it grew stays)
		return true

	func plant() -> void:
		if state != "bare":
			return
		plants += 1
		state = "growing"
		t = 0.0
		quick = false
		Snd.play("dew", -5.0, 1.7)
		st().set_flag("planted_any")

	func step(delta: float) -> void:
		_press = maxf(0.0, _press - delta)
		match state:
			"bare":
				if String(d.get("by", "")) == "verdlin" and st().party is PartyCall:
					return                                 # (step 130: power_by)
				if String(d.get("by", "")) == "verdlin":     # TASK_49 (L6-B): no seed of his: Verdlin grows it where it stands by it
					if V6Mush.verdlin_here(level, global_position) and near_actor(float(d.get("r", 160.0)), 200.0) and st().all_of(d.get("needs", [])):
						plant()
					return
				_why = missing()
				if _why == "" and ready_hands("hero", float(d.get("r", 52.0))):
					progress += delta / float(d.get("hold", 0.7))
					if progress >= 1.0:
						progress = 0.0
						plant()
				else:
					progress = maxf(0.0, progress - delta * 2.0)
			"growing":
				var near := V6Mush.verdlin_here(level, global_position)
				if near:
					quick = true
				t += delta * (40.0 if near else 1.0)        # elder Verdlin: grown in a blink
				if t >= V6Mush.GROW:
					_grow()
			"grown":
				if soil == "wet" and not held:
					t -= delta
					if t <= 0.0:
						_retract()
				elif soil == "dry":
					_spring_step()

	func _grow() -> void:
		state = "grown"
		t = V6Mush.PLATFORM_LIFE + (V6Mush.VERDLIN_EXTRA if quick else 0.0)
		Snd.play("wood_work", -6.0, 1.5)
		if soil == "wet" or soil == "dry":
			var at := cap_at() - global_position
			body = Props.one_way_body(self, at + Vector2(-cap_w() * 0.5, 0), at + Vector2(cap_w() * 0.5, 0))
			body.set_meta("surface", "wood")
		if soil == "glow":
			st().set_flag("roof_" + String(d.get("id", "")))
		if d.has("flag"):
			st().set_flag(String(d.flag))

	func _retract() -> void:
		state = "bare"
		t = 0.0
		if body != null:
			body.queue_free()
			body = null
		Snd.play("log_creak", -8.0, 1.4)

	## the spring mushroom: landing on it squashes it 0.3 s and throws him up; jump pressed while squashed throws higher
	func _spring_step() -> void:
		var a: HeroBody = st().actor()
		if a == null:
			return
		var top := cap_at()
		var on := a.is_on_floor() and absf(a.global_position.x - top.x) < cap_w() * 0.5 + 10.0 and absf(a.global_position.y - top.y) < 14.0
		if on and _press <= 0.0:
			_press = 0.3
			Snd.play("jump", -4.0, 0.6)
			var tree := get_tree()
			var pressed := false
			var t0 := 0.0
			while t0 < 0.25 and is_instance_valid(a):
				await tree.physics_frame
				t0 += get_physics_process_delta_time()
				if a.velocity.y < -200.0:          # he jumped while it was squashed
					pressed = true
					break
			if not is_instance_valid(a):
				return
			if absf(a.global_position.x - top.x) < cap_w() and a.global_position.y > top.y - 90.0:
				var k := float(d.get("power_k", 1.0))
				a.velocity.y = -(V6Mush.SPRING_V_PRESS if pressed else V6Mush.SPRING_V) * k
				a.state = "jump"
				bounces += 1

	func _draw() -> void:
		var wd := KitArt.world(level) if level != null else "old"
		match soil:                                       # read by colour AND marks: wet = dark, shiny; dry = pale, cracked
			"wet":
				KitArt.fill(self, "soil", Rect2(-52, -26, 104, 40), Color(0.62, 0.55, 0.52))
				KitArt.mid(self, "drop", Vector2(-14, -18), 17.0)
				KitArt.mid(self, "drop", Vector2(15, -14), 14.0)
			"dry":
				KitArt.fill(self, "soil", Rect2(-52, -26, 104, 40), Color(1.3, 1.16, 0.9))
				KitArt.stand(self, wd, "rock", Vector2(26, 6), 15.0)
				KitArt.stand(self, wd, "rock", Vector2(-24, 8), 12.0, Color.WHITE, true)
			"glow":
				KitArt.glow(self, Vector2(0, -12), 60.0, Color(0.56, 0.88, 0.82, 0.6 + 0.15 * sin(_t * 3.0)))
				KitArt.fill(self, "soil", Rect2(-52, -26, 104, 40), Color(0.75, 1.05, 1.0))
		if st() != null and st().has(String(d.get("colour_flag", "soil_read"))) and state == "bare" and d.has("good"):
			if bool(d.good):
				V6.marker(self, Vector2(0, -74), _t, Color(0.56, 0.88, 0.82))
		if state == "bare":
			if progress > 0.0:
				KitArt.progress(self, Vector2(0, -60), 24.0, progress)
			elif near_actor(120.0, 140.0) and (_why == "" or d.has("by")):
				V6.marker(self, Vector2(0, -74), _t)
			return
		if state == "growing":                            # the growing light: how far it is
			var k := t / V6Mush.GROW
			var top := cap_at() - global_position
			var head := Vector2(0, -16).lerp(top, k)
			KitArt.span(self, "v3/env_moving_v3/02", Vector2(0, -10), head, 10.0 + 5.0 * k, Color(0.6, 1.0, 0.85))
			KitArt.glow(self, head, 46.0, Color(0.56, 0.88, 0.82, 0.8))
			KitArt.mid(self, "art_pass/named/sprout", head, 40.0 + 14.0 * k)
			return
		var at := cap_at() - global_position
		var w := cap_w()
		var a := 1.0
		if soil == "wet" and not held and t < V6Mush.BLINK:
			a = 0.35 + 0.65 * absf(sin(_t * 9.0))
		var squash := 14.0 * (_press / 0.3) if soil == "dry" else 0.0
		KitArt.mushroom(self, {"wet": "cap_red", "dry": "cap_purple", "glow": "cap_blue"}[soil], at.x, at.y + squash, w, 6.0, Color(1, 1, 1, a), squash, wd)
		if held:                                          # Tamrel's beams under it
			KitArt.along(self, wd, "beam", at + Vector2(-w * 0.45, 24), Vector2(-6, -6), 18.0)
			KitArt.along(self, wd, "beam", at + Vector2(w * 0.45, 24), Vector2(6, -6), 18.0)
		if soil == "wet" and not held and state == "grown":
			var frac := clampf(t / (V6Mush.PLATFORM_LIFE + (V6Mush.VERDLIN_EXTRA if quick else 0.0)), 0.0, 1.0)
			for i in 6:                                   # how long it still stands: six little stars that go out one by one
				if i < frac * 6.0:
					KitArt.mid(self, "spark", at + Vector2(w * ((i + 0.5) / 6.0 - 0.5) * 0.8, -22), 17.0)


## ------------------------------------------------------------------------------------------------ S2 the bridge's bed
## "xs": column x's, "floor", "cap_y", "cap_w", "layouts": ["LRLLRR", ...] the side of each column that is wet (seeded by
## KEY_SEED), "gap" px between the two mounds of a column, "up": flag set once all six platforms stand at once, "across": flag set
## when he stands past "far_x" at the cap height, "beam_flag": Tamrel's beams hold the platforms, "solutions" (three ways).
class Bed extends V6.Base:
	var mounds: Array = []       ## [[Soil, Soil] per column] (left, right)
	var layout := ""
	var max_up := 0
	var way := ""

	func _ready() -> void:
		add_to_group("v6_soil_bed")
		var lays: Array = d.layouts
		var i := V6.seeded_index(Dev.env("KEY_SEED"), String(d.get("id", "bed")), lays.size()) if Dev.env("KEY_SEED") != "" else randi() % lays.size()
		layout = String(lays[i])
		_build.call_deferred()

	func _build() -> void:
		var gap := float(d.get("gap", 76.0))
		var xs: Array = d.xs
		for c in xs.size():
			var pair: Array = []
			for side in 2:
				var good := (layout[c] == "L") == (side == 0)
				var other := "glow" if (c % 3 == 2) else "dry"
				var sd := {"type": "v6_soil", "id": "%s_%d_%d" % [d.id, c, side], "x": float(xs[c]) + (-gap * 0.5 if side == 0 else gap * 0.5),
					"y": float(d.floor), "soil": "wet" if good else other, "cap_y": float(d.cap_y), "cap_w": float(d.get("cap_w", 130.0)),
					"good": good, "r": gap * 0.45}
				var n := V6.make(sd, level)
				level.add_child(n)
				pair.append(n)
			mounds.append(pair)

	func wet_mound(c: int) -> Node2D:
		return mounds[c][0 if layout[c] == "L" else 1]

	func standing() -> int:
		var n := 0
		for c in mounds.size():
			if wet_mound(c).state == "grown":
				n += 1
		return n

	func step(_delta: float) -> void:
		if mounds.is_empty():
			return
		var n := standing()
		max_up = maxi(max_up, n)
		if n == mounds.size():
			st().set_flag(String(d.get("up", "bridge_up")))
			for c in mounds.size():
				if wet_mound(c).quick and way == "":
					way = "companion"
		var beams := String(d.get("beam_flag", "bridge_beams"))
		if st().has(beams):
			way = "helper"
			for c in mounds.size():
				wet_mound(c).held = true
		var a: HeroBody = st().actor()
		if a != null and not st().has(String(d.get("across", "bridge_across"))) and st().actor_id() == "hero" and a.is_on_floor() \
				and a.global_position.x > float(d.far_x) and a.global_position.y < float(d.cap_y) + 40.0:
			st().set_flag(String(d.get("across", "bridge_across")))
			if way == "":
				way = "hero" if max_up >= mounds.size() - 1 else "low"


## ------------------------------------------------------------------------------------------------ S4 the W6 rings
## "rings": [[x, y] x5] spots on the crowns, "pick": 3 of them glow (seeded); standing still on a glowing one with P5 plants one of
## the three extra seeds; all three = "grant" (W6). "read": flag of the drawn stone in S2.
class Rings extends V6.Base:
	var good: Array = []
	var done: Array = []
	var progress := 0.0

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_rings")
		var order: Array = range((d.rings as Array).size())
		var rng := RandomNumberGenerator.new()
		var s := Dev.env("KEY_SEED")
		rng.seed = hash("w6" + s) if s != "" else randi()
		for i in range(order.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var k: int = order[i]
			order[i] = order[j]
			order[j] = k
		good = order.slice(0, int(d.get("pick", 3)))

	func ring_at(i: int) -> Vector2:
		return Vector2(float(d.rings[i][0]), float(d.rings[i][1]))

	func complete() -> bool:
		return done.size() >= good.size() or Pieces.has(String(d.get("grant", "W6")))

	func step(delta: float) -> void:
		var a: HeroBody = st().actor()
		if a == null or complete() or st().actor_id() != "hero" or not Pieces.has("P5") or Inventory.tool_level("seed_pouch") <= 0:
			progress = 0.0
			return
		for i in good:
			if not done.has(i) and absf(a.global_position.x - ring_at(i).x) < 60.0 and absf(a.global_position.y - ring_at(i).y) < 60.0 \
					and a.is_on_floor() and absf(a.velocity.x) < 40.0:
				progress += delta / 0.8
				if progress >= 1.0:
					progress = 0.0
					done.append(i)
					Snd.play("piece_found", -6.0, 0.8 + 0.2 * done.size())
					level.say_queued(Strings.t("l6a_say_ring") % UI.fa(done.size()), 2.4, "l6a_say_ring")
					if done.size() >= good.size():
						Pieces.grant(String(d.get("grant", "W6")))
						st().set_flag("w6_done")
						level.say_queued(Strings.t("l6a_say_w6"), 3.0, "l6a_say_w6")
				return
		progress = 0.0

	func _draw() -> void:
		var o := global_position
		var has_p5 := Pieces.has("P5")
		for i in (d.rings as Array).size():
			var p := ring_at(i) - o
			var on := good.has(i) and has_p5
			KitArt.fill(self, "soil", Rect2(p + Vector2(-44, -22), Vector2(88, 34)), Color(0.8, 0.95, 0.9) if on else Color(0.72, 0.68, 0.64))
			for q in 7:                                   # the fairy ring: small caps round the seat
				var a := TAU * q / 7.0 + 0.2
				KitArt.put(self, "cap_blue" if on else "props/envA_new/p25", p + Vector2(cos(a) * 42.0, 4.0 + sin(a) * 10.0), 26.0, Color.WHITE if on else Color(0.85, 0.82, 0.8))
			if on:
				KitArt.glow(self, p + Vector2(0, -8), 70.0, Color(0.56, 0.88, 0.82, 0.5))
			if done.has(i):
				KitArt.put(self, "cap_red", p + Vector2(0, 4), 58.0)
			elif on and not complete():
				V6.marker(self, p + Vector2(0, -70), _t, Color(0.56, 0.88, 0.82))


## ------------------------------------------------------------------------------------------------ OB60 falling spores
class SporeFall extends V6.Base:
	var t := 0.0
	var at := Vector2.INF        ## where the shadow lies
	var cloud := 0.0             ## the cloud's seconds on the ground
	var drowsy := 0.0
	var hits := 0
	var sheltered := 0

	func _ready() -> void:
		z_index = 7
		add_to_group("v6_sporefall")
		t = float(d.get("first", 2.0))

	func under_roof(p: Vector2) -> bool:
		for r in d.get("roofs", []):              # the old roofs that stand there
			if absf(p.x - float(r[0])) < float(r[2]) * 0.5:
				return true
		for s in get_tree().get_nodes_in_group("v6_soil"):      # and the ones he planted
			if s.soil == "glow" and s.state == "grown" and absf(p.x - s.global_position.x) < s.cap_w() * 0.5:
				return true
		return false

	func step(delta: float) -> void:
		var a: HeroBody = st().actor()
		drowsy = maxf(0.0, drowsy - delta)
		if a != null and drowsy > 0.0:
			a.mud_k = Inventory.spore_slow(0.65)      # Q157: spore_ease
			a.mud = 1.0
		cloud = maxf(0.0, cloud - delta)
		if a == null or a.global_position.x < float(d.x0) or a.global_position.x > float(d.x1) or absf(a.global_position.y - float(d.y)) > 500.0:
			at = Vector2.INF
			return
		t -= delta
		if at == Vector2.INF:
			if t <= 0.0:
				at = Vector2(a.global_position.x, a.global_position.y)
				t = 1.0
				Snd.play("tele_push", -12.0, 0.6)
			return
		if t <= 0.0:                               # it falls
			cloud = 0.8
			Snd.play("atk_glow", -10.0, 0.7)
			if absf(a.global_position.x - at.x) < 110.0:
				if under_roof(a.global_position):
					sheltered += 1
				else:
					drowsy = 2.0
					hits += 1
					level.say_queued(Strings.t("l6a_say_drowsy"), 2.0, "l6a_say_drowsy")
			t = float(d.get("every", 6.0))
			at = Vector2.INF

	func _draw() -> void:
		var o := global_position
		for r in d.get("roofs", []):
			var p := Vector2(float(r[0]), float(r[1])) - o
			KitArt.mushroom(self, "cap_blue", p.x, p.y - 24.0, float(r[2]), p.y + float(d.y) - float(r[1]) + 6.0, KitArt.tone(KitArt.world(level)), 0.0, KitArt.world(level))
		if at != Vector2.INF:
			var p := at - o
			KitArt.fill(self, "swirl", Rect2(p + Vector2(-96, -26), Vector2(192, 52)), Color(0.72, 0.45, 0.95, 0.5 + 0.4 * (1.0 - t)))
		if cloud > 0.0:
			var a: HeroBody = st().actor()
			var p := (a.global_position if at == Vector2.INF else at) - o
			for k in 4:
				KitArt.mid(self, "spores", p + Vector2(sin(k * 1.9 + _t) * 60.0, -44.0 + cos(k * 2.3) * 28.0), 110.0, Color(1, 1, 1, 0.75 * cloud), 0.0, k % 2 == 1)


## ------------------------------------------------------------------------------------------------ OB61 the spork
class Spork extends V6.Base:
	var freed := false
	var state := "idle"          ## idle | gather | hop
	var t := 0.0
	var vx := 0.0
	var vy := 0.0
	var hops := 0
	var home := 0.0
	var floor_y := 0.0
	var _cool := 0.0

	func _ready() -> void:
		z_index = 5
		add_to_group("strikeable")
		add_to_group("v6_spork")
		drop_to_floor()
		home = global_position.x
		floor_y = global_position.y

	func hit_center() -> Vector2:
		return global_position + Vector2(0, -34)

	func hit(_by: Node) -> void:
		if freed:
			return
		freed = true
		t = 0.0
		remove_from_group("strikeable")
		Snd.play("boss_free", -10.0, 1.8)

	func step(delta: float) -> void:
		_cool = maxf(0.0, _cool - delta)
		t += delta
		if freed:                                    # its cap takes its colours back and it patters away
			position.x += 60.0 * delta
			modulate.a = clampf(1.6 - t * 0.6, 0.0, 1.0)
			if modulate.a <= 0.0:
				queue_free()
			return
		var a: HeroBody = st().actor()
		if a == null:
			return
		var dx := a.global_position.x - global_position.x
		match state:
			"idle":
				if absf(dx) < float(d.get("sight", 340.0)) and absf(a.global_position.y - floor_y) < 160.0 and _cool <= 0.0:
					state = "gather"
					t = 0.0
					Snd.play("tele_push", -14.0, 1.6)
			"gather":
				if t >= 0.5:
					state = "hop"
					t = 0.0
					hops += 1
					vy = -620.0
					vx = clampf(dx, -220.0, 220.0) / 0.48
			"hop":
				vy += 2600.0 * delta
				global_position += Vector2(vx, vy) * delta
				global_position.x = clampf(global_position.x, home - float(d.get("range", 320.0)), home + float(d.get("range", 320.0)))
				if global_position.y >= floor_y:
					global_position.y = floor_y
					state = "idle"
					t = 0.0
					_cool = 1.2
		# a stomp frees it; a touch from the side bites
		if absf(dx) < 46.0 and a.global_position.y > global_position.y - 74.0 and a.global_position.y < global_position.y + 40.0:
			if a.velocity.y > 150.0 and a.global_position.y < global_position.y - 26.0:
				a.velocity.y = -760.0
				hit(a)
			elif st().actor_id() == "hero":
				level.call("hurt", global_position.x, "spork", 1)

	func _draw() -> void:
		var squash := 0.0
		if state == "gather":
			squash = 12.0 * minf(t / 0.5, 1.0)
		var bob := sin(_t * 5.0) * 2.0 if state == "idle" else 0.0
		# a little mushroom creature: the painted mushroom, two bead eyes, two twig feet; tainted it is violet and smokes
		var t2 := KitArt.pic("cap_red" if freed else "cap_purple")
		var h := 82.0 - squash
		var wv := 78.0 + squash * 1.4
		var tint := Color.WHITE if freed else Color(0.72, 0.62, 0.85)
		for s in [-1.0, 1.0]:
			KitArt.put(self, "v3/branches_leaves_v3/00", Vector2(s * 13.0, 5), 15.0, tint, s < 0.0)
		draw_texture_rect(t2, Rect2(-wv * 0.5, -h + bob, wv, h), false, tint)
		var ey := -h * 0.36 + bob
		for s in [-1.0, 1.0]:
			KitArt.mid(self, "octo/eye_open" if freed else "octo/eye_angry", Vector2(s * 10.0, ey), 14.0, Color.WHITE, 0.0, s > 0.0)
		if not freed:
			KitArt.mid(self, "smoke_low", Vector2(sin(_t) * 6.0, -h - 6.0), 40.0, Color(1, 1, 1, 0.6))
		if state == "gather":
			V6.marker(self, Vector2(0, -100), _t, Color(1.0, 0.45, 0.3))
