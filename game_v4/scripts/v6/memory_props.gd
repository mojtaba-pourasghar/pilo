class_name V6Memory
## TASK_50 (CH01_L7_PUZZLES_AND_SURVIVAL): level 7 «باغ پنهان؛ اتاق خاطره». Data-driven, PLACEHOLDER art (rule 10).
##   Night    v6_night    the dark and the grandfather's lantern: its light shrinks (oil), pickups / braziers give it back; in the
##                        dark for long (no light round him) half a heart every DARK_EVERY s, after a warning (H6: no flash)
##   Ember    v6_ember    a standing light: a brazier / the hub's old ember / fire sparks ("blink": it comes and goes)
##   Emblems  v6_emblems  three role sockets (STRIKE, GROW, SMALL) filled in a seeded order shown by the ceiling painting
##   Painting v6_painting the ceiling painting: seen in the lantern light; clear once it has been read
##   Waves    v6_waves    three waves of Murk echoes (4 / 6 / 8), rests between them; an echo in the light is freed
##   Chord    v6_chord    note stones, one for each member, that must all sound within a short time (L7-B / L8-B)
##   Memory   v6_memory   the wordless memory show after the waves

const FULL_R := 340.0        ## lantern light at a full oil
const LOW_R := 90.0          ## the little glow left when the oil is gone
const DARK_OIL := 0.12       ## below this the lantern is "out": he is in the dark
const DARK_EVERY := 2.0
const NIGHT_SHADER := """shader_type canvas_item;
uniform vec3 lights[10];
uniform int n = 0;
uniform float dark = 0.82;
varying vec2 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	float a = 1.0;
	for (int i = 0; i < 10; i++) {
		if (i >= n) { break; }
		a = min(a, smoothstep(lights[i].z * 0.62, lights[i].z * 1.18, distance(wp, lights[i].xy)));
	}
	COLOR = vec4(0.07, 0.08, 0.16, a * dark);
}"""


static func night_of(node: Node) -> Night:
	var l := node.get_tree().get_nodes_in_group("v6_night")
	return l[0] as Night if not l.is_empty() else null


## is the point in a light (the lantern, a brazier, an ember)? min_r: a light smaller than this does not count
static func lit(node: Node, at: Vector2, min_r := 0.0) -> bool:
	var n := night_of(node)
	if n == null or not n.dark_now():
		return true
	for q in n.lights:
		if q.z >= min_r and at.distance_to(Vector2(q.x, q.y)) <= q.z:
			return true
	return false


