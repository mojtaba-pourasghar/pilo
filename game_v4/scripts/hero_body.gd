class_name HeroBody
extends CharacterBody2D
## The hero's movement (docs/45 section 4): quick acceleration, a short skid on stopping, variable jump with a floating
## apex, coyote time and jump buffer, glide with the cloak, wall slide and wall jump, leaps toward a tapped point,
## dropping through thin platforms, a strike. Origin = between the feet.

signal landed(speed: float)
signal jumped
signal ammo_empty
signal bumped                      ## something knocked him (a hurt or a shove): the puppet says "ouch"
signal struck(at: Vector2)
signal shot_requested(at: Vector2, target: Node2D)   ## the bow shot (hero_view.gd draws it; the arrow frees the creature)

var invuln := 0.0                 ## seconds of blinking safety after a hurt (TASK_25)
var hurt_t := 0.0                 ## seconds the control is locked after a hurt (the short knock-back)
var mud := 0.0                    ## > 0 while in soft mud / pollen (a Mud sets it every physics frame): 0.65 speed
var mud_k := 0.65                 ## Q157: the speed factor while mud > 0 (a spore cloud with spore_ease is lighter)
var slip := 0.0                   ## > 0 while on a wet rock (a WetRock sets it every physics frame)
const RUN_MAX := 560.0
const ACCEL := 3200.0
const BRAKE := 2800.0
const TURN := 5500.0
const AIR_ACCEL := 2400.0
const JUMP_V := 1080.0
const G_UP := 2600.0
const G_DOWN := 3800.0
const APEX_BAND := 140.0
const FALL_MAX := 1500.0
const GLIDE_FALL := 170.0
const WALL_SLIDE := 220.0
const WALL_KICK := 480.0
const COYOTE := 0.12
const BUFFER := 0.15
const CUT := 0.45
const STRIKE_REACH := 170.0
const BOW_RANGE := 1000.0        ## how far the light arrow is asked to fly (a tap on a creature or cage within this range)
const LAYER_ONEWAY := 2

var control: TouchControl
var power := Callable()            ## step 129: what the power button does for a called companion's body (true = done)
var facing := 1.0
var state := "idle"              ## idle, run, skid, jump, fall, glide, wall, strike
var gliding := false
var on_wall := 0.0               ## -1 / 1: the wall side while sliding
var strike_t := 0.0
var ranged := true               ## Arsam: a tap on a creature shoots the light bow instead of a close strike
const AMMO_MAX := 12.0             ## TASK_37 row 2: the full quiver (the level sets ammo from Economy.arrows(); arrows are spent, no recharge)
var ammo := AMMO_MAX
var bow_busy := false            ## set by the view while a shot is under way
var land_squash := 0.0

## TASK_24 (level 1): set by the objects of scripts/l1/l1.gd
var water_y := INF               ## the surface of the pond he is in (an L1.Water sets it each physics step)
var swimming := false
var climb_x := INF               ## the x of the climbing vine he touches (an L1.Climb sets it each physics step)
var climbing := false
var frozen := false              ## the rescue bubble carries him
var unseen := false              ## a bush or the cloak hides him from the guards
var cloak := false               ## the cloak is spread (the skill button)
var egg := false                 ## he carries the time egg
var pose := ""                   ## a clip an object forces (take, build, joy, blown ...): scripts/l1/pose_view.gd
var climb_v := 0.0
var mantle_t := 0.0             ## just after the top of a vine: the pull over the edge (the puppet shows it)
var surface_y := 0.0             ## the water line of the pond he swims in (for the pose)
const DROWN_EVERY := 2.5           ## seconds between the half hearts lost without air
const BREATH_MAX := 8.0           ## seconds under water (TASK_27 row 8)
var breath := BREATH_MAX
var knock_k := 1.0                 ## TASK_46 (H10): the Shardling perk shortens the knock-back (1.0 = as before)
var air_k := 1.0                   ## TASK_46 (H10): the Brinelet perk makes the air last longer (1.0 = as before)
const REED_LEN := 260.0            ## TASK_39 row 3: the reed is this long: deeper than that (head below the surface) it no longer reaches the air
var reed_ok := false              ## the reed reaches the surface right now
var _reed_warned := false
var blade := false                 ## TASK_40 row 3: the light blade (B): the «ببُر» button swings it (slash)
var slash_t := 0.0                 ## > 0 while the blade swings (the view shows it in his hand and the arc of light)
var pearl := false                 ## TASK_40 row 2: the pearl of light in his hand (A)
var grip_drain := 0.0              ## TASK_40 row 4: > 0 while the octopus holds him: the air runs down this fast, reed or no reed
var reed_out := false             ## TASK_40 row 1: too deep for the reed: he takes it out of his lips (to the belt) and holds his breath
var in_pocket: Node = null         ## TASK_40 row 1: the air pocket under a rock arch his head is in (he breathes there)
var reed := false                 ## TASK_38 row 5: the breathing reed (found on the shore): under water he breathes through it
var _drown_t := 0.0

