class_name Companion
extends Node2D
## The companion: the fox cub "پیلو" (companion_fox, TASK_19; three stages in data/companion_fox.json, drawn by FoxRig).
## It runs beside the hero on the ground (idle / walk / run / jump / fall), is sent at the nearest creature by the companion
## button (attack: it runs there, bites/butts with the attack animation, the creature or cage is FREED), is happy at rewards
## (happy), startled by a push (hit). It also pulls dew in (magnet) and speaks in a short bubble. Stage 1 is the cub; stage 2/3
## change the look (wings, crown) and the power (range, cooldown, 2 hits) - unlocked by finishing levels (Flow progress).
## Compatibility with the old companion API: mood, _mood_t, say(), cheer(), scare(), visible.

const MAGNET := 170.0
const ELDER_SIZE := 0.86
const ELDER_TINT := Color(0.46, 0.38, 0.44)
const MIN_CUB_SCALE := 0.083           ## Q134: the cub is never under 80 px on the screen (at the level zoom 1.22)
const ARENA_CUB_SCALE := 0.1           ## ... and in the arena (its own units, times the perspective)
const ELDER_FORM2 := 1.35              ## TASK_48 (L5-A): the elder cub's form 2 (its evolution 2, the gift of the L5 entry card) is this
const ELDER_FORM3 := 2.1          ## TASK_51: the third evolution (L8-A's gift), NEEDS_OWNER_APPROVAL
                                       ## much bigger and HEAVY (turns L5-A's water wheel); ✦ takes it back to form 1 (SMALL)
var hero: HeroBody
var level: Node
var stage := 1
var mood := "calm"                    ## kept for callers; the fox itself uses `act`
var _mood_t := 0.0
var act := "follow"                   ## follow | attack | happy | hurt
var _act_t := 0.0
var _target: Node2D = null
var _hits_left := 1
var _atk_hit_done := false
var cooldown := 0.0
var _rig: Node2D                     ## FoxRig (Pilo) or the placeholder BlankRig (the elder Pilo of the old world)
var kind_id := "pilo"                 ## "pilo" (the new world) or "pilo_elder" (the old world's)
var _below_t := 0.0
var order_stay := false               ## TASK_45: "بمان": it waits where it is (a weight plate) until "بیا"
var waiting := false                  ## the hero is in the water: it sits on the bank (Q132 6)
var _dry := Vector2.INF               ## the last place the hero stood on dry ground
var _cfg := {}
var _vel := Vector2.ZERO
var _t := 0.0
var _phase := 0.0
var _face := 1.0
var _bubble: PanelContainer
var _bubble_l: Label
var _bubble_t := 0.0
var _anim := "idle"
var _anim_t := 0.0


static func stage_for_progress() -> int:
	var env := OS.get_environment("FOX_STAGE")
	if env != "":
		return clampi(int(env), 1, 3)
	return maxi(1, Inventory.stage("pilo"))           # V6: stage 2 is the gift after L2B, stage 3 after L8B, or bought


func _ready() -> void:
	z_index = 6
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/companion_fox.json"))
	stage = stage_for_progress()
	_cfg = d.stage_rules[str(stage)]
	if kind_id == "pilo_elder":                        # the old world's cub (Q131): the same fox shape, smaller and dark
		stage = elder_stage()
		if stage >= 2 and level != null and String(level.get("level_id")) < "ch01_l5":
			form = 1                                    # (the levels before its evolution keep the small cub they were made for)
		_cfg = (d.stage_rules["1"] as Dictionary).duplicate()
		_cfg.scale = maxf(float(_cfg.scale) * ELDER_SIZE, MIN_CUB_SCALE) * (ELDER_FORM2 if current_form() >= 2 else 1.0)
		var cub := FoxRig.new()
		cub.build(d.stages[0].rig)
		cub.modulate = ELDER_TINT
		_rig = cub
	elif kind_id.begins_with("verdlin"):               # step 132: Verdlin walks along as the second animal
		_build_rig()
		(_rig as BlankRig).follows = true
	else:
		var fox := FoxRig.new()
		fox.build(d.stages[stage - 1].rig)
		_rig = fox
	_rig.scale = Vector2.ONE * float(_cfg.scale)
	add_child(_rig)
	if trail:
		_trail_start()
	elif hero:
		global_position = hero.global_position + Vector2(-110, 0)
		_snap_ground()
	call_deferred("_hook_enemies")