## ------------------------------------------------------------------------------------------------ the dark and the lantern
## "needs": the night begins (the lantern is lit), "until": the flag that brings the light back, "x0".."y1": where it is dark,
## "burn": seconds a full lantern lasts, "winds": [{x0,x1,y0,y1,shelters:[[x0,x1]]}] night wind (OB67: 30 % less light)
class Night extends V6.Base:
	var oil := 1.0
	var pollen := 0.0            ## Dustwing's light (s)
	var lights: Array = []       ## Vector3(x, y, r), this frame
	var dark_hits := 0
	var warned := 0
	var oils_used := 0           ## spare shop oil poured in
	var min_oil := 1.0           ## (tests)
	var _dark_t := 0.0
	var _quad: ColorRect
	var _mat: ShaderMaterial
	var _fade := 0.0

	func _ready() -> void:
		z_index = 60
		add_to_group("v6_night")
		var sh := Shader.new()
		sh.code = V6Memory.NIGHT_SHADER
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_quad = ColorRect.new()
		_quad.material = _mat
		_quad.show_behind_parent = true
		_quad.color = Color.WHITE
		_quad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_quad.position = Vector2(float(d.x0), float(d.y0)) - position
		_quad.size = Vector2(float(d.x1) - float(d.x0), float(d.y1) - float(d.y0))
		add_child(_quad)
		oil = float(st().flags.get("oil_left", 1.0))

	func dark_now() -> bool:
		return st().all_of(d.get("needs", [])) and not st().has(String(d.get("until", "never")))

	func windy_at(p: Vector2) -> bool:
		for w in d.get("winds", []):
			if not st().all_of(w.get("needs", [])):
				continue
			if p.x > float(w.x0) and p.x < float(w.x1) and p.y > float(w.y0) and p.y < float(w.y1):
				for s in w.get("shelters", []):
					if p.x > float(s[0]) and p.x < float(s[1]):
						return false
				return true
		return false

	func radius() -> float:
		var r := lerpf(V6Memory.LOW_R, V6Memory.FULL_R, clampf(oil, 0.0, 1.0))
		var a: HeroBody = st().actor()
		if a != null and windy_at(a.global_position):
			r *= 0.7
		for w in get_tree().get_nodes_in_group("v6_waves"):
			r /= float(w.call("shrink"))                  # Q157: the last wave presses on the lantern
		if pollen > 0.0:
			r = maxf(r, 520.0)
		return r

	func refill(k: float) -> void:
		oil = minf(1.0, oil + k)

	func step(delta: float) -> void:
		pollen = maxf(0.0, pollen - delta)
		var on := dark_now()
		_fade = move_toward(_fade, 1.0 if on else 0.0, delta * 0.8)
		_quad.visible = _fade > 0.0
		lights.clear()
		var a: HeroBody = st().actor()
		if a != null:
			var r := radius()
			var at := a.global_position + Vector2(0, -90)
			lights.append(Vector3(at.x, at.y, r))
		for e in get_tree().get_nodes_in_group("v6_ember"):
			var er := float(e.call("radius"))
			if er > 0.0 and lights.size() < 10 and (a == null or (e as Node2D).global_position.distance_to(a.global_position) < 1500.0):
				lights.append(Vector3((e as Node2D).global_position.x, (e as Node2D).global_position.y - 60.0, er))
		var arr: Array = []
		for i in 10:
			arr.append(lights[i] if i < lights.size() else Vector3.ZERO)
		_mat.set_shader_parameter("lights", arr)
		_mat.set_shader_parameter("n", lights.size())
		_mat.set_shader_parameter("dark", 0.82 * _fade)
		if not on or a == null:
			_dark_t = 0.0
			return
		if pollen <= 0.0:
			var k := 1.0
			for w in get_tree().get_nodes_in_group("v6_waves"):
				k = float(w.call("burn_k"))
			oil = maxf(0.0, oil - delta * k / float(d.get("burn", 100.0)))
		min_oil = minf(min_oil, oil)
		if oil <= 0.3 and bool(d.get("pour", true)) and Inventory.supply("lamp_oil") > 0:      # the spare oil from the shop pours itself in
			Inventory.use_supply("lamp_oil")
			oils_used += 1
			refill(0.7)
			level.say_queued(Strings.t("l7_say_oil_spare"), 2.0, "l7_say_oil_spare")
		var safe := oil > V6Memory.DARK_OIL
		if not safe:
			for q in lights.slice(1):                         # a standing light round him
				if (a.global_position + Vector2(0, -90)).distance_to(Vector2(q.x, q.y)) <= q.z:
					safe = true
		if safe:
			_dark_t = 0.0
			return
		if _dark_t == 0.0:
			warned += 1
			Snd.play("drown_pulse", -6.0)
			level.say_queued(Strings.t("l7_say_dark_warn"), 2.0, "l7_say_dark_warn")
		_dark_t += delta
		if _dark_t >= V6Memory.DARK_EVERY + 1.0:
			_dark_t = 0.001
			if level.call("hurt", a.global_position.x - a.facing * 10.0, "dark", 1):
				dark_hits += 1
			Snd.play("drown_pulse", -6.0)

	## the lantern's oil gauge and, in the dark, a dim rim round the view (never a flash: rule 18 / H6)
	func _draw() -> void:
		for w in d.get("winds", []):                          # the standing stones that break the wind (OB67)
			var gy := float(w.y1) - global_position.y
			for s in w.get("shelters", []):
				var x0 := float(s[0]) - global_position.x
				var x1 := float(s[1]) - global_position.x
				var n := maxi(1, int((x1 - x0) / 74.0))
				for i in n:
					KitArt.put(self, ["stones", "ch01_items/guardian_lair_side/stone_c", "ch01_items/guardian_lair_side/stone_d"][i % 3], Vector2(lerpf(x0, x1, (i + 0.5) / n), gy + 8), 136.0 + 12.0 * (i % 2), Color(0.8, 0.84, 1.0))
			for i in 6:
				var k := fposmod(_t * 0.45 + i * 0.17, 1.0)
				var from := Vector2(lerpf(float(w.x1), float(w.x0), k), float(w.y1) - 40.0 - i * 34.0) - global_position
				KitArt.mid(self, "wind", from, 40.0, Color(0.72, 0.78, 1.0, 0.6 * sin(k * PI)), 0.0, true)
		var a: HeroBody = st().actor()
		if a == null or not dark_now():
			return
		var p := a.global_position - global_position + Vector2(-40, -196)      # the oil left: a painted lamp and six drops
		KitArt.mid(self, "ch01_items/hidden_garden/lantern", p + Vector2(-8, 4), 40.0, Color(1, 1, 1, 1.0 if oil > V6Memory.DARK_OIL else 0.45))
		for i in 6:
			KitArt.mid(self, "gold_drop", p + Vector2(14 + i * 15, 4), 24.0, (Color.WHITE if oil > 0.3 else Color(1.0, 0.5, 0.4)) if i < oil * 6.0 else Color(0.3, 0.34, 0.45, 0.6))


