class_name V6Gutter
## TASK_48 (CH01_L5_PUZZLES_AND_SURVIVAL, shared by L5): the water things of level 5, from the level data (props v6_*):
##   v6_gutters  a grid of gutter places on a hill face; the hammer turns a gutter 90°; the water from the source flows along every
##               open trough you can SEE (never upward) and DRIPS where it is cut; three seeded layouts, always >= 2 right ways
##   v6_crow     OB50 the smoke crow: sits on a branch, spreads its wings 0.6 s, pushes a gutter off (the hammer / the elder cub
##               near it scare it away for a while)
##   v6_wheel    the water wheel (S3): turned by the elder cub in form 2 once water reaches it
##   v6_channels the three channels (S3): the hammer opens one sluice; a wrong one pours into the smoke pit (OB51) and a
##               murkling climbs out (the sluice falls shut again)
##   v6_petals   the petal wind (L5-B): warning (petals show the way), gust (it pushes), calm (cross now)
##   v6_sapling  the sapling: dry until the water flag, then green (and the fence of the deed, and the old flower's pollen)
##   v6_flower   the old flower (S5): its gutter branch needs P4; watered it gives pollen (carried to the sapling: W5)
## Every danger warns first (rule 16/21) and has a way round. PLACEHOLDER flat drawing (rule 10): the art list is
## docs/art_prompts/CH01_L5_ASSETS_NEEDED.md. Colours from the Art Brief: wood #9A6B3C, water #4AA8C2, dry soil #A9855A,
## pollen #F3C24D (never white: rule 18).

const WOOD := Color("9a6b3c")
const WOOD_D := Color("6a4626")
const WATER := Color("4aa8c2")
const STONE := Color("7d7f74")
const DRY := Color("a9855a")
const POLLEN := Color("f3c24d")

## the four sides as bits; water never leaves a cell upward
const L := 1
const R := 2
const U := 4
const D := 8


## the sides of a piece: "S" straight (L R), "A" angle (L D), "F" fork (L R D), turned clockwise `rot` quarter turns
static func sides_of(kind: String, rot: int) -> int:
	var base := 0
	match kind:
		"S", "=":
			base = L | R
		"A":
			base = L | D
		"F":
			base = L | R | D
		"v":
			base = U | D
		"7":                     # a stone bend: in from the left, down
			base = L | D
		"r":                     # a stone bend: in from above, out to the right
			base = U | R
		"j":                     # in from above, out to the left
			base = U | L
		"T":                     # a stone fork from above: left and right
			base = U | L | R
		_:
			return 0
	if kind in ["S", "A", "F"]:
		for i in posmod(rot, 4):
			base = _turn(base)
	return base


static func _turn(s: int) -> int:
	var o := 0
	if s & L:
		o |= U
	if s & U:
		o |= R
	if s & R:
		o |= D
	if s & D:
		o |= L
	return o


static func opposite(side: int) -> int:
	return {L: R, R: L, U: D, D: U}[side]


static func step_of(side: int) -> Vector2i:
	return {L: Vector2i(-1, 0), R: Vector2i(1, 0), U: Vector2i(0, -1), D: Vector2i(0, 1)}[side]


## the water through a grid: cells[r][c] kind codes ("." "#" or a piece), rots[r][c], placed[r][c] (false: an empty gutter place).
## Returns {reached, cells (wet [c, r, in_side, sides]), drips ([c, r, side] where it spills), exits}
static func flow(cells: Array, rots: Array, placed: Array, src: Array, src_side: int, dst: Array, dst_side: int) -> Dictionary:
	var rows := cells.size()
	var cols := (cells[0] as Array).size()
	var out := {"reached": false, "cells": [], "drips": []}
	var todo: Array = [[int(src[0]), int(src[1]), src_side]]
	var seen := {}
	while not todo.is_empty():
		var it: Array = todo.pop_front()
		var c: int = it[0]
		var r: int = it[1]
		var inside: int = it[2]
		var key := "%d,%d,%d" % [c, r, inside]
		if seen.has(key):
			continue
		seen[key] = true
		if c < 0 or r < 0 or c >= cols or r >= rows:
			out.drips.append([c, r, inside])
			continue
		var kind := String(cells[r][c])
		var s := 0
		if kind in ["S", "A", "F"]:
			s = sides_of(kind, int(rots[r][c])) if bool(placed[r][c]) else 0
		else:
			s = sides_of(kind, 0)
		if not (s & inside):
			out.drips.append([c, r, inside])
			continue
		out.cells.append([c, r, inside, s])
		for side in [L, R, D]:
			if side == inside or not (s & side):
				continue
			if c == int(dst[0]) and r == int(dst[1]) and side == dst_side:
				out.reached = true
				continue
			var n := step_of(side)
			todo.append([c + n.x, r + n.y, opposite(side)])
	return out


