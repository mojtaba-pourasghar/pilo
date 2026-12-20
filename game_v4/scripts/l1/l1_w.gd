class_name L1W
extends RefCounted
## TASK_38 row 5 (rule 21): the water of level 1. The breathing reed (found on the shore BEFORE the pond; both heroes) and the fierce pond fish (V5-12
## art assembled as a rig: body, tail, fins, two jaws, eyes). Without the reed the breath is 8 s (HeroBody.BREATH_MAX), then half a heart every 2.5 s.

const ART := "res://art/fish/%s.png"


static func tex(name: String) -> Texture2D:
	return load(ART % name)


## ------------------------------------------------------------------------------------------------ the reed on the shore
class Reed extends Node2D:
	var d: Dictionary
	var level: Node
	var _sp: Sprite2D
	var _glow: Sprite2D
	var _t := 0.0
	var _hero: HeroBody
	var _seen := false
	var _taken := false

	func _ready() -> void:
		z_index = 5
		add_to_group("l1_reed")
		if bool(level.get("l1").get("reed", false)):
			set_process(false)
			queue_free()
			return
		_sp = Sprite2D.new()
		_sp.texture = load(String(d.get("art", "res://art/l1/n/reed_ground.png")))
		_sp.centered = true
		var k := float(d.get("h", 120.0)) / float(_sp.texture.get_height())
		_sp.scale = Vector2(k, k)
		add_child(_sp)
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		_glow.modulate = Color(1.0, 0.92, 0.45, 0.5)
		_glow.scale = Vector2(1.5, 1.1)
		add_child(_glow)
		_rest.call_deferred()

	## it lies on the real ground (rule 17), its lower end in the grass
	func _rest() -> void:
		var gy: float = float(level.call("floor_below", global_position.x, global_position.y - 400.0))
		if gy < 1e8:
			global_position.y = gy - float(_sp.texture.get_height()) * _sp.scale.y * 0.28

	func _process(delta: float) -> void:
		_t += delta
		if _taken:
			return
		_sp.rotation = 0.0
		_glow.modulate.a = 0.35 + 0.2 * sin(_t * 3.0)
		_glow.position = Vector2(0, -6)
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		var dx := absf(_hero.global_position.x - global_position.x)
		if not _seen and dx < 520.0 and absf(_hero.global_position.y - global_position.y) < 300.0:
			_seen = true
			level.call("_banner", Strings.t("reed_seen"))
		if dx < 80.0 and absf(_hero.global_position.y - global_position.y) < 140.0 and not _hero.frozen:
			_take()

	func _take() -> void:
		_taken = true
		level.get("l1")["reed"] = true
		_hero.reed = true
		Snd.play("heart", -4.0, 1.3)
		level.call("_banner", Strings.t("reed_got"))
		_glow.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(_sp, "global_position", _hero.global_position + Vector2(0, -92), 0.45)
		tw.parallel().tween_property(_sp, "scale", _sp.scale * 0.5, 0.45)
		tw.tween_callback(queue_free)