## ------------------------------------------------------------------------------------------------ a standing light
## "r": its light; "blink": [on, off] seconds (fire sparks, "phase"); "needs": lit only then; "eternal": refills the lantern of
## the one standing by it while no wave runs; a brazier built by Tamrel is one with needs
class Ember extends V6.Base:
	var _k := 0.0

	func _ready() -> void:
		z_index = 61
		add_to_group("v6_ember")

	func on() -> bool:
		if not st().all_of(d.get("needs", [])):
			return false
		if d.has("blink"):
			var b: Array = d.blink
			return fposmod(V6Root.clock() + float(d.get("phase", 0.0)), float(b[0]) + float(b[1])) < float(b[0])
		return true

	func radius() -> float:
		var r := float(d.get("r", 180.0))
		if d.has("wave_r"):                               # the old ember shivers while a wave is up
			var w := get_tree().get_nodes_in_group("v6_waves")
			if not w.is_empty() and String(w[0].get("state")) == "wave":
				r = float(d.wave_r)
		return r * _k

	func step(delta: float) -> void:
		_k = move_toward(_k, 1.0 if on() else 0.0, delta * 2.5)
		if bool(d.get("refill", false)) and on() and near_actor(120.0, 160.0):
			var n := V6Memory.night_of(self)
			var w := get_tree().get_nodes_in_group("v6_waves")
			if n != null:
				n.refill(delta * (float(d.get("wave_refill", 0.12)) if not w.is_empty() and String(w[0].get("state")) == "wave" else 0.5))

	func _draw() -> void:
		if not st().all_of(d.get("needs", [])):
			return
		if d.has("blink"):                                    # fire sparks in the air
			for i in 7:
				var ang := _t * (1.3 + i * 0.17) + i * 2.1
				KitArt.mid(self, "spark", Vector2(cos(ang) * (26.0 + i * 5.0), -60.0 + sin(ang * 1.4) * 30.0), 20.0, Color(1, 1, 1, 0.25 + 0.75 * _k))
			return
		KitArt.put(self, "v3/dawn_kit_v3/28", Vector2(0, 8), 34.0, KitArt.tone(KitArt.world(level)))      # a stone bowl on its root feet
		KitArt.mid(self, "v3/l1_food_home_v3/04", Vector2(0, -36), 42.0, Color(0.8, 0.78, 0.86))
		if _k > 0.02:
			KitArt.glow(self, Vector2(0, -60), 100.0 * _k, Color(1.0, 0.68, 0.28, 0.75 * _k))
			for i in 3:
				KitArt.put(self, "v3/murkling_fx_v3/03", Vector2(-12 + i * 12, -44), (34.0 + 10.0 * sin(_t * 7.0 + i * 2.0)) * _k, Color(1.0, 0.72, 0.36, 0.95 * _k), i % 2 == 1)


