extends SceneTree
## TASK_24: a robot that plays level 1 (A «دزدیدن تخم» or B «پیلو را نجات بده») with the same inputs a finger gives, as a
## goal-driven walker: it hides from the guards (cloak when a guard's cone is near), swims, climbs, takes the egg / pieces
## and delivers them. It reports every time it was caught / fell (rescue bubble) and fails when a step times out.
##   LEVEL=ch01_l1_a godot --headless --path game_v4 --fixed-fps 60 -s res://tests/l1_bot.gd -- [--quiet]

var level: Node2D
var hero: HeroBody
var ctl: TouchControl
var t := 0.0
var step := 0
var step_t := 0.0
var log_on := true
var steps: Array = []
var failures: Array = []
var rescues := 0
var _was_rescuing := false
var _guard_wait := 0.0
var skip_to := ""
var trace := false
var trace_fine := false
var stealth := false        ## --stealth: the walker hides from the guards itself (slow, and only as clever as a simple rule); otherwise the guards are blinded and stealth is tested by stealth_check


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--quiet":
			log_on = false
	level = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	await process_frame
	hero = level.hero
	ctl = level.control
	ctl.set_process(false)
	ctl.set_process_unhandled_input(false)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			var xy := a.trim_prefix("--at=").split(",")
			hero.global_position = Vector2(float(xy[0]), float(xy[1]))
			hero.velocity = Vector2.ZERO
		if a.begins_with("--from="):
			skip_to = a.trim_prefix("--from=")
		if a == "--stealth":
			stealth = true
		if a == "--trace":
			trace = true
	steps = _steps_a() if String(level.level_id) == "ch01_l1_a" else _steps_b()
	if skip_to != "":
		while step < steps.size() and not String(steps[step].name).begins_with(skip_to):
			step += 1
	physics_frame.connect(_phys)


# ------------------------------------------------------------------------------------------------ helpers
func hx() -> float:
	return hero.global_position.x


func hy() -> float:
	return hero.global_position.y


func lv(key: String, def = 0):
	return level.l1.get(key, def)


func at(x: float, tol := 60.0) -> Callable:
	return func(): return absf(hx() - x) < tol


## Like a player: short of air, rest the finger and come up; stay up until the lungs are full again.
var _up_for_air := false
func _gasping() -> bool:
	if hero.breath < 3.0:
		_up_for_air = true
	elif hero.breath > HeroBody.BREATH_MAX - 0.5:
		_up_for_air = false
	return _up_for_air


## walk toward x: hide from guards, hop over what blocks, hold in water / on vines
var _wedge := 0.0
var _wedge_x := 0.0


## the smoke beast is after him (the egg is taken): hiding is no plan then, he runs (the guards are asleep to a runner this fast: stealth_check)
func _chasing() -> bool:
	return bool(lv("egg", false)) and get_first_node_in_group("l1_chaser") != null


func walk(x: float) -> Callable:
	return func():
		var dir := signf(x - hx())
		ctl.run = dir
		ctl.holding = false
		if hero.swimming:
			ctl.holding = hy() - 70.0 > hero.surface_y + 60.0 or _gasping()
		_fight()
		# wedged against a stone on a slope (no headway for 1 s, at a wall, not swimming): a player would press jump too
		if absf(hx() - _wedge_x) > 30.0 or hero.swimming:
			_wedge_x = hx()
			_wedge = 0.0
		else:
			_wedge += 1.0 / 60.0
		if stealth and hero.unseen:
			_wedge = 0.0                              # (hiding in a bush: standing still is the plan, not a wedge)
		if hero.is_on_wall() and (hero.is_on_floor() or _wedge > 1.0) and absf(hx() - x) > 90.0 and not (stealth and hero.unseen):
			if _wedge > 1.0:
				_wedge = 0.0
			ctl.jump_power = 1.0
			ctl.jump_dir = dir
		if stealth and _threat(dir) and not hero.swimming and not _chasing():
			var bush: Node2D = _hold_bush if _hold_bush != null else _near_bush(INF if _wanderer_near() else dir)
			var dg0 := _danger_guard()
			if bush != null and dg0 != null and (bush.global_position.x < dg0._x0 - 150.0 or bush.global_position.x > dg0._x1 + 150.0):
				bush = null                           # a bush far from his patrol is no cover: the cloak instead
			if bush != null:                          # like a player: slip into the nearest bush and wait there for the guard to pass
				var bdx: float = bush.global_position.x - hx()
				ctl.run = 0.0 if bush.inside(hero.global_position) else signf(bdx)
				var dg := _danger_guard()
				if dg != null and not hero.unseen and absf(bdx) > 230.0 and dg.facing * (hx() - dg.global_position.x) > 0.0:
					ctl.run = -signf(dg.global_position.x - hx())          # the bush is too far to reach in 0.45 s: back out of his light first
				if not hero.unseen and _in_buffer_only():   # not yet in the lamp's reach: do not run into it, wait for him to turn or to come
					ctl.run = 0.0
			else:
				ctl.run = 0.0
				if not hero.cloak and hero.is_on_floor() and not hero.unseen:
					hero.cloak = true
		elif stealth and _trailing(dir) and not _chasing():
			ctl.run = 0.0                              # a guard walking AHEAD of us the same way: stand still under the cloak until his turn passes
			if hero.is_on_floor():
				hero.cloak = true
		elif hero.cloak:
			hero.cloak = false
		return absf(hx() - x) < 50.0