## TASK_46 (V7 H4): after an evolution the lower forms stay choosable with ✦ (a 0.3 s morph). Form 1 = SMALL and LIGHT_WEIGHT,
## form 2 = HEAVY and holds a plate; form 3 only in L8. The elder cub has one form (it has SMALL as a power: companions.json).
var form := 0                          ## 0 = its stage (nothing chosen yet)


## TASK_49: the second companion. "others": the story companions of this level besides Pilo (level data "companions"); one walks
## with him at a time and ✦ goes through the looks: Pilo's forms, then the other(s). Empty = one companion (every level before L6).
var others: Array = []
var swaps := 0


func looks() -> Array:
	var out: Array = []
	var pilo_top := elder_stage() if "pilo_elder" in [kind_id] + others else 0
	for f in maxi(pilo_top, 0):
		out.append(["pilo_elder", f + 1])
	if "pilo" in [kind_id] + others:                    # TASK_49 (L6-B): Pilo's own forms, then Verdlin
		for f in mini(stage_for_progress(), 2):
			out.append(["pilo", f + 1])
	for o in ([kind_id] + others):
		if o != "pilo_elder" and o != "pilo" and not out.has([o, 1]):
			out.append([o, 1])
	return out


func look_now() -> Array:
	return [kind_id, current_form() if kind_id in ["pilo_elder", "pilo"] else 1]


## walk as another of his companions (a puff of light where one leaves and the other comes: rule 16)
func become(to: String, to_form := 1) -> void:
	if to == kind_id:
		if to in ["pilo_elder", "pilo"]:
			set_form(to_form)
		return
	var from := kind_id
	if not others.has(from):
		others.append(from)
	others.erase(to)
	kind_id = to
	swaps += 1
	order_stay = false
	_rig.queue_free()
	_build_rig()
	if to == "pilo_elder":
		form = to_form
		_cfg.scale = _elder_base() * (ELDER_FORM2 if form >= 2 else 1.0)
	elif to == "pilo":
		stage = stage_for_progress()
		form = to_form if to_form < stage else 0
		_cfg = d_fox().stage_rules[str(current_form())]
		_rig.free()
		var cub := FoxRig.new()
		cub.build(d_fox().stages[current_form() - 1].rig)
		_rig = cub
	_rig.scale = Vector2(_face, 1.0) * float(_cfg.scale)
	add_child(_rig)
	_ring()
	Snd.play("switch_role", -6.0, 1.2 if to.begins_with("pilo") else 0.8)


func _elder_base() -> float:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/companion_fox.json"))
	return maxf(float(d.stage_rules["1"].scale) * ELDER_SIZE, MIN_CUB_SCALE)


func d_fox() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/companion_fox.json"))


func _build_rig() -> void:
	var d: Dictionary = d_fox()
	if kind_id == "pilo":                             # (only to have a node: become() builds the form he asked for)
		stage = stage_for_progress()
		_cfg = d.stage_rules[str(stage)]
		_rig = Node2D.new()
		return
	if kind_id.begins_with("verdlin"):                    # PLACEHOLDER rig (rule 27) until its parts sheet
		stage = 1
		_cfg = (d.stage_rules["1"] as Dictionary).duplicate()
		_cfg.scale = 1.0
		var b := BlankRig.make("verdlin_elder")
		_rig = b
		return
	stage = elder_stage()
	_cfg = (d.stage_rules["1"] as Dictionary).duplicate()
	_cfg.scale = _elder_base()
	var cub := FoxRig.new()
	cub.build(d.stages[0].rig)
	cub.modulate = ELDER_TINT
	_rig = cub


func current_form() -> int:
	if kind_id.begins_with("verdlin"):
		return 0
	return form if form > 0 else stage


## TASK_48: the elder cub's stage: 1, or 2 once the L5 entry card gave its evolution (Inventory "pilo_elder" stage; ELDER_STAGE env)
static func elder_stage() -> int:
	var env := OS.get_environment("ELDER_STAGE")
	if env != "":
		return clampi(int(env), 1, 2)
	return clampi(Inventory.stage("pilo_elder"), 1, 2)


