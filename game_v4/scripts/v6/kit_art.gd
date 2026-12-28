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
	if name == "trunk_base":                      # (its painting is cut straight on top: it melts into the trunk that stands on it)
		var m := r.position.y + r.size.y * 0.34
		for part in [[r.position.y, m, 0.0, 0.34, 0.0], [m, r.end.y, 0.34, 1.0, 1.0]]:
			ci.draw_polygon(PackedVector2Array([Vector2(r.position.x, part[0]), Vector2(r.end.x, part[0]), Vector2(r.end.x, part[1]), Vector2(r.position.x, part[1])]),
					PackedColorArray([Color(mod, mod.a * float(part[4])), Color(mod, mod.a * float(part[4])), mod, mod]),
					PackedVector2Array([Vector2(0, part[2]), Vector2(1, part[2]), Vector2(1, part[3]), Vector2(0, part[3])]), tex(w, name))
		return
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


## the sun / moon sign: the round heart of the painted rune stones
static func mark(ci: CanvasItem, at: Vector2, r: float, sun: bool) -> void:
	var t := pic("rune_sun" if sun else "rune_moon")
	glow(ci, at, r * 2.4, Color(1.0, 0.8, 0.4, 0.35) if sun else Color(0.6, 0.8, 1.0, 0.35))
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 24:
		var v := Vector2.from_angle(i * TAU / 24.0)
		pts.append(at + v * r * 1.45)
		uv.append(Vector2(0.5, 0.415) + v * Vector2(0.36, 0.36 * t.get_width() / t.get_height()))
	ci.draw_colored_polygon(pts, Color.WHITE, uv, t)


## a shape cut out of painted gold (the four signs of the knots; their outline IS the riddle)
static func gold(ci: CanvasItem, pts: PackedVector2Array, mod := Color.WHITE) -> void:
	var box := Rect2(pts[0], Vector2.ZERO)
	for q in pts:
		box = box.expand(q)
	var uv := PackedVector2Array()
	for q in pts:
		uv.append(Vector2(0.24, 0.2) + (q - box.position) / box.size * Vector2(0.52, 0.52))
	glow(ci, box.get_center(), box.size.x * 0.95, Color(1.0, 0.8, 0.4, 0.4))
	ci.draw_colored_polygon(pts, mod, uv, pic("ui/v4/i_coin"))


