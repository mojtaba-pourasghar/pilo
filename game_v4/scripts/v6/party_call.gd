class_name PartyCall
extends Party
## Step 129 (Q174, the owner's new companion model; it replaces the posts, the time limit and the follower). Level data
## "party_model": "call" and "party": {"hero", "calls": [{"id", "who", "jobs": [flags], "more": [flags], "x", "y" | "at_task", "zone",
## "needs": [flags], "from": -1 | 1}]}. Nobody walks behind the hero. At a work place the player is told to call the companion of
## that work; he comes in from off the screen, the WHOLE game goes to him (camera, stick, jump, his own power button), with no limit
## of time or distance, while the hero stands safe; when the work is done the player is told to switch to the hero, and the companion
## walks out of the scene. "who": a helper's id, or "pilo" (Pilo; in the old world the elder cub), or "verdlin".
## Step 130 (Q177, L3-L8): "ask": "group:key" instead of "jobs": a thing of that group says itself whether it wants him now
## (call_open(key)) and takes his power (power_by(who, body) -> bool); "opt": an easier way, offered by the button, never asked for;
## "or_flag": it is done another way; "swim": a job under water (the hero may call from the water, and both keep their breath).

const STEP_IN := 360.0          ## he comes in from this far beside the hero
const ENTER_MAX := 2.4          ## seconds at most until he is there
const LEAVE_MAX := 2.2          ## seconds he walks away before he is gone

var pal: PalWork                ## step 132: the animals beside the hero and their one button
var phase := ""                 ## "" | "enter" | "work"
var leaving: Array = []         ## {body, rig, ctl, dir, t}
var pressed: Node = null        ## the job his power button started
var _ctl: TouchControl
var _enter_t := 0.0
var _side := -1.0
var _told := {}                 ## messages already said (call id + "in" / "out")
var _rig: Node2D
var _anim := ""
var _anim_t := 0.0
var _held: Array = []           ## where a swimming hero waits, and his breath (nothing happens to him meanwhile)
var _flash := 0.0               ## his power, away from a job (seconds left of the pose)


func _ready() -> void:
	z_index = 4
	cfg = load_cfg()
	add_to_group("party")
	pal = PalWork.new()
	pal.level = level
	pal.party = self
	for c in (level.data.get("party", {}) as Dictionary).get("calls", []):
		if c.has("unless_deed") and Deeds.has(String(c.unless_deed)):      # (the past has done it already)
			continue
		var d: Dictionary = (c as Dictionary).duplicate()
		d["helper"] = String(c.who)
		# step 132 (Q180): only a human is switched to; the animals' work is done with the companion button (PalWork)
		(pal.posts if PalWork.ANIMALS.has(String(c.who)) else posts).append({"d": d, "h": def_of(String(c.who))})
	add_child(pal)


func _exit_tree() -> void:
	for l in leaving:
		(l.ctl as TouchControl).free()
	leaving.clear()
	if _ctl != null:
		_ctl.free()
		_ctl = null


## name, colour and power of a member (Pilo is no helper of party.json)
func def_of(who: String) -> Dictionary:
	if who == "verdlin":
		return {"name": "companion_verdlin_elder_short" if String(level.data.get("companion_id", "")) == "pilo_elder" else "companion_verdlin_short",
			"rig": "verdlin_elder", "color": "6f8f4a", "roles": ["pilo"], "utility": {"id": "grow", "name": "power_grow"}}
	if who != "pilo":
		return cfg.helpers[who]
	var elder := String(level.data.get("companion_id", "")) == "pilo_elder"
	return {"name": "companion_pilo_elder_short" if elder else "companion_pilo_short", "rig": "pilo", "color": "7a5a86" if elder else "d9823a",
		"roles": ["pilo"], "utility": {"id": "spark", "name": "power_paw"}}


## everybody the player brought for this part, in the order they are needed
func crew() -> Array:
	var out := []
	for p in posts:
		if not out.has(String(p.d.who)):
			out.append(String(p.d.who))
	return out