func form_count() -> int:
	if not others.is_empty():
		return looks().size()
	if kind_id == "pilo_elder":
		return mini(stage, 2)
	var top := stage
	if level != null and not String(level.get("level_id")).begins_with("ch01_l8"):
		top = mini(top, 2)
	return top


func next_form() -> void:
	if not others.is_empty():
		var all := looks()
		var i := all.find(look_now())
		var nx: Array = all[(i + 1) % all.size()]
		become(String(nx[0]), int(nx[1]))
		return
	var n := form_count()
	if n <= 1:
		return
	set_form(current_form() % n + 1)


func set_form(to: int) -> void:
	if to < 1 or to > stage or to == current_form():
		return
	if kind_id == "pilo_elder":                         # TASK_48: the elder cub's two forms are its own size (the same dark cub)
		form = to
		_elder_scale(0.3)
		Snd.play("dew", -6.0, 1.6 if to == 1 else 0.9)
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/companion_fox.json"))
	form = to
	_cfg = d.stage_rules[str(to)]
	var fox := FoxRig.new()
	fox.build(d.stages[to - 1].rig)
	_rig.queue_free()
	_rig = fox
	_rig.scale = Vector2(_face, 1.0) * float(_cfg.scale) * 0.6
	add_child(_rig)
	create_tween().tween_property(_rig, "scale", Vector2(_face, 1.0) * float(_cfg.scale), 0.3)
	Snd.play("dew", -6.0, 1.6 if to == 1 else 0.9)


## the fox grows in front of the player: a ring of light, then the older rig stands there
func evolve(to: int) -> void:
	if to <= stage:
		return
	if kind_id == "pilo_elder":                         # TASK_48: the elder cub grows (form 2; TASK_51: form 3) in front of the player
		stage = mini(to, 3)
		form = 0
		_elder_scale(0.8)
		_ring()
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/companion_fox.json"))
	stage = to
	_cfg = d.stage_rules[str(stage)]
	var fox := FoxRig.new()
	fox.build(d.stages[stage - 1].rig)
	_rig.queue_free()
	_rig = fox
	_rig.scale = Vector2(_face, 1.0) * float(_cfg.scale) * 0.4
	add_child(_rig)
	create_tween().tween_property(_rig, "scale", Vector2(_face, 1.0) * float(_cfg.scale), 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ring()


## the elder cub's size for its form (form 1 = its small size, form 2 = ELDER_FORM2 times it)
func _elder_scale(secs: float) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/companion_fox.json"))
	var base := maxf(float(d.stage_rules["1"].scale) * ELDER_SIZE, MIN_CUB_SCALE)
	_cfg.scale = base * (ELDER_FORM3 if current_form() >= 3 else (ELDER_FORM2 if current_form() >= 2 else 1.0))
	create_tween().tween_property(_rig, "scale", Vector2(_face, 1.0) * float(_cfg.scale), secs).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _ring() -> void:
	var ring := Sprite2D.new()
	ring.texture = BowShot._soft_dot()
	ring.material = BowShot._add()
	ring.modulate = Color(1.0, 0.86, 0.45, 0.9)
	ring.position = Vector2(0, -40)
	ring.scale = Vector2(0.4, 0.4)
	ring.z_index = 30
	add_child(ring)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector2(4.5, 4.5), 1.2)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, 1.2)
	tw.tween_callback(ring.queue_free)
	Snd.play("piece_found", -2.0, 0.8)


func _hook_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		e.pushed_hero.connect(func(_p): scare())


func fox_name() -> String:
	return Strings.t("companion_fox_name")


func scare() -> void:
	if act == "follow":
		act = "hurt"
		_act_t = 0.0


func cheer() -> void:
	if act != "attack":
		act = "happy"
		_act_t = 0.0


