class_name BowShot
extends Node2D
## Arsam's light bow (TASK_06). One shot, in time with the body:
##   draw (0.22 s)   the far arm holds the bow toward the target, the near hand draws the string back to the cheek,
##                   the body leans back a little; the bow flexes (bow_pull picture) and a soft glow gathers at the nock
##   hold (0.06 s)   steady
##   release         the arrow leaves from the bow, the string snaps (it is drawn in code: a thin line between the two
##                   bow tips, with a wide soft Add line for the glow), the bow shakes (bow_release picture), the near
##                   hand opens and the body rocks forward (follow-through: the scarf and hair follow by themselves)
##   return (0.3 s)  the pose melts back into whatever he was doing
## The arrow is a light, not a weapon: a hit sets the creature FREE (its hit() is called when the arrow arrives).
## It lives in rig space (a child of the rig, which is mirrored for facing left), the arrow flies in world space.

signal shot(arrow: Node2D)

const DRAW := 0.22
const HOLD := 0.06
const RELEASE := 0.3
const RETURN := 0.3
const ARROW_SPEED := 1500.0
const BOW_H := 640.0                 ## rig units (rig scale ~0.2 -> ~130 px)
const GLOW := Color(1.0, 0.82, 0.35)

var rig: ArsamRig
var body: HeroBody
var level: Node
var _meta := {}
var _tex := {}
var _bow: Sprite2D
var _arrow: Sprite2D
var _glow: Sprite2D
var _string: Line2D
var _string_glow: Line2D
var _t := -1.0
var _target: Node2D = null
var _aim_world := Vector2.ZERO
var _fired := false
var _bow_name := "rest"
var _shake := 0.0
var cooldown := 0.0


func _ready() -> void:
	var f := FileAccess.open("res://data/bow_arsam.json", FileAccess.READ)
	_meta = JSON.parse_string(f.get_as_text())
	for n in ["arrow", "flight", "flight2", "hit", "fade"]:
		_tex[n] = load(String(_meta[n].file))
	for n in ["rest", "pull", "release"]:
		_tex["bow_" + n] = load(String(_meta.bows[n].file))
	z_index = 60
	_bow = Sprite2D.new()
	_bow.centered = false
	_bow.visible = false
	add_child(_bow)
	_glow = Sprite2D.new()
	_glow.texture = _soft_dot()
	_glow.material = _add()
	_glow.visible = false
	add_child(_glow)
	_arrow = Sprite2D.new()
	_arrow.texture = _tex.arrow
	_arrow.centered = false
	_arrow.visible = false
	add_child(_arrow)
	_string_glow = Line2D.new()
	_string_glow.width = 7.0
	_string_glow.default_color = Color(GLOW, 0.35)
	_string_glow.material = _add()
	_string_glow.visible = false
	add_child(_string_glow)
	_string = Line2D.new()
	_string.width = 2.4
	_string.default_color = Color(1.0, 0.97, 0.8, 0.95)
	_string.visible = false
	add_child(_string)


static func _add() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


static var _dot: GradientTexture2D      ## kept: a texture freed right after draw_texture_rect leaves a hard rectangle


## step 131 (Q179): from level 2 on the soft lights and shadows have the fall-off of the owner's painted glow (art/ui/v4/orb.png) and not of a
## gradient made in code. The painting is gold on black: how bright it is becomes how much of it is there, the colour comes from who draws it.
## (the MEAN of the three channels: the strongest channel alone is full over a third of the radius and burned the picture to white)
## art/fx has no soft light and no shadow (only the hammer's sparks, streaks and ring: hammer_hit.gd). Level 1 keeps the old dot (rule 28).
static var painted := false
static var _orbs := {}


static func soft_orb(top: float) -> Texture2D:
	if not _orbs.has(top):
		var im: Image = (load("res://art/ui/v4/orb.png") as Texture2D).get_image()
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		for y in 128:
			for x in 128:
				var c := im.get_pixel(x, y)
				var far := Vector2(x - 63.5, y - 63.5).length() / 64.0
				var a := clampf(((c.r + c.g + c.b) / 3.0 * c.a - 0.04) / 0.9, 0.0, 1.0) * smoothstep(1.0, 0.8, far)
				im.set_pixel(x, y, Color(1, 1, 1, a * top))
		im.generate_mipmaps()                                       # (the small copies too: else a small light shows as a box)
		_orbs[top] = ImageTexture.create_from_image(im)
	return _orbs[top]


static func _soft_dot() -> Texture2D:
	if painted:
		return soft_orb(0.72)
	if _dot != null:
		return _dot
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.72))        # (rule 18: the centre of every soft light never reaches pure white by itself)
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	_dot = t
	return t


