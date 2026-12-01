extends Node2D
## Test scene for the part rigs (TASK_01): a scripted run of Arsam through every state, with a tiny
## physics model standing in for HeroBody (gravity 2300, run 430, jump -840, glide fall cap 150: the numbers
## of prototype_web). It can record frames:
##   godot --path game_v4 res://scenes/rig_test.tscn --fixed-fps 60 -- --record=/tmp/frames --stills=/tmp/stills
## Without --record it just plays. --pivots shows the joints, --tpose holds the rest pose,
## --tpose --face=eye,mouth,brow[,head] --zoom=8 shows a face close-up (head = calm | up | down).

var GROUND := 690.0
const GRAVITY := 2300.0
const RUN := 430.0
const JUMP_V := -840.0
const GLIDE_CAP := 85.0

var rig: ArsamRig
var pos_y := 0.0           ## height above the ground (px, up is negative)
var vy := 0.0
var vx := 0.0
var face := 1.0
var scroll := 0.0
var t := 0.0
var on_floor := true
var glide_held := false
var jump_pending := false
var args := {}
var frame := 0
var stills: Array = []
var label: Label
var _target_speed := 0.0
var vine := false
var slide := false
var slope_w := 0.0         ## 0..1: the test slope for the slide
const SLOPE := 0.38        ## rad (~22 deg) downhill to the right
var vine_tex: Texture2D = preload("res://art/props/vine_test.png")   ## kit vine (stand-in for the level vine)
var zoom := 1.0

## The script of the test: [time, action]
const TIMELINE := [
	[0.0, "idle"], [1.8, "run"], [3.4, "jump"], [3.9, "glide"], [5.7, "release"], [6.9, "stop"],
	[7.6, "left"], [8.3, "jump"], [9.4, "stop"], [10.0, "right"], [10.3, "walk"], [11.8, "stop"],
	[12.6, "vine_on"], [14.4, "vine_off"], [15.2, "slide_on"], [16.6, "slide_off"], [17.1, "stop"],
]
const END := 24.0               ## the last 7 s stand still: idle, then the "rest" idle after 5 s


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	RenderingServer.set_default_clear_color(Color("a9d3c2"))
	rig = ArsamRig.new()
	add_child(rig)
	zoom = float(args.get("zoom", "1"))
	rig.set_base_scale(ArsamRig.BODY_SCALE * zoom)
	rig.position = Vector2(560, GROUND)
	rig.show_pivots = args.has("pivots")
	rig.anticipation_done.connect(_launch)
	label = Label.new()
	label.position = Vector2(20, 14)
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color("0c2a2a"))
	add_child(label)
	if args.has("tpose"):
		set_process(false)
		rig.set_process(false)
		rig.scale = Vector2(1, 1) * ArsamRig.BODY_SCALE * zoom
		rig.position = Vector2(560, GROUND)
		for n in rig.bones:
			rig.set_angle(n, 0.0)
		rig._anchor(0.0)
		if args.has("face"):          # --face=eye,mouth,brow : a close-up still of the face pictures
			var f := String(args.face).split(",")
			var hv: String = f[3] if f.size() > 3 else "calm"
			var sfx: String = {"calm": "", "up": "_up", "down": "_dn"}[hv]
			rig.set_variant("head", hv)
			for h in ["", "_up", "_dn"]:
				for n in ["eye", "brow", "mouth"]:
					if rig.bones.has(n + h):
						(rig.bones[n + h] as Node2D).visible = h == sfx
			for n in ["curl_1", "curl_2", "curl_3", "curl_4"]:
				(rig.bones[n] as Node2D).visible = hv == "calm"
			rig.set_variant("eye" + sfx, f[0])
			rig.set_variant("brow" + sfx, f[2])
			if rig.bones.has("mouth" + sfx):
				rig.set_variant("mouth" + sfx, f[1])
			rig.position = Vector2(560, 360.0 + 170.0 * zoom)
			for n in ["wing_c", "wing_l", "wing_r", "torso34", "head34"]:
				(rig.sprites[n] as Sprite2D).visible = false
	if args.has("record"):
		DirAccess.make_dir_recursive_absolute(String(args.record))
	if args.has("stills"):
		DirAccess.make_dir_recursive_absolute(String(args.stills))
	queue_redraw()
	if args.has("shot"):
		_shot.call_deferred()


func _shot() -> void:
	for i in int(args.get("settle", "12")):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(String(args.shot))
	get_tree().quit()


func _launch() -> void:
	vy = JUMP_V
	on_floor = false


func _act(a: String) -> void:
	match a:
		"idle", "stop":
			_target_speed = 0.0
		"run":
			_target_speed = RUN
		"walk":
			_target_speed = 170.0
		"left":
			face = -1.0
			_target_speed = RUN
		"right":
			face = 1.0
			_target_speed = 0.0
		"jump":
			if on_floor and not jump_pending:
				rig.begin_jump()
		"glide":
			glide_held = true
		"release":
			glide_held = false
		"vine_on":
			vine = true
			_target_speed = 0.0
			vx = 0.0
		"vine_off":
			vine = false
			on_floor = false
			vy = -200.0
		"slide_on":
			if on_floor:
				slide = true
				vx = 330.0
				_target_speed = 0.0
		"slide_off":
			slide = false


