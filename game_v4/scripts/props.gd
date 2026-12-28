class_name Props
extends RefCounted
## Painted props and route pieces of the chapter-1 levels (TASK_08 item 3), built from a level's data "props":
##   deco        {art, x, y, h, flip, z, tint}             a painted piece standing on (x, y) (bottom-centre)
##   hang_root   {x, y, h}                                  roots hanging from the cave roof down to (x, y): an anchor
##   spring      {x, y, power}                              OB02 bounce mushroom (pulsing cap, golden ring)
##   mush        {x, y, w}                                  a giant mushroom whose cap (top at y) is a platform
##   bridge      {x0, x1, y}                                the rope-and-plank bridge between two banks (deed)
##   log         {x0, x1, y}                                a fallen log over a gap (walkable)
##   walkway     {x0, x1, y}                                planks hung from the roof by two roots (upper route)
##   crumble     {x, y, w}                                  OB03 a cracked root: shakes 0.6 s after a step, falls, returns
##   root_pop    {x, y}                                     OB01 a springing root: shrinks 0.8 s, pops up 0.5 s (jump it)
##   hide_moss   {x, y, h}                                  hanging moss in front of the camera that fades near the hero
##   chest       {x, y, drops}                              a dew pouch: touch it, the drops fly to the hero
##   column      {x, y, y1, w}                              a rock column from the cave roof (y) to the floor (y1)
##   life        {kind, x, y, ...}                          living scenery (rule 14): mist, rays, glow_flower, drip, butterflies
##   work        {x, y, deed, kind (roots|pod), hold}        a work spot: stand on it and hold a finger (the hammer); sets a deed
##   wetrock     {x0, x1, y}                                OB09 a wet slippery rock: the hero starts quickly and stops slowly on it (a glossy sheen + wet streaks warn)
##   current     {x0, x1, y, push}                          OB10 a stream across the way: pushes the hero sideways (push px/s, + = right)
##   drip_hazard {x, y, period}                             OB11 a drop from the cave roof: a round shadow 0.5 s before it lands; a push, no harm
##   waterfall   {x, y0, y1, w}                             the falling curtain (placeholder code-drawn water), thins when deed water_diverted is done
##   fox_ledge   {x, y, w}                                  a ledge only the fox can light: the companion button (or standing near) lights it, then it is solid
##   rain        {x0, x1, y0, y1}                           rain: falling drops (the owner's weather sheet) over the stretch
##   glyph       {x, y, group, order, total, deed, show_order}  a glowing mark/light point (TASK_22): touched in the ORDER 1..total it lights; a wrong one dims the whole group (no heart lost); all lit = solved (deed, secret_door opens)
##   secret_door {x, y, h, group}                            a root-and-stone door across the way that opens when the glyph group is solved
##   mud         {x0, x1, y, kind (mud|pollen)}             OB14 soft mud / a pollen cloud: the hero runs at 0.65 speed inside (a jump clears the cloud)
##   pit_hurt    {x0, x1, y}                                a thorn-root bed on a pit floor under moving roots/leaves: landing takes a heart (TASK_25)
##   pulse_root  {x, y, w, period}                          a moving root (OB17): solid, then 0.6 s tremble, then pulled in 1.0 s (the fall lands on a ramp: no harm)
##   sapling     {x, y, deed, parts}                        the thirsty sapling: dry stump -> grows as the sluices (deed parts) are done
##   key         -                                          the time key, put by the level at one of its key spots
## Art: art/props/<sheet>/pNN.png (tools/cut_props.py), art/kit/<era>_NN.png (tools/build_ground.py).

const LAYER_ONEWAY := 2


static var _cache := {}


## The painted textures, loaded once (and before any drawing: in the Compatibility renderer a texture loaded for the
## first time inside _draw() comes out as a white box - see preload_all()).
static func tex(name: String) -> Texture2D:
	if not _cache.has(name):
		var path := "res://art/%s.png" % name
		_cache[name] = load(path) if ResourceLoader.exists(path) else null
	return _cache[name]


## TASK_26 art pass: a painted piece from art/art_pass/named (tools/cut_art_pass.py), or null.
static func ap(n: String) -> Texture2D:
	return tex("art_pass/named/" + n)


## Draws a painted piece stretched over `r` (centre-origin rect).
static func fit(ci: CanvasItem, t: Texture2D, r: Rect2, mod := Color.WHITE, flip := false) -> void:
	if t == null:
		return
	if flip:
		ci.draw_set_transform(Vector2(r.position.x + r.size.x, r.position.y), 0.0, Vector2(-1, 1))
		ci.draw_texture_rect(t, Rect2(Vector2.ZERO, r.size), false, mod)
		ci.draw_set_transform(Vector2.ZERO)
	else:
		ci.draw_texture_rect(t, r, false, mod)


## Loads every prop and kit picture up front (the level calls it in _ready, before anything draws).
static func preload_all() -> void:
	L1.preload_all()
	for dir in ["props/items", "props/setpieces", "props/envA_new", "props/envA_old", "props/envB", "props/envC", "props/waterfall", "kit", "art_pass/named"]:
		var d := DirAccess.open("res://art/" + dir)
		if d == null:
			continue
		for f in d.get_files():
			if f.ends_with(".png"):
				tex(dir + "/" + f.get_basename())
			elif f.ends_with(".png.import"):
				tex(dir + "/" + f.trim_suffix(".png.import"))


static func make(d: Dictionary, level: Node) -> Node2D:
	if String(d.type).begins_with("l1_"):
		return L1.make(d, level)
	if String(d.type).begins_with("v6_"):
		return V6.make(d, level)
	var n: Node2D
	match String(d.type):
		"deco":
			n = Deco.new()
		"hang_root":
			n = HangRoot.new()
		"spring":
			n = Spring.new()
		"mush":
			n = MushPlatform.new()
		"bridge", "log", "walkway":
			n = Plank.new()
		"crumble":
			n = Crumble.new()
		"root_pop":
			n = RootPop.new()
		"hide_moss":
			n = HideMoss.new()
		"chest":
			n = Chest.new()
		"column":
			n = Column.new()
		"work":
			n = WorkSpot.new()
		"wetrock":
			n = WetRock.new()
		"current":
			n = Current.new()
		"drip_hazard":
			n = DripHazard.new()
		"waterfall":
			n = Waterfall.new()
		"fox_ledge":
			n = FoxLedge.new()
		"rain":
			n = Rain.new()
		"glyph":
			n = Glyph.new()
		"secret_door":
			n = SecretDoor.new()
		"mud":
			n = Mud.new()
		"pulse_root":
			n = PulseRoot.new()
		"sapling":
			n = Sapling.new()
		"pit_hurt":
			n = PitHurt.new()
		"pillar":
			n = Pillar.new()
		"rune_platform":
			n = RunePlatform.new()
		"song_stone":
			n = SongStone.new()
		"npc":
			n = Npc.new()
		"antlerion":
			n = Antlerion.new()
		"pickup":
			n = Pickup.new()
		"life":
			n = Life.new()
		_:
			push_warning("unknown prop " + String(d.type))
			return null
	n.set("d", d)
	n.set("level", level)
	n.position = Vector2(float(d.get("x", d.get("x0", 0.0))), float(d.get("y", 0.0)))
	return n


static var _pad_cache := {}
static var audit_on := false        ## tools/props_ground_audit.gd: record every picture put on the ground
static var audit := {}
static var legacy_no_pad := false   ## the audit's 'before': draw the picture's bottom edge like the old code


## The transparent rows at the bottom of a picture (px of the picture): the painted pieces have padding, so drawing
## the picture's bottom edge on the ground leaves the object hanging in the air (owner feedback 5 Dec: TASK_16 item A).
static func bottom_pad(t: Texture2D) -> int:
	if t == null:
		return 0
	var id := t.get_instance_id()
	if not _pad_cache.has(id):
		var im: Image = t.get_image()
		var pad := 0
		if im != null:
			var w := im.get_width()
			var y := im.get_height() - 1
			var found := false
			while y >= 0 and not found:
				for x in range(0, w, 2):
					if im.get_pixel(x, y).a > 0.16:
						found = true
						break
				if not found:
					y -= 1
			pad = im.get_height() - 1 - maxi(y, 0)
		_pad_cache[id] = pad
	return _pad_cache[id]


## Draws `t` with its lowest OPAQUE pixel at `at` (and `h` px tall for the whole picture).
static func draw_at(ci: CanvasItem, t: Texture2D, at: Vector2, h: float, flip := false, mod := Color.WHITE, rot := 0.0) -> void:
	if t == null:
		return
	var s := h / float(t.get_height())
	var pad := 0.0 if legacy_no_pad else float(bottom_pad(t))
	if audit_on:
		audit[str(ci.get_instance_id()) + t.resource_path + str(at)] = {"ci": ci, "at": at, "s": s, "pad": float(bottom_pad(t)), "drawn_pad": pad, "art": t.resource_path}
	ci.draw_set_transform(at, rot, Vector2(-s if flip else s, s))
	ci.draw_texture(t, Vector2(-t.get_width() * 0.5, -t.get_height() + pad), mod)
	ci.draw_set_transform(Vector2.ZERO)


## A soft dark ellipse under a thing that stands on the ground (contact shadow).
static func contact(ci: CanvasItem, at: Vector2, w: float) -> void:
	var ww := minf(w, 150.0)
	ci.draw_texture_rect(BowShot._soft_dot(), Rect2(at.x - ww * 0.5, at.y - ww * 0.09, ww, ww * 0.18), false, Color(0.02, 0.05, 0.04, 0.45))


static func one_way_body(parent: Node2D, from: Vector2, to: Vector2, thick := 18.0) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.collision_layer = 1 << (LAYER_ONEWAY - 1)
	b.collision_mask = 0
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(from.distance_to(to), thick)
	s.shape = r
	s.one_way_collision = true
	s.position = (from + to) * 0.5 + Vector2(0, thick * 0.5)
	s.rotation = (to - from).angle()
	b.add_child(s)
	parent.add_child(b)
	return b


class Deco extends Node2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0

	func _ready() -> void:
		z_index = int(d.get("z", -1))
		_t = position.x * 0.01

	func _process(delta: float) -> void:
		if d.get("sway", false):
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var t := Props.tex(String(d.art))
		var h := float(d.get("h", 120.0))
		if d.get("shadow", true) and z_index <= 0:
			Props.contact(self, Vector2(0, 2), h * 0.7)
		var tint := Color(String(d.get("tint", "ffffff")))
		var rot := sin(_t * 1.3) * 0.03 if d.get("sway", false) else 0.0
		Props.draw_at(self, t, Vector2(0, float(d.get("sink", 6.0))), h, bool(d.get("flip", false)), tint, rot)


