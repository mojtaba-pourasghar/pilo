extends "res://tests/v6_base.gd"
## Step 132 (Q180 row 3): the «confused child»: a robot that knows NOTHING of the level. It does random things late and wrong (stops, turns
## back, jumps, presses any button), and otherwise only follows what the screen shows: the one mark or the edge arrow, the glowing button,
## the painted hand. When it does not get on it does nothing until the guide shows more. It has to reach the end of the part.
##   KEY_SEED=n godot --headless --path . --fixed-fps 60 -s res://tests/confused_child_bot.gd -- --level=ch01_l2_a [--seed=1] [--limit=600]

var args := {}
var rng := RandomNumberGenerator.new()
var t := 0.0
var hud: Node
var silly := 0            ## random wrong things done
var helped := 0
var _hop := 0.0
var _stuck := 0.0
var _press := 0.0
var _way := 0.0           ## he tries another way round (seconds left, sign = direction)
var _low := INF
var _last_key := ""
var _key_t := 0.0
var _fight := 0.0
var _lost := false        ## he has no idea: he does nothing until the guide shows him by itself
var lost_n := 0
var _lost_t := 0.0
var most_lost := 0.0


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	OS.set_environment("KEY_SEED", String(args.get("seed", "1")))
	super()


func run() -> void:
	var id := String(args.get("level", "ch01_l2_a"))
	rng.seed = hash("confused %s %s" % [id, args.get("seed", "1")])
	prepare(id)
	await load_level(id)
	hud = level.v6.get_meta("hud")
	var limit := float(args.get("limit", "600"))
	var next := 2.0
	while t < limit and not level._finished:
		if t >= next:
			next = t + rng.randf_range(3.0, 7.0)
			await _silly()
		await _follow()
	var g: Dictionary = level.v6.goal()
	ok(level._finished, "%s seed %s: the confused child reached the end in %.0f s (silly things %d, guide's steps %s, hearts lost %d, defeats %d) %s" % [id, args.get("seed", "1"),
		t, silly, hud.guide.shown, level.lives_lost, level.defeats, "" if level._finished else "at %s: %s %s" % [level.v6.actor().global_position.round(), g.get("key", ""), hud.guide.target]])
	ok(lost_n == helped, "%s: %d times he had no idea and did nothing, and the guide showed him by itself (%d; at most %.0f s)" % [id, lost_n, helped, most_lost])
	await unload()


func kind_of(g: Dictionary) -> String:
	return String(g.get("kind", ""))


## what a player brings to this part (the preparation window has seen to it)
func prepare(id: String) -> void:
	Economy.add_coins(20000)
	var fighter := ""
	for n in Inventory.needs(id, fighter):
		if not bool(n.owned):
			match String(n.kind):
				"tool": Inventory.buy_tool(String(n.id))
				"helper": Inventory.grant_helper(String(n.id))
				_: Inventory.awaken(String(n.id))
	for p in Pieces.table():
		if (Pieces.table()[p].needed_in as Array).has(id) and String(Pieces.table()[p].made_in) != id:
			Pieces.grant(p)


func tick() -> void:
	await process_frame
	t += 1.0 / 60.0
	for a in get_nodes_in_group("arena"):             # (the arena has its own checks: here it is won, so that the way goes on)
		if a is Arena:
			_fight += 1.0 / 60.0
			if _fight > 15.0 and not a.over:
				a._win()
			elif not a.over:
				arena_drive(a, "win")


## a child does not know what to do now
func _silly() -> void:
	silly += 1
	var c: TouchControl = level.control
	var wait := rng.randf_range(0.4, 1.8)
	match rng.randi() % 7:
		0:
			c.run = 0.0
		1:
			c.run = -signf(_dir())
		2:
			c.run = 0.0
			c.jump_power = 1.0
		3:
			c.run = 0.0
			c.fire = true
		4:
			c.run = 0.0
			hud.press_companion()
		5:
			c.run = 0.0
			hud.press_switch()
		6:
			c.run = signf(_dir())
			c.jump_power = 1.0
	var e := t + wait
	while t < e:
		await tick()
	c.run = 0.0


func _dir() -> float:
	var g: Dictionary = hud.guide.target
	return 1.0 if g.is_empty() else (g.foot as Vector2).x - level.v6.actor().global_position.x