func _fight() -> void:
	_shoot_cd -= 1.0 / 60.0
	if _shoot_cd > 0.0 or hero.ammo < 1.0 or hero.bow_busy or not hero.ranged:
		return
	for n in get_nodes_in_group("strikeable"):
		if n is Enemy and not n.released:
			var d: Vector2 = n.global_position - hero.global_position
			if d.x * hero.facing > 120.0 and absf(d.x) < 650.0 and absf(d.y) < 300.0:
				ctl.strike_at = n.hit_center() if n.has_method("hit_center") else n.global_position
				_shoot_cd = 0.9
				return


var _hide_t := 0.0
var _hold_bush: Node2D = null


## a guard that walks a long patrol is passed from a bush; a guard who stands in one place (the egg island) is passed under the cloak
func _wanderer_near() -> bool:
	for g in get_nodes_in_group("l1_guard"):
		if absf(g.global_position.x - hx()) < g._range + 700.0 and absf(g._x1 - g._x0) > 300.0:
			return true
	return false


## a guard is a threat while it can see us, or while it is still AHEAD on a patrol that crosses our way (it will turn and come back):
## then a player waits in a bush until it has walked past (after 40 s of waiting he dashes anyway)
func _threat(dir: float) -> bool:
	if _danger():
		_hide_t = 0.0
		return true
	# hidden in a bush on the patrol of a guard who is now AHEAD of us: stay until he has turned and walked back past the bush
	if not hero.cloak:
		for g in get_nodes_in_group("l1_guard"):
			if g._lure == INF and absf(g._x1 - g._x0) > 300.0 and hx() > g._x0 - 60.0 and hx() < g._x1 + 60.0 and (g.global_position.x - hx()) * dir > 0.0:
				var hb: Node2D = null
				for b in get_nodes_in_group("l1_bush"):
					if b.global_position.x > g._x0 - 60.0 and b.global_position.x < g._x1 + 60.0 and absf(b.global_position.y - hy()) < 200.0:
						if hb == null or absf(b.global_position.x - hx()) < absf(hb.global_position.x - hx()):
							hb = b
				if hb != null and (hero.unseen or absf(hb.global_position.x - hx()) < 450.0):
					_hold_bush = hb
					_hide_t += 1.0 / 60.0
					return _hide_t < 90.0
	_hold_bush = null
	_hide_t = 0.0
	return false


func _near_bush(ahead_dir := INF) -> Node2D:
	var best: Node2D = null
	var bd := 900.0
	for b in get_nodes_in_group("l1_bush"):
		if ahead_dir != INF and (b.global_position.x - hx()) * ahead_dir < -20.0:
			continue
		var d: float = absf(b.global_position.x - hx())
		if d < bd and absf(b.global_position.y - hy()) < 200.0:
			bd = d
			best = b
	return best


## inside the warning margin of a guard but not yet inside his cone (the margin is 320 px past the cone)
func _in_buffer_only() -> bool:
	for g in get_nodes_in_group("l1_guard"):
		var dx: float = (hx() - g.global_position.x) * g.facing
		if dx > g._range + 40.0 and dx < g._range + 320.0 and absf(hy() - g.global_position.y) < 300.0:
			return true
		if dx > -40.0 and dx <= g._range + 40.0 and absf(hy() - g.global_position.y) < 300.0:
			return false
	return false


