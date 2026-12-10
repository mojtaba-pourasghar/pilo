class_name Murkling
extends Enemy
## EN01 Murkling: a small purple smoke creature that slides along the ground. It sees the hero in front, PUFFS UP (the
## telegraph: it swells, the eyes flare, a pink glow gathers), then spits a slow arcing ball of purple smoke, deflates
## (recover) and goes on. A jump on its head or a light arrow frees it.

const SPEED := 70.0
const SHOT_SPEED := 360.0

var big := false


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


func _spit() -> void:
	var from := global_position + Vector2(facing * 34.0, -body_h * 0.7)
	var dx := absf(hero.global_position.x - global_position.x) if hero else 300.0
	var vx := facing * clampf(dx * 0.9, 220.0, SHOT_SPEED)
	spawn_shot("smoke_fly", "smoke_hit", from, Vector2(vx, -300.0), 520.0, 0.3)


## The V3 puff rig (CreatureRig) carries the life (steps, breath, blinks, plumes); here only the attack's swelling is added.
func _animate(delta: float) -> void:
	var g := tele()
	var swell := 1.0 + 0.28 * g
	if state == "recover":
		swell = lerpf(0.82, 1.0, clampf(state_t / recover_time, 0.0, 1.0))
	elif state == "attack":
		swell = 1.35
	var puffed := rig as CreatureRig
	if not puffed.menace:
		puffed.set_menace(true)                 # TASK_37 row 5: frowning eyes, smoke teeth and smoke arms (until the V5 sheet)
	puffed.speed = velocity.x
	puffed.mood = "alert" if state in ["telegraph", "attack"] else ("walk" if absf(velocity.x) > 10.0 else "idle")
	puffed.tick(delta)
	(rig.bones["body"] as Node2D).scale *= swell
	rig.position.x = sin(phase * 60.0) * 3.0 * g
	_glow.modulate = Color(1.0, 0.35, 0.85, _glow.modulate.a)
