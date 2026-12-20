class_name Enemy
extends CharacterBody2D
## The chapter-1 enemies (TASK_07). Every enemy is a painted part-rig (PartRig, data/rig_<id>.json, built by
## tools/build_rig_enemies.py) and runs the same cycle:
##     idle / patrol  ->  TELEGRAPH (>= 0.4 s, a clear visual warning)  ->  ATTACK  ->  RECOVER  ->  patrol ...
## and ends in RELEASED: the light arrow (or a jump on its head) FREES the creature (purple smoke fades, a small happy
## creature hops away). Nothing is killed and nothing bleeds (ages 8-15). TASK_25: an attack or a projectile that reaches the hero shoves
## him back AND takes one heart (Level.hurt: 1.5 s blinking safety, a small "ouch"); level 1 (both parts) has no lives, so nothing is taken
## there; the stump guard (never hostile) and the moth's pollen only shove. The creature's own "life" is its freedom, never its death.
## Subclasses (enemies/*.gd) fill in: _think (the behaviour), _animate (the puppet), and the numbers below.

signal state_changed(new_state: String)
signal released_signal(enemy: Enemy)
signal pushed_hero(strength: float)

const TELEGRAPH_MIN := 0.4

var id := "murkling"
var look := ""                    ## rig manifest to wear instead of the one of `id` (level 1: Murkling puffs, Q54)
var tint := Color.WHITE
var level: Node = null
var hero: HeroBody = null
var rig: PartRig
var state := "patrol"
var state_t := 0.0
var facing := -1.0
var home_x := 0.0
var range_x := 220.0
var body_w := 80.0
var body_h := 90.0
var rig_scale := 0.32
var tele_time := 0.55
var recover_time := 1.0
var cooldown := 0.0
var cooldown_time := 2.4
var history: Array = []          ## [[state, time], ...]: the cycle (the tests read it)
var clock := 0.0
var phase := 0.0
var gravity := 2400.0
var ground_mask := 1
var _glow: Sprite2D
var _fx_tex := {}
var released := false
var power_max := 0                  ## TASK_28 row 5: how many strikes of light the murk takes (0: not counted yet)
var power := 0
var _bar: Control
var _rel_t := 0.0
var interim          ## TASK_23C: the interim whole-picture look (data/interim_sprites.json); the old part rig stays hidden
var _interim_wrap: Node2D
const INTERIM_IDS := {"barkshield": "en02_barkshield", "spinroot": "en06_spinroot", "stiltmurk": "en04_stiltmurk", "stumpguard": "en07_stumpguard", "murkangler": "en03_murkangler", "murkmoth": "en05_murkmoth"}
var rigless := false                ## TASK_20: no part rig at all (new art not rigged yet): only the interim whole picture shows (Stiltmurk, Stumpguard)
var _freed_sp: Sprite2D             ## rigless: the freed creature's picture, hopping away after release


func _ready() -> void:
	_setup()
	collision_layer = 8
	collision_mask = ground_mask
	add_to_group("strikeable")
	add_to_group("enemy")
	var shape := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = body_w * 0.5
	cap.height = maxf(body_h, body_w + 2.0)
	shape.shape = cap
	shape.position = Vector2(0, -cap.height * 0.5)         # the capsule stands exactly on the ground
	add_child(shape)
	if not rigless:
		var wear := look if look != "" else id
		rig = CreatureRig.new() if wear == "murkling" else PartRig.new()
		rig.position.y = 4.0                      # its feet stand in the grass
		add_child(rig)
		rig.build(wear)
		rig.modulate = tint
		rig.scale = Vector2(facing * rig_scale, rig_scale)
	_make_interim()
	if rig != null and rig.bones.has("released"):
		(rig.bones["released"] as Node2D).visible = false
	for n in ["smoke_fly", "smoke_hit", "smoke_fade", "pollen_fly", "pollen_cloud", "pollen_hit", "pollen_fade"]:
		_fx_tex[n] = load("res://art/enemy_fx/%s.png" % n)
	_glow = Sprite2D.new()
	_glow.texture = BowShot._soft_dot()
	_glow.material = BowShot._add()
	_glow.modulate = Color(1, 0.85, 0.4, 0.0)
	_glow.z_index = 12
	add_child(_glow)
	home_x = global_position.x
	if hero == null:
		hero = get_tree().get_first_node_in_group("hero") as HeroBody
	_ignore_hero()
	goto("patrol")