## Roots hanging from the dark roof down to an anchor point (the top is far above the screen: it reads as a roof).
class HangRoot extends Node2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if level != null and int(level.data.get("level_id", 0)) != 1:      # (Q177: three painted roots twisted together, lost in the shade above)
			var up := KitArt.pic("braid_up")
			var hh := float(d.get("h", 900.0))
			var sway := sin(_t * 0.9 + position.x) * 5.0
			for r in 3:
				var y := 0.0
				var i := 0
				while y < hh:
					var a := 1.0 - smoothstep(0.55, 1.0, y / hh)
					var c := Vector2((r - 1) * (7.0 + 16.0 * y / hh) + 5.0 * sin(i * 1.9 + r) + sway * (1.0 - y / hh), -y - 55.0)
					draw_set_transform(c, 0.07 * sin(i * 2.1 + r * 1.3), Vector2(-1.0 if (i + r) % 2 == 0 else 1.0, 1.0))
					draw_texture_rect(up, Rect2(-15, -66, 30, 132), false, Color(1, 1, 1, a) * KitArt.tone(KitArt.world(level)))
					draw_set_transform(Vector2.ZERO)
					y += 116.0
					i += 1
			return
		var t := Props.tex("props/envB/p%02d" % [12 + int(absf(position.x)) % 3])
		if t == null:
			return
		var h := float(d.get("h", 900.0))
		var w := h * 0.28
		draw_set_transform(Vector2(0, 0), sin(_t * 0.9 + position.x) * 0.012, Vector2.ONE)
		# the picture's mossy cap is the roof end (top); the roots end at the anchor
		draw_texture_rect(t, Rect2(-w * 0.5, -h, w, h), false, Color(0.85, 0.9, 0.88))
		draw_set_transform(Vector2.ZERO)


## OB02 bounce mushroom: the cap pulses and shows a golden ring; landing on it throws the hero high.
class Spring extends Area2D:
	var d: Dictionary
	var level: Node
	var _squash := 0.0
	var _t := 0.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1
		add_to_group("spring")
		var s := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(150, 34)
		s.shape = r
		s.position = Vector2(0, -150)
		add_child(s)
		body_entered.connect(func(b):
			if b is HeroBody and b.velocity.y > -100.0:
				b.bounce(float(d.get("power", 1650.0)))
				_squash = 1.0)

	func _process(delta: float) -> void:
		_t += delta
		_squash = maxf(0.0, _squash - delta * 4.0)
		queue_redraw()

	func _draw() -> void:
		Props.contact(self, Vector2(0, 2), 170.0)
		var pulse := 1.0 + sin(_t * 4.0) * 0.03
		draw_arc(Vector2(0, -150), 92.0 + sin(_t * 4.0) * 6.0, PI * 1.05, TAU - PI * 0.05, 28, Color(0.96, 0.78, 0.36, 0.55), 5.0)
		var sq := sin(_squash * PI) * 0.3
		var t := Props.tex("props/items/p15")
		if t:
			var s := 200.0 / t.get_height()
			draw_set_transform(Vector2(0, 8), 0.0, Vector2(s * (1.0 + sq) * pulse, s * (1.0 - sq)))
			draw_texture(t, Vector2(-t.get_width() * 0.5, -t.get_height() + float(Props.bottom_pad(t))))
			draw_set_transform(Vector2.ZERO)


## A giant mushroom of the root hall: its cap is a platform (one-way), its stem stands on the cave floor below.
class MushPlatform extends Node2D:
	var d: Dictionary
	var level: Node

	func _ready() -> void:
		var w := float(d.get("w", 260.0))
		Props.one_way_body(self, Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0))
		z_index = -1

	func _draw() -> void:
		var cap := Props.ap(["cap_red", "cap_blue", "cap_purple"][int(absf(position.x) / 100.0) % 3])
		if cap != null and d.has("w"):
			var cw := float(d.get("w", 260.0)) * 1.3
			var ch := cw * float(cap.get_height()) / float(cap.get_width())
			draw_texture_rect(cap, Rect2(-cw * 0.5, -ch * 0.05, cw, ch), false)
			return
		var t := Props.tex("props/envB/p15")
		if t == null:
			return
		var w := float(d.get("w", 260.0))
		# the picture is a cluster: the tallest cap's top sits on the platform line; stem and small caps below
		var s := w * 1.35 / t.get_width()
		var h := t.get_height() * s
		var stem := float(d.get("stem", 520.0))
		draw_rect(Rect2(-w * 0.09, h * 0.55, w * 0.18, stem), Color(0.55, 0.52, 0.56))
		draw_rect(Rect2(-w * 0.05, h * 0.55, w * 0.05, stem), Color(0.7, 0.68, 0.72))
		draw_texture_rect(t, Rect2(-t.get_width() * s * 0.5, -h * 0.06, t.get_width() * s, h), false)


## What a hung walkway hangs on: a painted rope that is lost in the shade above (never a cut end).
class HangRope extends Node2D:
	var wd := "old"
	const H := 460.0

	func _draw() -> void:
		var n := 11
		for i in n:
			var a := 1.0 - smoothstep(0.45, 1.0, float(i) / n)
			KitArt.rope(self, "old", Vector2(0, -H * i / n), Vector2(0, -H * (i + 1) / n - 3.0), 9.0, Color(0.85, 0.85, 0.85, a))


## A walkable plank between two points: the rope bridge (deed), a fallen log, or planks hung from the roof.
class Plank extends Node2D:
	var d: Dictionary
	var level: Node

	func _ready() -> void:
		var x1 := float(d.x1) - float(d.x0)
		var y1 := float(d.get("y1", d.y)) - float(d.y)
		Props.one_way_body(self, Vector2(0, 0), Vector2(x1, y1))
		z_index = -1 if String(d.type) != "log" else 1
		# TASK_49: "rests" (on both rims of a pit) or "stalk" (on giant mushroom stems): no hanging roots
		if String(d.type) == "walkway" and not d.has("rests") and not d.has("stalk"):
			for x in [x1 * 0.08, x1 * 0.92]:
				var r := HangRope.new()
				r.wd = KitArt.world(level)
				r.position = Vector2(x, y1 * x / maxf(x1, 1.0) + 4.0)
				r.z_index = -2
				add_child(r)

	func _draw() -> void:
		var x1 := float(d.x1) - float(d.x0)
		var y1 := float(d.get("y1", d.y)) - float(d.y)
		var name: String = {"bridge": "props/items/p20", "log": "props/items/p19", "walkway": "kit/%s_05" % KitArt.world(level)}[String(d.type)]
		if String(d.get("art", "")) != "":
			var bt := Props.ap(String(d.art))
			if bt != null:
				var bl := Vector2(x1, y1).length()
				var bh := (bl + 80.0) * float(bt.get_height()) / float(bt.get_width())
				draw_set_transform(Vector2.ZERO, atan2(y1, x1), Vector2.ONE)
				draw_texture_rect(bt, Rect2(-50.0, -bh * 0.3, bl + 80.0, bh), false)
				draw_set_transform(Vector2.ZERO)
				return
		if d.has("stalk"):                                   # the giant mushrooms that carry a crown's boards down to the ground
			var foot := float(d.stalk) - float(d.y)
			if level != null and foot <= 0.0:                 # (L8-A writes a length: the stems go down to the ground that is really there)
				foot = level.floor_below(float(d.x0) + x1 * 0.5, float(d.y) + 60.0) - float(d.y)
			for sx in [x1 * 0.2, x1 * 0.8]:
				KitArt.mushroom(self, "cap_red" if sx < x1 * 0.5 else "cap_amber", sx, 34.0, x1 * 0.62 + 40.0, foot, KitArt.tone(KitArt.world(level)), 0.0, KitArt.world(level))
		var t := Props.tex(name)
		if t == null:
			return
		var plen := Vector2(x1, y1).length()
		var thick: float = {"bridge": 150.0, "log": 96.0, "walkway": 88.0 if KitArt.world(level) == "new" else 74.0}[String(d.type)]
		var top: float = {"bridge": 0.55, "log": 0.3, "walkway": 0.35}[String(d.type)]
		draw_set_transform(Vector2.ZERO, atan2(y1, x1), Vector2.ONE)
		if String(d.type) == "walkway":
			# planks in their own proportion, repeated along the walk (not one stretched picture)
			var seg: float = thick * t.get_width() / t.get_height()
			var x := -20.0
			while x < plen + 20.0:
				draw_texture_rect(t, Rect2(x, -thick * top, seg, thick), false)
				x += seg * 0.86
		else:
			draw_texture_rect(t, Rect2(-24, -thick * top, plen + 48, thick), false)
		draw_set_transform(Vector2.ZERO)
		var t_ms := Time.get_ticks_msec() * 0.001
		if d.get("glow", false):
			# Tikkit lights the sound log: a warm pulse along it
			var pa := 0.18 + 0.1 * sin(t_ms * 3.0)
			draw_line(Vector2(0, -thick * top * 0.9), Vector2(x1, y1 - thick * top * 0.9), Color(1.0, 0.85, 0.45, pa), 14.0)
		if d.get("mark", false) and (Deeds.has("bridge_wedges") or level.get("deed_flags").has("bridge_wedges")):
			# the sign the wedges leave on the bridge (deed bridge_wedges), cut into the middle of the plank
			var mid := Vector2(x1 * 0.5, y1 * 0.5 - 30.0)
			draw_arc(mid, 26.0, 0.0, TAU, 28, Color(1.0, 0.85, 0.4, 0.85), 4.0)
			draw_line(mid + Vector2(-16, 12), mid + Vector2(0, -18), Color(1.0, 0.85, 0.4, 0.85), 4.0)
			draw_line(mid + Vector2(0, -18), mid + Vector2(16, 12), Color(1.0, 0.85, 0.4, 0.85), 4.0)

	func _process(_delta: float) -> void:
		if d.get("glow", false) or d.get("mark", false):
			queue_redraw()


## OB03 a cracked root over a gap: after a step it shakes 0.6 s (cracks), falls, and grows back after 3 s.
class Crumble extends Node2D:
	var d: Dictionary
	var level: Node
	var _body: StaticBody2D
	var _state := 0
	var _t := 0.0
	var _drop := 0.0

	func _ready() -> void:
		var w := float(d.get("w", 240.0))
		_body = Props.one_way_body(self, Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0))

	## seconds it still carries a hero (tests): 9.9 while untouched, the tremble's rest, 0 while it is down
	func solid_left() -> float:
		return 9.9 if _state == 0 else (_t if _state == 1 else 0.0)

	func _physics_process(delta: float) -> void:
		var hero: HeroBody = level.hero
		match _state:
			0:
				if hero and hero.is_on_floor() and absf(hero.global_position.x - global_position.x) < float(d.get("w", 240.0)) * 0.5 \
						and absf(hero.global_position.y - global_position.y) < 24.0:
					_state = 1
					_t = 0.6
			1:
				_t -= delta
				if _t <= 0.0:
					_state = 2
					_t = 3.0
					_body.get_child(0).set_deferred("disabled", true)
			2:
				_t -= delta
				_drop += delta * 900.0
				if _t <= 0.0:
					_state = 0
					_drop = 0.0
					_body.get_child(0).set_deferred("disabled", false)
		queue_redraw()

	func _draw() -> void:
		var t := Props.tex("props/setpieces/p51")
		var w := float(d.get("w", 240.0))
		var shake := Vector2(sin(Time.get_ticks_msec() * 0.09) * 3.0, 0) if _state == 1 else Vector2.ZERO
		if _state == 2 and _drop > 900.0:
			return
		var a := 1.0 if _state != 2 else clampf(1.0 - _drop / 900.0, 0.0, 1.0)
		var lp := Props.ap("leaf_shake" if _state == 1 else "leaf_plat")
		if lp != null:
			var lw := w * 1.25
			var lh := lw * float(lp.get_height()) / float(lp.get_width())
			draw_texture_rect(lp, Rect2(Vector2(-lw * 0.5, -lh * 0.16) + shake + Vector2(0, _drop), Vector2(lw, lh)), false, Color(1, 1, 1, a))
			return
		if t:
			draw_texture_rect(t, Rect2(Vector2(-w * 0.55, -14) + shake + Vector2(0, _drop), Vector2(w * 1.1, w * 0.42)), false, Color(1, 1, 1, a))
		if _state == 1:
			draw_line(Vector2(-20, -4) + shake, Vector2(8, 14) + shake, Color(0.1, 0.08, 0.06, 0.8), 3.0)