var _coyote := 0.0
var _buffer := 0.0
var _buffer_power := 1.0
var _leap_vx := INF               ## a leap's fixed air speed until it lands
var _drop_t := 0.0
var _wall_lock := 0.0
var _prev_air_vy := 0.0

## path pieces (docs/45 section 5): a vine he hangs on, a wind stream that lifts him, wall-runs up tree trunks, slides
var vine: Node = null              ## the vine he hangs on (it moves him)
var wind_lift := 0.0               ## upward push of a wind stream this step (set by the stream)
var drift_x := 0.0                 ## TASK_47: a sideways push this step (px/s; a water current), set by a zone each frame
var drift_hold := 0                ## Q145: physics steps it still holds without a fresh one (set with drift_x)
var wind_x := 0.0                  ## TASK_48 (L5 petal wind): a sideways push on land / in the air (px/s), held "wind_hold" steps
var wind_hold := 0
var fall_cap := INF                ## TASK_47: the most he may fall this step (px/s; Perin's glider), set by a zone each frame
var push_x := INF                  ## TASK_47: his sideways speed this step while fall_cap holds him (the glider carries him)
var wallrun_t := 0.0
var _wallrun_used := false
var _vine_cool := 0.0
const WALLRUN_TIME := 0.42
const WALLRUN_V := 640.0
const SLIDE_MAX := 860.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1 | (1 << (LAYER_ONEWAY - 1)) | 8
	floor_snap_length = 18.0
	floor_max_angle = deg_to_rad(46.0)
	floor_constant_speed = true
	var shape := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = 26.0
	cap.height = 150.0
	shape.shape = cap
	shape.position = Vector2(0, -75)
	add_child(shape)
	add_to_group("hero")


