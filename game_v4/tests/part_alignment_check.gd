extends Node
## TASK_39 row 4 / rule 25: the parts of the young grandfather's face and hair sit on the head in every pose.
##   godot --headless --path game_v4 res://tests/part_alignment_check.tscn
## For 6 poses (stand, run, jump, fall, work, ouch) x 5 frames each: the eye and mouth patches keep their place on the head (no drift), the ponytail and the strands
## keep theirs when every head state shows the same picture; and, from the pictures, (a) the middle of each eye/mouth patch lies on opaque skin of the head picture,
## (b) the skin colour of every patch rim matches the head skin under it (<= TOL per channel), (c) the patch edge is soft (no hard step of alpha), (d) the
## ponytail's hair colour matches the head's hair.
const TOL := 16.0
var _fails := 0
var _n := 0


func ok(c: bool, w: String) -> void:
	_n += 1
	if not c:
		_fails += 1
	print(("ok   " if c else "FAIL ") + w)


func _img(path: String) -> Image:
	var im := Image.new()
	im.load(ProjectSettings.globalize_path(path))
	im.convert(Image.FORMAT_RGBA8)
	return im


func _skin(c: Color) -> bool:
	return c.a > 0.9 and c.r > 0.66 and c.r > c.g + 0.07


func _rim_vs_head(part: Dictionary, head_img: Image, hs: float, name: String, v: Dictionary) -> void:
	var img := _img(String(v.file))
	var k: float = float(part.scale) / hs
	var tl := Vector2(float(part.at[0]) - float(v.pivot[0]) * k, float(part.at[1]) - float(v.pivot[1]) * k)
	var centre := tl + Vector2(img.get_width(), img.get_height()) * 0.5 * k
	var cx := clampi(int(centre.x), 0, head_img.get_width() - 1)
	var cy := clampi(int(centre.y), 0, head_img.get_height() - 1)
	if name != "mouth_reed":                 # (the reed of v8 pokes out in front of the lips: the picture's middle is in the air by design)
		ok(_skin(head_img.get_pixel(cx, cy)), "%s: its middle lies on the skin of the head picture" % name)
	var dr := PackedFloat32Array()
	var dg := PackedFloat32Array()
	var db := PackedFloat32Array()
	var hard := 0
	for y in range(2, img.get_height() - 2, 2):
		for x in range(2, img.get_width() - 2, 2):
			var a: float = img.get_pixel(x, y).a
			if a > 0.97:
				var inner := true
				for o: Vector2i in [Vector2i(-5, 0), Vector2i(5, 0), Vector2i(0, -5), Vector2i(0, 5)]:
					var q: Vector2i = Vector2i(x, y) + o
					if q.x < 0 or q.y < 0 or q.x >= img.get_width() or q.y >= img.get_height() or img.get_pixel(q.x, q.y).a < 0.5:
						inner = false
				if not inner:
					var hx := clampi(int(tl.x + float(x) * k), 0, head_img.get_width() - 1)
					var hy := clampi(int(tl.y + float(y) * k), 0, head_img.get_height() - 1)
					var hc := head_img.get_pixel(hx, hy)
					if _skin(hc):
						var pc := img.get_pixel(x, y)
						dr.append(absf(hc.r - pc.r) * 255.0)
						dg.append(absf(hc.g - pc.g) * 255.0)
						db.append(absf(hc.b - pc.b) * 255.0)
			# a hard edge: an opaque pixel right beside a fully clear one
			if a > 0.97 and (img.get_pixel(x + 1, y).a < 0.03 or img.get_pixel(x, y + 1).a < 0.03):
				hard += 1
	var m := func(arr: PackedFloat32Array) -> float:
		if arr.is_empty():
			return 0.0
		var s := Array(arr)
		s.sort()
		return float(s[s.size() / 2])
	var mr: float = m.call(dr)
	var mg: float = m.call(dg)
	var mb: float = m.call(db)
	ok(dr.size() > 10 and mr <= TOL and mg <= TOL and mb <= TOL, "%s: the rim skin colour matches the head's (median difference %.0f/%.0f/%.0f, tolerance %d)" % [name, mr, mg, mb, int(TOL)])
	ok(hard <= 3, "%s: its edge is soft (%d hard steps)" % [name, hard])