## The hero shares the ground's collision layer: the enemy must not shove him or be a wall for him (touching is handled in code).
func _ignore_hero() -> void:
	if hero != null:
		add_collision_exception_with(hero)
		hero.add_collision_exception_with(self)


## The interim look (placeholder_anim: true in data/interim_sprites.json): one whole painted picture with procedural life
## replaces the part rig on screen; the enemy's logic (states, touch, release) is untouched and the rig keeps running
## unseen (the tests and the behaviours read it). The freed creature of the rig still hops away.
func _make_interim() -> void:
	if not INTERIM_IDS.has(id) or look != "":
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/interim_sprites.json"))
	var e: Dictionary = d.enemies.get(INTERIM_IDS[id], {})
	if e.is_empty() or e.get("murk") == null:
		return
	interim = BatView.new() if id == "murkmoth" else InterimSprite.new()       # TASK_36 row 2: the bat beats its wings (BatView)
	if hit_flash() == WARM_FLASH:
		interim.set("flash", WARM_FLASH)
	interim.tex = load(String(e.murk))
	interim.h = body_h * 1.55
	_interim_wrap = Node2D.new()
	_interim_wrap.z_index = 5
	_interim_wrap.scale.x = facing
	_interim_wrap.add_child(interim)
	add_child(_interim_wrap)
	if rig != null:
		for n in rig.bones:
			(rig.bones[n] as Node2D).visible = false


func _drive_interim() -> void:
	if interim == null:
		return
	_interim_wrap.scale.x = facing if absf(velocity.x) > 5.0 or state == "telegraph" else _interim_wrap.scale.x
	if interim is BatView:
		interim.state = {"patrol": "walk", "telegraph": "hover", "attack": "attack", "recover": "droop", "dive": "dive", "rise": "walk"}.get(state, "idle")
		return
	match state:
		"patrol":
			interim.state = "walk" if absf(velocity.x) > 20.0 else "idle"
		"attack":
			interim.state = "attack"
		_:
			interim.state = "idle"
	if state == "telegraph":
		interim.position.x = sin(clock * 60.0) * 3.0 * tele()


func _setup() -> void:
	pass


func goto(s: String) -> void:
	state = s
	state_t = 0.0
	history.append([s, clock])
	_enter(s)
	state_changed.emit(s)


func _enter(_s: String) -> void:
	pass


func hit_center() -> Vector2:
	return global_position + Vector2(0, -body_h * 0.55)


## The warning: a glow that swells and a shake; subclasses add their own pose (_animate reads `tele()`).
func tele() -> float:
	return clampf(state_t / tele_time, 0.0, 1.0) if state == "telegraph" else 0.0


func _physics_process(delta: float) -> void:
	clock += delta
	state_t += delta
	cooldown = maxf(0.0, cooldown - delta)
	if released:
		return
	if hero == null:
		hero = get_tree().get_first_node_in_group("hero") as HeroBody
	_think(delta)
	_touch_hero()


func _think(_delta: float) -> void:
	pass


func _process(delta: float) -> void:
	phase += delta
	if rig == null and not rigless:
		return
	if released:
		_released_anim(delta)
		return
	_animate(delta)
	_drive_interim()
	var g := tele()
	_glow.position = Vector2(0, -body_h * 0.55)
	_glow.scale = Vector2.ONE * (0.6 + 1.6 * g)
	_glow.modulate.a = 0.7 * g * (0.8 + 0.2 * sin(phase * 30.0))
	if rig != null:
		rig.scale = Vector2(facing * rig_scale, rig_scale)


func _animate(_delta: float) -> void:
	pass


## Does the hero see this enemy in front of it (within `dist`, vertical slack `dy`)?
func sees_hero(dist: float, dy: float) -> bool:
	if hero == null:
		return false
	var d := hero.global_position - global_position
	return absf(d.x) < dist and absf(d.y) < dy and signf(d.x) == facing


func face_hero() -> void:
	if hero != null:
		facing = signf(hero.global_position.x - global_position.x) if absf(hero.global_position.x - global_position.x) > 8.0 else facing


