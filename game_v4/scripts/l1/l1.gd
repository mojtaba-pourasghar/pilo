class_name L1
extends RefCounted
## TASK_24: the objects of level 1 (ch01_l1_a «دزدیدن تخم», ch01_l1_b «پیلو را نجات بده»), built from a level's data "props" of type l1_*.
## Every picture is a painted piece of art/l1/n (tools/pack_l1.py) standing on its (x, y) with its lowest opaque pixel (Props.bottom_pad):
## nothing floats. The level keeps the shared state in `level.l1` (egg, carried item, nest stage, berries, house stage ...).
##   l1_deco   {art, x, y, h, flip, sway, z}             a painted piece on the ground (foliage sways a little)
##   l1_bush   {x, y, art, h}                             a hiding bush: inside it (slowly) the hero is hidden from the guards
##   l1_guard  {x0, x1, y, speed, range}                  a smoke guard that patrols with a lamp cone; it sees a hero who is not hidden
##   l1_water  {x0, x1, y, floor}                         a pond: swimming (HeroBody._swim), bubbles, the painted surface
##   l1_fish   {x0, x1, y, speed}                         a smoke fish: a push, no harm
##   l1_algae  {x0, x1, y, h}                             sticky weed: slows the swimmer
##   l1_climb  {x, y0, y1, art}                           a hanging vine to climb (a finger resting climbs, a flick up jumps off)
##   l1_branch {x, y, w, art, flip}                       a painted branch that is a one-way platform
##   l1_bridge {x0, x1, y}                                the painted rope bridge (one-way)
##   l1_spring {x, y, power}                              the bounce mushroom
##   l1_egg    {x, y}                                     the island nest with the golden egg (A6)
##   l1_smoke  {x0, x1, y, speed}                         the chasing wall of smoke (A7), starts when the egg is taken
##   l1_item   {kind, x, y}                               sticks / moss / leaves to carry to the nest or the house
##   l1_nest   {x, y}                                     the nest to build in 4 steps (A8)

static var _cache := {}


static func tex(name: String) -> Texture2D:
	if not _cache.has(name):
		var path := "res://art/l1/n/%s.png" % name
		_cache[name] = load(path) if ResourceLoader.exists(path) else null
		if name.begins_with("smoke_") and _cache[name] != null:
			_cache[name] = _soften(_cache[name])
	return _cache[name]


## TASK_34 row 4: the smoke pieces are small (about 200 px) with an on/off alpha; drawn 3x larger their edges were pixel stairs.
## Down and back up with smooth filtering: a soft, feathered edge (it is smoke) at twice the size.
static func _soften(t: Texture2D) -> Texture2D:
	var im := t.get_image()
	if im == null:
		return t
	if im.is_compressed():
		im.decompress()
	var w := im.get_width()
	var h := im.get_height()
	im.resize(maxi(8, w / 4), maxi(8, h / 4), Image.INTERPOLATE_BILINEAR)
	im.resize(w * 2, h * 2, Image.INTERPOLATE_CUBIC)
	return ImageTexture.create_from_image(im)


## Loads every piece up front (the Compatibility renderer draws a texture loaded inside _draw white).
static func preload_all() -> void:
	var dir := DirAccess.open("res://art/l1/n")
	if dir == null:
		return
	for f in dir.get_files():
		if f.ends_with(".png"):
			tex(f.get_basename())
		elif f.ends_with(".png.import"):
			tex(f.trim_suffix(".png.import"))


## A Sprite2D showing `name`, `h` px tall, its lowest opaque pixel on the origin (bottom centre).
## TASK_34 row 2 / rule 17: a wooden post (a peeled bark pole) from `top` (local to `parent`) straight down to the ground under it,
## with a little moss at its foot: what holds up a beam, a branch platform or a hoist. Drawn behind its parent.
static func post(parent: Node2D, level: Node, top: Vector2, thick := 46.0) -> Sprite2D:
	var g := parent.global_position + top
	var floor_y: float = level.floor_below(g.x, g.y + 4.0) if level != null and level.has_method("floor_below") else INF
	if floor_y == INF:
		return null
	var t := tex("log_bark")
	if t == null:
		return null
	var len := floor_y - g.y + 18.0                     # a little into the ground
	var sp := Sprite2D.new()
	sp.texture = t
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.centered = false
	sp.rotation = PI * 0.5
	sp.scale = Vector2(len / float(t.get_width()), thick / float(t.get_height()))
	sp.position = top + Vector2(thick * 0.5, 0.0)
	sp.z_index = -1
	sp.modulate = Color(0.86, 0.8, 0.74)
	parent.add_child(sp)
	var m := tex("moss_pile")
	if m != null:
		var ms := Sprite2D.new()
		ms.texture = m
		var k := (thick * 2.0) / float(m.get_width())
		ms.scale = Vector2(k, k)
		ms.centered = false
		ms.offset = Vector2(-m.get_width() * 0.5, -m.get_height() + float(Props.bottom_pad(m)))
		ms.position = top + Vector2(0.0, floor_y - g.y + 6.0)
		ms.z_index = 0
		parent.add_child(ms)
	return sp


static func sprite(parent: Node, name: String, h: float, flip := false) -> Sprite2D:
	var sp := Sprite2D.new()
	var t := tex(name)
	sp.texture = t
	sp.centered = false
	if t != null:
		var s := h / float(t.get_height())
		sp.scale = Vector2(-s if flip else s, s)
		sp.offset = Vector2(-t.get_width() * 0.5, -t.get_height() + float(Props.bottom_pad(t)))
	parent.add_child(sp)
	return sp


static func hero_of(n: Node) -> HeroBody:
	return n.get_tree().get_first_node_in_group("hero") as HeroBody


static var _grey: Shader


## Takes the colour out of a sprite (keeps its tint/modulate): decorations in the grey forest.
static func grey_shader() -> Shader:
	if _grey == null:
		_grey = Shader.new()
		_grey.code = """shader_type canvas_item;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float g = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(mix(c.rgb, vec3(g), 0.82), c.a) * tint;
}
"""
	return _grey


## The angle of the ground run under a point (rad; 0 when flat or unknown).
static func slope_at(level: Node, at: Vector2) -> float:
	if level == null or level.get("data") == null:
		return 0.0
	var best := 1e9
	var ang := 0.0
	for r in level.data.get("ground", []):
		var pts: Array = r.pts if r is Dictionary else r
		for i in pts.size() - 1:
			var a := Vector2(pts[i][0], pts[i][1])
			var b := Vector2(pts[i + 1][0], pts[i + 1][1])
			if at.x >= a.x and at.x <= b.x and b.x > a.x:
				var y := lerpf(a.y, b.y, (at.x - a.x) / (b.x - a.x))
				if absf(y - at.y) < best:
					best = absf(y - at.y)
					ang = (b - a).angle()
	return ang


static func make(d: Dictionary, level: Node) -> Node2D:
	var n: Node2D
	match String(d.type):
		"l1_deco":
			n = Deco.new()
		"l1_bush":
			n = Bush.new()
		"l1_guard":
			n = Guard.new()
		"l1_chaser":
			n = Chaser.new()
		"l1_lshroom":
			n = LightShroom.new()
		"l1_water":
			n = Water.new()
		"l1_fish":
			n = L1W.Fish.new()                       # TASK_38 row 5: the fierce pond fish (V5-12 art)
		"l1_reed":
			n = L1W.Reed.new()
		"l1_airpocket":
			n = L1W.AirPocket.new()
		"l1_algae":
			n = Algae.new()
		"l1_climb":
			n = Climb.new()
		"l1_branch":
			n = Branch.new()
		"l1_bridge":
			n = Bridge.new()
		"l1_spring":
			n = Spring.new()
		"l1_egg":
			n = Egg.new()
		"l1_smoke":
			n = SmokeWall.new()
		"l1_item":
			n = Item.new()
		"l1_nest":
			n = Nest.new()
		"l1_sidemark":
			n = L1W.SideMark.new()
		_:
			n = L1B.make(d, level)
			if n == null:
				n = L1S.make(d, level)
				if n == null:
					n = L1P.make(d, level)
			if n == null:
				n = L1Bl.make(d, level)
			if n == null:
				n = L1O.make(d, level)                   # TASK_40 row 4: the octopus of the lair
			if n == null:
				n = L1K2.make(d, level)                  # TASK_40 row 5: the carved stone, the arches, the three spaces of key 2                  # TASK_40 row 3: the hollow log with the light blade, its keeper, the bell mushroom
			if n == null:
				n = L1K.make(d, level)                   # TASK_38 r9-10 / TASK_40 r6: the cage keeper, mirrors, tablet, cage keys
			if n == null:
				push_warning("unknown l1 prop " + String(d.type))
				return null
			return n
	n.set("d", d)
	n.set("level", level)
	n.position = Vector2(float(d.get("x", d.get("x0", 0.0))), float(d.get("y", 0.0)))
	return n


