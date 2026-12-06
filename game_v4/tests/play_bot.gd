extends SceneTree
## A test robot that plays the sample level with the same inputs the finger gives (run, a flick jump, a hold for the
## glide, a tap to leap): it reads the hero and the level and sets the TouchControl values. Run it headless, as fast as
## the machine can, to check the route (no sticking, every part reachable), or under xvfb with RECORD=dir to save frames.
##   godot --headless --path game_v4 --fixed-fps 60 -s res://tests/play_bot.gd [-- --until=x --log]
## The route is a list of steps; a step ends when its `done` test is true (or its time is out), and the bot goes on.

var level: Node2D
var hero: HeroBody
var ctl: TouchControl
var t := 0.0
var step := 0
var step_t := 0.0
var rec_dir := ""
var frame := 0
var log_on := true
var stuck_t := 0.0
var last_x := 0.0
var failures := []
var fixed := 60.0
var prev_ang := {}
var worst_joint := 0.0
var worst_joint_at := ""
var prev_pt := {}
var worst_hair := 0.0
var worst_scarf := 0.0
var worst_pt_at := ""
var states_seen := {}
## camera checks (TASK_07): is the landing of every jump visible when he takes off, and is he always on screen?
var was_floor := true
var takeoff_xf := Transform2D.IDENTITY
var takeoffs := 0
var down_seen := true
var glided := false
var off_log := []
var blind := []
var offscreen_frames := 0
var min_margin := 9999.0
var hero_px := 0.0
var hero_px_n := 0

## each step: {name, run, hold, jump(power, dir), leap(Vector2), done: Callable(hero)->bool, timeout}
var route: Array = []


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--quiet":
			log_on = false
		if a == "--fall-test":
			fall_test = true
		if a == "--naive-roots":
			naive_roots = true
		if a.begins_with("--max-lives="):
			max_lives = int(a.trim_prefix("--max-lives="))
	rec_dir = OS.get_environment("RECORD")
	level = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	await process_frame
	hero = level.hero
	ctl = level.control
	ctl.set_process(false)
	ctl.set_process_unhandled_input(false)
	var which := "main"
	route_name = which
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--route="):
			which = a.trim_prefix("--route=")
			route_name = which
	if String(level.level_id).begins_with("ch01_l1_"):
		# TASK_24: level 1 was rebuilt (swim, climb, stealth, chase, nest, cage puzzle, house, training): its robot is tests/l1_bot.gd,
		# the chain test is tests/chain_bot.sh, the stealth proof tests/stealth_check.gd. The old routes below no longer fit it.
		print("ch01_l1_*: use tests/l1_bot.gd (LEVEL=%s godot --headless --path game_v4 --fixed-fps 60 -s res://tests/l1_bot.gd)" % level.level_id)
		quit(0)
		return
	if level.level_id == "ch01_l1_a":
		do_deed = not OS.get_cmdline_user_args().has("--deed=0")
		route = _route_l1a(which)
	elif level.level_id == "ch01_l2_a":
		do_deed = not OS.get_cmdline_user_args().has("--deed=0")
		route = _route_l2a(which)
	elif level.level_id.begins_with("ch01_l2_b"):
		route = _route_l2b(which)
	elif level.level_id == "ch01_l3_a":
		do_deed = not OS.get_cmdline_user_args().has("--deed=0")
		route = _route_l3a(which)
	elif level.level_id.begins_with("ch01_l3_b"):
		route = _route_l3b(which)
	elif level.level_id == "ch01_l4_a":
		do_deed = not OS.get_cmdline_user_args().has("--deed=0")
		route = _route_l4a(which)
	elif level.level_id.begins_with("ch01_l4_b"):
		route = _route_l4b(which)
	elif level.level_id == "ch01_l5_a":
		do_deed = not OS.get_cmdline_user_args().has("--deed=0")
		route = _route_l5a(which)
	elif level.level_id.begins_with("ch01_l5_b"):
		route = _route_l5b(which)
	elif level.level_id == "ch01_l6_a":
		do_deed = not OS.get_cmdline_user_args().has("--deed=0")
		route = _route_l6a(which)
	elif level.level_id.begins_with("ch01_l6_b"):
		route = _route_l6b(which)
	elif level.level_id == "ch01_l7_a":
		do_deed = not OS.get_cmdline_user_args().has("--deed=0")
		route = _route_l7a(which)
	elif level.level_id.begins_with("ch01_l7_b"):
		route = _route_l7b(which)
	elif level.level_id == "ch01_l8_a":
		do_deed = not OS.get_cmdline_user_args().has("--deed=0")
		route = _route_l8a(which)
	elif level.level_id.begins_with("ch01_l8_b"):
		route = _route_l8b(which)
	elif level.level_id.begins_with("ch01_l1_b"):
		match which:
			"lower":
				route = _route_l1b_lower()
			"upper":
				route = _route_l1b_upper()
			"hidden":
				route = _route_l1b_hidden()
			_:
				route = _route_l1b()
	else:
		route = _route()
	for e in root.get_tree().get_nodes_in_group("enemy"):
		e.released_signal.connect(func(_e): freed_n += 1)
		enemies_n += 1
	last_x = hero.global_position.x
	if rec_dir != "":
		DirAccess.make_dir_recursive_absolute(rec_dir)
	process_frame.connect(_frame)
	physics_frame.connect(_phys)


func _route() -> Array:
	var r := []
	r.append({"name": "run to the smoke creature", "run": 1.0, "done": func(h): return h.global_position.x > 1000.0, "timeout": 8.0})
	r.append({"name": "jump over it", "run": 1.0, "jump": [1.0, 1.0], "done": func(h): return h.global_position.x > 1250.0, "timeout": 4.0})
	r.append({"name": "run to the mushroom", "run": 1.0, "done": func(h): return h.global_position.x > 1500.0 or h.state == "jump", "timeout": 6.0})
	r.append({"name": "bounce up, drift right", "run": 0.6, "hold": false, "done": func(h): return h.is_on_floor() and h.global_position.y < 800.0, "timeout": 6.0})
	r.append({"name": "run into the trunk", "run": 1.0, "done": func(h): return h.state == "wallrun" or h.global_position.x > 1900.0, "timeout": 3.0})
	r.append({"name": "up the trunk", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.y < 400.0, "timeout": 4.0})
	r.append({"name": "along the crown branch", "run": 1.0, "done": func(h): return h.global_position.x > 2540.0, "timeout": 5.0})
	r.append({"name": "wait at the branch end for the first vine to swing near, then run off", "run": 0.0, "act": func(h, c, st):
		var v = _vine_at(2900.0)
		var near: bool = v != null and absf(v.angle) < 0.7 and (v.grip_point().x - h.global_position.x) > 250.0 and (v.grip_point().x - h.global_position.x) < 340.0 and v._vel > 0.3
		if h.global_position.x < 2540.0:
			c.run = 1.0
		elif st > 0.0 and near or st > 9.0 or h.global_position.x > 2590.0:
			c.run = 1.0
			if not _dbg_done and h.global_position.x < 2580.0:
				_dbg_done = true
				print("   runs off the branch: vine angle %.2f vel %.2f grip %s hero %s" % [v.angle, v._vel, v.grip_point(), h.global_position])
		else:
			c.run = 0.0, "done": func(h): return h.state == "hang", "timeout": 14.0})
	r.append({"name": "swing and let go to the next vine", "run": 1.0, "act": func(h, c, st):
		c.run = 1.0
		if h.vine != null and h.global_position.x > 2960.0 and h.velocity.x > 380.0:
			c.jump_power = 1.0
			c.jump_dir = 1.0, "done": func(h): return h.state == "hang" and h.global_position.x > 3150.0, "timeout": 7.0})
	r.append({"name": "vines: swing and let go, vine after vine, onto the bank", "run": 1.0, "act": func(h, c, st):
		c.run = 1.0
		if h.vine != null and h.velocity.x > 380.0 and h.global_position.x > 2960.0 + 0.0 * st:
			var nx: float = h.global_position.x
			if nx > 2960.0 and nx < 3330.0 or nx >= 3330.0 and nx < 3690.0 and nx > 3335.0 or nx >= 3690.0:
				c.jump_power = 1.0
				c.jump_dir = 1.0, "done": func(h): return h.is_on_floor() and h.global_position.x > 3740.0, "timeout": 9.0})
	r.append({"name": "slide down the bank and cross the pond on the leaves", "run": 1.0, "done": func(h): return h.global_position.x > 5780.0, "timeout": 12.0})
	r.append({"name": "into the petal wind and glide up", "run": 0.35, "act": func(h, c, st):
		c.holding = h.global_position.y < 1170.0 and not h.is_on_floor()
		if h.is_on_floor() and h.global_position.x > 5880.0:
			c.jump_power = 1.0
			c.jump_dir = 0.0
		if h.global_position.y < 500.0 and h.global_position.x > 5930.0:
			c.run = 1.0               # above the ledge: out of the stream and onto it
		elif h.global_position.x < 5940.0:
			c.run = 0.8
		elif h.global_position.x > 5990.0:
			c.run = -0.5
		else:
			c.run = 0.0, "done": func(h): return h.is_on_floor() and h.global_position.y < 700.0 and h.global_position.x > 6040.0, "timeout": 10.0})
	r.append({"name": "run to the gate", "run": 1.0, "done": func(h): return h.control == null, "timeout": 12.0})
	return r