## The companion button: send the fox at the nearest creature / cage ahead of the hero (within the stage's range). Returns false
## when it is cooling down or nothing is near.
func command_attack() -> bool:
	if cooldown > 0.0 or hero == null or act == "attack":
		return false
	# a dark ledge nearby: the fox lights it (the job of the old clock companion)
	for n in get_tree().get_nodes_in_group("fox_light"):
		if not n.lit and absf(n.global_position.x - hero.global_position.x) < 700.0 and absf(n.global_position.y - hero.global_position.y) < 600.0:
			n.light()
			cheer()
			cooldown = float(_cfg.attack_cooldown) * 0.5
			return true
	var best: Node2D = null
	var bd := float(_cfg.attack_range)
	for n in get_tree().get_nodes_in_group("strikeable"):
		if n is Enemy and n.released:
			continue
		var dd: float = absf(n.global_position.x - hero.global_position.x)
		if dd < bd and absf(n.global_position.y - hero.global_position.y) < 500.0:
			bd = dd
			best = n
	if best == null:
		# a glyph puzzle nearby: the fox's short light shows the next mark (the job of the old clock companion)
		for n in get_tree().get_nodes_in_group("glyph"):
			if n.is_next() and absf(n.global_position.x - hero.global_position.x) < 1200.0:
				n.pulse()
				cheer()
				cooldown = float(_cfg.attack_cooldown) * 0.5
				return true
		return false
	_target = best
	_hits_left = 2 if stage >= 3 else 1
	_atk_hit_done = false
	act = "attack"
	_act_t = 0.0
	cooldown = float(_cfg.attack_cooldown)
	if trail:
		_hits_left = 1
		var side := signf(_target.global_position.x - global_position.x + 0.01)
		follow.go(Vector2(_target.global_position.x - side * 62.0, _target.global_position.y))
	return true


func say(text: String, secs := 3.5) -> void:
	if _bubble == null:
		_bubble = PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.04, 0.08, 0.1, 0.88)
		sb.border_color = Color(1, 0.9, 0.55, 0.7)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(18)
		sb.content_margin_left = 18
		sb.content_margin_right = 18
		sb.content_margin_top = 6
		sb.content_margin_bottom = 8
		_bubble.add_theme_stylebox_override("panel", sb)
		_bubble_l = Label.new()
		_bubble_l.add_theme_font_size_override("font_size", 29)
		_bubble_l.add_theme_color_override("font_color", Color("fff6dc"))
		_bubble_l.add_theme_constant_override("outline_size", 5)
		_bubble_l.add_theme_color_override("font_outline_color", Color("2a1d12"))
		GameFont.style(_bubble_l, "body")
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
	_update_bubble(0.0)          # placed at once: a window may pause the game in this same frame


func _update_bubble(delta: float) -> void:
	if _bubble == null:
		return
	_bubble_t -= delta
	if _bubble_t <= 0.0 or not visible:
		_bubble.visible = false
		return
	_bubble.reset_size()
	var sp: Vector2 = get_viewport().get_canvas_transform() * (global_position + Vector2(0, -170))
	var left := 130.0 if level.get("v6") != null else 8.0       # (clear of the hint lamp of V6 levels)
	_bubble.position = Vector2(clampf(sp.x - _bubble.size.x * 0.5, left, maxf(left, get_viewport_rect().size.x - _bubble.size.x - 8.0)), clampf(sp.y - _bubble.size.y, 190.0, 640.0))
	var line: Variant = level.get("_last_banner") if level.get("v6") != null else null
	if line != null and is_instance_valid(line) and (line as Control).get_global_rect().grow(8.0).intersects(_bubble.get_global_rect()):
		_bubble.position.y = (line as Control).get_global_rect().end.y + 12.0       # (two lines never lie on each other)
	if level.has_method("off_hub_map"):
		level.call("off_hub_map", _bubble)


## is this point under the surface of a pond? (feet; the banks above it are dry)
func _in_water(at: Vector2) -> bool:
	for w in get_tree().get_nodes_in_group("l1_water"):
		if at.x > float(w.left) and at.x < float(w.right) and at.y > float(w.d.y) + 4.0:
			return true
	return false


func _water_between(a: float, b: float) -> bool:
	for w in get_tree().get_nodes_in_group("l1_water"):
		if minf(a, b) < float(w.right) - 20.0 and maxf(a, b) > float(w.left) + 20.0:
			return true
	return false