## OB01 a springing root on the path: it shrinks into the ground (0.8 s, a wrinkle and dust) and pops up (0.5 s).
## While up it is a hump: running into it pushes the hero back a little (no harm in level 1) - jump over it.
class RootPop extends Area2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0
	var up := 1.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1
		var s := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(150, 50)
		s.shape = r
		s.position = Vector2(0, -25)
		add_child(s)
		_t = fposmod(position.x * 0.003, 2.6)

	func _physics_process(delta: float) -> void:
		_t = fposmod(_t + delta, 2.6)
		# 0-1.3 up, 1.3-2.1 shrinking (warning), 2.1-2.6 popping
		up = 1.0 if _t < 1.3 else (1.0 - smoothstep(1.3, 2.1, _t)) if _t < 2.1 else smoothstep(2.1, 2.6, _t)
		if up > 0.5:
			for b in get_overlapping_bodies():
				if b is HeroBody and b.is_on_floor():
					b.velocity.x = -signf(b.velocity.x if absf(b.velocity.x) > 1.0 else 1.0) * 260.0
		queue_redraw()

	func _draw() -> void:
		var t := Props.tex("props/envA_new/p15")
		if t:
			var h := 70.0 * maxf(up, 0.08)
			draw_texture_rect(t, Rect2(-95, 4 - h, 190, h + 6), false)
		if _t > 1.3 and _t < 2.1:
			for i in 3:
				draw_circle(Vector2(-50 + i * 50, -4 - fposmod(_t * 60.0 + i * 13.0, 20.0)), 5.0, Color(0.8, 0.75, 0.65, 0.6))


## Hanging moss in front of the camera that hides a nook: it fades when the hero comes near.
class HideMoss extends Node2D:
	var d: Dictionary
	var level: Node

	func _ready() -> void:
		z_index = 20

	func _process(_delta: float) -> void:
		var hero: Node2D = level.hero
		var near: bool = hero != null and absf(hero.global_position.x - global_position.x) < 230.0 and absf(hero.global_position.y - global_position.y) < 320.0
		modulate.a = lerpf(modulate.a, 0.22 if near else 1.0, 0.1)

	func _draw() -> void:
		var t := Props.tex("props/envB/p20")
		var h := float(d.get("h", 520.0))
		for k in 3:
			Props.draw_at(self, t, Vector2((k - 1) * 150.0, 0), h * (1.0 - absf(k - 1) * 0.12), k == 1, Color(0.72, 0.8, 0.74))


## A dew pouch: touching it sends its drops flying to the hero.
class Chest extends Area2D:
	var d: Dictionary
	var level: Node
	var found := false
	var _t := 0.0

	func _ready() -> void:
		add_to_group("hidden")
		collision_layer = 0
		collision_mask = 1
		var s := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 70.0
		s.shape = c
		s.position = Vector2(0, -50)
		add_child(s)
		body_entered.connect(func(b):
			if b is HeroBody and not found:
				found = true
				level.call_deferred("burst_dew", global_position + Vector2(0, -80), int(d.get("drops", 5)), b)
				queue_redraw())

	func _process(delta: float) -> void:
		_t += delta
		if not found:
			queue_redraw()

	func _draw() -> void:
		Props.contact(self, Vector2(0, 2), 120.0)
		if not found:
			draw_circle(Vector2(0, -50), 60.0 + sin(_t * 4.0) * 5.0, Color(0.96, 0.78, 0.36, 0.22))
		Props.draw_at(self, Props.tex("props/items/p12"), Vector2(0, 8), 110.0, false, Color(1, 1, 1, 0.45) if found else Color.WHITE)


## A rock column between the cave roof and the floor: tapered, with the ground's painted rock, dim and cool; its foot
## fades into the floor's fog. Behind the hero (no collision).
class Column extends Node2D:
	var d: Dictionary
	var level: Node

	func _ready() -> void:
		z_index = -3
		var w := float(d.get("w", 150.0))
		var y1 := float(d.get("y1", 400.0)) - global_position.y
		var rock: Texture2D = load("res://art/ground/new_rock.png") if ResourceLoader.exists("res://art/ground/new_rock.png") else null
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([Vector2(-w * 0.75, 0), Vector2(w * 0.75, 0), Vector2(w * 0.36, y1 * 0.5), Vector2(w * 0.62, y1), Vector2(-w * 0.62, y1), Vector2(-w * 0.36, y1 * 0.5)])
		poly.texture = rock
		poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		var uv := PackedVector2Array()
		for q in poly.polygon:
			uv.append((q + Vector2(global_position.x, 0.0)) / 1.4)
		poly.uv = uv
		poly.color = Color(0.46, 0.5, 0.62)
		add_child(poly)
		# the glow of the cave in its crevices
		var fade := Polygon2D.new()
		fade.polygon = PackedVector2Array([Vector2(-w * 0.8, y1 * 0.55), Vector2(w * 0.8, y1 * 0.55), Vector2(w * 0.7, y1 + 6.0), Vector2(-w * 0.7, y1 + 6.0)])
		fade.vertex_colors = PackedColorArray([Color(0.05, 0.08, 0.12, 0.0), Color(0.05, 0.08, 0.12, 0.0), Color(0.05, 0.08, 0.12, 0.55), Color(0.05, 0.08, 0.12, 0.55)])
		add_child(fade)


## Living scenery (CLAUDE.md rule 14): nothing stands still.
##   mist         low mist banks drifting along the ground          {x, y, w, color}
##   rays         slanted light shafts that breathe                   {x, y, h, w, color}
##   glow_flower  a pulsing bioluminescent bulb on a stem (Add light) {x, y, color}
##   drip         a water drop falls from the roof, a ring on the floor {x, y, h}
##   butterflies  a few that flutter in loops                          {x, y, r, n, color}
class Life extends Node2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0
	var _mist: Living.Mist
	var _seed := 0.0
	var _glow: Texture2D

	func _ready() -> void:
		_seed = float(int(global_position.x) % 97)
		_t = _seed * 0.37
		var kind := String(d.kind)
		if Quality.low and kind != "glow_flower":
			visible = false                  # low quality: only the cheap glow flowers stay
			set_process(false)
			return
		if kind == "mist":
			_mist = Living.Mist.new()
			_mist.width = float(d.get("w", 1400.0))
			_mist.y = 0.0
			_mist.thick = float(d.get("thick", 120.0))
			_mist.color = Color(d.get("color", [0.8, 0.85, 0.9, 0.16])[0], d.get("color", [0.8, 0.85, 0.9, 0.16])[1], d.get("color", [0.8, 0.85, 0.9, 0.16])[2], d.get("color", [0.8, 0.85, 0.9, 0.16])[3])
			_mist.drift = 22.0
			_mist.position.x = -_mist.width * 0.5
			add_child(_mist)
			z_index = 8
		elif kind == "glow_flower" or kind == "butterflies" or kind == "drip":
			z_index = 3
			var m := CanvasItemMaterial.new()
			m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			material = m if kind != "drip" else null
			_glow = BowShot._soft_dot()
		elif kind == "rays":
			z_index = -2
			var m2 := CanvasItemMaterial.new()
			m2.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			material = m2

	func _process(delta: float) -> void:
		_t += delta
		if String(d.kind) != "mist":
			queue_redraw()

	func _col(a := 1.0) -> Color:
		var c: Array = d.get("color", [1.0, 0.9, 0.6])
		return Color(c[0], c[1], c[2], a)

	func _draw() -> void:
		match String(d.kind):
			"rays":
				var h := float(d.get("h", 700.0))
				var w := float(d.get("w", 160.0))
				for i in 3:
					var sway := sin(_t * 0.35 + i * 1.7 + _seed) * 18.0
					var br := 0.45 + 0.35 * sin(_t * 0.5 + i * 2.1 + _seed)
					var top_x := -60.0 + i * 70.0 + sway
					var poly := PackedVector2Array([Vector2(top_x, 0), Vector2(top_x + w * 0.5, 0), Vector2(top_x + w * 0.5 + h * 0.45 + w * 0.3, h), Vector2(top_x + h * 0.45 - w * 0.2, h)])
					var c0 := _col(0.12 * br)
					var c1 := _col(0.0)
					draw_polygon(poly, PackedColorArray([c0, c0, c1, c1]))
			"glow_flower":
				var pulse := 0.55 + 0.45 * sin(_t * 1.8 + _seed)
				draw_line(Vector2.ZERO, Vector2(sin(_t * 0.8 + _seed) * 4.0, -64.0), Color(0.35, 0.6, 0.55, 0.9), 4.0)
				var tip := Vector2(sin(_t * 0.8 + _seed) * 4.0, -68.0)
				draw_set_transform(tip, 0.0, Vector2.ONE * (0.7 + 0.5 * pulse))
				draw_texture(_glow, Vector2(-64, -64), _col(0.85 * pulse))
				draw_set_transform(Vector2.ZERO)
				draw_circle(tip, 7.0, _col(0.9))
			"drip":
				var h := float(d.get("h", 280.0))
				var cyc := fposmod(_t * 0.5 + _seed * 0.11, 1.0)
				if cyc < 0.7:
					var y := h * (cyc / 0.7) * (cyc / 0.7) - 10.0
					draw_circle(Vector2(0, y), 4.0, Color(0.7, 0.85, 1.0, 0.85))
				else:
					var k := (cyc - 0.7) / 0.3
					draw_set_transform(Vector2(0, h), 0.0, Vector2(1.0, 0.28))
					draw_arc(Vector2.ZERO, 6.0 + 38.0 * k, 0.0, TAU, 20, Color(0.75, 0.88, 1.0, 0.6 * (1.0 - k)), 3.0)
					draw_set_transform(Vector2.ZERO)
			"butterflies":
				var r := float(d.get("r", 220.0))
				for i in int(d.get("n", 3)):
					var a := _t * (0.5 + 0.13 * i) + i * 2.3 + _seed
					var p := Vector2(cos(a) * r, sin(a * 1.3) * r * 0.35 - 90.0 - i * 28.0)
					var flap := absf(sin(_t * 14.0 + i * 1.9))
					draw_set_transform(p, 0.0, Vector2(0.4 + 0.6 * flap, 1.0))
					draw_texture(_glow, Vector2(-16, -16) * 0.8, _col(0.9))
					draw_set_transform(Vector2.ZERO)