## CH01_LV01_B (TASK_08): the main route from the start to the gate - the springing root, the root bridge, the
## cracked root, over the bounce mushroom at J1, the two mushroom caps, the long ledge, the fallen log, the valley, the
## cage (shot free), the time key (wherever the seed put it: all three spots are on this route), the gate.
func _route_l1b() -> Array:
	var r := []
	r.append({"name": "follow Tikkit through the dead forest", "run": 1.0, "done": func(h): return h.global_position.x > 2170.0, "timeout": 8.0})
	r.append({"name": "jump the springing root", "run": 1.0, "jump": [1.0, 1.0], "done": func(h): return h.global_position.x > 2560.0 and h.is_on_floor(), "timeout": 4.0})
	r.append({"name": "over the root bridge (or the two root stumps without the deed)", "run": 1.0, "act": func(h, c, st):
		# without the bridge: hop stump to stump (jumps at the bank's edge and on each stump)
		if not bool(level.data.get("deeds", {}).get("root_bridge", true)) and h.is_on_floor() and h.global_position.x > 3930.0 and h.global_position.x < 4520.0:
			c.jump_power = 0.8
			c.jump_dir = 1.0, "done": func(h): return h.global_position.x > 5030.0, "timeout": 8.0})
	r.append({"name": "jump over the cracked root", "run": 1.0, "jump": [1.0, 1.0], "done": func(h): return h.global_position.x > 5450.0 and h.is_on_floor(), "timeout": 4.0})
	r.append({"name": "to J1", "run": 1.0, "done": func(h): return h.global_position.x > 6420.0, "timeout": 6.0})
	r.append({"name": "jump over the bounce mushroom", "run": 1.0, "jump": [1.0, 1.0], "done": func(h): return h.global_position.x > 6760.0 and h.is_on_floor(), "timeout": 4.0})
	r.append({"name": "to the ledge's end", "run": 1.0, "done": func(h): return h.global_position.x > 6990.0, "timeout": 4.0})
	r.append({"name": "onto the first mushroom cap", "run": 1.0, "jump": [1.0, 1.0], "act": func(h, c, st):
		c.run = 1.0 if h.global_position.x < 7330.0 or not h.is_on_floor() else 0.0, "done": func(h): return h.is_on_floor() and h.global_position.x > 7250.0 and h.global_position.y < 940.0, "timeout": 4.0})
	r.append({"name": "onto the second cap", "run": 1.0, "jump": [1.0, 1.0], "act": func(h, c, st):
		c.run = 1.0 if h.global_position.x < 7800.0 or not h.is_on_floor() else 0.0, "done": func(h): return h.is_on_floor() and h.global_position.x > 7700.0 and h.global_position.y < 870.0, "timeout": 4.0})
	r.append({"name": "onto the long ledge", "run": 1.0, "jump": [1.0, 1.0], "done": func(h): return h.is_on_floor() and h.global_position.x > 8260.0, "timeout": 4.0})
	r.append({"name": "along the ledge over the cave", "run": 1.0, "done": func(h): return h.global_position.x > 12700.0, "timeout": 12.0})
	r.append({"name": "over the fallen log into the valley", "run": 1.0, "done": func(h): return h.global_position.x > 16700.0, "timeout": 10.0})
	r.append({"name": "free the cage (light arrow on the violet knot)", "run": 0.0, "act": func(h, c, st):
		var cage = _cage_near(17200.0)
		if cage != null and not cage.opened and st > 0.2 and st < 0.3:
			c.strike_at = cage.global_position + Vector2(0, -90), "done": func(h):
			var cg = _cage_near(17200.0)
			return cg == null or cg.opened, "timeout": 3.0})
	r.append({"name": "run to the gate", "run": 1.0, "done": func(h): return h.control == null, "timeout": 10.0})
	return r


## The lower route of CH01_LV01_B: off the ledge after J1 into the dark root cave, the dew pouch, the cave creature,
## up the ramp, the step onto the valley ground at M1, then the main route to the gate.
func _route_l1b_lower() -> Array:
	var r := _route_l1b().slice(0, 7)          # to the ledge's end after J1
	r.append({"name": "drop into the root cave", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.y > 1300.0, "timeout": 5.0})
	r.append({"name": "through the cave (the pouch, the creature)", "run": 1.0, "done": func(h): return h.global_position.x > 13300.0, "timeout": 16.0})
	r.append({"name": "up the step onto the valley ground", "run": 1.0, "act": func(h, c, st):
		if h.is_on_floor() and h.global_position.x > 13300.0 and h.global_position.y > 960.0:
			c.jump_power = 1.0
			c.jump_dir = 1.0, "done": func(h): return h.is_on_floor() and h.global_position.x > 13560.0 and h.global_position.y < 960.0, "timeout": 5.0})
	var main := _route_l1b()
	r.append({"name": "into the valley", "run": 1.0, "done": func(h): return h.global_position.x > 16700.0, "timeout": 10.0})
	r.append_array(main.slice(main.size() - 2))
	return r


## The upper route (TASK_09): the bounce mushroom throws him up onto the planks hung from the roof, a glide to the vine,
## a swing and a let-go onto the high planks, the cage on them (shot free), over to the third planks and down onto the log.
func _route_l1b_upper() -> Array:
	var r := _route_l1b().slice(0, 5)           # to the bridge, the cracked root, J1 ("to J1" is index 4)
	r.append({"name": "walk into the bounce mushroom: up onto the planks", "run": 1.0, "done": func(h): return h.global_position.y < 700.0 and h.velocity.y > 0.0, "timeout": 5.0})
	r.append({"name": "land on the first planks", "run": 0.5, "done": func(h): return h.is_on_floor() and h.global_position.y < 620.0 and h.global_position.x > 6760.0, "timeout": 4.0})
	r.append({"name": "along the planks to their end", "run": 1.0, "done": func(h): return h.global_position.x > 7640.0, "timeout": 5.0})
	r.append({"name": "jump and glide to the vine", "run": 1.0, "act": func(h, c, st):
		if h.is_on_floor():
			c.jump_power = 1.0
			c.jump_dir = 1.0
		var v = _vine_at(8200.0)
		# glide only while he is still above the vine's grip height, then let him drop onto it
		c.holding = not h.is_on_floor() and h.velocity.y > 0.0 and h.global_position.y > (v.grip_point().y - 85.0 if v != null else 420.0)
		if not _dbg2 and not h.is_on_floor() and h.global_position.x > 8180.0:
			_dbg2 = true
			print("   at the vine: hero %s grip %s" % [h.global_position, v.grip_point() if v != null else "-"]), "done": func(h): return h.state == "hang", "timeout": 6.0})
	r.append({"name": "swing and let go toward the high planks", "run": 1.0, "act": func(h, c, st):
		c.run = 1.0
		if h.vine != null and h.global_position.x > 8230.0 and h.velocity.x > 300.0:
			c.jump_power = 1.0
			c.jump_dir = 1.0
		c.holding = h.vine == null and not h.is_on_floor(), "done": func(h): return h.is_on_floor() and h.global_position.x > 8650.0 and h.global_position.y < 700.0, "timeout": 12.0})
	r.append({"name": "along the high planks", "run": 1.0, "done": func(h): return h.global_position.x > 10300.0, "timeout": 8.0})
	r.append({"name": "free the cage on the planks", "run": 0.0, "act": func(h, c, st):
		var cage = _cage_near(10800.0)
		if cage != null and not cage.opened and st > 0.2 and st < 0.3:
			c.strike_at = cage.global_position + Vector2(0, -90), "done": func(h):
		var cg = _cage_near(10800.0)
		return cg == null or cg.opened, "timeout": 3.0})
	r.append({"name": "to the planks' end", "run": 1.0, "done": func(h): return h.global_position.x > 10900.0, "timeout": 4.0})
	r.append({"name": "jump over to the third planks", "run": 1.0, "act": func(h, c, st):
		if h.is_on_floor() and h.global_position.x > 10900.0:
			c.jump_power = 1.0
			c.jump_dir = 1.0
		c.holding = not h.is_on_floor() and h.velocity.y > 0.0, "done": func(h): return h.is_on_floor() and h.global_position.x > 11180.0, "timeout": 5.0})
	r.append({"name": "along the third planks", "run": 1.0, "done": func(h): return h.global_position.x > 12330.0, "timeout": 6.0})
	r.append({"name": "drop down to the fallen log", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.y > 880.0 and h.global_position.x > 12700.0, "timeout": 6.0})
	var main := _route_l1b()
	r.append_array(main.slice(11))
	return r


## The hidden way: down into the root cave, past the hanging moss that hides a nook, the cage behind it (shot free),
## then out of the cave as on the lower route.
func _route_l1b_hidden() -> Array:
	var r := _route_l1b().slice(0, 7)
	r.append({"name": "drop into the root cave", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.y > 1300.0, "timeout": 5.0})
	r.append({"name": "through the cave to the hanging moss", "run": 1.0, "done": func(h): return h.global_position.x > 10150.0, "timeout": 14.0})
	r.append({"name": "free the cage behind the moss", "run": 0.0, "act": func(h, c, st):
		var cage = _cage_near(10400.0)
		if cage != null and not cage.opened and st > 0.3 and st < 0.4:
			c.strike_at = cage.global_position + Vector2(0, -90), "done": func(h):
		var cg = _cage_near(10400.0)
		return cg == null or cg.opened, "timeout": 3.0})
	var low := _route_l1b_lower()
	r.append({"name": "out of the cave", "run": 1.0, "done": func(h): return h.global_position.x > 13300.0, "timeout": 12.0})
	r.append_array(low.slice(low.size() - 5))
	return r


## The nearest enemy that is still awake, or null.
func _enemy_near(x: float):
	for e in root.get_tree().get_nodes_in_group("enemy"):
		if not e.released and absf(e.global_position.x - x) < 700.0:
			return e
	return null