## ------------------------------------------------------------------------------------------------ the three role sockets
## "sockets": [{"role": "strike"|"grow"|"small", "x", "y", "has": flag of its emblem (brought from a wing)}], "orders": seeded
## orders of the roles, "set": flag when all three stand, "read": the flag of the read painting. A role placed out of turn
## empties the sockets (with a readable line). STRIKE: a blow of the hammer on it. GROW: elder Verdlin beside him, standing
## still. SMALL: Pilo in his small form beside him, standing still.
class Emblems extends V6.Base:
	var order: Array = []
	var placed: Array = []
	var wrong := 0
	var progress := {}

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_emblems")
		add_to_group("v6_power")
		var orders: Array = d.orders
		var i := V6.seeded_index(Dev.env("KEY_SEED"), "l7_emblems", orders.size()) if Dev.env("KEY_SEED") != "" else randi() % orders.size()
		order = orders[i]
		_hook.call_deferred()

	func _hook() -> void:
		var h: HeroBody = level.get("hero")
		if h != null and not h.struck.is_connected(_on_struck):
			h.struck.connect(_on_struck)

	func socket(role: String) -> Dictionary:
		for s in d.sockets:
			if String(s.role) == role:
				return s
		return {}

	func at_of(s: Dictionary) -> Vector2:
		return Vector2(float(s.x), float(s.y))

	func ready_for(role: String) -> bool:
		return st().has(String(socket(role).has)) and not placed.has(role) and not st().has(String(d.set))

	func near(role: String, r := 90.0) -> bool:
		var a: HeroBody = st().actor()
		var s := socket(role)
		return a != null and st().actor_id() == "hero" and absf(a.global_position.x - float(s.x)) < r and absf(a.global_position.y - float(s.y)) < 140.0

	func _on_struck(at: Vector2) -> void:
		if not ready_for("strike") or st().actor_id() != "hero":
			return
		var s := socket("strike")
		if near("strike", 120.0) or (absf(at.x - float(s.x)) < 110.0 and absf(at.y - float(s.y)) < 200.0):
			place("strike")

	## step 130: Verdlin / Pilo is called to its socket and wakes the emblem with its own power
	func call_open(key: String) -> bool:
		return ready_for(key)

	func power_by(who: String, body: HeroBody) -> bool:
		var role: String = {"verdlin": "grow", "pilo": "small"}.get(who, "")
		if role == "" or not ready_for(role) or body.global_position.distance_to(at_of(socket(role))) > 130.0:
			return false
		place(role)
		return true

	func companion_ok(role: String) -> bool:
		if st().party is PartyCall:
			return false
		var c: Companion = level.get("companion")
		if c == null:
			return false
		if role == "grow":
			return String(c.kind_id).begins_with("verdlin")
		return String(c.kind_id).begins_with("pilo") and c.current_form() == 1

	func place(role: String) -> void:
		if not ready_for(role):
			return
		if String(order[placed.size()]) != role:
			wrong += 1
			placed.clear()
			progress.clear()
			Snd.play("deny", -3.0)
			level.say_queued(Strings.t("l7_say_wrong_order"), 3.0, "l7_say_wrong_order%d" % wrong)
			return
		placed.append(role)
		Snd.play("piece_found", -4.0, 1.0 + 0.15 * placed.size())
		st().set_flag("placed_%d" % placed.size())
		if placed.size() >= 3:
			st().set_flag(String(d.set))
			level.say_queued(Strings.t("l7_say_roles_done"), 3.0, "l7_say_roles_done")

	func step(delta: float) -> void:
		if st().has(String(d.set)):
			if placed.size() < 3:                              # (resumed from a checkpoint: they stand)
				placed = order.duplicate()
			return
		var a: HeroBody = st().actor()
		for role in ["grow", "small"]:
			if ready_for(role) and near(role) and companion_ok(role) and a.is_on_floor() and absf(a.velocity.x) < 40.0:
				progress[role] = float(progress.get(role, 0.0)) + delta / 1.0
				if float(progress[role]) >= 1.0:
					progress[role] = 0.0
					place(role)
			else:
				progress[role] = 0.0

	static func icon(ci: CanvasItem, role: String, at: Vector2, col: Color, k := 1.0) -> void:
		var c := Color(1, 1, 1, col.a)
		match role:
			"strike":                                      # a hammer
				KitArt.mid(ci, "hammer", at, 44.0 * k, c)
			"grow":                                        # a leaf on its stem
				KitArt.mid(ci, "leaf", at, 40.0 * k, c)
			"small":                                       # a little paw
				KitArt.mid(ci, "paw", at, 46.0 * k, c)

	func _draw() -> void:
		var wd := KitArt.world(level)
		for s in d.sockets:
			var role := String(s.role)
			var p := at_of(s) - global_position
			if placed.has(role):
				KitArt.glow(self, p + Vector2(0, -80), 96.0, Color(1.0, 0.76, 0.35, 0.8))
			KitArt.box(self, wd, "pillar", Rect2(p + Vector2(-34, -62), Vector2(68, 70)))
			KitArt.mid(self, "v3/l1_pond_v3/05", p + Vector2(0, -82), 74.0, Color(1.2, 1.05, 0.8) if placed.has(role) else Color(0.7, 0.72, 0.84))
			V6Memory.Emblems.icon(self, role, p + Vector2(0, -82), Color(1, 1, 1, 1.0 if placed.has(role) else (0.85 if ready_for(role) else 0.4)))
			if float(progress.get(role, 0.0)) > 0.0:
				KitArt.progress(self, p + Vector2(0, -82), 48.0, float(progress[role]))
			elif ready_for(role) and near(role, 200.0):
				V6.marker(self, p + Vector2(0, -146), _t)


## ------------------------------------------------------------------------------------------------ the ceiling painting
## shows the order of the roles: dim until light falls on it, only fragments by the lantern, whole once "read" is set
class Painting extends V6.Base:
	func _ready() -> void:
		z_index = 62
		add_to_group("v6_painting")

	func _draw() -> void:
		var em := get_tree().get_nodes_in_group("v6_emblems")
		if em.is_empty():
			return
		var read := st().has(String(d.get("read", "order_read")))
		var shown := read or V6Memory.lit(self, global_position, 260.0)
		KitArt.fill(self, "board", Rect2(-176, -66, 352, 132), Color(0.86, 0.8, 0.82) if shown else Color(0.3, 0.3, 0.4, 0.75))
		if not shown:
			return
		for i in 3:
			var a := 1.0 if read else clampf(0.2 + 0.5 * sin(_t * 1.6 + i * 2.1), 0.05, 0.7)    # fragments, one after another
			V6Memory.Emblems.icon(self, String(em[0].order[i]), Vector2(-100.0 + i * 100.0, 0), Color(1, 1, 1, a), 1.4)
			if read and i < 2:
				KitArt.mid(self, "arrow_right", Vector2(-50.0 + i * 100.0, 0), 26.0)


