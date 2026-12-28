extends SceneTree
## TASK_34 row 2 / rule 17: NOTHING HANGS IN THE AIR WITHOUT A VISIBLE SUPPORT.
## Every painted piece (sprite or rope line) of every prop is a node of a graph. A piece is GROUNDED when its lowest painted pixel (the
## transparent rows at its foot cut off) rests within GAP px on the ground, a solid body (stone, log, branch platform) or the water surface.
## Two pieces are joined when their painted rects touch (a rope tied to a branch, a branch on a trunk, a vine growing from a branch).
## A piece with no chain of touching pieces down to a grounded one FLOATS. Moving creatures, light/smoke/weather effects, the water itself
## and the HUD are not checked.
##   LEVEL=ch01_l1_a godot --headless -s res://tests/floating_check.gd       (VERBOSE=1: every piece and what holds it)
const GAP := 40.0
const TOUCH := 6.0
const SKIP_TYPES := ["l1_guard", "l1_chaser", "l1_fish", "l1_water", "l1_smoke", "l1_light", "l1_trail", "l1_night", "l1_algae",
	"l1_lshroom", "pickup", "l1_gate", "l1_sign", "l1_ckey", "v6_crow"]      # (v6_crow: the smoke crow hovers on beating wings)


func _init() -> void:
	OS.set_environment("DEEDS_PATH", OS.get_user_data_dir() + "/pilo_float_deeds.json")
	Flow.level = OS.get_environment("LEVEL") if OS.get_environment("LEVEL") != "" else "ch01_l1_a"
	var lv: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(lv)
	_run.call_deferred(lv)


## the painted rect of a sprite in world space, the empty rows at its foot cut off
func _rect(s: Sprite2D) -> Rect2:
	var r := s.get_rect()
	if not s.flip_v:
		r.size.y -= float(Props.bottom_pad(s.texture))
	var xf := s.global_transform
	var pts := [xf * r.position, xf * Vector2(r.end.x, r.position.y), xf * r.end, xf * Vector2(r.position.x, r.end.y)]
	var u := Rect2(pts[0], Vector2.ZERO)
	for q in pts:
		u = u.expand(q)
	return u


func _pieces(p: Node) -> Array:
	var out: Array = []
	for s in p.find_children("*", "Sprite2D", true, false):
		var sp := s as Sprite2D
		if sp.texture == null or not sp.is_visible_in_tree() or sp.material is CanvasItemMaterial or sp.modulate.a < 0.2:
			continue
		if sp.texture.get_width() < 24 or sp.get_rect().size.x * absf(sp.global_scale.x) < 14.0:      # glints, dots, sparks
			continue
		out.append([_rect(sp), sp.texture.resource_path.get_file().get_basename()])
	# TASK_41 row 1: the water curtain of a fall (a TextureRect, drawn even when its alpha rests at 0): its foot must reach the ground/pool and
	# its top must hang from the lip of a cliff, so the water neither starts nor ends in the air
	for tr in p.find_children("*", "TextureRect", true, false):
		var r := tr as TextureRect
		if r.texture == null or not (p.get("d") is Dictionary) or String(p.get("d").get("type", "")) != "l1_fall":
			continue
		out.append([Rect2(r.global_position, r.size * r.get_global_transform().get_scale()), "fall_curtain"])
	for l in p.find_children("*", "Line2D", true, false):
		var ln := l as Line2D
		if ln.points.size() < 2 or not ln.is_visible_in_tree() or ln.width < 3.0 or ln.material is CanvasItemMaterial \
				or (ln.get_parent() is CanvasItem and (ln.get_parent() as CanvasItem).material is CanvasItemMaterial):      # (a beam of light)
			continue
		var u := Rect2(ln.global_transform * ln.points[0], Vector2.ZERO)
		for q in ln.points:
			u = u.expand(ln.global_transform * q)
		out.append([u.grow(ln.width * 0.5), "line"])
	return out


const NOT_HOLDING := ["line", "vine", "leaf", "leaves", "moss", "bush", "reeds", "lily", "fern", "flower", "grass", "rock_c", "rock_s", "algae",
	"berry_bush", "smoke", "glow", "mush"]
const TRUNKS := ["tree", "trunk", "stump", "stub", "cliff", "house", "pole", "post", "log", "pillar", "arch", "ruin"]


## how piece `a` (already held) holds piece `b`: "on" (b rests on a), "from" (b hangs from a), "in" (b is set into a trunk/cliff), else ""
func _holds(a: Array, b: Array) -> String:
	var ra: Rect2 = a[2]
	var rb: Rect2 = b[2]
	if not ra.grow(TOUCH).intersects(rb):
		return ""
	var na := String(a[3])
	var nb := String(b[3])
	var plant := false
	for k in NOT_HOLDING:
		if na.contains(k):
			plant = true
	# b hangs from a: its top is inside a, the rest of it below a (a rope from a branch, a vine from a branch, a cage on a root)
	if rb.position.y >= ra.position.y - TOUCH and rb.position.y <= ra.end.y + TOUCH and rb.end.y > ra.position.y + ra.size.y * 0.5:
		if not na.contains("leaves") and not na.contains("smoke") and not na.contains("glow"):
			return "from"
	if nb == "line" and not (rb.position.y >= ra.position.y - TOUCH and rb.position.y <= ra.end.y + TOUCH):
		return ""                                      # a rope is held only at its top
	if na == "line" and ra.intersects(rb) and rb.get_center().y > ra.position.y + ra.size.y * 0.15:            # tied to a rope (a lift plank, a weight)
		return "tied"
	if plant:
		return ""
	if ra.encloses(rb):                               # inside a cage, a house, a tree's picture
		return "in"
	# b rests on a: b's foot lies on a's upper part and b stands above a's top
	if rb.end.y >= ra.position.y - TOUCH and rb.end.y <= ra.position.y + ra.size.y * 0.6 and rb.position.y < ra.position.y:
		return "on"
	for k in TRUNKS:
		if na.contains(k) and rb.position.y >= ra.position.y - TOUCH and rb.end.y <= ra.end.y + TOUCH:
			return "in"
	return ""