func _process(delta: float) -> void:
	t += delta
	for e in TIMELINE:
		if t >= e[0] and not (e[0] in _done):
			_done.append(e[0])
			_act(e[1])
	# horizontal: accelerate / brake (inertia)
	var rate := 3200.0 if _target_speed > absf(vx) else 2800.0
	if not on_floor:
		rate = 2400.0
	vx = move_toward(vx, _target_speed * face, rate * delta)
	# vertical
	var was_air := not on_floor
	if vine:
		on_floor = false
		pos_y = lerpf(pos_y, -90.0 * zoom, 0.12)
		vy = 0.0
		vx = 70.0 * sin(t * 2.6)
	elif not on_floor:
		var g := GRAVITY
		vy += g * delta
		if glide_held and vy > 0.0:
			vy = minf(vy, GLIDE_CAP)
		pos_y += vy * delta
		if pos_y >= 0.0:
			pos_y = 0.0
			var impact := vy
			vy = 0.0
			on_floor = true
			rig.landed(impact)
	scroll -= vx * delta
	rig.facing = face
	rig.vel = Vector2(vx, vy)
	rig.on_floor = on_floor
	rig.gliding = glide_held
	rig.on_vine = vine
	rig.sliding = slide
	if slide:
		vx = move_toward(vx, 0.0, 180.0 * delta)
	rig.position = Vector2(560, GROUND + pos_y)
	slope_w = move_toward(slope_w, 1.0 if slide else 0.0, delta * 5.0)
	rig.rotation = SLOPE * smoothstep(0.0, 1.0, slope_w)
	if rig.sliding:
		rig.facing = 1.0
	label.text = "%s   v=%d  vy=%d" % [rig.state, int(vx), int(vy)]
	queue_redraw()
	_record()


var _done: Array = []


func _record() -> void:
	frame += 1
	if args.has("record"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/f%04d.png" % [args.record, frame])
	if args.has("stills") and rig.state != (stills[-1] if stills.size() else "") and t > 0.2:
		stills.append(rig.state)
	if t > END and args.has("record"):
		get_tree().quit()


func _draw() -> void:
	# a painted-ish ground and moving markers so speed is readable
	draw_rect(Rect2(0, GROUND, 1280, 120), Color("5d7a4a"))
	draw_rect(Rect2(0, GROUND, 1280, 10), Color("86a95f"))
	for i in range(-2, 20):
		var x := fposmod(i * 120.0 + scroll, 1400.0) - 60.0
		draw_rect(Rect2(x, GROUND + 28, 46, 7), Color("476138"))
		var tx := fposmod(i * 330.0 + scroll * 0.4, 1800.0) - 200.0
		draw_rect(Rect2(tx, 330, 40, 270), Color(0.43, 0.56, 0.52, 0.7))
		draw_circle(Vector2(tx + 20, 330), 90, Color(0.5, 0.66, 0.58, 0.7))
	if vine:
		# the vine passes through both hands (stand-in for the level's vine)
		var hn := to_local((rig.bones["hand_n"] as Node2D).global_position)
		var hf := to_local((rig.bones["hand_f"] as Node2D).global_position)
		var top := Vector2(hn.x + 40.0 * zoom, -20.0)
		_vine(top, hn)
		_vine(hn, hf)
		_vine(hf, hf + Vector2(-25.0, 150.0) * zoom)
	if slope_w > 0.01:
		# the test slope: the ground tilts under the slide (the rig is rotated by the same angle)
		var a := SLOPE * smoothstep(0.0, 1.0, slope_w)
		var d := Vector2(cos(a), sin(a))
		var o := Vector2(560, GROUND)
		var pts := PackedVector2Array([o - d * 900.0, o + d * 900.0, o + d * 900.0 + Vector2(0, 900), o - d * 900.0 + Vector2(0, 900)])
		draw_colored_polygon(pts, Color(0.55, 0.42, 0.27, slope_w))
		draw_line(o - d * 900.0, o + d * 900.0, Color(0.53, 0.66, 0.37, slope_w), 10.0)
	# the shadow under the feet
	var sh := clampf(1.0 + pos_y / 600.0, 0.4, 1.0)
	draw_set_transform(Vector2(560, GROUND + 6), 0.0, Vector2(1.0, 0.18))
	draw_circle(Vector2.ZERO, 70.0 * sh, Color(0, 0, 0, 0.25 * sh))


func _vine(a: Vector2, b: Vector2) -> void:
	var dir := b - a
	var length := dir.length()
	var w := 30.0 * zoom
	var th := w * vine_tex.get_height() / vine_tex.get_width()
	draw_set_transform(a, dir.angle() - PI / 2.0, Vector2.ONE)
	var y := 0.0
	while y < length:
		var h := minf(th, length - y)
		draw_texture_rect_region(vine_tex, Rect2(-w / 2.0, y, w, h), Rect2(0, 0, vine_tex.get_width(), vine_tex.get_height() * h / th))
		y += th
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