func hero_name() -> String:
	return Loadout.name_of("grandfather" if String(level.data.get("hero_id", "")) == "grandfather" else "arsam")


## where the work is (a seeded job: where it really lies)
func place(p: Dictionary) -> Vector2:
	if p.d.has("ask"):                                         # (a thing that knows itself where the next one is to stand)
		var ask := String(p.d.ask).split(":")
		for n in get_tree().get_nodes_in_group(ask[0]):
			if n.has_method("call_place"):
				return n.call("call_place", ask[1])
	if p.d.has("at_task"):
		for n in get_tree().get_nodes_in_group("v6_task"):
			if String(n.d.flag) == String(p.d.at_task):
				return (n as Node2D).global_position
	return Vector2(float(p.d.x), float(p.d.y))


func finished(p: Dictionary) -> bool:
	if p.d.has("or_flag") and level.v6.has(String(p.d.or_flag)):
		return true
	if p.d.has("ask"):
		return not _asked_for(p)
	return level.v6.all_of(p.d.jobs)


func _asked_for(p: Dictionary) -> bool:
	var ask := String(p.d.ask).split(":")
	for n in get_tree().get_nodes_in_group(ask[0]):
		if bool(n.call("call_open", ask[1] if ask.size() > 1 else "")):
			return true
	return false


## his job can be done now (a job that still waits for a piece or another flag asks for nobody)
func ripe(p: Dictionary) -> bool:
	var any := false
	for n in get_tree().get_nodes_in_group("v6_task"):
		if (p.d.get("jobs", []) as Array).has(String(n.d.flag)) and String(n.d.get("who", "hero")) == String(p.d.who) and not bool(n.done):
			any = true
			if String(n.call("missing")) == "":
				return true
	return not any


func near_post() -> Dictionary:
	var hero: HeroBody = level.hero
	if hero == null or body != null:
		return {}
	var best: Dictionary = {}
	var bd := INF
	for p in posts:
		if finished(p) or not level.v6.all_of(p.d.get("needs", [])) or not ripe(p):
			continue
		var at := place(p)
		var dx := absf(hero.global_position.x - at.x)
		if dx < float(p.d.get("zone", 170.0)) and absf(hero.global_position.y - at.y) < 170.0 and dx < bd:
			bd = dx
			best = p
	return best


func can_switch() -> bool:
	var hero: HeroBody = level.hero
	if not pal.at_work.is_empty():
		return false
	if body != null or hero.pose != "" or hero.frozen:
		return false
	var p := near_post()
	return not p.is_empty() and (hero.is_on_floor() or (hero.swimming and bool(p.d.get("swim", false))))


## the line of the goal chip while a switch is asked for ("" = the goal itself)
func prompt() -> String:
	if body != null:
		return Strings.t("call_back") % hero_name() if finished(active) else ""
	var p := near_post()
	return "" if p.is_empty() or bool(p.d.get("opt", false)) else Strings.t("call_who") % Strings.t(String(p.h.name))


func _tell(key: String) -> void:
	if _told.has(key):
		return
	_told[key] = true
	Snd.play("piece_found", -12.0)                  # (the words themselves stand in the goal chip, large)