## A work spot of the young grandfather (TASK_10): stand on it and keep a finger down for `hold` seconds: he works with
## the hammer (the rig's work pose) and a ring fills. When it is full the deed is stored (Deeds) and shown. Never required
## to get through the level (the new part has a way without it): the spot only gives the short way / a reward.
##   roots  binds the roots across the gap (deed root_bridge: the new part gets its root bridge)
##   pod    opens the seed pod of the egg at the nest (deed egg_opened)
class WorkSpot extends Area2D:
	var d: Dictionary
	var level: Node
	var progress := 0.0
	var done := false
	var _t := 0.0
	var _hero_in := false

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1
		var sh := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(240, 260)
		sh.shape = r
		sh.position = Vector2(0, -130)
		add_child(sh)
		add_to_group("workspot")
		z_index = 4
		if Deeds.has(String(d.deed)):
			pass            # done in an earlier play: it can be done again (nothing changes)

	func hold_time() -> float:
		return float(d.get("hold", 1.2))

	func _physics_process(delta: float) -> void:
		_t += delta
		var hero: HeroBody = level.hero
		var ctl: TouchControl = hero.control if hero != null else null
		var inside := false
		for b in get_overlapping_bodies():
			if b == hero:
				inside = true
		var working: bool = inside and not done and hero.is_on_floor() and absf(hero.velocity.x) < 60.0 and ctl != null and ctl.holding
		if hero != null:
			if working:
				hero.set_meta("working", true)
			elif hero.get_meta("working", false) and inside_owner(hero):
				hero.set_meta("working", false)
		if working:
			progress += delta
			if progress >= hold_time():
				_complete()
		else:
			progress = maxf(0.0, progress - delta * 1.5)
		_hero_in = inside
		queue_redraw()

	func inside_owner(hero: HeroBody) -> bool:
		return true

	func _complete() -> void:
		done = true
		var hero: HeroBody = level.hero
		hero.set_meta("working", false)
		var key := String(d.deed)
		var parts := int(d.get("parts", 1))
		if parts > 1:
			# a deed of several work spots (the two wedges of level 2): each spot keeps its own mark, the deed is done
			# when all of them are
			Deeds.set_done("%s_%d" % [key, int(d.get("part", 1))])
			level.call("add_dew", 5)
			for i in range(1, parts + 1):
				if not Deeds.has("%s_%d" % [key, i]):
					level.call("_banner", Strings.t("deed_" + key + "_part"))
					return
		Deeds.set_done(key)
		level.call("_banner", Strings.t("deed_" + key))
		if parts <= 1:
			level.call("add_dew", 5)
		var c: Companion = level.companion
		if c != null:
			c.cheer()
		if level.has_method("deed_done"):
			level.call("deed_done", key)

	func _draw() -> void:
		var kind := String(d.get("kind", "roots"))
		var pulse := 0.5 + 0.5 * sin(_t * 3.0)
		Props.contact(self, Vector2(0, 2), 150.0)
		if kind == "wedge":
			# a wedge of dry oak and a mallet at the foot of the bridge's pier: driven in, the pier is locked
			var drive := 1.0 if done else progress / hold_time()
			draw_rect(Rect2(-70, -150, 36, 150), Color(0.42, 0.3, 0.2))
			draw_rect(Rect2(-70, -150, 12, 150), Color(0.55, 0.4, 0.26))
			var wy := -34.0 - 70.0 * (1.0 - drive)
			draw_colored_polygon(PackedVector2Array([Vector2(-34, wy), Vector2(44, wy + 40), Vector2(-34, wy + 40)]), Color(0.78, 0.6, 0.36))
			draw_polyline(PackedVector2Array([Vector2(-34, wy), Vector2(44, wy + 40), Vector2(-34, wy + 40), Vector2(-34, wy)]), Color(0.3, 0.2, 0.12), 3.0)
			if not done:
				var swing := sin(_t * 6.0) * 0.5 if progress > 0.0 else 0.0
				draw_set_transform(Vector2(30, wy - 40), swing, Vector2.ONE)
				draw_line(Vector2(0, 0), Vector2(0, 46), Color(0.4, 0.28, 0.16), 6.0)
				draw_rect(Rect2(-18, -12, 36, 22), Color(0.5, 0.36, 0.22))
				draw_set_transform(Vector2.ZERO)
			else:
				draw_circle(Vector2(-10, -90), 12.0, Color(1.0, 0.85, 0.4, 0.8))
		elif kind == "sluice":
			# the owner's sluice gate (setpiece_waterfall_side): shut gate -> open gate as the work fills
			var k2 := 1.0 if done else progress / hold_time()
			var shut := Props.tex("props/waterfall/sluice_closed")
			var open := Props.tex("props/waterfall/sluice_open")
			Props.draw_at(self, shut, Vector2(0, 2), 250.0, false, Color(1, 1, 1, 1.0 - k2))
			Props.draw_at(self, open, Vector2(0, 2), 250.0, false, Color(1, 1, 1, k2))
			if done:
				draw_circle(Vector2(0, -120), 12.0, Color(0.6, 0.9, 1.0, 0.8))
		elif kind == "plant":
			# soft soil: the seed is pressed in, a sprout rises as the work fills
			var gr := 1.0 if done else progress / hold_time()
			var soil := Props.ap("soil")
			if soil != null:
				Props.draw_at(self, soil, Vector2(0, 4), 90.0)
				if gr > 0.0:
					var sp := Props.ap("sprout" if gr < 1.0 else "sapling_big")
					Props.draw_at(self, sp, Vector2(0, -2), 80.0 + 130.0 * gr, false, Color(1, 1, 1, clampf(gr * 2.0, 0.0, 1.0)))
				if done:
					draw_circle(Vector2(0, -250), 12.0, Color(1.0, 0.9, 0.5, 0.8))
				_draw_ring(pulse)
				return
			draw_circle(Vector2(0, -10), 70.0, Color(0.34, 0.24, 0.16))
			draw_circle(Vector2(0, -16), 46.0, Color(0.44, 0.32, 0.2))
			if gr > 0.0:
				draw_line(Vector2(0, -20), Vector2(0, -20.0 - 90.0 * gr), Color(0.4, 0.75, 0.38), 8.0)
				draw_circle(Vector2(-18, -50.0 - 70.0 * gr), 16.0 * gr, Color(0.45, 0.8, 0.4))
				draw_circle(Vector2(18, -60.0 - 70.0 * gr), 16.0 * gr, Color(0.45, 0.8, 0.4))
			if done:
				draw_circle(Vector2(0, -150), 12.0, Color(1.0, 0.9, 0.5, 0.8))
		elif kind == "stone":
			# the song stone of level 8 A: part 1 = the little stone on its bed (hold: it is picked up and glows over the hero), part 2 = the altar
			# (an obelisk that wakes as the stone is set into it)
			var k3 := 1.0 if done else progress / hold_time()
			if int(d.get("part", 1)) == 1:
				Props.contact(self, Vector2(0, 2), 120.0)
				Props.draw_at(self, Props.tex("ch01_items/guardian_lair_side/stone_c"), Vector2(0, 6), 130.0, false, Color(1, 1, 1, 1.0 - 0.8 * k3))
				draw_circle(Vector2(0, -80), 40.0 + 10.0 * pulse + 40.0 * k3, Color(1.0, 0.88, 0.45, 0.18 + 0.3 * k3))
			else:
				var nm2 := "obelisk_lit" if done else ("obelisk_mid" if k3 > 0.4 else "obelisk_dim")
				Props.contact(self, Vector2(0, 2), 150.0)
				Props.draw_at(self, Props.tex("ch01_items/guardian_lair_side/" + nm2), Vector2(0, 8), 300.0)
				if done:
					draw_circle(Vector2(0, -170), 120.0, Color(1.0, 0.88, 0.45, 0.2 + 0.1 * pulse))
		elif kind == "roots":
			# two roots reaching toward each other across the gap; when the deed is done they are knotted into a bridge
			var tie := 1.0 if done else progress / hold_time()
			for side in [-1.0, 1.0]:
				var a := Vector2(side * 90.0, 0)
				var b := Vector2(side * lerpf(90.0, 8.0, tie), -30.0 - 34.0 * tie)
				draw_polyline(PackedVector2Array([a, a.lerp(b, 0.5) + Vector2(0, -26), b]), Color(0.36, 0.26, 0.16), 14.0)
				draw_polyline(PackedVector2Array([a, a.lerp(b, 0.5) + Vector2(0, -26), b]), Color(0.52, 0.38, 0.22), 7.0)
			if done:
				draw_circle(Vector2(0, -66), 12.0, Color(1.0, 0.85, 0.4, 0.8))
		else:
			# the seed pod of the egg: a pale husk that splits as the work fills, golden light inside
			var split := 1.0 if done else progress / hold_time()
			var nest := Props.ap("nest") if String(d.deed) == "seed_planted" else null
			if nest != null:
				Props.draw_at(self, nest, Vector2(0, 6), 110.0)
				if not done:
					Props.draw_at(self, Props.ap("seed"), Vector2(0, -34.0 - 18.0 * split), 70.0, false, Color(1, 1, 1, 1.0 - split * 0.7))
				draw_circle(Vector2(0, -60), 40.0 + 20.0 * split, Color(1.0, 0.85, 0.4, 0.12 + 0.3 * split))
				_draw_ring(pulse)
				return
			draw_set_transform(Vector2(0, -60), 0.0, Vector2(0.8, 1.0))
			draw_circle(Vector2.ZERO, 58.0 + 6.0 * pulse * (1.0 - split) + 14.0 * split, Color(1.0, 0.82, 0.35, 0.18 + 0.4 * split))
			draw_set_transform(Vector2.ZERO)
			draw_set_transform(Vector2(0, -60), 0.0, Vector2(0.8, 1.0))
			draw_circle(Vector2.ZERO, 42.0, Color(0.78, 0.7, 0.52))
			draw_circle(Vector2.ZERO, 36.0, Color(0.9, 0.84, 0.66) if not done else Color(1.0, 0.9, 0.55))
			draw_set_transform(Vector2.ZERO)
			if split > 0.0:
				draw_line(Vector2(-10, -90), Vector2(4, -62), Color(0.25, 0.18, 0.1), 3.0)
				draw_line(Vector2(4, -62), Vector2(-6, -40), Color(0.25, 0.18, 0.1), 3.0)
		_draw_ring(pulse)

	func _draw_ring(pulse: float) -> void:
		# the ring that shows the work (appears when the hero stands on the spot)
		if _hero_in or progress > 0.0:
			var k := 1.0 if done else progress / hold_time()
			draw_arc(Vector2(0, -190), 34.0, -PI * 0.5, -PI * 0.5 + TAU, 40, Color(0, 0, 0, 0.35), 10.0)
			draw_arc(Vector2(0, -190), 34.0, -PI * 0.5, -PI * 0.5 + TAU * k, 40, Color(1.0, 0.85, 0.4), 8.0)
		elif not done:
			draw_arc(Vector2(0, -190), 22.0 + 4.0 * pulse, 0.0, TAU, 32, Color(1.0, 0.9, 0.55, 0.5), 4.0)


