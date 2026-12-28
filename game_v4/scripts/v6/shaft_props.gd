class_name V6Shaft
## TASK_47 part B: the props of L4-B «چاه ریشه‌های ریتمی» (Arsam, Pilo, Quorin), from docs/narrative/CH01_L4_PUZZLES_AND_SURVIVAL.md.
## PLACEHOLDER art (rule 10): flat shapes until CH01_L4_ASSETS_NEEDED. Made by V6.make:
##   Knots     v6_knots   S5 the drum room: four root knots struck in the W4 order ON the beat (two ways, "solutions")
##   Spores    v6_spores  OB47: purple spore clouds that slow him; Pilo's spark (a job) clears one
##   FallHurt  v6_fallhurt  S2: a fall down the shaft to the floor below costs half a heart


## ------------------------------------------------------------------------------------------------ S5 the drum room
## "knots": [[x, y], ...] four knots high on the round wall (arrow targets), "pads": [[x, y, "hero"|"heavy"], ...] the pressure
## root under each knot (a raised root Arsam jumps onto / a heavy root only Pilo form 2 presses, held there with «بمان»).
## The order is V6Root.w4_order (the marks of W4, the seed shared with L4-A). A knot counts only while it glows on its beat
## ("bpm", "glow" = the share of the beat; "slow_by": with the deed the beat is 20 % slower). Wrong knot or off the beat: the lit
## knots go dark and it starts again (no harm). "set": the flag when all four are lit. "solutions" (V6_01 §1.8): arrows (the middle
## way), pads (the harder way: no arrow spent). "carving": [x, y] where W4's three marks are shown.
class Knots extends V6.Base:
	var pos := 0
	var wrongs := 0
	var lit := []
	var by := {"arrow": 0, "pad": 0}
	var done := false
	var bodies: Array = []
	var _on_pad := -1
	var _pilo_pad := -1
	var _said := 0.0
	var _flash := 0.0

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_knots")
		add_to_group("v6_power")
		for i in (d.knots as Array).size():
			var k := KnotTarget.new()
			k.owner_knots = self
			k.i = i
			add_child(k)
			k.position = Vector2(float(d.knots[i][0]), float(d.knots[i][1])) - Vector2(float(d.x), float(d.y))
		for i in (d.pads as Array).size():
			var p: Array = d.pads[i]
			if String(p[2]) == "hero":                       # a raised root (one-way: he walks under it, jumps onto it)
				var at := Vector2(float(p[0]), float(p[1])) - Vector2(float(d.x), float(d.y))
				bodies.append(Props.one_way_body(self, at - Vector2(45, 0), at + Vector2(45, 0), 18.0))
			else:
				bodies.append(null)

	func order() -> Array:
		return V6Root.w4_order(level)

	func slow() -> float:
		return 0.8 if d.has("slow_by") and Deeds.has(String(d.slow_by)) else 1.0

	func now() -> Vector2:
		return V6Root.beat_of(float(d.get("bpm", 80.0)), slow())

	func glowing() -> bool:
		return now().y < float(d.get("glow", 0.45))

	func current() -> int:
		return int(order()[pos]) if pos < 4 else -1

	## step 130: Pilo is called for a heavy root when its knot is the next one; his power presses it on the beat
	func call_open(_key: String) -> bool:
		return not done and st().all_of(d.get("needs", [])) and String(d.pads[current()][2]) == "heavy"

	## the heavy root that is next (step 132: Pilo goes to it by itself)
	func call_place(_key: String) -> Vector2:
		var p: Array = d.pads[current()] if current() >= 0 else d.pads[1]
		return Vector2(float(p[0]), float(p[1]))

	func power_by(who: String, body: Node2D) -> bool:
		if who != "pilo" or done:
			return false
		var i := pad_at(body.global_position, "heavy")
		if i < 0:
			return false
		if i != current():
			_wrong()
		elif glowing():
			by.pad += 1
			_count()
		return true

	func pad_at(p: Vector2, kind: String) -> int:
		for i in (d.pads as Array).size():
			var q: Array = d.pads[i]
			if String(q[2]) == kind and absf(p.x - float(q[0])) < 46.0 and absf(p.y - float(q[1])) < 14.0:
				return i
		return -1

	## an arrow on knot i (KnotTarget.hit)
	func struck(i: int) -> void:
		if done:
			return
		if Dev.env("KNOT_TRACE") != "":
			print("  knot struck %d (want %d) at beat part %.2f" % [i, current(), now().y])
		if i == current() and glowing():
			by.arrow += 1
			_count()
		else:
			_wrong()

	func step(delta: float) -> void:
		_said = maxf(0.0, _said - delta)
		_flash = maxf(0.0, _flash - delta)
		if done:
			return
		var a: HeroBody = st().actor()
		# Arsam on a raised root: it counts on its glow while he stands there; landing on the wrong one breaks the chain
		var on := -1
		if a != null and st().actor_id() == "hero" and a.is_on_floor():
			on = pad_at(a.global_position, "hero")
		if on != _on_pad and on >= 0 and on != current():
			_wrong()
		_on_pad = on
		# Pilo form 2, told «بمان» on a heavy root
		var c: Node2D = level.companion
		var pp := -1
		if c != null and not (st().party is PartyCall) and c.visible and bool(c.get("order_stay")) and int(c.call("current_form")) >= 2:
			pp = pad_at(c.global_position, "heavy")
		if pp != _pilo_pad and pp >= 0 and pp != current():
			_wrong()
		_pilo_pad = pp
		if glowing() and pos < 4:
			if _on_pad >= 0 and _on_pad == current():
				by.pad += 1
				_count()
			elif _pilo_pad >= 0 and _pilo_pad == current():
				by.pad += 1
				_count()

	func _count() -> void:
		lit.append(current())
		pos += 1
		Snd.play("wood_work", -4.0, [1.0, 1.19, 1.33, 1.5][lit.back()])     # (placeholder: the four notes of A)
		if pos >= 4:
			done = true
			Snd.play("gate", -2.0, 1.2)
			st().set_flag(String(d.get("set", "knots_ok")))
			if d.has("say_done"):
				level.say_queued(Strings.t(String(d.say_done)), 3.2, String(d.say_done))

	func _wrong() -> void:
		if pos == 0 and _flash > 0.0:
			return
		wrongs += 1
		pos = 0
		lit.clear()
		_flash = 0.8
		Snd.play("wood_work", -6.0, 0.6)
		if _said <= 0.0 and d.has("say_wrong"):
			_said = 6.0
			level.say_queued(Strings.t(String(d.say_wrong)), 2.6, String(d.say_wrong))

	func labels() -> Array:
		if level == null or done or not d.has("carving") or not Pieces.has("W4"):
			return []
		return []

	func _draw() -> void:
		var o := Vector2(float(d.x), float(d.y))
		var wd := KitArt.world(level)
		var tone := KitArt.tone(wd)
		var shapes := ["circle", "tri", "square", "diamond"]
		var cur := current()
		for i in (d.knots as Array).size():
			var c := Vector2(float(d.knots[i][0]), float(d.knots[i][1])) - o
			var on: bool = lit.has(i)
			var hot: bool = i == cur and glowing() and not done
			KitArt.put(self, "vine", c + Vector2(0, -18), 110.0, tone)                         # it hangs from a root (rule 17)
			if on or hot:
				KitArt.glow(self, c, 74.0, Color(1.0, 0.76, 0.35, 0.95 if on else 0.65))
			KitArt.mid(self, "v3/l1_pond_v3/05", c, 66.0, Color(1.0, 0.62, 0.52) if _flash > 0.0 and not on else (Color(1.25, 1.1, 0.8) if on or hot else tone))
			_glyph(c, String(shapes[i]), 14.0, Color("ffd27a") if on else (Color("f0b050") if hot else Color(0.16, 0.2, 0.16, 0.9)))
		for i in (d.pads as Array).size():
			var p: Array = d.pads[i]
			var c2 := Vector2(float(p[0]), float(p[1])) - o
			if String(p[2]) == "hero":
				KitArt.column(self, wd, "trunk_mid", c2.x, c2.y + 14.0, c2.y + 82.0, 30.0)  # its stem down to the floor
				KitArt.span(self, "root_log", c2 + Vector2(-62, 8), c2 + Vector2(62, 8), 42.0, tone)
			else:
				KitArt.box(self, wd, "slab", Rect2(c2 + Vector2(-56, -16), Vector2(112, 34)), tone)
			_glyph(c2 + Vector2(0, -30), String(shapes[i]), 9.0, Color("e8c98a"))
		if d.has("carving") and Pieces.has("W4"):           # W4's three marks: the first three of the order (the fourth is the one left)
			var cv := Vector2(float(d.carving[0]), float(d.carving[1])) - o
			KitArt.fill(self, "board", Rect2(cv + Vector2(-104, -54), Vector2(208, 108)), tone)
			var ord := order()
			for j in 3:
				_glyph(cv + Vector2(-54 + j * 54, 0), String(shapes[int(ord[j])]), 14.0, Color("ffd890"))

	func _glyph(c: Vector2, shape: String, r: float, col: Color) -> void:
		var pts := PackedVector2Array()
		match shape:
			"circle":
				for i in 20:
					pts.append(c + Vector2.from_angle(i * TAU / 20.0) * r)
			"tri":
				pts = PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, r * 0.8), c + Vector2(-r, r * 0.8)])
			"square":
				var s := r * 0.8
				pts = PackedVector2Array([c + Vector2(-s, -s), c + Vector2(s, -s), c + Vector2(s, s), c + Vector2(-s, s)])
			_:
				pts = PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		KitArt.gold(self, pts, col.lerp(Color.WHITE, 0.6))