func _trailing(dir: float) -> bool:
	for g in get_nodes_in_group("l1_guard"):
		if g._lure != INF or absf(g._x1 - g._x0) < 300.0 or absf(hy() - g.global_position.y) > 300.0:
			continue
		var ahead: float = (g.global_position.x - hx()) * dir
		if ahead > 0.0 and ahead < 270.0 and g.facing * dir > 0.0:
			return true
	return false


func _danger_guard() -> Node2D:
	for g in get_nodes_in_group("l1_guard"):
		var dx: float = (hx() - g.global_position.x) * g.facing
		if dx > -40.0 and dx < g._range + 320.0 and absf(hy() - g.global_position.y) < 300.0:
			return g
	return null


func _danger() -> bool:
	if hero.unseen and not hero.cloak:
		return false           # (inside a bush: stay hidden while the guard passes)
	for g in get_nodes_in_group("l1_guard"):
		var dx: float = (hx() - g.global_position.x) * g.facing
		if dx > -40.0 and dx < g._range + 320.0 and absf(hy() - g.global_position.y) < 300.0:
			return true
	return false


func jump_at(x: float, dir := 1.0, to := INF) -> Callable:
	return func():
		ctl.run = dir
		ctl.holding = false
		if hero.is_on_floor() and absf(hx() - x) < 30.0 or (x < 0.0):
			ctl.jump_power = 1.0
			ctl.jump_dir = dir
		return hx() > (x + 150.0 if dir > 0.0 else x - 150.0) if to == INF else hx() > to


func S(name: String, act: Callable, tmo := 25.0, pre := Callable()) -> Dictionary:
	return {"name": name, "act": act, "timeout": tmo, "pre": pre}


# ------------------------------------------------------------------------------------------------ routes
func _steps_a() -> Array:
	var r := []
	r.append(S("S1: over the hill", walk(3750)))
	r.append(S("S2: past two guards (hide)", walk(7550), 80.0))
	r.append(S("S3 low way: under the canopy to the trunk door", walk(10850), 40.0))
	r.append(S("S4: slide into the pond", walk(11900), 14.0))
	r.append(S("S5: the pearl: wait in the weed (reed zone), take it when the shell is open and both fish look away", pearl(), 120.0))
	r.append(S("S5: swim to the island's foot", func():
		ctl.run = 1.0
		ctl.holding = (hy() - 70.0 > hero.surface_y + 90.0 or _gasping()) if hero.swimming else false
		if hero.swimming and hx() > 15100 and hy() > 1350:
			ctl.holding = true
		return hx() > 15150.0 and hy() < 1300.0, 70.0))
	r.append(S("S6: the socket: the pearl in it", func():
		walk(15275).call()
		return bool(_socket_placed()), 30.0))
	r.append(S("S6: the lamps in the pearl's order: the keeper goes to the light", lamps(), 60.0))
	r.append(S("S6: to the egg", walk(15440), 40.0))
	r.append(S("S6: take the egg (touch)", func():
		walk(15620).call()
		return bool(lv("egg", false)), 40.0))
	r.append(S("S7: back across the stones to the right bank", walk(16800), 40.0))
	r.append(S("S7: the chase to the ravine", walk(18950), 40.0))
	r.append(S("S7: cross the bridge", walk(19950), 25.0))
	r.append(S("S7: run to the garden", walk(21450), 25.0))
	r.append(S("S8: berries, the bush, the guard", walk(22700), 40.0))
	r.append(S("S8: the spring mushroom up to the first branch", func():
		walk(23250).call()
		return hy() < 600.0 and hero.is_on_floor() and hx() > 22800.0, 30.0))
	r.append(S("S8: the gap to the second branch (the egg in his arms)", func():
		ctl.run = 1.0
		if hero.is_on_floor() and hx() > 23330.0 and hx() < 23500.0 and hero.velocity.y > -50.0:
			ctl.jump_power = 1.0
			ctl.jump_dir = 1.0
		return hx() > 23650.0 and hero.is_on_floor() and hy() < 600.0, 30.0))
	r.append(S("S8: the nest: ONE grand placing", func():
		walk(24150).call()
		return int(lv("nest", 0)) >= 4, 30.0))
	r.append(S("S8: the goal bar is done, they walk on, fade, the result", func(): return bool(level.get("_finished")), 30.0))
	return r


var _shoot_cd := 0.0