## CH01_LV01_A (TASK_10): the grandfather (no bow: a hammer strike at close range, a stomp, or the work spots).
## route: main | lower | upper | hidden; do_deed (--deed=0 skips both work spots: the level must still be finished).
func _route_l1a(which: String) -> Array:
	var r := []
	r.append({"name": "run through the meadow to the springing root", "run": 1.0, "done": func(h): return h.global_position.x > 1800.0, "timeout": 8.0})
	r.append({"name": "jump the springing root", "run": 1.0, "jump": [1.0, 1.0], "done": func(h): return h.global_position.x > 2150.0 and h.is_on_floor(), "timeout": 4.0})
	r.append({"name": "to the work spot before the log", "run": 1.0, "done": func(h): return h.global_position.x > 2590.0, "timeout": 4.0})
	if do_deed:
		r.append({"name": "work: bind the roots (hold 1.2 s)", "run": 0.0, "hold": true, "done": func(h): return Deeds.has("root_bridge") or level.deed_flags.has("root_bridge"), "timeout": 4.0})
	r.append({"name": "over the log across the pit", "run": 1.0, "done": func(h): return h.global_position.x > 3700.0, "timeout": 8.0})
	r.append({"name": "to J1", "run": 1.0, "done": func(h): return h.global_position.x > 4560.0, "timeout": 5.0})
	if which == "lower" or which == "hidden":
		r.append({"name": "drop into the root cave", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.y > 1300.0, "timeout": 6.0})
		if which == "hidden":
			r.append({"name": "to the moss", "run": 1.0, "done": func(h): return h.global_position.x > 6780.0, "timeout": 12.0})
			r.append({"name": "free the hidden clock behind the moss (hammer)", "run": 0.0, "act": func(h, c, st):
				var cage = _cage_near(6900.0)
				if cage != null and not cage.opened and h.global_position.distance_to(cage.global_position) > 130.0:
					c.run = 1.0
				elif cage != null and not cage.opened and st > 0.2:
					c.strike_at = cage.global_position + Vector2(0, -90), "done": func(h):
				var cg = _cage_near(6900.0)
				return cg == null or cg.opened, "timeout": 5.0})
		r.append({"name": "through the cave", "run": 1.0, "done": func(h): return h.global_position.x > 9400.0, "timeout": 16.0})
		r.append({"name": "up the step onto the nest", "run": 1.0, "act": func(h, c, st):
			if h.is_on_floor() and h.global_position.y > 960.0:
				c.jump_power = 1.0
				c.jump_dir = 1.0, "done": func(h): return h.is_on_floor() and h.global_position.x > 9560.0 and h.global_position.y < 960.0, "timeout": 6.0})
	else:
		r.append({"name": "onto the mushroom cap", "run": 1.0, "jump": [1.0, 1.0], "act": func(h, c, st):
			c.run = 1.0 if h.global_position.x < 5000.0 or not h.is_on_floor() else 0.0, "done": func(h): return h.is_on_floor() and h.global_position.x > 4850.0 and h.global_position.y < 930.0, "timeout": 4.0})
		r.append({"name": "onto the ledge", "run": 1.0, "jump": [1.0, 1.0], "done": func(h): return h.is_on_floor() and h.global_position.x > 5250.0, "timeout": 4.0})
		if which == "upper":
			r.append({"name": "run into the spring: up onto the branch", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.y < 620.0 and h.global_position.x > 5640.0, "timeout": 6.0})
			r.append({"name": "free clock 1 on the branch (hammer)", "run": 0.0, "act": func(h, c, st):
				var cage = _cage_near(6100.0)
				if cage != null and not cage.opened and h.global_position.distance_to(cage.global_position) > 130.0:
					c.run = 1.0
				elif cage != null and not cage.opened and st > 0.2:
					c.strike_at = cage.global_position + Vector2(0, -90), "done": func(h):
				var cg = _cage_near(6100.0)
				return cg == null or cg.opened, "timeout": 6.0})
			r.append({"name": "off the branch's end onto the ledge", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.y > 900.0 and h.global_position.x > 6500.0, "timeout": 6.0})
		r.append({"name": "along the ledge and the log to the nest", "run": 1.0, "done": func(h): return h.global_position.x > 9560.0, "timeout": 20.0})
	r.append({"name": "Murkling: a hammer strike when close", "run": 1.0, "act": func(h, c, st):
		var e = _enemy_near(10400.0)
		c.run = 1.0
		if e != null and absf(e.global_position.x - h.global_position.x) < 150.0 and h.is_on_floor() and shoot_cd <= 0.0:
			c.fire = true
			shoot_cd = 0.5
			shots_fired += 1, "done": func(h): return h.global_position.x > 11000.0, "timeout": 16.0})
	r.append({"name": "free the clock in the dip (hammer)", "run": 0.0, "act": func(h, c, st):
		var cage = _cage_near(11500.0)
		if cage != null and not cage.opened and h.global_position.distance_to(cage.global_position) > 130.0:
			c.run = 1.0
		elif cage != null and not cage.opened and st > 0.2:
			c.strike_at = cage.global_position + Vector2(0, -90), "done": func(h):
		var cg = _cage_near(11500.0)
		return cg == null or cg.opened, "timeout": 8.0})
	r.append({"name": "to the nest", "run": 1.0, "done": func(h): return h.global_position.x > 12560.0, "timeout": 8.0})
	if do_deed:
		r.append({"name": "work: open the seed pod (hold 1.2 s)", "run": 0.0, "hold": true, "done": func(h): return Deeds.has("egg_opened") or level.deed_flags.has("egg_opened"), "timeout": 4.0})
	r.append({"name": "run to the gate", "run": 1.0, "done": func(h): return h.control == null, "timeout": 12.0})
	return r


## CH01_LV02_A «بستن دو کرانه» (TASK_13): the grandfather; two wedges (work spots at the two piers), shaky logs (OB03)
## over the gaps, the cave under the bridge, the high planks, a Barkshield (the hammer).
func _spot_done(part: int) -> bool:
	for n in root.get_tree().get_nodes_in_group("workspot"):
		if int(n.d.get("part", 1)) == part:
			return n.done
	return false


func _route_l2a(which: String) -> Array:
	var r := []
	r.append({"name": "run through the meadow", "run": 1.0, "done": func(h): return h.global_position.x > 2700.0, "timeout": 10.0})
	r.append({"name": "over the log across the pit", "run": 1.0, "done": func(h): return h.global_position.x > 3700.0, "timeout": 8.0})
	r.append({"name": "to the left pier (wedge 1)", "run": 1.0, "done": func(h): return h.global_position.x > 4470.0, "timeout": 6.0})
	if do_deed:
		r.append({"name": "work: drive wedge 1 (hold 1.2 s)", "run": 0.0, "hold": true, "done": func(h): return _spot_done(1), "timeout": 4.0})
	if which == "lower" or which == "hidden":
		r.append({"name": "onto the first shaky log, then drop into the cave under the bridge", "run": 1.0, "act": func(h, c, st):
			c.run = 1.0
			if h.is_on_floor() and h.global_position.x > 4700.0:
				c.drop = true, "done": func(h): return h.is_on_floor() and h.global_position.y > 1300.0, "timeout": 6.0})
		if which == "hidden":
			r.append({"name": "to the moss", "run": 1.0, "done": func(h): return h.global_position.x > 6780.0, "timeout": 12.0})
			r.append({"name": "free the hidden clock behind the moss (hammer)", "run": 0.0, "act": func(h, c, st):
				var cage = _cage_near(6900.0)
				if cage != null and not cage.opened and h.global_position.distance_to(cage.global_position) > 130.0:
					c.run = 1.0
				elif cage != null and not cage.opened and st > 0.2:
					c.strike_at = cage.global_position + Vector2(0, -90), "done": func(h):
				var cg = _cage_near(6900.0)
				return cg == null or cg.opened, "timeout": 5.0})
		r.append({"name": "through the cave", "run": 1.0, "done": func(h): return h.global_position.x > 9400.0, "timeout": 16.0})
		r.append({"name": "up the step onto the far bank", "run": 1.0, "act": func(h, c, st):
			if h.is_on_floor() and h.global_position.y > 960.0:
				c.jump_power = 1.0
				c.jump_dir = 1.0, "done": func(h): return h.is_on_floor() and h.global_position.x > 9560.0 and h.global_position.y < 960.0, "timeout": 6.0})
	else:
		r.append({"name": "over the two shaky logs (hops at their ends)", "run": 1.0, "act": func(h, c, st):
			c.run = 1.0
			if h.is_on_floor() and (absf(h.global_position.x - 4905.0) < 30.0 or absf(h.global_position.x - 5185.0) < 30.0 or absf(h.global_position.x - 4660.0) < 12.0):
				c.jump_power = 0.8
				c.jump_dir = 1.0, "done": func(h): return h.is_on_floor() and h.global_position.x > 5300.0 and h.global_position.y < 930.0, "timeout": 6.0})
		if which == "upper":
			r.append({"name": "run into the spring: up onto the branch", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.y < 620.0 and h.global_position.x > 5640.0, "timeout": 6.0})
			r.append({"name": "free clock 1 on the branch (hammer)", "run": 0.0, "act": func(h, c, st):
				var cage = _cage_near(6100.0)
				if cage != null and not cage.opened and h.global_position.distance_to(cage.global_position) > 130.0:
					c.run = 1.0
				elif cage != null and not cage.opened and st > 0.2:
					c.strike_at = cage.global_position + Vector2(0, -90), "done": func(h):
				var cg = _cage_near(6100.0)
				return cg == null or cg.opened, "timeout": 6.0})
			r.append({"name": "off the branch's end onto the ledge", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.y > 900.0 and h.global_position.x > 6500.0, "timeout": 6.0})
		r.append({"name": "along the ledge to the second gap", "run": 1.0, "done": func(h): return h.global_position.x > 6860.0, "timeout": 10.0})
		r.append({"name": "over the two shaky logs of the second gap", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.x > 7320.0, "timeout": 5.0})
		r.append({"name": "along the ledge and the carved log", "run": 1.0, "done": func(h): return h.global_position.x > 9560.0, "timeout": 20.0})
	r.append({"name": "to the right pier (wedge 2)", "run": 1.0, "done": func(h): return h.global_position.x > 9670.0, "timeout": 4.0})
	if do_deed:
		r.append({"name": "work: drive wedge 2 (hold 1.2 s)", "run": 0.0, "hold": true, "done": func(h): return _spot_done(2), "timeout": 4.0})
	r.append({"name": "Barkshield: a hammer strike when close", "run": 1.0, "act": func(h, c, st):
		var e = _enemy_near(10300.0)
		c.run = 1.0
		if e != null and absf(e.global_position.x - h.global_position.x) < 150.0 and h.is_on_floor() and shoot_cd <= 0.0:
			c.fire = true
			shoot_cd = 0.5
			shots_fired += 1, "done": func(h): return h.global_position.x > 11000.0, "timeout": 16.0})
	r.append({"name": "free the clock in the dip (hammer)", "run": 0.0, "act": func(h, c, st):
		var cage = _cage_near(11500.0)
		if cage != null and not cage.opened and h.global_position.distance_to(cage.global_position) > 130.0:
			c.run = 1.0
		elif cage != null and not cage.opened and st > 0.2:
			c.strike_at = cage.global_position + Vector2(0, -90), "done": func(h):
		var cg = _cage_near(11500.0)
		return cg == null or cg.opened, "timeout": 8.0})
	r.append({"name": "run to the gate", "run": 1.0, "done": func(h): return h.control == null, "timeout": 14.0})
	return r