## the right turns of every gutter place (brute force over 4^n; n <= 7 here). Each answer: {rots (Dictionary "c,r" -> rot), wet
## (Array of "c,r" the water passes)}
static func solutions(cells: Array, src: Array, src_side: int, dst: Array, dst_side: int) -> Array:
	var slots: Array = []
	for r in cells.size():
		for c in (cells[r] as Array).size():
			if String(cells[r][c]) in ["S", "A", "F"]:
				slots.append(Vector2i(c, r))
	var rots: Array = []
	var placed: Array = []
	for r in cells.size():
		rots.append([])
		placed.append([])
		for c in (cells[r] as Array).size():
			rots[r].append(0)
			placed[r].append(true)
	var res: Array = []
	var n := slots.size()
	for code in int(pow(4, n)):
		var k := code
		for sv in slots:
			rots[sv.y][sv.x] = k % 4
			k = k / 4
		var f := flow(cells, rots, placed, src, src_side, dst, dst_side)
		if f.reached:
			var m := {}
			for sv in slots:
				m["%d,%d" % [sv.x, sv.y]] = int(rots[sv.y][sv.x])
			res.append({"rots": m, "wet": f.cells.map(func(x): return "%d,%d" % [x[0], x[1]])})
	return res


## ------------------------------------------------------------------------------------------------ the gutter network
## "x","y": the top-left cell's middle; "w","h" a cell; "layouts": 3 x {"rows": [[codes]], "rots": [[0..3]]} (seeded by "id");
## "src": [c, r, "L"|"U"], "dst": [c, r, "R"|"D"]; "flag" set while the water reaches dst; "needs" flags before the water runs;
## "place": the gutters lie by the path and each has to be set in its place first (hold, with "tool"); "support": a flag that
## puts up the wooden posts first (Tamrel: a gutter never floats, rule 17); "read": the flag of Fenwyl's reading (the light
## trail of one right way for 5 s); "fixed_seed": a test layout.
class Gutters extends V6.Base:
	var cells: Array = []
	var rots: Array = []
	var placed: Array = []
	var layout := 0
	var result := {"reached": false, "cells": [], "drips": []}
	var turns := 0                 ## hammer turns (tests)
	var sets := 0                  ## gutters set in place (tests)
	var knocked := 0               ## pushed off by crows (tests)
	var spills := 0                ## times the water spilled somewhere new (tests: the trial way)
	var trail_t := 0.0             ## Fenwyl's light trail (s left)
	var trail: Dictionary = {}     ## "c,r" -> rot of the shown way
	var trail_cells: Array = []
	var _hold := 0.0
	var _hold_at := Vector2i(-1, -1)
	var _read_seen := false
	var _drip_t := 0.0
	var falling: Array = []        ## knocked gutters falling: {at, v, t, kind, rot}

	func _ready() -> void:
		z_index = 2
		add_to_group("v6_gutters")
		var ls: Array = d.layouts
		layout = int(d.fixed_seed) if d.has("fixed_seed") else V6.pair_pick(String(d.get("id", "gutters")) + "_layout", ls.size(), String(level.get("level_id")).ends_with("_a"))
		var lay: Dictionary = ls[layout % ls.size()]
		cells = (lay.rows as Array).duplicate(true)
		rots = (lay.rots as Array).duplicate(true)
		for r in cells.size():
			placed.append([])
			for c in (cells[r] as Array).size():
				placed[r].append(not bool(d.get("place", false)))
		_hook.call_deferred()
		refresh()

	func _hook() -> void:
		var h: HeroBody = level.get("hero")
		if h != null and not h.struck.is_connected(_on_struck):
			h.struck.connect(_on_struck)

	func cols() -> int:
		return (cells[0] as Array).size()

	func at_cell(c: int, r: int) -> Vector2:
		return global_position + Vector2(c * float(d.w), r * float(d.h))

	func is_slot(c: int, r: int) -> bool:
		return String(cells[r][c]) in ["S", "A", "F"]

	func side_bit(s: String) -> int:
		return {"L": L, "R": R, "U": U, "D": D}[s]

	func running() -> bool:
		return st().all_of(d.get("needs", []))

	func supported() -> bool:
		return not d.has("support") or st().has(String(d.support))

	func refresh() -> void:
		if not running():
			result = {"reached": false, "cells": [], "drips": []}
			return
		var before: int = (result.drips as Array).size()
		var src: Array = d.src
		var dst: Array = d.dst
		var old_drips := str(result.drips)
		result = V6Gutter.flow(cells, rots, placed, [src[0], src[1]], side_bit(String(src[2])), [dst[0], dst[1]], side_bit(String(dst[2])))
		if str(result.drips) != old_drips and not (result.drips as Array).is_empty():
			spills += 1
		var _b := before
		if level != null and d.has("flag"):
			if result.reached and not st().has(String(d.flag)):
				st().set_flag(String(d.flag))
				Snd.play("piece_found", -4.0, 0.8)
				if d.has("say"):
					level.say_queued(Strings.t(String(d.say)), 3.0, String(d.say))

	## the nearest gutter place to a point (within reach), else (-1, -1)
	func slot_near(p: Vector2, reach: float) -> Vector2i:
		var best := Vector2i(-1, -1)
		var bd := reach
		for r in cells.size():
			for c in cols():
				if is_slot(c, r):
					var dd := at_cell(c, r).distance_to(p)
					if dd < bd:
						bd = dd
						best = Vector2i(c, r)
		return best

	func _on_struck(at: Vector2) -> void:
		if st().actor_id() != "hero" or st().has(String(d.get("flag", "~"))) and bool(d.get("lock_when_done", true)):
			return
		var s := slot_near(at, float(d.get("reach", 120.0)))
		var h: HeroBody = st().actor()
		if s.x < 0 and h != null:
			s = slot_near(h.global_position + Vector2(0, -60), float(d.get("reach", 120.0)))
		if s.x < 0 or not bool(placed[s.y][s.x]):
			return
		turn(s)

	func turn(s: Vector2i) -> void:
		rots[s.y][s.x] = (int(rots[s.y][s.x]) + 1) % 4
		turns += 1
		Snd.play("lever_pull", -6.0, 1.3)
		refresh()

	## a crow pushed it off: it falls (it lies on the path again, to be set once more)
	func knock(s: Vector2i) -> bool:
		if not bool(placed[s.y][s.x]) or st().has(String(d.get("flag", "~"))):
			return false
		placed[s.y][s.x] = false
		knocked += 1
		falling.append({"at": at_cell(s.x, s.y) - global_position, "v": Vector2(randf_range(-60, 60), -120), "t": 0.0, "kind": String(cells[s.y][s.x]), "rot": int(rots[s.y][s.x])})
		Snd.play("wood_work", -4.0, 0.7)
		refresh()
		return true

	func step(delta: float) -> void:
		for f in falling.duplicate():
			f.t += delta
			f.v.y += 1400.0 * delta
			f.at += f.v * delta
			if f.t > 1.4:
				falling.erase(f)
		_drip_t += delta
		trail_t = maxf(0.0, trail_t - delta)
		if d.has("read") and st().has(String(d.read)) and not _read_seen:
			_read_seen = true
			show_trail()
		if not running():
			return
		if (result.cells as Array).is_empty() and not (result.drips as Array).size():
			refresh()
		# setting a gutter in its place: stand still by it (with the gutter maker) for "hold" s
		var a: HeroBody = st().actor()
		if not bool(d.get("place", false)) or a == null or st().actor_id() != "hero" or not supported():
			_hold = 0.0
			return
		var tool := String(d.get("tool", ""))
		if tool != "" and Inventory.tool_level(tool) <= 0:
			_hold = 0.0
			return
		var s := slot_near(a.global_position + Vector2(0, -float(d.get("hand", 90.0))), float(d.get("place_r", 110.0)))
		if s.x < 0 or bool(placed[s.y][s.x]) or not a.is_on_floor() or absf(a.velocity.x) > 40.0:
			_hold = 0.0
			return
		if s != _hold_at:
			_hold = 0.0
			_hold_at = s
		_hold += delta
		a.set_meta("working", true)
		if _hold >= float(d.get("hold", 0.6)):
			_hold = 0.0
			placed[s.y][s.x] = true
			sets += 1
			Snd.play("wood_work", -4.0, 1.1)
			refresh()

	## Fenwyl reads the hill: one right way glows for 5 s (the turns each gutter needs)
	func show_trail() -> void:
		var src: Array = d.src
		var dst: Array = d.dst
		var all := V6Gutter.solutions(cells, [src[0], src[1]], side_bit(String(src[2])), [dst[0], dst[1]], side_bit(String(dst[2])))
		if all.is_empty():
			return
		trail = all[0].rots
		trail_cells = all[0].wet
		trail_t = float(d.get("trail_secs", 5.0))
		Snd.play("dew", -4.0, 1.4)

	func all_placed() -> bool:
		for r in cells.size():
			for c in cols():
				if is_slot(c, r) and not bool(placed[r][c]):
					return false
		return true

	func labels() -> Array:
		if level == null or st().has(String(d.get("flag", "~"))) or not running():
			return []
		var a: HeroBody = st().actor()
		if a == null or absf(a.global_position.x - (global_position.x + cols() * float(d.w) * 0.5)) > cols() * float(d.w) * 0.5 + 300.0:
			return []
		if absf(a.global_position.y - global_position.y) > 600.0:
			return []
		if d.has("support") and not supported():
			return [[Vector2(cols() * float(d.w) * 0.5, -150), Strings.t(String(d.get("support_tag", "l5_tag_support"))), 22, Color("ffd27a")]]
		var tool := String(d.get("tool", ""))
		if bool(d.get("place", false)) and tool != "" and Inventory.tool_level(tool) <= 0:
			return [[Vector2(cols() * float(d.w) * 0.5, -150), Strings.t("v6_need_tool"), 24, Color("ffb070")]]
		if bool(d.get("place", false)) and not all_placed():
			return [[Vector2(cols() * float(d.w) * 0.5, -150), Strings.t("l5_tag_place"), 22, Color("fff6dc")]]
		return [[Vector2(cols() * float(d.w) * 0.5, -150), Strings.t("l5_tag_turn"), 22, Color("fff6dc")]]

	func _draw() -> void:
		var w := float(d.w)
		var h := float(d.h)
		var wd := KitArt.world(level)
		var tone := KitArt.tone(wd)
		# the supports (rule 17): posts from each gutter place down to the ground, once there is a reason for them
		for r in cells.size():
			for c in cols():
				var p := at_cell(c, r) - global_position
				var k := String(cells[r][c])
				if is_slot(c, r):
					if supported():
						var y: float = level.floor_below(global_position.x + p.x, global_position.y + p.y + 20.0) - global_position.y if level != null else p.y + 200.0
						var y1 := p.y + 14.0 + clampf(y - p.y - 14.0, 0.0, 900.0)
						for x in [-w * 0.3, w * 0.3]:
							KitArt.post(self, wd, p.x + x, p.y + 10.0, y1, 17.0)
						KitArt.along(self, wd, "stick", p + Vector2(-w * 0.3, 40.0), p + Vector2(w * 0.3, minf(y1 - p.y - 14.0, 90.0)), 12.0)
					else:
						for x in [-w * 0.3, w * 0.3]:                 # where the posts will stand: their pale shadow (Tamrel's job)
							KitArt.post(self, wd, p.x + x, p.y + 14.0, p.y + 144.0, 17.0, Color(1, 1, 1, 0.32))
					if bool(placed[r][c]):
						_piece(p, V6Gutter.sides_of(k, int(rots[r][c])), false, Color.WHITE, w, h)
					else:
						KitArt.mid(self, "ring", p, 70.0 + 5.0 * sin(_t * 4.0), Color(1.0, 0.85, 0.55, 0.9), _t * 0.4)
				elif k == "#":                                      # a rock or a root knot in the way
					KitArt.stand(self, wd, "rocks", p + Vector2(0, w * 0.26), w * 0.5)
				elif k != ".":
					_piece(p, V6Gutter.sides_of(k, 0), true, tone, w, h)
		# Fenwyl's light trail: the right turn of each gutter glows (5 s)
		if trail_t > 0.0:
			var a := clampf(trail_t, 0.0, 1.0)
			for key in trail_cells:
				var cr: PackedStringArray = String(key).split(",")
				var p := at_cell(int(cr[0]), int(cr[1])) - global_position
				KitArt.glow(self, p, 78.0, Color(0.55, 0.95, 0.8, 0.6 * a))
				if trail.has(key):
					_piece(p, V6Gutter.sides_of(String(cells[int(cr[1])][int(cr[0])]), int(trail[key])), false, Color(0.6, 1.3, 1.1, 0.75 * a), w * 0.8, h)
		# the water: along every wet trough (it moves), and a drip where it is cut
		for cell in result.cells:
			var p := at_cell(int(cell[0]), int(cell[1])) - global_position
			var s: int = cell[3]
			for side in [L, R, U, D]:
				if s & side:
					var e := p + Vector2(V6Gutter.step_of(side)) * Vector2(w, h) * 0.5
					if side == int(cell[2]):
						KitArt.rill(self, e, p, _t)
					else:
						KitArt.rill(self, p, e, _t)
		for dr in result.drips:
			var p := at_cell(int(dr[0]), int(dr[1])) - global_position + Vector2(V6Gutter.step_of(int(dr[2]))) * Vector2(w, h) * 0.5
			var floor_y: float = (level.floor_below(global_position.x + p.x, global_position.y + p.y + 10.0) - global_position.y) if level != null else p.y + 300.0
			var fall := clampf(floor_y - p.y, 40.0, 900.0)
			for i in 4:
				var f := fposmod(_drip_t * 1.3 + i * 0.25, 1.0)
				KitArt.mid(self, "drop", p + Vector2(sin(i * 2.1) * 4.0, f * f * fall), 17.0)
			KitArt.mid(self, "ripple", p + Vector2(0, fall - 6.0), 26.0 + 10.0 * fposmod(_drip_t * 1.3, 1.0), Color(1, 1, 1, 0.8))
		for f in falling:
			_piece(f.at, V6Gutter.sides_of(String(f.kind), int(f.rot)), false, Color.WHITE, w * 0.9, h)
		# "spring": the stone spring at the source (S1); "pour": the fixed open trough the water runs on from the last cell (world
		# points; on posts to the ground, rule 17), wet only while the water gets through
		if d.has("spring"):
			var sp := at_cell(int(d.src[0]), int(d.src[1])) - global_position + Vector2(-w * 0.5 - 60.0, 0)
			var fy0: float = level.floor_below(global_position.x + sp.x, global_position.y + sp.y + 20.0) - global_position.y if level != null else sp.y + 100.0
			KitArt.put(self, "spring" if running() else "ch01_items/waterfall/fall_low", Vector2(sp.x, minf(fy0 + 6.0, sp.y + 190.0)), 230.0, tone if running() else Color(0.72, 0.7, 0.66))
			KitArt.span(self, "tablet", sp + Vector2(20, 6), sp + Vector2(66, 0), 26.0, tone)
			if running():
				KitArt.rill(self, sp + Vector2(20, 6), sp + Vector2(66, 0), _t)
		var pts: Array = d.get("pour", [])
		for i in range(pts.size() - 1):
			var a := Vector2(float(pts[i][0]), float(pts[i][1])) - global_position
			var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1])) - global_position
			var mid := a.lerp(b, 0.5)
			if level != null and absf(b.y - a.y) < 40.0:
				var fy: float = level.floor_below(global_position.x + mid.x, global_position.y + mid.y + 12.0) - global_position.y
				KitArt.post(self, wd, mid.x, mid.y + 6.0, mid.y + 8.0 + clampf(fy - mid.y - 8.0, 0.0, 900.0), 17.0)
			KitArt.along(self, wd, "beam", a, b, 30.0)
			if result.reached:
				KitArt.rill(self, a, b, _t)

	## a trough: from the middle to every open side (the U side only reaches the rim: water comes in from above)
	## one trough: a painted beam (wood) or a runed stone bar along every side it opens to, a rope-bound head in the middle
	func _piece(p: Vector2, s: int, stone: bool, mod: Color, w: float, h: float) -> void:
		for side in [L, R, U, D]:
			if s & side:
				var e := p + Vector2(V6Gutter.step_of(side)) * Vector2(w, h) * (0.5 if side != U else 0.3)
				if stone:
					KitArt.span(self, "tablet", p, e, 34.0, mod)
				else:
					KitArt.along(self, KitArt.world(level), "beam", p, e, 32.0, mod)
		var r := 21.0
		if stone:
			KitArt.mid(self, "v3/l1_pond_v3/04", p, r * 1.9, mod)
		else:
			KitArt.box(self, KitArt.world(level), "post_top", Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), mod)


