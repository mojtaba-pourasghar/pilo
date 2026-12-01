class_name Spinroot
extends Enemy
## EN06 Spinroot: a round bristly forest creature. It walks; when it sees the hero it TREMBLES and its crystals flash
## (telegraph), then curls into a spiky ball and ROLLS fast along the ground, then uncurls dizzy (recover). While it is
## a ball the light arrow glances off and a jump bounces off the spikes. Before it curls (or while it is dizzy) an arrow
## or a jump on top frees it. Dodge: jump over it, or shoot it during the tremble.

const SPEED := 60.0
const ROLL_SPEED := 540.0
const ROLL_TIME := 1.5

var _spin := 0.0


func _init() -> void:
	id = "spinroot"
	facing = -1.0


func _setup() -> void:
	rig_scale = 0.3
	body_w = 96.0
	body_h = 92.0
	tele_time = 0.6
	recover_time = 1.2
	cooldown_time = 2.0


func rolling() -> bool:
	return state == "attack"


func _think(delta: float) -> void:
	match state:
		"patrol":
			velocity.x = facing * SPEED
			_gravity_step(delta)
			if is_on_wall() or (facing > 0.0 and global_position.x > home_x + range_x) or (facing < 0.0 and global_position.x < home_x - range_x):
				facing = -facing
			if cooldown <= 0.0 and sees_hero(520.0, 160.0):
				goto("telegraph")
		"telegraph":
			velocity.x = 0.0
			_gravity_step(delta)
			if state_t >= tele_time:
				goto("attack")
		"attack":
			velocity.x = facing * ROLL_SPEED
			_gravity_step(delta)
			if state_t >= ROLL_TIME or (is_on_wall() and state_t > 0.2):
				goto("recover")
		"recover":
			velocity.x = move_toward(velocity.x, 0.0, 2400.0 * delta)
			_gravity_step(delta)
			if state_t >= recover_time:
				cooldown = cooldown_time
				goto("patrol")


func _can_be_freed(_by: Node) -> bool:
	return not rolling()


func _stompable() -> bool:
	return not rolling()


func _on_touch(delta_v: Vector2, from_above := false) -> void:
	if rolling():
		if from_above:
			hero.velocity.y = -900.0                 # bounces off the spikes
			pushed_hero.emit(0.0)
		else:
			push_hero(facing, 700.0)
		return
	super._on_touch(delta_v, from_above)


func _animate(delta: float) -> void:
	var g := tele()
	var b := rig.bones["body"] as Node2D
	var curl := rig.bones["curl"] as Node2D
	var ball := rolling()
	b.visible = not ball
	curl.visible = ball
	if ball:
		_spin += facing * delta * ROLL_SPEED / 40.0
		curl.rotation = _spin
		curl.position = Vector2(0.0, -150.0)
		rig.scale = Vector2(rig_scale, rig_scale)            # the ball does not mirror
	else:
		b.position = Vector2(0.0, 0.0)
		var walk := 0.03 * sin(phase * 9.0) if state == "patrol" else 0.0
		b.scale = Vector2(1.0 - walk + 0.05 * g * sin(phase * 40.0), 1.0 + walk)
		b.rotation = sin(phase * 50.0) * 0.06 * g
		if state == "recover":
			b.rotation = sin(phase * 7.0) * 0.1 * (1.0 - state_t / recover_time)
			b.scale = Vector2(1.08, 0.92)
	_glow.modulate = Color(1.0, 0.7, 0.2, _glow.modulate.a)
