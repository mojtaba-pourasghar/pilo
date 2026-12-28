class_name AuxMate
extends Node2D
## TASK_46 (V7 H10): the AUX COMPANION in its slot. A bought creature (data/companions.json "aux") follows the hero, has ONE
## exploration power on its own HUD button (with a cooldown) and one small permanent perk; it works in both worlds and is NEVER
## an arena member (the arena does not know it). A treasure room (V6.Treasure) can lend one for a single FREE TRIAL.
## PLACEHOLDER: the body is a blank part rig (rule 27, tools/build_blank_rigs.py); never final art (rule 10).

var id := ""
var level: Node2D
var def := {}
var rig: BlankRig
var cool := 0.0
var trial := false              ## lent by a treasure room for its free trial: it leaves when the room is open
var used := 0                   ## times the power was used (tests)
var _t := 0.0
var _puff := 0.0
var _lamp: Sprite2D
var _leave := -1.0
var called := false             ## step 129 (Q174): in a "call" level it does not follow: it comes for its power and goes again
var _shown := 0.0
var follow: Follow = null       ## step 132: how it walks (null: it flies, or comes only for its power)
var _errand: Node2D = null      ## the door it is on its way to


## step 132: is its power of use right here (the companion button then wears its face)
func wanted() -> bool:
	if cool > 0.0 or _leave >= 0.0 or _errand != null:
		return false
	var h: HeroBody = level.v6.actor() if level.get("v6") != null else level.hero
	if h != level.hero:
		return false
	if String(def.power.id) != "double_jump" and _door_near(h, float(def.power.get("reach", 320.0))) != null:
		return true
	match String(def.power.id):
		"double_jump":
			return not h.is_on_floor() and not h.swimming and h.vine == null and not h.climbing
		"water_lamp":
			return h.swimming and h.breath < HeroBody.BREATH_MAX * 0.75
		"pollen_light":
			return get_tree().get_nodes_in_group("v6_night").any(func(n): return n.has_method("dark_now") and bool(n.call("dark_now"))) and _puff <= 0.0
		"horn_calm":
			for e in get_tree().get_nodes_in_group("enemy"):
				if String(e.get("id")) == "murkling" and e.get("released") != true and (e as Node2D).global_position.distance_to(h.global_position) < float(def.power.get("radius", 520.0)):
					return true
	return false


func _door_near(h: HeroBody, reach: float) -> Node2D:
	for c in get_tree().get_nodes_in_group("v6_crack"):
		if (c as Node2D).global_position.distance_to(h.global_position) < reach and bool(c.call("can_open", id)):
			return c
	return null


## rule 5 / Q161: a perk that changes the hearts is for the campaign only: never in a race, a duel or a split time (those modes
## set the level's meta "play_mode"; none is built yet) and never in level 1 (rule 28)
static func perk_allowed(lvl: Node) -> bool:
	return String(lvl.get_meta("play_mode", "campaign")) == "campaign" and not String(lvl.get("level_id")).begins_with("ch01_l1")


## the bought one in the slot, at the start of a V6 level (nothing when the slot is empty)
static func attach(lvl: Node2D) -> AuxMate:
	var which := Inventory.aux()
	if which == "" or OS.get_environment("NO_AUX") != "":
		return null
	return spawn(lvl, which, false)


## step 132: a part whose work asks for Verdlin has him as the second animal
static func needs_second(data: Dictionary) -> bool:
	return (data.get("party", {}) as Dictionary).get("calls", []).any(func(c): return String(c.who) == "verdlin")


static func spawn(lvl: Node2D, which: String, lent: bool) -> AuxMate:
	var a := AuxMate.new()
	a.id = which
	a.level = lvl
	a.def = Inventory.aux_def(which)
	a.trial = lent
	lvl.add_child(a)
	lvl.set_meta("aux", a)
	return a


static func of(lvl: Node) -> AuxMate:
	if lvl == null or not lvl.has_meta("aux"):
		return null
	var a: Variant = lvl.get_meta("aux")
	return a if a != null and is_instance_valid(a) else null