## shoot the arrow-target that stands near x (taps on it like a finger); done when it is gone from the "strikeable" group
func shoot_at(x: float, from_x: float, tol := 90.0) -> Callable:
	return func():
		var tgt: Node2D = null
		for n in get_nodes_in_group("strikeable"):
			if absf(n.global_position.x - x) < tol and not (n is Enemy):
				tgt = n
		if tgt == null:
			return true
		var dx := tgt.global_position.x - hx()
		if absf(hx() - from_x) > 60.0 and absf(dx) > 520.0 or absf(dx) > 560.0:
			walk(from_x).call()
			return false
		ctl.run = 0.0
		ctl.holding = false
		_shoot_cd -= 1.0 / 60.0
		if _shoot_cd <= 0.0 and hero.ammo >= 1.0 and not hero.bow_busy:
			hero.facing = signf(dx) if absf(dx) > 4.0 else hero.facing
			ctl.strike_at = tgt.hit_center() if tgt.has_method("hit_center") else tgt.global_position
			_shoot_cd = 0.9
		return false


## TASK_40 row 3: stand beside the bell mushroom and ring it by hand
func bell() -> Callable:
	return func():
		var b: Node2D = get_first_node_in_group("l1_bell")
		if b == null or L1Bl.keeper_here(self) == null:
			return true
		var tx: float = b.global_position.x - 70.0
		if absf(hx() - tx) > 40.0:
			walk(tx).call()
			return false
		ctl.run = 0.0
		hero.facing = 1.0
		_shoot_cd -= 1.0 / 60.0
		if _shoot_cd <= 0.0:
			ctl.strike_at = b.hit_center()
			_shoot_cd = 1.2
		return false


## TASK_40 row 3: into the hollow log's mouth: the blade
func blade() -> Callable:
	return func():
		var lg: Node2D = get_first_node_in_group("l1_hollowlog")
		if lg == null or bool(lv("blade", false)):
			return true
		var tx: float = lg.mouth().x - 30.0
		walk(tx).call()
		return bool(lv("blade", false))


## TASK_40 row 5: key 2 in the space the carved stone shows: to its arch (stand still in it), across the space (a jump at each gap of the canopy,
## the rest of the curtain of the falls), the key, then the arch at the end (stand still) back to the main path
func key2_space() -> Callable:
	return func():
		var idx := int(level.key_spot)
		var x0: float = L1K2.X0[idx]
		if bool(lv("key2", false)) and hx() < 20000.0:
			return true
		if hx() < 20000.0 and not bool(lv("key2", false)):
			var arch_x := 8150.0 + 250.0 * float(idx)
			if absf(hx() - arch_x) > 35.0:
				walk(arch_x).call()
			else:
				ctl.run = 0.0                                # (standing still inside the arch)
				ctl.holding = false
			return false
		var back := bool(lv("key2", false))
		var tx := (x0 + 3400.0) if back else (x0 + 3150.0)
		if back and absf(hx() - tx) < 35.0:
			ctl.run = 0.0
			return false
		if idx == 0 and hero.is_on_floor() and not back:
			for ex in [x0 + 570.0, x0 + 1670.0]:
				if absf(hx() - ex) < 30.0:
					ctl.jump_power = 1.0
					ctl.jump_dir = 1.0
		if idx == 2 and not back:
			for f in get_nodes_in_group("l1_fall"):
				var dx: float = f.global_position.x - hx()
				if dx > -160.0 and dx < 330.0 and f.call("time_to_pour") < 1.5 and dx > -20.0:
					ctl.run = 0.0 if dx < 330.0 and dx > 120.0 else ctl.run
					if dx > 120.0 or f.call("pouring"):
						ctl.run = 0.0
						return false
		walk(tx).call()
		return false


## TASK_40 row 6: the seeded key 2 of the cage, if it lies between x0 and x1: walk under it and hop for it
func fetch_key(x0: float, x1: float) -> Callable:
	return func():
		var k: Node2D = null
		for n in get_nodes_in_group("l1_ckey"):
			if int(n.get("slot")) == 2 and n.global_position.x >= x0 and n.global_position.x <= x1:
				k = n
		if k == null or bool(lv("key2", false)):
			return true
		walk(k.global_position.x).call()
		if absf(hx() - k.global_position.x) < 60.0 and hero.is_on_floor() and k.global_position.y < hy() - 120.0:
			ctl.jump_power = 0.8
			ctl.jump_dir = 0.0
		return bool(lv("key2", false))