## A coin or a heart lying on the way (TASK_17-ت; art/ch01_items/pickups): it bobs and glints, a touch collects it (a burst of
## light, the HUD counter changes). Coins and hearts are on the main way, on branches and in hidden places.
class Pickup extends Area2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0
	var _taken := false
	var _tex: Texture2D

	func _ready() -> void:
		var kind := String(d.get("kind", "coin"))
		_tex = load("res://art/ch01_items/pickups/%s.png" % {"heart": "heart", "arrows": "arrows_bundle"}.get(kind, "coin_front"))
		collision_layer = 0
		collision_mask = 1
		var sh := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 44.0
		sh.shape = c
		add_child(sh)
		add_to_group("pickup")
		_t = position.x * 0.013
		if kind == "arrows" and bool(d.get("rest", true)):     # ("rest": false = it lies on a built platform, floor_below knows only ground)
			_rest.call_deferred()
		z_index = 8
		body_entered.connect(func(b):
			if b is HeroBody and not _taken:
				take())

	## the pack of arrows lies on the real ground under it (rule 17), never in the air
	func _rest() -> void:
		if level != null and level.has_method("floor_below"):
			var fy: float = level.floor_below(global_position.x, global_position.y - 260.0)
			if fy != INF:
				global_position.y = fy

	func take() -> void:
		_taken = true
		if String(d.get("kind", "")) == "arrows":
			level.call("add_pickup", "arrows", global_position, int(d.get("n", 4)))
		else:
			level.call("add_pickup", String(d.get("kind", "coin")), global_position)
		var tw := create_tween()
		tw.tween_property(self, "position:y", position.y - 60.0, 0.3)
		tw.parallel().tween_property(self, "scale", Vector2(1.7, 1.7), 0.3)
		tw.parallel().tween_property(self, "modulate:a", 0.0, 0.3)
		tw.tween_callback(queue_free)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if _tex == null:
			return
		var k := String(d.get("kind", "coin"))
		if k == "arrows":                     # TASK_37 row 2: the bundle LIES on the ground (rule 17), leaning; a slow glow says "take me"
			Props.contact(self, Vector2(0, 2), 90.0)
			var ah := 78.0
			var aw := ah * float(_tex.get_width()) / float(_tex.get_height())
			var pulse := 1.0 + 0.04 * sin(_t * 3.0)
			draw_set_transform(Vector2(0, -ah * 0.42), 0.55, Vector2(pulse, pulse))
			draw_texture_rect(_tex, Rect2(-aw * 0.5, -ah * 0.5, aw, ah), false)
			draw_set_transform(Vector2.ZERO)
			return
		if k == "wedge" or k == "rope":       # Q141 PLACEHOLDER (code shapes, art list): a wooden wedge / a coiled rope lying on the board
			Props.contact(self, Vector2(0, 2), 70.0)
			var gl2 := 0.5 + 0.5 * sin(_t * 3.0)
			draw_circle(Vector2(0, -22), 34.0, Color(1.0, 0.82, 0.48, 0.12 + 0.1 * gl2))
			if k == "wedge":
				draw_colored_polygon(PackedVector2Array([Vector2(-26, 0), Vector2(26, 0), Vector2(26, -30)]), Color("8a5a2b"))
				draw_line(Vector2(-20, -2), Vector2(22, -26), Color("a9794a"), 3.0)
			else:
				for i in 3:
					draw_arc(Vector2(0, -16), 20.0 - i * 6.0, 0, TAU, 20, Color("c8a15a").darkened(0.1 * i), 5.0)
			return
		var bob := sin(_t * 3.0) * 6.0
		var h := 84.0 if k == "heart" else 70.0
		var w := h * float(_tex.get_width()) / float(_tex.get_height())
		var sx := 1.0
		if k == "coin":
			sx = absf(cos(_t * 2.2)) * 0.8 + 0.2           # the coin turns
		draw_set_transform(Vector2(0, bob - 6.0), 0.0, Vector2(sx, 1.0))
		draw_texture_rect(_tex, Rect2(-w * 0.5, -h * 0.5, w, h), false)
		draw_set_transform(Vector2.ZERO)
		var gl := 0.5 + 0.5 * sin(_t * 4.0)
		draw_circle(Vector2(w * 0.2, -h * 0.25 + bob), 3.0 + 2.0 * gl, Color(1, 1, 0.8, 0.35 + 0.4 * gl))


## OB09 a wet rock along the ground: the hero slips (see HeroBody.slip). A glossy sheen + running wet streaks warn.
class WetRock extends Area2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1
		var sh := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		var w := float(d.x1) - float(d.x0)
		r.size = Vector2(w, 220)
		sh.shape = r
		sh.position = Vector2(w * 0.5, -90)
		add_child(sh)
		z_index = 2
		position = Vector2(float(d.x0), 0)

	func _physics_process(delta: float) -> void:
		_t += delta
		for b in get_overlapping_bodies():
			if b is HeroBody:
				b.slip = 1.0
		queue_redraw()

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		var x := 0.0
		var prev := Vector2.INF
		var wr := Props.ap("wetrock")
		if wr != null:
			var tw := 190.0
			var tx := 0.0
			while tx < w:
				var ty: float = level.call("snap_y", float(d.x0) + tx + tw * 0.5, float(d.y))
				Props.fit(self, wr, Rect2(tx - 10.0, ty - 144.0, tw + 20.0, 150.0), Color(1, 1, 1, 0.95))
				tx += tw * 0.8
		while x <= w:
			var y: float = level.call("snap_y", float(d.x0) + x, float(d.y))
			var p := Vector2(x, y)
			if prev != Vector2.INF:
				draw_line(prev + Vector2(0, 4), p + Vector2(0, 4), Color(0.62, 0.86, 0.95, 0.5), 9.0)
				draw_line(prev + Vector2(0, 1), p + Vector2(0, 1), Color(1, 1, 1, 0.55), 3.0)
			prev = p
			x += 40.0
		# glints sliding along the sheen
		for i in 4:
			var gx := fmod(_t * 60.0 + i * w / 4.0, w)
			var gy: float = level.call("snap_y", float(d.x0) + gx, float(d.y))
			draw_line(Vector2(gx, gy), Vector2(gx + 26.0, gy), Color(1, 1, 1, 0.8), 3.0)


## OB10 a stream across the way: it pushes the hero sideways while he is in it (a wave pattern runs along it).
class Current extends Area2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1
		var sh := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		var w := float(d.x1) - float(d.x0)
		r.size = Vector2(w, 260)
		sh.shape = r
		sh.position = Vector2(w * 0.5, -120)
		add_child(sh)
		z_index = 3
		position = Vector2(float(d.x0), 0)
		if bool(d.get("petals", false)) and Props.ap("petal_wind") != null:
			# TASK_26: the petal wind (painted swath) as a particle layer drifting with the push, over the whole stretch
			var pp := CPUParticles2D.new()
			pp.texture = Props.ap("petal_wind")
			pp.amount = 7
			pp.lifetime = 5.0
			pp.preprocess = 5.0
			pp.local_coords = false
			pp.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			pp.emission_rect_extents = Vector2(w * 0.5, 120.0)
			pp.position = Vector2(w * 0.5, float(d.get("y", 900.0)) - 140.0)
			var dirx := signf(float(d.get("push", -300.0)))
			pp.direction = Vector2(dirx, -0.15)
			pp.spread = 12.0
			pp.initial_velocity_min = 90.0
			pp.initial_velocity_max = 150.0
			pp.gravity = Vector2(0, 14)
			pp.scale_amount_min = 0.12
			pp.scale_amount_max = 0.2
			pp.angle_min = -15.0
			pp.angle_max = 15.0
			var gr := Gradient.new()
			gr.set_color(0, Color(1, 1, 1, 0.0))
			gr.add_point(0.2, Color(1, 1, 1, 0.8))
			gr.set_color(1, Color(1, 1, 1, 0.0))
			pp.color_ramp = gr
			pp.z_index = 4
			add_child(pp)

	func _physics_process(delta: float) -> void:
		_t += delta
		var push := float(d.get("push", -300.0))
		for b in get_overlapping_bodies():
			if b is HeroBody:
				b.velocity.x += push * delta * (1.0 if b.is_on_floor() else 0.5)
		queue_redraw()

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		var dir := signf(float(d.get("push", -300.0)))
		var cu := Props.ap("water_current")
		if cu != null:
			var seg := 300.0
			var sx0 := 0.0
			while sx0 < w:
				var sy: float = level.call("snap_y", float(d.x0) + sx0 + seg * 0.5, float(d.y))
				Props.fit(self, cu, Rect2(sx0, sy - 120.0 + 14.0, minf(seg + 30.0, w - sx0 + 30.0), 130.0), Color(1, 1, 1, 0.92), dir > 0.0)
				sx0 += seg
		for i in 6:
			var gx := fmod(_t * 120.0 * dir + i * w / 6.0 + w * 10.0, w)
			var gy: float = level.call("snap_y", float(d.x0) + gx, float(d.y)) - 6.0
			draw_line(Vector2(gx, gy), Vector2(gx + 50.0 * dir, gy - 6.0), Color(0.75, 0.93, 1.0, 0.75), 5.0)
			draw_line(Vector2(gx + 10.0, gy - 22.0), Vector2(gx + 44.0 * dir, gy - 26.0), Color(0.85, 0.97, 1.0, 0.4), 3.0)


## OB11 a drop from the roof: a round shadow on the ground grows for 0.5 s, then the drop lands; standing in it = a push back (no harm).
class DripHazard extends Node2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0
	var _hit := false

	func _process(delta: float) -> void:
		_t += delta
		var period := float(d.get("period", 2.5))
		var ph := fmod(_t + float(d.x) * 0.001, period)
		var gy: float = level.call("snap_y", float(d.x), float(d.y))
		if ph < 0.5:
			_hit = false
		if ph >= 0.5 and not _hit and ph < 0.62:
			_hit = true
			var hero: HeroBody = level.get("hero")
			if hero != null and absf(hero.global_position.x - float(d.x)) < 46.0 and absf(hero.global_position.y - gy) < 170.0:
				if not level.call("hurt", float(d.x), "drip"):
					hero.velocity = Vector2(signf(hero.global_position.x - float(d.x) + 0.1) * 460.0, -430.0)
		queue_redraw()

	func _draw() -> void:
		var period := float(d.get("period", 2.5))
		var ph := fmod(_t + float(d.x) * 0.001, period)
		var gy: float = float(level.call("snap_y", float(d.x), float(d.y))) - position.y
		var gx := 0.0
		if ph < 0.5:
			var k := ph / 0.5
			draw_set_transform(Vector2(gx, gy), 0.0, Vector2(1.0, 0.25))
			draw_circle(Vector2.ZERO, 14.0 + 26.0 * k, Color(0.05, 0.1, 0.18, 0.25 + 0.35 * k))
			draw_set_transform(Vector2.ZERO)
			var top: float = float(d.get("top", gy - 420.0))
			var dy := lerpf(top, gy - 30.0, k * k)
			draw_circle(Vector2(gx, dy), 7.0, Color(0.7, 0.92, 1.0, 0.9))
			draw_colored_polygon(PackedVector2Array([Vector2(gx - 6, dy), Vector2(gx, dy - 22), Vector2(gx + 6, dy)]), Color(0.7, 0.92, 1.0, 0.9))
		elif ph < 0.8:
			var k2 := (ph - 0.5) / 0.3
			var dp := Props.ap("drip")
			if dp != null:
				Props.draw_at(self, dp, Vector2(gx, gy + 8.0), 120.0, false, Color(1, 1, 1, 1.0 - k2 * 0.6))
			for i in 6:
				var a := -PI * (0.15 + 0.7 * float(i) / 5.0)
				draw_circle(Vector2(gx, gy) + Vector2(cos(a), sin(a)) * (10.0 + 40.0 * k2), 4.0 * (1.0 - k2), Color(0.8, 0.95, 1.0, 0.9))


