class_name SkyLife
extends Node
## TASK_38 row 3 (rule 22): every level is alive like the home screen. Painted V5-13 pieces (art/world/sky_life, cut by tools/cut_v5_sky.py) move
## at their own speeds in screen space, faded in and out with the environment the camera is in (WorldLayers.weights):
##   behind the forest (canvas layer -30, over the painted sky):  clouds (3 depths), birds with four wing positions
##   in front (layer 3):  falling leaves that tumble, dandelion seeds that rise, butterflies, wisps and rays, stars and fireflies at night
## Nothing here touches the path: it is all atmosphere (no collision, no input).

const DIR := "res://art/world/sky_life/"
## which environments show what: [clouds+birds, leaves, seeds+butterflies, night, wisps, rays]
const DAYSKY := ["l1_dawn", "l1_dusk", "l1_mdawn"]
const LEAFY := ["l1_dawn", "l1_dusk", "l1_mdawn", "l1_garden", "l1_pond", "l1_trunk", "l1_k2_canopy"]
const MEADOW := ["l1_dawn", "l1_mdawn", "l1_garden"]
const WISPY := {"l1_grey": 1.0, "l1_cage": 1.0, "l1_pond": 0.4, "l1_k2_hollow": 0.9, "l1_k2_fall": 0.7, "l1_k2_canopy": 0.4}
const RAYS := {"l1_trunk": 1.0, "l1_pond": 0.8, "l1_garden": 0.6, "l1_k2_canopy": 0.8, "l1_k2_hollow": 0.8}

var level: Node
var _far: CanvasLayer
var _front: CanvasLayer
var _view := Vector2(1280, 720)
var _t := 0.0
var _tex := {}
var _clouds: Array = []
var _birds: Array = []
var _leaves: Array = []
var _seeds: Array = []
var _flies: Array = []
var _wisps: Array = []
var _rays: Array = []
var _stars: Array = []
var _glow: Array = []
var _bird_next := 2.5
var _w := {"sky": 0.0, "leaf": 0.0, "meadow": 0.0, "night": 0.0, "wisp": 0.0, "ray": 0.0, "dusk": 0.0}