## Touching a creature never hurts: it shoves the hero away (level 1 has no lives; later levels take the heart in the
## economy layer, not here).
func _touch_hero() -> void:
	if hero == null or state == "recover":
		return
	# a jump onto its head: the hero's feet come down on the top of the body
	var dx := hero.global_position.x - global_position.x
	var top_y := global_position.y - body_h
	if hero.velocity.y > 120.0 and absf(dx) < body_w * 0.5 + 24.0 and hero.global_position.y > top_y - 26.0 and hero.global_position.y < top_y + 40.0:
		_on_touch(Vector2(dx, -1.0), true)
		return
	var c := global_position + Vector2(0, -body_h * 0.5)
	var hc := hero.global_position + Vector2(0, -75)
	if c.distance_to(hc) < body_w * 0.5 + 34.0:
		_on_touch(hc - c, false)


func _on_touch(delta_v: Vector2, from_above := false) -> void:
	if from_above and _stompable():
		hero.velocity.y = -820.0
		release()
	else:
		push_hero(signf(delta_v.x) if absf(delta_v.x) > 4.0 else facing, 520.0)


func _stompable() -> bool:
	return true


func push_hero(dir_x: float, power: float, harm := true) -> void:
	if hero == null:
		return
	# TASK_37 row 1: an attack takes one heart (Level.hurt: knock-back + 1.2 s blink; the safety takes none), no blood; a spit half
	if harm and level != null and level.has_method("hurt") and level.hurt(global_position.x, id):
		pushed_hero.emit(power)
		return
	hero.velocity = Vector2(dir_x * power, -420.0)
	hero.bumped.emit()
	pushed_hero.emit(power)


## The light arrow (or a stomp) arrives. `by` is the arrow (it has a velocity) or the hero.
func hit(by: Node = null) -> void:
	if released:
		return
	if not _can_be_freed(by):
		_deflect()
		return
	if power_max == 0:
		power_max = _power_for()
		power = power_max
	power -= 1
	_show_power()
	if power > 0:
		_struck(by)
		return
	release()


func _in_level_one() -> bool:
	return level != null and level.get("data") is Dictionary and bool(level.data.get("l1", false))


## Level 1: a puff takes two strikes, a big one three; elsewhere one.
func _power_for() -> int:
	if not _in_level_one():
		return 1
	return 3 if get("big") == true else 2


## A strike that does not free it yet: a white blink, a start backwards, a spark.
func _struck(by: Node) -> void:
	if by != null and by.get("ranged") == false:          # Q100: the grandfather's hammer: the owner's golden hit + our stone dust
		HammerHit.spawn(get_parent(), hit_center(), 2)
	else:
		_spark(hit_center())
	Snd.play("arrow", -2.0)
	var from_x: float = (by as Node2D).global_position.x if by is Node2D else (hero.global_position.x if hero != null else global_position.x - 1.0)
	var tw := create_tween()
	tw.tween_property(self, "position:x", position.x + signf(global_position.x - from_x + 0.01) * 38.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	modulate = hit_flash()
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.28)


## Q143 (8-ج): from level 3 on the hit blink is warm amber (no white, rule 18): the level's data says "hit_flash": "warm".
## Levels 1 and 2 (locked) keep the old white blink.
const WARM_FLASH := Color(1.9, 1.3, 0.62)
func hit_flash() -> Color:
	if level != null and level.get("data") is Dictionary and String((level.get("data") as Dictionary).get("hit_flash", "")) == "warm":
		return WARM_FLASH
	return Color(2.2, 2.2, 2.2)


## The strength left, over its head, in the painted bar of the kit.
func _show_power() -> void:
	if power_max < 2:
		return
	if _bar == null:
		_bar = Control.new()
		_bar.z_index = 30
		_bar.position = Vector2(-45.0, -body_h - 46.0)
		_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for art in ["f_bar", "f_bar_fill"]:
			var r := TextureRect.new()
			r.name = art
			r.texture = V4.tex(art)
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_bar.add_child(r)
		(_bar.get_node("f_bar") as Control).size = Vector2(90.0, 30.0)
		(_bar.get_node("f_bar_fill") as Control).position = Vector2(7.0, 6.0)
		add_child(_bar)
	var fill := _bar.get_node("f_bar_fill") as Control
	fill.visible = power > 0
	fill.size = Vector2(76.0 * float(maxi(power, 0)) / float(power_max), 18.0)


func _can_be_freed(_by: Node) -> bool:
	return true


func _deflect() -> void:
	if interim != null:
		interim.hit()
	_spark(hit_center())


func _spark(at: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = BowShot._soft_dot()
	s.material = BowShot._add()
	s.global_position = at
	s.modulate = Color(1, 0.95, 0.7, 0.9)
	s.scale = Vector2(0.3, 0.3)
	s.z_index = 40
	get_parent().add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector2(1.1, 1.1), 0.25)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.25)
	tw.tween_callback(s.queue_free)