## The falling curtain of a waterfall: moving white-blue streaks, spray at the foot (CODE-DRAWN PLACEHOLDER: comms/ART_REQUESTS). After the
## deed water_diverted it falls thin (half the width).
class Waterfall extends Node2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0

	func _ready() -> void:
		z_index = 8                         # the hero walks BEHIND the curtain (he shows through it)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _thin() -> bool:
		return Deeds.has("water_diverted") or (level.get("deed_flags") != null and level.get("deed_flags").has("water_diverted"))

	func _draw() -> void:
		var w := float(d.w) * (0.5 if _thin() else 1.0)
		var y0 := float(d.y0) - position.y
		var y1 := float(d.y1) - position.y
		var cur := Props.ap("water_curtain")
		if cur != null:
			Props.fit(self, cur, Rect2(-w * 0.5, y0, w, y1 - y0), Color(1, 1, 1, 0.88))
			var spl := Props.ap("water_splash")
			var sk := fmod(_t * 0.8, 1.0)
			Props.fit(self, spl, Rect2(-w * 0.75, y1 - w * 0.32, w * 1.5, w * 0.62 * (1.0 + 0.05 * sin(_t * 5.0))), Color(1, 1, 1, 0.9))
			draw_rect(Rect2(-w * 0.5, y0, w, y1 - y0), Color(0.62, 0.84, 0.97, 0.06))
		else:
			draw_rect(Rect2(-w * 0.5, y0, w, y1 - y0), Color(0.62, 0.84, 0.97, 0.26))
		draw_rect(Rect2(-w * 0.5, y0, w * 0.06, y1 - y0), Color(0.9, 1.0, 1.0, 0.3))
		draw_rect(Rect2(w * 0.44, y0, w * 0.06, y1 - y0), Color(0.9, 1.0, 1.0, 0.3))
		for i in 9:
			var sx := -w * 0.5 + w * (float(i) + 0.5) / 9.0
			var wid := maxf(w / 16.0, 5.0)
			var off := fmod(_t * (330.0 + 55.0 * (i % 3)) + i * 97.0, 320.0)
			var yy := y0 - 320.0 + off
			while yy < y1:
				var a := clampf(yy, y0, y1)
				var b := clampf(yy + 170.0, y0, y1)
				if b > a:
					draw_line(Vector2(sx, a), Vector2(sx, b), Color(0.92, 0.99, 1.0, 0.42), wid)
				yy += 320.0
		for i in 9:
			var a := fmod(_t * 0.9 + i * 0.37, 1.0)
			draw_circle(Vector2(-w * 0.5 + w * fmod(i * 0.173 + a * 0.3, 1.0), y1 - a * 70.0), 16.0 * (1.0 - a) + 4.0, Color(1, 1, 1, 0.5 * (1.0 - a)))


## A ledge only the fox can light (it replaces Tikkit's "light the ledge" job): dark and outlined until lit; then it is a one-way platform
## with a warm glow. Lit by the companion button when the hero is near it, or by the fox itself when the hero stands within `auto` px.
class FoxLedge extends Node2D:
	var d: Dictionary
	var level: Node
	var lit := false
	var _body: StaticBody2D
	var _t := 0.0

	func _ready() -> void:
		add_to_group("fox_light")
		z_index = 1

	func light() -> void:
		if lit:
			return
		lit = true
		var w := float(d.w)
		_body = Props.one_way_body(self, Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0))
		level.call("_banner", Strings.t("fox_lit_ledge"))

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var w := float(d.w)
		var pulse := 0.5 + 0.5 * sin(_t * 3.0)
		var ld := Props.ap("ledge_lit" if lit else "ledge_dim")
		if ld != null:
			var lw := w * 1.35
			var lh := lw * float(ld.get_height()) / float(ld.get_width())
			Props.fit(self, ld, Rect2(-lw * 0.5, -lh * 0.3, lw, lh), Color(1, 1, 1, 1.0 if lit else 0.55 + 0.25 * pulse))
			if lit:
				var lc := Props.ap("ledge_light")
				Props.fit(self, lc, Rect2(-w * 0.3, -lh * 0.3 - 330.0, w * 0.6, 340.0), Color(1, 1, 1, 0.22 + 0.1 * pulse))
		elif lit:
			var t := Props.tex("props/waterfall/platform")
			Props.draw_at(self, t, Vector2(0, 26), 100.0)
			draw_line(Vector2(-w * 0.5, -4), Vector2(w * 0.5, -4), Color(1.0, 0.85, 0.45, 0.35 + 0.2 * pulse), 12.0)
		elif ld == null:
			# dark: only a faint dotted outline, breathing
			var n := int(w / 30.0)
			for i in n:
				draw_circle(Vector2(-w * 0.5 + i * 30.0 + 15.0, 0), 4.0, Color(0.6, 0.9, 1.0, 0.18 + 0.2 * pulse))


## Rain over a stretch (the owner's weather sheet): drops fall slanted; wet rocks/currents under it are the real hazards (marked beforehand).
class Rain extends Node2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0

	func _ready() -> void:
		z_index = 30

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var cam: Camera2D = level.get("cam")
		if cam == null:
			return
		var cx := cam.global_position.x
		if cx < float(d.x0) - 700.0 or cx > float(d.x1) + 700.0:
			return
		var ts := [Props.tex("props/waterfall/rain_1"), Props.tex("props/waterfall/rain_2"), Props.tex("props/waterfall/rain_3")]
		var cy := cam.global_position.y
		for i in 26:
			var t: Texture2D = ts[i % 3]
			if t == null:
				continue
			var fx := fmod(i * 233.0 + _t * 40.0, 1900.0) - 950.0
			var fy := fmod(_t * (700.0 + (i % 5) * 90.0) + i * 131.0, 1300.0) - 650.0
			draw_texture_rect(t, Rect2(Vector2(cx + fx, cy + fy) - position, Vector2(90, 120)), false, Color(1, 1, 1, 0.55))


## ---- TASK_22 (levels 4, 5) ----------------------------------------------------------------------------------------------------
## The state of a glyph group lives on the level (meta "glyph_<group>"): {next, total, solved}.
static func glyph_state(level: Node, group: String, total: int) -> Dictionary:
	var k := "glyph_" + group
	if not level.has_meta(k):
		level.set_meta(k, {"next": 1, "total": total, "solved": false})
	return level.get_meta(k)


static func glyph_touch(level: Node, g: Node2D) -> void:
	var grp := String(g.d.group)
	var st := glyph_state(level, grp, int(g.d.total))
	if st.solved or g.lit:
		return
	if int(g.d.order) == int(st.next):
		g.lit = true
		g.flash = 1.0
		st.next = int(st.next) + 1
		level.call("add_dew", 2)
		if int(st.next) > int(st.total):
			st.solved = true
			level.call("_banner", Strings.t("glyph_done"))
			var dk := String(g.d.get("deed", ""))
			if dk != "":
				Deeds.set_done(dk)
				if level.has_method("deed_done"):
					level.call("deed_done", dk)
				level.call("add_dew", 5)
			var c: Companion = level.companion
			if c != null:
				c.cheer()
	else:
		# a wrong one: the whole group goes dark and starts again (no heart, no harm)
		st.next = 1
		for n in g.get_tree().get_nodes_in_group("glyph"):
			if String(n.d.group) == grp:
				n.lit = false
				n.wrong = 1.0
		level.call("_banner", Strings.t("glyph_wrong"))


## A glowing mark on a root / a light point in a trunk (placeholder code-drawn rune; the painted one is in comms/ART_REQUESTS.md).
class Glyph extends Area2D:
	var d: Dictionary
	var level: Node
	var lit := false
	var flash := 0.0
	var wrong := 0.0
	var _hint := 0.0
	var _t := 0.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1
		var sh := CollisionShape2D.new()
		var r := CircleShape2D.new()
		r.radius = 80.0
		sh.shape = r
		sh.position = Vector2(0, -70)
		add_child(sh)
		add_to_group("glyph")
		z_index = 4
		body_entered.connect(func(b): if b == level.hero: Props.glyph_touch(level, self))
		Props.glyph_state(level, String(d.group), int(d.total))

	## the companion's short light: this glyph pulses (the fox's help for the next one)
	func pulse() -> void:
		_hint = 2.5

	func is_next() -> bool:
		var st := Props.glyph_state(level, String(d.group), int(d.total))
		return not st.solved and int(st.next) == int(d.order)

	func _process(delta: float) -> void:
		_t += delta
		flash = maxf(0.0, flash - delta * 1.5)
		wrong = maxf(0.0, wrong - delta * 1.8)
		_hint = maxf(0.0, _hint - delta)
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(0, -70)
		var pulse := 0.5 + 0.5 * sin(_t * 3.0)
		var col := Color(1.0, 0.85, 0.4) if lit else Color(0.55, 0.8, 0.9)
		if wrong > 0.0:
			col = Color(1.0, 0.4, 0.35)
		Props.contact(self, Vector2(0, 2), 110.0)
		var gk0 := String(d.get("kind", "rune"))
		var st0 := "bad" if wrong > 0.0 else ("lit" if lit else "off")
		var gtex: Texture2D
		if gk0 == "bell":
			gtex = Props.ap("bell_" + st0)
		elif gk0 == "spore":
			gtex = Props.ap("mushmark_" + st0)
		else:
			gtex = Props.ap("glyph_%s_%d" % [st0, clampi(int(d.order) - 1, 0, 2)])
		if gtex != null:
			var o2 := int(d.order)
			var ph := 200.0 if gk0 == "bell" else 175.0
			var sway2 := sin(_t * 2.0 + float(o2)) * 0.05 + (sin(_t * 30.0) * 0.12 * flash) if gk0 == "bell" else 0.0
			var gs := ph / float(gtex.get_height())
			var halo := Color(col.r, col.g, col.b, (0.22 if lit else 0.0) + 0.3 * flash + (0.35 * pulse if _hint > 0.0 else 0.0))
			draw_circle(c + Vector2(0, -20), 90.0 + 20.0 * flash, halo)
			if gk0 == "bell":
				draw_set_transform(Vector2(0, -250), sway2, Vector2(gs, gs))       # hangs from its branch (the top of the picture is the pivot)
				draw_texture(gtex, Vector2(-gtex.get_width() * 0.5, 0))
				draw_set_transform(Vector2.ZERO)
			else:
				Props.draw_at(self, gtex, Vector2(0, 4), ph)
			if bool(d.get("show_order", false)):
				for i in o2:
					draw_circle(c + Vector2((i - (o2 - 1) * 0.5) * 18.0, -150 if gk0 != "bell" else -270), 6.0, Color(1.0, 0.9, 0.55, 0.9))
			return
		draw_circle(c, 62.0 + 26.0 * flash, Color(col.r, col.g, col.b, (0.35 if lit else 0.08) + 0.3 * flash + (0.35 * pulse if _hint > 0.0 else 0.0)))
		draw_circle(c, 44.0, Color(0.12, 0.16, 0.18, 0.92))
		draw_arc(c, 44.0, 0.0, TAU, 40, Color(col.r, col.g, col.b, 0.55 + 0.4 * (1.0 if lit else pulse * 0.3)), 6.0)
		var o := int(d.order)
		var gk := String(d.get("kind", "rune"))
		if gk == "bell":
			# a hanging wooden bell (level 7): it swings when touched, rings of light spread
			var sw := sin(_t * 2.0 + float(o)) * 0.05 + (sin(_t * 30.0) * 0.18 * flash)
			draw_set_transform(c + Vector2(0, -40), sw, Vector2.ONE)
			draw_line(Vector2(0, -34), Vector2(0, -10), Color(0.4, 0.3, 0.2), 4.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-26, 30), Vector2(-18, -4), Vector2(0, -14), Vector2(18, -4), Vector2(26, 30)]), Color(col.r, col.g, col.b, 0.95) * Color(0.8, 0.7, 0.55, 1.0))
			draw_circle(Vector2(0, 34), 6.0, Color(0.9, 0.8, 0.5))
			draw_set_transform(Vector2.ZERO)
			if bool(d.get("show_order", false)):
				for i in o:
					draw_circle(c + Vector2((i - (o - 1) * 0.5) * 18.0, -110), 6.0, Color(1.0, 0.9, 0.55, 0.9))
			return
		if gk == "spore":
			# a glowing spore mushroom (level 6)
			draw_rect(Rect2(c.x - 8, c.y - 6, 16, 40), Color(0.85, 0.8, 0.7))
			draw_circle(c + Vector2(0, -10), 30.0, Color(col.r, col.g, col.b, 0.9) * Color(0.8, 0.6, 0.8, 1.0))
			for i in o:
				draw_circle(c + Vector2((i - (o - 1) * 0.5) * 16.0, -10), 5.0, Color(1, 1, 1, 0.8))
			return
		# the rune: 1 = triangle, 2 = diamond, 3 = hexagon
		var n := 3 if o == 1 else (4 if o == 2 else 6)
		var pts := PackedVector2Array()
		for i in n:
			var a := -PI * 0.5 + TAU * i / n
			pts.append(c + Vector2(cos(a), sin(a)) * 24.0)
		pts.append(pts[0])
		draw_polyline(pts, Color(col.r, col.g, col.b, 0.95 if lit else 0.6), 4.0)
		# with the old part's deed the order is carved above the mark (dots), without it the way is found by trying (or the fox)
		if bool(d.get("show_order", false)):
			for i in o:
				draw_circle(c + Vector2((i - (o - 1) * 0.5) * 18.0, -70), 6.0, Color(1.0, 0.9, 0.55, 0.9))