## The ground under the fox: the first solid (layer 1) below `from_y` at x.
func _ground_at(x: float, from_y: float) -> float:
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, from_y), Vector2(x, from_y + 1400.0))
	q.collision_mask = 1
	if level != null and String(level.get("level_id")) == "ch01_l5_b":
		q.collision_mask |= 1 << (Props.LAYER_ONEWAY - 1)      # TASK_48: a climb of boughs: Pilo stands on them too
	var h := space.intersect_ray(q)
	return h.position.y if not h.is_empty() else INF


func _snap_ground() -> void:
	var g := _ground_at(global_position.x, global_position.y - 300.0)
	if g < INF:
		global_position.y = g


# ------------------------------------------------------------------------------------------------ step 132 (Q180 row 2)
## In the levels of the party model the animal is beside the hero from the start of the part to its end: it goes over his own trail
## (scripts/v6/follow.gd). Its work is asked for with the ONE companion button (scripts/v6/pal_work.gd).
var trail := false
var follow: Follow
var lag := 115.0
var busy := ""                         ## "" | "work": what its body does at a work place
var worn := 0                          ## the form it wears for a job (0 = its own)
var _climb_k := 0.0


func _trail_start() -> void:
	follow = Follow.new(level, hero, lag)
	follow.start_at(follow.beside())
	global_position = follow.pos


## it comes into the scene at `at` (an egg that opens, a gift) and follows from there
func enter_at(at: Vector2) -> void:
	follow.start_at(at)
	global_position = at


## the form a job asks for (0: its own again); a glimmer, no button
func wear(to: int) -> void:
	if to == worn or kind_id.begins_with("verdlin"):
		return
	worn = to
	var k := float(_cfg.scale)
	if kind_id == "pilo_elder":
		k = _elder_base() * (ELDER_FORM2 if to == 2 else (ELDER_FORM3 if to >= 3 else 1.0)) if to > 0 else float(_cfg.scale)
	else:
		var f := to if to > 0 else current_form()
		if f != _worn_rig(current_form()):
			var fox := FoxRig.new()
			fox.build(d_fox().stages[f - 1].rig)
			_rig.queue_free()
			_rig = fox
			add_child(_rig)
			_rig.set_meta("form", f)
		k = float(d_fox().stage_rules[str(f)].scale)
	_worn_scale = k if to > 0 else 0.0
	Snd.play("dew", -8.0, 1.6 if to == 1 else 0.9)


var _worn_scale := 0.0                 ## (0: its own size)
var _k_now := 0.0


func _worn_rig(own: int) -> int:
	return int(_rig.get_meta("form", own))


func _trail_process(delta: float) -> void:
	_t += delta
	cooldown = maxf(0.0, cooldown - delta)
	_act_t += delta
	if act == "attack" and (_target == null or not is_instance_valid(_target) or (_target is Enemy and _target.released)):
		act = "follow"
		follow.release()
	follow.step(delta)
	if act == "attack" and follow.arrived():
		if not _atk_hit_done:
			_atk_hit_done = true
			_act_t = 0.0
		elif _act_t > 0.25 and _hits_left > 0:
			_hits_left = 0
			_target.call("hit", self)
		elif _act_t > 0.6:
			act = "follow"
			follow.release()
	elif act == "happy" and _act_t > 1.4:
		act = "follow"
	elif act == "hurt" and _act_t > 0.7:
		act = "follow"
	global_position = follow.pos
	_magnet()
	var v := follow.vel
	var sp := absf(v.x)
	_face = follow.face
	if act == "attack" and follow.arrived() and is_instance_valid(_target):
		_face = signf(_target.global_position.x - global_position.x + 0.01)
	var st := "idle"
	if busy != "":
		st = "attack"
	elif act == "attack" and follow.arrived():
		st = "attack"
	elif follow.mode == "climb":
		st = "climb"
	elif follow.mode == "swim":
		st = "swim"
	elif follow.mode == "air":
		st = "jump" if v.y < 0.0 else "fall"
	elif sp > 14.0:
		st = "go"
	elif act == "happy":
		st = "happy"
	elif act == "hurt":
		st = "hit"
	if st != _anim:
		_anim = st
		_anim_t = 0.0
	_anim_t += delta
	var k_to := _worn_scale if _worn_scale > 0.0 else float(_cfg.scale)
	_k_now = k_to if _k_now <= 0.0 else lerpf(_k_now, k_to, 1.0 - exp(-9.0 * delta))
	var k := _k_now
	_climb_k = move_toward(_climb_k, 1.0 if st == "climb" else 0.0, delta * 6.0)
	if _rig is BlankRig:
		var b := _rig as BlankRig
		b.scale = Vector2.ONE * k
		b.facing = _face
		b.pose = {"go": "run" if sp > 260.0 else "walk", "attack": "special" if busy != "" else "attack", "jump": "jump", "fall": "jump", "happy": "happy", "hit": "hurt"}.get(st, "idle")
		b.rotation = -_face * 0.9 * _climb_k
		b.tick(delta, v.x if follow.mode in ["ground", "swim"] else 0.0)
	else:
		var fox := _rig as FoxRig
		if st == "go":
			fox.stride = PartRig.paw_gait(sp, FoxRig.LEG * k)
			_phase += delta * float(fox.stride[2])
		elif st == "climb":
			_phase += delta * minf(absf(v.y) / 90.0, 3.0)
		else:
			_phase += delta
		fox.scale = Vector2(_face * k, k)
		fox.rotation = -_face * 1.15 * _climb_k
		fox.position = Vector2(0, 26.0 if st == "swim" else 0.0)
		fox.anim(st, fmod(_anim_t, 0.55) if st == "attack" else (_anim_t if st == "hit" else _phase), delta)
	_update_bubble(delta)