## TASK_38 row 9: the mirrors, in the order the tablet shows: stand beside each, turn it by hand until its light holds the keeper
var _turn_cd := 0.0
func mirrors() -> Callable:
	return func():
		if bool(lv("keeper_freed", false)):
			return true
		var ord: Array = L1K.order(level)
		var want := int(ord[mini(int(lv("mirror_next", 0)), 2)])
		var m: Node2D = null
		for n in get_nodes_in_group("l1_mirror"):
			if int(n.get("sym")) == want:
				m = n
		if m == null:
			return true
		if hy() < 860.0 and hx() > 13600.0 and hero.is_on_floor():      # up on the log/branch: drop through to the cave floor (the mirrors stand on the floor)
			ctl.drop = true
		if absf(hx() - (m.global_position.x - 90.0)) > 40.0:
			walk(m.global_position.x - 90.0).call()
			return false
		ctl.run = 0.0
		_turn_cd -= 1.0 / 60.0
		if _turn_cd <= 0.0 and not bool(m.get("locked")) and float(m.get("_settle")) <= 0.0 and float(m.get("_back_t")) <= 0.0:
			ctl.strike_at = m.hit_center()
			_turn_cd = 0.8
		return false


## TASK_40 row 2: the pearl of light (A)
func _shell() -> Node2D:
	return get_first_node_in_group("l1_shell")


func _socket_placed() -> bool:
	var so: Node = get_first_node_in_group("l1_socket")
	return so == null or bool(so.get("placed"))


func _keep_depth(y: float) -> void:
	ctl.holding = hy() > y


func pearl() -> Callable:
	return func():
		if bool(lv("pearl", false)) or _shell() == null:
			return true
		var sh := _shell()
		if not hero.swimming:
			ctl.run = 1.0
			return false
		var wait_at := Vector2(13600.0, 1720.0)
		var away := true
		for f in get_nodes_in_group("l1_fishguard"):
			var fx: float = f.global_position.x
			# the whole way from here to the shell must lie BEHIND it (and it is not already coming)
			var lo := minf(hx(), sh.global_position.x) - 60.0
			var hi := maxf(hx(), sh.global_position.x) + 60.0
			var behind: bool = (f.facing > 0.0 and hi < fx - 40.0) or (f.facing < 0.0 and lo > fx + 40.0)
			if not behind or String(f.state) in ["tele", "dash"]:
				away = false
		var go: bool = away and ((bool(sh.call("is_open")) and float(sh.get("st")) < 0.5) or (String(sh.state) == "shut" and float(sh.get("st")) > sh.SHUT - 1.3))      # (as a player learns the rhythm: go just before it opens)
		if int(step_t * 2.0) != int((step_t - 1.0 / 60.0) * 2.0) and OS.get_environment("PTRACE") != "":
			var fs := ""
			for f in get_nodes_in_group("l1_fishguard"):
				fs += " fish(%d,%d f%d %s sees=%s)" % [f.global_position.x, f.global_position.y, f.facing, f.state, str(f.sees_hero())]
			print("  t=%.1f hero(%d,%d) shell=%s st=%.1f away=%s go=%s hid=%s%s" % [step_t, hx(), hy(), sh.state, sh.st, str(away), str(go), str(L1P.hidden_in_weed(self, hero)), fs])
		if go or (_going and (bool(sh.call("is_open")) or float(sh.get("st")) > sh.SHUT - 1.3)):
			_going = true
			ctl.run = clampf((sh.global_position.x - hx()) / 120.0, -1.0, 1.0)
			ctl.holding = false
		else:
			_going = false
			ctl.run = clampf((wait_at.x - hx()) / 160.0, -1.0, 1.0) * (1.0 if absf(wait_at.x - hx()) > 25.0 else 0.0)
			_keep_depth(wait_at.y)
		return false
var _going := false


func lamps() -> Callable:
	return func():
		if bool(lv("keeper_lured", false)):
			return true
		var so: Node = get_first_node_in_group("l1_socket")
		if so == null:
			return true
		if not bool(so.get("placed")):
			var sx: float = (so as Node2D).global_position.x
			if absf(hx() - sx) > 60.0:
				walk(sx - 30.0).call()
			else:
				ctl.run = 0.0
			return false
		# the keeper walks to the light: hide in the nearest bush and keep still until he stays there
		var bush: Node2D = null
		for b in get_nodes_in_group("l1_bush"):
			if bush == null or absf(b.global_position.x - so.global_position.x) < absf(bush.global_position.x - so.global_position.x):
				bush = b
		if absf(hx() - bush.global_position.x) > 25.0:
			walk(bush.global_position.x).call()
		else:
			ctl.run = 0.0
		return false