## ------------------------------------------------------------------------------------------------ OB50 the smoke crow
## "x","y" its branch; "net" the gutters' id, "slot" [c, r] the gutter it goes for; "every" s between pushes. It spreads its
## wings 0.6 s first (and caws). A hammer blow within "scare_r" of it, or the elder cub near it, sends it off for "away" s.
## Gone for good once that network carries water.
class Crow extends V6.Base:
	var rig: BlankRig
	var state := "perch"
	var t := 0.0
	var pushes := 0
	var scared := 0
	var _from := Vector2.ZERO
	var _aim := Vector2i.ZERO

	func _ready() -> void:
		z_index = 6
		add_to_group("v6_crow")
		rig = BlankRig.make("smoke_crow")
		add_child(rig)
		t = float(d.get("first", d.get("every", 7.0)))
		_hook.call_deferred()

	func _hook() -> void:
		var h: HeroBody = level.get("hero")
		if h != null and not h.struck.is_connected(_on_struck):
			h.struck.connect(_on_struck)

	func net() -> Node:
		for n in get_tree().get_nodes_in_group("v6_gutters"):
			if String(n.d.get("id", "")) == String(d.net):
				return n
		return null

	## the gutter it goes for: "slot" [c, r] or a list of them (the seeded layouts differ: the first placed gutter place)
	func target(n: Node) -> Vector2i:
		var l: Array = d.slot if (d.slot as Array).size() > 0 and d.slot[0] is Array else [d.slot]
		for q in l:
			var v := Vector2i(int(q[0]), int(q[1]))
			if v.y < n.cells.size() and v.x < n.cols() and n.is_slot(v.x, v.y) and bool(n.placed[v.y][v.x]):
				return v
		return Vector2i(int(l[0][0]), int(l[0][1]))

	func _on_struck(at: Vector2) -> void:
		if state in ["away", "gone"]:
			return
		if at.distance_to(rig.global_position) < float(d.get("scare_r", 170.0)) or (st().actor().global_position + Vector2(0, -60)).distance_to(rig.global_position) < float(d.get("scare_r", 170.0)):
			scare()

	func scare() -> void:
		scared += 1
		state = "away"
		t = float(d.get("away", 9.0))
		Snd.play("crow_caw", -4.0, 1.2)

	func step(delta: float) -> void:
		var n := net()
		if n == null:
			return
		if state != "gone" and st().has(String(n.d.get("flag", "~"))):
			state = "gone"
		var perch := Vector2.ZERO
		var c: Node2D = level.companion
		if state == "perch" and c != null and c.global_position.distance_to(global_position) < float(d.get("cub_r", 150.0)):
			scare()                                              # the elder cub runs at it: it flies off
		t -= delta
		match state:
			"perch":
				rig.position = rig.position.lerp(perch, 1.0 - exp(-delta * 6.0))
				rig.pose = "idle"
				var s := target(n)
				if t <= 0.0 and n.running() and bool(n.placed[s.y][s.x]):
					state = "wings"
					t = float(d.get("tele", 0.6))
					Snd.play("crow_caw", -5.0)
				elif t <= 0.0:
					t = 1.0
			"wings":
				rig.pose = "special"
				if t <= 0.0:
					state = "dive"
					_from = rig.position
					_aim = target(n)
					t = 0.5
			"dive":
				var s := _aim
				var to: Vector2 = n.at_cell(s.x, s.y) - global_position
				rig.position = _from.lerp(to, 1.0 - t / 0.5)
				rig.pose = "run"
				if t <= 0.0:
					if n.knock(s):
						pushes += 1
					state = "back"
					t = 0.8
			"back":
				rig.position = rig.position.lerp(perch, 1.0 - exp(-delta * 4.0))
				if t <= 0.0:
					state = "perch"
					t = float(d.get("every", 7.0))
			"away":
				rig.position = rig.position.lerp(Vector2(-300, -700), 1.0 - exp(-delta * 2.0))
				rig.pose = "run"
				if t <= 0.0:
					state = "back"
					t = 1.4
			"gone":
				rig.position = rig.position.lerp(Vector2(400, -900), 1.0 - exp(-delta * 1.5))
				rig.pose = "run"
		rig.facing = -1.0
		rig.tick(delta, 0.0)

	func _draw() -> void:
		if state == "gone":
			return
		# the branch it sits on, grown out of the trunk / cliff at "root_x" (rule 17)
		var wd := KitArt.world(level)
		var bx := float(d.get("root_dx", 90.0))
		if bool(d.get("trunk", false)) and level != null:          # an old dead tree it sits in, standing on the ground
			var fy: float = level.floor_below(global_position.x + bx, global_position.y + 30.0) - global_position.y
			KitArt.fill(self, "trunk_grey" if wd == "new" else "trunk", Rect2(bx - 30, -76, 60, fy + 82), KitArt.tone(wd))
			KitArt.box(self, wd, "trunk_base", Rect2(bx - 52, fy - 72, 104, 80))
		KitArt.span(self, "v3/long_branches_v4/03", Vector2(bx, 20), Vector2(-96, 6), 44.0, KitArt.tone(wd))
		# its smoke: dark purple wisps, never white (rule 18)
		for i in 3:
			var f := fposmod(_t * 0.6 + i / 3.0, 1.0)
			KitArt.mid(self, "smoke_low", rig.position + Vector2(-10 - 20 * f, -40 - 50 * f), 34.0 + 16.0 * f, Color(1, 1, 1, 0.7 * (1.0 - f)))
		if state == "wings":                                     # its warning: the wings open (a red ring, 0.6 s)
			KitArt.mid(self, "swirl", rig.position + Vector2(0, -30), 116.0, Color(1.0, 0.42, 0.32, 0.9), _t * 3.0)