func _ready() -> void:
	z_index = 6
	add_to_group("aux_mate")
	rig = BlankRig.make(String(def.get("rig", id)))
	rig.scale = Vector2.ONE * 0.9
	add_child(rig)
	if id == "brinelet":                                      # (Q155: it lights the water around it)
		_lamp = Sprite2D.new()
		_lamp.texture = BowShot._soft_dot()
		_lamp.material = BowShot._add()
		_lamp.modulate = Color(0.45, 0.85, 0.9, 0.0)
		_lamp.scale = Vector2.ONE * 7.0
		add_child(_lamp)
	var data: Dictionary = level.get("data") if level.get("data") is Dictionary else {}
	# step 132 (Q180 row 2): beside the hero all the time, over his trail; where Verdlin walks with them too (at most Pilo + one animal)
	# it only comes for its own power
	called = not trial and String(data.get("party_model", "")) == "call" and needs_second(data)
	if not trial and not called and String(data.get("party_model", "")) == "call" and not rig._fly:
		rig.follows = true
		follow = Follow.new(level, level.hero, 205.0)
		follow.start_at(follow.beside())
	modulate.a = 0.0 if called else 1.0
	var h: HeroBody = level.hero
	position = follow.pos if follow != null else h.global_position + Vector2(-90.0 * h.facing, -40.0)
	if not trial:                                             # the small permanent perk (V7 catalog)
		var perk: Dictionary = def.get("perk", {})
		match String(perk.get("id", "")):
			"knockback":
				h.knock_k = float(perk.get("value", 0.8))
			"oxygen":
				h.air_k = float(perk.get("value", 1.15))
			"dew_trail":
				level.set_meta("dew_trail", true)
			"soft_fall":                                      # TASK_49 (Capling): a long fall does no harm
				level.set_meta("soft_fall", true)
			"shield_half_heart":                              # TASK_51 (Antlet; the owner after Q162): see level.gd _lose
				if perk_allowed(level):
					level.set_meta("shield_half", true)
			"thorn_safe":                                     # Burrling (TASK_48): a marked thorn root (OB53) does not hurt
				level.set_meta("thorn_safe", true)
	Snd.play("dew", -6.0, 1.3)


func cooldown() -> float:
	var up: int = int(Economy.state.get("inv", {}).get("aux_up", {}).get(id, 0))
	return float(def.power.get("cooldown", 6.0)) * pow(float(Inventory.aux_defs().get("upgrade_cooldown_k", 0.85)), up)


## its power, from its own button (true = it did something)
func use() -> bool:
	if cool > 0.0 or _leave >= 0.0:
		return false
	var h: HeroBody = level.v6.actor() if level.get("v6") != null else level.hero
	var did := false
	var way := _door_near(h, float(def.power.get("reach", 320.0)))
	if follow != null and way != null and _errand == null and not h.swimming:      # it goes to its door itself and opens it there
		_errand = way
		follow.go(Vector2(way.global_position.x + 46.0 * signf(global_position.x - way.global_position.x + 0.01), way.global_position.y))
		Snd.play("dew", -4.0, 1.2)
		return true
	match String(def.power.id):
		"double_jump":                                        # Nimbeak: a puff of cloud under the feet in the air
			if not h.is_on_floor() and not h.swimming:
				h.velocity.y = -HeroBody.JUMP_V * 0.9
				_puff = 0.6
				did = true
				for c in get_tree().get_nodes_in_group("v6_crack"):     # TASK_46 (L3-B): its cloud puff opens its own cloud-nest door
					if (c as Node2D).global_position.distance_to(h.global_position) < float(def.power.get("reach", 320.0)) and bool(c.call("can_open", id)):
						c.call("open_by", self)
						break
		"crack_wall":                                         # Shardling: shows and breaks a hidden cracked wall near it
			var best: Node2D = null
			for c in get_tree().get_nodes_in_group("v6_crack"):
				var dist := (c as Node2D).global_position.distance_to(h.global_position)
				if dist < float(def.power.get("reach", 320.0)) and bool(c.call("can_open", id)) and (best == null or dist < best.global_position.distance_to(h.global_position)):
					best = c
			if best != null:
				best.call("open_by", self)
				did = true
		"roll":                                               # Burrling (TASK_48): curled up, a fast roll along the ground
			if h.is_on_floor() and not h.swimming:
				_puff = float(def.power.get("secs", 0.7))
				did = true
				_open_near(h, float(def.power.get("reach", 320.0)))    # (L5-B: it rolls through its own narrow tunnel)
		"pound":                                              # Rootstomp (TASK_48 B): a stamp that opens a root knot near it
			if h.is_on_floor() and not h.swimming and _open_near(h, float(def.power.get("reach", 320.0))):
				_puff = 0.6
				did = true
		"pollen_light":                                       # TASK_50 (Dustwing): pollen that lights the dark for a while
			_puff = float(def.power.get("secs", 10.0))
			did = true
			for n in get_tree().get_nodes_in_group("v6_night"):
				n.set("pollen", float(def.power.get("secs", 10.0)))
			_open_near(h, float(def.power.get("reach", 320.0)))   # TASK_51 (L8-A): its light also shows the dark nook's gift
		"horn_calm":                                          # TASK_51 (Antlet): its horn's light calms the dudaks near it: no fight
			for e in get_tree().get_nodes_in_group("enemy"):
				if String(e.get("id")) == "murkling" and e.get("released") != true and (e as Node2D).global_position.distance_to(h.global_position) < float(def.power.get("radius", 520.0)):
					e.call("release")
					did = true
			if did:
				_puff = 1.0
		"cap_spring":                                         # TASK_49 (Capling): a one-shot spring mushroom at his feet
			if h.is_on_floor() and not h.swimming:
				_puff = 0.6
				did = true
				h.velocity.y = -V6Mush.SPRING_V
				h.state = "jump"
		"water_lamp":                                         # Brinelet: light under water and 5 s more air
			if h.swimming:
				h.breath = minf(HeroBody.BREATH_MAX * h.air_k + float(def.power.get("air", 5.0)), h.breath + float(def.power.get("air", 5.0)))
				_open_near(h, float(def.power.get("reach", 320.0)))   # (Q155: under water its light also finds the hidden room)
				_puff = 1.2
				did = true
			elif _open_near(h, float(def.power.get("reach", 320.0))):      # TASK_49 (L6-B): its lamp shows the sunken cellar's chest
				_puff = 1.2
				did = true
	if did:
		cool = cooldown()
		if called:
			_shown = maxf(1.6, _puff + 0.6)
			global_position = h.global_position + Vector2(-70.0 * h.facing, -20.0)
		used += 1
		Snd.play("dew", -4.0, 0.8)
	else:
		Snd.play("deny", -8.0)
		level.say_queued(Strings.t("aux_nothing_" + String(def.power.id)), 2.4, "aux_nothing_" + String(def.power.id))
	return did


