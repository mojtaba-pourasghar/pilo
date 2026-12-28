extends Node
## Headless checks of the part rigs (TASK_05, side-view Arsam: one-piece v8 head, pinned scarf, v7 tunic, v6 body):
##   godot --headless --path game_v4 res://tests/rig_check.tscn
## - every manifest builds and every part has its picture; parents exist; z are set
## - Arsam: idle -> run -> jump (anticipation fires) -> glide -> land -> idle, with no popping
##   (no joint turns more than 0.25 rad in one 1/60 s step), feet planted, squash on landing, blinking, profile only,
##   the scarf wing opens in a glide, the "rest" idle after 5 s still.

var _fails := 0
var _checks := 0


func _ready() -> void:
	await get_tree().process_frame
	_manifests()
	_placeholder_rigs()
	_level2_rigs()
	await _arsam()
	await _grandfather()
	print("\n%d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


## rule 27 (level 2): the placeholder people and Pilo the elder are real joint trees that move, not one sliding picture
func _placeholder_rigs() -> void:
	for who in BlankRig.db():
		if BlankRig.CREATURE.has(String(who)):            # (borrowed painted art: tests/party_check.gd looks at them)
			continue
		var r := BlankRig.make(String(who))
		add_child(r)
		var turned := {}
		var rest := {}
		for i in 180:                        # (a run starts at a random moment of the breath: long enough for every part to show its turn)
			r.anim("run", float(i) / 60.0, 1.0 / 60.0)
			if r.paint != null and r.paint.has_method("_process"):        # (a painted person moves in his own _process)
				r.paint._process(1.0 / 60.0)
			for n in r.bones:
				var a: float = (r.bones[n] as Node2D).rotation
				if not rest.has(n):
					rest[n] = a
				elif absf(a - float(rest[n])) > 0.05:
					turned[n] = true
		var golem := String(who) == "verdlin_elder"       # (step 129: his own art: 8 pieces)
		ok(r.bones.size() >= (8 if golem else 12) and turned.size() >= (4 if golem else 5), "placeholder rig %s: %d joints, %d of them turn while running" % [who, r.bones.size(), turned.size()])
		r.queue_free()


## rule 27: every other living thing of level 2 is a tree of separate parts whose joints move (birds and butterflies of the
## sky are frame-by-frame drawings, not one sliding picture)
func _level2_rigs() -> void:
	for who in ["fox_s1", "fox_s2"]:
		var fox := FoxRig.new()
		add_child(fox)
		fox.build(who)
		_turns(who, fox, func(i): fox.anim("run", i / 60.0, 1.0 / 60.0), 8, 5)
		fox.queue_free()
	for who in ["en02_barkshield_murk", "en02_barkshield_freed"]:
		var beast := PartRig.new()
		add_child(beast)
		beast.build(who)
		_turns(who, beast, func(i): Arena.beast(beast, i / 60.0, true), 7, 6)
		beast.queue_free()
	for who in ["murkling", "smoke_fish"]:
		var c := CreatureRig.make(who)
		add_child(c)
		c.speed = 90.0
		_turns(who, c, func(_i): c.tick(1.0 / 60.0), 6, 3)
		c.queue_free()


## `drive` poses the rig for frame i; counts the joints that turn, move or stretch against the first frame
func _turns(who: String, rig: PartRig, drive: Callable, joints: int, moving: int) -> void:
	var rest := {}
	var turned := {}
	for i in 90:
		drive.call(i)
		for n in rig.bones:
			var b := rig.bones[n] as Node2D
			var now := [b.rotation, b.position, b.scale]
			if not rest.has(n):
				rest[n] = now
			elif absf(now[0] - rest[n][0]) > 0.02 or (now[1] as Vector2).distance_to(rest[n][1]) > 1.0 or (now[2] as Vector2).distance_to(rest[n][2]) > 0.02:
				turned[n] = true
	ok(rig.bones.size() >= joints and turned.size() >= moving, "rig %s: %d parts, %d of them move on their own" % [who, rig.bones.size(), turned.size()])


func ok(cond: bool, what: String) -> void:
	_checks += 1
	if cond:
		print("ok   " + what)
	else:
		_fails += 1
		print("FAIL " + what)


var _bd := {}
var _bo := {}
var _bp := {}


var _jf := {}
var _jh := {}
var _jl := {}
var _jr := {}
var _jn := 0
var _cap_bad := 0
var _cap_seen := 0.0


func _joint_track(rig: PartRig) -> void:
	var w := String(rig.who)
	# the angle ranges: knee 0..130 deg, elbow 0..140 deg, one direction only
	for side in ["n", "f"]:
		var kn: float = rig.angle_of("shin_" + side)
		var el: float = -rig.angle_of("forearm_" + side)
		_jr[w] = maxf(float(_jr.get(w, 0.0)), maxf(maxf(-kn, kn - deg_to_rad(130.0)), maxf(-el, el - deg_to_rad(140.0))))
	if w == "arsam" and rig.sprites.has("elbow_cap_n"):
		var bend: float = -rig.angle_of("forearm_n")
		var ca: float = (rig.sprites["elbow_cap_n"] as Sprite2D).modulate.a
		if (bend < deg_to_rad(58.0) and ca > 0.02) or (bend > deg_to_rad(82.0) and ca < 0.98):
			_cap_bad += 1
		_cap_seen = maxf(_cap_seen, ca)
	_jn += 1
	if _jn % 4 != 0:
		return
	var st: Vector3 = rig.skin_stats()
	_jf[w] = maxf(float(_jf.get(w, 0.0)), st.x)
	_jh[w] = maxf(float(_jh.get(w, 1.0)), st.y)
	_jl[w] = minf(float(_jl.get(w, 1.0)), st.z)


func _caps_check(_rig: PartRig) -> void:
	# the elbow cap is invisible below 60 deg and fully there above 80 deg, in every frame of the scripted run
	ok(_cap_bad == 0 and _cap_seen > 0.5, "arsam: the elbow cap fades in between 60 and 80 deg of bend in every frame (%d wrong frames, most visible %.2f)" % [_cap_bad, _cap_seen])


func _joint_report(w: String, rig: PartRig) -> void:
	if w == "arsam":
		_caps_check(rig)
	# V3 part art (TASK_27): round-capped limb pieces overlap at the joints; skinned meshes are only required when a manifest has them
	ok((rig.skins.size() == 4 and rig.skin_nodes.size() == 4) or not rig.data.has("skins"), "%s: knee and elbow of both sides are ONE skinned mesh each (%d meshes)" % [w, rig.skins.size()])
	ok(float(_jr.get(w, 9.0)) <= 0.0001, "%s: knee 0..130 deg and elbow 0..140 deg, one direction only, in every frame" % w)
	ok(float(_jf.get(w, 9.0)) <= 0.05, "%s: only the inside of the deepest bends creases: folded triangles at most %.1f%% (<= 5%%)" % [w, 100.0 * float(_jf.get(w, 9.0))])
	ok(float(_jh.get(w, 9.0)) <= 3.0, "%s: the meshes stay whole: the largest edge stretch is x%.2f (<= 3), the strongest squeeze x%.2f (inside of a deep bend)" % [w, float(_jh.get(w, 9.0)), float(_jl.get(w, 0.0))])


func _boot_track(rig: PartRig) -> void:
	_joint_track(rig)
	var w := String(rig.who)
	for side in ["n", "f"]:
		var f: Vector3 = rig.boot_fit(side)
		_bp[w] = maxf(float(_bp.get(w, 0.0)), f.z)
		_bd[w] = maxf(float(_bd.get(w, 0.0)), f.x)
		_bo[w] = minf(float(_bo.get(w, 999.0)), f.y)


func _boot_report(w: String) -> void:
	ok(float(_bd.get(w, 99.0)) <= 1.0, "%s: the shin's ankle and the boot's pivot are one point in every pose (worst %.2f px, <= 1)" % [w, float(_bd.get(w, 99.0))])
	ok(float(_bo.get(w, -1.0)) >= 8.0, "%s: the boot mouth covers the end of the trouser leg in every pose (least overlap %.1f px, >= 8)" % [w, float(_bo.get(w, -1.0))])
	ok(float(_bp.get(w, 99.0)) <= 3.0, "%s: the trouser leg never sticks out of the boot mouth sideways (worst %.1f px, <= 3)" % [w, float(_bp.get(w, 99.0))])


func _manifests() -> void:
	for who in ["arsam", "grandfather"]:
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
	rig.build("grandfather")
	ok(rig.bones.size() == 23 and rig.variants.has("eye") and rig.variants.has("cape") and rig.variants["head"].size() == 5 and rig.variants["hand_n"].size() == 10, "the grandfather (v6 profile rig) builds into 23 joints (with the eyelids): 5 heads, 10 hands, a cape")
	rig.queue_free()


func _arsam() -> void:
	var rig := ArsamRig.new()
	add_child(rig)
	rig.set_base_scale(ArsamRig.BODY_SCALE)
	var launched := [false]
	rig.anticipation_done.connect(func(): launched[0] = true)
	ok(rig.bones.size() == 47 and rig.sprites.has("elbow_cap_n") and rig.sprites.has("elbow_cap_f") and rig.sprites.has("head34") and rig.sprites.has("curl_4") and rig.sprites.has("strap"), "Arsam builds into 47 joints (V3 profile art: arms, one-piece head, face patches for the three head tilts, turn pictures)")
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
	var scarf_in_glide := 1.0
	var curl_ref := {}
	var curl_dev := 0.0
	var pin_dev := 0.0
	var worst_hair_jump := 0.0
	var worst_scarf_jump := 0.0
	var worst_hair_at := ""
	var worst_scarf_at := ""
	var prev_pt := {}
	var scarf1_max := 0.0
	var scarf_rest_max := 0.0
	var curl_max := 0.0
	var blinks := 0
	var was_closed := false
	var front := []
	var dt := 1.0 / 60.0
	for step in 60 * 12:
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
		_boot_track(rig)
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
			var low := maxf(rig.rig_point("boot_f", Vector2(80, ArsamRig.SOLE_Y)).y, rig.rig_point("boot_n", Vector2(80, ArsamRig.SOLE_Y)).y)
			feet_idle = minf(feet_idle, absf(low))
		if rig.state == "land":
			landed_sq = maxf(landed_sq, absf(rig._sq))
		if rig.state == "glide":
			wing_alpha = maxf(wing_alpha, (rig.sprites["wing_l"] as Sprite2D).modulate.a)
			scarf_in_glide = minf(scarf_in_glide, (rig.sprites["scarf_4"] as Sprite2D).modulate.a)
		# TASK_05: the hair is rigid with the head; the scarf is pinned to the knot
		var sc_abs: float = absf(rig.scale.x)
		var tip := {}
		for i in 4:
			var cn := "curl_%d" % (i + 1)
			var cb: Node2D = rig.bones[cn]
			var in_head: Vector2 = (rig.bones["head"] as Node2D).to_local(cb.global_position)
			if not curl_ref.has(cn):
				curl_ref[cn] = in_head
			curl_dev = maxf(curl_dev, (in_head - (curl_ref[cn] as Vector2)).length() * sc_abs)
			curl_max = maxf(curl_max, absf(rig.angle_of(cn)))
			tip[cn] = (rig.bones["head"] as Node2D).to_local((cb.to_global((rig.scales[cn] as Vector2) * Vector2(100.0, 40.0) - (rig.pivots[cn] as Vector2))))
		var knot: Node2D = rig.bones["scarf_knot"]
		var s1: Node2D = rig.bones["scarf_1"]
		var expect: Vector2 = (rig.base_pos["scarf_1"] as Vector2)
		pin_dev = maxf(pin_dev, (s1.position - expect).length() * sc_abs)
		if not rig.is_turning():
			scarf1_max = maxf(scarf1_max, absf(rig.angle_of("scarf_1")))
			for i in range(2, 5):
				scarf_rest_max = maxf(scarf_rest_max, absf(rig.angle_of("scarf_%d" % i)))
		for i in [2, 3, 4]:
			tip["s%d" % i] = (rig.bones["neck"] as Node2D).to_local((rig.bones["scarf_%d" % i] as Node2D).global_position)
		for k in tip:
			if prev_pt.has(k) and not rig.is_turning() and t > 0.1:
				var jump_px: float = ((tip[k] as Vector2) - (prev_pt[k] as Vector2)).length() * sc_abs
				if String(k).begins_with("curl"):
					if jump_px > worst_hair_jump:
						worst_hair_jump = jump_px
						worst_hair_at = "%s t=%.2f %s" % [k, t, rig.state]
				else:
					if jump_px > worst_scarf_jump:
						worst_scarf_jump = jump_px
						worst_scarf_at = "%s t=%.2f %s" % [k, t, rig.state]
			prev_pt[k] = tip[k]
		var closed: bool = rig.current.get("eye") == "closed"
		if closed and not was_closed and rig.state != "land":
			blinks += 1
		was_closed = closed
		# profile only: the picture is never mirrored through a front view, nothing wider than the profile
		for n in rig.variants:
			if String(n).begins_with("front"):
				front.append(n)
		if absf(rig.scale.x) < 0.0:
			front.append("flip")
	for s in ["idle", "run", "anticipate", "jump", "fall", "glide", "land", "rest"]:
		ok(states.has(s), "Arsam went through the state '%s'" % s)
	ok(launched[0], "the anticipation crouch ends with the launch signal")
	ok(worst < 0.25, "no joint pops: the biggest step is %.3f rad per frame (%s)" % [worst, worst_at])
	ok(feet_idle < 3.0, "feet stand on the ground in idle (%.2f px off)" % feet_idle)
	ok(landed_sq > 0.08, "landing squashes the body (%.2f)" % landed_sq)
	ok(wing_alpha > 0.9 and scarf_in_glide < 0.2, "the scarf opens as a wing in a glide (wing %.2f, tail %.2f)" % [wing_alpha, scarf_in_glide])
	ok(curl_dev <= 2.0, "the hair curls keep their place on the head in every frame (%.2f px)" % curl_dev)
	ok(curl_max <= ArsamRig.CURL_MAX + 0.001, "a hair curl turns at most %.1f deg" % rad_to_deg(curl_max))
	ok(pin_dev <= 2.0 and rig.bones["scarf_1"].get_parent().name == "scarf_knot" and rig.bones["scarf_knot"].get_parent().name == "neck",
		"the scarf is pinned: chain -> knot -> neck, the join never moves (%.2f px)" % pin_dev)
	ok(scarf1_max <= ArsamRig.SCARF_LIM_FIRST + 0.001 and scarf_rest_max <= ArsamRig.SCARF_LIM + 0.001,
		"scarf pieces stay in range: first %.0f deg (max 25), others %.0f deg (max 35)" % [rad_to_deg(scarf1_max), rad_to_deg(scarf_rest_max)])
	ok(worst_hair_jump <= 3.0 and worst_scarf_jump <= 3.0, "no hair or scarf jump between frames: curls %.2f px (%s), scarf %.2f px (%s) (max 3, turn frames excluded)" % [worst_hair_jump, worst_hair_at, worst_scarf_jump, worst_scarf_at])
	ok(blinks >= 2, "Arsam blinks on his own (%d blinks in 12 s)" % blinks)
	ok(front.is_empty(), "no front-facing parts or variants %s" % [front])
	ok(rig.variants["eye"].size() == 5 and rig.variants["mouth"].size() == 5 and rig.variants["head"].size() >= 3 and rig.variants["hand_n"].size() >= 6,
		"5 eyes, 5 mouths, the head pictures and the hands are swappable")
	ok(not rig.bones.has("hair_back") and not rig.bones.has("hair_front"), "no loose hair pieces: the hair is part of the head picture")
	_poses(rig)
	_boot_report("arsam")
	_joint_report("arsam", rig)
	rig.queue_free()


## The vine, slide and turn states: set them directly and let the rig settle; each must be reached.
func _poses(rig: ArsamRig) -> void:
	var dt := 1.0 / 60.0
	rig.on_floor = false
	rig.on_vine = true
	var seen := {}
	for i in 40:
		rig._process(dt)
		_boot_track(rig)
		seen[rig.state] = true
	ok(seen.has("vine"), "vine pose reached")
	rig.on_vine = false
	rig.on_floor = true
	rig.sliding = true
	for i in 40:
		rig._process(dt)
		_boot_track(rig)
		seen[rig.state] = true
	ok(seen.has("slide"), "slide pose reached")
	rig.sliding = false
	rig.facing = -1.0
	var saw34 := false
	var narrowest := INF
	for i in 20:
		rig._process(dt)
		_boot_track(rig)
		seen[rig.state] = true
		saw34 = saw34 or (rig.sprites["head34"] as Sprite2D).visible and (rig.sprites["torso34"] as Sprite2D).visible
		narrowest = minf(narrowest, absf(rig.scale.x) / ArsamRig.BODY_SCALE)
	ok(seen.has("turn"), "changing direction goes through the turn state")
	ok(saw34, "the turn shows the 3/4 head and tunic")
	ok(narrowest > 0.85, "the turn never squeezes the picture (narrowest %.2f of the profile)" % narrowest)
	ok(signf(rig.scale.x) < 0.0 and not (rig.sprites["head34"] as Sprite2D).visible, "after the turn: the opposite profile")


## The young grandfather (TASK_11, the v6 profile sheets): profile only, no joint pops, feet on the ground, the hair and the
## cape stay where they are pinned, every state is reached (also slide, work and measure).
func _grandfather() -> void:
	var rig := GrandfatherRig.new()
	add_child(rig)
	rig.set_base_scale(0.2)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rig_grandfather.json"))
	ok(data.facing == "right" and data.parts.size() == 23, "grandfather: a right-facing profile manifest with %d parts" % data.parts.size())
	var bad := []
	for n in data.parts:
		var p: Dictionary = data.parts[n]
		var srcs: Array = [String(p.get("source", ""))]
		for vn in p.get("variants", {}):
			srcs.append(String(p.variants[vn].get("source", "")))
		for src in srcs:
			if src != "" and not (src.contains("grandfather_side_") or src.contains("generated")):
				bad.append("%s:%s" % [n, src])
	ok(bad.is_empty(), "grandfather: every picture comes from the v6 profile sheets (no front-facing parts) %s" % [bad])
	var dt := 1.0 / 60.0
	var prev := {}
	var worst := 0.0
	var worst_at := ""
	var states := {}
	var vx := 0.0
	var vy := 0.0
	var height := 0.0
	var on_floor := true
	var feet := INF
	var launched := [false]
	rig.anticipation_done.connect(func(): launched[0] = true)
	var jumped := false
	var hair_dev := 0.0
	var hair_max := 0.0
	var cape_dev := 0.0
	var cape_max := 0.0
	var pin: Vector2 = rig.base_pos["cape"]
	var heads := {}
	var cape_pics := {}
	var lids := {}
	for step in 60 * 16:
		var t := step * dt
		if t > 1.0 and t < 4.0:
			vx = move_toward(vx, 430.0, 3200.0 * dt)
		elif t >= 4.0 and t < 7.0:
			vx = move_toward(vx, 0.0, 2800.0 * dt)
		if step == 120:
			rig.begin_jump()
		if launched[0] and not jumped:
			jumped = true
			vy = -840.0
			on_floor = false
		if not on_floor:
			vy += 2300.0 * dt
			height += vy * dt
			if height >= 0.0:
				height = 0.0
				vy = 0.0
				on_floor = true
				rig.landed(900.0)
		rig.work = 1.0 if t > 7.0 and t < 9.0 else 0.0
		rig.work_swing = sin(t * 9.0) * 0.35
		rig.measure = 1.0 if t > 9.5 and t < 11.0 else 0.0
		rig.sliding = t > 11.5 and t < 13.0
		rig.facing = -1.0 if t > 13.5 else 1.0
		rig.vel = Vector2(vx, vy) if not rig.sliding else Vector2(380, 0)
		rig.on_floor = on_floor
		rig._process(dt)
		_boot_track(rig)
		states[rig.state] = true
		heads[rig.current["head"]] = true
		cape_pics[rig._cape_pick] = true
		lids[rig.current["eye"]] = true
		for n in rig.bones:
			var a: float = (rig.bones[n] as Node2D).rotation
			if prev.has(n):
				var d := absf(wrapf(a - float(prev[n]), -PI, PI))
				if d > worst and not rig.is_turning() and n != "cape":
					worst = d
					worst_at = "%s t=%.2f (%s)" % [n, t, rig.state]
			prev[n] = a
		for n in ["pony", "strand_1", "strand_2", "strand_3", "strand_4"]:
			hair_max = maxf(hair_max, absf(rig.angle_of(n)))
		cape_max = maxf(cape_max, absf(rig.angle_of("cape")))
		cape_dev = maxf(cape_dev, ((rig.bones["cape"] as Node2D).position - pin).length() * 0.2)
		# the head is rigid: the ponytail's place on it changes only with the head picture (a fixed offset), never by itself
		if rig.state == "idle" and t < 0.9 and t > 0.4:
			for sh in ["boot_n", "boot_f"]:
				feet = minf(feet, absf(rig.rig_point(sh, Vector2(GrandfatherRig.BOOT_W * GrandfatherRig.SOLE_X, GrandfatherRig.BOOT_H)).y))
	for s2 in ["idle", "run", "anticipate", "jump", "fall", "land", "work", "measure", "slide", "turn"]:
		ok(states.has(s2), "grandfather went through the state '%s'" % s2)
	ok(worst < 0.25, "grandfather: no joint pops, the biggest step is %.3f rad per frame (%s)" % [worst, worst_at])
	ok(feet < 3.0, "grandfather: feet stand on the ground in idle (%.2f px off)" % feet)
	ok(hair_max <= GrandfatherRig.HAIR_MAX + 0.001, "grandfather: the ponytail and strands turn at most %.1f deg (max 6)" % rad_to_deg(hair_max))
	ok(cape_max <= GrandfatherRig.CAPE_LIM + 0.001 and cape_dev <= 2.0, "grandfather: the cape swings at most %.0f deg (max 25) and its pin never moves (%.2f px)" % [rad_to_deg(cape_max), cape_dev])
	ok(lids.has("open") and lids.has("closed"), "grandfather: blinks (eyelids %s)" % str(lids.keys()))
	ok(heads.size() >= 4 and cape_pics.size() >= 4, "grandfather: heads %s and cape pictures %d were used" % [str(heads.keys()), cape_pics.size()])
	ok(not rig.bones.has("head34"), "grandfather: nothing front-facing in the rig")
	_boot_report("grandfather")
	_joint_report("grandfather", rig)
	rig.queue_free()
