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
func walk(x: float) -> Callable:
	return func():
		var dir := signf(x - hx())
		ctl.run = dir
		ctl.holding = false
		if hero.swimming:
			ctl.holding = hy() - 70.0 > hero.surface_y + 60.0 or _gasping()
		_fight()
		if hero.is_on_floor() and hero.is_on_wall() and absf(hx() - x) > 90.0:
			ctl.jump_power = 1.0
			ctl.jump_dir = dir
		if stealth and _danger() and not hero.swimming:
			ctl.run = 0.0
			if not hero.cloak and hero.is_on_floor() and not hero.unseen:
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
	r.append(S("S5: swim to the island's foot", func():
		ctl.run = 1.0
		ctl.holding = (hy() - 70.0 > hero.surface_y + 90.0 or _gasping()) if hero.swimming else false
		if hero.swimming and hx() > 15100 and hy() > 1350:
			ctl.holding = true
		return hx() > 15150.0 and hy() < 1300.0, 70.0))
	r.append(S("S6: to the egg", walk(15440), 40.0))
	r.append(S("S6: take the egg (touch)", func():
		walk(15620).call()
		return bool(lv("egg", false)), 40.0))
	r.append(S("S7: back across the stones to the right bank", walk(16800), 40.0))
	r.append(S("S7: the chase to the ravine", walk(18950), 40.0))
	r.append(S("S7: cross the bridge", walk(19950), 25.0))
	r.append(S("S7: run to the garden", walk(21450), 25.0))
	r.append(S("S8: sticks", func():
		walk(21900).call()
		return String(lv("carry", "")) == "sticks", 20.0))
	r.append(S("S8: sticks to the nest", func():
		walk(23700).call()
		return int(lv("nest", 0)) >= 1, 20.0))
	r.append(S("S8: moss", func():
		walk(22450).call()
		return String(lv("carry", "")) == "moss", 20.0))
	r.append(S("S8: moss to the nest, then the egg is placed", func():
		walk(23700).call()
		return int(lv("nest", 0)) >= 2, 20.0))
	r.append(S("S8: the egg is placed", func():
		ctl.run = 0.0
		return int(lv("nest", 0)) >= 3, 8.0))
	r.append(S("S8: leaves", func():
		walk(23050).call()
		return String(lv("carry", "")) == "leaves", 20.0))
	r.append(S("S8: leaves to the nest (deed)", func():
		walk(23700).call()
		return int(lv("nest", 0)) >= 4, 20.0))
	r.append(S("S8: gate", walk(24330), 20.0))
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


func gone_past(x: float) -> Callable:
	return func(): return hx() > x


func _steps_b() -> Array:
	var r := []
	r.append(S("B1: first light", shoot_at(1150, 700), 30.0))
	r.append(S("B1: up the hill, second light", shoot_at(2450, 1900), 30.0))
	r.append(S("B1: third light (Murkling on the way)", shoot_at(3900, 3500), 40.0))
	r.append(S("B1: to the cave", walk(4600), 30.0))
	r.append(S("B2: log (arrow)", shoot_at(6150, 5600), 30.0))
	r.append(S("B2: rope (arrow)", shoot_at(7050, 6600), 30.0))
	r.append(S("B2: lamp (arrow)", shoot_at(7650, 7250), 30.0))
	r.append(S("B2: to the spring", walk(5880), 30.0))
	r.append(S("B2: spring up to the branch, along it to the ledge", func():
		ctl.run = 1.0
		ctl.holding = false
		if hero.is_on_floor() and hx() > 5900 and hx() < 6100 and hy() > 900:
			pass
		return hx() > 7380 and hy() < 700 and hero.is_on_floor(), 40.0))
	r.append(S("B2: to the cage on the ledge", func():
		walk(8200).call()
		return bool(lv("pilo", false)), 40.0))
	r.append(S("B2: down the ramp", walk(10000), 30.0))
	r.append(S("B3: shoot the hanging berry", shoot_at(10770, 10300), 30.0))
	r.append(S("B3: pick the blue berry", func():
		walk(10770).call()
		return int(lv("berries", 0)) >= 1, 30.0))
	r.append(S("B3: swim to the stone", func():
		ctl.run = clampf((11625.0 - hx()) / 250.0, -1.0, 1.0)
		ctl.holding = hero.swimming and hy() - 70.0 > hero.surface_y + 50.0
		if hero.swimming and absf(hx() - 11625.0) < 120.0 and hy() < 1160.0 and hero.velocity.y > -50.0:
			ctl.jump_power = 1.0
			ctl.jump_dir = 1.0
		return int(lv("berries", 0)) >= 2, 40.0))
	r.append(S("B3: to the far bank", func():
		ctl.run = 1.0
		ctl.holding = hero.swimming and hy() - 70.0 > hero.surface_y + 50.0
		if hero.is_on_floor() and hx() < 11700 and hy() < 960 and hero.velocity.y > -50.0:
			ctl.jump_power = 1.0
			ctl.jump_dir = 1.0
		return hx() > 12050 and hero.is_on_floor(), 40.0))
	r.append(S("B3: the Barkshield and the green berry", func():
		walk(12900).call()
		return int(lv("berries", 0)) >= 3, 60.0))
	for k in [["sticks", 13350, 1], ["roof", 13700, 2], ["moss", 14000, 3], ["leaves", 14300, 4]]:
		var kind: String = k[0]
		var kx: float = k[1]
		var stage_after: int = k[2]
		r.append(S("B4: " + kind + " to the house", func():
			if int(lv("house", 0)) >= stage_after:
				return true
			if String(lv("carry", "")) == "":
				walk(kx).call()
			else:
				walk(14650).call()
			return false, 40.0))
	r.append(S("B5: night", func():
		walk(16500).call()
		return bool(lv("night_done", false)), 60.0))
	r.append(S("B6: to the training lamp", walk(18350), 40.0))
	r.append(S("B6: touch the lamp (arrow)", shoot_at(18600, 18250), 40.0))
	r.append(S("B6: Pilo tries three times", func():
		ctl.run = 0.0
		return bool(lv("trained", false)), 60.0))
	r.append(S("B6: to the gate", walk(20250), 40.0))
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
		print("   RESCUE #%d at (%d, %d) in step %d (%s) breath=%.1f" % [rescues, hx(), hy(), step, steps[step].name, hero.breath])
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
	var done: bool = (s.act as Callable).call()
	if done:
		step += 1
		step_t = 0.0
	elif step_t > float(s.timeout):
		failures.append("step %d (%s) timed out at (%d, %d) state %s" % [step, s.name, hx(), hy(), hero.state])
		print("FAIL ", failures[-1])
		step += 1
		step_t = 0.0
	if step >= steps.size() or finished():
		print("ROUTE DONE at t=%.1f rescues=%d failures=%d  l1=%s deeds=%s" % [t, rescues, failures.size(), str(level.l1), str(level.deed_flags)])
		quit(1 if failures.size() > 0 else 0)


func finished() -> bool:
	return false