# ------------------------------------------------------------------------------------------------ deco
class Deco extends Node2D:
	const SOLID_ARTS := ["stone_a", "stone_b"]
	var d: Dictionary
	var level: Node
	var _sp: Sprite2D
	var _t := 0.0
	var _sway := 0.0
	var _lean := 0.0

	func _ready() -> void:
		z_index = int(d.get("z", -1))
		_sp = L1.sprite(self, String(d.art), float(d.h), bool(d.get("flip", false)))
		if d.has("tint"):
			var tn: Array = d.tint
			_sp.modulate = Color(float(tn[0]), float(tn[1]), float(tn[2]))
		# one palette per scene (row 13): in the grey forest and the cage cave nothing keeps its colour
		if level != null and level.has_method("zone_env") and String(level.call("zone_env", position.x)) in ["l1_grey", "l1_cage"]:
			var gm := ShaderMaterial.new()
			gm.shader = L1.grey_shader()
			_sp.material = gm
		_sway = float(d.get("sway", 0.0))
		# a small thing on a slope leans with the ground, so its flat foot never sticks out of the hill
		if not bool(d.get("raw", false)) and float(d.h) <= 200.0:
			_lean = L1.slope_at(level, position)
			_sp.rotation = _lean
			_sp.position.y += absf(_lean) * 14.0
		_sp.position.y += float(d.get("dy", 0.0))          # contact_check: sink a thing that stands a little high on uneven ground
		_t = randf() * 6.0
		set_physics_process(false)
		if _sway <= 0.0:
			set_process(false)
		# TASK_30 row 10: a rock is an OBSTACLE whose collision follows the visible top edge of the picture (the leaves on top too)
		# TASK_34 row 1 / rule 17: only a real STONE is solid (rock_a/b/c/s are ferns, bushes and mushrooms: the hero passes through them)
		if String(d.get("art", "")) in SOLID_ARTS and not bool(d.get("raw", false)) and float(d.h) >= 80.0 and bool(d.get("solid", true)):
			_make_solid()

	var top_left := Vector2.ZERO        ## the highest points of the rock's top edge at its two ends (the hero pulls himself up there)
	var top_right := Vector2.ZERO
	var solid_poly := PackedVector2Array()

	func _make_solid() -> void:
		var t := _sp.texture
		if t == null:
			return
		var img := t.get_image()
		if img == null:
			return
		if img.is_compressed():
			img.decompress()
		var w := img.get_width()
		var h := img.get_height()
		var tops: Array = []
		var steps := 14
		for i in steps + 1:
			var px := clampi(int(float(i) / steps * (w - 1)), 0, w - 1)
			var ty := -1
			for y in h - 4:
				if img.get_pixel(px, y).a > 0.5 and img.get_pixel(px, y + 2).a > 0.5 and img.get_pixel(px, y + 4).a > 0.5:
					ty = y
					break
			if ty >= 0:
				tops.append(Vector2(px, ty))
		if tops.size() < 3:
			return
		var xf := _sp.transform
		var poly := PackedVector2Array()
		for q in tops:
			poly.append(xf * (_sp.offset + q))
		if poly[0].x > poly[poly.size() - 1].x:
			poly.reverse()
		top_left = poly[0]
		top_right = poly[poly.size() - 1]
		var base_y := maxf(poly[0].y, poly[poly.size() - 1].y) + 400.0
		var low := (xf * (_sp.offset + Vector2(0, h))).y + 30.0
		base_y = maxf(low, poly[0].y + 60.0)
		poly.append(Vector2(poly[poly.size() - 1].x, base_y))
		poly.append(Vector2(poly[0].x, base_y))
		solid_poly = poly
		var body := StaticBody2D.new()
		var col := CollisionPolygon2D.new()
		col.polygon = poly
		body.add_child(col)
		add_child(body)
		set_physics_process(true)

	var _hero: HeroBody

	## The pull over the edge: in the air, against the side of the rock, with the feet just under the top edge -> he is lifted onto the top.
	func _physics_process(_delta: float) -> void:
		if solid_poly.is_empty():
			return
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		var hp := _hero.global_position - global_position
		if _hero.is_on_floor() or not _hero.is_on_wall() or _hero.velocity.y < -420.0 or _hero.climbing or _hero.swimming:
			return
		for e in [top_left, top_right]:
			var dx: float = hp.x - e.x
			var inside_side: bool = (e == top_left and dx < 0.0 and dx > -70.0) or (e == top_right and dx > 0.0 and dx < 70.0)
			if inside_side and hp.y > e.y + 4.0 and hp.y < e.y + 75.0:
				var dir := 1.0 if e == top_left else -1.0
				_hero.global_position = global_position + Vector2(e.x + dir * 34.0, e.y - 2.0)
				_hero.velocity = Vector2(dir * 90.0, 0.0)
				_hero.facing = dir
				_hero.mantle_t = HeroBody.MANTLE_TIME
				return

	func _process(delta: float) -> void:
		_t += delta
		_sp.rotation = _lean + sin(_t * 0.9) * 0.012 * _sway
		_sp.skew = sin(_t * 1.3 + 1.0) * 0.015 * _sway


# ------------------------------------------------------------------------------------------------ bush (hiding place)
class Bush extends Node2D:
	var d: Dictionary
	var level: Node
	var _sp: Sprite2D                 ## the whole bush (no one inside)
	var _back: Sprite2D               ## TASK_37 row 4 (V5-7 art): the back of the bush with its round hollow - BEHIND the hero
	var _front: Sprite2D              ## the short wavy front - IN FRONT of the hero: it covers his legs and body, his head shows over the dip
	var half_w := 90.0
	var _t := 0.0
	var _hero: HeroBody
	var _posed := false
	var _base_sx := 1.0
	var _hid_k := 0.0
	var _petal_t := 0.0

	func _ready() -> void:
		z_index = 9
		add_to_group("l1_bush")
		var h := float(d.get("h", 230.0))
		if L1.tex("hide_bush_full") != null:
			h *= 1.12                                    # (the V5 bush has stones at its foot: a little taller to keep the same leafy size)
			_sp = L1.sprite(self, "hide_bush_full", h)
			var k := _sp.scale.y
			_back = L1.sprite(self, "hide_bush_back", h * 512.0 / 518.0)
			_back.z_as_relative = false
			_back.z_index = 3                            # (absolute: under the hero, who is at 5)
			_back.modulate.a = 0.0
			_front = L1.sprite(self, "hide_bush_front", k * 338.0)
			_front.z_as_relative = false
			_front.z_index = 70                          # (absolute: over every part of the hero's puppet, whose parts go up to ~5 + 54)
			_front.modulate.a = 0.0
		else:
			_sp = L1.sprite(self, String(d.get("art", "bush_a")), h)
		_base_sx = _sp.scale.x
		half_w = _sp.texture.get_width() * _sp.scale.x * 0.5 * (0.8 if _back != null else 0.62)      # (the V5 bush is leafy almost to its sides)
		_t = randf() * 6.0

	func inside(p: Vector2) -> bool:
		return absf(p.x - global_position.x) < half_w and p.y > global_position.y - 260.0 and p.y < global_position.y + 40.0

	func _process(delta: float) -> void:
		_t += delta
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		var hid := inside(_hero.global_position) and _hero.unseen
		_hid_k = move_toward(_hid_k, 1.0 if hid else 0.0, delta * 5.0)
		var shake := sin(_t * 17.0) * 0.02 * _hid_k
		_sp.skew = sin(_t * 1.2) * 0.012 + shake
		_sp.scale.x = _base_sx * (1.0 + 0.012 * sin(_t * 23.0) * _hid_k)
		if _back == null:
			_sp.modulate.a = lerpf(0.96, 0.72, _hid_k)
			return
		# the whole bush gives way to its two layers while he is in it: the back behind him, the front before him (no see-through)
		_sp.modulate.a = 1.0 - _hid_k
		_back.modulate.a = _hid_k
		_front.modulate.a = _hid_k
		_back.skew = sin(_t * 1.2) * 0.012 + shake * 0.6
		_front.skew = sin(_t * 1.3) * 0.014 + shake
		_front.scale.x = _sp.scale.x
		if hid:                                           # leaves and a petal drop while he moves in it
			_petal_t -= delta
			if _petal_t <= 0.0:
				_petal_t = randf_range(0.5, 1.1)
				_petal()

	func _petal() -> void:
		var p := Sprite2D.new()
		p.texture = BowShot._soft_dot()
		var cols := [Color(1.0, 0.78, 0.2), Color(1.0, 0.5, 0.15), Color(0.35, 0.65, 1.0), Color(0.45, 0.75, 0.3)]
		p.modulate = cols[randi() % cols.size()]
		p.scale = Vector2(0.09, 0.06)
		p.z_index = 2
		p.position = Vector2(randf_range(-half_w, half_w) * 0.8, -float(d.get("h", 230.0)) * randf_range(0.45, 0.8))
		add_child(p)
		var tw := p.create_tween()
		tw.tween_property(p, "position", p.position + Vector2(randf_range(-30, 30), float(d.get("h", 230.0)) * 0.5), 1.4)
		tw.parallel().tween_property(p, "rotation", randf_range(-3.0, 3.0), 1.4)
		tw.parallel().tween_property(p, "modulate:a", 0.0, 1.4).set_ease(Tween.EASE_IN)
		tw.tween_callback(p.queue_free)