## Set free: no harm done. The smoke around it fades, and a small happy creature hops away.
func release() -> void:
	if released:
		return
	released = true
	if _bar != null:
		_bar.queue_free()
		_bar = null
	if _in_level_one():
		_give_coins(2)
	_rel_t = 0.0
	state = "released"
	state_t = 0.0
	history.append(["released", clock])
	remove_from_group("strikeable")
	collision_layer = 0
	velocity = Vector2.ZERO
	if rig != null:
		for n in rig.bones:
			(rig.bones[n] as Node2D).visible = n == "released"
	elif INTERIM_IDS.has(id):
		_make_freed_picture()
	_glow.modulate.a = 0.0
	# the smoke puff: a purple cloud that grows and fades where it stood
	var puff := Sprite2D.new()
	puff.texture = _fx_tex.smoke_hit
	puff.global_position = hit_center()
	puff.scale = Vector2(0.25, 0.25)
	puff.z_index = 35
	get_parent().add_child(puff)
	var tw := puff.create_tween()
	tw.tween_property(puff, "scale", Vector2(0.65, 0.65), 0.6)
	tw.parallel().tween_property(puff, "modulate:a", 0.0, 0.8)
	tw.tween_callback(puff.queue_free)
	if interim != null:
		interim.free_it()
	_spark(hit_center())
	if level != null and level.has_method("add_dew"):
		level.add_dew(3)
	Snd.play("free", -3.0)
	if level != null and level.get("companion") != null:
		get_tree().create_timer(0.45).timeout.connect(Snd.play.bind("fox", -4.0, 1.0))
	released_signal.emit(self)
	state_changed.emit("released")


## Freed: two coins hop out of the light and into the count.
func _give_coins(n: int) -> void:
	Economy.add_coins(n)
	level.coins_got += n
	Snd.play("coin", -4.0)
	for i in n:
		var c := Sprite2D.new()
		c.texture = V4.tex("i_coin")
		c.scale = Vector2.ONE * (34.0 / c.texture.get_height())
		c.global_position = hit_center()
		c.z_index = 40
		get_parent().add_child(c)
		var tw := c.create_tween()
		tw.tween_property(c, "position", c.position + Vector2((i - (n - 1) * 0.5) * 60.0, -110.0), 0.35).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "position:y", c.position.y - 150.0, 0.3)
		tw.parallel().tween_property(c, "modulate:a", 0.0, 0.3)
		tw.tween_callback(c.queue_free)


## Rigless: the freed creature's whole picture (interim, placeholder_anim) appears where the murk stood and hops away.
func _make_freed_picture() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/interim_sprites.json"))
	var e: Dictionary = d.enemies.get(INTERIM_IDS[id], {})
	if e.get("freed") == null:
		return
	var tex: Texture2D = load(String(e.freed))
	_freed_sp = Sprite2D.new()
	_freed_sp.texture = tex
	_freed_sp.centered = false
	var k := body_h * 1.1 / float(tex.get_height())
	_freed_sp.scale = Vector2(k * facing, k)
	_freed_sp.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
	_freed_sp.z_index = 5
	add_child(_freed_sp)


func _released_anim(delta: float) -> void:
	_rel_t += delta
	if rig == null:
		if _freed_sp != null:
			var hop0 := absf(sin(_rel_t * 7.0)) * 40.0 * clampf(1.0 - _rel_t / 3.0, 0.0, 1.0)
			_freed_sp.position = Vector2(0.0, -hop0)
		if _rel_t > 1.6:
			modulate.a = clampf(1.0 - (_rel_t - 1.6) / 0.9, 0.0, 1.0)
		if _rel_t > 2.5:
			queue_free()
		return
	var b := rig.bones["released"] as Node2D
	var hop := absf(sin(_rel_t * 7.0)) * 40.0 * clampf(1.0 - _rel_t / 3.0, 0.0, 1.0)
	b.position = Vector2(0.0, -hop / rig_scale)
	rig.scale = Vector2(facing * rig_scale * 0.9, rig_scale * 0.9 * (1.0 + 0.06 * sin(_rel_t * 14.0)))
	if _rel_t > 1.6:
		modulate.a = clampf(1.0 - (_rel_t - 1.6) / 0.9, 0.0, 1.0)
	if _rel_t > 2.5:
		queue_free()