## ------------------------------------------------------------------------------------------------ step 130 (Q177 row 3)
## Every other painted piece of the repository, by a short name: nothing in a scene is drawn with flat shapes.
const PIC := {
	"drop": "props/items/p00", "gold_drop": "ch01_items/pickups/dew_drop", "spark": "ch01_items/pickups/sparkle", "arrows": "ch01_items/pickups/arrows_bundle",
	"bloom": "ch01_items/giant_tree/flower_open", "bud": "ch01_items/giant_tree/bud", "leaf": "v3/vines_v3/09", "leaf_long": "v3/branches_leaves_v3/06",
	"hammer": "ui/v4/i_hammer", "paw": "ui/v4/i_paw", "chest": "ui/v4/i_chest", "chest_open": "ui/v4/i_chest_open", "gear": "ui/v4/i_gear",
	"ring": "ch01_items/fox_fx/ring_sparks", "swirl": "ch01_items/fox_fx/ring_swirl", "orb": "ch01_items/fox_fx/orb_glow", "burst": "ch01_items/fox_fx/burst_a",
	"cap_red": "art_pass/named/cap_red", "cap_blue": "art_pass/named/cap_blue", "cap_purple": "art_pass/named/cap_purple", "cap_amber": "v3/env_moving_v3/10",
	"curtain": "art_pass/named/water_curtain", "splash": "art_pass/named/water_splash", "sea": "v3/ground_tiles_v3/08", "waves": "v3/ground_tiles_v3/07",
	"board": "v3/l1_food_home_v3/06", "scroll": "ui/v4/c_scroll", "ripple": "props/envC/p08", "root_log": "ch01_items/giant_tree/log_straight",
	"braid": "v3/cage_cave_kit_v3/20", "braid_up": "v3/cage_cave_kit_v3/11", "root_foot": "v3/dawn_kit_v3/26", "branch": "v3/long_branches_v4/02",
	"trunk": "v3/garden_kit_v3/19", "trunk_grey": "v3/grey_kit_v3/12", "lattice": "kit_v6/thorn_wall",
	"mud": "ch01_items/hazards/mud_slick", "slab": "ch01_items/hazards/stone_slab", "stones": "ch01_items/guardian_lair_side/stone_a",
	"stone_lit": "ch01_items/guardian_lair_side/obelisk_lit", "stone_dim": "ch01_items/guardian_lair_side/obelisk_dim",
	"soil": "art_pass/named/soil", "soil_wet": "art_pass/named/mud_a", "nest_egg": "art_pass/named/nest", "nest": "ch01_items/fox_egg/nest_empty",
	"egg": "ch01_items/fox_egg/egg", "egg_open": "ch01_items/fox_egg/egg_halves", "sap_dry": "ch01_items/giant_tree/sapling_dry", "sap_leafy": "ch01_items/giant_tree/sapling_leafy",
	"bell": "kit_v6/old/bell", "bubble": "ui/v4/air_bubble_0", "smoke": "v3/murkling_fx_v3/01", "smoke_b": "v3/murkling_fx_v3/00", "smoke_low": "enemy_fx/smoke_fade",
	"spores": "enemy_fx/pollen_cloud", "purple_bubbles": "v3/smoke_fish_fx_v3/07", "cloud": "ch01_items/hazards/cloud_platform",
	"bee_a": "ch01_items/hidden_garden/firefly_a", "bee_b": "ch01_items/hidden_garden/firefly_e", "hook": "v3/l1_climb_slide_v3/09", "basin": "ch01_items/waterfall_side/basin_dry",
	"basin_water": "ch01_items/waterfall_side/basin_water", "gate_shut": "ch01_items/waterfall_side/gate_closed", "gate_open": "ch01_items/waterfall_side/gate_open",
	"wheel": "v3/l1_set_pieces_v3/04", "crystal": "ch01_items/rootcave/crystal_a", "brazier": "ch01_items/rootcave/lamp_mushroom", "flowers": "v3/garden_kit_v3/43",
	"heart": "ui/v4/i_heart", "potion": "v3/l1_pickups_v3/07", "vine": "ch01_items/giant_tree/vine_thick", "petal": "ch01_items/giant_tree/petal_b", "petal_b": "ch01_items/giant_tree/petal_c",
	"wind": "ch01_items/weather/wind_l", "boulder": "ch01_items/hazards/boulder_a", "spring": "ch01_items/waterfall/fall_low", "fountain": "ch01_items/hidden_garden/fountain",
	"rune_sun": "ch01_items/hidden_garden/rune_sun", "rune_moon": "ch01_items/hidden_garden/rune_moon",
	"tablet": "ch01_items/guardian_lair_side/platform_runes", "arrow_up": "ui/v4/g_arrow_up", "arrow_right": "ui/v4/g_arrow_right", "thorn_arch": "v3/cage_cave_kit_v3/08",
}

static var _pic := {}


static func pic(name: String) -> Texture2D:
	if not _pic.has(name):
		_pic[name] = load("res://art/%s.png" % String(PIC.get(name, name)))
	return _pic[name]


## the tint of the withered new world for a piece that has only one painting
static func tone(w: String, a := 1.0) -> Color:
	return Color(1, 1, 1, a) if w == "old" else Color(0.76, 0.78, 0.88, a)


## standing on `foot`, h px tall
static func put(ci: CanvasItem, name: String, foot: Vector2, h: float, mod := Color.WHITE, flip := false, rot := 0.0) -> void:
	var t := pic(name)
	var k := h / t.get_height()
	ci.draw_set_transform(foot, rot, Vector2(-k if flip else k, k))
	ci.draw_texture(t, Vector2(-t.get_width() * 0.5, -t.get_height()), mod)
	ci.draw_set_transform(Vector2.ZERO)


## its middle at `at`, h px tall
static func mid(ci: CanvasItem, name: String, at: Vector2, h: float, mod := Color.WHITE, rot := 0.0, flip := false) -> void:
	var t := pic(name)
	var k := h / t.get_height()
	ci.draw_set_transform(at, rot, Vector2(-k if flip else k, k))
	ci.draw_texture(t, t.get_size() * -0.5, mod)
	ci.draw_set_transform(Vector2.ZERO)


static func fill(ci: CanvasItem, name: String, r: Rect2, mod := Color.WHITE) -> void:
	ci.draw_texture_rect(pic(name), r, false, mod)


## from a to b (the picture lies left to right)
static func span(ci: CanvasItem, name: String, a: Vector2, b: Vector2, thick: float, mod := Color.WHITE) -> void:
	ci.draw_set_transform(a, (b - a).angle(), Vector2.ONE)
	ci.draw_texture_rect(pic(name), Rect2(0, -thick * 0.5, a.distance_to(b), thick), false, mod)
	ci.draw_set_transform(Vector2.ZERO)