# ------------------------------------------------------------------------------------------------ in
func switch_to_near() -> bool:
	if not can_switch():
		return false
	var p := near_post()
	var hero: HeroBody = level.hero
	active = p
	var first := float(p.d.get("from", -1.0))
	var far := _reach(hero, first)
	_side = first
	if far < 300.0 and _reach(hero, -first) > far:
		_side = -first
		far = _reach(hero, -first)
	if far < 90.0 or hero.swimming:                            # (no way in: he steps out beside him)
		_side = 0.0
	body = HeroBody.new()
	body.name = "HelperBody"
	var x: float = hero.global_position.x + _side * far
	body.position = Vector2(x, float(level.floor_below(x, hero.global_position.y - 90.0)) - 2.0) if _side != 0.0 else hero.global_position + Vector2(0.0, -2.0)
	body.facing = -_side if _side != 0.0 else hero.facing
	body.z_index = 5
	_ctl = TouchControl.new()                 # (his own legs until he is there; never in the tree: it reads no finger)
	body.control = _ctl
	level.add_child(body)
	body.remove_from_group("hero")            # nothing (enemies, pickups, water lines) takes him for the hero
	body.add_to_group("helper_body")
	body.collision_layer = 16
	body.add_collision_exception_with(hero)
	hero.add_collision_exception_with(body)
	body.ranged = false
	body.power = use_power
	_rig = make_rig(String(p.d.who), int(p.d.get("form", 0)))
	body.add_child(_rig)
	_rig.modulate.a = 0.0
	hero.control = null
	hero.velocity.x = 0.0
	level.control.hero = body
	level.cam.set("hero", body)
	phase = "enter"
	_held = [hero.global_position, hero.breath]
	_enter_t = 0.0
	switches[p.d.id] = int(switches.get(p.d.id, 0)) + 1
	Snd.play("switch_role", -6.0)
	switched.emit(String(p.d.who))
	return true


## how far he can walk in from on side `s`: open, level ground with no closed way, water or pit in it
func _reach(hero: HeroBody, s: float) -> float:
	var last: float = hero.global_position.y
	var x := hero.global_position.x
	for i in range(1, int(STEP_IN / 30.0) + 1):
		var nx := hero.global_position.x + s * 30.0 * i
		var y: float = level.floor_below(nx, last - 90.0)
		if absf(y - last) > 34.0 or absf(y - hero.global_position.y) > 48.0:
			break
		var shut := false
		for g in get_tree().get_nodes_in_group("v6_gate"):
			shut = shut or (not bool(g.get("open")) and absf((g as Node2D).global_position.x - nx) < 70.0)
		for w in get_tree().get_nodes_in_group("l1_water"):
			shut = shut or (nx > float(w.left) - 30.0 and nx < float(w.right) + 30.0 and y > float(w.d.y) - 10.0)
		if shut:
			break
		last = y
		x = nx
	return absf(x - hero.global_position.x)


## `want`: the form this job asks for (0: the one he has): small for a hole, big for a heavy thing; no button is needed for it
func make_rig(who: String, want := 0) -> Node2D:
	if who != "pilo":
		return BlankRig.make(String(def_of(who).rig))
	var fox := FoxRig.new()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/companion_fox.json"))
	var c: Companion = level.companion
	var elder := c != null and c.kind_id == "pilo_elder"
	var form := 1 if elder or c == null else (clampi(want, 1, 3) if want > 0 else c.current_form())
	fox.build(d.stages[form - 1].rig)
	if elder:
		fox.modulate = Companion.ELDER_TINT
	fox.scale = Vector2.ONE * (float(c._cfg.scale) if c != null else 0.085)
	if elder and want > 0:
		fox.scale = Vector2.ONE * c._elder_base() * (Companion.ELDER_FORM2 if want == 2 else (Companion.ELDER_FORM3 if want >= 3 else 1.0))
	elif c != null and want > 0:
		fox.scale = Vector2.ONE * float(d.stage_rules[str(form)].scale)
	fox.set_meta("k", fox.scale.x)
	return fox


# ------------------------------------------------------------------------------------------------ his power
## the power button while he is in the scene: the job he stands at, else a stroke of his power at whoever is near
func use_power() -> bool:
	if phase != "work":
		return true
	var who := actor_id()
	for n in get_tree().get_nodes_in_group("v6_task"):
		if String(n.d.get("who", "hero")) == who and not bool(n.done) and (n as Node2D).visible and String(n.call("missing")) == "" \
				and bool(n.call("near_actor", float(n.d.get("r", 95.0)))):
			pressed = n
			return true
	for n in get_tree().get_nodes_in_group("v6_power"):       # (a thing that takes his power by itself)
		if bool(n.call("power_by", who, body)):
			_flash = 0.5
			return true
	_flash = 0.5
	if who != "quorin" and who != "pilo" and who != "verdlin":
		return false                                  # (a close blow: HeroBody's own strike)
	var best: Node2D = null
	var bd := 520.0
	for e in get_tree().get_nodes_in_group("strikeable"):
		if (e is Enemy and e.released) or e.is_in_group("arrow_only"):      # (the knots are for the hero's arrows: a light never breaks their row)
			continue
		var dd: float = (e as Node2D).global_position.distance_to(body.global_position)
		if dd < bd:
			bd = dd
			best = e
	throw_light(best.global_position + Vector2(0, -50) if best != null else body.global_position + Vector2(body.facing * 380.0, -40.0))
	if best != null:
		best.call("hit", body)
	return true