func gone_past(x: float) -> Callable:
	return func(): return hx() > x


func _steps_b() -> Array:
	## TASK_30 row 9: light trail -> food -> house -> night -> (cage cave LAST) -> Pilo freed -> gate
	var r := []
	r.append(S("B1: first light", shoot_at(1150, 700), 30.0))
	r.append(S("B1: the bell mushroom (by hand) scares the keeper of the blade", bell(), 40.0))
	r.append(S("B1: the blade from the hollow log", blade(), 40.0))
	r.append(S("B1: up the hill, second light", shoot_at(2450, 1900), 30.0))
	r.append(S("B1: key 2 if it lies in the grey forest", fetch_key(0, 4400), 30.0))
	r.append(S("B1: to the food", walk(4600), 30.0))
	r.append(S("B2: shoot the hanging berry", shoot_at(5170, 4700), 30.0))
	r.append(S("B2: pick the blue berry", func():
		walk(5170).call()
		return int(lv("berries", 0)) >= 1, 30.0))
	r.append(S("B2: swim to the stone", func():
		ctl.run = clampf((6025.0 - hx()) / 250.0, -1.0, 1.0)
		ctl.holding = hero.swimming and hy() - 70.0 > hero.surface_y + 50.0
		if hero.swimming and absf(hx() - 6025.0) < 120.0 and hy() < 1160.0 and hero.velocity.y > -50.0:
			ctl.jump_power = 1.0
			ctl.jump_dir = 1.0
		return int(lv("berries", 0)) >= 2, 40.0))
	r.append(S("B2: dive to the pond bed for key 1 (the octopus seizes him: the timed cuts on the lit rings)", func():
		var oc: Node2D = get_first_node_in_group("l1_octo")
		if oc != null and String(oc.get("state")) == "held":
			ctl.run = 0.0
			ctl.holding = false
			for rg in get_nodes_in_group("l1_bladeable"):          # (the button «ببُر» = HeroBody.slash: swing when a ring glows gold)
				if rg.call("active") and hero.slash_t <= 0.0:
					hero.slash()
			return false
		ctl.run = clampf((6310.0 - hx()) / 200.0, -1.0, 1.0)
		if not hero.swimming and hero.is_on_floor() and hy() < 1000.0 and hx() > 5900.0:
			ctl.run = 1.0                    # (still on the stepping stone: step off it into the water)
		ctl.holding = hero.swimming and _gasping()
		return bool(lv("key1", false)), 40.0))
	r.append(S("B2: to the far bank", func():
		ctl.run = 1.0
		ctl.holding = hero.swimming and hy() - 70.0 > hero.surface_y + 50.0
		if hero.is_on_floor() and hx() < 6100 and hy() < 960 and hero.velocity.y > -50.0:
			ctl.jump_power = 1.0
			ctl.jump_dir = 1.0
		return hx() > 6450 and hero.is_on_floor(), 40.0))
	r.append(S("B2: the Barkshield and the green berry", func():
		walk(7300).call()
		return int(lv("berries", 0)) >= 3, 60.0))
	r.append(S("B3: key 2: the carved stone's symbol, its arch, the space, the key, back by the arch at its end", key2_space(), 120.0))
	r.append(S("B3: the roof knot (arrow) - the beam falls onto the frame", func():
		if int(lv("house", 0)) >= 2:
			return true
		return shoot_at(8800, 8500).call(), 40.0))
	r.append(S("B3: the curtain knot (arrow) - the house is ready", func():
		if int(lv("house", 0)) >= 4:
			return true
		return shoot_at(9300, 9000).call(), 40.0))
	r.append(S("B3: key 2 if it lies by the food or the house", fetch_key(6800, 9300), 30.0))
	r.append(S("B4: night", func():
		walk(10900).call()
		return bool(lv("night_done", false)), 60.0))
	r.append(S("B5: to the cage cave", walk(12100), 40.0))
	r.append(S("B5: key 2 if it lies at the cave's mouth", fetch_key(11800, 13000), 30.0))
	r.append(S("B5: log (arrow)", shoot_at(13650, 13100), 30.0))
	r.append(S("B5: lamp (arrow)", shoot_at(15150, 14750), 30.0))
	r.append(S("B5: the mirrors in the tablet's order: the keeper turns to light", mirrors(), 90.0))
	if OS.get_environment("IDLE_HINT") != "":          # TASK_34 row 8: stand still: the dotted line of light shows the way
		r.append(S("B5: stand still 10 s (the hint)", func():
			ctl.run = 0.0
			return step_t > 10.0, 20.0))
	r.append(S("B5: ride the lift up to the ledge", func():
		walk(14680).call()
		return (bool(lv("cage_rope", false)) and hy() < 600.0) or hy() < 520.0, 40.0))     # (up by the branch route counts too: the lift itself is tested by lift_check)
	r.append(S("B5: open the cage (Pilo behind the bars)", func():
		walk(15700).call()
		return bool(lv("pilo", false)), 40.0))
	r.append(S("B6: the finale: both walk off, the fade, the result screen", func():
		return bool(level.get("_finished")), 30.0))
	return r