## CH01_LV02_B «پل حافظه» (TASK_13b): its own map: the forest, the cracked root, J1 with the spring, the memory bridge
## (a rope bridge with the deed, six shaky logs without), the far ledge, the rotten and the sound log, the far bank.
func _route_l2b(which: String) -> Array:
	var r := []
	r.append({"name": "follow Tikkit through the dead forest", "run": 1.0, "done": func(h): return h.global_position.x > 3900.0, "timeout": 14.0})
	r.append({"name": "to the cracked root and over it (it shakes)", "run": 1.0, "done": func(h): return h.global_position.x > 5200.0, "timeout": 8.0})
	r.append({"name": "to J1, just before the spring", "run": 1.0, "done": func(h): return h.global_position.x > 6200.0, "timeout": 8.0})
	if which == "upper":
		r.append({"name": "walk into the spring: up onto the planks", "run": 1.0, "done": func(h): return h.global_position.y < 700.0 and h.velocity.y > 0.0, "timeout": 5.0})
		r.append({"name": "land on the first planks", "run": 0.5, "done": func(h): return h.is_on_floor() and h.global_position.y < 640.0 and h.global_position.x > 6590.0, "timeout": 4.0})
		r.append({"name": "along the first planks to their end", "run": 1.0, "done": func(h): return h.global_position.x > 7440.0, "timeout": 6.0})
		r.append({"name": "jump and glide over the gap to the second planks", "run": 1.0, "act": func(h, c, st):
			if h.is_on_floor():
				c.jump_power = 1.0
				c.jump_dir = 1.0
			c.holding = not h.is_on_floor() and h.velocity.y > 0.0, "done": func(h): return h.is_on_floor() and h.global_position.x > 7710.0, "timeout": 5.0})
		r.append({"name": "along the second planks", "run": 1.0, "done": func(h): return h.global_position.x > 8840.0, "timeout": 8.0})
		r.append({"name": "jump and glide to the third planks", "run": 1.0, "act": func(h, c, st):
			if h.is_on_floor():
				c.jump_power = 1.0
				c.jump_dir = 1.0
			c.holding = not h.is_on_floor() and h.velocity.y > 0.0, "done": func(h): return h.is_on_floor() and h.global_position.x > 9110.0, "timeout": 5.0})
		r.append({"name": "along the third planks to the cage", "run": 1.0, "done": func(h): return h.global_position.x > 9650.0, "timeout": 5.0})
		r.append({"name": "free the cage on the planks", "run": 0.0, "act": func(h, c, st):
			var cage = _cage_near(9800.0)
			if cage != null and not cage.opened and st > 0.2 and st < 0.3:
				c.strike_at = cage.global_position + Vector2(0, -90), "done": func(h):
			var cg = _cage_near(9800.0)
			return cg == null or cg.opened, "timeout": 3.0})
		r.append({"name": "to the planks' end and down onto the far ledge", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.y > 820.0 and h.global_position.x > 10950.0, "timeout": 10.0})
		return _l2b_finish(r, 11000.0)
	r.append({"name": "to the ledge's end over the gorge", "run": 1.0, "done": func(h): return h.global_position.x > 6850.0, "timeout": 6.0})
	if which == "lower" or which == "hidden":
		r.append({"name": "onto the bridge, then drop through it into the gorge", "run": 1.0, "act": func(h, c, st):
			c.run = 1.0
			if h.is_on_floor() and h.global_position.x > 7000.0:
				c.drop = true, "done": func(h): return h.is_on_floor() and h.global_position.y > 1300.0, "timeout": 6.0})
		if which == "hidden":
			r.append({"name": "through the gorge to the hanging moss", "run": 1.0, "done": func(h): return h.global_position.x > 9150.0, "timeout": 14.0})
			r.append({"name": "free the cage behind the moss", "run": 0.0, "act": func(h, c, st):
				var cage = _cage_near(9400.0)
				if cage != null and not cage.opened and st > 0.3 and st < 0.4:
					c.strike_at = cage.global_position + Vector2(0, -90), "done": func(h):
				var cg = _cage_near(9400.0)
				return cg == null or cg.opened, "timeout": 3.0})
		r.append({"name": "through the gorge (the chest, the creature)", "run": 1.0, "done": func(h): return h.global_position.x > 11800.0, "timeout": 18.0})
		r.append({"name": "up the step onto the far bank", "run": 1.0, "act": func(h, c, st):
			if h.is_on_floor() and h.global_position.x > 11800.0 and h.global_position.y > 960.0:
				c.jump_power = 1.0
				c.jump_dir = 1.0, "done": func(h): return h.is_on_floor() and h.global_position.x > 11960.0 and h.global_position.y < 960.0, "timeout": 5.0})
		return _l2b_finish(r, 12000.0)
	r.append({"name": "over the memory bridge", "run": 1.0, "done": func(h): return h.global_position.x > 8400.0 and h.is_on_floor(), "timeout": 10.0})
	r.append({"name": "along the far ledge", "run": 1.0, "done": func(h): return h.global_position.x > 11250.0, "timeout": 12.0})
	r.append({"name": "over the rotten log and the sound log", "run": 1.0, "done": func(h): return h.global_position.x > 11950.0 and h.is_on_floor(), "timeout": 8.0})
	return _l2b_finish(r, 12000.0)


func _l2b_finish(r: Array, _from_x: float) -> Array:
	r.append({"name": "across the far bank; Barkshield: arrows when it is tired", "run": 1.0, "done": func(h): return h.global_position.x > 16200.0, "timeout": 24.0})
	r.append({"name": "free the clock piece (light arrow on the violet knot)", "run": 0.0, "act": func(h, c, st):
		var cage = _cage_near(16500.0)
		if cage != null and not cage.opened and st > 0.2 and st < 0.3:
			c.strike_at = cage.global_position + Vector2(0, -90), "done": func(h):
		var cg = _cage_near(16500.0)
		return cg == null or cg.opened, "timeout": 3.0})
	r.append({"name": "run to the gate", "run": 1.0, "done": func(h): return h.control == null, "timeout": 10.0})
	return r


## ---- CH01_LV03 (TASK L3): a generic "run, hop every gap/wall, fight what is close" driver and the route builders.
func _hop(h: HeroBody, c: TouchControl, look := 80.0) -> void:
	c.run = 1.0
	if not h.is_on_floor():
		return
	var sp := h.get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(h.global_position + Vector2(look, -20), h.global_position + Vector2(look, 140))
	q.collision_mask = 3
	q.exclude = [h.get_rid()]
	var jump := sp.intersect_ray(q).is_empty()
	if not jump:
		var q2 := PhysicsRayQueryParameters2D.create(h.global_position + Vector2(0, -50), h.global_position + Vector2(look + 40.0, -50))
		q2.collision_mask = 1
		q2.exclude = [h.get_rid()]
		jump = not sp.intersect_ray(q2).is_empty()
	if jump:
		c.jump_power = 1.0
		c.jump_dir = 1.0
	# the hammer hero (no bow) strikes a creature that is close ahead
	if not h.ranged and shoot_cd <= 0.0:
		for n in root.get_tree().get_nodes_in_group("strikeable"):
			if n is Enemy and not n.released and n.state != "patrol" or (n is Enemy and not n.released and n.id != "murkangler"):
				var d: Vector2 = n.global_position - h.global_position
				if n is Enemy and n.id != "murkangler" and d.x > 0.0 and d.x < 150.0 and absf(d.y) < 200.0:
					c.fire = true
					shoot_cd = 0.5
					shots_fired += 1
					break


func _free_cage_step(x: float, tmo := 6.0) -> Dictionary:
	return {"name": "free the cage at %d (strike)" % int(x), "run": 0.0, "act": func(h, c, st):
		var cage = _cage_near(x)
		if cage != null and not cage.opened:
			var dx: float = cage.global_position.x - h.global_position.x
			if absf(dx) > 90.0:
				c.run = clampf(dx / 200.0, -1.0, 1.0) if absf(dx) < 300.0 else signf(dx)
			elif absf(h.velocity.x) < 120.0 and st > 0.4:
				c.strike_at = cage.global_position + Vector2(0, -90), "done": func(h):
		var cg = _cage_near(x)
		return cg == null or cg.opened, "timeout": tmo}


