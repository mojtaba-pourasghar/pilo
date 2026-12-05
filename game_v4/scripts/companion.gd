class_name Companion
extends Node2D
## The companion (docs/47 section 4): Tikkit, the little clock bird, flies beside the hero with a soft delay, flapping.
##   - dew magnet: drops within MAGNET px fly to the hero
##   - guide: when something hidden (a cage, a treasure, the time egg) is near, it flies toward it and glows, then back
##   - strike help: when the hero strikes, it dives at the nearest creature
## Drawn from the painted parts (art/cut/tikkit_parts): 0 body, 1 head happy, 2 head, 3 head sleepy, 5/6 wings, 8 tail.

const MAGNET := 170.0
const GUIDE_RANGE := 620.0

var hero: HeroBody
var level: Node
var _t := 0.0
var _vel := Vector2.ZERO
var _guide: Node2D = null
var _guide_t := 0.0
var _dive: Node2D = null
var _dive_t := 0.0
var _happy := 0.0
## TASK_16 item E: Tikkit is alive. Moods: "calm", "point" (shows the goal), "hidden" (a secret way: light + closer),
## "scared" (hit / fell: trembles, wide eyes), "joy" (a loop, squinting eyes, sparks), "sleepy" (idle: yawn, eyes close,
## slow wings, little z), "light" (a flash toward an enemy). The eyes blink; the clock hands run; the wings flap with
## the speed of the flight; the dial glows.
var mood := "calm"
var _mood_t := 0.0
var _blink := 0.0
var _blink_in := 2.5
var _idle_t := 0.0
var _point_t := 0.0
var _spin := 0.0
var _flash := 0.0
var _flash_at := Vector2.ZERO
var _bubble: PanelContainer
var _bubble_l: Label
var _bubble_t := 0.0
var _last_hero_x := 0.0
var _sparks: Array = []


var _rig: PartRig


func _ready() -> void:
	z_index = 6
	# the painted Tikkit (data/rig_tikkit.json, art/rig/tikkit): a real cut-out rig, the wings flap on their joints
	var r := PartRig.new()
	if r.build("tikkit"):
		_rig = r
		_rig.scale = Vector2.ONE * 0.22
		_rig.position = Vector2(0, 30)
		add_child(_rig)
	if hero:
		global_position = hero.global_position + Vector2(-80, -170)
		hero.struck.connect(_on_struck)
		_last_hero_x = hero.global_position.x
	call_deferred("_hook_enemies")


func _hook_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		e.pushed_hero.connect(func(_p): scare())


func scare() -> void:
	mood = "scared"
	_mood_t = 1.4


## Tikkit says a short line in a bubble over itself (a tutorial / a story line, <= 8 words).
func say(text: String, secs := 3.5) -> void:
	if _bubble == null:
		_bubble = PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.16, 0.14, 0.62)
		sb.border_color = Color(1, 0.9, 0.55, 0.7)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(18)
		sb.content_margin_left = 18
		sb.content_margin_right = 18
		sb.content_margin_top = 6
		sb.content_margin_bottom = 8
		_bubble.add_theme_stylebox_override("panel", sb)
		_bubble_l = Label.new()
		_bubble_l.add_theme_font_size_override("font_size", 21)
		_bubble_l.add_theme_color_override("font_color", Color("fff6dc"))
		_bubble_l.add_theme_constant_override("outline_size", 5)
		_bubble_l.add_theme_color_override("font_outline_color", Color("2a1d12"))
		_bubble.add_child(_bubble_l)
		_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var layer: CanvasLayer = null
		for c in level.get_children():
			if c is CanvasLayer and c.layer == 20:
				layer = c
		(layer if layer != null else level).add_child(_bubble)
	_bubble_l.text = text
	_bubble_t = secs
	_bubble.visible = true


func _update_bubble(delta: float) -> void:
	if _bubble == null:
		return
	_bubble_t -= delta
	if _bubble_t <= 0.0:
		_bubble.visible = false
		return
	_bubble.reset_size()
	var sp: Vector2 = get_viewport().get_canvas_transform() * (global_position + Vector2(0, -90))
	_bubble.position = Vector2(clampf(sp.x - _bubble.size.x * 0.5, 8.0, get_viewport_rect().size.x - _bubble.size.x - 8.0), clampf(sp.y - _bubble.size.y, 110.0, 640.0))
	_bubble.modulate.a = clampf(minf(_bubble_t * 3.0, (3.5 - _bubble_t) * 4.0 + 0.2), 0.0, 1.0)