func _physics_process(delta: float) -> void:
	var req: Dictionary = control.consume() if control else {"jump": 0.0, "jump_dir": 0.0, "leap": Vector2.INF, "drop": false, "strike": Vector2.INF, "fire": false}
	var run: float = control.run if control else 0.0
	var hold: bool = control.holding if control else false
	if frozen:
		velocity = Vector2.ZERO
		return
	if pose != "":                                      # a scripted moment (taking the egg, building): he stands still
		velocity.x = move_toward(velocity.x, 0.0, BRAKE * delta)
		velocity.y = minf(velocity.y + G_DOWN * delta, FALL_MAX)
		move_and_slide()
		return
	var grounded := is_on_floor()
	_coyote = COYOTE if grounded else maxf(0.0, _coyote - delta)
	_buffer = maxf(0.0, _buffer - delta)
	_wall_lock = maxf(0.0, _wall_lock - delta)
	hurt_t = maxf(0.0, hurt_t - delta)
	if invuln > 0.0:
		invuln = maxf(0.0, invuln - delta)
		modulate.a = 0.35 + 0.65 * absf(sin(invuln * 18.0)) if invuln > 0.0 else 1.0
	elif modulate.a < 1.0:
		modulate.a = 1.0
	strike_t = maxf(0.0, strike_t - delta)
	slash_t = maxf(0.0, slash_t - delta)
	land_squash = maxf(0.0, land_squash - delta * 4.0)
	if _drop_t > 0.0:
		_drop_t -= delta
		if _drop_t <= 0.0:
			set_collision_mask_value(LAYER_ONEWAY, true)

	if float(req.jump) > 0.0:
		_buffer = BUFFER
		_buffer_power = float(req.jump)
		if float(req.jump_dir) != 0.0:
			facing = signf(float(req.jump_dir))
			run = float(req.jump_dir)
	if req.leap != Vector2.INF:
		_leap(req.leap, grounded)
	if bool(req.drop):
		if grounded:
			set_collision_mask_value(LAYER_ONEWAY, false)
			_drop_t = 0.25
			position.y += 2.0
		else:
			velocity.y = maxf(velocity.y, 900.0)
	if req.strike != Vector2.INF:
		_strike(req.strike)
	elif bool(req.fire) and not (power.is_valid() and bool(power.call())):      # (step 129: a called companion's own power first)
		_fire()
	_vine_cool = maxf(0.0, _vine_cool - delta)
	mantle_t = maxf(0.0, mantle_t - delta)

	# swimming (the pond of level 1) and climbing (a hanging vine): their own little movement
	if water_y < INF and global_position.y - 70.0 > water_y - (16.0 if swimming else 0.0) and vine == null:
		_swim(delta, run, req, hold)
		return
	swimming = false
	breath = move_toward(breath, BREATH_MAX, delta * 6.0)
	if climb_x < INF and vine == null and _vine_cool <= 0.0:
		if _climb(delta, run, req, hold):
			return
	climbing = false
	# hanging on a vine: the vine swings him; a flick / tap lets go with the swing's speed (and a boost)
	if vine != null:
		state = "hang"
		if _buffer > 0.0 or req.leap != Vector2.INF or bool(req.drop):
			var v: Vector2 = vine.call("release_velocity")
			vine.call("let_go")
			vine = null
			_vine_cool = 0.35
			_buffer = 0.0
			if not bool(req.drop):
				velocity = v + Vector2(signf(v.x if absf(v.x) > 40.0 else facing) * 120.0, -620.0)
			else:
				velocity = v * 0.5
			facing = signf(velocity.x) if absf(velocity.x) > 20.0 else facing
			state = "jump"
			jumped.emit()
		else:
			vine.call("pump", run, delta)
			global_position = vine.call("grip_point")
			velocity = vine.call("release_velocity")
			if absf(velocity.x) > 30.0:
				facing = signf(velocity.x)
			return

	# horizontal
	if _leap_vx != INF and not grounded:
		velocity.x = move_toward(velocity.x, _leap_vx, AIR_ACCEL * 0.5 * delta)
	else:
		_leap_vx = INF
		var target := run * RUN_MAX * (mud_k if mud > 0.0 else 1.0) * (0.9 if egg else 1.0)      # TASK_32: the egg is in his arms: a little slower
		var rate: float
		if grounded:
			if absf(run) < 0.05:
				rate = BRAKE
			elif signf(target) != signf(velocity.x) and absf(velocity.x) > 40.0:
				rate = TURN
			else:
				rate = ACCEL
		else:
			rate = AIR_ACCEL if absf(run) > 0.05 else AIR_ACCEL * 0.25
		if grounded and slip > 0.0:
			rate *= 0.3                     # wet rock (OB09): quick to start, slow to stop: he slides on
		if _wall_lock <= 0.0 and hurt_t <= 0.0:
			velocity.x = move_toward(velocity.x, target, rate * delta)
	slip = 0.0
	mud = 0.0
	mud_k = 0.65
	if absf(velocity.x) > 30.0:
		facing = signf(velocity.x)

	# wall-run: running hard into a tree trunk carries him up it for a moment (once until he lands again)
	if grounded:
		_wallrun_used = false
	if wallrun_t > 0.0:
		wallrun_t -= delta
		velocity.y = -WALLRUN_V
		if not is_on_wall() or absf(run) < 0.1:
			wallrun_t = 0.0
	elif is_on_wall() and not _smooth_wall() and not _wallrun_used and absf(run) > 0.6 and absf(velocity.x) > 10.0 and signf(run) == -signf(get_wall_normal().x):
		if grounded or velocity.y < 200.0:
			wallrun_t = WALLRUN_TIME
			_wallrun_used = true

	# walls (slide down, jump off)
	on_wall = 0.0
	if not grounded and is_on_wall() and velocity.y > 0.0 and not _smooth_wall():
		var n := get_wall_normal()
		if absf(run) > 0.1 and signf(run) == -signf(n.x):
			on_wall = -signf(n.x)
			velocity.y = minf(velocity.y, WALL_SLIDE)

	# jumping
	if _buffer > 0.0:
		if _coyote > 0.0:
			_do_jump(_buffer_power)
		elif on_wall != 0.0:
			_do_jump(1.0)
			velocity.x = -on_wall * WALL_KICK
			facing = -on_wall
			_wall_lock = 0.16
	# gravity: lighter going up, a floating apex, heavy falling; the cloak glides while the finger stays down
	var g := G_UP if velocity.y < 0.0 else G_DOWN
	if absf(velocity.y) < APEX_BAND and not grounded:
		g *= 0.5
	if wallrun_t <= 0.0:
		velocity.y += g * delta
	# a wind stream: lifts strongly while gliding, a little otherwise
	if wind_lift > 0.0 and not grounded:
		velocity.y -= wind_lift * (1.0 if hold else 0.45) * delta
		velocity.y = maxf(velocity.y, -720.0)
	wind_lift = 0.0
	gliding = not grounded and (velocity.y > 0.0 or wind_lift > 0.0) and hold and on_wall == 0.0 and wallrun_t <= 0.0
	if gliding:
		velocity.y = minf(velocity.y, GLIDE_FALL)
	# steep ground: he slides down it, faster than running (the slide slopes of the paths)
	if grounded and get_floor_angle() > deg_to_rad(24.0):
		var down := signf(get_floor_normal().x)
		if absf(run) < 0.05 or signf(run) == down:
			velocity.x = move_toward(velocity.x, down * SLIDE_MAX, 2600.0 * delta)
	velocity.y = minf(velocity.y, FALL_MAX)
	if fall_cap < INF and not grounded:
		velocity.y = minf(velocity.y, fall_cap)
		if push_x < INF:
			velocity.x = push_x
	fall_cap = INF
	push_x = INF

	water_y = INF
	climb_x = INF
	var was_air := not grounded
	_prev_air_vy = velocity.y
	var wind := wind_x if wind_hold > 0 else 0.0
	wind_hold -= 1
	velocity.x += wind                     # (the gust carries him on top of his own run; taken off again after the move)
	move_and_slide()
	velocity.x -= wind
	if was_air and is_on_floor():
		_leap_vx = INF
		land_squash = clampf(_prev_air_vy / 1400.0, 0.15, 1.0)
		landed.emit(_prev_air_vy)
	_update_state(run)