func _magnet() -> void:
	for d in get_tree().get_nodes_in_group("dew"):
		if d.global_position.distance_to(hero.global_position + Vector2(0, -70)) < MAGNET:
			d.call("attract", hero)


func _physics_process(delta: float) -> void:
	if trail and hero != null:
		_trail_process(delta)
		return
	if hero == null or not visible:
		return
	_t += delta
	cooldown = maxf(0.0, cooldown - delta)
	_act_t += delta
	var speed := float(_cfg.speed)
	var goal_x := hero.global_position.x - hero.facing * 120.0
	var wet := hero.swimming or _in_water(hero.global_position)
	if not wet and hero.is_on_floor():
		_dry = hero.global_position
	waiting = wet and _dry != Vector2.INF and act != "attack"
	if waiting:
		goal_x = _dry.x
		if _in_water(global_position):                 # it never floats over the pond: straight back to the bank
			global_position = _dry
			_vel = Vector2.ZERO
	elif not wet and hero.is_on_floor() and act == "follow" and not order_stay and _water_between(global_position.x, hero.global_position.x):
		global_position = hero.global_position + Vector2(-hero.facing * 60.0, -10.0)      # he came out on the other bank: it joins him
		_vel = Vector2.ZERO
	if order_stay and act == "follow":
		goal_x = global_position.x
	if act == "attack":
		if _target == null or not is_instance_valid(_target) or (_target is Enemy and _target.released):
			act = "follow"
		else:
			goal_x = _target.global_position.x - signf(_target.global_position.x - global_position.x) * 70.0
			speed *= 1.35
			if absf(global_position.x - _target.global_position.x) < 120.0 and not _atk_hit_done:
				if _act_t > 0.25:
					_atk_hit_done = true
					_target.call("hit", self)
					_hits_left -= 1
					_act_t = 0.0
			if _atk_hit_done and _act_t > 0.55:
				if _hits_left > 0:
					# the third stage hits a second creature in range
					var nxt: Node2D = null
					var bd := 500.0
					for n in get_tree().get_nodes_in_group("strikeable"):
						if n == _target or (n is Enemy and n.released):
							continue
						var dd: float = absf(n.global_position.x - global_position.x)
						if dd < bd:
							bd = dd
							nxt = n
					if nxt != null:
						_target = nxt
						_atk_hit_done = false
						_act_t = 0.0
					else:
						act = "follow"
				else:
					act = "follow"
	elif act == "happy" and _act_t > 1.4:
		act = "follow"
	elif act == "hurt" and _act_t > 0.7:
		act = "follow"
	# horizontal: run toward the goal, the faster the farther
	var dx := goal_x - global_position.x
	var want := 0.0
	if absf(dx) > 30.0 and act != "happy" and not (act == "attack" and _atk_hit_done) and act != "hurt":
		want = clampf(dx * 4.0, -speed, speed)
	_vel.x = lerpf(_vel.x, want, 1.0 - exp(-12.0 * delta))
	# vertical: gravity; the ground is found by a ray; it jumps after the hero when he is up and it is close
	var g := _ground_at(global_position.x, global_position.y - 120.0)
	var on_ground := g < INF and global_position.y >= g - 4.0 and _vel.y >= 0.0
	if on_ground:
		global_position.y = g
		_vel.y = 0.0
		if (not hero.is_on_floor()) and hero.velocity.y < -300.0 and absf(dx) < 260.0 and act == "follow":
			_vel.y = -820.0                          # follow him up
		elif act != "attack" and absf(dx) > 20.0:
			# a real step (not a slope - slopes are followed by the ground snap): jump it
			var ahead := _ground_at(global_position.x + signf(_vel.x) * 70.0, global_position.y - 200.0)
			if ahead == INF and level != null and level.get("v6") != null and absf(dx) > 150.0 and not order_stay and not waiting:
				global_position = hero.global_position + Vector2(-70, -20)      # a gap between them: Pilo's short flight
				_vel = Vector2.ZERO
			if ahead != INF and ahead < global_position.y - 130.0:
				_vel.y = -700.0
		# while attacking it never leaps: it runs along the ground (under/through the hero) straight at the target
	else:
		_vel.y = minf(_vel.y + 2300.0 * delta, 1500.0)
	global_position += _vel * delta
	# TASK_48 (L5-B, a climb): he stands a storey above and it cannot jump that high: Pilo's short flight after a moment
	if level != null and String(level.get("level_id")) == "ch01_l5_b" and hero.is_on_floor() and hero.global_position.y < global_position.y - 130.0 \
			and act == "follow" and not order_stay and not waiting:
		_below_t += delta
		if _below_t > 0.8:
			_below_t = 0.0
			global_position = hero.global_position + Vector2(-70.0 * hero.facing, -10.0)
			_vel = Vector2.ZERO
	else:
		_below_t = 0.0
	# too far (fell behind, a gap): come to the hero
	if (global_position.distance_to(hero.global_position) > 1000.0 and not order_stay and not waiting) or global_position.y > hero.global_position.y + 900.0:
		global_position = hero.global_position + Vector2(-90, -20)
		_vel = Vector2.ZERO
	if absf(_vel.x) > 30.0:
		_face = signf(_vel.x)
	elif act == "attack" and _target != null and is_instance_valid(_target):
		_face = signf(_target.global_position.x - global_position.x)
	else:
		_face = hero.facing if absf(dx) < 60.0 else _face
	# dew magnet
	_magnet()
	# the animation state
	var st := "idle"
	if act == "attack":
		st = "attack" if absf(global_position.x - _target.global_position.x) < 200.0 else "run"
	elif act == "happy":
		st = "happy"
	elif act == "hurt":
		st = "hit"
	elif not on_ground:
		st = "jump" if _vel.y < 0.0 else "fall"
	elif absf(_vel.x) > 330.0:
		st = "run"
	elif absf(_vel.x) > 40.0:
		st = "walk"
	elif waiting and _rig is FoxRig:
		st = "sit"
	if st != _anim:
		_anim = st
		_anim_t = 0.0
	_anim_t += delta
	var rate := 1.0
	if st == "run":
		rate = 1.0 + absf(_vel.x) / 900.0
	elif st == "walk":
		rate = 0.6 + absf(_vel.x) / 600.0
	_phase += delta * rate
	_rig.scale = Vector2(_face * float(_cfg.scale), float(_cfg.scale))
	if _rig is BlankRig:                              # TASK_49: Verdlin's placeholder rig
		(_rig as BlankRig).pose = {"walk": "walk", "run": "run", "happy": "happy", "attack": "attack", "jump": "jump", "fall": "jump"}.get(st, "idle")
		(_rig as BlankRig).tick(delta, _vel.x)
	else:
		_rig.anim(st, _phase if st in ["idle", "walk", "run", "happy", "jump", "fall", "sit"] else _anim_t, delta)
	_update_bubble(delta)