## ------------------------------------------------------------------------------------------------ the fierce fish
class Fish extends Node2D:
	const K := 0.27                          ## the art's pixels -> the game's
	var d: Dictionary
	var level: Node
	var facing := 1.0                        ## +1: swims to the right
	var state := "patrol"
	var st := 0.0
	var _t := 0.0
	var _hero: HeroBody
	var _cool := 1.0
	var _root: Node2D
	var _tail: Sprite2D
	var _dorsal: Sprite2D
	var _pect: Array = []
	var _jaw_top: Sprite2D
	var _jaw_bot: Sprite2D
	var _eye: Sprite2D
	var _eyes := {}
	var _open := 0.0                         ## 0..1 mouth
	var _size := 1.0                         ## a narrow pond (L2) has a smaller fish
	var _mark: Sprite2D                      ## "!" over it while it gets ready (standoff)

	## standoff (Q131): it does not lie on the hero - it backs to the far side, shows that it gets ready, dashes, goes away again
	func _far_spot() -> Vector2:
		var hx := _hero.global_position.x
		var x0 := float(d.x0)
		var x1 := float(d.x1)
		var x := x0 if absf(hx - x0) > absf(hx - x1) else x1
		var hy := _hero.global_position.y - 60.0
		var y := hy + (110.0 if hy < float(d.y) else -110.0)
		return Vector2(x, clampf(y, _surface + 80.0, _floor - 60.0))
	var _dash_to := Vector2.ZERO
	var _vel := Vector2.ZERO
	var _bit := false
	var _surface := 0.0
	var _floor := 0.0
	var bites := 0

	func _part(name: String, at: Vector2, z: int, pivot := Vector2.ZERO) -> Sprite2D:
		var sp := Sprite2D.new()
		sp.texture = L1W.tex(name)
		sp.centered = false
		sp.offset = -Vector2(sp.texture.get_width(), sp.texture.get_height()) * pivot
		sp.position = at
		sp.z_index = z
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_root.add_child(sp)
		return sp

	func _ready() -> void:
		z_index = 6
		_t = randf() * 6.0
		_size = float(d.get("size", 1.0))
		_root = Node2D.new()
		_root.scale = Vector2(K, K) * _size
		add_child(_root)
		# (art faces LEFT; the picture is flipped by `facing`) positions in art pixels from the middle of the body
		_dorsal = _part("dorsal", Vector2(20, -150), -1, Vector2(0.5, 1.0))
		_tail = _part("tail", Vector2(425, -5), -1, Vector2(0.0, 0.5))
		_part("body", Vector2.ZERO, 0, Vector2(0.5, 0.5))
		_pect.append(_part("pect_a", Vector2(-130, 70), 1, Vector2(0.05, 0.2)))
		_jaw_top = _part("jaw_top", Vector2(-250, 18), 2, Vector2(0.62, 0.7))
		_jaw_top.scale = Vector2(0.62, 0.62)
		_jaw_bot = _part("jaw_bottom", Vector2(-258, 48), 3, Vector2(0.62, 0.3))
		_jaw_bot.scale = Vector2(0.62, 0.62)
		_eye = _part("eye_half", Vector2(-318, -62), 4, Vector2(0.5, 0.5))
		_eye.scale = Vector2(0.36, 0.36)
		for n in ["eye_open", "eye_half", "eye_closed", "eye_angry"]:
			_eyes[n] = L1W.tex(n)
		# the shadow of the fish does not exist: it is under water (the water shader tints it)
		_surface = _water_top()
		_floor = _surface + 460.0
		if bool(d.get("guard", false)):                  # TASK_40 row 2: a guard of the shell: it looks ahead in a cone, the weed hides from it
			add_to_group("l1_fishguard")
			_cone = Sprite2D.new()
			_cone.texture = L1.tex("lamp_cone")
			_cone.centered = false
			if _cone.texture != null:
				var s := VIEW / float(_cone.texture.get_width())
				_cone.scale = Vector2(s, s * 0.8)
				_cone.offset = Vector2(0, -_cone.texture.get_height() * 0.5)
			_cone.material = BowShot._add()
			_cone.modulate = Color(0.95, 0.62, 0.3, 0.5)
			_cone.z_index = -1
			add_child(_cone)

	func _water_top() -> float:
		for w in get_tree().get_nodes_in_group("l1_water"):
			if float(w.d.x0) <= position.x and position.x <= float(w.d.x1):
				_floor = float(w.d.get("floor", _surface + 460.0))
				return float(w.d.y)
		return float(d.y) - 200.0

	func _under(h: HeroBody) -> bool:
		return h != null and h.swimming and h.global_position.y - 70.0 - h.surface_y > 55.0

	var _cone: Sprite2D
	var _clipped := false
	const CLIP_SHADER := """shader_type canvas_item;
render_mode blend_add;
uniform float left;
uniform float right;
uniform float top;
uniform float bed[48];
varying vec2 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	float k = clamp((at.x - left) / (right - left), 0.0, 1.0) * 47.0;
	float floor_y = mix(bed[int(k)], bed[min(int(k) + 1, 47)], fract(k));
	COLOR.a *= step(left, at.x) * step(at.x, right) * step(top, at.y) * smoothstep(0.0, 30.0, floor_y - at.y);
}
"""

	## the light of its eyes stops at the rock: in a narrow pond (L2) it showed as a brown beam through the wall
	func _clip_cone() -> void:
		for w in get_tree().get_nodes_in_group("l1_water"):
			if float(w.d.x0) <= position.x and position.x <= float(w.d.x1) and w.surf != null:
				var bed := PackedFloat32Array()
				for i in 48:
					var f: float = w.floor_at(lerpf(w.left, w.right, i / 47.0))
					bed.append(f if f < INF else float(w.d.y))
				var sh := Shader.new()
				sh.code = CLIP_SHADER
				var m := ShaderMaterial.new()
				m.shader = sh
				m.set_shader_parameter("left", w.left)
				m.set_shader_parameter("right", w.right)
				m.set_shader_parameter("top", float(w.d.y))
				m.set_shader_parameter("bed", bed)
				_cone.material = m
				_cone.z_index = 2                # over the water (which would hide it), inside its banks
				_clipped = true
				return
	const VIEW := 440.0                      ## how far a guard fish sees ahead

	## the guard fish sees him: under water, in its cone ahead, not hidden in a weed (or it is already coming at him)
	func sees_hero() -> bool:
		if _hero == null or not _under(_hero):
			return false
		if state == "tele" or state == "dash":
			return true
		if L1P.hidden_in_weed(get_tree(), _hero):
			return false
		var rel := _hero.global_position + Vector2(0, -60.0) - global_position
		var ahead := rel.x * facing
		return ahead > -40.0 and ahead < VIEW and absf(rel.y) < 70.0 + ahead * 0.42

	func mouth() -> Vector2:
		return global_position + (Vector2(facing * 118.0, 18.0) * _size).rotated(rotation)

	func _process(delta: float) -> void:
		_t += delta
		st += delta
		_cool = maxf(0.0, _cool - delta)
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		match state:
			"patrol":
				_open = move_toward(_open, 0.34 + 0.1 * sin(_t * 2.2), delta * 1.2)           # on patrol the mouth is calmly half open, breathing
				position.x += facing * float(d.get("speed", 90.0)) * delta
				if position.x > float(d.x1):
					facing = -1.0
				elif position.x < float(d.x0):
					facing = 1.0
				position.y = float(d.y) + sin(_t * 1.6) * 22.0
				if d.has("standoff") and _under(_hero) and absf(_hero.global_position.x - position.x) < 200.0:
					position = position.move_toward(_far_spot(), 150.0 * delta)
				var spot: bool = sees_hero() if _cone != null else (_under(_hero) and absf(_hero.global_position.x - position.x) < 470.0 and absf(_hero.global_position.y - position.y) < 320.0 \
						and _hero.global_position.x > float(d.x0) - 250.0 and _hero.global_position.x < float(d.x1) + 250.0)
				if _cool <= 0.0 and spot:
					state = "tele"
					st = 0.0
					_bit = false
					Snd.play("enemy_charge", -9.0, 0.6)
					if not bool(level.get("l1").get("fish_warned", false)):
						level.get("l1")["fish_warned"] = true
						level.call("_banner", Strings.t("fish_warn"))
			"tele":
				facing = signf(_hero.global_position.x - position.x) if absf(_hero.global_position.x - position.x) > 10.0 else facing
				_open = move_toward(_open, 1.0, delta * 3.0)
				position += Vector2(sin(_t * 60.0) * 1.2, 0.0)
				if d.has("standoff"):
					position = position.move_toward(_far_spot(), 210.0 * delta)
				if not _under(_hero):
					state = "recover"
					st = 0.0
				elif st >= float(d.get("tele", 0.85 if d.has("standoff") else 0.55)):        # (opt-in "tele": L3-B's shadow eel 0.7 s)
					state = "dash"
					st = 0.0
					_dash_to = _hero.global_position + Vector2(0, -60.0)
					_dash_to.y = clampf(_dash_to.y, _surface + 70.0, _floor - 50.0)
					_vel = (_dash_to - position).normalized() * 560.0
					Snd.play("enemy_shot", -6.0, 0.7)
			"dash":
				if not _bit:
					_open = move_toward(_open, 1.0, delta * 9.0)                   # the jaws fly wide open on the dash ...
				else:
					_open = move_toward(_open, 0.0, delta * 16.0)                  # ... and SNAP shut on the bite
				position += _vel * delta
				position.y = clampf(position.y, _surface + 60.0, _floor - 40.0)
				facing = signf(_vel.x) if absf(_vel.x) > 20.0 else facing
				if not _bit and _under(_hero) and mouth().distance_to(_hero.global_position + Vector2(0, -60.0)) < 85.0:
					_bit = true
					_open = minf(_open, 0.55)                                    # (the bite: it closes from here, in the same moment as the hit)
					bites += 1
					Snd.play("bump", -3.0)
					WaterFx.breath(level, mouth(), _surface)
					level.call("hurt", position.x, "fish", 1)
				if st >= 0.75 or position.distance_to(_dash_to) < 20.0 or _bit:
					state = "recover"
					st = 0.0
					_cool = 2.4 if d.has("standoff") else 1.6
			"recover":
				_open = move_toward(_open, 0.2, delta * 3.0)
				var home := Vector2(clampf(position.x, float(d.x0), float(d.x1)), float(d.y))
				if d.has("standoff") and _under(_hero):
					home = _far_spot()
				position = position.move_toward(home, (260.0 if d.has("standoff") else 170.0) * delta)
				if st >= 1.0 and position.distance_to(home) < 40.0:
					state = "patrol"
					st = 0.0
				elif st >= 2.4:
					state = "patrol"
					st = 0.0
		_animate(delta)

	func _animate(delta: float) -> void:
		var swim := 5.0 + (9.0 if state == "dash" else 0.0)
		var f := _t * swim
		_root.scale = Vector2(-facing * K, K) * _size
		if d.has("eel"):                                  # TASK_46 (L3-B, opt-in): the shadow eel: long, dark, two green eyes (placeholder on the fish rig)
			_root.scale = Vector2(-facing * K * 1.45, K * 0.62) * _size
			_root.modulate = Color(0.22, 0.27, 0.3)
			_eye.modulate = Color(2.2, 4.0, 1.6)
		if d.has("standoff"):
			if _mark == null:
				_mark = Sprite2D.new()
				_mark.texture = L1.tex("alert_mark")
				_mark.scale = Vector2.ONE * (46.0 / _mark.texture.get_height())
				_mark.z_index = 3
				add_child(_mark)
			_mark.visible = state == "tele"
			_mark.rotation = -rotation
			_mark.position = Vector2(0, -92.0 + sin(_t * 18.0) * 4.0).rotated(-rotation)
		rotation = atan2(_vel.y, maxf(absf(_vel.x), 80.0)) * facing * 0.7 if state == "dash" else lerpf(rotation, sin(_t * 1.6) * 0.04, minf(1.0, delta * 6.0))
		_tail.rotation = sin(f) * 0.32
		_dorsal.rotation = sin(f - 1.2) * 0.08
		for p in _pect:
			p.rotation = sin(f * 0.8 + 0.5) * 0.35 + 0.15
		_jaw_top.rotation = _open * 0.28
		_jaw_bot.rotation = -_open * 0.42
		var mood := "eye_half" if state == "patrol" else "eye_angry"
		if state == "recover":
			mood = "eye_open"
		_eye.texture = _eyes[mood]
		if _cone != null:
			if d.has("cone_clip") and not _clipped:
				_clip_cone()
			_cone.scale.x = absf(_cone.scale.x) * facing
			_cone.position = Vector2(facing * 70.0, 0.0)
			_cone.rotation = -rotation
			var hot := state == "tele" or state == "dash"
			_cone.modulate = _cone.modulate.lerp(Color(1.0, 0.35, 0.25, 0.75) if hot else Color(0.95, 0.62, 0.3, 0.42 + 0.05 * sin(_t * 3.0)), minf(1.0, delta * 6.0))
		_eye.scale = Vector2.ONE * (0.36 if state != "tele" else 0.36 + 0.04 * sin(_t * 30.0))


