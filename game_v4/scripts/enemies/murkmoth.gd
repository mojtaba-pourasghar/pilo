class_name Murkmoth
extends Enemy
## EN05 Murkmoth: a big moth that flies in a wave. When the hero is near below it hovers and SPREADS its wings wide
## with a fast tremble (the telegraph), then dusts a fan of three purple pollen clouds, droops (recover) and flies on.
## A light arrow in the air (or a stomp from above) frees it.

const SPEED := 80.0


func _init() -> void:
	id = "murkmoth"
	facing = -1.0


func _setup() -> void:
	rig_scale = 0.27
	body_w = 80.0
	body_h = 120.0
	tele_time = 0.65
	recover_time = 1.1
	cooldown_time = 2.4
	gravity = 0.0
	ground_mask = 0                         # it flies: nothing blocks it
	home_y = global_position.y


var home_y := 0.0
var _hover_y := 0.0
var _n := 0                      ## attacks so far: every second one is a DIVE (TASK_36 row 2), the others dust
var _dive := false
var _dive_to := Vector2.ZERO


func hit_center() -> Vector2:
	return global_position + Vector2(0, -body_h * 0.6)


func _think(delta: float) -> void:
	var wave := sin(clock * 1.9) * 38.0
	match state:
		"patrol":
			velocity.x = facing * SPEED
			var ty := home_y + wave
			velocity.y = (ty - global_position.y) * 4.0
			move_and_slide()
			if (facing > 0.0 and global_position.x > home_x + range_x) or (facing < 0.0 and global_position.x < home_x - range_x):
				facing = -facing
			if cooldown <= 0.0 and hero != null and not hero.unseen and absf(hero.global_position.x - global_position.x) < 620.0 and hero.global_position.y > global_position.y - 140.0 and hero.global_position.y < global_position.y + 700.0:
				_hover_y = global_position.y
				_n += 1
				_dive = look == "" and _n % 2 == 0
				tele_time = 0.5 if _dive else 0.65               # the dive is warned 0.5 s: wings up, a tremble, the glow
				goto("telegraph")
		"telegraph":
			velocity = Vector2(0.0, (_hover_y - global_position.y) * 3.0)
			move_and_slide()
			face_hero()
			if state_t >= tele_time:
				if hero == null or hero.unseen:                  # he slipped into a bush meanwhile: the moth loses him
					cooldown = 1.2
					goto("patrol")
				elif _dive and hero != null:
					_dive_to = hero.global_position + Vector2(0, -90)
					goto("dive")
				else:
					goto("attack")
		"dive":
			var to := _dive_to - global_position
			facing = signf(to.x) if absf(to.x) > 20.0 else facing
			velocity = to.normalized() * 560.0
			move_and_slide()
			if to.length() < 60.0 or state_t > 0.9:
				goto("rise")
		"rise":
			velocity = Vector2((home_x - global_position.x) * 0.6, (home_y - global_position.y) * 3.0)
			velocity.y = clampf(velocity.y, -420.0, 60.0)
			move_and_slide()
			if absf(global_position.y - home_y) < 40.0 or state_t > 1.6:
				cooldown = cooldown_time
				goto("patrol")
		"attack":
			velocity = Vector2.ZERO
			if state_t >= 0.1 and not _dusted:
				_dusted = true
				_dust()
			if state_t >= 0.3:
				goto("recover")
		"recover":
			velocity = Vector2(0.0, 60.0 * (1.0 - state_t / recover_time))
			move_and_slide()
			if state_t >= recover_time:
				cooldown = cooldown_time
				goto("patrol")


var _dusted := false


func _enter(s: String) -> void:
	if s == "attack":
		_dusted = false


func _dust() -> void:
	var from := global_position + Vector2(facing * 20.0, -body_h * 0.45)
	var aim := Vector2(facing, 0.55)
	if hero != null:
		aim = (hero.global_position + Vector2(0, -70) - from).normalized()
	for a in [-0.38, 0.0, 0.38]:
		spawn_shot("pollen_fly", "pollen_hit", from, aim.rotated(a) * 300.0, 0.0, 0.26, 420.0, false)


func _animate(delta: float) -> void:
	var g := tele()
	if rig is CreatureRig:                    # level 1: a floating puff; it swells before it dusts
		var puff := rig as CreatureRig
		puff.speed = 0.0
		puff.mood = "alert" if state in ["telegraph", "attack"] else "idle"
		puff.tick(delta)
		(rig.bones["body"] as Node2D).scale *= 1.0 + 0.3 * g
		for side in ["l", "r"]:
			(rig.bones["foot_" + side] as Node2D).visible = false
		rig.position = Vector2(sin(phase * 70.0) * 3.0 * g, sin(phase * 3.4) * 9.0)
		_glow.modulate = Color(0.85, 0.5, 1.0, _glow.modulate.a)
		return
	var flap_rate := 9.0 if state == "patrol" else (34.0 if state == "telegraph" else 14.0)
	var amp := 0.34 if state == "patrol" else (0.22 if state == "telegraph" else 0.5)
	var spread := 0.38 * g
	var f := sin(phase * flap_rate) * amp
	rig.set_angle("wing_l", -spread - f)
	rig.set_angle("wing_r", spread + f)
	(rig.bones["body"] as Node2D).rotation = sin(phase * 2.0) * 0.04 + (-0.1 * g * facing if false else 0.0)
	var droop := 0.0
	if state == "recover":
		droop = 0.12
	(rig.bones["body"] as Node2D).scale = Vector2.ONE * 0.9 * (1.0 + 0.05 * g) / 0.9 + Vector2(0.0, -droop)
	for n in ["eye_l", "eye_r"]:
		(rig.bones[n] as Node2D).scale = Vector2.ONE * (1.0 + 0.7 * g)
	rig.position.x = sin(phase * 70.0) * 3.0 * g
	_glow.modulate = Color(0.85, 0.5, 1.0, _glow.modulate.a)