## Gravity + walking on the ground (patrol creatures).
func _gravity_step(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, 1500.0)
	move_and_slide()


## A projectile of the enemies (smoke spit, pollen): it pushes the hero back, never hurts.
class Shot extends Node2D:
	var velocity := Vector2.ZERO
	var gravity := 0.0
	var tex_fly: Texture2D
	var tex_hit: Texture2D
	var hero: HeroBody
	var life := 0.0
	var size := 0.3
	var push := 460.0
	var done := false
	var _s: Sprite2D
	var _f := 0.0
	var hit_hero := false
	var harm := true            ## TASK_25: takes a heart (the moth's pollen only shoves)
	var kind := ""
	var bolt := false           ## TASK_38 row 4 (V5-11 art): the smoke bolt: additive picture, a glow, a spark trail, a four-stage burst, sound
	var halves := 1             ## how much health the bolt takes (half hearts)
	var _trail := 0.0
	var _stage := -1
	var _glow: Sprite2D
	var covered := false        ## it died on the bush / cloak that hides him: no harm

	func _ready() -> void:
		_s = Sprite2D.new()
		_s.texture = tex_fly
		_s.scale = Vector2.ONE * size
		add_child(_s)
		z_index = 28
		if bolt:
			var sp := velocity.length()
			_s.texture = Enemy.v5("shot_bolt_%d" % (2 if sp > 470.0 else (1 if sp > 340.0 else 0)))
			_s.material = BowShot._add()
			_s.scale = Vector2.ONE * size * 1.9
			_glow = Sprite2D.new()
			_glow.texture = BowShot._soft_dot()
			_glow.material = BowShot._add()
			_glow.modulate = Color(1.0, 0.55, 0.9, 0.75)
			_glow.scale = Vector2.ONE * 0.55
			add_child(_glow)
			Snd.play("enemy_shot", -6.0, randf_range(0.95, 1.1))

	func _physics_process(delta: float) -> void:
		if done and bolt:
			_f += delta
			var st := mini(3, int(_f / 0.11))
			if st != _stage:
				_stage = st
				_s.texture = Enemy.v5("shot_hit_%d" % st)
			_s.rotation = 0.0
			_s.scale = Vector2.ONE * size * (1.7 if not covered else 1.0) * (0.85 + 0.25 * _f / 0.45)
			_s.modulate.a = 1.0 - clampf((_f - 0.22) / 0.23, 0.0, 1.0)
			_glow.modulate.a = 0.75 * _s.modulate.a * (1.0 - clampf(_f / 0.2, 0.0, 1.0))
			if _f > 0.46:
				queue_free()
			return
		if done:
			_f += delta
			_s.scale = Vector2.ONE * size * (1.0 + _f * 3.0)
			_s.modulate.a = 1.0 - _f / 0.35
			if _f > 0.35:
				queue_free()
			return
		life += delta
		velocity.y += gravity * delta
		global_position += velocity * delta
		_s.rotation = velocity.angle() if (bolt or tex_fly.get_width() > tex_fly.get_height() * 1.3) else life * 4.0
		if bolt:
			_trail -= delta
			if _trail <= 0.0:
				_trail = 0.035
				_spark(global_position - velocity.normalized() * 26.0, 0.45)
		var to_hero := global_position.distance_to(hero.global_position + Vector2(0, -75)) if hero != null else 1e9
		if bolt and hero != null and hero.unseen and to_hero < 120.0:       # he is hidden (bush / cloak): the bolt bursts on the cover, harmless
			covered = true
			_end()
		elif hero != null and to_hero < 50.0:
			var lv: Node = hero.get_parent()
			if not (harm and lv != null and lv.has_method("hurt") and lv.hurt(global_position.x - signf(velocity.x), kind, halves)):
				hero.velocity = Vector2(signf(velocity.x) * push, -380.0)
				hero.bumped.emit()
			hit_hero = true
			_end()
		elif life > 3.0 or _on_ground():
			_end()

	func _on_ground() -> bool:
		var q := PhysicsPointQueryParameters2D.new()
		q.position = global_position
		q.collision_mask = 1
		var r := get_world_2d().direct_space_state.intersect_point(q, 1)
		for d in r:
			if d.collider is HeroBody:
				continue
			return true
		return false

	## one small ember that fades behind the bolt (and flies out of the burst)
	func _spark(at: Vector2, life_s: float, vel := Vector2.ZERO) -> void:
		var sp := Sprite2D.new()
		sp.texture = Enemy.v5("shot_spark_%d" % (randi() % 5))
		sp.material = BowShot._add()
		sp.global_position = at + Vector2(randf_range(-6, 6), randf_range(-6, 6))
		sp.rotation = randf() * TAU
		sp.scale = Vector2.ONE * randf_range(0.25, 0.5)
		sp.z_index = 27
		get_parent().add_child(sp)
		var tw := sp.create_tween().set_parallel(true)
		tw.tween_property(sp, "modulate:a", 0.0, life_s)
		tw.tween_property(sp, "scale", sp.scale * 0.3, life_s)
		tw.tween_property(sp, "global_position", sp.global_position + vel, life_s)
		tw.chain().tween_callback(sp.queue_free)

	func _end() -> void:
		done = true
		if bolt:
			_f = 0.0
			_stage = -1
			Snd.play("enemy_hit", -4.0 if not covered else -9.0, randf_range(0.92, 1.08))
			for i in 7:
				_spark(global_position, 0.5, Vector2.from_angle(randf() * TAU) * randf_range(40.0, 120.0))
			return
		_s.texture = tex_hit
		_s.scale = Vector2.ONE * size
		_s.rotation = 0.0