# ------------------------------------------------------------------------------------------------ guard (smoke guard with a lamp cone)
## TASK_32 / Q79: a smoke guard that really RUNS after the hero once he carries the egg into the garden. Three seconds of confusion when he
## hides (a bush, the spread cloak) or stands in the light of a light mushroom; it cannot follow up the spring mushroom's branch (he is above
## it: it gives up and mills about below). Caught = the return bubble (level 1 costs no hearts), then it starts again far behind.
class Chaser extends Node2D:
	var d: Dictionary
	var level: Node
	var _body: CreatureRig
	var _hero: HeroBody
	var _on := false
	var _stun := 0.0
	var _t := 0.0
	var _q: Label
	var _glow: Sprite2D
	var facing := 1.0
	const SPEED := 360.0

	func _ready() -> void:
		z_index = 4
		visible = false
		add_to_group("l1_chaser")
		_body = CreatureRig.make("guardian")
		_body.scale = Vector2(0.44, 0.44)
		_body.position.y = 4.0
		_body.modulate = Color(0.62, 0.42, 0.9)
		add_child(_body)
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		_glow.modulate = Color(0.6, 0.3, 1.0, 0.45)
		_glow.scale = Vector2(2.6, 2.2)
		_glow.position = Vector2(0, -90)
		_glow.z_index = -1
		add_child(_glow)
		_q = Label.new()
		_q.text = Strings.t("l1_q")
		_q.add_theme_font_size_override("font_size", 64)
		_q.add_theme_color_override("font_color", Color("e7c8ff"))
		_q.add_theme_constant_override("outline_size", 8)
		_q.add_theme_color_override("font_outline_color", Color("3a1d5a"))
		_q.position = Vector2(-20, -290)
		_q.visible = false
		_q.z_index = 6
		add_child(_q)

	func stun(sec: float) -> void:
		if _stun <= 0.0:
			Snd.play("dew", -5.0, 0.6)
		_stun = maxf(_stun, sec)

	func _start() -> void:
		_on = true
		visible = true
		position = Vector2(_hero.global_position.x - float(d.get("lead", 520.0)), 0.0)
		position.y = float(level.call("snap_y", position.x, float(d.y)))
		level.call("_banner", Strings.t("a_line_chase"))
		level.call("l1_goal", "a_goal_nest")
		level.get("cam").call("shake", 4.0)

	func _process(delta: float) -> void:
		_t += delta
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if not bool(level.l1.get("egg", false)) or bool(level.get("_finished")):
			return
		if not _on:
			if _hero.global_position.x > float(d.x) and _hero.egg:
				_start()
			return
		if int(level.l1.get("nest", 0)) >= 4:
			visible = false                                   # the egg is safe: the smoke thins out
			return
		var dx := _hero.global_position.x - global_position.x
		var above := _hero.global_position.y < global_position.y - 260.0       # up on the branches: out of its reach
		_stun = maxf(0.0, _stun - delta)
		if absf(dx) < 380.0 and _hero.unseen and _stun <= 0.0:
			stun(3.0)                                          # a bush / the cloak: it loses him
		var rescuing: bool = bool(level.get("_rescuing"))
		var v := SPEED
		if _stun > 0.0 or above or rescuing:
			v = 40.0 if _stun > 0.0 else 0.0
		if absf(dx) > 40.0:
			facing = signf(dx)
		var nx := global_position.x + signf(dx) * v * delta
		global_position.x = nx
		global_position.y = move_toward(global_position.y, float(level.call("snap_y", nx, global_position.y)), 900.0 * delta)
		_body.speed = v
		_body.mood = "idle" if (v < 100.0) else "walk"
		_body.scale = Vector2(0.44 * facing, 0.44)
		_body.modulate = Color(0.55, 0.7, 1.0) if _stun > 0.0 else Color(0.62, 0.42, 0.9)
		_body.tick(delta)
		_q.visible = _stun > 0.0
		_glow.modulate.a = 0.2 if _stun > 0.0 else 0.45 + 0.1 * sin(_t * 6.0)
		if not rescuing and not above and _stun <= 0.0 and absf(dx) < 70.0 and absf(_hero.global_position.y - global_position.y) < 150.0:
			level.l1["chase_respawn"] = Vector2(float(d.x) + 120.0, float(d.y))
			level.call("rescue", "chase")
			position.x = float(d.x) - float(d.get("lead", 520.0))
			stun(1.5)


## A mushroom with a light: standing in its glow confuses the chasing smoke guard (3 seconds), once in a while.
class LightShroom extends Node2D:
	var d: Dictionary
	var level: Node
	var _sp: Sprite2D
	var _glow: Sprite2D
	var _hero: HeroBody
	var _cool := 0.0
	var _t := 0.0

	func _ready() -> void:
		z_index = 2
		_sp = L1.sprite(self, "mush_blue_on", float(d.get("h", 170.0)))
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		_glow.modulate = Color(0.32, 0.55, 0.95, 0.34)           # (rule 18: a blue light, not a white cloud)
		_glow.scale = Vector2(3.0, 2.2)
		_glow.position = Vector2(0, -90)
		add_child(_glow)

	func _process(delta: float) -> void:
		_t += delta
		_cool = maxf(0.0, _cool - delta)
		_glow.modulate.a = lerpf(_glow.modulate.a, 0.25 if _cool > 0.0 else 0.34 + 0.08 * sin(_t * 2.5), 0.1)
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if _cool <= 0.0 and absf(_hero.global_position.x - global_position.x) < 180.0:
			for c in get_tree().get_nodes_in_group("l1_chaser"):
				if c.visible and absf(c.global_position.x - global_position.x) < 520.0:
					c.call("stun", 3.0)
					_cool = 6.0
					_glow.modulate.a = 1.0
					Snd.play("dew", -2.0, 1.4)