## ------------------------------------------------------------------------------------------------ the water wheel (S3)
## "r" its radius; "water" the flag of water reaching it (else it stands dry); "flag" the flag that turns it (the elder cub's job).
## While it turns its buckets lift the water to the channels and its axle lifts the rock "lifts" (a v6_gate needs the flag).
class Wheel extends V6.Base:
	var angle := 0.0

	func _ready() -> void:
		z_index = 1
		add_to_group("v6_wheel")

	func turning() -> bool:
		return st().has(String(d.flag)) and st().has(String(d.water))

	func step(delta: float) -> void:
		if turning():
			angle += delta * 0.9
		elif st().has(String(d.water)):
			angle += delta * 0.05 * sin(_t * 1.3)            # water in the basin: it rocks, waiting for a push

	func _draw() -> void:
		var r := float(d.get("r", 150.0))
		var c := Vector2(0, -r - 20.0)
		var wd := KitArt.world(level)
		# its frame on the ground (rule 17)
		KitArt.along(self, wd, "beam", c, Vector2(-r * 0.7, 0), 30.0)
		KitArt.along(self, wd, "beam", c, Vector2(r * 0.7, 0), 30.0)
		for i in 8:
			var a := angle + TAU * i / 8.0
			KitArt.along(self, wd, "stick_thick", c, c + Vector2.from_angle(a) * r, 24.0)
		for i in 16:                                                # the rim, of short curved boards
			var a := angle + TAU * i / 16.0
			var b := angle + TAU * (i + 1) / 16.0
			KitArt.along(self, wd, "beam", c + Vector2.from_angle(a - 0.03) * r * 0.97, c + Vector2.from_angle(b + 0.03) * r * 0.97, 24.0)
		for i in 8:
			var a := angle + TAU * i / 8.0
			var b := c + Vector2.from_angle(a) * r
			var tan := Vector2.from_angle(a + PI * 0.5)
			KitArt.along(self, wd, "plank_b", b - tan * 24.0, b + tan * 24.0, 30.0)
			if turning() and sin(a) < 0.0:
				KitArt.mid(self, "drop", b + Vector2(0, -8), 26.0)
		KitArt.box(self, wd, "post_top", Rect2(c - Vector2(27, 27), Vector2(54, 54)))
		KitArt.fill(self, "basin_water" if st().has(String(d.water)) else "basin", Rect2(-r - 40.0, -52.0, 2.0 * r + 80.0, 62.0), KitArt.tone(wd))
		if turning():                                               # the lifted water spills into the channel head above it
			for i in 4:
				var f := fposmod(_t * 1.5 + i * 0.25, 1.0)
				KitArt.mid(self, "drop", c + Vector2(r * 0.2 + 6.0 * sin(i * 2.0), -r - 10.0 + f * 34.0), 20.0)