func active() -> bool:
	return _t >= 0.0


## Start a shot toward a world point; `target` (optional) is freed when the arrow arrives.
func fire(world: Vector2, target: Node2D = null) -> bool:
	if _t >= 0.0 or cooldown > 0.0:
		return false
	_t = 0.0
	_fired = false
	_target = target
	_aim_world = world
	return true


func _bow_pos() -> Vector2:
	## the grip of the bow = the far hand, in rig space
	var h := rig.bones["hand_f"] as Node2D
	return rig.to_local(h.global_position) + Vector2(70.0, -10.0)


func _process(delta: float) -> void:
	delta *= Inventory.bow_speed(level)                  # Q166: rank 2: the whole shot is 25 % quicker
	cooldown = maxf(0.0, cooldown - delta)
	if _t < 0.0:
		return
	_t += delta
	# phases
	var pull := 0.0
	var kick := 0.0
	var w := 1.0
	if _t < DRAW:
		pull = smoothstep(0.0, 1.0, _t / DRAW)
		w = smoothstep(0.0, 0.12, _t)
	elif _t < DRAW + HOLD:
		pull = 1.0
	else:
		var r := _t - DRAW - HOLD
		if not _fired:
			_release()
		pull = 0.0
		kick = exp(-r * 7.0) * (1.0 if r < 0.3 else 0.0)
		w = 1.0 if r < RELEASE else 1.0 - smoothstep(0.0, RETURN, r - RELEASE)
		if r >= RELEASE + RETURN:
			_end()
			return
	# aim: the elevation of the target above the bow, measured toward the facing side
	var bp := rig.to_global(_bow_pos())
	var dx := absf(_aim_world.x - bp.x)
	var aim := clampf(atan2(bp.y - _aim_world.y, maxf(dx, 60.0)), -0.5, 0.85)
	rig.bow_aim = lerpf(rig.bow_aim, aim, 1.0 - exp(-14.0 * delta))
	rig.bow_w = w
	rig.bow_pull = pull
	rig.bow_kick = kick
	_shake = exp(-(maxf(0.0, _t - DRAW - HOLD)) * 9.0) if _fired else 0.0
	_draw_bow(pull, kick)


func _draw_bow(pull: float, kick: float) -> void:
	var name := "release" if _fired and _shake > 0.15 else ("pull" if pull > 0.5 else "rest")
	var m: Dictionary = _meta.bows[name]
	var sz := Vector2(m.size[0], m.size[1])
	var k := BOW_H / sz.y
	var grip := Vector2(m.grip[0], m.grip[1]) * k
	var pos := _bow_pos()
	var ang := -rig.bow_aim + sin(_t * 70.0) * 0.05 * _shake
	_bow.texture = _tex["bow_" + name]
	_bow.scale = Vector2(k, k)
	_bow.rotation = ang
	_bow.position = pos - grip.rotated(ang)
	_bow.visible = true
	# the string: from tip to the nock to tip; the nock follows the drawing hand
	var top := _bow.position + (Vector2(m.top[0], m.top[1]) * k).rotated(ang)
	var bot := _bow.position + (Vector2(m.bottom[0], m.bottom[1]) * k).rotated(ang)
	var rest_nock := (top + bot) * 0.5
	var hand := (rig.bones["hand_n"] as Node2D)
	var hand_pos := rig.to_local(hand.global_position) + Vector2(20.0, 0.0)
	var nock := rest_nock.lerp(hand_pos, pull)
	if _fired:
		# after the release the string springs: it overshoots and settles
		nock = rest_nock + Vector2(sin(_t * 80.0), 0.0) * 22.0 * _shake
	var pts := PackedVector2Array([top, nock, bot])
	_string.points = pts
	_string_glow.points = pts
	_string.visible = true
	_string_glow.visible = true
	_string_glow.width = lerpf(6.0, 12.0, pull) + 10.0 * _shake
	# the arrow on the string until the release; a glow at the nock while drawing
	var dir := Vector2.RIGHT.rotated(-rig.bow_aim)
	if not _fired:
		var ak := 0.9
		_arrow.visible = pull > 0.15
		_arrow.scale = Vector2(ak, ak)
		_arrow.rotation = -rig.bow_aim
		_arrow.position = nock - Vector2(0.0, _arrow.texture.get_height() * 0.5 * ak).rotated(-rig.bow_aim)
	else:
		_arrow.visible = false
	_glow.visible = pull > 0.3 or _shake > 0.1
	_glow.position = nock + dir * 30.0
	_glow.modulate = Color(GLOW, clampf(pull * 0.8 + _shake * 0.8, 0.0, 1.0))
	var gs := lerpf(1.0, 2.6, pull) + 2.0 * _shake
	_glow.scale = Vector2(gs, gs)