## the wall he touches gives no grip (a closed way, a guardian): it is neither run up nor kicked off, so it is never got over
func _smooth_wall() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var other := c.get_collider()
		if absf(c.get_normal().x) > 0.7 and other != null and other.has_meta("no_climb"):
			return true
	return false


## Releasing the finger early cuts the jump (variable height).
func _input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch and not event.pressed) or (event is InputEventKey and not event.pressed and event.keycode in [KEY_SPACE, KEY_UP]):
		if velocity.y < -200.0 and state == "jump" and _leap_vx == INF:
			velocity.y *= CUT


func _do_jump(power: float) -> void:
	velocity.y = -JUMP_V * lerpf(0.7, 1.0, power) * (0.94 if egg else 1.0)   # (and a shorter jump)
	_buffer = 0.0
	_coyote = 0.0
	state = "jump"
	jumped.emit()


## A leap to a tapped point: the arc is high enough to reach it (as far as a jump can) and lands on it.
func _leap(target: Vector2, grounded: bool) -> void:
	if not grounded and _coyote <= 0.0:
		# in the air: only turn toward it
		_leap_vx = clampf((target.x - global_position.x) * 1.6, -RUN_MAX * 1.1, RUN_MAX * 1.1)
		return
	var h := maxf(global_position.y - target.y, 40.0) + 50.0
	var vy := minf(sqrt(2.0 * G_UP * h * 0.82), JUMP_V)
	var t_up := vy / G_UP
	var apex := vy * vy / (2.0 * G_UP)
	var down := maxf(apex - (global_position.y - target.y), 10.0)
	var t := t_up + sqrt(2.0 * down / G_DOWN)
	var dx := target.x - global_position.x
	_leap_vx = clampf(dx / maxf(t, 0.25), -RUN_MAX * 1.1, RUN_MAX * 1.1)
	velocity.y = -vy
	velocity.x = _leap_vx * 0.8
	facing = signf(dx) if absf(dx) > 4.0 else facing
	_coyote = 0.0
	state = "jump"
	jumped.emit()