## ------------------------------------------------------------------------------------------------ the three channels (S3)
## "xs": the three sluices (x offsets); "y_out" where they pour; "needs" the flags before water reaches them; "flag" set by the
## right one (seeded "right" of 3 by "id", or "fixed": i); "pit": [x, y] the smoke pit under the wrong ones (OB51). A blow on a
## sluice opens it; a wrong one shuts again after "shut" s, and a murkling climbs out of the pit (freed with the hammer, as ever).
class Channels extends V6.Base:
	var right := 0
	var open_i := -1
	var shut_t := 0.0
	var wrong := 0
	var murklings := 0
	var trail_t := 0.0
	var _read_seen := false

	func _ready() -> void:
		z_index = 2
		add_to_group("v6_channels")
		right = int(d.fixed) if d.has("fixed") else V6.pair_pick(String(d.get("id", "channels")) + "_right", 3, String(level.get("level_id")).ends_with("_a"))
		_hook.call_deferred()

	func _hook() -> void:
		var h: HeroBody = level.get("hero")
		if h != null and not h.struck.is_connected(_on_struck):
			h.struck.connect(_on_struck)

	func running() -> bool:
		return st().all_of(d.get("needs", []))

	func sluice(i: int) -> Vector2:
		return global_position + Vector2(float(d.xs[i]), 0)

	func _on_struck(at: Vector2) -> void:
		if not running() or st().has(String(d.flag)) or open_i >= 0 or st().actor_id() != "hero":
			return
		var a: HeroBody = st().actor()
		for e in get_tree().get_nodes_in_group("enemy"):     # (Q149: a blow at the murkling beside him is not a blow at a sluice)
			if not e.released and a != null and absf((e as Node2D).global_position.x - a.global_position.x) < 200.0 \
					and ((e as Node2D).global_position.x - a.global_position.x) * a.facing > 0.0 and absf((e as Node2D).global_position.y - a.global_position.y) < 100.0:
				return
		for i in 3:                                          # (Q149: the sluice he stands at comes first: a blow toward the
			if a != null and absf(a.global_position.x - sluice(i).x) < 70.0 and absf(a.global_position.y - global_position.y) < 120.0:
				open(i)                                      # next one opened the neighbour and the right one could not be reached)
				return
		for i in 3:
			if at.distance_to(sluice(i) + Vector2(0, -60)) < 110.0:
				open(i)
				return

	func open(i: int) -> void:
		open_i = i
		Snd.play("gate", -4.0, 1.1)
		if i == right:
			st().set_flag(String(d.flag))
			if d.has("say"):
				level.say_queued(Strings.t(String(d.say)), 3.0, String(d.say))
			return
		wrong += 1
		shut_t = float(d.get("shut", 3.0))
		level.say_queued(Strings.t(String(d.get("say_wrong", "l5_say_wrong_channel"))), 2.8, "l5_wrong_channel")
		if d.has("pit"):
			murklings += 1
			var e := Enemy.make("murkling", Vector2(float(d.pit[0]), float(d.pit[1]) - 30.0), level, 160.0)
			level.add_child(e)

	func step(delta: float) -> void:
		trail_t = maxf(0.0, trail_t - delta)
		if d.has("read") and st().has(String(d.read)) and not _read_seen:
			_read_seen = true
			trail_t = float(d.get("trail_secs", 5.0))
		if shut_t > 0.0:
			shut_t -= delta
			if shut_t <= 0.0:
				open_i = -1
				Snd.play("gate", -6.0, 0.8)

	func labels() -> Array:
		if level == null or not running() or st().has(String(d.flag)) or not near_actor(600.0, 300.0):
			return []
		return [[Vector2(float(d.xs[1]), -190), Strings.t(String(d.get("tag", "l5_tag_channel"))), 22, Color("fff6dc")]]

	func _draw() -> void:
		var wet := running()
		var tone := KitArt.tone(KitArt.world(level))
		for i in 3:
			var x := float(d.xs[i])
			var open: bool = open_i == i or (i == right and st().has(String(d.flag)))
			if open and wet:                                         # the water pours down where this channel goes
				KitArt.fall(self, Rect2(x - 20, -10, 40, float(d.get("pour", 260.0))), _t, 0.9)
				KitArt.put(self, "splash", Vector2(x, float(d.get("pour", 260.0)) + 8.0), 46.0)
			if trail_t > 0.0 and i == right:                          # Fenwyl's reading: the right sluice glows
				KitArt.glow(self, Vector2(x, -90), 110.0, Color(0.55, 0.95, 0.8, 0.8 * clampf(trail_t, 0.0, 1.0)))
			# the painted sluice in its stone frame (its board up = open)
			KitArt.fill(self, "gate_open" if open else "gate_shut", Rect2(x - 62, -124 - (20 if open else 0), 124, 128 + (20 if open else 0)), tone)
			if wet:
				KitArt.rill(self, Vector2(x - 36, -8), Vector2(x + 36, -8), _t + i, 12.0)
			if wet and not st().has(String(d.flag)) and open_i < 0:
				V6.marker(self, Vector2(x, -160), _t + i)
		if d.has("pit"):                                             # OB51 the smoke pit: purple bubbles (never white)
			var p := Vector2(float(d.pit[0]), float(d.pit[1])) - global_position
			KitArt.mid(self, "spores", p + Vector2(0, 0), 130.0, Color(0.8, 0.75, 0.9, 0.85))
			for k in 5:
				var f := fposmod(_t * 0.7 + k * 0.2, 1.0)
				KitArt.mid(self, "v3/smoke_fish_fx_v3/05", p + Vector2(sin(k * 1.7) * 40.0, -f * 60.0), 16.0 + 14.0 * f, Color(1, 1, 1, 1.0 - f))