func _process(delta: float) -> void:
	_t += delta
	_happy = maxf(0.0, _happy - delta)
	_mood_t = maxf(0.0, _mood_t - delta)
	_flash = maxf(0.0, _flash - delta)
	_spin = maxf(0.0, _spin - delta)
	if hero == null:
		return
	# idle -> sleepy; moving wakes it
	var moved := absf(hero.global_position.x - _last_hero_x) > 3.0 or not hero.is_on_floor()
	_last_hero_x = hero.global_position.x
	if moved:
		_idle_t = 0.0
		if mood == "sleepy":
			mood = "calm"
	else:
		_idle_t += delta
		if _idle_t > 6.0 and mood == "calm" and _guide == null:
			mood = "sleepy"
			_mood_t = 99.0
	if mood != "calm" and mood != "sleepy" and _mood_t <= 0.0:
		mood = "calm"
	# the goal: far from the hero if he stands still for a while (it shows the way), else beside him
	_point_t = maxf(0.0, _point_t - delta)
	var goal := hero.global_position + Vector2(-hero.facing * 90.0, -190.0 + sin(_t * 2.2) * 14.0)
	if mood == "sleepy":
		goal = hero.global_position + Vector2(-hero.facing * 60.0, -150.0 + sin(_t * 1.1) * 5.0)
	elif mood == "scared":
		goal = hero.global_position + Vector2(-hero.facing * 40.0, -230.0) + Vector2(sin(_t * 40.0) * 5.0, 0)
	elif mood == "point" and level != null:
		var tg = level.get("gate_node") if level.get("has_key") else level.get("key_node")
		if tg != null and is_instance_valid(tg):
			var dirx := signf((tg as Node2D).global_position.x - hero.global_position.x)
			goal = hero.global_position + Vector2(dirx * 260.0, -210.0 + sin(_t * 3.0) * 12.0)
	# guide toward a hidden thing now and then
	_guide_t -= delta
	if _guide == null and _guide_t <= 0.0:
		_guide_t = 3.0
		for n in get_tree().get_nodes_in_group("hidden"):
			if is_instance_valid(n) and not n.get("found") and n.global_position.distance_to(hero.global_position) < GUIDE_RANGE:
				_guide = n
				_guide_t = 2.2
				break
	if _guide != null:
		if not is_instance_valid(_guide) or _guide.get("found") or _guide_t <= 0.0:
			_guide = null
			_guide_t = 4.0
		else:
			goal = _guide.global_position + Vector2(0, -90 + sin(_t * 6.0) * 10.0)
	if _dive != null:
		_dive_t -= delta
		if not is_instance_valid(_dive) or _dive_t <= 0.0:
			_dive = null
		else:
			goal = _dive.global_position + Vector2(0, -40)
	# springy follow
	var acc := (goal - global_position) * 22.0 - _vel * 6.5
	_vel += acc * delta
	global_position += _vel * delta
	# dew magnet
	for d in get_tree().get_nodes_in_group("dew"):
		if d.global_position.distance_to(hero.global_position + Vector2(0, -70)) < MAGNET:
			d.call("attract", hero)
	# the guide: when the player has not moved on for ~9 s it flies toward the goal (key, then gate) and glows
	if hero.global_position.x > _best_x + 160.0:
		_best_x = hero.global_position.x
		_still_t = 0.0
	else:
		_still_t += delta
	if _still_t > 9.0 and mood == "calm" and _guide == null:
		mood = "point"
		_mood_t = 3.5
		_still_t = 4.0
	if _guide != null and mood == "calm":
		mood = "hidden"
		_mood_t = 0.3
	_update_bubble(delta)
	queue_redraw()


var _best_x := -INF
var _still_t := 0.0


func _on_struck(at: Vector2) -> void:
	var best: Node2D = null
	var bd := 380.0
	for n in get_tree().get_nodes_in_group("strikeable"):
		var d: float = n.global_position.distance_to(at)
		if d < bd:
			best = n
			bd = d
	if best:
		_dive = best
		_dive_t = 0.5
		_happy = 1.2
		mood = "light"
		_mood_t = 0.8
		_flash = 0.45
		_flash_at = best.global_position + Vector2(0, -60)


func cheer() -> void:
	_happy = 1.5
	mood = "joy"
	_mood_t = 1.6
	_spin = 0.9
	for i in 10:
		_sparks.append({"p": Vector2.ZERO, "v": Vector2.from_angle(TAU * float(i) / 10.0) * randf_range(80.0, 160.0), "t": 0.0})