func _hop_to(name: String, x: float, tmo: float, floor_below := INF) -> Dictionary:
	return {"name": name, "run": 1.0, "act": func(h, c, st): _hop(h, c), "done": func(h): return h.global_position.x > x and (floor_below == INF or (h.is_on_floor() and h.global_position.y < floor_below)), "timeout": tmo}


func _route_l3a(which: String) -> Array:
	var r := []
	r.append(_hop_to("meadow (the Murkling)", 1500.0, 14.0))
	if which == "lower" or which == "hidden":
		r.append({"name": "off the shelf into the stream bed", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.y > 1000.0, "timeout": 6.0})
		if which == "hidden":
			r.append(_hop_to("along the bed to the moss", 2640.0, 12.0))
			r.append(_free_cage_step(2700.0))
		r.append(_hop_to("along the bed and up the ramp", 3640.0, 16.0, 960.0))
	else:
		r.append(_hop_to("the wet stepping stones", 3620.0, 20.0))
	r.append(_hop_to("to sluice 1", 3990.0, 8.0))
	if do_deed:
		r.append({"name": "work: open sluice 1 (hold 1.5 s)", "run": 0.0, "hold": true, "done": func(h): return _spot_done(1), "timeout": 5.0})
	if which == "upper":
		r.append(_hop_to("to the step below the mushroom", 4905.0, 12.0))
		r.append({"name": "jump onto the step, land on the mushroom: up onto the branch walk", "run": 0.35, "act": func(h, c, st):
			c.run = 0.35
			if not h.is_on_floor() and h.velocity.y < -600.0 and h.global_position.x > 5100.0:
				c.run = 1.0
			if h.is_on_floor() and h.global_position.y > 800.0 and h.global_position.x > 4930.0 and h.global_position.x < 4970.0:
				c.jump_power = 1.0
				c.jump_dir = 0.35, "done": func(h): return h.is_on_floor() and h.global_position.y < 520.0 and h.global_position.x > 5330.0, "timeout": 8.0})
		r.append(_free_cage_step(5800.0, 8.0))
		r.append({"name": "off the walk's end", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.y > 800.0 and h.global_position.x > 6100.0, "timeout": 8.0})
	r.append(_hop_to("through the curtain and its current", 6720.0, 22.0))
	r.append(_hop_to("across the pond on the leaves (the fish)", 7950.0, 20.0, 940.0))
	r.append(_hop_to("to sluice 2", 8230.0, 8.0))
	if do_deed:
		r.append({"name": "work: open sluice 2 (hold 1.5 s)", "run": 0.0, "hold": true, "done": func(h): return _spot_done(2), "timeout": 5.0})
	r.append(_hop_to("down into the cave and out", 10350.0, 24.0))
	r.append({"name": "run to the gate (Spinroot)", "run": 1.0, "act": func(h, c, st): _hop(h, c), "done": func(h): return h.control == null, "timeout": 30.0})
	return r


func _route_l3b(which: String) -> Array:
	var r := []
	var bank: float = float(level.data.ponds[0][0]) + float(level.data.ponds[0][2]) + 80.0
	r.append(_hop_to("the dry bed: slide, wet rocks, drips", 3000.0 if which in ["lower", "hidden"] else 3300.0, 30.0))
	if which == "upper":
		r.append(_hop_to("to the step", 3330.0, 6.0))
		r.append({"name": "jump onto the step, land on the mushroom: up onto the walk", "run": 0.35, "act": func(h, c, st):
			c.run = 0.35
			if not h.is_on_floor() and h.velocity.y < -600.0 and h.global_position.x > 3400.0:
				c.run = 1.0
			if h.is_on_floor() and h.global_position.y > 940.0 and h.global_position.x > 3325.0 and h.global_position.x < 3355.0:
				c.jump_power = 1.0
				c.jump_dir = 0.35, "done": func(h): return h.is_on_floor() and h.global_position.y < 620.0 and h.global_position.x > 3690.0, "timeout": 8.0})
		r.append({"name": "along the walk and off its end", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.y > 900.0 and h.global_position.x > 4640.0, "timeout": 10.0})
	elif which == "lower" or which == "hidden":
		r.append({"name": "to the pit edge (no hop)", "run": 1.0, "done": func(h): return h.global_position.x > 3790.0, "timeout": 8.0})
		r.append({"name": "off the edge into the pit", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.y > 1250.0, "timeout": 6.0})
		if which == "hidden":
			r.append(_hop_to("along the pit to the moss", 5250.0, 14.0))
			r.append(_free_cage_step(5400.0))
		r.append({"name": "along the pool bed and up the ramp", "run": 1.0, "act": func(h, c, st): _hop(h, c), "done": func(h): return h.is_on_floor() and h.global_position.x > 7020.0 and h.global_position.y < 1000.0, "timeout": 30.0})
	else:
		r.append(_hop_to("over the hole at J1", 4100.0, 10.0, 1000.0))
		r.append(_hop_to("into the cave (Murkling)", 5350.0, 14.0))
		r.append(_free_cage_step(5400.0, 8.0))
		r.append(_hop_to("through the cave", 7000.0, 20.0))
	r.append(_hop_to("across the pool on the leaves (the fish)", bank + 60.0, 24.0, 1000.0))
	r.append(_hop_to("up the rise to the ledge", bank + 1700.0, 18.0))
	if which == "main":
		r.append({"name": "call the fox: it lights the dark ledge", "run": 0.0, "act": func(h, c, st):
			if st > 0.3 and level.companion != null:
				level.companion.command_attack(), "done": func(h):
			for n in root.get_tree().get_nodes_in_group("fox_light"):
				return n.lit
			return false, "timeout": 4.0})
		r.append({"name": "jump up onto the lit ledge", "run": 1.0, "act": func(h, c, st):
			c.run = 1.0 if h.global_position.x < bank + 1800.0 else 0.4
			if h.is_on_floor() and h.global_position.x > bank + 1730.0 and h.global_position.y > 700.0:
				c.jump_power = 1.0
				c.jump_dir = 0.6, "done": func(h): return h.is_on_floor() and h.global_position.y < 650.0, "timeout": 8.0})
		r.append(_free_cage_step(bank + 1950.0, 6.0))
		r.append({"name": "off the ledge", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.y > 780.0 and h.global_position.x > bank + 2200.0, "timeout": 8.0})
	r.append({"name": "run to the gate (Spinroot)", "run": 1.0, "act": func(h, c, st): _hop(h, c), "done": func(h): return h.control == null, "timeout": 40.0})
	return r


## ---- CH01_LV04 (TASK L4): the J1 junction (the pit/step/walk skeleton of tools/gen_common.py) and the glyph marks.
func _j1_steps(r: Array, which: String, J: float) -> void:
	if which == "upper":
		r.append(_hop_to("approach the step", J - 520.0, 40.0))
		r.append({"name": "jump onto the step, land on the mushroom: up onto the walk", "run": 0.35, "act": func(h, c, st):
			c.run = 0.35
			if not h.is_on_floor() and h.velocity.y < -600.0 and h.global_position.x > J - 400.0:
				c.run = 1.0
			if h.is_on_floor() and h.global_position.y > 900.0 and h.global_position.x > J - 520.0 and h.global_position.x < J - 470.0:
				c.jump_power = 1.0
				c.jump_dir = 0.35, "done": func(h): return h.is_on_floor() and h.global_position.y < 620.0 and h.global_position.x > J - 100.0, "timeout": 8.0})
		r.append(_free_cage_step(J + 760.0, 8.0))
		r.append({"name": "off the walk's end", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.y > 900.0 and h.global_position.x > J + 860.0, "timeout": 8.0})
	elif which == "lower" or which == "hidden":
		r.append(_hop_to("approach the pit", J - 800.0, 40.0))
		r.append({"name": "to the pit edge (no hop)", "run": 1.0, "done": func(h): return h.global_position.x > J - 10.0, "timeout": 8.0})
		r.append({"name": "off the edge into the pit", "run": 1.0, "done": func(h): return h.is_on_floor() and h.global_position.y > 1250.0, "timeout": 6.0})
		if which == "hidden":
			r.append(_hop_to("along the pit to the moss", J + 1450.0, 14.0))
			r.append(_free_cage_step(J + 1600.0))
		r.append({"name": "along the pit bed and up the ramp", "run": 1.0, "act": func(h, c, st): _hop(h, c), "done": func(h): return h.is_on_floor() and h.global_position.x > J + 3220.0 and h.global_position.y < 1000.0, "timeout": 30.0})
	else:
		r.append(_hop_to("over the hole at J1", J + 400.0, 40.0, 1000.0))


## a step that jumps OVER a glyph (the deed is skipped: the marks stay dark)
func _skip_glyph(gx: float) -> Dictionary:
	return {"name": "jump over the mark at %d" % int(gx), "run": 1.0, "act": func(h, c, st):
		c.run = 1.0
		if h.is_on_floor() and h.global_position.x > gx - 300.0 and h.global_position.x < gx - 240.0:
			c.jump_power = 1.0
			c.jump_dir = 1.0, "done": func(h): return h.is_on_floor() and h.global_position.x > gx + 160.0, "timeout": 8.0}


