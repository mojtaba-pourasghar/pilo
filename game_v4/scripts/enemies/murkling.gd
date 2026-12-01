class_name Murkling
extends Enemy
## EN01 Murkling: a small purple smoke creature that slides along the ground. It sees the hero in front, PUFFS UP (the
## telegraph: it swells, the eyes flare, a pink glow gathers), then spits a slow arcing ball of purple smoke, deflates
## (recover) and goes on. A jump on its head or a light arrow frees it.

const SPEED := 70.0
const SHOT_SPEED := 360.0


func _setup() -> void:
	rig_scale = 0.32
	body_w = 70.0
	body_h = 86.0
	tele_time = 0.6
	recover_time = 1.0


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


func _animate(_delta: float) -> void:
	var t := phase
	var g := tele()
	var swell := 1.0 + 0.28 * g
	if state == "recover":
		swell = lerpf(0.82, 1.0, clampf(state_t / recover_time, 0.0, 1.0))
	elif state == "attack":
		swell = 1.35
	var bob := sin(t * 5.0) * 0.03
	var b := rig.bones["body"] as Node2D
	b.scale = Vector2(swell * (1.0 - bob), swell * (1.0 + bob) * (1.0 if state != "recover" else 0.95))
	var shake := sin(phase * 60.0) * 3.0 * g
	rig.position.x = shake
	for n in ["wing_l", "wing_r"]:
		rig.set_angle(n, sin(t * 9.0) * 0.22 * (1.0 + g * 2.0) * (1.0 if n == "wing_l" else -1.0))
	for n in ["eye_l", "eye_r"]:
		(rig.bones[n] as Node2D).scale = Vector2.ONE * (1.0 + 0.5 * g + (0.3 if state == "attack" else 0.0))
	for n in ["wisp_l", "wisp_r"]:
		rig.set_angle(n, sin(t * 3.0 + (0.0 if n == "wisp_l" else 1.7)) * 0.3)
	_glow.modulate = Color(1.0, 0.35, 0.85, _glow.modulate.a)
