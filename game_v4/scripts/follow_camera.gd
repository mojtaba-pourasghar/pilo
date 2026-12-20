extends Camera2D
## Side-scroller camera (docs/45 section 4): the hero sits about 30% from the side he runs from, with a soft
## look-ahead; vertically it follows calmly and settles on the ground level after a landing (no bobbing with every
## jump); a short shake on hard landings.

var hero: HeroBody
var _ahead := 0.0
var _ground_y := 0.0
var _shake := 0.0
## Level camera hints (TASK_08): [[x0, x1, look], ...] - inside, the view shifts by `look` px (down > 0) so a drop
## or a cave below is seen before the hero goes there. Set by the level from its data ("camera_look").
var look_zones: Array = []
var _look := 0.0
var drop := 0.16                    ## the camera looks this share of the view above the ground (the ground sits at 0.5 + drop of the screen)
var focus_y := INF                  ## a world y that must stay in view (the cage's floor while he is above it: TASK_36 row 1)
var ceil_y := INF                   ## a world y that must stay in view BELOW the HUD (the beam the cage hangs from: TASK_37 row 6)
var look_k := 1.0                   ## how strongly the level's look-down hints act
## Q141: a soft show-around (the lever room: all three levers in view at the same zoom, then back). No cut (rule 16):
## the view eases to `_pan_to` and back over `_pan_len` seconds; the hero keeps his controls.
var _pan_to := Vector2.INF
var _pan_t := 0.0
var _pan_len := 0.0
var _base := Vector2.ZERO


## The zoom (TASK_07): 0.85 shows Arsam ~140 px tall on a 720p screen (was 0.58 = ~94 px). The hero stands in the left
## third (look-ahead 0.17 of the view) so about 1000 px of the way ahead is visible. CAM_ZOOM (env) is a test hook.
const ZOOM := 0.85
const AHEAD := 0.17                ## of the view width: the hero sits at 0.5 - AHEAD = 33% from the trailing side


func _ready() -> void:
	var z := ZOOM
	if OS.get_environment("CAM_ZOOM") != "":
		z = float(OS.get_environment("CAM_ZOOM"))
	zoom = Vector2(z, z)
	position_smoothing_enabled = false
	make_current()
	snap()


func snap() -> void:
	if hero:
		_ground_y = hero.global_position.y
		global_position = _target()


func pan(to: Vector2, secs := 2.0) -> void:
	_pan_to = to
	_base = global_position
	_pan_len = maxf(secs, 0.5)
	_pan_t = 0.0


func panning() -> bool:
	return _pan_to != Vector2.INF


func shake(px: float) -> void:
	_shake = maxf(_shake, px)


func _target() -> Vector2:
	var view := get_viewport_rect().size / zoom
	var y := _ground_y - view.y * drop + _look * look_k
	if focus_y != INF:
		y = maxf(y, focus_y - view.y * 0.40)
	elif ceil_y != INF:
		y = minf(y, ceil_y + view.y * 0.5 - 230.0)
	return Vector2(hero.global_position.x + _ahead, y)


func _process(delta: float) -> void:
	if hero == null:
		return
	var view := get_viewport_rect().size / zoom
	# look ahead in the running direction: the hero ends up ~30% from the trailing side
	var want := hero.facing * view.x * AHEAD if absf(hero.velocity.x) > 60.0 else _ahead * 0.98
	_ahead = lerpf(_ahead, want, 1.0 - exp(-delta * 2.2))
	# vertical: follow the ground the hero stands on; in the air only when he leaves the comfortable band
	if hero.climbing:
		# on a vine the view goes up with the climber: he stays in the lower-middle of the screen, never under the HUD
		_ground_y = lerpf(_ground_y, hero.global_position.y + view.y * (drop - 0.08), 1.0 - exp(-delta * 6.0))
	elif hero.swimming:
		# TASK_30: in the water the view looks a little down, so the bed of the pond is seen under the swimmer
		_ground_y = lerpf(_ground_y, hero.global_position.y + view.y * (drop - 0.12), 1.0 - exp(-delta * 4.0))
	elif hero.is_on_floor():
		_ground_y = lerpf(_ground_y, hero.global_position.y, 1.0 - exp(-delta * 5.0))
	else:
		var top := _ground_y - view.y * 0.42
		var bottom := _ground_y + view.y * 0.12
		if hero.global_position.y < top:
			_ground_y += (hero.global_position.y - top) * (1.0 - exp(-delta * 6.0))
		elif hero.global_position.y > bottom:
			_ground_y += (hero.global_position.y - bottom) * (1.0 - exp(-delta * 8.0))
	# falling fast: look down so the landing is seen; rising fast (a wind stream, a bounce): look up
	if not hero.is_on_floor() and not hero.climbing and not hero.swimming:
		_ground_y += clampf(hero.velocity.y, -900.0, 1500.0) * delta * 0.55
	var want_look := 0.0
	for z in look_zones:
		if hero.global_position.x >= float(z[0]) and hero.global_position.x <= float(z[1]):
			want_look = float(z[2])
	_look = lerpf(_look, want_look, 1.0 - exp(-delta * 3.0))
	var goal := _target()
	if _pan_to != Vector2.INF:            # (Q141: follow from the un-panned place, so the look-around is a clean offset on top)
		global_position = _base
	global_position = global_position.lerp(goal, 1.0 - exp(-delta * 7.0))
	# never lose him: the hero always stays inside the middle of the view (between 16% and 86% of its height)
	global_position.y = clampf(global_position.y, hero.global_position.y - view.y * 0.36, hero.global_position.y + view.y * (0.34 if focus_y == INF else 0.42))
	if _pan_to != Vector2.INF:
		_pan_t += delta
		# ease in (30%), hold, ease out (30%): a smooth weight 0..1..0
		var u := _pan_t / _pan_len
		var w := smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(0.7, 1.0, u))
		_base = global_position
		global_position = global_position.lerp(_pan_to, w)
		if _pan_t >= _pan_len:
			_pan_to = Vector2.INF
			global_position = _base
	_shake = maxf(0.0, _shake - delta * 30.0)
	offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