## one knot: an arrow target (the bow aims at what is tapped)
class KnotTarget extends Node2D:
	var owner_knots: Knots
	var i := 0

	func _ready() -> void:
		add_to_group("strikeable")
		add_to_group("arrow_only")

	func hit_center() -> Vector2:
		return global_position

	func hit(by: Variant) -> void:
		if by is Companion:
			return
		owner_knots.struck(i)


## ------------------------------------------------------------------------------------------------ OB47 the spore clouds
## "clouds": [[x, y, r, flag], ...]: a purple haze; inside it he moves slower (the mud factor); Pilo's spark (the job "flag") clears it
class Spores extends V6.Base:
	var slowed := 0.0

	func _ready() -> void:
		z_index = 7
		add_to_group("v6_spores")

	func cleared(c: Array) -> bool:
		return c.size() > 3 and st().has(String(c[3]))

	func step(delta: float) -> void:
		var a: HeroBody = st().actor()
		if a == null:
			return
		for c in d.clouds:
			if not cleared(c) and Vector2(float(c[0]), float(c[1])).distance_to(a.global_position + Vector2(0, -60)) < float(c[2]):
				a.mud_k = Inventory.spore_slow(0.65)      # Q157: spore_ease
				a.mud = 1.0
				slowed += delta

	func _draw() -> void:
		var o := Vector2(float(d.x), float(d.y))
		for c in d.clouds:
			if cleared(c):
				continue
			var p := Vector2(float(c[0]), float(c[1])) - o
			for k in 5:
				var q := p + Vector2(sin(_t * 0.7 + k * 1.9), cos(_t * 0.5 + k * 2.3)) * float(c[2]) * 0.5
				KitArt.mid(self, "spores" if k % 2 == 0 else "smoke_low", q, float(c[2]) * 1.05, Color(1, 1, 1, 0.72), sin(_t * 0.3 + k) * 0.3, k % 2 == 1)


## ------------------------------------------------------------------------------------------------ S2 a fall down the shaft
## "x0".."x1": landing here after falling more than "drop" px costs "halves" (OB46 «افتادن به طبقهٔ پایین، −½ قلب»)
class FallHurt extends V6.Base:
	var falls := 0
	var _top := INF
	var _air := false

	func step(_delta: float) -> void:
		var a: HeroBody = st().actor()
		if a == null or a.swimming or a.climbing:
			_air = false
			_top = INF
			return
		if not a.is_on_floor():
			if not _air:
				_air = true
				_top = a.global_position.y
			_top = minf(_top, a.global_position.y)
			return
		if _air and a.global_position.x > float(d.x0) and a.global_position.x < float(d.x1) and a.global_position.y - _top > float(d.get("drop", 260.0)) and a.global_position.y > float(d.get("below", -INF)):
			falls += 1
			if not level.has_meta("soft_fall"):       # (TASK_49: Capling's perk)
				level.call("hurt", a.global_position.x, "fall", int(d.get("halves", 1)))
		_air = false
		_top = INF