## ------------------------------------------------------------------------------------------------ the petal wind (L5-B)
## x0..x1: "calm" s, then "warn" s (the petals turn and stream the way it will blow: dir), then "gust" s pushing "push" px/s
## (on the ground half of it). Whoever crosses in the calm is safe; a gust can throw a jumper off a thin branch.
class Petals extends V6.Base:
	var phase := "calm"
	var t := 0.0
	var gusts := 0
	var pushed := 0.0

	func _ready() -> void:
		z_index = 7
		add_to_group("v6_petals")
		t = float(d.get("calm", 3.0))

	func dir() -> float:
		return signf(float(d.get("dir", 1.0)))

	func step(delta: float) -> void:
		t -= delta
		match phase:
			"calm":
				if t <= 0.0:
					phase = "warn"
					t = float(d.get("warn", 1.2))
					Snd.play("wind_gust", -10.0, 1.2)
			"warn":
				if t <= 0.0:
					phase = "gust"
					t = float(d.get("gust", 2.0))
					gusts += 1
					Snd.play("wind_gust", -4.0)
			"gust":
				var a: HeroBody = st().actor()
				if a != null and a.global_position.x > float(d.x0) and a.global_position.x < float(d.x1) and absf(a.global_position.y - global_position.y) < float(d.get("h", 500.0)):
					var k := float(d.get("floor_k", 0.5)) if a.is_on_floor() else 1.0
					a.wind_x = dir() * float(d.get("push", 380.0)) * k
					a.wind_hold = 3
					pushed += delta
				if t <= 0.0:
					phase = "calm"
					t = float(d.get("calm", 3.0))

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		var x0 := float(d.x0) - global_position.x
		if phase != "calm":                                          # the gust itself: long painted swirls
			for i in 4:
				var x := x0 + fposmod(i * w / 4.0 + _t * (200.0 if phase == "warn" else 620.0) * dir(), w)
				KitArt.mid(self, "wind", Vector2(x, -90.0 - i * 78.0), 66.0, Color(1.0, 0.9, 0.94, 0.4 if phase == "warn" else 0.7), 0.0, dir() < 0.0)
		var n := int(w / 70.0)
		for i in n:
			var speed := 30.0 if phase == "calm" else (160.0 if phase == "warn" else 520.0)
			var x := x0 + fposmod(i * 70.0 + _t * speed * dir() + sin(i * 1.3) * 40.0, w)
			var y := -40.0 - fposmod(i * 53.0, float(d.get("h", 500.0))) + sin(_t * 2.0 + i) * 14.0
			KitArt.mid(self, "petal" if i % 2 == 0 else "petal_b", Vector2(x, y), 17.0, Color.WHITE, sin(_t * (1.5 if phase == "calm" else 7.0) + i) * 1.2)


