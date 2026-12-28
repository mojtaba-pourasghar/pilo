class_name Follow
extends RefCounted
## Step 132 (Q180 row 2): how an animal companion walks with the hero. The hero leaves a trail of crumbs (where he was, tick by tick:
## on the ground, in the air, swimming, climbing); the animal goes over the same trail a natural distance behind him, so it jumps the
## jump he jumped, climbs the vine he climbed and swims where he swam. It stops only on firm ground. For a job it is sent off (go), and
## comes back by itself (release). It is put somewhere at once only while it is out of the picture (Q172 row 1).

const RUN := 3.7                 ## px a tick of a planned run (about 440 px/s)
const JUMP_AWAY := 250.0         ## the hero moved farther than this in one tick: he was carried (a save point, a fall)
const FAST := 1.75               ## how much quicker than the hero it may go to catch up

var level: Node
var hero: HeroBody
var lag := 115.0                 ## px of trail between them
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var mode := "ground"             ## ground | air | swim | climb
var face := 1.0
var phase := "follow"            ## follow | out | there | back
var warps := 0                   ## times it was put somewhere (all of them out of the picture; tests)
var seen_warps := 0              ## ... and in the picture (must stay 0)
var _trail: Array = []           ## crumbs still to walk: {"p", "on", "q", "m", "l"}
var _gap := 0.0
var _i := 0.0                    ## progress inside the first crumb
var _rate := 0.0
var _last := {}                  ## the hero's last crumb
var _hero_was := Vector2.INF
var _keep: Array = []            ## what the hero walked while it was away on a job
var _off := Vector2.ZERO         ## a small jump of the trail is glided over
var _aside := false:
	set(v):
		_aside = v
		_aside_at = hero.global_position
var _aside_at := Vector2.ZERO
var _near_t := 0.0
var _floor_t := 0.0
var _air_from := {}              ## where the hero left the ground


func _init(l: Node, h: HeroBody, how_far := 115.0) -> void:
	level = l
	hero = h
	lag = how_far


func start_at(at: Vector2) -> void:
	pos = at
	_trail.clear()
	_keep.clear()
	_gap = 0.0
	_i = 0.0
	_off = Vector2.ZERO
	_last = {}
	_hero_was = hero.global_position
	phase = "follow"
	mode = "ground"


## beside the hero, on ground he could walk to (else where he stands)
func beside(d := -1.0) -> Vector2:
	var h := hero.global_position
	for s in [-hero.facing if d < 0.0 else hero.facing, hero.facing if d < 0.0 else -hero.facing]:
		for r in [minf(lag, 100.0), 70.0, 45.0]:
			var y := _floor(h.x + s * r, h.y - 60.0)
			if absf(y - h.y) < 30.0 and _open(h.x, h.x + s * r, h.y):
				return Vector2(h.x + s * r, y)
	return h


# ------------------------------------------------------------------------------------------------ the crumbs
func _p(c: Dictionary) -> Vector2:
	if c.on != null and is_instance_valid(c.on):
		return (c.on as Node2D).to_global(c.q)
	return c.p


func _hero_mode() -> String:
	if hero.vine != null or hero.climbing:
		return "climb"
	if hero.swimming:
		return "swim"
	return "ground" if hero.is_on_floor() else "air"


## a moving thing under his feet (a raft, a lift): his place is kept on it
func _carrier() -> Node2D:
	if not hero.is_on_floor():
		return null
	for i in hero.get_slide_collision_count():
		var k := hero.get_slide_collision(i)
		if k != null and k.get_normal().y < -0.5 and k.get_collider() is PhysicsBody2D:
			return k.get_collider()
	return null


func _record() -> void:
	var h := hero.global_position
	if _hero_was != Vector2.INF and h.distance_to(_hero_was) > JUMP_AWAY:
		_hero_was = h
		_last = {}
		_carried()
		return
	_hero_was = h
	var on := _carrier()
	var c := {"p": h, "on": on, "q": on.to_local(h) if on != null else Vector2.ZERO, "m": _hero_mode(), "l": 0.0}
	if _last.is_empty():
		_last = c
		return
	var step: Vector2 = (c.q - _last.q) if on != null and on == _last.on else h - (_last.p as Vector2)
	c.l = step.length()
	if c.l < 1.2 and c.m == _last.m:
		return
	if c.m == "air" and _last.m != "air":
		_air_from = _last
	_last = c
	var into := _trail if phase == "follow" else _keep
	into.append(c)
	if phase == "follow":
		_gap += c.l
	if c.m == "ground" and not _air_from.is_empty():        # he came down again
		if h.distance_to(_air_from.p) < 70.0 and absf(h.y - (_air_from.p as Vector2).y) < 20.0:
			_forget_hop(into)
		_air_from = {}