class Guard extends Node2D:
	var d: Dictionary
	var level: Node
	var facing := 1.0
	var _x0 := 0.0
	var _x1 := 0.0
	var _speed := 70.0
	var _range := 430.0
	var _wait := 0.0
	var _body: CreatureRig
	const BODY_SIZE := 0.40             ## rig px -> world px (about 170 px tall)
	var _cone: Sprite2D
	var _mark: Sprite2D
	var _q: Label
	var _t := 0.0
	var _seen_t := 0.0
	var _hero: HeroBody
	var alerted := false
	var _home := 0.0
	var _blind := 0.0

	func _ready() -> void:
		add_to_group("l1_guard")
		z_index = 3
		_x0 = float(d.x0)
		_x1 = float(d.x1)
		_home = position.x
		_speed = float(d.get("speed", 70.0))
		_range = float(d.get("range", 430.0))
		facing = float(d.get("facing", 1.0))
		_body = CreatureRig.make("guardian")
		_body.scale = Vector2(BODY_SIZE * facing, BODY_SIZE)
		_body.position.y = 4.0                    # its feet stand in the grass
		add_child(_body)
		_cone = Sprite2D.new()
		_cone.texture = L1.tex("lamp_cone")
		_cone.centered = false
		_cone.z_index = -1                       # Q49-2: behind the hero (guard 3 -1 = 2 < hero 5)
		var ct := _cone.texture
		if ct != null:
			var s := _range / float(ct.get_width())
			_cone.scale = Vector2(s, s)
			_cone.offset = Vector2(0, -ct.get_height() * 0.5)
		var dark: bool = String(level.call("zone_env", position.x)) in ["l1_cage", "l1_trunk"]
		_cone.modulate = Color(0.74, 0.5, 1.0) if dark else Color(1.0, 0.82, 0.36)      # Q50: warm light by day, violet in the dark
		var glow := CanvasItemMaterial.new()
		glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD          # light adds; a golden light keeps the blue low, so the
		_cone.material = glow                                        # wedge shows on grass, leaves and the bright sky alike
		_cone.position = Vector2(56.0 * facing, -90.0)
		add_child(_cone)
		_mark = Sprite2D.new()
		_mark.texture = L1.tex("alert_mark")
		_mark.centered = false
		_mark.visible = false
		var mt := _mark.texture
		if mt != null:
			var ms := 90.0 / float(mt.get_height())
			_mark.scale = Vector2(ms, ms)
			_mark.offset = Vector2(-mt.get_width() * 0.5, -mt.get_height())
		_mark.position = Vector2(0, -200)
		_mark.z_index = 6
		add_child(_mark)
		_q = Label.new()
		_q.text = Strings.t("l1_q")
		_q.add_theme_font_size_override("font_size", 64)
		_q.add_theme_color_override("font_color", Color("e7c8ff"))
		_q.add_theme_constant_override("outline_size", 8)
		_q.add_theme_color_override("font_outline_color", Color("3a1d5a"))
		_q.position = Vector2(-20, -290)
		_q.visible = false
		_q.z_index = 6
		add_child(_q)
		_t = randf() * 4.0

	var _lure := INF                    ## the x of a light he cannot leave (A6, the guard's secret)
	var _drawn := false                 ## on his way to the light: his eyes are still open (the hero must hide), then he stays
	var _on_arrive: Callable

	## the pearl's light draws him: he walks to it (a bush or the cloak hides the hero meanwhile) and stays; `snap` = already there
	func lure(x: float, on_arrive: Callable = Callable(), snap := false) -> void:
		_lure = x
		_wait = 0.0
		_on_arrive = on_arrive
		_drawn = not snap
		_blind = 0.0 if _drawn else 999.0
		_mark.visible = false
		_q.visible = false
		if snap:
			position.x = _lure + 78.0 * (1.0 if position.x > _lure else -1.0)

	func _bask(delta: float) -> void:
		var stand := _lure + 78.0 * (1.0 if position.x > _lure else -1.0)
		var way := signf(stand - position.x)
		var walking := absf(stand - position.x) > 6.0
		if walking:
			facing = way
			position.x += way * _speed * 1.3 * delta
			global_position.y = level.call("snap_y", global_position.x, global_position.y)
			_body.speed = _speed
			_body.mood = "walk"
		else:
			facing = signf(_lure - position.x)
			_body.speed = 0.0
			_body.mood = "idle"
		_body.scale = Vector2(BODY_SIZE * facing, BODY_SIZE)
		_body.tick(delta)
		if _drawn:
			if walking:
				_watch(delta)
			else:                                   # he has arrived: he stays by the light, eyes on it only
				_drawn = false
				_blind = 999.0
				_mark.visible = false
				_q.visible = false
				if _on_arrive.is_valid():
					_on_arrive.call()
		if _drawn:
			_cone.scale.x = absf(_cone.scale.x) * facing
			_cone.position.x = 56.0 * facing
			_cone.modulate.a = lerpf(_cone.modulate.a, 0.97, 0.2)
		else:
			_cone.modulate.a = move_toward(_cone.modulate.a, 0.0, delta * 2.0)

	## walking to the light with his eyes open: a hero in the open is caught, one in a bush (or still under the cloak) is not
	func _watch(delta: float) -> void:
		var near: bool = level.get("_rescuing") != true and not bool(level.get("_finished")) and _sees(_hero)
		var seen: bool = near and not _hero.unseen
		_q.visible = near and _hero.unseen
		_mark.visible = seen
		if seen:
			_seen_t += delta
			if _seen_t > 0.45:
				_seen_t = 0.0
				alerted = true
				level.call("rescue", "caught")
		else:
			_seen_t = maxf(0.0, _seen_t - delta * 2.0)

	func reset() -> void:
		if _lure < INF:
			return                          # a lamp once lit keeps him
		position.x = _home
		alerted = false
		_seen_t = 0.0
		_blind = 1.5

	func _sees(h: HeroBody) -> bool:
		var dx := (h.global_position.x - global_position.x) * facing
		var reach := _range * (1.0 if not h.egg else 1.0)
		if h.cloak and h.unseen and h.egg:
			reach = 90.0                                          # the egg's light leaks out from under the cloak (close by only)
		if dx < -30.0 or dx > reach:
			return false
		var cy := h.global_position.y - 85.0
		var gy := global_position.y - 95.0
		var spread := 40.0 + 0.32 * maxf(dx, 0.0)
		return absf(cy - gy) < spread + 55.0

	func _process(delta: float) -> void:
		_t += delta
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		_blind = maxf(0.0, _blind - delta)
		if _lure < INF:
			_bask(delta)
			return
		# patrol: walk to an end, look around, turn
		if _wait > 0.0:
			_wait -= delta
			_body.speed = 0.0
		else:
			_body.speed = _speed
			position.x += facing * _speed * delta
			global_position.y = level.call("snap_y", global_position.x, global_position.y)      # his feet follow a slope
			if (facing > 0.0 and position.x >= _x1) or (facing < 0.0 and position.x <= _x0):
				position.x = clampf(position.x, _x0, _x1)
				facing = -facing
				_wait = 1.4
		var fl := Vector2(facing, 1.0)
		_body.scale = Vector2(BODY_SIZE * facing, BODY_SIZE)
		_cone.scale.x = absf(_cone.scale.x) * facing
		_cone.position.x = 56.0 * facing
		var seen := false
		var near := false
		if _blind <= 0.0 and level.get("_rescuing") != true and not bool(level.get("_finished")):
			near = _sees(_hero)
			var leak: bool = _hero.egg and _hero.unseen and absf(_hero.global_position.x - global_position.x) < 90.0     # the egg's light leaks out of the cloak close by
			seen = near and (not _hero.unseen or leak)
		_cone.modulate.a = lerpf(_cone.modulate.a, 0.97 + 0.03 * sin(_t * 3.0), 0.2)
		_q.visible = near and _hero.unseen
		_body.mood = "alert" if seen or near else ("walk" if _body.speed > 0.0 else "idle")
		_body.tick(delta)
		_mark.visible = seen
		if seen:
			_seen_t += delta
			_mark.scale = _mark.scale.lerp(Vector2.ONE * (110.0 / float(_mark.texture.get_height())), 0.3)
			if _seen_t > 0.45:
				_seen_t = 0.0
				alerted = true
				level.call("rescue", "caught")
		else:
			_seen_t = maxf(0.0, _seen_t - delta * 2.0)
		z_index = 3