func _animate_rig(delta: float) -> void:
	var face := -1.0 if _vel.x < -30.0 else 1.0
	var sp := clampf(_vel.length() / 600.0, 0.0, 1.0)
	_rig.scale = Vector2(0.22 * face, 0.22)
	var tilt := clampf(_vel.x * 0.0005, -0.25, 0.25)
	if _spin > 0.0:
		tilt += (1.0 - _spin / 0.9) * TAU * face
	_rig.rotation = tilt
	# the wings: slow when sleepy, fast in flight; a little squash with each stroke
	var rate := 7.0 if mood == "sleepy" else 13.0 + 10.0 * sp
	var amp := 0.22 if mood == "sleepy" else 0.5 + 0.2 * sp
	var flap := sin(_t * rate)
	for n in _rig.bones:
		var b: Node2D = _rig.bones[n]
		var rr: float = _rig.rest.get(n, 0.0)
		var sn := String(n)
		if sn.begins_with("wing_l"):
			b.rotation = rr + flap * amp
		elif sn.begins_with("wing_r"):
			b.rotation = rr - flap * amp
		elif n == "tail":
			b.rotation = rr + sin(_t * 5.0) * 0.15
		elif n == "minute_hand":
			b.rotation = _t * 2.0
		elif n == "hour_hand":
			b.rotation = _t * 0.3
	# the face: blinks, wide when scared, squints when happy, closes when sleepy; the brows follow the mood
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink = 0.14
		_blink_in = randf_range(2.0, 4.5)
	_blink = maxf(0.0, _blink - delta)
	var eye_y := 1.0
	var brow_dy := 0.0
	var brow_rot := 0.0
	match mood:
		"sleepy":
			eye_y = 0.18 + 0.12 * (0.5 + 0.5 * sin(_t * 0.9))
			brow_dy = 10.0
		"scared":
			eye_y = 1.25
			brow_dy = -16.0
			brow_rot = 0.3
		"joy":
			eye_y = 0.35
			brow_dy = -8.0
		"point", "hidden", "light":
			eye_y = 1.1
			brow_dy = -10.0
	if _blink > 0.0:
		eye_y = 0.08
	for nm in ["eye_l", "eye_r"]:
		(_rig.bones[nm] as Node2D).scale.y = eye_y
	for nm in ["brow_l", "brow_r"]:
		var bb: Node2D = _rig.bones[nm]
		bb.position.y = float(_rig.base_pos[nm].y) + brow_dy
		bb.rotation = float(_rig.rest.get(nm, 0.0)) + (brow_rot if nm == "brow_l" else -brow_rot)
	_rig.position = Vector2(0, 30 + sin(_t * (3.0 if mood == "sleepy" else 7.0)) * (2.0 if mood == "sleepy" else 4.0))


func _draw() -> void:
	var delta := get_process_delta_time()
	if _rig:
		_animate_rig(delta)
		# the glow of the dial: bigger when it shows the goal or a secret
		var g := 0.0
		match mood:
			"point", "hidden":
				g = 1.0
			"joy", "light":
				g = 0.8
			"calm":
				g = 0.22
		if g > 0.0:
			draw_circle(Vector2(0, -8), (46.0 + sin(_t * 8.0) * 6.0) * (0.6 + g * 0.5), Color(1, 0.9, 0.5, 0.12 + 0.28 * g))
		if mood == "sleepy":
			for i in 3:
				var zt := fmod(_t * 0.6 + float(i) * 0.33, 1.0)
				draw_string(ThemeDB.fallback_font, Vector2(24.0 + zt * 26.0, -40.0 - zt * 60.0), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 + 10 * zt), Color(1, 1, 1, 1.0 - zt))
		if _flash > 0.0:
			var lp := to_local(_flash_at)
			draw_line(Vector2(0, -20), lp, Color(1, 0.95, 0.6, _flash * 1.5), 8.0 * _flash + 2.0)
			draw_circle(lp, 40.0 * (1.0 - _flash) + 20.0, Color(1, 0.95, 0.6, _flash * 1.4))
		for sp in _sparks:
			sp.t += delta
			sp.p += sp.v * delta
			draw_circle(sp.p, 5.0 * maxf(0.0, 1.0 - sp.t / 0.8), Color(1, 0.9, 0.5, maxf(0.0, 1.0 - sp.t / 0.8)))
		_sparks = _sparks.filter(func(q): return q.t < 0.8)
		return
	draw_circle(Vector2(0, 0), 20.0, Color("f6efe0"))