## a small light flies from his hand / his nose to `at`
func throw_light(at: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = BowShot._soft_dot()
	s.material = BowShot._add()
	s.modulate = Color(1.0, 0.72, 0.3, 0.95)
	s.scale = Vector2.ONE * 0.5
	s.z_index = 30
	level.add_child(s)
	s.global_position = body.global_position + Vector2(body.facing * 30.0, -90.0 if actor_id() != "pilo" else -40.0)
	Snd.play("sling" if actor_id() == "quorin" else "dew", -6.0)
	var tw := s.create_tween()
	tw.tween_property(s, "global_position", at, 0.22)
	tw.tween_property(s, "modulate:a", 0.0, 0.18)
	tw.tween_callback(s.queue_free)


## is his power at work on this job right now (V6.Task asks)
func works_on(task: Node) -> bool:
	return pressed == task and phase == "work"


# ------------------------------------------------------------------------------------------------ out
func switch_back(reason := "button") -> void:
	if body == null:
		return
	var hero: HeroBody = level.hero
	if hero.swimming and _held.size() == 2:
		hero.breath = float(_held[1])
	level.control.hero = hero
	hero.control = level.control
	level.cam.set("hero", hero)
	# (the hero keeps his exception with him: one who walks out never pushes the hero)
	if _ctl == null:
		_ctl = TouchControl.new()
	body.control = _ctl
	body.power = Callable()
	body.set_meta("working", false)
	_ctl.run = 0.0
	var away := _side if _side != 0.0 else -signf(hero.global_position.x - body.global_position.x + 0.01) * -1.0
	leaving.append({"body": body, "rig": _rig, "ctl": _ctl, "dir": away, "t": 0.0, "who": actor_id()})
	_ctl = null
	body = null
	_rig = null
	pressed = null
	phase = ""
	active = {}
	Snd.play("switch_role", -8.0, 0.85)
	returned.emit(reason)


## he goes: off the screen, or gone in a glimmer where the ground ends
func _leave(delta: float) -> void:
	for l in leaving.duplicate():
		var b: HeroBody = l.body
		l.t = float(l.t) + delta
		var ahead: float = level.floor_below(b.global_position.x + float(l.dir) * 90.0, b.global_position.y - 200.0) - b.global_position.y
		var halt: bool = absf(ahead) > 190.0 or b.is_on_wall() or b.swimming
		(l.ctl as TouchControl).run = 0.0 if halt else float(l.dir) * 0.85
		var sp: Vector2 = b.get_global_transform_with_canvas().origin
		var gone: bool = sp.x < -120.0 or sp.x > get_viewport_rect().size.x + 120.0
		if halt and float(l.t) < LEAVE_MAX - 0.4:
			l.t = LEAVE_MAX - 0.4
		if float(l.t) > LEAVE_MAX - 0.4:
			(l.rig as Node2D).modulate.a = clampf((LEAVE_MAX - float(l.t)) / 0.4, 0.0, 1.0)
		_move_rig(l.rig, b, delta, false, false)
		if gone or float(l.t) >= LEAVE_MAX or b.global_position.y > float(level.BOTTOM):
			b.control = null
			(l.ctl as TouchControl).free()
			b.queue_free()
			leaving.erase(l)


## the puppet on a body: walk, run, jump, breath, work
func _move_rig(rig: Node2D, b: HeroBody, delta: float, working: bool, power: bool) -> void:
	var air := not b.is_on_floor()
	var sp := absf(b.velocity.x)
	if rig is BlankRig:
		var r := rig as BlankRig
		r.facing = b.facing
		r.pose = "work" if working else ("attack" if power or b.strike_t > 0.0 else ("jump" if air else ("run" if sp > 300.0 else ("walk" if sp > 40.0 else "idle"))))
		r.tick(delta, b.velocity.x)
		return
	var st := "attack" if working or power else ("jump" if air and b.velocity.y < 0.0 else ("fall" if air else ("run" if sp > 330.0 else ("walk" if sp > 40.0 else "idle"))))
	if st != String(rig.get_meta("st", "")):
		rig.set_meta("st", st)
		rig.set_meta("at", 0.0)
	var rate := 1.0 + sp / 900.0 if st == "run" else (0.6 + sp / 600.0 if st == "walk" else 1.0)
	var t: float = float(rig.get_meta("at", 0.0)) + delta * rate
	rig.set_meta("at", t)
	var k: float = float(rig.get_meta("k", 0.085))
	rig.scale = Vector2(k * (b.facing if b.facing != 0.0 else 1.0), k)
	(rig as FoxRig).anim(st, fmod(t, 0.55) if st == "attack" else t, delta)


func _physics_process(delta: float) -> void:
	_leave(delta)
	var hero: HeroBody = level.hero
	if hero == null:
		return
	if body == null:
		var p := near_post()
		if not p.is_empty() and not bool(p.d.get("opt", false)):
			_tell(String(p.d.id) + "in")
		return
	_flash = maxf(0.0, _flash - delta)
	var wet: bool = bool(active.d.get("swim", false))
	if hero.swimming:                                 # he waits in the water, holding on where he is
		hero.global_position = _held[0]
		hero.velocity = Vector2.ZERO
		hero.breath = float(_held[1])
	elif hero.is_on_floor() and hero.get_platform_velocity().length() < 1.0:      # nothing pushes him about while he waits
		hero.global_position.x = (_held[0] as Vector2).x
	if wet:
		body.breath = HeroBody.BREATH_MAX
	_rig.modulate.a = move_toward(_rig.modulate.a, 1.0, delta * 3.5)
	if phase == "enter":
		_enter_t += delta
		var off := clampf(place(active).x - hero.global_position.x, -95.0, 95.0)      # (beside the work, never past it)
		if absf(off) < 55.0:
			off = 55.0 * (signf(off) if absf(off) > 20.0 else (_side if _side != 0.0 else 1.0))
		var to := hero.global_position.x + off
		if absf(float(level.floor_below(to, hero.global_position.y - 90.0)) - hero.global_position.y) > 60.0:      # (a pit beside him: he stops at his side)
			to = hero.global_position.x + _side * 60.0
		var dx := to - body.global_position.x
		_ctl.run = signf(dx) * 0.85
		if absf(dx) < 26.0 or _enter_t > ENTER_MAX or _side == 0.0 and _enter_t > 0.3:
			phase = "work"
			body.control = level.control
			level.control.run = 0.0
			_ctl.free()
			_ctl = null
			if active.d.has("line") and int(switches[active.d.id]) == 1:
				level.say_queued(Strings.t(String(active.d.line)), 3.0, String(active.d.line))
	if pressed != null and (not is_instance_valid(pressed) or bool(pressed.get("done")) or not bool(pressed.call("near_actor", float(pressed.d.get("r", 95.0))))):
		pressed = null
	_move_rig(_rig, body, delta, pressed != null and absf(body.velocity.x) < 40.0, _flash > 0.0)
	if finished(active):
		_tell(String(active.d.id) + "out")
	if body.global_position.y > float(level.BOTTOM) - 200.0 or (body.swimming and not wet):      # (no limit of distance; he only never swims or falls away)
		body.global_position = hero.global_position + Vector2(-70.0 * hero.facing, -6.0)
		body.velocity = Vector2.ZERO
		body.swimming = false
		level.say_queued(Strings.t("call_wet"), 2.6, "call_wet")