# ------------------------------------------------------------------------------------------------ water (swimming)
class Water extends Node2D:
	## TASK_27 row 8, TASK_30 row 4: the pond - one shader (a rolling wave line, foam, moving light) that fills the WHOLE basin
	## (its shape is read from the ground itself: bank to bank, surface to bed), a muddy stony bed with weed, rocks and roots,
	## floating lily pads, small bubbles rising, and big air bubbles that give the breath back.
	const TOP := 30.0                    ## how far above the water line the shader's polygon starts (room for the waves)
	const SHADER := """shader_type canvas_item;
uniform float depth = 400.0;
varying vec2 p;
void vertex() { p = VERTEX; }
float wave(float x, float t) { return sin(x * 0.017 + t * 1.5) * 6.0 + sin(x * 0.043 - t * 2.2) * 3.0 + sin(x * 0.009 + t * 0.7) * 3.0; }
void fragment() {
	float h = wave(p.x, TIME);
	float d = p.y - h;
	float body = smoothstep(-1.5, 2.5, d);
	float k = clamp(d / max(depth, 1.0), 0.0, 1.0);
	vec3 col = mix(vec3(0.46, 0.88, 0.90), vec3(0.04, 0.27, 0.45), sqrt(k));
	float al = mix(0.48, 0.72, k);
	float c = sin(p.x * 0.031 + sin(p.y * 0.021 + TIME * 0.9) * 2.4 + TIME * 0.6) * sin(p.x * 0.019 - p.y * 0.012 - TIME * 0.8);
	float light = pow(max(c, 0.0), 3.0) * (1.0 - smoothstep(0.0, 0.55, k)) * 0.5;
	float shaft = pow(max(sin((p.x + p.y * 0.35) * 0.011 + sin(TIME * 0.4) * 1.2), 0.0), 8.0) * (1.0 - smoothstep(0.1, 0.9, k)) * 0.16;
	float foam = exp(-pow((d - 3.0) / 3.2, 2.0)) * 0.85 + exp(-pow((d - 17.0 - sin(p.x * 0.03 + TIME) * 5.0) / 4.0, 2.0)) * 0.22;
	// the waves' light on the bed
	float bed = pow(max(c, 0.0), 2.0) * smoothstep(0.7, 0.98, k) * 0.3;
	col += vec3(0.55, 0.75, 0.6) * (light + shaft + bed);
	col = mix(col, vec3(0.95, 1.0, 1.0), clamp(foam, 0.0, 1.0));
	al = clamp(al + foam * 0.7 + light * 0.3 + shaft * 0.4 + bed * 0.4, 0.0, 1.0);
	COLOR = vec4(col, al * body);
}
"""
	var d: Dictionary
	var level: Node
	var _t := 0.0
	var _hero: HeroBody
	var _pads: Array = []                ## [node, base x, phase]
	var _weeds: Array = []
	var _air: Array = []                 ## [sprite, home, seconds until it comes back]
	var left := 0.0                      ## world x of the two banks at the water line
	var right := 0.0
	var surf: Polygon2D

	func _ready() -> void:
		z_index = 7
		add_to_group("l1_water")
		_build.call_deferred()               # after the ground of the level is there

	## world y of the bed under x, or INF where there is no water (a bank)
	func floor_at(x: float) -> float:
		var f: float = level.floor_below(x, float(d.y) - 12.0)
		return f if f < INF and f > float(d.y) + 2.0 else INF

	func _build() -> void:
		var wy := float(d.y)
		var mid := (float(d.x0) + float(d.x1)) * 0.5
		left = mid
		while floor_at(left - 8.0) < INF and left > float(d.x0) - 400.0:
			left -= 8.0
		right = mid
		while floor_at(right + 8.0) < INF and right < float(d.x1) + 400.0:
			right += 8.0
		if bool(d.get("tight", false)):       # (Q141, L3-A tunnel: the water stays inside x0..x1; L1 data never sets it)
			left = maxf(left, float(d.x0))
			right = minf(right, float(d.x1))
		var bed := PackedVector2Array()      # local, left to right
		var x := left
		var deepest := 60.0
		while x < right:
			bed.append(Vector2(x - position.x, floor_at(x) - wy))
			x += 24.0
		bed.append(Vector2(right - position.x, floor_at(right) - wy))
		for q in bed:
			deepest = maxf(deepest, q.y)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(d.x0)
		_paint_bed(bed, rng)
		var poly := PackedVector2Array([Vector2(bed[0].x - 6.0, -TOP)])
		poly.append(Vector2(bed[bed.size() - 1].x + 6.0, -TOP))
		for i in range(bed.size() - 1, -1, -1):
			poly.append(bed[i] + Vector2(6.0 if i == bed.size() - 1 else (-6.0 if i == 0 else 0.0), 12.0))
		surf = Polygon2D.new()
		surf.polygon = poly
		var sh := Shader.new()
		sh.code = SHADER
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("depth", deepest)
		surf.material = mat
		add_child(surf)
		if d.has("rim"):
			_paint_rim(bed, rng)
		var w := right - left
		var x0 := left - position.x
		# lily pads riding on the waves
		x = 220.0
		while x < w - 220.0:
			var pad := Node2D.new()
			add_child(pad)
			var leaf := _piece("pond_kit_v3", 29, rng.randf_range(24.0, 34.0), pad)
			leaf.position = Vector2(-leaf.texture.get_width() * 0.5 * leaf.scale.x, -leaf.texture.get_height() * 0.45 * leaf.scale.y)
			if rng.randf() < 0.45:
				var fl := _piece("pond_kit_v3", 30, rng.randf_range(34.0, 46.0), pad)
				fl.position = Vector2(-fl.texture.get_width() * 0.5 * fl.scale.x, -fl.texture.get_height() * fl.scale.y + 2.0)
			_pads.append([pad, x0 + x, rng.randf() * TAU])
			x += rng.randf_range(330.0, 640.0)
		# small bubbles rising from the bed
		for i in maxi(2, int(w / 420.0)):
			var at: Vector2 = bed[rng.randi_range(1, bed.size() - 2)]
			if at.y < 130.0:
				continue
			var e := CPUParticles2D.new()
			e.texture = load("res://art/v3/l1_pond_v3/08.png")
			e.position = at + Vector2(0, -20)
			e.amount = 5
			e.lifetime = (at.y - 40.0) / 70.0
			e.preprocess = rng.randf() * e.lifetime
			e.direction = Vector2(0, -1)
			e.spread = 7.0
			e.gravity = Vector2.ZERO
			e.initial_velocity_min = 55.0
			e.initial_velocity_max = 80.0
			e.scale_amount_min = 0.03
			e.scale_amount_max = 0.07
			e.color = Color(1, 1, 1, 0.75)
			e.z_index = -1
			add_child(e)
		# air bubbles: one every ~700 px, half-way down
		x = 600.0
		while x < w - 300.0:
			var bub := _piece("l1_pond_v3", 8, 52.0)
			bub.offset = -bub.texture.get_size() * 0.5
			bub.modulate = Color(1, 1, 1, 0.85)
			var home := Vector2(x0 + x, clampf(deepest * 0.42, 110.0, 230.0))
			bub.position = home
			_air.append([bub, home, 0.0])
			x += 700.0

	## the bed under the water: a band of mud along the ground's own line, flat stones, mossy rocks, weed and roots on the banks
	func _paint_bed(bed: PackedVector2Array, rng: RandomNumberGenerator) -> void:
		var mud := Polygon2D.new()
		var poly := PackedVector2Array()
		for q in bed:
			poly.append(q + Vector2(0, -7.0))
		for i in range(bed.size() - 1, -1, -1):
			poly.append(bed[i] + Vector2(0, 44.0 + 9.0 * sin(bed[i].x * 0.021)))
		mud.polygon = poly
		mud.texture = load("res://art/ground/l1c_rock.png")
		mud.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		var uv := PackedVector2Array()
		for q in poly:
			uv.append((q + position) / 0.8)
		mud.uv = uv
		mud.color = Color(1.15, 1.02, 0.74)
		mud.z_index = -4
		if d.has("bed_tint"):               # a pond in other rock (L2): the band takes its tone and fades out downwards, no bright rim
			var tint: Array = d.bed_tint
			var on := Color(float(tint[0]), float(tint[1]), float(tint[2]))
			var cols := PackedColorArray()
			for i in poly.size():
				cols.append(on if i < bed.size() else Color(on, 0.0))
			mud.vertex_colors = cols
		add_child(mud)
		var length := bed.size()
		var on_bed := func(i: float) -> Vector2:
			var a := clampi(int(i), 0, length - 1)
			var b := mini(a + 1, length - 1)
			return bed[a].lerp(bed[b], i - a)
		var put := func(sheet: String, n: int, h: float, at: Vector2, sink: float, tint: Color, z: int) -> Sprite2D:
			var sp := _piece(sheet, n, h)
			sp.offset = Vector2(-sp.texture.get_width() * 0.5, -sp.texture.get_height() * (1.0 - sink))
			sp.position = at
			sp.modulate = tint
			sp.z_index = z
			sp.flip_h = rng.randf() < 0.5
			return sp
		var i := 1.0
		while i < length - 1:                 # pebbles and flat stones, close together
			put.call("l1_pond_v3", 4 if rng.randf() < 0.5 else 5, rng.randf_range(22.0, 46.0), on_bed.call(i) + Vector2(0, 10), 0.18,
					Color(1.02, 1.04, 0.94).darkened(rng.randf() * 0.18), -2)
			i += rng.randf_range(1.6, 3.6)
		i = rng.randf_range(5.0, 12.0)
		while i < length - 4:                 # mossy rocks
			put.call("l1_pond_v3", 11, rng.randf_range(80.0, 150.0), on_bed.call(i) + Vector2(0, 12), 0.1, Color(0.7, 0.88, 0.9), -3)
			i += rng.randf_range(18.0, 32.0)
		i = 4.0
		while i < length - 4:                 # weed
			var weed: Sprite2D = put.call("l1_pond_v3", 9 if rng.randf() < 0.65 else 10, rng.randf_range(120.0, 240.0), on_bed.call(i) + Vector2(0, 12),
					0.04, Color(0.62, 0.86, 0.86), -3)
			_weeds.append([weed, rng.randf() * TAU])
			i += rng.randf_range(8.0, 17.0)
		# roots reaching out of the two banks
		for side in [0, 1]:
			var k := 0.0
			while k < length:
				var q: Vector2 = on_bed.call(k if side == 0 else length - 1 - k)
				if q.y > 150.0:
					break
				k += 1.0
			var at: Vector2 = on_bed.call(maxf(0.0, k - 2.0) if side == 0 else minf(length - 1.0, length + 1.0 - k))
			var root: Sprite2D = put.call("pond_kit_v3", 22, 150.0, at + Vector2(26.0 if side == 0 else -26.0, 90.0), 0.0, Color(0.7, 0.82, 0.8), -3)
			root.flip_h = side == 0

	## rocks and roots over the two walls, big and small, in and out: the edge of the water is never a ruled line
	func _paint_rim(bed: PackedVector2Array, rng: RandomNumberGenerator) -> void:
		var tint: Array = d.get("bed_tint", [0.7, 0.7, 0.7])
		var tone := Color(float(tint[0]), float(tint[1]), float(tint[2])).lightened(0.18)
		var deepest := 0.0
		for q in bed:
			deepest = maxf(deepest, q.y)
		for side in [0, 1]:
			var out := -1.0 if side == 0 else 1.0
			# the wall: from the bank down to the first deepest point
			var wall: Array = []
			for i in bed.size():
				var q: Vector2 = bed[i if side == 0 else bed.size() - 1 - i]
				wall.append(q)
				if q.y > deepest - 12.0:
					break
			wall.push_front(Vector2(wall[0].x + out * 4.0, -6.0))
			var at_y := 6.0
			while at_y < deepest - 10.0:
				var x := 0.0
				for i in wall.size() - 1:
					var a: Vector2 = wall[i]
					var b: Vector2 = wall[i + 1]
					if at_y >= a.y and at_y <= b.y and b.y > a.y:
						x = lerpf(a.x, b.x, (at_y - a.y) / (b.y - a.y))
						break
					x = b.x
				var root := rng.randf() < 0.22
				var h := rng.randf_range(90.0, 130.0) if root else rng.randf_range(46.0, 112.0)
				var sp := _piece("pond_kit_v3", 22, h) if root else _piece("l1_pond_v3", 11 if rng.randf() < 0.7 else 4, h)
				sp.offset = -sp.texture.get_size() * 0.5
				sp.position = Vector2(x + out * rng.randf_range(-12.0, 34.0), at_y)
				sp.rotation = -out * rng.randf_range(0.25, 0.95)
				sp.flip_h = side == 0 if root else rng.randf() < 0.5
				sp.modulate = tone.darkened(rng.randf() * 0.2 + 0.12 * clampf(at_y / deepest, 0.0, 1.0))
				sp.z_index = 1 if at_y > 40.0 else 0
				at_y += rng.randf_range(24.0, 44.0)

	func _piece(sheet: String, i: int, h: float, parent: Node = null) -> Sprite2D:
		var sp := Sprite2D.new()
		sp.texture = load("res://art/v3/%s/%02d.png" % [sheet, i])
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.centered = false
		var s := h / float(sp.texture.get_height())
		sp.scale = Vector2(s, s)
		(parent if parent != null else self).add_child(sp)
		return sp

	func inside(p: Vector2) -> bool:
		return p.x > minf(left, float(d.x0)) and p.x < maxf(right, float(d.x1)) and p.y > float(d.y) - 18.0

	func _physics_process(_delta: float) -> void:
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if inside(_hero.global_position - Vector2(0, 70)):
			_hero.water_y = float(d.y)

	func _process(delta: float) -> void:
		_t += delta
		for p in _pads:
			var x: float = p[1]
			var y := sin(x * 0.017 + _t * 1.5) * 6.0 + sin(x * 0.043 - _t * 2.2) * 3.0 + sin(x * 0.009 + _t * 0.7) * 3.0
			(p[0] as Node2D).position = Vector2(x + sin(_t * 0.5 + float(p[2])) * 12.0, y)
			(p[0] as Node2D).rotation = sin(_t * 1.1 + float(p[2])) * 0.05
		for wd in _weeds:
			(wd[0] as Sprite2D).skew = sin(_t * 0.9 + float(wd[1])) * 0.09
		for a in _air:
			var bub: Sprite2D = a[0]
			var home: Vector2 = a[1]
			if float(a[2]) > 0.0:
				a[2] = float(a[2]) - delta
				bub.visible = float(a[2]) <= 0.0
				continue
			bub.position = home + Vector2(sin(_t * 1.3 + home.x) * 8.0, sin(_t * 2.1 + home.x) * 10.0)
			if _hero != null and _hero.swimming and _hero.global_position.distance_to(global_position + bub.position + Vector2(0, 70)) < 80.0:
				_hero.breath = HeroBody.BREATH_MAX
				WaterFx.breath(level, global_position + bub.position, global_position.y)
				Snd.play("dew", -6.0)
				bub.visible = false
				a[2] = 6.0