## a jump on the spot is his alone: it does not hop after him
func _forget_hop(into: Array) -> void:
	var i := into.size() - 2
	while i >= 0 and into[i].m == "air":
		i -= 1
	if i < 0 or into.size() < 3:
		return
	while into.size() > i + 2:
		if phase == "follow":
			_gap -= float(into[i + 1].l)
		into.remove_at(i + 1)
	var c: Dictionary = into.back()
	var was := float(c.l)
	c.l = (c.p as Vector2).distance_to(_p(into[i]))
	if phase == "follow":
		_gap += c.l - was


func _floor(x: float, from_y: float) -> float:
	return level.floor_below(x, from_y)


## no shut way between two places
func _open(a: float, b: float, y: float) -> bool:
	for g in level.get_tree().get_nodes_in_group("v6_gate"):
		var gx := (g as Node2D).global_position.x
		if not bool(g.get("open")) and gx > minf(a, b) - 30.0 and gx < maxf(a, b) + 30.0 and absf((g as Node2D).global_position.y - y) < 260.0:
			return false
	return true


func _wet(at: Vector2) -> bool:
	for w in level.get_tree().get_nodes_in_group("l1_water"):
		if at.x > float(w.left) and at.x < float(w.right) and at.y > float(w.d.y) + 4.0:
			return true
	return false


## the way from a to b as crumbs: over level ground at a run; one leap over what is not level; through water it swims
func plan(a: Vector2, b: Vector2) -> Array:
	var out: Array = []
	var at := a
	if _wet(a) or _wet(b):
		var n0 := maxi(1, int(a.distance_to(b) / 2.4))
		for i in range(1, n0 + 1):
			var q := a.lerp(b, float(i) / n0)
			out.append({"p": q, "on": null, "q": Vector2.ZERO, "m": "swim" if _wet(q) else "air", "l": a.distance_to(b) / n0})
		return out
	var dir := signf(b.x - a.x)
	while absf(b.x - at.x) > RUN:
		var nx := at.x + dir * RUN
		var y := _floor(nx, at.y - 50.0)
		if absf(y - at.y) > 14.0:
			break
		var q := Vector2(nx, y)
		out.append({"p": q, "on": null, "q": Vector2.ZERO, "m": "ground", "l": q.distance_to(at)})
		at = q
	var d := at.distance_to(b)
	if d > RUN * 1.5:
		var up := maxf(0.0, at.y - b.y)
		var n := int(clampf(sqrt(d) * 0.026 + up * 0.0005, 0.38, 1.1) * Engine.physics_ticks_per_second)
		var high := 46.0 + d * 0.13
		var was := at
		for i in range(1, n + 1):
			var u := float(i) / n
			var q := at.lerp(b, u) - Vector2(0.0, 4.0 * high * u * (1.0 - u))
			out.append({"p": q, "on": null, "q": Vector2.ZERO, "m": "air" if i < n else "ground", "l": q.distance_to(was)})
			was = q
	return out


func _take(list: Array) -> void:
	_trail = list
	_i = 0.0
	_gap = 0.0
	for c in _trail:
		_gap += float(c.l)


func in_view(p: Vector2, grow := 70.0) -> bool:
	var s: Vector2 = level.get_viewport().get_canvas_transform() * p
	return level.get_viewport().get_visible_rect().grow(grow).has_point(s)


## the hero was carried off: out of the picture it is simply there again; in the picture it runs or leaps to him
func _carried() -> void:
	_keep.clear()
	if phase in ["out", "there"]:
		return
	phase = "follow"
	_wait_view = 3


var _wait_view := 0


func _settle_after_carry() -> void:
	if in_view(pos) and pos.distance_to(hero.global_position) < 1500.0:
		_take(plan(pos, beside()))
		_aside = true
	else:
		_warp(beside())


func _warp(to: Vector2) -> void:
	warps += 1
	if in_view(pos, 0.0) and pos.distance_to(to) > 60.0:
		seen_warps += 1
	pos = to
	_off = Vector2.ZERO
	_take([])
	_riding = false
	_aside = true
	mode = "ground"


# ------------------------------------------------------------------------------------------------ jobs
func go(to: Vector2) -> void:
	_keep.clear()
	phase = "out"
	_aside = false
	_take(plan(pos, to))


func release() -> void:
	if phase == "follow":
		return
	phase = "follow"
	var goal: Vector2 = _p(_keep[0]) if not _keep.is_empty() else beside()
	if not _keep.is_empty() and _keep.size() > 900 and not in_view(pos):      # (he is long gone: it joins him out of the picture)
		_warp(beside())
		_keep.clear()
		return
	var list := plan(pos, goal)
	list.append_array(_keep)
	_aside = _keep.is_empty()
	_keep = []
	_take(list)


func arrived() -> bool:
	return phase == "there"


