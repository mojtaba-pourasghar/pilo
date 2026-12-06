class_name Stumpguard
extends Enemy
## EN07 Stumpguard (TASK_20; INTERIM: one whole picture, no part rig - `rigless`): a hollow-stump guardian with a bell. It stands in
## the way and does not attack. Walking into it only pushes the hero back (it blocks). It is NOT hostile: a light arrow (or the
## fox) wakes it and it STEPS ASIDE (walks off the path and stays there; the bell rings) - a simple puzzle. The way is also
## passable without waking it: jump over it. It is never "freed" (it was never a murk).

const ASIDE_DIST := 300.0
const SPEED := 150.0
var _target_x := 0.0
var aside := false


func _init() -> void:
	id = "stumpguard"
	facing = -1.0


func _setup() -> void:
	rigless = true
	body_w = 110.0
	body_h = 150.0
	tele_time = 0.4


func _stompable() -> bool:
	return false


func _think(delta: float) -> void:
	match state:
		"patrol":                                  # stands still (the base starts here)
			velocity.x = 0.0
			_gravity_step(delta)
		"step_aside":
			var dx := _target_x - global_position.x
			velocity.x = signf(dx) * SPEED
			_gravity_step(delta)
			if absf(dx) < 12.0 or is_on_wall() or state_t > 3.0:
				velocity.x = 0.0
				aside = true
				goto("patrol")


func _touch_hero() -> void:
	if hero == null or aside:
		return
	# it blocks: a body in the way pushes the hero back (it does not hurt); jumping over it (feet above the top) is fine
	var dx := hero.global_position.x - global_position.x
	if absf(dx) < body_w * 0.5 + 30.0 and hero.global_position.y > global_position.y - body_h + 10.0 and hero.global_position.y < global_position.y + 30.0:
		push_hero(signf(dx) if absf(dx) > 4.0 else 1.0, 420.0, false)


## An arrow (or the fox) wakes it: it never gets freed, it steps aside toward the side the hero is NOT on.
func hit(by: Node = null) -> void:
	if aside or state == "step_aside":
		return
	var away := signf(global_position.x - hero.global_position.x) if hero != null else 1.0
	if away == 0.0:
		away = 1.0
	_target_x = global_position.x + away * ASIDE_DIST
	facing = away
	if interim != null:
		interim.hit()
	_spark(hit_center())
	goto("step_aside")


func _drive_interim() -> void:
	super._drive_interim()
	if interim != null and state == "step_aside":
		interim.state = "walk"