class Fish extends Node2D:
	var d: Dictionary
	var level: Node
	var facing := 1.0
	var _t := 0.0
	var _rig: CreatureRig
	const SIZE := 0.34
	var _hero: HeroBody
	var _cool := 0.0

	func _ready() -> void:
		z_index = 6
		_t = randf() * 6.0
		_rig = CreatureRig.make("smoke_fish")
		_rig.position = Vector2(0, 60.0)                  # the fish's middle is a little above its own origin
		_rig.scale = Vector2(SIZE, SIZE)
		add_child(_rig)

	func _process(delta: float) -> void:
		_t += delta
		_cool = maxf(0.0, _cool - delta)
		var x0 := float(d.x0)
		var x1 := float(d.x1)
		position.x += facing * float(d.get("speed", 90.0)) * delta
		if position.x > x1:
			facing = -1.0
		elif position.x < x0:
			facing = 1.0
		position.y = float(d.y) + sin(_t * 1.6) * 22.0
		_rig.scale = Vector2(SIZE * facing, SIZE)
		_rig.speed = float(d.get("speed", 90.0))
		_rig.mood = "alert" if _hero != null and _hero.swimming and _hero.global_position.distance_to(global_position) < 260.0 else "idle"
		_rig.tick(delta)
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if _cool <= 0.0 and _hero.swimming and _hero.global_position.distance_to(global_position + Vector2(0, -40)) < 95.0:
			_cool = 1.2
			var away := signf(_hero.global_position.x - global_position.x)
			_hero.velocity = Vector2(away * 520.0, -180.0)
			Snd.play("bump", -6.0)


class Algae extends Node2D:
	var d: Dictionary
	var level: Node
	var _sp: Sprite2D
	var _t := 0.0
	var _hero: HeroBody

	func _ready() -> void:
		z_index = 6
		_sp = L1.sprite(self, "algae_a", float(d.get("h", 260.0)))
		_t = randf() * 6.0

	func _process(delta: float) -> void:
		_t += delta
		_sp.skew = sin(_t * 1.1) * 0.05
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if _hero.swimming and absf(_hero.global_position.x - global_position.x) < 130.0 and _hero.global_position.y > global_position.y - float(d.get("h", 260.0)):
			_hero.velocity.x *= 0.9
			_hero.velocity.y = lerpf(_hero.velocity.y, 0.0, 0.1)


# ------------------------------------------------------------------------------------------------ climbing vine
class Climb extends Node2D:
	## TASK_27 rows 5 and 21, TASK_30 row 2: a soft vine (SoftChain) from the ledge down into the ground under it (found with a ray,
	## so it never ends in the air). The grab point is the drawn axis; a glowing leaf at the top shows where it goes.
	const ROOT := 16.0                  ## the tip goes this far into the soil
	var d: Dictionary
	var level: Node
	var _t := 0.0
	var _hero: HeroBody
	var chain: SoftChain
	var _mark: Sprite2D
	var _foot := 0.0                    ## world y of the ground under it

	func _ready() -> void:
		z_index = 4
		add_to_group("l1_climb")
		_foot = float(d.y1)

	## the ground below and the ledge beside the top, from the real collision shapes
	func _build() -> void:
		var space := get_world_2d().direct_space_state
		var mask := 1 | (1 << (HeroBody.LAYER_ONEWAY - 1)) | 8
		var x := float(d.x)
		var under := PhysicsRayQueryParameters2D.create(Vector2(x, float(d.y1) - 80.0), Vector2(x, float(d.y1) + 600.0), mask, [_hero.get_rid()])
		var hit := space.intersect_ray(under)
		if not hit.is_empty():
			_foot = hit.position.y
		chain = SoftChain.new()
		chain.top = float(d.y0) - position.y
		chain.length = _foot + ROOT - float(d.y0)
		var dir := float(d.get("exit_dir", 1))
		for reach in [110.0, 160.0, 220.0]:
			var q := PhysicsRayQueryParameters2D.create(Vector2(x + dir * reach, float(d.y0) - 150.0), Vector2(x + dir * reach, float(d.y0) + 130.0), mask, [_hero.get_rid()])
			var ledge := space.intersect_ray(q)
			if not ledge.is_empty():
				chain.drape_to = Vector2(dir * reach, ledge.position.y + 8.0 - position.y)
				break
		add_child(chain)
		var tuft := L1.sprite(self, "moss_pile", 52.0)
		tuft.position = Vector2(0.0, _foot + 21.0 - position.y)
		tuft.z_index = 1
		_mark = Sprite2D.new()
		_mark.texture = L1.tex("v3_leaf")
		_mark.scale = Vector2.ONE * 0.2
		_mark.position = Vector2(0.0, chain.top - 34.0)
		_mark.z_index = 2
		add_child(_mark)

	func _physics_process(delta: float) -> void:
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if chain == null:
			_build()
		var p := _hero.global_position
		var ly := p.y - 90.0 - global_position.y
		var axis := global_position.x + chain.offset_at(ly)
		if _hero.climbing and d.has("exit_dir") and absf(p.x - axis) < 44.0 and p.y <= float(d.y0) + 100.0 and _hero.velocity.y <= 0.0:
			_hero.vine_top_hop(float(d.exit_dir))
		elif absf(p.x - axis) < 44.0 and p.y > float(d.y0) + 90.0 and p.y < _foot + 70.0:
			_hero.climb_x = axis
			var vx := _hero.velocity.x if not _hero.climbing else sin(_t * 7.0) * absf(_hero.velocity.y) * 0.5
			chain.push(ly, vx, delta)

	func _process(delta: float) -> void:
		_t += delta
		if _mark == null:
			return
		var k := 1.0 + 0.1 * sin(_t * 3.0)
		_mark.modulate = Color(k, k, k * 0.85)
		_mark.rotation = 0.12 * sin(_t * 1.7)


# ------------------------------------------------------------------------------------------------ branch and bridge platforms
class Branch extends Node2D:
	var d: Dictionary
	var level: Node
	var _sp: Sprite2D
	## Q55 long branches: {art: [walkable surface as a part of the picture's height (measured on its alpha), picture width / road width]}
	## (a branch is drawn a little wider than its road, so there is wood under the feet right to both ends)
	const LOOK := {"branch_leaf": [0.50, 1.06], "branch_tip": [0.54, 1.12], "branch_long": [0.50, 1.08], "step_stone_a": [0.20, 1.0]}

	func _ready() -> void:
		z_index = -1          # TASK_41 row 2: the branch lies BEHIND the hero (at 2 its big leaves covered his body while he stood on or under it)
		var w := float(d.w)
		var name := String(d.get("art", "branch_leaf"))
		var look: Array = LOOK.get(name, [0.30, 1.0])
		var t := L1.tex(name)
		var fl := bool(d.get("flip", false))
		if t != null:
			var s := w * float(look[1]) / float(t.get_width())
			_sp = Sprite2D.new()
			_sp.texture = t
			_sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_sp.centered = false
			_sp.scale = Vector2(-s if fl else s, s)
			_sp.offset = Vector2(-t.get_width() * 0.5, -t.get_height() * float(look[0]))      # the feet stand ON the paint
			add_child(_sp)
		var body := Props.one_way_body(self, Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0))
		body.position = Vector2.ZERO
		for px in d.get("posts", []):                 # rule 17: what holds the branch up
			L1.post(self, level, Vector2(float(px), 8.0))


## Q55: the bridge is one long mossy log
class Bridge extends Node2D:
	var d: Dictionary
	var level: Node

	func _ready() -> void:
		z_index = 8 if bool(d.get("over_water", false)) else 2      # TASK_34 row 3: a log over a brook lies IN FRONT of the water line
		var len := float(d.x1) - float(d.x0)
		Props.one_way_body(self, Vector2(0, 0), Vector2(len, 0))
		var t := L1.tex("log_moss")
		if t == null:
			return
		var sp := Sprite2D.new()
		sp.texture = t
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.centered = false
		var s := (len + 120.0) / float(t.get_width())
		sp.scale = Vector2(s, minf(s, 1.1))
		sp.offset = Vector2(0, -t.get_height() * 0.14)
		sp.position = Vector2(-60.0, 0.0)
		add_child(sp)