## ------------------------------------------------------------------------------------------------ the echo waves
## "needs", "x0".."x1": the hall; "waves": [{"n": 4, "sides": [-1]} ...], "secs", "rest", "flag": done; "speed" px/s.
## Each finished wave sets "<flag>_<k>" (a checkpoint: a defeat does not repeat it) and fills the lantern.
class Waves extends V6.Base:
	var state := "idle"        ## idle | wave | rest | done
	var k := 0                 ## the wave that runs or comes next
	var t := 0.0
	var echoes: Array = []     ## {"rig", "pos", "lit", "speed", "stun", "gone"}
	var freed := 0
	var hits := 0
	var rings := 0             ## the bell
	var bell_cool := 0.0
	var flanked := 0           ## flankers that have come (tests)
	var cues := 0              ## warnings given before a wave or a flanker (rule 21)
	var hit_log: Array = []    ## (tests) "wave:side:lit" of the echoes that reached him
	var _spawned := 0
	var _times: Array = []     ## the seeded second of each spawn of this wave
	var _flank_t := -1.0       ## the second the flanker comes (-1: none)
	var _flank_side := 0       ## its side, fixed when it is announced
	var _cued := false
	var _rng := RandomNumberGenerator.new()
	var _ring_t := 0.0
	var _ring_at := Vector2.ZERO

	func _ready() -> void:
		z_index = 63
		add_to_group("v6_waves")
		_rng.seed = V6.seeded_index(Dev.env("KEY_SEED"), "l7_waves", 1000003) if Dev.env("KEY_SEED") != "" else randi()
		_hook.call_deferred()

	## Q157: every brazier that was never built leaves that side to the lantern, which burns harder ("dark_burn" each)
	func burn_k() -> float:
		if state != "wave":
			return 1.0
		return 1.0 + float(d.get("dark_burn", 0.0)) * missing()

	func missing() -> int:
		var n := 0
		for f in d.get("braziers", []):
			if not st().has(String(f)):
				n += 1
		return n

	func _wave_d() -> Dictionary:
		return (d.waves as Array)[mini(k, count() - 1)]

	func shrink() -> float:
		return float((d.waves as Array)[k].get("shrink", 1.0)) if state == "wave" and k < count() else 1.0

	func _hook() -> void:
		var h: HeroBody = level.get("hero")
		if h != null and not h.struck.is_connected(_on_struck):
			h.struck.connect(_on_struck)

	func _on_struck(_at: Vector2) -> void:     # a blow of the hammer rings the bell hung on the lantern
		if st().actor_id() == "hero":
			ring()

	func count() -> int:
		return (d.waves as Array).size()

	func start_allowed() -> bool:
		var a: HeroBody = st().actor()
		return a != null and st().all_of(d.get("needs", [])) and st().actor_id() == "hero" \
			and a.global_position.x > float(d.start0) and a.global_position.x < float(d.start1) and absf(a.global_position.y - float(d.y)) < 80.0

	## the bell (its own HUD button): echoes near him dry up for 2 s
	func ring() -> bool:
		if bell_cool > 0.0 or state != "wave" or Inventory.tool_level("lantern_bell") <= 0:
			return false
		var a: HeroBody = st().actor()
		if a == null:
			return false
		bell_cool = float(_wave_d().get("bell_cool", 6.0))
		rings += 1
		_ring_t = 0.5
		_ring_at = a.global_position + Vector2(0, -90)
		Snd.play("dew", -2.0, 0.5)
		for e in echoes:
			if (e.pos as Vector2).distance_to(_ring_at) < 420.0 and float(e.gone) <= 0.0:
				e.stun = 2.0
				e.lit = float(e.lit) + float(_wave_d().get("bell_lit", 0.8))       # dried: part of the freeing is done
				if float(e.lit) >= float(e.free):
					e.gone = 0.01
					freed += 1
					Snd.play("boss_free", -16.0, 1.6)
		return true

	func step(delta: float) -> void:
		bell_cool = maxf(0.0, bell_cool - delta)
		_ring_t = maxf(0.0, _ring_t - delta)
		var flag := String(d.flag)
		if state == "done":
			_move(delta)
			return
		if st().has(flag):
			state = "done"
			return
		while k < count() and st().has("%s_%d" % [flag, k + 1]):
			k += 1
		match state:
			"idle":
				if start_allowed():
					state = "rest"
					t = float(d.get("prep", 5.0))
					_cued = false
					var k_start := String(d.get("say_start", "l7_say_waves_start"))
					level.say_queued(Strings.t(k_start), 3.0, k_start)
					if missing() > 0:
						var k_dark := String(d.get("say_missing", "l7_say_no_brazier"))
						level.say_queued(Strings.t(k_dark), 3.0, k_dark)
			"rest":
				t -= delta
				if t <= 3.0 and not _cued:          # rule 21: every wave is announced, by ear and by eye
					_cued = true
					cues += 1
					Snd.play("tele_push", -8.0, 0.55)
				if t <= 0.0:
					_begin()
			"wave":
				t += delta
				var w: Dictionary = d.waves[k]
				var secs := float(d.get("secs", 30.0))
				while _spawned < _times.size() and t >= float(_times[_spawned]):
					_spawn(w, _spawned)
					_spawned += 1
				if _flank_t >= 0.0 and _flank_side == 0 and t >= _flank_t - 1.2:       # announced 1.2 s ahead, on the side behind him
					var a: HeroBody = st().actor()
					_flank_side = -1 if a == null or a.facing > 0.0 else 1
					cues += 1
					Snd.play("tele_push", -6.0, 0.8)
				if _flank_t >= 0.0 and t >= _flank_t:
					_flank(w)
					_flank_t = -1.0
				_move(delta)
				if t >= secs:
					_end_wave()

	func _begin() -> void:
		state = "wave"
		t = 0.0
		_spawned = 0
		var w: Dictionary = d.waves[k]
		var span := float(d.get("secs", 30.0)) * 0.7
		var n := int(w.n)
		_times = []
		var group := int(w.get("group", 1))           # how many come together
		var groups := int(ceil(float(n) / float(group)))
		var at := 0.0
		for i in n:
			if i % group == 0:
				at = maxf(0.0, span * float(i / group) / float(groups) + _rng.randf_range(-0.8, 0.8))
			_times.append(at + 0.25 * float(i % group))
		_times.sort()
		_flank_t = float(d.get("secs", 30.0)) * _rng.randf_range(0.25, 0.75) if int(w.get("flank", 0)) > 0 else -1.0
		_flank_side = 0
		Snd.play("arena_in", -10.0)
		level.say_queued(Strings.t("l7_say_wave_%d" % (k + 1)), 2.6, "l7_say_wave_%d" % (k + 1))

	func _end_wave() -> void:
		for e in echoes:
			e.gone = maxf(float(e.gone), 0.01)
		k += 1
		var n := V6Memory.night_of(self)
		if n != null:
			n.refill(1.0)
		st().set_flag("%s_%d" % [String(d.flag), k])
		if k >= count():
			state = "done"
			st().set_flag(String(d.flag))
			level.say_queued(Strings.t("l7_say_waves_done"), 3.0, "l7_say_waves_done")
		else:
			state = "rest"
			t = float(d.get("rest", 10.0))
			_cued = false
			level.say_queued(Strings.t("l7_say_rest"), 2.6, "l7_say_rest%d" % k)

	func _spawn(w: Dictionary, i: int) -> void:
		var sides: Array = w.sides
		var side := int(sides[i % sides.size()])          # -1 left, 1 right, 0 from above
		var a: HeroBody = st().actor()
		var mid := a.global_position + Vector2(0, -90)
		var pos := Vector2(float(d.x0) if side < 0 else float(d.x1), float(d.y) - 90.0 - float((i * 37) % 60))
		if side == 0:
			pos = Vector2(clampf(mid.x + float((i * 131) % 300) - 150.0, float(d.x0), float(d.x1)), float(d.y) - 620.0)
		_add_echo(w, pos, false)

	## Q157: the one that goes round - it comes from behind him, straight at its full speed, not slowed by any light
	func _flank(w: Dictionary) -> void:
		var a: HeroBody = st().actor()
		if a == null:
			return
		var n := V6Memory.night_of(self)
		var far := (n.radius() if n != null else 260.0) + 40.0
		flanked += 1
		_add_echo(w, Vector2(a.global_position.x + float(_flank_side) * far, a.global_position.y - 90.0), true)

	func _add_echo(w: Dictionary, pos: Vector2, flank: bool) -> void:
		var rig := BlankRig.make("echo")
		add_child(rig)
		rig.global_position = pos
		echoes.append({"rig": rig, "pos": pos, "lit": 0.0, "stun": 0.0, "gone": 0.0, "flank": flank, "top": not flank and pos.y < float(d.y) - 300.0,
			"free": float(w.get("free", 1.6)), "slow": 1.0 if flank else float(w.get("slow", 0.55)), "drain": float(w.get("drain", 0.012)),
			"speed": float(w.get("speed", d.get("speed", 90.0)))})
		Snd.play("tele_push", -18.0, 0.45)

	func _move(delta: float) -> void:
		var a: HeroBody = st().actor()
		if a == null:
			return
		var mid := a.global_position + Vector2(0, -90)
		var n := V6Memory.night_of(self)
		for e in echoes.duplicate():
			var rig: BlankRig = e.rig
			if float(e.gone) > 0.0:                            # freed: it lifts and fades (never killed)
				e.gone = float(e.gone) + delta
				e.pos = (e.pos as Vector2) + Vector2(0, -90.0 * delta)
				rig.modulate.a = maxf(0.0, 1.0 - float(e.gone) / 0.9)
				if float(e.gone) >= 0.9:
					rig.queue_free()
					echoes.erase(e)
					continue
			else:
				var mine := false              # the lantern itself holds it (that costs oil)
				var standing := false          # a brazier / the old ember holds it (half as strong, and free)
				if n != null:
					for li in n.lights.size():
						var q: Vector3 = n.lights[li]
						if q.z >= (100.0 if li == 0 else 130.0) and (e.pos as Vector2).distance_to(Vector2(q.x, q.y)) <= q.z * 0.9:
							if li == 0:
								mine = true
							else:
								standing = true
				var inside := mine or standing
				e.stun = maxf(0.0, float(e.stun) - delta)
				rig.modulate.a = 0.55 if float(e.stun) > 0.0 else 1.0      # the bell dries it up: it goes pale
				if inside:
					var dry := float(e.stun) > 0.0
					e.lit = float(e.lit) + delta * ((1.0 if mine else 0.0) + (float(d.get("standing_k", 0.5)) if standing else 0.0)) * (1.5 if dry else 1.0)
					if n != null and n.dark_now() and mine and not dry:
						n.oil = maxf(0.0, n.oil - delta * float(e.drain))
					if float(e.lit) >= float(e.free):
						e.gone = 0.01
						freed += 1
						Snd.play("boss_free", -16.0, 1.6)
				if float(e.stun) <= 0.0:
					var to := mid - (e.pos as Vector2)
					e.pos = (e.pos as Vector2) + to.normalized() * float(e.speed) * (float(e.slow) if inside else 1.0) * delta
					if to.length() < 42.0 and float(e.gone) <= 0.0:
						if level.call("hurt", (e.pos as Vector2).x, "echo", 1):
							hits += 1
							hit_log.append("w%d %s lit=%.1f" % [k + 1, "flank" if e.flank else ("top" if e.top else "side"), e.lit])
							e.gone = 0.01
			rig.global_position = e.pos
			rig.facing = -1.0 if mid.x < (e.pos as Vector2).x else 1.0
			rig.pose = "run"
			rig.tick(delta, float(e.speed))

	func _draw() -> void:
		if _ring_t > 0.0:
			var r := 420.0 * (1.0 - _ring_t / 0.5)
			KitArt.mid(self, "swirl", _ring_at - global_position, r * 2.0 + 20.0, Color(1.0, 0.8, 0.45, minf(1.0, _ring_t * 2.0)), _t)
		var cam: HeroBody = st().actor()
		if cam != null:                                  # the sight cue: two purple eyes on the side they will come from
			var sides: Array = []
			if state == "rest" and _cued and k < count():
				sides = (d.waves as Array)[k].sides
			elif state == "wave" and _flank_side != 0 and _flank_t >= 0.0:
				sides = [_flank_side]
			for side in sides:
				var c := cam.global_position - global_position + Vector2(float(side) * 260.0, -130.0 if int(side) != 0 else -330.0)
				var g := 0.65 + 0.35 * sin(_t * 6.0)
				KitArt.mid(self, "smoke_low", c, 74.0, Color(1, 1, 1, g))
				for dx in [-14.0, 14.0]:
					KitArt.mid(self, "octo/eye_angry", c + Vector2(dx, 0), 20.0, Color(1.0, 0.75, 1.2, g), 0.0, dx > 0.0)
		if state == "wave" or state == "rest":
			var a: HeroBody = st().actor()
			if a != null:
				var at := a.global_position - global_position + Vector2(0, -224)
				for i in count():
					KitArt.mid(self, "ui/v4/i_star", at + Vector2((i - 1) * 26.0, 0), 24.0, Color.WHITE if i < k else Color(0.3, 0.32, 0.45, 0.85))


