extends Node2D
## Test scene for the part rigs (TASK_01): a scripted run of Arsam through every state, with a tiny
## physics model standing in for HeroBody (gravity 2300, run 430, jump -840, glide fall cap 150: the numbers
## of prototype_web). It can record frames:
##   godot --path game_v4 res://scenes/rig_test.tscn --fixed-fps 60 -- --record=/tmp/frames --stills=/tmp/stills
## Without --record it just plays. --pivots shows the joints, --tpose holds the rest pose.

const GROUND := 600.0
const GRAVITY := 2300.0
const RUN := 430.0
const JUMP_V := -840.0
const GLIDE_CAP := 150.0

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

## The script of the test: [time, action]
const TIMELINE := [
	[0.0, "idle"], [1.4, "run"], [3.0, "jump"], [3.55, "glide"], [4.55, "release"], [5.9, "stop"],
	[6.7, "left"], [7.0, "jump"], [8.1, "stop"], [8.9, "walk"], [10.2, "stop"],
]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	RenderingServer.set_default_clear_color(Color("a9d3c2"))
	rig = ArsamRig.new()
	add_child(rig)
	rig.set_base_scale(0.3)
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
		rig.scale = Vector2(0.3, 0.3)
		rig.position = Vector2(560, GROUND)
		for n in rig.bones:
			rig.set_angle(n, 0.0)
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
		"jump":
			if on_floor and not jump_pending:
				rig.begin_jump()
		"glide":
			glide_held = true
		"release":
			glide_held = false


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
	if not on_floor:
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
	rig.position = Vector2(560, GROUND + pos_y)
	if args.has("debug") and frame % 30 == 0:
		var lowf := rig.rig_point("boot_f", Vector2(80, 52.0 + ArsamRig.SOLE)).y
		var lowb := rig.rig_point("boot_b", Vector2(80, 52.0 + ArsamRig.SOLE)).y
		print("t=%.2f state=%s low f=%.1f b=%.1f hips=%s scale=%s boot_f_rot=%.2f" % [t, rig.state, lowf, lowb, rig.bones.hips.position, rig.scale, rig.bones.boot_f.rotation])
	label.text = "%s   v=%d  vy=%d" % [rig.state, int(vx), int(vy)]
	queue_redraw()
	_record()


var _done: Array = []


func _record() -> void:
	frame += 1
	if args.has("record") and frame % 2 == 0:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/f%04d.png" % [args.record, frame / 2])
	if args.has("stills") and rig.state != (stills[-1] if stills.size() else "") and t > 0.2:
		stills.append(rig.state)
	if t > 11.0 and args.has("record"):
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
	# the shadow under the feet
	var sh := clampf(1.0 + pos_y / 600.0, 0.4, 1.0)
	draw_set_transform(Vector2(560, GROUND + 6), 0.0, Vector2(1.0, 0.18))
	draw_circle(Vector2.ZERO, 70.0 * sh, Color(0, 0, 0, 0.25 * sh))