func _run(lv: Node) -> void:
	await create_timer(1.5, true, false, true).timeout
	var space := (lv as Node2D).get_world_2d().direct_space_state
	var verbose := OS.get_environment("VERBOSE") != ""
	var waters: Array = []
	var nodes: Array = []                    # [prop, d, rect, art name]
	for p in lv.get_children():
		var d: Variant = p.get("d")
		if not d is Dictionary or not (d as Dictionary).has("type"):
			continue
		var t := String(d.type)
		if t == "l1_water":
			waters.append(d)
		if t in SKIP_TYPES:
			continue
		for pc in _pieces(p):
			nodes.append([p, d, pc[0], pc[1]])
	var hero_rid: RID = (lv.hero as CollisionObject2D).get_rid()
	var ok: Array = []
	var why: Array = []
	for e in nodes:
		var p: Node = e[0]
		var u: Rect2 = e[2]
		var foot := u.end.y
		var best := INF
		var hitby := ""
		var ex: Array = [hero_rid]
		for c in p.find_children("*", "CollisionObject2D", true, false):     # not on its own body
			ex.append((c as CollisionObject2D).get_rid())
		for fx in [0.2, 0.5, 0.8]:
			var x: float = u.position.x + u.size.x * float(fx)
			var q := PhysicsRayQueryParameters2D.create(Vector2(x, foot - 30.0), Vector2(x, foot + 3000.0), 0xFFFFFFFF, ex)
			q.collide_with_areas = false
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and absf(float(hit.position.y) - foot) < best:
				best = absf(float(hit.position.y) - foot)
				hitby = str(hit.collider.get_parent().get("d").get("type")) if hit.collider.get_parent().get("d") is Dictionary else str(hit.collider.name)
			var g: float = lv.floor_below(x, foot - 150.0)       # a foot sunk a little into a slope stands on it
			if g < INF:
				best = minf(best, absf(g - foot))
			for w in waters:
				if float(w.x0) <= x and x <= float(w.x1):
					best = minf(best, absf(float(w.y) - foot))
		ok.append(best <= GAP)
		why.append(("ground " + hitby) if best <= GAP else "")
	# spread the support through touching pieces, the way things really hold: a piece RESTS ON one under it, HANGS FROM one above it, or
	# grows out of a trunk/cliff/house it is set into. A plant, vine, leaf or rope never holds anything up from below (rule 17).
	var changed := true
	while changed:
		changed = false
		for i in nodes.size():
			if ok[i]:
				continue
			for j in nodes.size():
				if ok[j] and j != i:
					var how := _holds(nodes[j], nodes[i])
					if how != "":
						ok[i] = true
						why[i] = "%s %s %s" % [how, String(nodes[j][1].type), nodes[j][3]]
						changed = true
						break
	var bad := 0
	var seen := {}
	for i in nodes.size():
		var d: Dictionary = nodes[i][1]
		var u: Rect2 = nodes[i][2]
		if verbose:
			print("  %s %s piece=%s rect=(%d,%d %dx%d) <- %s" % ["ok  " if ok[i] else "FLOAT", String(d.type), nodes[i][3], u.position.x, u.position.y, u.size.x, u.size.y, why[i]])
		if not ok[i]:
			bad += 1
			var key := "%s@%d" % [String(d.type), int(float(d.get("x", 0)))]
			if not seen.has(key):
				seen[key] = true
				print("  FLOATING: %s art=%s at (%d, %d) piece=%s foot=%d" % [String(d.type), String(d.get("art", d.get("kind", ""))), float(d.get("x", 0)), float(d.get("y", 0)), nodes[i][3], u.end.y])
	# the TOP of every water curtain must lie inside a (grounded) cliff piece whose top is above it: the water pours from a lip
	for i in nodes.size():
		if String(nodes[i][3]) != "fall_curtain":
			continue
		var cu: Rect2 = nodes[i][2]
		var held := false
		for j in nodes.size():
			if j != i and String(nodes[j][3]).begins_with("cliff") and ok[j]:
				var cr: Rect2 = nodes[j][2]
				if cr.has_point(Vector2(cu.get_center().x, cu.position.y + 4.0)) and cr.position.y <= cu.position.y - 4.0 and cr.position.y > cu.position.y - 120.0:
					held = true
		if not held:
			bad += 1
			print("  FLOATING: water curtain at x=%d starts in the air (no cliff lip above its top, y=%d)" % [cu.get_center().x, cu.position.y])
	print("floating_check %s: %d pieces, %d floating -> %s" % [Flow.level, nodes.size(), bad, "OK" if bad == 0 else "FAIL"])
	quit(1 if bad > 0 else 0)