func _ready() -> void:
	_view = get_viewport().get_visible_rect().size
	for kind in ["cloud", "streak", "bird", "leaf", "seed", "fly"]:
		var n := {"cloud": 6, "streak": 3, "bird": 4, "leaf": 8, "seed": 5, "fly": 4}[kind] as int
		_tex[kind] = []
		for i in n:
			var p := DIR + "%s_%d.png" % [kind, i]
			if ResourceLoader.exists(p):
				_tex[kind].append(load(p))
	_far = CanvasLayer.new()
	_far.layer = -30
	add_child(_far)
	_front = CanvasLayer.new()
	_front.layer = 3
	add_child(_front)
	var rng := RandomNumberGenerator.new()
	rng.seed = 38
	var low: bool = Quality.low
	# clouds: far (small, pale, slow) to near (big, bright, quicker); each starts somewhere across the screen
	var nc := 5 if low else 8
	for i in nc:
		var depth := float(i % 3) / 2.0                                  # 0 far .. 1 near
		var sp := _sprite(_far, _tex.cloud[i % _tex.cloud.size()])
		var sc := lerpf(0.34, 0.74, depth) * _view.y / 720.0
		sp.scale = Vector2(sc, sc)
		sp.flip_h = i % 2 == 1
		var w := float(sp.texture.get_width()) * sc
		_clouds.append({"sp": sp, "x": rng.randf_range(-w, _view.x + w), "y": _view.y * lerpf(0.05, 0.3, rng.randf()) + depth * 24.0,
			"v": lerpf(5.0, 17.0, depth) * rng.randf_range(0.8, 1.25), "a": lerpf(0.55, 0.9, depth), "w": w, "ph": rng.randf() * 6.0})
	# the thin wind streaks of the sky and the dark wisps of the grey and cage places share the three streak pictures
	for i in 3:
		var sp := _sprite(_front, _tex.streak[i])
		sp.scale = Vector2.ONE * (1.1 + 0.4 * i) * _view.y / 720.0
		_wisps.append({"sp": sp, "x": rng.randf() * _view.x, "y": _view.y * (0.25 + 0.2 * i), "v": 10.0 + 6.0 * i, "ph": rng.randf() * 6.0})
	for i in (8 if low else 14):
		var sp := _sprite(_front, _tex.leaf[i % _tex.leaf.size()])
		var sc := rng.randf_range(0.17, 0.27) * _view.y / 720.0
		sp.scale = Vector2(sc, sc)
		_leaves.append({"sp": sp, "x": rng.randf() * _view.x, "y": rng.randf() * _view.y, "vy": rng.randf_range(34.0, 62.0), "ph": rng.randf() * 6.0,
			"turn": rng.randf_range(1.2, 3.0), "sc": sc, "wind": rng.randf_range(-30.0, -6.0)})
	for i in (3 if low else 6):
		var sp := _sprite(_front, _tex.seed[i % _tex.seed.size()])
		var sc := rng.randf_range(0.3, 0.45) * _view.y / 720.0
		sp.scale = Vector2(sc, sc)
		_seeds.append({"sp": sp, "x": rng.randf() * _view.x, "y": rng.randf() * _view.y, "ph": rng.randf() * 6.0, "sc": sc})
	for i in (2 if low else 4):
		var sp := _sprite(_front, _tex.fly[i % _tex.fly.size()])
		var sc := rng.randf_range(0.17, 0.25) * _view.y / 720.0
		sp.scale = Vector2(sc, sc)
		_flies.append({"sp": sp, "p": Vector2(rng.randf() * _view.x, _view.y * rng.randf_range(0.45, 0.85)), "ang": rng.randf() * TAU,
			"ph": rng.randf() * 6.0, "sc": sc, "flap": rng.randf_range(11.0, 16.0)})
	# rays: long soft slanted bars of light that breathe
	for i in 3:
		var sp := _sprite(_front, BowShot._soft_dot())
		sp.material = BowShot._add()
		sp.modulate = Color(1.0, 0.9, 0.6, 0.0)
		sp.scale = Vector2(0.55, 12.0) * _view.y / 720.0
		sp.rotation = 0.42
		_rays.append({"sp": sp, "x": _view.x * (0.2 + 0.3 * i), "ph": rng.randf() * 6.0})
	# stars and fireflies of the night
	for i in (14 if low else 30):
		var sp := _sprite(_far, BowShot._soft_dot())
		sp.material = BowShot._add()
		var sc := rng.randf_range(0.04, 0.1)
		sp.scale = Vector2(sc, sc)
		_stars.append({"sp": sp, "p": Vector2(rng.randf() * _view.x, rng.randf() * _view.y * 0.5), "ph": rng.randf() * 6.0, "f": rng.randf_range(1.0, 3.0)})
	for i in (6 if low else 12):
		var sp := _sprite(_front, BowShot._soft_dot())
		sp.material = BowShot._add()
		sp.scale = Vector2(0.16, 0.16)
		_glow.append({"sp": sp, "p": Vector2(rng.randf() * _view.x, _view.y * rng.randf_range(0.4, 0.95)), "ang": rng.randf() * TAU, "ph": rng.randf() * 6.0})


func _sprite(layer: CanvasLayer, tex: Texture2D) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.visible = false
	layer.add_child(sp)
	return sp


func _weights() -> void:
	var wl: Variant = level.get("world") if level != null else null
	var ws: Dictionary = (wl.get("weights") as Dictionary) if wl != null else {}
	var keys := {"sky": 0.0, "leaf": 0.0, "meadow": 0.0, "night": 0.0, "wisp": 0.0, "ray": 0.0, "dusk": 0.0}
	for env in ws:
		var w := float(ws[env])
		var e := String(env)
		if not e.begins_with("l1_"):                                          # the other chapters' open-air places
			if WorldLayers.DARK.has(e):
				continue
			keys.sky += w
			keys.leaf += w
			keys.meadow += w
			continue
		if e in DAYSKY:
			keys.sky += w
		if e in LEAFY:
			keys.leaf += w
		if e in MEADOW:
			keys.meadow += w
		if e == "l1_night":
			keys.night += w
		if WISPY.has(e):
			keys.wisp += w * float(WISPY[e])
		if RAYS.has(e):
			keys.ray += w * float(RAYS[e])
		if e == "l1_dusk":
			keys.dusk += w
	for k in keys:
		_w[k] = clampf(float(keys[k]), 0.0, 1.0)