static var _v5_cache := {}


static func v5(name: String) -> Texture2D:
	if not _v5_cache.has(name):
		_v5_cache[name] = load("res://art/enemy_fx/v5/%s.png" % name)
	return _v5_cache[name]


## TASK_38 row 4: a smoke bolt of the V5 art (additive picture, glow, spark trail, sound); it takes `halves` of health from the hero unless he hides
func spawn_bolt(from: Vector2, vel: Vector2, grav: float, sz: float, halves := 1) -> Shot:
	return Enemy.fire_bolt(get_parent(), hero, id, from, vel, grav, sz, halves)


## the same for anything that spits smoke (the chasing smoke beast): a lob from `from` that lands on `target` in `t_fly` seconds
static func fire_bolt(parent: Node, hero: HeroBody, kind: String, from: Vector2, vel: Vector2, grav: float, sz: float, halves := 1) -> Shot:
	var s := Shot.new()
	s.bolt = true
	s.harm = true
	s.kind = kind
	s.tex_fly = v5("shot_bolt_1")
	s.tex_hit = v5("shot_hit_0")
	s.hero = hero
	s.velocity = vel
	s.gravity = grav
	s.size = sz
	s.halves = halves
	s.global_position = from
	parent.add_child(s)
	return s


static func lob(from: Vector2, target: Vector2, t_fly: float, grav: float) -> Vector2:
	return Vector2((target.x - from.x) / t_fly, ((target.y - from.y) - 0.5 * grav * t_fly * t_fly) / t_fly)


func spawn_shot(tex: String, hit_tex: String, from: Vector2, vel: Vector2, grav: float, sz: float, push_power := 460.0, harm := true) -> Shot:
	var s := Shot.new()
	s.harm = harm
	s.kind = id
	s.tex_fly = _fx_tex[tex]
	s.tex_hit = _fx_tex[hit_tex]
	s.hero = hero
	s.velocity = vel
	s.gravity = grav
	s.size = sz
	s.push = push_power
	s.global_position = from
	get_parent().add_child(s)
	return s


static func make(kind: String, at: Vector2, lvl: Node, rng := 220.0) -> Enemy:
	var e: Enemy
	match kind:
		"murkling":
			e = Murkling.new()
		"murkling_big":                       # a big blue-grey puff (level 1, in the place of the Barkshield)
			e = Murkling.new()
			(e as Murkling).big = true
		"murkling_blue":                      # TASK_46 (L3-A): floats on the water, drops murk, 0.7 s warning, one hit frees it
			e = Murkling.new()
			(e as Murkling).blue = true
		"murkling_moth":                      # a floating puff with the moth's flight and dust (level 1, in the place of the Murkmoth)
			e = Murkmoth.new()
			e.look = "murkling"
			e.tint = Color(1.05, 0.82, 1.1)
		"barkshield":
			e = Barkshield.new()
		"murkmoth":
			e = Murkmoth.new()
		"stiltmurk":
			e = Stiltmurk.new()
		"stumpguard":
			e = Stumpguard.new()
		"murkangler":
			e = Murkangler.new()
		_:
			e = Spinroot.new()
	e.position = at
	e.level = lvl
	e.range_x = rng
	return e