func _ready() -> void:
	await get_tree().process_frame
	var rig := GrandfatherRig.new()
	add_child(rig)
	rig.set_base_scale(0.2)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rig_grandfather.json"))
	var parts: Dictionary = data.parts
	var head_img := _img(String(parts.head.file))
	var hs := float(parts.head.scale)
	for n in ["eye_open", "eye_half", "eye_closed"]:
		_rim_vs_head(parts.eye, head_img, hs, n, parts.eye.variants[n.trim_prefix("eye_")])
	for n in ["mouth_calm", "mouth_smile", "mouth_talk", "mouth_shout", "mouth_open", "mouth_oh", "mouth_grit", "mouth_puff", "mouth_reed"]:   # (v8: Q97d)
		_rim_vs_head(parts.mouth, head_img, hs, n, parts.mouth.variants[n.trim_prefix("mouth_")])
	# the ponytail's hair vs the head's hair
	var pony_img := _img(String(parts.pony.file))
	var hh := _mean_dark(head_img)
	var ph := _mean_dark(pony_img)
	var dd := Vector3(hh.r - ph.r, hh.g - ph.g, hh.b - ph.b).length() * 255.0
	ok(dd <= 10.0, "the ponytail's hair colour matches the head's (difference %.1f)" % dd)
	# the poses
	var dt := 1.0 / 60.0
	var poses := {
		"stand": {"vel": Vector2.ZERO, "floor": true, "work": 0.0, "ouch": false},
		"run": {"vel": Vector2(430, 0), "floor": true, "work": 0.0, "ouch": false},
		"jump": {"vel": Vector2(200, -600), "floor": false, "work": 0.0, "ouch": false},
		"fall": {"vel": Vector2(150, 500), "floor": false, "work": 0.0, "ouch": false},
		"work": {"vel": Vector2.ZERO, "floor": true, "work": 1.0, "ouch": false},
		"ouch": {"vel": Vector2.ZERO, "floor": true, "work": 0.0, "ouch": true},
	}
	var base := {}
	for n in ["eye", "mouth"]:
		base[n] = (rig.bones[n] as Node2D).position
	var hair0 := {}
	for n in ["pony", "strand_1", "strand_2", "strand_3", "strand_4"]:
		hair0[n] = rig.base_pos[n]
	for p in poses:
		var d: Dictionary = poses[p]
		var worst_patch := 0.0
		var worst_hair := 0.0
		for f in 5:
			for i in 12:
				rig.vel = d.vel
				rig.on_floor = d.floor
				rig.work = d.work
				if d.ouch:
					rig.ouch_t = 0.5
				rig._process(dt)
			for n in ["eye", "mouth"]:
				worst_patch = maxf(worst_patch, ((rig.bones[n] as Node2D).position - (base[n] as Vector2)).length())
			for n in hair0:
				worst_hair = maxf(worst_hair, ((rig.bones[n] as Node2D).position - (hair0[n] as Vector2)).length())
		ok(worst_patch < 0.01, "%s: the eye and the mouth keep their place on the head over 5 frames (drift %.3f)" % [p, worst_patch])
		ok(worst_hair < 0.01 or rig.current["head"] == "tq", "%s: the ponytail and the strands keep their place on the head (drift %.3f, head %s)" % [p, worst_hair, rig.current["head"]])
	await _caps()
	print("\n%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


## Q155 (rule 25): a guardian's placeholder cap SITS on its body: it hangs on the body bone, and its underside lies on the body
## picture's own opaque pixels, in every pose, for both pictures (before and after it is freed).
func _caps() -> void:
	for who in ["en06_spinroot_murk", "en06_spinroot_freed"]:
		var rig := PartRig.new()
		add_child(rig)
		rig.build(who)
		var cap := V6Mush.attach_cap(rig, Color("8a3a5a"))
		var body := rig.bones["body"] as Node2D
		var sp: Sprite2D = null
		for c in body.get_children():
			if c is Sprite2D:
				sp = c
				break
		ok(cap.get_parent() == body, "%s: the cap is part of the body (it moves with it)" % who)
		var img := sp.texture.get_image()
		for pose in [0.0, 0.7, 1.9]:
			body.rotation = sin(pose * 3.0) * 0.1
			body.scale = Vector2(1.0 - 0.02 * pose, 1.0 + 0.03 * pose)
			await get_tree().process_frame
			var on := 0
			var all := 0
			for i in 21:                                      # along the underside of the cap, its middle part
				var x := lerpf(-90.0, 90.0, i / 20.0)
				var u := (190.0 - x) / 380.0
				var q := sp.global_transform.affine_inverse() * (cap.global_transform * Vector2(x, 34.0 * sin(u * PI)))
				all += 1
				if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height() and img.get_pixelv(Vector2i(q)).a > 0.5:
					on += 1
			ok(on >= all / 2, "%s pose %.1f: the cap rests on the body (%d of %d points of its underside on the body's pixels)" % [who, pose, on, all])
		rig.queue_free()


func _mean_dark(im: Image) -> Color:
	var s := Vector3.ZERO
	var c := 0
	for y in range(0, im.get_height(), 2):
		for x in range(0, im.get_width(), 2):
			var p := im.get_pixel(x, y)
			if p.a > 0.8 and (p.r + p.g + p.b) < 1.3:
				s += Vector3(p.r, p.g, p.b)
				c += 1
	return Color(s.x / maxf(c, 1), s.y / maxf(c, 1), s.z / maxf(c, 1))
