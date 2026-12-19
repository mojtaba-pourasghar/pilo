class_name Murkling
extends Enemy
## EN01 Murkling: a small purple smoke creature that slides along the ground. It sees the hero in front, PUFFS UP (the
## telegraph: it swells, the eyes flare, a pink glow gathers), then spits a slow arcing ball of purple smoke, deflates
## (recover) and goes on. A jump on its head or a light arrow frees it.

const SPEED := 70.0
const SHOT_SPEED := 360.0

var big := false
var blue := false                 ## TASK_46 (L3-A): the BLUE murkling floats over the water (no gravity), its warning 0.7 s
var _float_y := INF
var _orb: Sprite2D                ## the glow that gathers at its mouth while it winds up (V5 orb, three sizes)


func _setup() -> void:
	rig_scale = 0.24
	body_w = 70.0
	body_h = 86.0
	tele_time = 0.6
	recover_time = 1.0
	if big:
		rig_scale = 0.33
		body_w = 96.0
		body_h = 118.0
		tele_time = 0.75
		tint = Color(0.72, 0.9, 1.0)
	if blue:
		tele_time = 0.7
		tint = Color(0.55, 0.82, 1.05)


func _init() -> void:
	id = "murkling"
	facing = -1.0


func _think(delta: float) -> void:
	match state:
		"patrol":
			velocity.x = facing * SPEED
			_gravity_step(delta)
			if is_on_wall() or (facing > 0.0 and global_position.x > home_x + range_x) or (facing < 0.0 and global_position.x < home_x - range_x):
				facing = -facing
			if cooldown <= 0.0 and sees_hero(560.0, 260.0):
				goto("telegraph")
		"telegraph":
			velocity.x = 0.0
			_gravity_step(delta)
			face_hero()
			if state_t < delta * 1.5 and rig is CreatureRig:
				(rig as CreatureRig).roar = 1.0         # it growls before it spits
				Snd.play("beast_roar", -13.0, 1.35 if not big else 1.1)
			if state_t >= tele_time:
				goto("attack")
		"attack":
			velocity.x = 0.0
			_gravity_step(delta)
			if state_t >= 0.12:
				_spit()
				goto("recover")
		"recover":
			velocity.x = 0.0
			_gravity_step(delta)
			if state_t >= recover_time:
				cooldown = cooldown_time
				goto("patrol")


## TASK_38 row 4: the wind-up shows: a swirling ball of smoke grows at the mouth (three sizes of the V5 orb) and rings a rising shimmer
func _charge_orb(g: float) -> void:
	if _orb == null:
		_orb = Sprite2D.new()
		_orb.material = BowShot._add()
		_orb.z_index = 30
		add_child(_orb)
	if state != "telegraph" or g <= 0.02:
		_orb.visible = false
		return
	if not _orb.visible:
		Snd.play("enemy_charge", -8.0, 1.1 if not big else 0.9)
	_orb.visible = true
	_orb.texture = Enemy.v5("shot_orb_%d" % (0 if g < 0.4 else (1 if g < 0.75 else 2)))
	_orb.position = Vector2(facing * 36.0, -body_h * 0.62)
	_orb.rotation = state_t * 5.0
	_orb.scale = Vector2.ONE * lerpf(0.06, 0.2, g) * (1.35 if big else 1.0)
	_orb.modulate = Color(0.35, 0.7, 0.8, 0.4 + 0.5 * g) if blue else Color(1, 1, 1, 0.4 + 0.6 * g)   # (blue: a teal glow, additive, never a white core: rule 18)


func _spit() -> void:
	var from := global_position + Vector2(facing * 34.0, -body_h * 0.7)
	# TASK_38 row 4: it AIMS: a lob that reaches his chest where he stands (a little ahead of him if he runs), so a bolt really lands on a hero who
	# does not react; he dodges by jumping over it, stepping out of the way, hiding in a bush or under the cloak
	var target := (hero.global_position + Vector2(0, -75.0)) if hero != null else from + Vector2(facing * 300.0, 60.0)
	var dx := target.x - from.x
	var t_fly := clampf(absf(dx) / SHOT_SPEED, 0.5, 1.1)
	if hero != null:
		dx += hero.velocity.x * t_fly * 0.55
	var vx := dx / t_fly
	var vy := ((target.y - from.y) - 0.5 * 520.0 * t_fly * t_fly) / t_fly
	spawn_bolt(from, Vector2(vx, vy), 520.0, 0.3 if not big else 0.4, 1 if not big else 2)
	if _orb != null:
		_orb.visible = false


## The V3 puff rig (CreatureRig) carries the life (steps, breath, blinks, plumes); here only the attack's swelling is added.
func _animate(delta: float) -> void:
	var g := tele()
	var swell := 1.0 + 0.28 * g
	if state == "recover":
		swell = lerpf(0.82, 1.0, clampf(state_t / recover_time, 0.0, 1.0))
	elif state == "attack":
		swell = 1.35
	_charge_orb(g)
	var puffed := rig as CreatureRig
	if not puffed.menace:
		puffed.set_menace(true)                 # TASK_37 row 5: frowning eyes, smoke teeth and smoke arms (until the V5 sheet)
	puffed.speed = velocity.x
	puffed.mood = "alert" if state in ["telegraph", "attack"] else ("walk" if absf(velocity.x) > 10.0 else "idle")
	puffed.tick(delta)
	(rig.bones["body"] as Node2D).scale *= swell
	rig.position.x = sin(phase * 60.0) * 3.0 * g
	_glow.modulate = Color(1.0, 0.35, 0.85, _glow.modulate.a)


## the blue one rides the water: it keeps its height and bobs (rule 22); the others fall as before
func _gravity_step(delta: float) -> void:
	if not blue:
		super(delta)
		return
	if _float_y == INF:
		_float_y = global_position.y
	velocity.y = (_float_y + sin(Time.get_ticks_msec() / 400.0) * 7.0 - global_position.y) * 4.0