class Spring extends Node2D:
	var d: Dictionary
	var level: Node
	var _sp: Sprite2D
	var _hit := 0.0
	var _t := 0.0
	var _area: Area2D

	func _ready() -> void:
		z_index = 3
		add_to_group("spring")
		_sp = L1.sprite(self, "spring_idle", float(d.get("h", 210.0)) * 0.9)      # the picture no longer has a ring round it
		_area = Area2D.new()
		_area.collision_layer = 0
		_area.collision_mask = 1
		var s := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(170, 40)
		s.shape = r
		s.position = Vector2(0, -float(d.get("h", 210.0)) * 0.72)
		_area.add_child(s)
		add_child(_area)
		_area.body_entered.connect(func(b):
			if b is HeroBody and b.velocity.y > -100.0:
				b.bounce(float(d.get("power", 1650.0)))
				_hit = 0.4
				Snd.play("spring", -4.0))

	func _process(delta: float) -> void:
		_t += delta
		_hit = maxf(0.0, _hit - delta)
		_sp.texture = L1.tex("spring_hit" if _hit > 0.0 else "spring_idle")
		_sp.offset.y = -float(_sp.texture.get_height()) + float(Props.bottom_pad(_sp.texture))
		_sp.scale.y = _sp.scale.x * (1.0 + 0.03 * sin(_t * 4.0) if _hit <= 0.0 else 1.0)
		if absf(_sp.scale.y) < 0.0001:
			return


# ------------------------------------------------------------------------------------------------ the egg (A6)
class Egg extends Node2D:
	var d: Dictionary
	var level: Node
	var _island: Sprite2D
	var _nest_empty: Sprite2D
	var _glow: Sprite2D
	var _t := 0.0
	var taken := false
	var _guard_t := 0.0
	var _hero: HeroBody
	var _busy := false

	func _ready() -> void:
		z_index = 3
		# TASK_38 row 6 / rule 17: the rock stands ON the ground of the shore (its foot sunk a little into it), never in the air
		position.y = float(level.call("snap_y", position.x, position.y, 400.0)) + 10.0
		_island = L1.sprite(self, "egg_island", float(d.get("h", 380.0)))
		_nest_empty = L1.sprite(self, "egg_nest_empty", 150.0)
		_nest_empty.position = Vector2(0, -float(d.get("h", 380.0)) * 0.665)
		_nest_empty.visible = false
		_nest_empty.z_index = 1
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		_glow.modulate = Color(1.0, 0.85, 0.4, 0.5)
		_glow.scale = Vector2(2.6, 2.6)
		_glow.position = Vector2(0, -float(d.get("h", 380.0)) * 0.76)
		_glow.z_index = 2
		add_child(_glow)
		add_to_group("l1_egg")

	func _process(delta: float) -> void:
		_t += delta
		if not taken:
			_glow.modulate.a = 0.45 + 0.12 * sin(_t * 2.4)
			_glow.scale = Vector2.ONE * (2.5 + 0.12 * sin(_t * 2.4))
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if not taken and not _busy and absf(_hero.global_position.x - global_position.x) < 120.0 and absf(_hero.global_position.y - global_position.y) < 140.0 and _hero.is_on_floor():
			# TASK_40 row 2 (rule 24): while the keeper is not lured to the lamps, the egg is his: no taking it by stealth
			if get_tree().get_first_node_in_group("l1_socket") != null and not bool(level.get("l1").get("keeper_lured", false)):
				_guard_t -= get_process_delta_time()
				if _guard_t <= 0.0:
					_guard_t = 4.0
					level.call("_banner", Strings.t("a_line_egg_guarded"))
				return
			_pick()

	func _pick() -> void:
		_busy = true
		_hero.pose = "take2"                                                  # TASK_35 row 6: bends, both hands under it, rises with it
		_hero.facing = signf(global_position.x - _hero.global_position.x) if absf(global_position.x - _hero.global_position.x) > 8.0 else _hero.facing
		await get_tree().create_timer(0.5).timeout
		taken = true
		_nest_empty.visible = true
		_glow.visible = false
		_hero.egg = true                                                      # (it is in his hands now and rises with them)
		await get_tree().create_timer(0.45).timeout
		_hero.pose = ""
		Snd.play("dew", -2.0)
		level.call("on_egg_taken")


# ------------------------------------------------------------------------------------------------ the chasing smoke
class SmokeWall extends Node2D:
	var d: Dictionary
	var level: Node
	var on := false
	var wx := 0.0
	var _t := 0.0
	var _hero: HeroBody
	var _puffs: Array = []
	var _fade := 1.0

	func _ready() -> void:
		z_index = 8
		add_to_group("l1_smoke")
		wx = float(d.x0)
		for i in 16:
			_puffs.append({"n": ["smoke_puff_a", "smoke_puff_b", "smoke_puff_c", "smoke_col_a", "smoke_col_b"][i % 5], "dx": randf_range(-340.0, 40.0), "dy": randf_range(-1.0, 0.0), "s": randf_range(0.8, 1.3), "ph": randf() * 6.0})

	func start() -> void:
		on = true

	func reset() -> void:
		on = false
		wx = float(d.x0)
		_fade = 1.0

	func _process(delta: float) -> void:
		_t += delta
		var lingers: bool = _hero != null and _hero.unseen and _hero.global_position.x > wx - 40.0 and _hero.global_position.x < wx + 270.0
		if on and not lingers:         # the smoke only hangs about a hidden hero (bush or cloak): it never rolls over him
			wx += _speed() * delta
			if wx >= float(d.x1):
				wx = float(d.x1)
				_fade = maxf(0.0, _fade - delta * 0.4)
		position.x = 0.0
		_tick_layers(delta)
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if on and _fade > 0.5 and level.get("_rescuing") != true:
			if _hero.global_position.x < wx + 20.0 and not _hero.unseen:
				level.call("rescue", "smoke")

	const SMOKE_SHADER := """
shader_type canvas_item;
uniform vec4 tint : source_color = vec4(0.30, 0.16, 0.44, 1.0);
uniform float t = 0.0;
uniform float fade = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float a = 0.5; float s = 0.0; for (int i = 0; i < 5; i++) { s += a * n2(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; } return s; }
void fragment() {
	vec2 uv = UV;
	// every side fades out softly (no straight cut anywhere); the front (right) edge is a wavy, drifting mist
	float front = 1.0 - smoothstep(0.55, 1.0, uv.x + 0.12 * (fbm(vec2(uv.y * 3.0, t * 0.3)) - 0.5));
	float back = smoothstep(0.0, 0.45, uv.x);
	float vert = smoothstep(0.0, 0.3, uv.y) * (1.0 - smoothstep(0.78, 1.0, uv.y));
	float n = fbm(uv * vec2(3.2, 4.4) + vec2(-t * 0.22, t * 0.07));
	float m = fbm(uv * vec2(6.5, 8.0) + vec2(-t * 0.4, -t * 0.1) + n);
	float a = front * back * vert * smoothstep(0.22, 0.85, n * 0.7 + m * 0.5 + 0.12);
	vec3 col = tint.rgb * (0.55 + 0.9 * m) + vec3(0.12, 0.05, 0.2) * smoothstep(0.5, 0.9, n);
	COLOR = vec4(col, a * 0.82 * fade);
}
"""
	var _bg: Array = []                 ## two soft shader layers (a big slow one and a smaller quicker one in front)
	var _beast: FogBeast             ## the smoke itself has a face: a dark Murkling that creeps at the front of the wall
	var _rumble := 0.0
	var _roar_t := 1.2
	var _shoot_t := 3.0                 ## TASK_38 row 7: every ~3 s it spits a smoke bolt at him (a 0.4 s wind-up first); hidden = it does not see him
	var _tele_t := -1.0
	var _orb: Sprite2D
	const BEAST := 0.86                 ## bigger than the little puffs (TASK_37 row 5)

	## it creeps at its own pace but does not let him get far: the further ahead he is, the harder it runs (never faster than he can run)
	func _speed() -> float:
		var base := float(d.get("speed", 230.0))
		if _hero == null or _hero.unseen:
			return base
		var gap := _hero.global_position.x - wx
		return base * (1.0 + 0.5 * clampf((gap - 350.0) / 800.0, 0.0, 1.0))

	## the wind-up (an orb gathers at its mouth, its eyes flare) and the bolt, aimed to land on his chest
	func _shooting(delta: float, mouth: Vector2) -> void:
		if _orb == null:
			_orb = Sprite2D.new()
			_orb.material = BowShot._add()
			_orb.z_index = 30
			add_child(_orb)
		var sees: bool = on and _fade > 0.5 and _hero != null and not _hero.unseen and level.get("_rescuing") != true
		var gap: float = _hero.global_position.x - wx if _hero != null else 0.0
		var in_range: bool = gap > 120.0 and gap < 1000.0
		if _tele_t >= 0.0:
			_tele_t += delta
			var g := clampf(_tele_t / 0.4, 0.0, 1.0)
			_orb.visible = true
			_orb.texture = Enemy.v5("shot_orb_%d" % (0 if g < 0.4 else (1 if g < 0.75 else 2)))
			_orb.position = mouth
			_orb.rotation = _tele_t * 5.0
			_orb.scale = Vector2.ONE * lerpf(0.12, 0.34, g)
			_orb.modulate = Color(1, 1, 1, 0.4 + 0.6 * g)
			_beast.roar = maxf(_beast.roar, 0.5 * g)
			_beast.wind = g
			if _tele_t >= 0.4:
				_tele_t = -1.0
				_beast.wind = 0.0
				_orb.visible = false
				if sees and in_range:
					var tgt := _hero.global_position + Vector2(0, -75.0)
					var t_fly := clampf(absf(tgt.x - mouth.x) / 380.0, 0.6, 1.2)
					tgt.x += _hero.velocity.x * t_fly * 0.55
					var vel := Enemy.lob(mouth, tgt, t_fly, 520.0)
					Enemy.fire_bolt(level, _hero, "smoke_beast", mouth, vel, 520.0, 0.36, 2)
				_shoot_t = randf_range(2.8, 3.4)
			return
		_orb.visible = false
		_shoot_t -= delta
		if _shoot_t <= 0.0:
			if sees and in_range:
				_tele_t = 0.0
				Snd.play("enemy_charge", -5.0, 0.8)
			else:
				_shoot_t = 0.5

	func _make_layers() -> void:
		var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		var tx := ImageTexture.create_from_image(img)
		for k in 2:
			var sp := Sprite2D.new()
			sp.texture = tx
			sp.centered = false
			sp.z_index = -1 if k == 0 else 1
			sp.material = V4.shader(SMOKE_SHADER)
			(sp.material as ShaderMaterial).set_shader_parameter("tint", Color(0.28, 0.15, 0.42) if k == 0 else Color(0.36, 0.2, 0.52))
			add_child(sp)
			_bg.append(sp)
		_beast = FogBeast.new()                             # TASK_39 row 1 (V5-6b): the painted smoke beast, a rig of its pieces
		_beast.scale = Vector2(BEAST, BEAST)
		_beast.z_index = 0
		add_child(_beast)

	func _draw() -> void:
		pass

	func _tick_layers(delta: float) -> void:
		if _bg.is_empty():
			_make_layers()
		var vis := on or wx > float(d.x0) + 1.0
		var y := float(d.y) - position.y
		for k in 2:
			var sp: Sprite2D = _bg[k]
			sp.visible = vis
			var w := 900.0 if k == 0 else 620.0
			var h := 1300.0 if k == 0 else 900.0
			sp.scale = Vector2(w, h) / 2.0
			sp.position = Vector2(wx - w * (0.86 if k == 0 else 0.78), y - h * (0.8 if k == 0 else 0.66))
			var m := sp.material as ShaderMaterial
			m.set_shader_parameter("t", _t * (1.0 if k == 0 else 1.5))
			m.set_shader_parameter("fade", _fade)
		# the beast at the front: eyes, a creeping bob, steps; it stops when the hero hides (the smoke only hangs about him)
		_beast.visible = vis and _fade > 0.1
		var gy: float = float(level.call("snap_y", wx - 40.0, _hero.global_position.y if _hero != null else y, 900.0))   # (the ground under the beast, wherever the path climbs)
		_beast.position = Vector2(wx - 60.0, gy - position.y + 6.0)        # (gy is a world y; this node sits at the wall's y)
		var creeping := on and not (_hero != null and _hero.unseen)
		_beast.mood = "alert" if creeping else "idle"
		_beast.speed = float(d.get("speed", 230.0)) if creeping else 0.0
		_beast.scale = Vector2(BEAST * (1.0 + 0.04 * sin(_t * 3.0)), BEAST * (1.0 + 0.05 * sin(_t * 2.1 + 1.0)))
		_beast.tick(delta)
		_beast.modulate.a = _fade
		# heavy steps shake the ground a little while it creeps near him; now and then it roars (mouth wide, arms out)
		var near: bool = on and vis and _hero != null and absf(_hero.global_position.x - wx) < 900.0
		_rumble -= delta
		_roar_t -= delta
		if near and creeping and _rumble <= 0.0:
			_rumble = 0.8
			var k := 1.0 - clampf((absf(_hero.global_position.x - wx) - 150.0) / 750.0, 0.0, 1.0)
			Snd.play("beast_thud", -14.0 + 8.0 * k, randf_range(0.9, 1.05))
			var cam: Variant = level.get("cam")
			if cam != null:
				cam.call("shake", 2.0 + 4.0 * k)
		if vis and _fade > 0.5:
			_shooting(delta, _beast.position + FogBeast.MOUTH * BEAST)
		if near and creeping and _roar_t <= 0.0:
			_roar_t = randf_range(4.0, 6.0)
			_beast.roar = 1.0
			Snd.play("beast_roar", -6.0, randf_range(0.92, 1.05))