## Is there something to strike near this world point? (the touch control asks before leaping there)
func strike_target(world: Vector2) -> bool:
	var reach := BOW_RANGE if ranged else STRIKE_REACH * 2.2
	for n in get_tree().get_nodes_in_group("strikeable"):
		var c: Vector2 = n.hit_center() if n.has_method("hit_center") else n.global_position       # a finger taps what it SEES (the middle of the thing)
		if (c.distance_to(world) < 110.0 or n.global_position.distance_to(world) < 90.0) and n.global_position.distance_to(global_position + Vector2(0, -60)) < reach:
			return true
	return false


## The fire button: the nearest creature or cage ahead (the facing side, up to the bow's range) is the target; with none the
## arrow flies straight ahead (Arsam) / the hammer swings once (the grandfather).
func _fire() -> void:
	var best: Node2D = null
	var bd := INF
	var reach := BOW_RANGE if ranged else STRIKE_REACH * 1.4
	# TASK_38 row 9: a thing he can turn by hand (a mirror) right beside him: the hand, not an arrow (arrows are scarce)
	for n in get_tree().get_nodes_in_group("strikeable"):
		if n.has_method("by_hand") and absf(n.global_position.x - global_position.x) < 150.0 and absf(n.global_position.y - global_position.y) < 120.0:
			facing = signf(n.global_position.x - global_position.x) if absf(n.global_position.x - global_position.x) > 4.0 else facing
			strike_t = 0.3
			n.hit(self)
			return
	for n in get_tree().get_nodes_in_group("strikeable"):
		if n is Enemy and n.released:
			continue
		var d: Vector2 = n.global_position - global_position
		if d.x * facing < -60.0 or absf(d.y) > 460.0 or d.length() > reach:
			continue
		if d.length() < bd:
			bd = d.length()
			best = n
	if best != null:
		_strike(best.hit_center() if best.has_method("hit_center") else best.global_position + Vector2(0, -60))
	elif ranged:
		_strike(global_position + Vector2(facing * 700.0, -80.0))
	else:
		strike_t = 0.32
		struck.emit(global_position + Vector2(facing * 90.0, -60.0))
		if is_on_floor():                                    # Q100: the hammer meets the ground ahead: a small hit and dust
			HammerHit.spawn(get_parent(), global_position + Vector2(facing * 95.0, -8.0), 0)


func _strike(at: Vector2) -> void:
	facing = signf(at.x - global_position.x) if absf(at.x - global_position.x) > 4.0 else facing
	var hand_n: Node = null                                     # a tap on a mirror / lamp he stands beside: his hand does it (the nearest to the tap)
	var hand_d := 130.0
	for n in get_tree().get_nodes_in_group("strikeable"):
		if n.has_method("by_hand") and absf(n.global_position.x - global_position.x) < 150.0 and absf(n.global_position.y - global_position.y) < 120.0:
			var dd: float = (n.hit_center() as Vector2).distance_to(at)
			if dd < hand_d:
				hand_d = dd
				hand_n = n
	if hand_n != null:
		strike_t = 0.3
		hand_n.hit(self)
		return
	if ranged:
		if ammo < 1.0 or bow_busy:
			if ammo < 1.0:
				ammo_empty.emit()
			return
		ammo -= 1.0
		# the light bow: the nearest creature near the tapped point, within range
		var tgt: Node2D = null
		var bd := 140.0
		for n in get_tree().get_nodes_in_group("strikeable"):
			var d: float = n.global_position.distance_to(at)
			if d < bd and n.global_position.distance_to(global_position + Vector2(0, -60)) < BOW_RANGE:
				tgt = n
				bd = d
		var aim := at if tgt == null else tgt.global_position + Vector2(0, -50)
		if tgt == null:
			aim = global_position + Vector2(0, -90) + (at - global_position - Vector2(0, -90)).normalized() * 900.0
		shot_requested.emit(aim, tgt)
		return
	strike_t = 0.32
	struck.emit(at)
	var best: Node2D = null
	var best_d := INF
	for n in get_tree().get_nodes_in_group("strikeable"):
		var d: float = n.global_position.distance_to(global_position + Vector2(facing * 60.0, -60))
		if d < STRIKE_REACH and d < best_d:
			best = n
			best_d = d
	if best == null:
		# out of reach: dash a little toward it
		velocity.x = facing * RUN_MAX * 1.2
		return
	best.hit(self)