## ------------------------------------------------------------------------------------------------ the sapling (S7)
## "water" the flag of the water reaching it: dry soil and a drooping sapling until then, then green; "fence" the deed's flag
## (Tamrel's root fence); "pollen" the flag of the old flower's pollen poured at its foot (W5).
class Sapling extends V6.Base:
	var grow := 0.0

	func _ready() -> void:
		z_index = 2
		add_to_group("v6_sapling")
		drop_to_floor.call_deferred()

	func step(delta: float) -> void:
		grow = move_toward(grow, 1.0 if st().has(String(d.water)) else 0.0, delta * 0.4)

	func _draw() -> void:
		if d.has("from_x") and grow > 0.0:                         # the water arriving along the yard (a rill in the dry soil)
			var x0 := float(d.from_x) - global_position.x
			var reach := minf(grow * 3.0, 1.0)
			KitArt.rill(self, Vector2(x0, -2), Vector2(lerpf(x0, 0.0, reach), -2), _t, 13.0)
		KitArt.fill(self, "soil", Rect2(-150, -44, 300, 62), Color(0.95, 0.9, 0.82).lerp(Color(0.78, 0.74, 0.7), grow))
		var lean := (1.0 - grow) * 0.12 + 0.02 * sin(_t * 1.5)
		if grow < 0.999:
			KitArt.put(self, "sap_dry", Vector2(0, -8), 210.0, Color(1, 1, 1, 1.0 - grow), false, lean)
		if grow > 0.0:
			KitArt.put(self, "sap_leafy", Vector2(0, -8), 200.0 + 60.0 * grow, Color(1, 1, 1, minf(1.0, grow * 1.6)), false, lean)
		if d.has("pollen") and st().has(String(d.pollen)):
			for i in 8:
				var f := fposmod(_t * 0.4 + i / 8.0, 1.0)
				KitArt.mid(self, "spark", Vector2(sin(i * 2.3) * 90.0, -10.0 - 120.0 * f), 18.0, Color(1, 1, 1, 1.0 - f))
		if d.has("fence") and st().has(String(d.fence)):
			KitArt.fill(self, "lattice", Rect2(-166, -92, 332, 98))