## a long piece along a curve, in short overlapping lengths of `piece` px
static func along_line(ci: CanvasItem, name: String, pts: PackedVector2Array, thick: float, mod := Color.WHITE) -> void:
	for i in pts.size() - 1:
		var d := (pts[i + 1] - pts[i]).normalized() * thick * 0.18
		span(ci, name, pts[i] - d, pts[i + 1] + d, thick, mod)


static func glow(ci: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	ci.draw_texture_rect(BowShot._soft_dot(), Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, col)


## how far a piece of work is: little stars that fill a ring round `at`
static func progress(ci: CanvasItem, at: Vector2, r: float, k: float, col := Color.WHITE) -> void:
	var n := 12
	for i in n:
		var on := float(i) < k * n
		mid(ci, "spark", at + Vector2.from_angle(-PI * 0.5 + TAU * i / n) * r, 20.0 if on else 11.0, col if on else Color(col.r, col.g, col.b, 0.35))


## a body of painted water with a moving surface line; r is its whole box
static func water(ci: CanvasItem, r: Rect2, t: float, a := 0.8) -> void:
	var y := r.position.y + 16.0
	var row := 0
	while y < r.end.y - 0.5:
		var h := minf(240.0, r.end.y - y)
		_ribbon(ci, pic("sea"), Rect2(r.position.x, y, r.size.x, h), 240.0, 0.0, Rect2(8, 30, pic("sea").get_width() - 16.0, (pic("sea").get_height() - 60.0) * h / 240.0), a, row % 2 == 1)
		y += h
		row += 1
	var wv := pic("waves")
	_ribbon(ci, wv, Rect2(r.position.x, r.position.y - 6.0 + sin(t * 1.6) * 1.5, r.size.x, minf(46.0, r.size.y + 14.0)), 170.0, t * 24.0,
			Rect2(4, 0, wv.get_width() - 8.0, wv.get_height()), minf(1.0, a + 0.15), false)


## a picture repeated along a band, every other copy mirrored (no line where two meet), melting away at both ends; `shift` px: it drifts to the left
static func _ribbon(ci: CanvasItem, tex_: Texture2D, r: Rect2, tile: float, shift: float, src: Rect2, a: float, flip: bool) -> void:
	var fade := minf(26.0, r.size.x * 0.25)
	var cuts := [0.0, fade, r.size.x - fade, r.size.x]
	var c := tile - fposmod(shift, tile)
	while c < r.size.x:
		cuts.append(c)
		c += tile
	cuts.sort()
	var sz := tex_.get_size()
	for i in cuts.size() - 1:
		var x0: float = cuts[i]
		var x1: float = cuts[i + 1]
		if x1 - x0 < 0.5:
			continue
		var n := int(floor(((x0 + x1) * 0.5 + shift) / tile))
		var u0 := clampf((x0 + shift) / tile - n, 0.0, 1.0)
		var u1 := clampf((x1 + shift) / tile - n, 0.0, 1.0)
		if (n % 2 != 0) != flip:
			u0 = 1.0 - u0
			u1 = 1.0 - u1
		var c0 := Color(1, 1, 1, a * clampf(minf(x0, r.size.x - x0) / fade, 0.0, 1.0))
		var c1 := Color(1, 1, 1, a * clampf(minf(x1, r.size.x - x1) / fade, 0.0, 1.0))
		var ua := (src.position.x + u0 * src.size.x) / sz.x
		var ub := (src.position.x + u1 * src.size.x) / sz.x
		var va := src.position.y / sz.y
		var vb := src.end.y / sz.y
		ci.draw_polygon(PackedVector2Array([r.position + Vector2(x0, 0), r.position + Vector2(x1, 0), r.position + Vector2(x1, r.size.y), r.position + Vector2(x0, r.size.y)]),
				PackedColorArray([c0, c1, c1, c0]), PackedVector2Array([Vector2(ua, va), Vector2(ub, va), Vector2(ub, vb), Vector2(ua, vb)]), tex_)


## a falling sheet of water, its streaks running down
static func fall(ci: CanvasItem, r: Rect2, t: float, a := 0.9) -> void:
	var c := pic("curtain")
	var sz := c.get_size()
	var src := Rect2(24, 40, sz.x - 48.0, sz.y - 110.0)
	var piece := maxf(60.0, r.size.x * src.size.y / src.size.x)
	var step := piece * 0.74                                    # (the lengths melt into one another: no line where one ends)
	var side := minf(r.size.x * 0.14, 14.0)                     # (and its two edges are soft)
	var xs := [0.0, side, r.size.x - side, r.size.x]
	var ax := [0.0, 1.0, 1.0, 0.0]
	var y := r.position.y - piece + fposmod(t * 320.0, step)
	while y < r.end.y:
		var ys := [y, y + piece - step, y + step, y + piece]
		var ay := [0.0, 1.0, 1.0, 0.0]
		for j in 3:
			var y0 := maxf(ys[j], r.position.y)
			var y1 := minf(ys[j + 1], r.end.y)
			if y1 - y0 < 0.5:
				continue
			var a0 := lerpf(ay[j], ay[j + 1], (y0 - ys[j]) / (ys[j + 1] - ys[j])) * a
			var a1 := lerpf(ay[j], ay[j + 1], (y1 - ys[j]) / (ys[j + 1] - ys[j])) * a
			for i in 3:
				var pts := PackedVector2Array([Vector2(r.position.x + xs[i], y0), Vector2(r.position.x + xs[i + 1], y0), Vector2(r.position.x + xs[i + 1], y1), Vector2(r.position.x + xs[i], y1)])
				var uv := PackedVector2Array()
				for q in pts:
					uv.append((src.position + Vector2((q.x - r.position.x) / r.size.x * src.size.x, (q.y - y) / piece * src.size.y)) / sz)
				ci.draw_polygon(pts, PackedColorArray([Color(0.9, 0.95, 0.97, a0 * ax[i]), Color(0.9, 0.95, 0.97, a0 * ax[i + 1]), Color(0.9, 0.95, 0.97, a1 * ax[i + 1]), Color(0.9, 0.95, 0.97, a1 * ax[i])]), uv, c)
		y += step


## drops running along a path of water (a thin rill): from a to b
static func rill(ci: CanvasItem, a: Vector2, b: Vector2, t: float, thick := 12.0, al := 0.95) -> void:
	var wv := pic("sea")
	ci.draw_set_transform(a, (b - a).angle(), Vector2.ONE)
	ci.draw_texture_rect_region(wv, Rect2(0, -thick * 0.5, a.distance_to(b), thick), Rect2(10 + fposmod(t * 60.0, 60.0), 60, 180, 24), Color(1.1, 1.25, 1.25, al))
	ci.draw_set_transform(Vector2.ZERO)
	var n := maxi(1, int(a.distance_to(b) / 60.0))
	for i in n:
		mid(ci, "drop", a.lerp(b, fposmod(t * 1.1 + float(i) / n, 1.0)), 15.0, Color(1, 1, 1, al), (b - a).angle() - PI * 0.5)


## a mushroom whose cap's top lies at `y` (w px wide), its stem down to y1
static func mushroom(ci: CanvasItem, name: String, x: float, y: float, w: float, y1: float, mod := Color.WHITE, squash := 0.0, wd := "old") -> void:
	var t := pic(name)
	var tw := float(t.get_width())
	var th := float(t.get_height())
	var ch := w * 0.36 - squash
	var sw := clampf(w * 0.24, 22.0, 46.0)
	var from := y + ch * 0.62
	if y1 - from > sw * 3.2:
		column(ci, wd, "trunk_mid", x, from, y1 - 6.0, sw, Color(1.12, 1.04, 0.94, 1.0) * mod)
		box(ci, wd, "trunk_base", Rect2(x - sw, y1 - sw * 1.5, sw * 2.0, sw * 1.6), Color(1.1, 1.03, 0.94, 1.0) * mod)
	else:
		ci.draw_texture_rect_region(t, Rect2(x - w * 0.24, from, w * 0.48, y1 - from + 4.0), Rect2(tw * 0.24, th * 0.5, tw * 0.52, th * 0.48), mod)
	ci.draw_texture_rect_region(t, Rect2(x - w * 0.5, y - 7.0 + squash * 0.5, w, ch), Rect2(0, 0, tw, th * 0.52), mod)


## a painted standing stone with a light in its heart
static func rune(ci: CanvasItem, foot: Vector2, h: float, on: bool, wd := "old", a := 1.0) -> void:
	if on:
		glow(ci, foot + Vector2(0, -h * 0.55), h * 0.9, Color(1.0, 0.76, 0.35, 0.5 * a))
	put(ci, "stone_lit" if on else "stone_dim", foot, h, tone(wd, a))


## a little painted fish (the pond fish's own parts), `len` px long, swimming to the left
static func fish(ci: CanvasItem, at: Vector2, length: float, mod := Color.WHITE) -> void:
	var k := length / 1050.0
	ci.draw_set_transform(at, 0.0, Vector2(k, k))
	ci.draw_texture(pic("fish/tail"), Vector2(230, -240), mod)
	ci.draw_texture(pic("fish/dorsal"), Vector2(-120, -330), mod)
	ci.draw_texture(pic("fish/body"), Vector2(-500, -160), mod)
	ci.draw_texture(pic("fish/eye_open"), Vector2(-400, -110), mod)
	ci.draw_set_transform(Vector2.ZERO)


## a box of soft shade: full inside, at its edges and corners the fall-off of the painted glow
static func soft_box(ci: CanvasItem, r: Rect2, f: float, col: Color) -> void:
	var t := BowShot.soft_orb(1.0)
	var xs := [r.position.x, r.position.x + f, r.end.x - f, r.end.x]
	var ys := [r.position.y, r.position.y + f, r.end.y - f, r.end.y]
	var u := [0.0, 63.5, 64.5, 128.0]
	for i in 3:
		for j in 3:
			ci.draw_texture_rect_region(t, Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j]), Rect2(u[i], u[j], u[i + 1] - u[i], u[j + 1] - u[j]), col)