## The platforms across a cliff gap / pit (moving roots, falling leaves), left to right.
func _gap_plats(X1: float) -> Array:
	var a := []
	for n in level.get_children():
		if n.has_method("solid_left") and n.position.x > X1 and n.position.x < X1 + 900.0 and n.position.y > 900.0:
			a.append(n)
	a.sort_custom(func(p, q): return p.position.x < q.position.x)
	return a


## Hops the roots/leaves across the gap with TIMING (a root is only used while it will still carry him); a mistimed hop falls onto the thorn
## bed (a heart), the ramp leads out. Without platforms (the grown branch) it just runs across.
func _roots_step(X1: float) -> Dictionary:
	return {"name": "hop across the gap (timed roots / leaves)", "run": 0.0, "act": func(h, c, st):
		var ps := _gap_plats(X1)
		if ps.is_empty() or naive_roots:
			_hop(h, c)
			return
		c.run = 0.0
		if h.global_position.y > 1010.0:
			c.run = 1.0                          # in the pit: out by the ramp
			return
		if not h.is_on_floor():
			return
		var hx: float = h.global_position.x
		var k := 0
		for p in ps:
			if hx > p.position.x - 40.0:
				k += 1
		if k >= ps.size():
			if hx > ps[ps.size() - 1].position.x + 10.0:
				c.run = 1.0
				c.jump_power = 1.0
				c.jump_dir = 1.0
			return
		if fall_test and k >= 1 and level.lives_lost == 0:
			return                                 # stay: it will give way
		var nxt = ps[k]
		var from_ok: bool = (k == 0 and hx > X1 - 100.0) or (k > 0 and hx > ps[k - 1].position.x + 30.0)
		if from_ok and nxt.solid_left() > 0.9:
			c.run = 0.35
			c.jump_power = 1.0
			c.jump_dir = 0.35, "done": func(h): return h.is_on_floor() and h.global_position.x > X1 + 950.0 and h.global_position.y < 1050.0, "timeout": 60.0}


func _route_l4a(which: String) -> Array:
	var r := []
	var J: float = float(level.data.j1)
	r.append(_hop_to("meadow (the Murkling, the stump)", 2700.0, 30.0))
	for gx in [3000.0, 3800.0]:
		if do_deed:
			r.append(_hop_to("to the mark at %d" % int(gx), gx + 200.0, 30.0))
		else:
			r.append(_hop_to("up to the mark at %d" % int(gx), gx - 400.0, 30.0))
			r.append(_skip_glyph(gx))
	if do_deed:
		r.append(_hop_to("on to the third mark", J - 600.0, 30.0))
	else:
		r.append(_hop_to("up to the third mark", J - 1200.0, 30.0))
		r.append(_skip_glyph(J - 800.0))
	_j1_steps(r, which, J)
	r.append(_hop_to("through the tunnel (the long legs, pollen)", J + 5800.0, 90.0))
	r.append({"name": "run to the gate", "run": 1.0, "act": func(h, c, st): _hop(h, c), "done": func(h): return h.control == null, "timeout": 30.0})
	return r


func _route_l4b(which: String) -> Array:
	var r := []
	var J: float = float(level.data.j1)
	var X1: float = float(level.data.x1)
	r.append(_hop_to("to the glyph room", 3450.0, 40.0))
	r.append({"name": "mark 1 (second one along the way)", "run": 1.0, "done": func(h): return h.global_position.x > 4160.0, "timeout": 8.0})
	r.append({"name": "back to mark 2", "run": -1.0, "done": func(h): return h.global_position.x < 3690.0, "timeout": 8.0})
	r.append({"name": "on to mark 3", "run": 1.0, "done": func(h): return h.global_position.x > 4620.0, "timeout": 12.0})
	_j1_steps(r, which, J)
	r.append(_hop_to("the stilt legs, the shield, to the roots", X1 - 120.0, 90.0, 1000.0))
	r.append(_hop_to("to the first root", X1 - 80.0, 30.0))
	r.append(_roots_step(X1))
	r.append(_hop_to("far side to the gate", X1 + 3800.0, 90.0))
	r.append({"name": "run to the gate", "run": 1.0, "act": func(h, c, st): _hop(h, c), "done": func(h): return h.control == null, "timeout": 30.0})
	return r


## ---- CH01_LV05 (TASK L5)
func _route_l5a(which: String) -> Array:
	var r := []
	var J: float = float(level.data.j1)
	r.append(_hop_to("meadow (the Murkling, the Murkmoth) to sluice 1", 3290.0, 40.0))
	if do_deed:
		r.append({"name": "work: open sluice 1 (hold 1.5 s)", "run": 0.0, "hold": true, "done": func(h): return _spot_done(1), "timeout": 5.0})
	_j1_steps(r, which, J)
	r.append(_hop_to("to sluice 2", J + 3170.0, 80.0))
	if do_deed:
		r.append({"name": "work: open sluice 2 (hold 1.5 s)", "run": 0.0, "hold": true, "done": func(h): return _spot_done(2), "timeout": 5.0})
	r.append(_hop_to("to sluice 3 (the Spinroot)", J + 4610.0, 60.0))
	if do_deed:
		r.append({"name": "work: open sluice 3 (hold 1.5 s)", "run": 0.0, "hold": true, "done": func(h): return _spot_done(3), "timeout": 5.0})
	r.append({"name": "run to the gate", "run": 1.0, "act": func(h, c, st): _hop(h, c), "done": func(h): return h.control == null, "timeout": 40.0})
	return r


func _route_l5b(which: String) -> Array:
	var r := []
	var J: float = float(level.data.j1)
	var X1: float = float(level.data.x1)
	_j1_steps(r, which, J)
	r.append(_hop_to("the mud, the moth, the Spinroot, to the cliff gap", X1 - 120.0, 90.0, 1000.0))
	r.append(_hop_to("to the gap's edge", X1 - 80.0, 30.0))
	r.append(_roots_step(X1))
	r.append(_hop_to("the crown wind, to the gate", X1 + 3800.0, 90.0))
	r.append({"name": "run to the gate", "run": 1.0, "act": func(h, c, st): _hop(h, c), "done": func(h): return h.control == null, "timeout": 30.0})
	return r


## ---- CH01_LV06 (TASK L6)
func _route_l6a(which: String) -> Array:
	var r := []
	var J: float = float(level.data.j1)
	r.append(_hop_to("the Murkling, to the thorn bed", 1690.0, 40.0))
	r.append(_hop_to("over the safe stones", 3010.0, 40.0))
	r.append(_hop_to("to the seed's nest", 3590.0, 30.0))
	if do_deed:
		r.append({"name": "work: take the seed (hold)", "run": 0.0, "hold": true, "done": func(h): return _spot_done(1), "timeout": 5.0})
	r.append(_hop_to("the Spinroot downhill, past the marks", J - 600.0, 60.0))
	_j1_steps(r, which, J)
	r.append(_hop_to("to the soft soil", J + 4280.0, 90.0))
	if do_deed:
		r.append({"name": "work: plant the seed (hold)", "run": 0.0, "hold": true, "done": func(h): return _spot_done(2), "timeout": 5.0})
	r.append({"name": "run to the gate", "run": 1.0, "act": func(h, c, st): _hop(h, c), "done": func(h): return h.control == null, "timeout": 40.0})
	return r


func _route_l6b(which: String) -> Array:
	var r := []
	var J: float = float(level.data.j1)
	var X1: float = float(level.data.x1)
	r.append(_hop_to("to the spore marks", 3450.0, 40.0))
	r.append({"name": "mark 1 (second one along the way)", "run": 1.0, "done": func(h): return h.global_position.x > 4160.0, "timeout": 8.0})
	r.append({"name": "on to mark 2", "run": 1.0, "done": func(h): return h.global_position.x > 4610.0, "timeout": 8.0})
	r.append({"name": "back to mark 3", "run": -1.0, "done": func(h): return h.global_position.x < 3690.0, "timeout": 12.0})
	r.append({"name": "forward again", "run": 1.0, "act": func(h, c, st): _hop(h, c), "done": func(h): return h.global_position.x > 4700.0, "timeout": 12.0})
	_j1_steps(r, which, J)
	r.append(_hop_to("the Spinroot, to the cliff gap", X1 - 120.0, 90.0, 1000.0))
	r.append(_hop_to("to the gap's edge", X1 - 80.0, 30.0))
	r.append(_roots_step(X1))
	r.append(_hop_to("far side to the gate", X1 + 3800.0, 90.0))
	r.append({"name": "run to the gate", "run": 1.0, "act": func(h, c, st): _hop(h, c), "done": func(h): return h.control == null, "timeout": 30.0})
	return r


## ---- CH01_LV07 (TASK L7)
func _route_l7a(which: String) -> Array:
	var r := []
	var J: float = float(level.data.j1)
	var X1: float = float(level.data.x1)
	for gx in [2600.0, 3800.0]:
		if do_deed:
			r.append(_hop_to("to the bell at %d" % int(gx), gx + 200.0, 40.0))
		else:
			r.append(_hop_to("up to the bell at %d" % int(gx), gx - 400.0, 40.0))
			r.append(_skip_glyph(gx))
	if do_deed:
		r.append(_hop_to("on to the third bell", J - 600.0, 40.0))
	else:
		r.append(_hop_to("up to the third bell", J - 1200.0, 40.0))
		r.append(_skip_glyph(J - 800.0))
	_j1_steps(r, which, J)
	r.append(_hop_to("the Murklings, to the dry gap", X1 - 120.0, 90.0, 1000.0))
	r.append(_hop_to("to the gap's edge", X1 - 80.0, 30.0))
	r.append(_roots_step(X1))
	r.append(_hop_to("the garden wind, to the gate", X1 + 3800.0, 90.0))
	r.append({"name": "run to the gate", "run": 1.0, "act": func(h, c, st): _hop(h, c), "done": func(h): return h.control == null, "timeout": 30.0})
	return r