func _release() -> void:
	_fired = true
	var start := rig.to_global(_arrow.position + Vector2(0.0, _arrow.texture.get_height() * 0.45).rotated(-rig.bow_aim))
	var a := Arrow.new()
	a.textures = _tex
	a.target = _target
	a.facing = rig.facing
	var dir := (_aim_world - start)
	if dir.length() < 30.0:
		dir = Vector2(rig.facing, 0.0)
	a.velocity = dir.normalized() * ARROW_SPEED
	a.global_position = start
	a.level = level if level != null else get_tree().current_scene
	a.level.add_child(a)
	a.z_index = 30
	shot.emit(a)
	cooldown = 0.35


func _end() -> void:
	_t = -1.0
	rig.bow_w = 0.0
	rig.bow_pull = 0.0
	rig.bow_kick = 0.0
	for n in [_bow, _arrow, _glow, _string, _string_glow]:
		(n as CanvasItem).visible = false


## The light arrow: flies straight (a little arc), leaves a light trail (Add), and on arrival sets the creature free
## (its hit()), with a burst that fades. No damage and no blood: a light that frees.
class Arrow extends Node2D:
	var textures := {}
	var velocity := Vector2.ZERO
	var target: Node2D = null
	var facing := 1.0
	var level: Node
	var life := 0.0
	var landed := false
	var _fade := 0.0
	var _sprite: Sprite2D
	var _trail: Sprite2D
	var _burst: Sprite2D
	var _hit_at := Vector2.ZERO

	func _ready() -> void:
		_trail = Sprite2D.new()
		_trail.texture = textures.flight
		_trail.centered = false
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_trail.material = m
		add_child(_trail)
		_sprite = Sprite2D.new()
		_sprite.texture = textures.arrow
		_sprite.centered = false
		add_child(_sprite)
		_burst = Sprite2D.new()
		_burst.texture = textures.hit
		_burst.material = m
		_burst.visible = false
		add_child(_burst)
		rotation = velocity.angle()
		var k := 0.21                           # the picture is 527 px long: ~110 px in the world
		_sprite.scale = Vector2(k, k)
		_sprite.position = Vector2(-textures.arrow.get_width() * k + 22.0, -textures.arrow.get_height() * 0.5 * k)
		var tk := 0.42
		_trail.scale = Vector2(tk, tk)
		_trail.position = Vector2(-textures.flight.get_width() * tk + 60.0, -textures.flight.get_height() * tk * 0.5)
		_burst.scale = Vector2.ONE * 0.3

	func _physics_process(delta: float) -> void:
		life += delta
		if landed:
			_fade += delta
			_burst.scale = Vector2.ONE * lerpf(0.25, 0.62, minf(_fade / 0.25, 1.0))
			_burst.modulate.a = 1.0 - minf(_fade / 0.45, 1.0)
			if _fade > 0.45:
				queue_free()
			return
		velocity.y += 260.0 * delta                # a gentle arc
		global_position += velocity * delta
		rotation = velocity.angle()
		_trail.modulate.a = clampf(1.0 - life * 0.5, 0.5, 1.0)
		var tip := global_position + Vector2.from_angle(rotation) * 22.0
		var hit_something := false
		if target != null and is_instance_valid(target):
			var tc: Vector2 = target.call("hit_center") if target.has_method("hit_center") else target.global_position + Vector2(0, -50)
			hit_something = tip.distance_to(tc) < 70.0
		else:
			for n in get_tree().get_nodes_in_group("strikeable"):
				var nc: Vector2 = n.call("hit_center") if n.has_method("hit_center") else n.global_position + Vector2(0, -50)
				if tip.distance_to(nc) < 60.0:
					target = n
					hit_something = true
					break
		if hit_something or life > 1.4 or _hits_ground(tip):
			_arrive()

	func _hits_ground(tip: Vector2) -> bool:
		var space := get_world_2d().direct_space_state
		var q := PhysicsPointQueryParameters2D.new()
		q.position = tip
		q.collision_mask = 1
		return not space.intersect_point(q, 1).is_empty()

	func _arrive() -> void:
		landed = true
		_sprite.visible = false
		_trail.visible = false
		_burst.visible = true
		_burst.scale = Vector2.ONE * 0.25
		rotation = 0.0
		_burst.position = Vector2.ZERO
		if target != null and is_instance_valid(target) and target.has_method("hit"):
			target.hit(self)