## a hollow in the rock: a soft darkness (many layers, no edge anywhere)
static func hollow_dark(ci: CanvasItem, r: Rect2, col := Color(0.05, 0.07, 0.08), a := 0.9) -> void:
	var dot := BowShot._soft_dot()
	var c := r.get_center()
	for i in 3:
		var k := 1.25 - i * 0.2
		ci.draw_texture_rect(dot, Rect2(c - r.size * 0.72 * k, r.size * 1.44 * k), false, Color(col.r, col.g, col.b, a))


## ------------------------------------------------------------------------------------------------ the painted interface (art/ui/v4)
## a painted plate as wide as wanted: both ends keep their shape, only the middle is stretched
static func plate(ci: CanvasItem, r: Rect2, name := "ui/v4/plate_wide", mod := Color.WHITE, cap := 0.24) -> void:
	var t := pic(name)
	var s := t.get_size()
	var cw := minf(s.x * cap * r.size.y / s.y, r.size.x * 0.5)
	ci.draw_texture_rect_region(t, Rect2(r.position, Vector2(cw, r.size.y)), Rect2(0, 0, s.x * cap, s.y), mod)
	ci.draw_texture_rect_region(t, Rect2(r.position + Vector2(cw, 0), Vector2(r.size.x - 2.0 * cw, r.size.y)), Rect2(s.x * cap, 0, s.x * (1.0 - 2.0 * cap), s.y), mod)
	ci.draw_texture_rect_region(t, Rect2(r.position + Vector2(r.size.x - cw, 0), Vector2(cw, r.size.y)), Rect2(s.x * (1.0 - cap), 0, s.x * cap, s.y), mod)