## TASK_40 row 3: the «ببُر» button. One swing of the light blade ahead of him (0.32 s); whatever is cuttable within its reach
## (the group l1_bladeable: the mist rings of the octopus' arm) takes it. Returns whether something was cut.
const SLASH_TIME := 0.32
const SLASH_REACH := 150.0
func slash() -> bool:
	if not blade or slash_t > 0.0:
		return false
	slash_t = SLASH_TIME
	Snd.play("blade", -4.0, randf_range(0.95, 1.08))
	var at := global_position + Vector2(0.0, -70.0)          # (the swing reaches all round his chest: the rings of an arm may lie on either side)
	var best: Node2D = null
	var bd := SLASH_REACH + 20.0
	for n in get_tree().get_nodes_in_group("l1_bladeable"):
		var c: Vector2 = n.call("blade_center") if n.has_method("blade_center") else (n as Node2D).global_position
		var dd := c.distance_to(at)
		if dd < bd:
			bd = dd
			best = n
	if best != null:
		if absf(best.global_position.x - global_position.x) > 4.0:
			facing = signf(best.global_position.x - global_position.x)
		return bool(best.call("blade_hit", self))
	return false


## A bounce mushroom / flower throws him up.
func bounce(power: float) -> void:
	velocity.y = -power
	_coyote = 0.0
	_wallrun_used = false
	state = "jump"
	jumped.emit()


## A vine asks whether he can take it (in the air, not just let go).
func can_grab() -> bool:
	return vine == null and _vine_cool <= 0.0 and not is_on_floor()


func _update_state(run: float) -> void:
	if strike_t > 0.0:
		state = "strike"
	elif wallrun_t > 0.0:
		state = "wallrun"
	elif is_on_floor() and get_floor_angle() > deg_to_rad(24.0) and absf(velocity.x) > 300.0:
		state = "slide"
	elif is_on_floor():
		if absf(velocity.x) < 30.0:
			state = "idle"
		elif absf(run) < 0.05 or signf(run) != signf(velocity.x):
			state = "skid"
		else:
			state = "run"
	elif on_wall != 0.0:
		state = "wall"
	elif gliding:
		state = "glide"
	elif velocity.y < 0.0:
		state = "jump"
	else:
		state = "fall"


## The reaction to a hurt (no blood, ages 8-15): a short knock-back away from the danger, the control locked for 0.3 s, then 1.5 s of
## blinking safety (set by Level.hurt).
func hurt_knock(dir_x: float) -> void:
	velocity = Vector2(dir_x * 430.0, -380.0) * knock_k
	hurt_t = 0.3
	_leap_vx = INF
	bumped.emit()



