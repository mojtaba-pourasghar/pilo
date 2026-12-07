class_name SceneKit
extends Node2D
## TASK_27 rows 13 and 22: a background ASSEMBLED from the pieces of art/v3/<kit> (data/scene_kits/<env>.json), instead of one painted
## picture. One node per layer, in screen space: pieces repeat with a deterministic pattern, scroll with their own parallax factor,
## sway a little in the wind and take the layer's tint (one palette and one light per scene).

const PERIOD_ITEMS := 14

var cfg: Dictionary
var kit := ""
var sky: Array = []                    ## when set, this node draws the sky gradient only
var cam := Vector2.ZERO
var _tex: Array = []
var _items: Array = []                 ## [x in the period, texture, height (share of the screen), y jitter, flip, phase]
var _period := 1000.0
var _t := 0.0


static func path_of(env: String) -> String:
	return "res://data/scene_kits/%s.json" % env


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not sky.is_empty():
		return
	for i in cfg.pieces:
		_tex.append(load("res://art/v3/%s/%02d.png" % [kit, int(i)]))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(cfg.name))
	var x := 0.0
	var hs: Array = cfg.h
	for k in PERIOD_ITEMS:
		var ti := (k + rng.randi_range(0, 1)) % _tex.size()
		_items.append([x, _tex[ti], rng.randf_range(float(hs[0]), float(hs[1])), rng.randf_range(-1.0, 1.0) * float(cfg.get("jitter", 0.0)),
			rng.randf() < 0.5, rng.randf() * TAU])
		x += float(cfg.step) * rng.randf_range(0.7, 1.25)
	_period = x


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var view := get_viewport_rect().size
	if not sky.is_empty():
		var cols: Array = [Color(String(sky[0])), Color(String(sky[1])), Color(String(sky[2]))]
		var mid := view.y * 0.55
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(view.x, 0), Vector2(view.x, mid), Vector2(0, mid)]),
			PackedColorArray([cols[0], cols[0], cols[1], cols[1]]))
		draw_polygon(PackedVector2Array([Vector2(0, mid), Vector2(view.x, mid), Vector2(view.x, view.y), Vector2(0, view.y)]),
			PackedColorArray([cols[1], cols[1], cols[2], cols[2]]))
		return
	var f := float(cfg.factor)
	var tc: Array = cfg.tint
	var tint := Color(tc[0], tc[1], tc[2], tc[3])
	var base := view.y * float(cfg.base) - clampf(cam.y * f * 0.25, -view.y * 0.12, view.y * 0.12)
	if bool(cfg.get("fill", false)):
		# the ground of the layer: its own colour down to the screen's edge, so nothing floats over the sky
		# a soft rolling ground (never a straight flat band): the crest follows two slow waves that scroll with the layer
		var top_c := Color(0.56, 0.70, 0.42) * tint
		var low_c := Color(0.17, 0.31, 0.22) * tint
		var step := view.x / 48.0
		var prev := Vector2.ZERO
		for i in 49:
			var x := i * step
			var wx := x + cam.x * f
			var p := Vector2(x, base - 18.0 + sin(wx * 0.011) * 16.0 + sin(wx * 0.027 + 1.7) * 8.0)
			if i > 0:
				var fade := Color(top_c.r, top_c.g, top_c.b, 0.0)
				draw_polygon(PackedVector2Array([prev + Vector2(0, -22), p + Vector2(0, -22), p, prev]), PackedColorArray([fade, fade, top_c, top_c]))
				draw_polygon(PackedVector2Array([prev, p, Vector2(p.x, view.y), Vector2(prev.x, view.y)]), PackedColorArray([top_c, top_c, low_c, low_c]))
			prev = p
	var scroll := cam.x * f
	var sway := float(cfg.get("sway", 0.0))
	for it in _items:
		var tex: Texture2D = it[1]
		var h: float = view.y * float(it[2])
		var w: float = h * tex.get_width() / tex.get_height()
		var x := fposmod(float(it[0]) - scroll, _period) - 500.0
		while x < view.x + w:
			if x > -w:
				var skew := sin(_t * 0.9 + float(it[5])) * sway
				var flip := -1.0 if bool(it[4]) else 1.0
				# bottom-centre anchor; the sway bends the top, the foot stays
				draw_set_transform_matrix(Transform2D(Vector2(flip, 0.0), Vector2(-skew, 1.0), Vector2(x, base + view.y * float(it[3]) + 6.0)))
				draw_texture_rect(tex, Rect2(-w * 0.5, -h, w, h), false, tint)
			x += _period
	draw_set_transform_matrix(Transform2D.IDENTITY)
