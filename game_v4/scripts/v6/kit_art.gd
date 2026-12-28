class_name KitArt
extends RefCounted
## Step 129 (Q174 row 7): the V6 props are put together from the painted kit pieces (art/kit_v6/old | new, tools/build_kit_v6.py), not
## drawn with flat rectangles. Every function draws into `ci` in its own space; w = the world ("old" / "new").

static var _tex := {}


static func tex(w: String, name: String) -> Texture2D:
	var key := w + "/" + name
	if not _tex.has(key):
		_tex[key] = load("res://art/kit_v6/%s.png" % key)
	return _tex[key]


static func world(level: Node) -> String:
	return "old" if level != null and String(level.get("data").get("era", "new")) == "old" else "new"


static func box(ci: CanvasItem, w: String, name: String, r: Rect2, mod := Color.WHITE) -> void:
	ci.draw_texture_rect(tex(w, name), r, false, mod)


## a piece standing on `foot`, h px tall
static func stand(ci: CanvasItem, w: String, name: String, foot: Vector2, h: float, mod := Color.WHITE, flip := false, rot := 0.0) -> void:
	var t := tex(w, name)
	var k := h / t.get_height()
	ci.draw_set_transform(foot, rot, Vector2(-k if flip else k, k))
	ci.draw_texture(t, Vector2(-t.get_width() * 0.5, -t.get_height()), mod)
	ci.draw_set_transform(Vector2.ZERO)


## a long piece from a to b (its picture lies left to right), `thick` px thick
static func along(ci: CanvasItem, w: String, name: String, a: Vector2, b: Vector2, thick: float, mod := Color.WHITE) -> void:
	ci.draw_set_transform(a, (b - a).angle(), Vector2.ONE)
	ci.draw_texture_rect(tex(w, name), Rect2(0, -thick * 0.5, a.distance_to(b), thick), false, mod)
	ci.draw_set_transform(Vector2.ZERO)


static func rope(ci: CanvasItem, w: String, a: Vector2, b: Vector2, thick := 9.0, mod := Color.WHITE) -> void:
	var t := tex(w, "rope")
	var piece := thick * t.get_height() / t.get_width()
	var n := maxi(1, int(ceil(a.distance_to(b) / piece)))
	ci.draw_set_transform(a, (b - a).angle() - PI * 0.5, Vector2.ONE)
	var left := a.distance_to(b)
	for i in n:
		var h := minf(piece, left)
		ci.draw_texture_rect_region(t, Rect2(-thick * 0.5, i * piece, thick, h), Rect2(0, 0, t.get_width(), t.get_height() * h / piece), mod)
		left -= h
	ci.draw_set_transform(Vector2.ZERO)


## a round post from y0 down to y1, a rope collar at its head
static func post(ci: CanvasItem, w: String, x: float, y0: float, y1: float, thick := 22.0, mod := Color.WHITE) -> void:
	column(ci, w, "post_mid", x, y0 + 8.0, y1, thick * 0.94, mod)
	var t := tex(w, "post_top")
	var h := minf(thick * t.get_height() / t.get_width(), y1 - y0)
	ci.draw_texture_rect_region(t, Rect2(x - thick * 0.5, y0, thick, h), Rect2(0, 0, t.get_width(), h * t.get_width() / thick), mod)


## a strip repeated downwards (its picture joins itself)
static func column(ci: CanvasItem, w: String, name: String, x: float, y0: float, y1: float, thick: float, mod := Color.WHITE) -> void:
	var t := tex(w, name)
	var piece := thick * t.get_height() / t.get_width()
	var y := y0
	while y < y1 - 0.5:
		var h := minf(piece, y1 - y)
		ci.draw_texture_rect_region(t, Rect2(x - thick * 0.5, y, thick, h), Rect2(0, 0, t.get_width(), t.get_height() * h / piece), mod)
		y += h


## one board of a floor (its top edge at y), boards differ
static func plank(ci: CanvasItem, w: String, i: int, r: Rect2, mod := Color.WHITE) -> void:
	box(ci, w, ["plank_a", "plank_b", "plank_c"][i % 3], r, mod)


## a floor of boards over two logs, x0..x1, top at y
static func deck(ci: CanvasItem, w: String, x0: float, x1: float, y: float, mod := Color.WHITE) -> void:
	along(ci, w, "beam", Vector2(x0 - 16.0, y + 25.0), Vector2(x1 + 16.0, y + 25.0), 20.0, mod)
	var n := maxi(1, int(round((x1 - x0) / 74.0)))
	var each := (x1 - x0) / n
	for i in n:
		plank(ci, w, i + int(x1), Rect2(x0 + i * each - 3.0, y - 3.0, each + 6.0, 24.0), mod)


## a living tree that holds a high bough: its foot at y1, the crown over the bough (y0)
static func tree(ci: CanvasItem, w: String, x: float, y0: float, y1: float, wide: float, t: float) -> void:
	var base := tex(w, "trunk_base")
	var bw := wide * 1.75
	var bh := bw * base.get_height() / base.get_width()
	column(ci, w, "trunk_mid", x, y0, y1 - bh * 0.7, wide)
	box(ci, w, "trunk_base", Rect2(x - bw * 0.5, y1 - bh, bw, bh))
	for i in 5:
		var at := Vector2(x + (i - 2) * 52.0, y0 + 22.0 - 16.0 * (2 - absi(i - 2)) + sin(t * 1.3 + i) * 2.5)
		stand(ci, w, "crown", at, 84.0 + 12.0 * (i % 2), Color.WHITE, i % 2 == 1, sin(t * 1.1 + i * 1.7) * 0.02)


## a wedge cut from a board, its point to the right
static func wedge(ci: CanvasItem, w: String, at: Vector2, size: Vector2, sign_of := "") -> void:
	var t := tex(w, "plank_b")
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-size.x * 0.5, 0), at + Vector2(size.x * 0.5, -size.y * 0.36), at + Vector2(size.x * 0.5, -size.y * 0.52), at + Vector2(-size.x * 0.5, -size.y)]),
			Color.WHITE, PackedVector2Array([Vector2(0.12, 0.92), Vector2(0.86, 0.6), Vector2(0.86, 0.4), Vector2(0.12, 0.08)]), t)
	if sign_of != "":
		mark(ci, at + Vector2(-size.x * 0.24, -size.y * 0.5), size.y * 0.22, sign_of == "sun")


## the sun / moon sign burnt into wood or stone
static func mark(ci: CanvasItem, at: Vector2, r: float, sun: bool) -> void:
	ci.draw_circle(at, r * 1.45, Color(0.13, 0.09, 0.06, 0.85))
	ci.draw_circle(at, r, Color("ffc861") if sun else Color("bcd2f0"))
	if sun:
		for i in 8:
			var v := Vector2.from_angle(i * TAU / 8.0)
			ci.draw_line(at + v * r * 1.08, at + v * r * 1.38, Color("ffc861"), maxf(1.5, r * 0.18))
	else:
		ci.draw_circle(at + Vector2(r * 0.45, -r * 0.22), r * 0.82, Color(0.13, 0.09, 0.06))