# ------------------------------------------------------------------------------------------------ every tick
func step(delta: float) -> void:
	var before := pos
	if _wait_view > 0:
		_wait_view -= 1
		_hero_was = hero.global_position
		if _wait_view == 0:
			_settle_after_carry()
		return
	_record()
	var want := lag if phase == "follow" and not _aside else 0.0
	if _aside and phase == "follow" and _trail.is_empty():
		var moved := hero.global_position.distance_to(pos)
		if moved > lag + 25.0 or absf(hero.global_position.y - pos.y) > 60.0:       # he goes on: after him again
			_aside = false
	if _aside and not _trail.is_empty() and phase == "follow" and hero.global_position.distance_to(_aside_at) > lag + 60.0:
		_aside = false
		want = lag
	var over := _gap - want
	var in_air := not _trail.is_empty() and mode == "air"
	var target := clampf(over / 45.0, 0.0, FAST)
	if phase in ["out"] or (_aside and not _trail.is_empty()):
		target = 1.15 if _gap > 90.0 else clampf(_gap / 90.0, 0.35, 1.15)
	if in_air:
		target = maxf(target, 1.0)
	elif not _trail.is_empty() and target > 0.0 and _trail[0].m == "air" and phase == "follow" and not _aside and not _may_jump():
		target = 0.0
	elif target < 0.06:
		target = 0.0
	_floor_t += delta
	if mode == "ground" and target == 0.0 and _floor_t > 0.2 and phase == "follow":          # the ground went from under it: on
		_floor_t = 0.0
		if absf(_floor(pos.x, pos.y - 40.0) - pos.y) > 34.0 and not _moving():
			if not _trail.is_empty():
				target = 1.0
			elif hero.is_on_floor():
				_take(plan(pos, beside()))
				_aside = true
	_rate = target if in_air or mode == "air" else move_toward(_rate, target, delta * 9.0)
	_advance(_rate * delta * Engine.physics_ticks_per_second)
	if _trail.is_empty():
		if phase == "out":
			phase = "there"
		if mode == "air":
			mode = "ground"
		_beside_him(delta)
	if _riding and _ride_on != null and is_instance_valid(_ride_on):
		var there := _ride_on.to_global(_ride_q) + _off
		_ride_t = 0.4 if there.distance_to(pos) > 0.05 and _rate == 0.0 else maxf(0.0, _ride_t - delta)
		pos = there
	_off *= exp(-10.0 * delta)
	var v := (pos - before) / maxf(delta, 0.0001)
	vel = v if v.length() < 2600.0 else vel
	if absf(vel.x) > 25.0:
		face = signf(vel.x)
	elif phase == "follow" and absf(hero.global_position.x - pos.x) > 30.0 and _rate == 0.0:
		face = signf(hero.global_position.x - pos.x)
	if phase == "follow" and pos.distance_to(hero.global_position) > 1300.0 and not in_view(pos):       # far behind and out of the picture
		_warp(beside())


var _riding := false
var _ride_t := 0.0
var _ride_on: Node2D
var _ride_q := Vector2.ZERO


## it stands on something that is moving now
func _moving() -> bool:
	return _riding and _ride_t > 0.0


## before a jump: where he comes down has to be known, or he is well on his way
func _may_jump() -> bool:
	for c in _trail:
		if c.m != "air":
			return true
	return absf(hero.global_position.x - pos.x) > 170.0 or absf(hero.global_position.y - pos.y) > 330.0


func _advance(n: float) -> void:
	_i += n
	while _i >= 1.0 and not _trail.is_empty():
		_i -= 1.0
		var c: Dictionary = _trail.pop_front()
		_gap = maxf(0.0, _gap - float(c.l))
		var to := _p(c)
		_riding = c.on != null
		_ride_on = c.on
		_ride_q = c.q
		var from := pos - _off
		if from.distance_to(to) > 26.0 + float(c.l):
			if not c.has("j") and c.on == null and from.distance_to(to) < 1500.0:      # the trail goes on elsewhere: it walks (or leaps) over there
				c["j"] = true
				_trail.push_front(c)
				var way := plan(from, to)
				way.reverse()
				for w in way:
					w["j"] = true
					_trail.push_front(w)
					_gap += float(w.l)
				_riding = false
				continue
			_off = pos - to
		pos = to + _off
		mode = c.m
	if _trail.is_empty():
		_i = 0.0
		_gap = 0.0


## he stands where it stands: it takes a step aside
func _beside_him(delta: float) -> void:
	if phase != "follow" or not hero.is_on_floor() or mode != "ground" or absf(hero.velocity.x) > 40.0 \
			or absf(pos.x - hero.global_position.x) > 46.0 or absf(pos.y - hero.global_position.y) > 40.0 or _moving():
		_near_t = 0.0
		return
	_near_t += delta
	if _near_t < 0.35:
		return
	_near_t = 0.0
	var to := beside()
	if to.distance_to(hero.global_position) > 30.0:
		_take(plan(pos, to))
		_aside = true