## ------------------------------------------------------------------------------------------------ the old flower (S5)
## "water" the flag of its gutter branch (the P4 gutter set by the hero); then it opens and gives pollen (a carried item)
class Flower extends V6.Base:
	var open := 0.0

	func _ready() -> void:
		z_index = 2
		add_to_group("v6_flower")
		drop_to_floor.call_deferred()

	func step(delta: float) -> void:
		open = move_toward(open, 1.0 if st().has(String(d.water)) else 0.0, delta * 0.5)

	func _draw() -> void:
		KitArt.put(self, "v3/env_moving_v3/01", Vector2(0, 4), 176.0)
		KitArt.put(self, "v3/dawn_kit_v3/29", Vector2(0, 6), 62.0)
		if open > 0.05:
			KitArt.mid(self, "bloom", Vector2(0, -184), 60.0 + 66.0 * open, Color(1, 1, 1, minf(1.0, open * 1.5)), sin(_t * 0.9) * 0.06)
		if open < 0.95:
			KitArt.mid(self, "bud", Vector2(0, -190), 84.0, Color(1, 1, 1, 1.0 - open))
		if open > 0.5:                                              # the pollen and the bees' trail toward it
			for i in 6:
				var f := fposmod(_t * 0.5 + i / 6.0, 1.0)
				KitArt.mid(self, "spark", Vector2(0, -180) + Vector2(sin(i * 2.0 + _t) * 50.0, -f * 90.0), 17.0, Color(1, 1, 1, 1.0 - f))