## A door of roots and stone across the way (a code-drawn placeholder): solid until the glyph group is solved, then it sinks.
class SecretDoor extends Node2D:
	var d: Dictionary
	var level: Node
	var open := 0.0
	var _body: StaticBody2D
	var _t := 0.0

	func _ready() -> void:
		z_index = 3
		_body = StaticBody2D.new()
		_body.collision_layer = 1
		_body.collision_mask = 0
		var sh := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(46, float(d.h))
		sh.shape = r
		sh.position = Vector2(0, -float(d.h) * 0.5)
		_body.add_child(sh)
		add_child(_body)

	func _process(delta: float) -> void:
		_t += delta
		var st := Props.glyph_state(level, String(d.group), int(d.get("total", 3)))
		if st.solved and open < 1.0:
			open = minf(1.0, open + delta * 0.8)
			if open >= 1.0 and _body != null:
				_body.queue_free()
				_body = null
		queue_redraw()

	func _draw() -> void:
		var dc := Props.ap("door_closed")
		if dc != null:
			var dh := float(d.h) * 1.15
			var dw := dh * float(dc.get_width()) / float(dc.get_height())
			var r := Rect2(-dw * 0.5, -dh + 14.0, dw, dh)
			Props.fit(self, Props.ap("door_closed"), r, Color(1, 1, 1, clampf(1.0 - open * 2.0, 0.0, 1.0)))
			Props.fit(self, Props.ap("door_opening"), r, Color(1, 1, 1, clampf(1.0 - absf(open - 0.5) * 2.0, 0.0, 1.0)))
			Props.fit(self, Props.ap("door_open"), r, Color(1, 1, 1, clampf(open * 2.0 - 1.0, 0.0, 1.0)))
			return
		var h := float(d.h) * (1.0 - open)
		if h <= 4.0:
			return
		draw_rect(Rect2(-23, -h, 46, h), Color(0.28, 0.24, 0.2))
		draw_rect(Rect2(-23, -h, 12, h), Color(0.4, 0.34, 0.26))
		var y := -h
		while y < -10.0:
			draw_line(Vector2(-23, y), Vector2(23, y + 26), Color(0.16, 0.13, 0.1), 3.0)
			y += 46.0
		draw_circle(Vector2(0, -h * 0.5), 14.0, Color(0.55, 0.8, 0.9, 0.25 + 0.2 * sin(_t * 3.0)))


## Soft mud (OB14) or a pollen cloud (S4 of level 4): inside it the hero runs at 0.65 speed.
class Mud extends Area2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1
		var sh := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		var w := float(d.x1) - float(d.x0)
		var pollen := String(d.get("kind", "mud")) == "pollen"
		r.size = Vector2(w, 150 if pollen else 90)
		sh.shape = r
		sh.position = Vector2(w * 0.5, -75 if pollen else -45)
		add_child(sh)
		z_index = 5 if pollen else 2
		position = Vector2(float(d.x0), 0)

	func _physics_process(delta: float) -> void:
		_t += delta
		for b in get_overlapping_bodies():
			if b is HeroBody:
				b.mud = 1.0
		queue_redraw()

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		var pollen := String(d.get("kind", "mud")) == "pollen"
		var x := 0.0
		var pa_t := Props.ap("pollen_cloud" if pollen else "mud_a")
		if pa_t != null:
			var tw := 380.0
			var k := 0
			while x < w:
				var y0: float = level.call("snap_y", float(d.x0) + x + tw * 0.5, float(d.y))
				if pollen:
					var drift := Vector2(18.0 * sin(_t * 0.9 + k), 8.0 * sin(_t * 1.3 + k))
					Props.fit(self, Props.ap("pollen_cloud" if k % 2 == 0 else "pollen_swirl"), Rect2(x - 40.0 + drift.x, y0 - 230.0 + drift.y, tw + 80.0, 260.0), Color(1, 1, 1, 0.62 + 0.12 * sin(_t * 1.6 + k)))
				else:
					Props.fit(self, Props.ap("mud_a" if k % 2 == 0 else "mud_b"), Rect2(x - 30.0, y0 - 100.0, tw + 60.0, 130.0), Color(1, 1, 1, 0.97))
				x += tw * 0.8
				k += 1
			return
		while x < w:
			var y: float = level.call("snap_y", float(d.x0) + x, float(d.y))
			if pollen:
				var a := 0.18 + 0.1 * sin(_t * 1.6 + x * 0.02)
				draw_circle(Vector2(x + 30.0 * sin(_t + x), y - 70.0 + 18.0 * sin(_t * 1.3 + x)), 46.0, Color(1.0, 0.88, 0.35, a))
			else:
				draw_circle(Vector2(x, y + 4.0), 36.0, Color(0.3, 0.2, 0.12, 0.8))
				draw_circle(Vector2(x + 14.0, y - 4.0 + 3.0 * sin(_t * 2.0 + x)), 5.0, Color(0.5, 0.38, 0.24, 0.9))
			x += 60.0


## A moving root (OB17): a platform that is solid, shakes for 0.6 s, is pulled in for 1.0 s, comes back. `phase` offsets the cycle.
class PulseRoot extends Node2D:
	var d: Dictionary
	var level: Node
	var _body: StaticBody2D
	var _shape: CollisionShape2D
	var _t := 0.0
	var solid := true

	func _ready() -> void:
		z_index = 2
		var w := float(d.w)
		_body = Props.one_way_body(self, Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0))
		_shape = _body.get_child(0)
		_t = float(d.get("phase", 0.0))

	func period() -> float:
		return float(d.get("period", 3.0))

	## seconds this root stays solid from now (0 when it is pulled in)
	func solid_left() -> float:
		var c := fposmod(_t, period())
		return maxf(0.0, period() - 1.0 - c) if c < period() - 1.0 else 0.0

	func _process(delta: float) -> void:
		_t += delta
		var c := fposmod(_t, period())
		solid = c < period() - 1.0
		_shape.set_deferred("disabled", not solid)
		# TASK_26: the root LASHES out in the first 0.4 s of its solid phase: whoever is under / inside it (not standing on top) loses a heart
		if solid and c < 0.4 and level != null and level.get("hero") != null and level.has_method("hurt"):
			var h: Node2D = level.hero
			var dx := absf(h.global_position.x - global_position.x)
			var dy: float = h.global_position.y - global_position.y        # feet below the root's surface = under / inside it
			if dx < float(d.w) * 0.5 + 16.0 and dy > 12.0 and dy < 130.0:
				level.hurt(global_position.x, "root")
		queue_redraw()

	func _draw() -> void:
		var w := float(d.w)
		var c := fposmod(_t, period())
		var warn := c > period() - 1.6 and c < period() - 1.0
		var sh := 3.0 * sin(_t * 40.0) if warn else 0.0
		var rt := Props.ap("root_lash" if (solid and c < 0.4) else ("root_ok" if solid else "root_in"))
		if rt != null:
			# the platform is the cap on top of the root picture; the root hangs below it
			var rw := w * 1.45
			var rh := rw * float(rt.get_height()) / float(rt.get_width())
			if not solid:
				rh = minf(rh, 150.0)
				rw = rh * float(rt.get_width()) / float(rt.get_height())
			elif rh > 420.0:
				rh = 420.0
				rw = rh * float(rt.get_width()) / float(rt.get_height())
			draw_set_transform(Vector2(sh, 0), 0.0, Vector2.ONE)
			draw_texture_rect(rt, Rect2(-rw * 0.5, -rh * 0.04, rw, rh), false, Color(1, 1, 1, 1.0 if solid else 0.9))
			draw_set_transform(Vector2.ZERO)
			if warn:
				draw_circle(Vector2(0, -22), 7.0, Color(1.0, 0.5, 0.35, 0.9))
			return
		if solid:
			var col := Color(0.42, 0.3, 0.19)
			draw_line(Vector2(-w * 0.5, 8 + sh), Vector2(w * 0.5, 8 - sh), Color(0.2, 0.13, 0.08), 22.0)
			draw_line(Vector2(-w * 0.5, 4 + sh), Vector2(w * 0.5, 4 - sh), col, 16.0)
			draw_line(Vector2(-w * 0.5, 0 + sh), Vector2(w * 0.5, 0 - sh), Color(0.6, 0.45, 0.28), 5.0)
			if c < 0.4:                       # the lash: pale thorns under the root
				for k in 5:
					var tx := -w * 0.5 + w * (k + 0.5) / 5.0
					draw_colored_polygon(PackedVector2Array([Vector2(tx - 9, 14), Vector2(tx + 9, 14), Vector2(tx, 14 + 40.0 * (1.0 - c / 0.4 * 0.4))]), Color(0.95, 0.85, 0.6, 0.9))
			if warn:
				draw_circle(Vector2(0, -22), 7.0, Color(1.0, 0.5, 0.35, 0.9))
		else:
			# pulled in: only the stub at each end
			for sgn in [-1.0, 1.0]:
				draw_line(Vector2(sgn * w * 0.5, 8), Vector2(sgn * (w * 0.5 - 36.0), 8), Color(0.3, 0.2, 0.12), 16.0)
			draw_circle(Vector2(0, -10), 5.0, Color(0.6, 0.9, 1.0, 0.25 + 0.2 * sin(_t * 4.0)))