## --- TASK_24: swimming and climbing ------------------------------------------------------------------------------
## In the pond: he sinks slowly, a flick up is a stroke up, a flick down / a tap below dives, a finger resting on the screen floats him up;
## against a bank at the surface a push toward it hops him out. Sideways at 0.6 of the run speed.
func _swim(delta: float, run: float, req: Dictionary, hold: bool) -> void:
	swimming = true
	climbing = false
	surface_y = water_y
	var target := run * RUN_MAX * 0.6
	velocity.x = move_toward(velocity.x, target, 1800.0 * delta)
	if absf(velocity.x) > 30.0:
		facing = signf(velocity.x)
	if float(req.jump) > 0.0:
		velocity.y = -680.0 if global_position.y - 70.0 - water_y > 20.0 else -950.0      # a stroke at the surface leaps out of the water
		_buffer = 0.0
	if bool(req.drop):
		velocity.y = 520.0
	if req.leap != Vector2.INF:
		velocity.y = -420.0 if req.leap.y < global_position.y else 420.0
		facing = signf(req.leap.x - global_position.x) if absf(req.leap.x - global_position.x) > 4.0 else facing
		velocity.x = signf(req.leap.x - global_position.x) * RUN_MAX * 0.6
	# a resting finger floats him up and then he LIES on the surface (a soft hold at 6 px, no popping in and out of the water)
	var want := clampf((6.0 - (global_position.y - 70.0 - water_y)) * 5.0, -170.0, 70.0) if hold else 70.0
	velocity.y = move_toward(velocity.y, want, 1100.0 * delta)
	var depth := global_position.y - 70.0 - water_y
	if is_on_wall() and absf(run) > 0.3 and depth < 190.0 and signf(run) == -signf(get_wall_normal().x):
		velocity.y = -1150.0
		velocity.x = run * 380.0
		_wallrun_used = true                  # (no wall-run up the bank: the hop carries him over its edge)
		wallrun_t = 0.0
	water_y = INF
	climb_x = INF
	var drift := drift_x                      # a current (TASK_47): it carries him while it lasts (on top of his own stroke)
	drift_hold -= 1                           # (Q145: the zone refreshes it once a frame; it holds over a second physics step)
	if drift_hold <= 0:
		drift_x = 0.0
	velocity.x += drift
	move_and_slide()
	velocity.x -= drift
	state = "swim"
	# the breath: the head under the surface uses it up; at the surface it comes back at once; empty = the rescue bubble
	in_pocket = null
	for pk in get_tree().get_nodes_in_group("l1_airpocket"):
		if pk.call("holds", global_position + Vector2(0, -70.0)):     # (the head, as for the depth below)
			in_pocket = pk
	if depth > 55.0:
		reed_ok = reed and depth <= REED_LEN
		reed_out = reed and not reed_ok          # (the reed no longer reaches: out of the lips, to the belt; the air from now on is counted)
		if reed and not reed_ok and not _reed_warned:
			_reed_warned = true                  # (too deep for it: "the reed is out, the air runs down")
			if get_parent() != null and get_parent().has_method("reed_short"):
				get_parent().call("reed_short")
		if reed_ok and grip_drain <= 0.0:
			breath = BREATH_MAX                  # (the reed reaches the surface: he breathes freely)
			_drown_t = 0.0
		elif in_pocket != null and grip_drain <= 0.0:
			breath = minf(BREATH_MAX, breath + float(in_pocket.call("breathe", delta)))     # (a gulp of the air under the arch)
			_drown_t = 0.0
		else:
			var was := breath
			breath = maxf(0.0, breath - delta * maxf(1.0, grip_drain) / air_k)
			if was > 0.0 and breath <= 0.0:
				_drown_t = 1.0                   # (out of air: the first sting comes after a second, then every 2.5 s)
				if get_parent() != null and get_parent().has_method("drown_warn"):
					get_parent().call("drown_warn")
			elif breath <= 0.0:
				_drown_t -= delta
				if _drown_t <= 0.0:
					_drown_t = DROWN_EVERY
					if get_parent() != null and get_parent().has_method("drown_hit"):
						get_parent().call("drown_hit")
	else:
		reed_ok = reed
		reed_out = false
		_reed_warned = false
		_drown_t = 0.0
		breath = move_toward(breath, BREATH_MAX, delta * 6.0)


const MANTLE_TIME := 0.34
## The top of a vine that leads somewhere: he swings off onto the ledge beside it (no hanging stuck at the top).
func vine_top_hop(dir: float) -> void:
	climbing = false
	mantle_t = MANTLE_TIME
	climb_x = INF
	_vine_cool = 0.6
	velocity = Vector2(dir * 400.0, -820.0)
	facing = dir
	state = "jump"
	jumped.emit()


## Climbing a hanging vine: while a finger rests on the screen he climbs up it (260 px/s), otherwise he slides down slowly (110 px/s);
## a flick up jumps off, rubbing sideways pulls him off the vine (a push of the run).
func _climb(delta: float, run: float, req: Dictionary, hold: bool) -> bool:
	if not climbing:
		# only a touch in the air or a finger held toward it starts a climb (no catching while running along the ground)
		if is_on_floor() and not hold:
			return false
		if absf(run) > 0.7 and is_on_floor():
			return false
	climbing = true
	global_position.x = lerpf(global_position.x, climb_x, 1.0 - exp(-18.0 * delta))
	var want := -260.0 if hold else 110.0
	climb_v = move_toward(climb_v, want, 1600.0 * delta)
	velocity = Vector2(0.0, climb_v)
	if float(req.jump) > 0.0 or req.leap != Vector2.INF:
		climbing = false
		var dir := signf(float(req.jump_dir)) if float(req.jump_dir) != 0.0 else (facing if absf(run) < 0.1 else signf(run))
		velocity = Vector2(dir * 380.0, -760.0)
		facing = dir
		_vine_cool = 0.3
		state = "jump"
		jumped.emit()
		climb_x = INF
		return true
	move_and_slide()
	state = "climb"
	climb_x = INF
	if is_on_floor() and climb_v > 0.0:
		climbing = false
	return true
