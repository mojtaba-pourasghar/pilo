extends Node
## Headless checks of the part rigs (TASK_01 step 2):
##   godot --headless --path game_v4 res://tests/rig_check.tscn
## - every manifest builds and every part has its picture; parents exist; z are set
## - Arsam: idle -> run -> jump (anticipation fires) -> glide -> land -> idle, with no popping
##   (no joint turns more than 0.35 rad in one 1/60 s step), feet planted, squash on landing, wings in a glide.

var _fails := 0
var _checks := 0


func _ready() -> void:
	await get_tree().process_frame
	_manifests()
	await _arsam()
	print("\n%d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func ok(cond: bool, what: String) -> void:
	_checks += 1
	if cond:
		print("ok   " + what)
	else:
		_fails += 1
		print("FAIL " + what)


func _manifests() -> void:
	for who in ["arsam", "grandfather", "tikkit"]:
		var path := "res://data/rig_%s.json" % who
		ok(FileAccess.file_exists(path), "manifest %s exists" % who)
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var missing := []
		var orphans := []
		for n in data.parts:
			var p: Dictionary = data.parts[n]
			if not ResourceLoader.exists(String(p.file)):
				missing.append(n)
			if p.parent != null and not data.parts.has(p.parent):
				orphans.append(n)
		ok(missing.is_empty(), "%s: every part has its picture %s" % [who, missing])
		ok(orphans.is_empty(), "%s: every parent exists %s" % [who, orphans])
	var rig := PartRig.new()
	add_child(rig)
	ok(rig.build("tikkit") and rig.bones.size() == 17, "Tikkit builds into 17 joints")
	rig.build("grandfather")
	ok(rig.bones.size() == 16, "the grandfather builds into 16 joints")
	rig.queue_free()


func _arsam() -> void:
	var rig := ArsamRig.new()
	add_child(rig)
	rig.set_base_scale(0.3)
	var launched := [false]
	rig.anticipation_done.connect(func(): launched[0] = true)
	ok(rig.bones.size() == 27 and rig.sprites.has("head"), "Arsam builds into 27 joints")
	var prev := {}
	var worst := 0.0
	var worst_at := ""
	var states := {}
	var vx := 0.0
	var vy := 0.0
	var height := 0.0
	var on_floor := true
	var glide := false
	var jumped := false
	var landed_sq := 0.0
	var feet_idle := INF
	var wing_alpha := 0.0
	var dt := 1.0 / 60.0
	for step in 60 * 9:
		var t := step * dt
		if t > 1.0 and t < 4.0:
			vx = move_toward(vx, 430.0, 3200.0 * dt)
		elif t >= 4.0:
			vx = move_toward(vx, 0.0, 2800.0 * dt)
		if is_equal_approx(t, 2.0) or (step == 120):
			rig.begin_jump()
		if launched[0] and not jumped:
			jumped = true
			vy = -840.0
			on_floor = false
		if not on_floor:
			vy += 2300.0 * dt
			glide = t > 2.5 and t < 3.4
			if glide and vy > 150.0:
				vy = 150.0
			height += vy * dt
			if height >= 0.0:
				height = 0.0
				vy = 0.0
				on_floor = true
				glide = false
				rig.landed(900.0)
		rig.vel = Vector2(vx, vy)
		rig.on_floor = on_floor
		rig.gliding = glide
		rig._process(dt)
		states[rig.state] = true
		for n in rig.bones:
			var a: float = (rig.bones[n] as Node2D).rotation
			if prev.has(n):
				var d := absf(wrapf(a - float(prev[n]), -PI, PI))
				if d > worst:
					worst = d
					worst_at = "%s at t=%.2f (%s)" % [n, t, rig.state]
			prev[n] = a
		if rig.state == "idle" and t < 0.9 and t > 0.4:
			var low := maxf(rig.rig_point("boot_f", Vector2(80, 52.0 + ArsamRig.SOLE)).y, rig.rig_point("boot_b", Vector2(80, 52.0 + ArsamRig.SOLE)).y)
			feet_idle = minf(feet_idle, absf(low))
		if rig.state == "land":
			landed_sq = maxf(landed_sq, absf(rig._sq))
		if rig.state == "glide":
			wing_alpha = maxf(wing_alpha, (rig.sprites["wing_f"] as Sprite2D).modulate.a)
	for s in ["idle", "run", "anticipate", "jump", "fall", "glide", "land"]:
		ok(states.has(s), "Arsam went through the state '%s'" % s)
	ok(launched[0], "the anticipation crouch ends with the launch signal")
	ok(worst < 0.35, "no joint pops: the biggest step is %.3f rad per frame (%s)" % [worst, worst_at])
	ok(feet_idle < 3.0, "feet stand on the ground in idle (%.2f px off)" % feet_idle)
	ok(landed_sq > 0.08, "landing squashes the body (%.2f)" % landed_sq)
	ok(wing_alpha > 0.9, "the scarf spreads as wings in a glide (alpha %.2f)" % wing_alpha)
	rig.queue_free()