## only what the screen shows
func _follow() -> void:
	var c: TouchControl = level.control
	var a: HeroBody = level.v6.actor()
	var g: Dictionary = hud.guide.target
	await tick()
	if paused or a == null or g.is_empty() or not is_instance_valid(a) or level.hero.frozen:
		c.run = 0.0
		return
	var dt := 1.0 / 60.0
	_hop = maxf(0.0, _hop - dt)
	_press = maxf(0.0, _press - dt)
	if String(g.key) != _last_key:
		_last_key = String(g.key)
		_key_t = 0.0
		_way = 0.0
		_lost = rng.randf() < 0.3 and kind_of(g) != "wait"
		_lost_t = 0.0
		if args.has("v"):
			print("  %.0f s  %s  at %s, foot %s" % [t, g.key, a.global_position.round(), (g.foot as Vector2).round()])
	_key_t += dt
	if _lost:
		_lost_t += dt
		most_lost = maxf(most_lost, _lost_t)
		if _lost_t < 40.0 and int(hud.guide.stage) == 0 and (hud.guide.demo == "" or _lost_t < 1.0):
			c.run = 0.0
			return
		_lost = false
		lost_n += 1
		if int(hud.guide.stage) > 0 or hud.guide.demo != "":
			helped += 1
	var foot: Vector2 = g.foot
	var dx := foot.x - a.global_position.x
	var dy := foot.y - a.global_position.y
	var kind := String(g.kind)
	var here := 60.0
	if kind in ["back", "wait"]:
		c.run = 0.0
		if kind == "back" and _press <= 0.0 and _key_t > 0.8:
			_press = 1.0
			hud.press_switch()
		return
	if kind == "call" and hud.switch_shown() and _press <= 0.0 and absf(a.velocity.x) < 60.0:      # the big button with a face is there: he presses it, late
		_press = 1.5
		c.run = 0.0
		if _key_t > 0.7:
			hud.press_switch()
		return
	if kind == "pal" and level.v6.party.pal.glows() and _press <= 0.0 and _key_t > 0.7:
		_press = 1.5
		hud.press_companion()
		return
	if kind == "power" or kind == "strike":
		here = 46.0
		if absf(dx) < here and absf(dy) < 160.0:
			c.run = 0.0
			if _press <= 0.0:
				_press = 0.8 if kind == "power" else 0.5
				c.fire = true
			return
	if kind == "shoot" and absf(dx) < 420.0 and _press <= 0.0:
		_press = 0.7
		c.run = 0.0
		c.fire = true
		return
	if kind == "hold" and absf(dx) < 34.0 and absf(dy) < 170.0:
		c.run = 0.0
		return
	# somebody in the way: the fire button
	for e in get_nodes_in_group("enemy"):
		if not e.get("released") and (e as Node2D).global_position.distance_to(a.global_position) < (380.0 if a.ranged else 150.0) and _press <= 0.0:
			_press = 0.4
			c.fire = true
	if _way != 0.0:                                          # another way round for a while
		_way = move_toward(_way, 0.0, dt)
	var dir := signf(dx) if absf(dx) > 24.0 else 0.0
	if _way != 0.0:
		dir = signf(_way)
	c.run = dir * (clampf(absf(dx) / 140.0, 0.25, 1.0) if _way == 0.0 else 1.0)
	_stuck = _stuck + dt if absf(a.velocity.x) < 25.0 else maxf(0.0, _stuck - dt * 2.0)
	if a.swimming:
		if dy > 60.0 and absf(dx) < 260.0 and Engine.get_process_frames() % 14 == 0:
			c.drop = true
		elif (dy < -50.0 or _stuck > 0.1) and _hop <= 0.0:
			_hop = 0.35
			c.jump_power = 1.0
			c.jump_dir = dir
	elif _hop <= 0.0 and (_stuck > 0.2 or (absf(dx) < 200.0 and dy < -110.0 and a.is_on_floor())):
		_hop = 0.45
		c.jump_power = 1.0
		c.jump_dir = dir
	elif _hop <= 0.0 and a.is_on_floor():
		var drop: float = level.floor_below(a.global_position.x + dir * 70.0, a.global_position.y - 120.0) - a.global_position.y
		if drop > 170.0 and drop < 1e7 and absf(a.velocity.x) > 250.0 and dy < 200.0:
			_hop = 0.6
			c.jump_power = 1.0
			c.jump_dir = dir
	if _stuck > 3.0:                                       # it does not work: a step back and again
		_stuck = 0.0
		_way = -signf(dx + 0.01) * rng.randf_range(0.4, 1.4)