func _open_near(h: HeroBody, reach: float) -> bool:
	for c in get_tree().get_nodes_in_group("v6_crack"):
		if (c as Node2D).global_position.distance_to(h.global_position) < reach and bool(c.call("can_open", id)):
			c.call("open_by", self)
			return true
	return false


## the trial is over: it waves and goes (its door stays open)
func leave() -> void:
	_leave = 1.2


func _process(delta: float) -> void:
	_t += delta
	cool = maxf(0.0, cool - delta)
	_puff = maxf(0.0, _puff - delta)
	var h: HeroBody = level.v6.actor() if level.get("v6") != null else level.hero
	if h == null:
		return
	if _lamp != null:
		_lamp.modulate.a = move_toward(_lamp.modulate.a, (0.75 if _puff > 0.0 else 0.45) if h.swimming else 0.0, delta * 1.5)
	if _puff > 0.0 and String(def.power.id) == "roll":          # the roll carries him (on top of his own run)
		h.wind_x = h.facing * float(def.power.get("speed", 520.0))
		h.wind_hold = 3
	if _leave >= 0.0:
		_leave -= delta
		position += Vector2(0, -160.0) * delta
		modulate.a = clampf(_leave / 1.2, 0.0, 1.0)
		rig.pose = "happy"
		rig.tick(delta, 0.0)
		if _leave <= 0.0:
			if level.has_meta("aux") and level.get_meta("aux") == self:
				level.remove_meta("aux")
			queue_free()
		return
	if follow != null:
		_walk(delta)
		return
	if called:                                                    # (step 129: there only while its power works, then off and up)
		_shown = maxf(0.0, _shown - delta)
		modulate.a = move_toward(modulate.a, 1.0 if _shown > 0.45 else 0.0, delta * 4.0)
	var want := h.global_position + Vector2(-95.0 * h.facing, -54.0 + sin(_t * 2.4) * 8.0)
	if called and _shown < 0.45:
		want += Vector2(-160.0 * h.facing, -120.0)
	var before := position
	position = position.lerp(want, 1.0 - exp(-delta * 4.0))
	var v := (position - before) / maxf(delta, 0.001)
	rig.facing = h.facing
	rig.pose = "special" if _puff > 0.0 else ("run" if absf(v.x) > 120.0 else "idle")
	rig.tick(delta, v.x)
	queue_redraw()


## step 132: over the hero's trail; at its door it uses its power
func _walk(delta: float) -> void:
	if _errand != null and (not is_instance_valid(_errand) or follow.arrived()):
		if is_instance_valid(_errand) and bool(_errand.call("can_open", id)):
			_errand.call("open_by", self)
			_puff = 0.7
			cool = cooldown()
			used += 1
		_errand = null
		follow.release()
	var v := follow.vel
	rig.facing = follow.face
	rig.pose = "special" if _puff > 0.0 else ("jump" if follow.mode in ["air", "climb"] else ("run" if absf(v.x) > 260.0 else ("walk" if absf(v.x) > 14.0 else "idle")))
	rig.tick(delta, v.x if follow.mode in ["ground", "swim"] else 0.0)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if follow != null and _leave < 0.0:
		follow.step(delta)
		position = follow.pos


func _draw() -> void:
	if _puff > 0.0 and String(def.power.id) == "double_jump":
		var h: HeroBody = level.v6.actor()
		KitArt.mid(self, "cloud", to_local(h.global_position + Vector2(0, 14)), 60.0 * _puff, Color(0.8, 0.88, 0.98, 0.85 * _puff))
	elif _puff > 0.0 and String(def.power.id) == "roll":      # the roll: a dusty earth-brown trail behind him (never white)
		var h: HeroBody = level.v6.actor()
		var at := to_local(h.global_position + Vector2(-30.0 * h.facing, -10))
		for i in 4:
			KitArt.mid(self, "ui/v4/cloud_c", at + Vector2(-i * 22.0 * h.facing, -i * 4.0), 34.0 - i * 4.0, Color(0.72, 0.55, 0.38, 0.75 * _puff))
	elif _puff > 0.0:                                         # the lantern: warm amber, never white (H6, rule 18)
		KitArt.glow(self, Vector2(0, -30), 90.0 * _puff, Color(1.0, 0.72, 0.29, 0.6 * _puff))