func _route_l7b(which: String) -> Array:
	var r := []
	var J: float = float(level.data.j1)
	var X1: float = float(level.data.x1)
	r.append(_hop_to("to the trunks", 3450.0, 40.0))
	r.append({"name": "note 1 (second one along the way)", "run": 1.0, "done": func(h): return h.global_position.x > 4160.0, "timeout": 8.0})
	r.append({"name": "back to note 2", "run": -1.0, "done": func(h): return h.global_position.x < 3690.0, "timeout": 8.0})
	r.append({"name": "on to note 3", "run": 1.0, "done": func(h): return h.global_position.x > 4620.0, "timeout": 12.0})
	_j1_steps(r, which, J)
	r.append(_hop_to("the memory guardians, to the dry gap", X1 - 120.0, 90.0, 1000.0))
	r.append(_hop_to("to the gap's edge", X1 - 80.0, 30.0))
	r.append(_roots_step(X1))
	r.append(_hop_to("far side to the gate", X1 + 3800.0, 90.0))
	r.append({"name": "run to the gate", "run": 1.0, "act": func(h, c, st): _hop(h, c), "done": func(h): return h.control == null, "timeout": 30.0})
	return r


## ---- CH01_LV08 (TASK L8)
func _route_l8a(which: String) -> Array:
	var r := []
	var J: float = float(level.data.j1)
	r.append(_hop_to("the columns, to the song stone", 2290.0, 40.0))
	if do_deed:
		r.append({"name": "work: take the song stone (hold 1.2 s)", "run": 0.0, "hold": true, "done": func(h): return _spot_done(1), "timeout": 5.0})
	_j1_steps(r, which, J)
	r.append(_hop_to("the practice wave, to the altar", J + 5090.0, 90.0))
	if do_deed:
		r.append({"name": "work: the altar (hold 1.5 s)", "run": 0.0, "hold": true, "done": func(h): return _spot_done(2), "timeout": 6.0})
	r.append({"name": "run to the gate", "run": 1.0, "act": func(h, c, st): _hop(h, c), "done": func(h): return h.control == null, "timeout": 40.0})
	return r


func _route_l8b(which: String) -> Array:
	var r := []
	var J: float = float(level.data.j1)
	var X0: float = float(level.data.x1)
	_j1_steps(r, which, J)
	r.append(_hop_to("the mud, the moth, the Spinroot, to the arena", X0 + 220.0, 90.0, 1000.0))
	r.append({"name": "the keeper's field: shelter on the rune platform, touch the song stone when it glows", "run": 0.0, "act": func(h, c, st):
		var k = null
		for n in root.get_tree().get_nodes_in_group("keeper"):
			k = n
		c.run = 0.0
		if k == null or not h.is_on_floor():
			return
		var hx: float = h.global_position.x
		var up: bool = h.global_position.y < 900.0
		if k.state == "open":
			c.run = 1.0 if hx < X0 + 800.0 else 0.0
			return
		if up:
			return
		if hx > X0 + 690.0:
			c.run = -1.0
		elif hx < X0 + 330.0:
			c.run = 1.0
		else:
			c.jump_power = 1.0
			c.jump_dir = 0.0, "done": func(h): return level.boss_freed, "timeout": 150.0})
	r.append({"name": "run to the gate", "run": 1.0, "act": func(h, c, st): _hop(h, c), "done": func(h): return h.control == null, "timeout": 30.0})
	return r


func _cage_near(x: float):
	for n in level.get_children():
		if n.get_script() != null and n.get("opened") != null and absf(n.position.x - x) < 60.0:
			return n
	return null


func _vine_at(x: float):
	for n in level.get_children():
		if n is PathParts.Vine and absf(n.position.x - x) < 40.0:
			return n
	return null


func _freed() -> int:
	var n := 0
	for e in root.get_tree().get_nodes_in_group("enemy"):
		if e.released:
			n += 1
	return n


func _phys() -> void:
	if hero == null or step >= route.size():
		return
	var dt := 1.0 / Engine.physics_ticks_per_second
	t += dt
	step_t += dt
	var s: Dictionary = route[step]
	if step_t == dt:
		if log_on:
			print("[%6.2f] step %d: %s  at (%d, %d)" % [t, step, s.name, hero.global_position.x, hero.global_position.y])
		if s.has("jump"):
			ctl.jump_power = float(s.jump[0])
			ctl.jump_dir = float(s.jump[1])
		if s.has("leap"):
			ctl.leap_to = s.leap
	if log_on and int(t * 4.0) != int((t - dt) * 4.0):
		print("   t=%5.2f pos=(%5d,%5d) v=(%5d,%5d) %s" % [t, hero.global_position.x, hero.global_position.y, hero.velocity.x, hero.velocity.y, hero.state])
	_auto_shoot(dt)
	ctl.run = float(s.get("run", 0.0))
	ctl.holding = bool(s.get("hold", false))
	if s.has("act"):
		(s.act as Callable).call(hero, ctl, step_t)
	if s.has("hold_if"):
		ctl.holding = bool((s.hold_if as Callable).call(hero))

	if (s.done as Callable).call(hero):
		step += 1
		step_t = 0.0
	elif step_t > float(s.get("timeout", 10.0)):
		failures.append("step %d (%s) timed out at (%d, %d), state %s" % [step, s.name, hero.global_position.x, hero.global_position.y, hero.state])
		print("FAIL ", failures[-1])
		step += 1
		step_t = 0.0
	# stuck detector: a full second without moving while the step wants to move
	if absf(hero.global_position.x - last_x) < 4.0 and absf(ctl.run) > 0.5 and hero.is_on_floor():
		stuck_t += dt
		if stuck_t > 1.2:
			failures.append("stuck at (%d, %d) in step %d" % [hero.global_position.x, hero.global_position.y, step])
			print("FAIL ", failures[-1])
			stuck_t = 0.0
	else:
		stuck_t = 0.0
	last_x = hero.global_position.x
	if step >= route.size():
		print("ROUTE DONE at t=%.1f  failures=%d" % [t, failures.size()])
		print("takeoffs: ", takeoff_log)
		print("measured %d frames (%.1f s)" % [hero_px_n, hero_px_n / 60.0])
		print("camera zoom %.2f: hero ~%d px tall on screen; %d takeoffs, %d blind landings, %d frames with the hero off screen, tightest landing margin %d px" % [level.cam.zoom.x, hero_px / maxi(hero_px_n, 1), takeoffs, blind.size(), offscreen_frames, min_margin])
		for o in off_log:
			print("   OFFSCREEN at t=%.1f screen (%d, %d)" % [o[0], o[1].x, o[1].y])
		for b in blind:
			print("   BLIND ", b)
		var opened := 0
		for n in level.get_children():
			if n.get_script() != null and n.get("opened") != null and n.get("level") != null and n.opened:
				opened += 1
		print("cages opened: %d" % opened)
		print("LIVES LOST on route %s: %d  (hits/falls by kind: %s)" % [route_name, level.lives_lost, str(level.hits_by)])
		if max_lives >= 0 and level.lives_lost > max_lives:
			failures.append("lost %d hearts, more than the allowed %d" % [level.lives_lost, max_lives])
			print("FAIL ", failures[-1])
		if fall_test and level.lives_lost < 1:
			failures.append("the fall into the pit cost no heart")
			print("FAIL ", failures[-1])
		for gk in ["glyph_a4", "glyph_b4", "glyph_a5", "glyph_a6", "glyph_b6", "glyph_a7", "glyph_b7"]:
			if level.has_meta(gk) and not level.get_meta(gk).solved and (do_deed or (gk != "glyph_a4" and gk != "glyph_a7")) and not (gk == "glyph_a5" and route_name in ["main", "upper"]):
				failures.append("the glyph puzzle %s was not solved" % gk)
				print("FAIL ", failures[-1])
		var want_cage := {"upper": 10800.0, "hidden": 10400.0}
		if level.level_id == "ch01_l1_a" or level.level_id == "ch01_l2_a":
			want_cage = {"upper": 6100.0, "hidden": 6900.0}
		if level.level_id.begins_with("ch01_l2_b"):
			want_cage = {"upper": 9800.0, "hidden": 9400.0}
		if level.level_id == "ch01_l3_a":
			want_cage = {"upper": 5800.0, "hidden": 2700.0}
		if level.level_id.begins_with("ch01_l4") or level.level_id.begins_with("ch01_l5") or level.level_id.begins_with("ch01_l6") or level.level_id.begins_with("ch01_l7") or level.level_id.begins_with("ch01_l8"):
			var J4: float = float(level.data.j1)
			want_cage = {"upper": J4 + 760.0, "hidden": J4 + 1600.0}
		if level.level_id.begins_with("ch01_l3_b"):
			want_cage = {"hidden": 5400.0, "main": float(level.data.ponds[0][0]) + float(level.data.ponds[0][2]) + 80.0 + 1950.0}
		for k in want_cage:
			if route_name == k:
				var cg = _cage_near(float(want_cage[k]))
				if cg == null or not cg.opened:
					failures.append("the %s route's own cage was not freed" % k)
					print("FAIL ", failures[-1])
		if (level.level_id == "ch01_l1_a" or level.level_id == "ch01_l2_a") and freed_n < enemies_n:
			failures.append("the Murkling was not freed")
			print("FAIL ", failures[-1])
		if level.level_id == "ch01_l2_a" and do_deed and not level.deed_flags.has("bridge_wedges"):
			failures.append("the wedge deed was not done: %s" % str(level.deed_flags))
			print("FAIL ", failures[-1])
		if level.level_id == "ch01_l1_a" and do_deed and not ((level.deed_flags.has("root_bridge") or Deeds.has("root_bridge")) and (level.deed_flags.has("egg_opened") or Deeds.has("egg_opened"))):
			failures.append("the deeds were not both done: %s" % str(level.deed_flags))
			print("FAIL ", failures[-1])
		if level.level_id == "ch01_l3_a" and do_deed and not level.deed_flags.has("water_diverted"):
			failures.append("the sluice deed was not done: %s" % str(level.deed_flags))
			print("FAIL ", failures[-1])
		if level.level_id == "ch01_l4_a" and do_deed and not level.deed_flags.has("glyph_order"):
			failures.append("the glyph deed was not done: %s" % str(level.deed_flags))
			print("FAIL ", failures[-1])
		if level.level_id == "ch01_l5_a" and do_deed and not level.deed_flags.has("sapling_grown"):
			failures.append("the sapling deed was not done: %s" % str(level.deed_flags))
			print("FAIL ", failures[-1])
		if level.level_id == "ch01_l6_a" and do_deed and not level.deed_flags.has("seed_planted"):
			failures.append("the seed deed was not done: %s" % str(level.deed_flags))
			print("FAIL ", failures[-1])
		if level.level_id == "ch01_l7_a" and do_deed and not level.deed_flags.has("lullaby_notes"):
			failures.append("the lullaby deed was not done: %s" % str(level.deed_flags))
			print("FAIL ", failures[-1])
		if level.level_id == "ch01_l8_a" and do_deed and not level.deed_flags.has("song_stone"):
			failures.append("the song-stone deed was not done: %s" % str(level.deed_flags))
			print("FAIL ", failures[-1])
		if level.level_id.begins_with("ch01_l8_b") and not level.boss_freed:
			failures.append("Antlerion was not freed")
			print("FAIL ", failures[-1])
		if level.level_id == "ch01_l4_a" and not do_deed and level.deed_flags.has("glyph_order"):
			failures.append("the glyph deed was done though skipped")
			print("FAIL ", failures[-1])
		if (level.level_id.begins_with("ch01_l1_b") or level.level_id.begins_with("ch01_l2_b") or level.level_id.begins_with("ch01_l3_b") or level.level_id.begins_with("ch01_l4_b") or level.level_id.begins_with("ch01_l5_b") or level.level_id.begins_with("ch01_l6_b") or level.level_id.begins_with("ch01_l7_b") or level.level_id.begins_with("ch01_l8_b")) and OS.get_environment("EXPECT_DEED") != "":
			var want := OS.get_environment("EXPECT_DEED") == "1"
			var dkey := "bridge_wedges" if level.level_id.begins_with("ch01_l2_b") else ("water_diverted" if level.level_id.begins_with("ch01_l3_b") else ("glyph_order" if level.level_id.begins_with("ch01_l4_b") else ("sapling_grown" if level.level_id.begins_with("ch01_l5_b") else ("seed_planted" if level.level_id.begins_with("ch01_l6_b") else ("lullaby_notes" if level.level_id.begins_with("ch01_l7_b") else ("song_stone" if level.level_id.begins_with("ch01_l8_b") else "root_bridge"))))))
			var has_bridge := bool(level.data.get("deeds", {}).get(dkey, true))
			print("deed %s: expected %s, the level shows the bridge: %s" % [dkey, str(want), str(has_bridge)])
			if want != has_bridge:
				failures.append("B does not show the deed's effect")
				print("FAIL ", failures[-1])
		print("shots fired: %d, creatures freed: %d of %d" % [shots_fired, freed_n, enemies_n])
		print("frames per second (real, averaged): %.1f over %d frames" % [fps_sum / maxi(fps_n, 1), fps_n])
		print("level %s: key %s (spot %d), cages freed %d, dew %d" % [level.level_id, level.has_key, level.key_spot, level.freed_cages, level.dew])
		print("rig states seen: ", states_seen.keys())
		print("worst joint step per frame: %.3f rad (%s)" % [worst_joint, worst_joint_at])
		print("worst hair-curl jump: %.2f px, worst scarf jump: %.2f px (%s)" % [worst_hair, worst_scarf, worst_pt_at])
		quit(1 if failures.size() > 0 else 0)