## The thirsty sapling of level 5 (a code-drawn placeholder): a dry twig that grows leaf by leaf as the sluices (deed parts) are done.
class Sapling extends Node2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0

	func _ready() -> void:
		z_index = 3

	func grown() -> int:
		var n := 0
		var key := String(d.deed)
		for i in range(1, int(d.get("parts", 3)) + 1):
			if Deeds.has("%s_%d" % [key, i]) or (level.get("deed_flags") != null and level.get("deed_flags").has("%s_%d" % [key, i])):
				n += 1
		if Deeds.has(key) or (level.get("deed_flags") != null and level.get("deed_flags").has(key)):
			n = int(d.get("parts", 3))
		return n

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var n := grown()
		var tot := int(d.get("parts", 3))
		var st := Props.ap("sap_%d" % clampi(n * 3 / maxi(tot, 1), 0, 3))
		if st != null:
			Props.contact(self, Vector2(0, 2), 120.0)
			Props.draw_at(self, st, Vector2(0, 6), 200.0 + 70.0 * n, false, Color.WHITE, sin(_t * 1.4) * 0.02 * (1 + n))
			if n >= tot:
				draw_circle(Vector2(0, -230.0 - 70.0 * n), 10.0, Color(0.7, 1.0, 0.5, 0.6 + 0.3 * sin(_t * 3.0)))
			return
		var h := 90.0 + 160.0 * n / tot
		Props.contact(self, Vector2(0, 2), 120.0)
		var sway := sin(_t * 1.4) * (2.0 + n * 1.5)
		var col := Color(0.35, 0.27, 0.18) if n == 0 else Color(0.38, 0.3, 0.18)
		draw_line(Vector2(0, 0), Vector2(sway, -h), col, 10.0 + 3.0 * n)
		for i in n:
			var y := -h * (0.45 + 0.2 * i)
			for sgn in [-1.0, 1.0]:
				draw_circle(Vector2(sgn * (34.0 + 8.0 * i) + sway * 0.5, y - 10.0 * i), 24.0 + 4.0 * i, Color(0.4, 0.75, 0.38, 0.92))
		if n == 0:
			draw_line(Vector2(0, -h), Vector2(26, -h + 30), col, 5.0)
			draw_line(Vector2(0, -h * 0.6), Vector2(-24, -h * 0.6 + 26), col, 5.0)
		else:
			draw_circle(Vector2(sway, -h - 6.0), 12.0 + 3.0 * n, Color(0.55, 0.92, 0.45, 0.9))


## TASK_25: the floor of a pit under moving roots / a cliff gap is a bed of thorn roots: landing on it takes a heart (Level.hurt), then the
## ramp leads out (no respawn). `{x0, x1, y}`: the strip along the pit's floor. Every such pit is crossed on moving roots / leaves / a branch.
class PitHurt extends Area2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1
		var sh := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		var w := float(d.x1) - float(d.x0)
		r.size = Vector2(w, 90)
		sh.shape = r
		sh.position = Vector2(w * 0.5, -20)
		add_child(sh)
		z_index = 3
		position = Vector2(float(d.x0), float(d.y))

	func _physics_process(delta: float) -> void:
		_t += delta
		for b in get_overlapping_bodies():
			if b is HeroBody and not (bool(d.get("warn", false)) and level.has_meta("thorn_safe")):   # (TASK_48: Burrling's perk)
				level.call("hurt", float(d.x0) + (float(d.x1) - float(d.x0)) * 0.5, "pit", int(d.get("halves", 2)))      # (L4-A: "halves": 1)
		queue_redraw()

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		var x := 10.0
		if bool(d.get("warn", false)):         # TASK_48 (L5-A OB53): the thorn root's red line over it (seen before it hurts)
			for i in int(w / 30.0):
				var wy: float = level.call("snap_y", float(d.x0) + i * 30.0 + 15.0, float(d.y)) - float(d.y)
				draw_line(Vector2(i * 30.0 + 4.0, wy - 60.0), Vector2(i * 30.0 + 22.0, wy - 60.0), Color(0.85, 0.22, 0.18, 0.55 + 0.3 * sin(_t * 4.0)), 4.0)
		var tt := Props.ap("thorn_l" if w > 760.0 else ("thorn_m" if w > 300.0 else "thorn_s"))
		if tt != null:
			var tw := w * 1.12
			var th := tw * float(tt.get_height()) / float(tt.get_width())
			if d.has("bed"):                   # (L4-A: dark earth behind the thorns, so no light backdrop shows through their loops; rule 18)
				var bed := PackedVector2Array()
				var n := int(w / 40.0) + 2
				for i in n + 1:
					bed.append(Vector2(-w * 0.03 + (w * 1.06) * float(i) / float(n), 14.0 - th * (0.55 + 0.08 * sin(float(i) * 2.3))))
				bed.append(Vector2(w * 1.03, 12.0))
				bed.append(Vector2(-w * 0.03, 12.0))
				draw_colored_polygon(bed, Color(String(d.bed)))
			Props.fit(self, tt, Rect2(-w * 0.06, 14.0 - th, tw, th), Color(String(d.tint)) if d.has("tint") else Color.WHITE)      # (L4-A: the tunnel's dim light)
			var sg := Props.ap("thorn_sign")
			var sgx := -90.0
			var sgy: float = float(level.call("snap_y", float(d.x0) + sgx, float(d.y) - 260.0)) - float(d.y)
			Props.draw_at(self, sg, Vector2(sgx, sgy + 8.0), 170.0)
			return
		while x < w:
			var y: float = level.call("snap_y", float(d.x0) + x, float(d.y)) - float(d.y)
			var sw := 4.0 * sin(_t * 2.0 + x)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 14, y + 4), Vector2(x + sw, y - 46), Vector2(x + 14, y + 4)]), Color(0.32, 0.2, 0.28))
			draw_line(Vector2(x, y), Vector2(x + sw, y - 44), Color(0.75, 0.3, 0.5, 0.7), 2.0)
			x += 38.0



## TASK_26 level 8: a stone column standing on the floor (painted guardian-lair stones). Solid (the hero jumps it, a wave runs into it).
class Pillar extends Node2D:
	var d: Dictionary
	var level: Node

	func _ready() -> void:
		z_index = 2
		var w := float(d.get("w", 110.0))
		var h := float(d.get("h", 190.0))
		var b := StaticBody2D.new()
		b.collision_layer = 1
		b.collision_mask = 0
		var sh := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(w * 0.8, h)
		sh.shape = r
		sh.position = Vector2(0, -h * 0.5)
		b.add_child(sh)
		add_child(b)

	func _draw() -> void:
		var t := Props.tex("ch01_items/guardian_lair_side/" + String(d.get("art", "stone_a")))
		Props.contact(self, Vector2(0, 2), 120.0)
		Props.draw_at(self, t, Vector2(0, 6), float(d.get("h", 190.0)) * 1.12)


## A side platform of runes, 170 px above the floor (a one-way plank): out of reach of every attack of the keeper.
class RunePlatform extends Node2D:
	var d: Dictionary
	var level: Node

	func _ready() -> void:
		z_index = 1
		var w := float(d.get("w", 400.0))
		Props.one_way_body(self, Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0))

	func _draw() -> void:
		var t := Props.tex("ch01_items/guardian_lair_side/platform_runes")
		var w := float(d.get("w", 400.0))
		if t != null:
			draw_texture_rect(t, Rect2(-w * 0.52, -16.0, w * 1.04, w * 1.04 * float(t.get_height()) / float(t.get_width()) * 1.1), false)


## The song stone (an obelisk of the guardian's lair): dim, then woken three times (mid, lit). It glows when the keeper allows it
## (`ready_glow`); touching it then is an activation (Antlerion.activate). In the old part (`ally`: the altar) the work spot lights it.
class SongStone extends Area2D:
	var d: Dictionary
	var level: Node
	var glow := false
	var _t := 0.0
	var _cool := 0.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1
		var sh := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(150, 300)
		sh.shape = r
		sh.position = Vector2(0, -150)
		add_child(sh)
		z_index = 3
		add_to_group("song_stone")

	func ready_glow(on: bool) -> void:
		glow = on

	func _acts() -> int:
		for n in level.get_tree().get_nodes_in_group("keeper"):
			return n.act
		return 0

	func _physics_process(delta: float) -> void:
		_t += delta
		_cool = maxf(0.0, _cool - delta)
		if glow and _cool <= 0.0:
			for b in get_overlapping_bodies():
				if b == level.hero:
					for n in level.get_tree().get_nodes_in_group("keeper"):
						if n.state == "open":
							glow = false
							_cool = 1.0
							n.activate()
							level.call("_puff", global_position + Vector2(0, -150), 14)
		queue_redraw()

	func _draw() -> void:
		var a := _acts()
		var nm := "obelisk_lit" if a >= 3 else ("obelisk_mid" if a >= 1 else "obelisk_dim")
		var t := Props.tex("ch01_items/guardian_lair_side/" + nm)
		Props.contact(self, Vector2(0, 2), 150.0)
		if glow:
			draw_circle(Vector2(0, -170), 130.0 + 14.0 * sin(_t * 4.0), Color(1.0, 0.88, 0.45, 0.22 + 0.12 * sin(_t * 4.0)))
		Props.draw_at(self, t, Vector2(0, 8), 330.0)
		for i in 3:
			draw_circle(Vector2((i - 1) * 26.0, -350.0), 7.0, Color(1.0, 0.9, 0.5, 0.95) if i < a else Color(0.2, 0.2, 0.25, 0.7))


## A friendly figure standing in the world (Verdlin, TASK_26): one painted picture with procedural life (InterimSprite, placeholder), it turns
## to the hero and hops with joy when the keeper is freed. `{x, y, art: verdlin, h, line: strings key said once when the hero comes near}`
class Npc extends Node2D:
	var d: Dictionary
	var level: Node
	var _sp: InterimSprite
	var _wrap: Node2D
	var _said := false
	var _hop := 0.0

	func _ready() -> void:
		z_index = 4
		_sp = InterimSprite.new()
		_sp.tex = Props.ap(String(d.get("art", "verdlin")))
		_sp.h = float(d.get("h", 190.0))
		_wrap = Node2D.new()
		_wrap.add_child(_sp)
		add_child(_wrap)

	func _process(delta: float) -> void:
		var hero: HeroBody = level.get("hero")
		if hero == null:
			return
		var dx := hero.global_position.x - global_position.x
		_wrap.scale.x = -1.0 if dx < 0.0 else 1.0
		if not _said and absf(dx) < 700.0 and String(d.get("line", "")) != "":
			_said = true
			level.call("say_queued", Strings.t(String(d.line)), 4.0, String(d.line))
		if level.get("boss_freed") == true:
			_hop += delta
			_sp.position.y = -absf(sin(_hop * 6.0)) * 40.0
			_sp.state = "jump"
		else:
			_sp.state = "idle"