func _process(delta: float) -> void:
	_t += delta
	_weights()
	var dusk := float(_w.dusk)
	var sky_tint := Color(1.0, 0.97, 0.95).lerp(Color(0.66, 0.54, 0.84), dusk)
	var sw := float(_w.sky)
	for c in _clouds:
		c.x = float(c.x) + float(c.v) * delta
		if float(c.x) > _view.x + float(c.w) * 0.6:
			c.x = -float(c.w) * 0.6
		var sp: Sprite2D = c.sp
		sp.visible = sw > 0.01
		sp.position = Vector2(float(c.x), float(c.y) + sin(_t * 0.18 + float(c.ph)) * 6.0)
		sp.modulate = Color(sky_tint, float(c.a) * sw)
	# birds: a pair every few seconds crossing the sky, wings through four positions
	_bird_next -= delta
	if _bird_next <= 0.0 and sw > 0.4 and _birds.size() < 4:
		_bird_next = randf_range(5.0, 10.0)
		var dir := 1.0 if randf() < 0.5 else -1.0
		var y0 := _view.y * randf_range(0.1, 0.36)
		for i in randi_range(1, 3):
			var sp := _sprite(_far, _tex.bird[0])
			var sc := randf_range(0.2, 0.3) * _view.y / 720.0
			sp.scale = Vector2(sc * dir, sc)
			_birds.append({"sp": sp, "x": (-80.0 - i * 70.0) if dir > 0.0 else (_view.x + 80.0 + i * 70.0), "y": y0 + i * 22.0 + randf() * 14.0,
				"v": dir * randf_range(110.0, 150.0), "ph": randf() * 6.0, "fps": randf_range(7.0, 10.0)})
	for b in _birds.duplicate():
		b.x = float(b.x) + float(b.v) * delta
		var sp: Sprite2D = b.sp
		var seq := [0, 1, 2, 3, 2, 1]
		sp.texture = _tex.bird[seq[int(_t * float(b.fps) + float(b.ph)) % seq.size()]]
		sp.position = Vector2(float(b.x), float(b.y) + sin(_t * 1.6 + float(b.ph)) * 9.0)
		sp.rotation = clampf(float(b.v) * 0.0, -1.0, 1.0) + sin(_t * 1.6 + float(b.ph)) * 0.06
		sp.modulate = Color(Color(1, 1, 1).lerp(Color(0.5, 0.42, 0.6), dusk), 0.95 * sw)
		sp.visible = true
		if float(b.x) < -200.0 or float(b.x) > _view.x + 200.0:
			sp.queue_free()
			_birds.erase(b)
	# leaves tumble down on the wind (the cosine squashes the leaf as it turns over)
	var lw := float(_w.leaf)
	for l in _leaves:
		var sp: Sprite2D = l.sp
		l.y = float(l.y) + float(l.vy) * delta
		l.x = float(l.x) + (float(l.wind) + sin(_t * 0.9 + float(l.ph)) * 26.0) * delta
		if float(l.y) > _view.y + 30.0:
			l.y = -30.0
			l.x = randf() * (_view.x + 200.0)
		if float(l.x) < -40.0:
			l.x = _view.x + 40.0
		sp.visible = lw > 0.01
		sp.position = Vector2(float(l.x), float(l.y))
		sp.rotation = sin(_t * float(l.turn) + float(l.ph)) * 1.1 + float(l.ph)
		var sc := float(l.sc)
		sp.scale = Vector2(sc * (0.35 + 0.65 * absf(cos(_t * float(l.turn) * 0.8 + float(l.ph)))), sc)
		sp.modulate = Color(1, 1, 1, 0.95 * lw)
	var mw := float(_w.meadow)
	for s in _seeds:
		var sp: Sprite2D = s.sp
		s.x = float(s.x) + (20.0 + sin(_t * 0.7 + float(s.ph)) * 12.0) * delta
		s.y = float(s.y) - (7.0 + sin(_t * 0.5 + float(s.ph) * 2.0) * 5.0) * delta
		if float(s.x) > _view.x + 30.0:
			s.x = -30.0
		if float(s.y) < -30.0:
			s.y = _view.y + 20.0
		sp.visible = mw > 0.01 or lw > 0.4
		sp.position = Vector2(float(s.x), float(s.y))
		sp.rotation = sin(_t * 1.3 + float(s.ph)) * 0.35
		sp.modulate = Color(1, 1, 1, 0.85 * maxf(mw, lw * 0.6))
	for f in _flies:
		var sp: Sprite2D = f.sp
		f.ang = float(f.ang) + (sin(_t * 0.9 + float(f.ph)) * 2.4 + sin(_t * 2.3 + float(f.ph) * 3.0) * 1.3) * delta
		var v := 46.0 + 30.0 * sin(_t * 1.7 + float(f.ph))
		var p: Vector2 = f.p + Vector2(cos(float(f.ang)), sin(float(f.ang)) * 0.6) * v * delta
		p.x = fposmod(p.x + 60.0, _view.x + 120.0) - 60.0
		p.y = clampf(p.y, _view.y * 0.35, _view.y * 0.92)
		f.p = p
		sp.visible = mw > 0.01 and dusk < 0.5
		sp.position = p + Vector2(0, sin(_t * 5.0 + float(f.ph)) * 5.0)
		var sc := float(f.sc)
		sp.scale = Vector2(sc * (0.28 + 0.72 * absf(cos(_t * float(f.flap) + float(f.ph)))), sc)       # the wings beat
		sp.rotation = sin(_t * 2.0 + float(f.ph)) * 0.2
		sp.modulate = Color(1, 1, 1, 0.95 * mw)
	var ww := float(_w.wisp)
	for w in _wisps:
		var sp: Sprite2D = w.sp
		w.x = float(w.x) + float(w.v) * delta
		if float(w.x) > _view.x + 300.0:
			w.x = -300.0
		sp.visible = ww > 0.01 or sw > 0.3
		var wy := float(w.y) if ww > 0.01 else float(w.y) * 0.45          # the wind streaks of a clear sky stay up in the sky
		sp.position = Vector2(float(w.x), wy + sin(_t * 0.3 + float(w.ph)) * 10.0)
		var violet := Color(0.7, 0.55, 0.95)
		sp.modulate = (Color(violet, 0.55 * ww) if ww > 0.01 else Color(1, 1, 1, 0.35 * sw))
	var rw := float(_w.ray)
	for r in _rays:
		var sp: Sprite2D = r.sp
		sp.visible = rw > 0.01
		sp.position = Vector2(float(r.x) + sin(_t * 0.25 + float(r.ph)) * 40.0, _view.y * 0.45)
		sp.modulate = Color(1.0, 0.9, 0.62, (0.09 + 0.06 * sin(_t * 0.6 + float(r.ph))) * rw)
	var nw := float(_w.night)
	for st in _stars:
		var sp: Sprite2D = st.sp
		sp.visible = nw > 0.01
		sp.position = st.p
		sp.modulate = Color(0.85, 0.9, 1.0, (0.35 + 0.45 * sin(_t * float(st.f) + float(st.ph))) * nw)
	for g in _glow:
		var sp: Sprite2D = g.sp
		g.ang = float(g.ang) + (sin(_t * 0.6 + float(g.ph)) * 1.8) * delta
		var p: Vector2 = g.p + Vector2(cos(float(g.ang)), sin(float(g.ang))) * 24.0 * delta
		p.x = fposmod(p.x + 40.0, _view.x + 80.0) - 40.0
		p.y = clampf(p.y, _view.y * 0.3, _view.y * 0.97)
		g.p = p
		sp.visible = nw > 0.01
		sp.position = p
		sp.modulate = Color(1.0, 0.86, 0.35, maxf(0.0, sin(_t * 1.9 + float(g.ph))) * 0.85 * nw)