## ------------------------------------------------------------------------------------------------ simultaneous notes
## "stones": [{"x", "y", "by": "hero"|"companion"|"helper", "note": 0..2}], "window": seconds in which all must sound, "set".
## hero: a blow on his stone; companion: ✦ and "stay" leave one waiting on its stone, it sounds when his stone does; helper: the
## helper's job flag "<set>_box" (a music box) sounds its stone by itself.
class Chord extends V6.Base:
	var sounded := {}          ## stone index -> seconds it still rings
	var tries := 0

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_chord")
		_hook.call_deferred()

	func _hook() -> void:
		var h: HeroBody = level.get("hero")
		if h != null and not h.struck.is_connected(_on_struck):
			h.struck.connect(_on_struck)

	func _on_struck(at: Vector2) -> void:
		var stones: Array = d.stones
		for i in stones.size():
			var s: Dictionary = stones[i]
			if String(s.by) == "hero" and absf(at.x - float(s.x)) < 90.0 and absf(at.y - float(s.y)) < 200.0:
				sound(i)

	func sound(i: int) -> void:
		if st().has(String(d.set)):
			return
		sounded[i] = float(d.get("window", 2.0))
		tries += 1
		Snd.play("piece_found", -6.0, 0.9 + 0.2 * float((d.stones as Array)[i].get("note", i)))
		var stones: Array = d.stones
		for j in stones.size():                                # a companion left waiting on its stone answers
			if String(stones[j].by) == "companion" and companion_at(stones[j]):
				sounded[j] = float(d.get("window", 2.0))
			if String(stones[j].by) == "helper" and st().has(String(d.set) + "_box"):
				sounded[j] = float(d.get("window", 2.0))
		if sounded.size() >= stones.size():
			st().set_flag(String(d.set))

	func companion_at(s: Dictionary) -> bool:
		var c: Node2D = level.get("companion")
		return c != null and c.global_position.distance_to(Vector2(float(s.x), float(s.y))) < 110.0

	func step(delta: float) -> void:
		for i in sounded.keys():
			sounded[i] = float(sounded[i]) - delta
			if float(sounded[i]) <= 0.0 and not st().has(String(d.set)):
				sounded.erase(i)

	func _draw() -> void:
		var stones: Array = d.stones
		for i in stones.size():
			var p := Vector2(float(stones[i].x), float(stones[i].y)) - global_position
			KitArt.rune(self, p + Vector2(0, 8), 96.0, sounded.has(i) or st().has(String(d.set)), KitArt.world(level))