## ------------------------------------------------------------------------------------------------ the mark of an optional side path (rule 23)
## A soft golden glow with little motes that keep rising: "up there is something" (the hearts, the pack of arrows and the dew of the side path lie that way).
## It is only a hint: the main path never needs it.
class SideMark extends Node2D:
	var d: Dictionary
	var level: Node
	var _t := randf() * 6.0
	var _glow: Sprite2D
	var _motes: Array = []

	func _ready() -> void:
		z_index = 2
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		_glow.modulate = Color(1.0, 0.82, 0.4, 0.5)
		_glow.scale = Vector2(3.2, 3.2)
		add_child(_glow)
		for i in 5:
			var m := Sprite2D.new()
			m.texture = BowShot._soft_dot()
			m.material = BowShot._add()
			m.modulate = Color(1.0, 0.9, 0.55, 0.0)
			m.scale = Vector2(0.4, 0.4)
			add_child(m)
			_motes.append(m)
		add_to_group("l1_sidemark")

	func _process(delta: float) -> void:
		_t += delta
		_glow.modulate.a = 0.38 + 0.14 * sin(_t * 2.1)
		for i in _motes.size():
			var u := fmod(_t * 0.45 + float(i) / float(_motes.size()), 1.0)
			var m: Sprite2D = _motes[i]
			m.position = Vector2(sin(_t * 1.3 + float(i) * 2.0) * 16.0, -u * 190.0)
			m.modulate.a = sin(u * PI) * 0.8