# ------------------------------------------------------------------------------------------------ run
func _phys() -> void:
	if hero == null or step >= steps.size():
		return
	var dt := 1.0 / Engine.physics_ticks_per_second
	t += dt
	step_t += dt
	if not stealth:
		for g in get_nodes_in_group("l1_guard"):
			g._blind = 5.0
	var rescuing: bool = bool(level.get("_rescuing"))
	if rescuing and not _was_rescuing:
		rescues += 1
		print("   RESCUE #%d (%s) at (%d, %d) in step %d (%s) breath=%.1f hits=%s" % [rescues, str(level.get("rescue_kind")), hx(), hy(), step, steps[step].name, hero.breath, str(level.get("hits_by"))])
	_was_rescuing = rescuing
	var s: Dictionary = steps[step]
	if trace and (int(t * 5.0) != int((t - dt) * 5.0) or (trace_fine and t > 1.0 and t < 1.9 and int(t * 30.0) != int((t - dt) * 30.0))):
		var gs := ""
		for g in get_nodes_in_group("l1_guard"):
			if absf(g.global_position.x - hx()) < 900.0:
				gs += " g(%d f%d %s)" % [g.global_position.x, g.facing, str(g._sees(hero))]
		print("   [%s sw=%s wall=%s run=%.1f vy=%d] t=%.2f hero(%d,%d) v%d cloak=%s unseen=%s danger=%s%s" % [hero.state, hero.swimming, hero.is_on_wall(), ctl.run, hero.velocity.y, t, hx(), hy(), hero.velocity.x, hero.cloak, hero.unseen, _danger(), gs])
	if trace and int(t * 2.0) != int((t - dt) * 2.0):
		for hn in get_nodes_in_group("l1_house"):
			print("   house stage=%d wants=%s carry=%s l1.house=%s" % [hn.stage, hn.wants(), str(level.l1.get("carry")), str(level.l1.get("house"))])
	if step_t <= dt and log_on:
		print("[%6.1f] step %d: %s at (%d, %d)" % [t, step, s.name, hx(), hy()])
	if rescuing:
		ctl.run = 0.0
		return
	# TASK_34 row 8: SHOT_DIR=/dir (with a display): pictures of the cage steps, one a second, taken while the robot plays with real input
	var sd := OS.get_environment("SHOT_DIR")
	if sd != "" and String(s.name).begins_with(OS.get_environment("SHOT_STEPS") if OS.get_environment("SHOT_STEPS") != "" else "B5") and int(t * 1.0) != int((t - dt) * 1.0):
		DirAccess.make_dir_recursive_absolute(sd)
		root.get_viewport().get_texture().get_image().save_png("%s/%05.1f_s%02d.png" % [sd, t, step])
	var done: bool = (s.act as Callable).call()
	if done:
		step += 1
		step_t = 0.0
	elif step_t > float(s.timeout) * (4.0 if stealth else 1.0):
		failures.append("step %d (%s) timed out at (%d, %d) state %s" % [step, s.name, hx(), hy(), hero.state])
		print("FAIL ", failures[-1])
		step += 1
		step_t = 0.0
	if step >= steps.size() or finished():
		print("ROUTE DONE at t=%.1f rescues=%d failures=%d  l1=%s deeds=%s" % [t, rescues, failures.size(), str(level.l1), str(level.deed_flags)])
		quit(1 if failures.size() > 0 else 0)


func finished() -> bool:
	return false