# ------------------------------------------------------------------------------------------------ carried items and the nest
class Item extends Node2D:
	var d: Dictionary
	var level: Node
	var _sp: Sprite2D
	var _t := 0.0
	var _hero: HeroBody
	var taken := false

	func _ready() -> void:
		z_index = 4
		if d.has("deed_skip") and Deeds.has(String(d.deed_skip)):
			set_process(false)
			queue_free()                       # the old part's deed already built this piece
			return
		add_to_group("l1_item")
		var names := {"sticks": "sticks", "moss": "moss", "leaves": "leaves", "roof": "roof"}
		_sp = L1.sprite(self, String(names.get(String(d.kind), "sticks")), float(d.get("h", 80.0)))
		_t = randf() * 6.0

	func _process(delta: float) -> void:
		_t += delta
		if taken:
			return
		_sp.position.y = sin(_t * 2.0) * 0.0
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if absf(_hero.global_position.x - global_position.x) < 90.0 and absf(_hero.global_position.y - global_position.y) < 150.0:
			var cur: String = String(level.l1.get("carry", ""))
			var wanted := false
			for g in ["l1_nest", "l1_house"]:
				for n in get_tree().get_nodes_in_group(g):
					if n.call("wants") == String(d.kind):
						wanted = true
			if cur == "" and wanted:
				taken = true
				_pick_up()


	func _pick_up() -> void:
		var kind := String(d.kind)
		_hero.pose = "take"                                                   # (the puppet reaches, grabs and draws it in: ActPose)
		_sp.visible = false
		Snd.play("dew", -4.0)
		await level.call("l1_fly_piece", kind, global_position + Vector2(0, -40), level.call("l1_hand_pos"), 0.5, 62.0, false)
		level.l1["carry"] = kind
		level.call("l1_carry_changed")
		_hero.pose = ""
		queue_free()


class Nest extends Node2D:
	var d: Dictionary
	var level: Node
	var _sp: Sprite2D
	var _hero: HeroBody
	var stage := 0                      ## 0 bare ring of twigs (placed), 1 sticks, 2 moss, 3 egg, 4 leaves (done)
	var _t := 0.0
	var _busy := false
	var _glow: Sprite2D
	var _wanted: Array = ["egg", "egg", "egg", "egg"]

	func _ready() -> void:
		z_index = 3
		_sp = L1.sprite(self, "nest_0", 120.0)
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		_glow.modulate = Color(1.0, 0.85, 0.4, 0.0)
		_glow.scale = Vector2(2.4, 1.6)
		_glow.position = Vector2(0, -50)
		add_child(_glow)
		add_to_group("l1_nest")
		stage = int(d.get("stage", 0))
		_show()

	func _show() -> void:
		var names := ["nest_0", "nest_0", "nest_1", "nest_2", "nest_3"]
		var hs := [110.0, 120.0, 124.0, 130.0, 134.0]
		_sp.texture = L1.tex(names[stage])
		var t := _sp.texture
		var s: float = hs[stage] / float(t.get_height())
		_sp.scale = Vector2(s, s)
		_sp.offset = Vector2(-t.get_width() * 0.5, -t.get_height() + float(Props.bottom_pad(t)))

	func wants() -> String:
		return String(_wanted[stage]) if stage < 4 else ""

	func _process(delta: float) -> void:
		_t += delta
		_glow.modulate.a = lerpf(_glow.modulate.a, 0.5 if stage >= 3 else 0.0, 0.05)
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if _busy or stage >= 4:
			return
		if absf(_hero.global_position.x - global_position.x) < 120.0 and _hero.is_on_floor():
			var w := wants()
			var carry := String(level.l1.get("carry", ""))
			if w == "egg" and _hero.egg:
				_deliver("egg")
			elif w != "egg" and carry == w:
				_deliver(w)

	## TASK_32: ONE grand placing: he sets the egg down with both hands, slowly; a light blooms, the nest settles, the egg glows.
	func _deliver(kind: String) -> void:
		_busy = true
		_hero.pose = "nest_place"
		_hero.facing = signf(global_position.x - _hero.global_position.x) if absf(global_position.x - _hero.global_position.x) > 8.0 else _hero.facing
		await get_tree().create_timer(0.9).timeout
		_hero.egg = false
		await level.call("l1_fly_piece", "egg_gold", level.call("l1_hand_pos"), global_position + Vector2(0, -60), 0.9, 46.0)
		stage = 4
		level.l1["nest"] = stage
		_show()
		_sp.scale *= Vector2(1.0, 0.85)
		var gt := create_tween()
		gt.tween_property(_sp, "scale", _sp.scale / Vector2(1.0, 0.85), 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_glow.modulate.a = 1.0
		_glow.scale = Vector2(5.0, 3.4)
		var bt := create_tween()
		bt.tween_property(_glow, "scale", Vector2(2.4, 1.6), 1.6)
		level.call("add_pickup_fx", global_position + Vector2(0, -60))
		Snd.play("win", -4.0)
		level.get("cam").call("shake", 3.0)
		await get_tree().create_timer(0.5).timeout
		_hero.pose = ""
		level.call("on_nest_stage", stage)
		_busy = false