## ------------------------------------------------------------------------------------------------ TASK_40 row 1: the air pocket under a rock arch
## A rock arch (V5 underwater kit `air_arch`) on the pond bed with a dome of trapped air under its roof (rule 26). His head inside it = he breathes:
## the air gauge fills again (fast). The pocket holds STOCK seconds of air; breathing uses it up (the dome shrinks) and it slowly gathers again from the
## small bubbles rising out of the bed (so he cannot live down there for ever). Tiny bubbles rise from it all the time: it is seen from afar.
class AirPocket extends Node2D:
	var d: Dictionary
	var level: Node
	const STOCK := 10.0                 ## seconds of air it holds
	const REFILL := 6.5                 ## breath gained per second inside (the gauge fills in < 2 s)
	const REGROW := 0.6                 ## its own air coming back per second
	var air := STOCK
	var _arch: Sprite2D
	var _dome: Sprite2D
	var _shine: Sprite2D
	var _t := 0.0
	var _bub := 0.0
	var _w := 300.0
	var _h := 150.0
	var _hero: HeroBody
	var _told := false
	var _told_in := false
	var _used := 0.0

	func _ready() -> void:
		z_index = 8                     # (in the water, in front of its painted bed: z 7)
		add_to_group("l1_airpocket")
		_rest.call_deferred()
		_w = float(d.get("w", 320.0))
		var t: Texture2D = load("res://art/l1/uw/air_arch.png")
		_arch = Sprite2D.new()
		_arch.texture = t
		_arch.centered = false
		var k := _w / float(t.get_width())
		_h = float(t.get_height()) * k
		_arch.scale = Vector2(k, k)
		_arch.position = Vector2(-_w * 0.5, -_h + 6.0)            # (its foot a little into the sand)
		_arch.modulate = Color(0.62, 0.82, 0.86)      # (seen through the water: a little blue-green)
		add_child(_arch)
		_dome = Sprite2D.new()                                    # the trapped air: a pale blue-green dome (never white: rule 18)
		_dome.texture = BowShot._soft_dot()
		_dome.material = BowShot._add()
		_dome.modulate = Color(0.35, 0.75, 0.85, 0.5)
		_dome.position = Vector2(0, -_h * 0.52)
		add_child(_dome)
		_shine = Sprite2D.new()
		_shine.texture = BowShot._soft_dot()
		_shine.material = BowShot._add()
		_shine.modulate = Color(0.55, 0.9, 0.95, 0.35)
		_shine.position = Vector2(-_w * 0.08, -_h * 0.66)
		add_child(_shine)

	func _rest() -> void:
		var gy: float = float(level.call("floor_below", global_position.x, global_position.y - 300.0))
		if gy < 1e8:
			global_position.y = gy

	## the centre of the air and its size (the hollow of the arch)
	func _air_rect() -> Rect2:
		var share := 0.35 + 0.65 * air / STOCK
		var c := global_position + Vector2(0, -_h * 0.55)
		var r := Vector2(_w * 0.26, _h * 0.42) * (0.75 + 0.25 * share)
		return Rect2(c - r, r * 2.0)

	func holds(p: Vector2) -> bool:
		if air <= 0.2:
			return false
		var r := _air_rect()
		var c := r.get_center()
		var q := (p - c) / (r.size * 0.5)
		return q.length() <= 1.0

	## a breath inside: what it gives (and what it costs the pocket)
	func breathe(delta: float) -> float:
		if air <= 0.0:
			return 0.0
		air = maxf(0.0, air - delta)
		_used = 0.4
		if not _told_in:
			_told_in = true
			_told = true
			level.call("_banner", Strings.t("air_pocket_in"))
			Snd.play("dew", -6.0, 1.2)
		return REFILL * delta

	func _process(delta: float) -> void:
		_t += delta
		_used = maxf(0.0, _used - delta)
		if _used <= 0.0:
			air = minf(STOCK, air + REGROW * delta)
		var share := air / STOCK
		var r := _air_rect()
		var wob := 1.0 + 0.04 * sin(_t * 2.3)
		_dome.scale = r.size / 64.0 * Vector2(wob, 1.0 / wob) * 1.2
		_dome.position = r.get_center() - global_position
		_dome.modulate.a = 0.18 + 0.38 * share
		_shine.scale = r.size / 64.0 * 0.35
		_shine.modulate.a = 0.12 + 0.25 * share + 0.06 * sin(_t * 3.1)
		_bub -= delta
		if _bub <= 0.0 and level != null:                       # tiny bubbles rise from it all the time: it is seen from afar
			_bub = randf_range(0.5, 1.0) * (1.6 if share < 0.3 else 1.0)
			var sy := INF
			for w in get_tree().get_nodes_in_group("l1_water"):
				var wd: Variant = w.get("d")
				if wd is Dictionary and global_position.x >= float(wd.x0) and global_position.x <= float(wd.x1):
					sy = float(wd.y)
			if sy < INF:
				WaterFx.breath(level, global_position + Vector2(randf_range(-_w * 0.22, _w * 0.22), -_h * 0.95), sy)
		if _hero == null:
			_hero = L1.hero_of(self)
		elif not _told and _hero.swimming and global_position.distance_to(_hero.global_position) < 520.0 and _hero.breath < HeroBody.BREATH_MAX - 1.0:
			_told = true
			level.call("_banner", Strings.t("air_pocket_seen"))