## a painted round button (its gold ring has the radius r) with a painted sign on it
static func knob(ci: CanvasItem, name: String, c: Vector2, r: float, icon := "", mod := Color.WHITE, icon_k := 1.15) -> void:
	mid(ci, "ui/v4/" + name, c, r * 2.36, mod)
	if icon != "":
		mid(ci, icon, c, r * icon_k, mod)


## a heart of the interface: 2 = full, 1 = half, 0 = empty
static func heart(ci: CanvasItem, at: Vector2, h: float, halves: int) -> void:
	mid(ci, ["ui/v4/hud_heart_empty", "ui/v4/hud_heart_half", "ui/v4/hud_heart_full"][clampi(halves, 0, 2)], at, h)


static var _style := {}


## a painted frame as a style box: the picture is scaled to `h` px high first, so its corners keep their right size
## (h = the height of the control for a plate or a pill: side = the part of its width that is an end; top = 0: not cut upwards)
static func style(name: String, h: float, side := 0.27, top := 0.0, mod := Color.WHITE) -> StyleBoxTexture:
	var key := "%s/%d/%.2f/%.2f/%s" % [name, int(h), side, top, mod.to_html()]
	if _style.has(key):
		return _style[key]
	var img := pic("ui/v4/" + name).get_image().duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	var w := maxi(8, int(img.get_width() * h / img.get_height()))
	img.resize(w, maxi(8, int(h)), Image.INTERPOLATE_LANCZOS if h < img.get_height() else Image.INTERPOLATE_CUBIC)
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.texture_margin_left = w * side
	sb.texture_margin_right = w * side
	sb.texture_margin_top = h * top
	sb.texture_margin_bottom = h * top
	sb.modulate_color = mod
	_style[key] = sb
	return sb