var _dbg_done := false
var route_name := "main"
var do_deed := true
var fall_test := false               ## --fall-test: stands on the first root / leaf until it gives way: the thorn bed must cost a heart and the ramp lead out
var naive_roots := false             ## --naive-roots: hops the moving roots / leaves without timing (falls onto the thorn bed: the damage is measured)
var max_lives := -1                  ## --max-lives=N: the route may lose at most N hearts (TASK_25)
var takeoff_log := []
var _dbg2 := false
var prev_hero := Vector2.ZERO
var shoot_cd := 0.0
var freed_n := 0
var enemies_n := 0
var shots_fired := 0


## The robot shoots the light bow at any creature that is awake and ahead of it (as a player taps on it).
func _auto_shoot(dt: float) -> void:
	shoot_cd = maxf(0.0, shoot_cd - dt)
	if shoot_cd > 0.0 or not hero.ranged:
		return                              # (the grandfather has no bow: the route steps strike by hand)
	for n in root.get_tree().get_nodes_in_group("strikeable"):
		if not (n is Enemy):
			continue
		var d: Vector2 = n.global_position - hero.global_position
		if d.x > 120.0 and d.x < 800.0 and absf(d.y) < 420.0 and hero.vine == null:
			ctl.fire = true                      # the fire button of the HUD (HudV4): the nearest creature ahead
			shoot_cd = 1.1
			shots_fired += 1
			return


func _camera_check() -> void:
	var cam: Camera2D = level.cam
	if cam == null:
		return
	var xf := Transform2D(0.0, Vector2(cam.zoom.x, cam.zoom.y), 0.0, Vector2(640.0, 360.0) - cam.global_position * cam.zoom)
	var fl := hero.is_on_floor() or hero.vine != null
	if hero.global_position.distance_to(prev_hero) > 400.0:
		was_floor = true                       # a respawn is not a jump
		down_seen = true
	prev_hero = hero.global_position
	if was_floor and not fl:
		takeoffs += 1
		takeoff_log.append("%.1f@%d" % [t, hero.global_position.x])
		down_seen = false
	if not fl and not down_seen and hero.velocity.y > 0.0:
		down_seen = true                      # the descent begins: this is the view he lands by
		takeoff_xf = xf
	if not fl and hero.gliding:
		glided = true
	if not was_floor and hero.is_on_floor() and glided:
		glided = false           # a glide steers toward a wide landing: he sees where he is going as the camera follows
	elif not was_floor and hero.is_on_floor():
		var sp: Vector2 = takeoff_xf * hero.global_position
		var m := minf(minf(sp.x, 1280.0 - sp.x), minf(sp.y, 720.0 - sp.y))
		if sp.x < 30.0 or sp.x > 1250.0 or sp.y < 30.0 or sp.y > 690.0:
			blind.append("landing at (%d, %d) not visible at takeoff, screen (%d, %d), t=%.1f" % [hero.global_position.x, hero.global_position.y, sp.x, sp.y, t])
		min_margin = minf(min_margin, m)
	was_floor = fl
	var hp: Vector2 = xf * (hero.global_position + Vector2(0, -80))
	if hp.x < 20.0 or hp.x > 1260.0 or hp.y < 20.0 or hp.y > 700.0:
		offscreen_frames += 1
		if off_log.size() < 6 and (off_log.is_empty() or t - float(off_log[-1][0]) > 0.5):
			off_log.append([t, hp])
	hero_px += 162.0 * cam.zoom.x
	hero_px_n += 1


func _measure() -> void:
	_camera_check()
	var view: HeroView = level.rig
	if view == null or view.rig == null:
		return
	var rig = view.rig
	states_seen[rig.state] = true
	if t < 0.3:
		return                       # the first frames: the puppet settles from its rest pose
	for n in rig.bones:
		var a: float = (rig.bones[n] as Node2D).rotation
		if prev_ang.has(n):
			var d := absf(wrapf(a - float(prev_ang[n]), -PI, PI))
			if d > worst_joint and not rig.is_turning():
				worst_joint = d
				worst_joint_at = "%s t=%.2f %s" % [n, t, rig.state]
		prev_ang[n] = a
	var sc := absf(rig.scale.x)
	if not rig.bones.has("curl_1"):
		return                              # the grandfather: only the joint steps are measured
	var pts := {}
	for i in 4:
		var cn := "curl_%d" % (i + 1)
		var cb: Node2D = rig.bones[cn]
		pts[cn] = (rig.bones["head"] as Node2D).to_local(cb.to_global((rig.scales[cn] as Vector2) * Vector2(100.0, 40.0) - (rig.pivots[cn] as Vector2)))
	for i in [2, 3, 4]:
		pts["s%d" % i] = (rig.bones["neck"] as Node2D).to_local((rig.bones["scarf_%d" % i] as Node2D).global_position)
	for k in pts:
		if prev_pt.has(k) and not rig.is_turning():
			var j: float = ((pts[k] as Vector2) - (prev_pt[k] as Vector2)).length() * sc
			if String(k).begins_with("curl"):
				worst_hair = maxf(worst_hair, j)
			elif j > worst_scarf:
				worst_scarf = j
				worst_pt_at = "%s t=%.2f %s" % [k, t, rig.state]
		prev_pt[k] = pts[k]


var fps_sum := 0.0
var fps_n := 0


func _frame() -> void:
	frame += 1
	if t > 1.0:
		fps_sum += Engine.get_frames_per_second()
		fps_n += 1
	_measure()
	if rec_dir != "":
		var img := root.get_viewport().get_texture().get_image()
		img.save_jpg("%s/f%05d.jpg" % [rec_dir, frame], 0.92)