## ------------------------------------------------------------------------------------------------ the memory show
## "needs", "flag": set when it has played; four wordless pictures (placeholder shapes), one after another
class Memory extends V6.Base:
	var t := -1.0

	func _ready() -> void:
		z_index = 64
		add_to_group("v6_memory")

	func step(delta: float) -> void:
		if st().has(String(d.flag)):
			return
		if t < 0.0:
			if st().all_of(d.get("needs", [])) and near_actor(float(d.get("r", 260.0)), 200.0):
				t = 0.0
				Snd.play("dew", -2.0, 0.7)
			return
		t += delta
		if t >= float(d.get("secs", 8.0)):
			st().set_flag(String(d.flag))

	func _draw() -> void:
		if t < 0.0 or st().has(String(d.flag)):
			return
		var page := int(t / (float(d.get("secs", 8.0)) / 4.0))
		var a := clampf(minf(t, float(d.get("secs", 8.0)) - t) * 1.5, 0.0, 1.0)
		var c := Vector2(0, -330)
		V6Lull.vision(self, c, 420.0, _t, a)
		var ink := Color(0.92, 0.84, 0.72, a)
		if String(d.get("scene", "")) == "silver":                # L7-B: the young forest guardian comes nearer, picture by picture
			KitArt.put(self, "art_pass/named/antlerion", c + Vector2(84.0 - 26.0 * page, 96), 130.0 + 12.0 * page, Color(0.82, 0.9, 1.1, a), true)
			KitArt.put(self, "v3/l1_set_pieces_v3/00", c + Vector2(-104, 98), 150.0, Color(0.82, 0.88, 1.0, a))
			if page >= 2:
				KitArt.mid(self, "heart", c + Vector2(-10, -20), 30.0 + 10.0 * (page - 2), Color(1, 1, 1, a))
			return
		KitArt.put(self, "ch01_items/giant_tree/tree_door", c + Vector2(-96, 100), 176.0, ink)
		KitArt.put(self, "ch01_items/giant_tree/sapling_leafy", c + Vector2(70, 100), 50.0 + 34.0 * page, ink)     # the first heart set in its place, a tree grows
		var heart := c + Vector2(70, 40.0 - 22.0 * page)
		if page >= 3:
			KitArt.mid(self, "burst", heart, 130.0, Color(1.0, 0.85, 0.5, 0.9 * a), _t * 0.3)
		KitArt.mid(self, "heart", heart, 30.0 + 10.0 * page, Color(1, 1, 1, a))


## ------------------------------------------------------------------------------------------------ a flask of lamp oil
class Oil extends V6.Base:
	var taken := false

	func _ready() -> void:
		z_index = 62
		add_to_group("v6_oil")
		drop_to_floor.call_deferred()

	func step(_delta: float) -> void:
		var n := V6Memory.night_of(self)
		if taken or n == null or not near_actor(55.0, 120.0):
			return
		taken = true
		n.refill(float(d.get("k", 0.6)))
		Snd.play("dew", -4.0, 0.8)

	func _draw() -> void:
		if taken:
			return
		var y := -26.0 + sin(_t * 2.0) * 4.0
		if bool(d.get("spark", false)):                  # L7-B: a time spark (the new part's light), not a flask
			KitArt.glow(self, Vector2(0, y), 44.0, Color(0.6, 0.83, 0.9, 0.6))
			V6Lull.note_icon(self, "spark", Vector2(0, y), Color.WHITE, 1.1 + 0.1 * sin(_t * 4.0))
			return
		KitArt.glow(self, Vector2(0, y), 44.0, Color(0.97, 0.73, 0.33, 0.6))
		KitArt.mid(self, "potion", Vector2(0, y), 48.0, Color(1.0, 1.15, 0.28))
