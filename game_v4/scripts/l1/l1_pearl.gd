class_name L1P
extends RefCounted
## TASK_40 row 2 (docs/narrative/CH01_L1_PUZZLES_AND_SURVIVAL.md, rewrite of 12 Dec, A 3-5): the grandfather's "pearl of light".
##   l1_shell   {x, y}                the big shell on the bed of the lake, deeper than the reed: shut ~4.5 s, open 1.5 s (the pearl glows in it).
##                                    It can only be taken while it is open AND no guard fish sees him; seen, it snaps shut.
##   l1_uwweed  {x, y, art, h}        tall water weed (V5 underwater kit): he hides in it (no fish sees a slow hero inside).
##   l1_socket  {x, y, lamps:[dx..]}  a stone socket between three mushroom lamps on the island. The pearl in it makes the lamps answer;
##                                    the pearl shows an order (seeded) in their colours; tapped in that order they all light and the
##                                    egg's keeper, who clings to light, goes to them and stays (rule 24: until then the egg cannot be taken).

const UW := "res://art/l1/uw/%s.png"
const LAMP_COLS := [Color(1.0, 0.72, 0.28), Color(0.3, 0.85, 0.78), Color(0.72, 0.45, 1.0)]


static func tex(n: String) -> Texture2D:
	return load(UW % n)


static func make(d: Dictionary, level: Node) -> Node2D:
	var n: Node2D
	match String(d.type):
		"l1_shell":
			n = Shell.new()
		"l1_uwweed":
			n = Weed.new()
		"l1_socket":
			n = Socket.new()
		_:
			return null
	n.set("d", d)
	n.set("level", level)
	n.position = Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
	return n


## does any guard fish see the hero right now (or is one already coming at him)?
static func fish_see(tree: SceneTree) -> bool:
	for f in tree.get_nodes_in_group("l1_fishguard"):
		if f.call("sees_hero"):
			return true
	return false


## the hero hides in a water weed: inside one and slow
static func hidden_in_weed(tree: SceneTree, h: HeroBody) -> bool:
	if h == null or not h.swimming or h.velocity.length() > 260.0:
		return false
	for w in tree.get_nodes_in_group("l1_weed"):
		if w.call("inside", h.global_position):
			return true
	return false


# ------------------------------------------------------------------------------------------------ the shell
class Shell extends Node2D:
	var d: Dictionary
	var level: Node
	var state := "shut"                 ## shut, open, taken
	var st := 0.0
	const SHUT := 4.5
	const OPEN := 1.5
	var _sp: Sprite2D
	var _glow: Sprite2D
	var _hero: HeroBody
	var _t := 0.0
	var _told_wait := false
	var _told_seen := 0.0
	var _h := 120.0

	func _ready() -> void:
		z_index = 8                     # (in the water, before its painted bed)
		add_to_group("l1_shell")
		_h = float(d.get("h", 120.0))
		_sp = Sprite2D.new()
		_sp.centered = false
		add_child(_sp)
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		_glow.modulate = Color(1.0, 0.86, 0.5, 0.0)
		_glow.scale = Vector2(3.4, 2.6)
		_glow.position = Vector2(0, -_h * 0.55)
		add_child(_glow)
		st = SHUT * 0.6
		if bool(level.get("l1").get("pearl", false)):
			state = "taken"
		_show()
		_rest.call_deferred()

	func _rest() -> void:
		var gy: float = float(level.call("floor_below", global_position.x, global_position.y - 300.0))
		if gy < 1e8:
			global_position.y = gy + 6.0

	func _show() -> void:
		var n := "shell_closed" if state == "shut" else ("shell_pearl" if state == "open" else "shell_open")
		_sp.texture = L1P.tex(n)
		var k := (_h * (1.0 if state == "shut" else 1.12)) / float(_sp.texture.get_height())
		_sp.scale = Vector2(k, k)
		_sp.position = Vector2(-_sp.texture.get_width() * k * 0.5, -_sp.texture.get_height() * k)
		_sp.modulate = Color(0.8, 0.92, 0.95)

	func is_open() -> bool:
		return state == "open"

	func _process(delta: float) -> void:
		_t += delta
		st += delta
		_told_seen = maxf(0.0, _told_seen - delta)
		match state:
			"shut":
				_glow.modulate.a = move_toward(_glow.modulate.a, 0.12 + 0.06 * sin(_t * 2.0), delta)     # a thin light leaks out of the seam
				if st >= SHUT:
					state = "open"
					st = 0.0
					_show()
					Snd.play("dew", -10.0, 0.7)
			"open":
				_glow.modulate.a = move_toward(_glow.modulate.a, 0.7 + 0.1 * sin(_t * 6.0), delta * 3.0)
				if st >= OPEN:
					_shut()
			"taken":
				_glow.modulate.a = move_toward(_glow.modulate.a, 0.0, delta)
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if state == "taken" or not _hero.swimming:
			return
		var near := global_position.distance_to(_hero.global_position + Vector2(0, -50.0)) < 140.0
		if not near:
			return
		if state == "shut":
			if not _told_wait:
				_told_wait = true
				level.call("_banner", Strings.t("a_line_shell_wait"))
			return
		if L1P.fish_see(get_tree()):            # seen: the fish raise the alarm and the shell snaps shut on his hand
			if _told_seen <= 0.0:
				_told_seen = 4.0
				level.call("_banner", Strings.t("a_line_shell_seen"))
			_shut()
			return
		_take()

	func _shut() -> void:
		state = "shut"
		st = 0.0
		_show()
		Snd.play("bump", -8.0, 0.7)
		WaterFx.breath(level, global_position + Vector2(0, -_h * 0.4), float(_hero.surface_y) if _hero != null else global_position.y - 400.0)

	func _take() -> void:
		state = "taken"
		_show()
		level.get("l1")["pearl"] = true
		_hero.pearl = true
		Snd.play("heart", -3.0, 1.2)
		Snd.play("dew", -4.0, 1.5)
		level.call("on_puzzle_step", "pearl")


# ------------------------------------------------------------------------------------------------ water weed (hiding place)
class Weed extends Node2D:
	var d: Dictionary
	var level: Node
	var _sp: Sprite2D
	var _t := 0.0
	var _h := 280.0
	var _w := 120.0

	func _ready() -> void:
		z_index = 9                      # in front of the hero (z 5..8): he is in it, not on it
		add_to_group("l1_weed")
		_h = float(d.get("h", 280.0))
		_sp = Sprite2D.new()
		_sp.texture = L1P.tex(String(d.get("art", "weed_a")))
		_sp.centered = false
		var k := _h / float(_sp.texture.get_height())
		_sp.scale = Vector2(k, k)
		_w = _sp.texture.get_width() * k
		_sp.offset = Vector2(-_sp.texture.get_width() * 0.5, -_sp.texture.get_height())
		_sp.modulate = Color(0.7, 0.9, 0.86, 0.92)
		add_child(_sp)
		_t = randf() * 5.0
		_rest.call_deferred()

	func _rest() -> void:
		var gy: float = float(level.call("floor_below", global_position.x, global_position.y - 300.0))
		if gy < 1e8:
			global_position.y = gy + 10.0

	func inside(p: Vector2) -> bool:
		return absf(p.x - global_position.x) < _w * 0.5 + 20.0 and p.y > global_position.y - _h - 20.0 and p.y < global_position.y + 40.0

	func _process(delta: float) -> void:
		_t += delta
		_sp.skew = sin(_t * 1.2) * 0.09                  # (it sways in the water: rule 22)
		var h: HeroBody = L1.hero_of(self)
		var hid: bool = h != null and inside(h.global_position) and h.swimming
		_sp.modulate.a = lerpf(_sp.modulate.a, 0.72 if hid else 0.92, 0.1)


# ------------------------------------------------------------------------------------------------ the socket and the three mushroom lamps
class Socket extends Node2D:
	var d: Dictionary
	var level: Node
	var lamps: Array = []
	var order: Array = []
	var next := 0
	var placed := false
	var done := false
	var _stone: Sprite2D
	var _pearl: Sprite2D
	var _pglow: Sprite2D
	var _hero: HeroBody
	var _t := 0.0
	var _show_t := 0.0                  ## the pearl shows the order again after this
	var _told := false
	var _top := -50.0                   ## the pearl's centre when it sits in the stone

	func _ready() -> void:
		z_index = 4
		add_to_group("l1_socket")
		var l1: Dictionary = level.get("l1")
		if l1.has("lamp_order"):
			order = l1.lamp_order
		else:
			var rng := RandomNumberGenerator.new()
			rng.seed = int(OS.get_environment("KEY_SEED")) * 31 + 7 if OS.get_environment("KEY_SEED") != "" else randi()
			order = [0, 1, 2]
			for i in range(2, 0, -1):
				var j := rng.randi_range(0, i)
				var tmp: int = order[i]
				order[i] = order[j]
				order[j] = tmp
			l1["lamp_order"] = order
		_stone = Sprite2D.new()
		_stone.texture = L1P.tex("step_0")
		_stone.centered = false
		var k := 82.0 / float(_stone.texture.get_width())
		_stone.scale = Vector2(k, k)
		_stone.offset = Vector2(-_stone.texture.get_width() * 0.5, -_stone.texture.get_height() + 8.0)
		_stone.modulate = Color(0.85, 0.82, 0.78)
		_stone.z_index = 2
		add_child(_stone)
		_top = -float(_stone.texture.get_height()) * k + 8.0 + 10.0      # the cup worn in the stone's crown
		_pglow = Sprite2D.new()
		_pglow.texture = BowShot._soft_dot()
		_pglow.material = BowShot._add()
		_pglow.modulate = Color(1.0, 0.86, 0.5, 0.0)
		_pglow.scale = Vector2(2.6, 2.6)
		_pglow.position = Vector2(0, -60)
		_pglow.z_index = 3
		add_child(_pglow)
		_pearl = Sprite2D.new()
		_pearl.texture = L1P.tex("pearl")
		_pearl.scale = Vector2.ONE * (34.0 / float(_pearl.texture.get_height()))
		_pearl.position = Vector2(0, _top)
		_pglow.position = Vector2(0, _top)
		_pearl.visible = false
		_pearl.z_index = 4
		add_child(_pearl)
		var dxs: Array = d.get("lamps", [-64, 0, 64])
		for i in 3:
			var lp := Lamp.new()
			lp.idx = i
			lp.socket = self
			lp.position = Vector2(float(dxs[i]), -10.0 if i == 1 else 0.0)
			lp.z_index = -1 if i == 1 else 3      # (the side lamps stand in front of the stone, the middle one rises behind it)
			add_child(lp)
			lamps.append(lp)
		if bool(l1.get("keeper_lured", false)):
			placed = true
			done = true
			_pearl.visible = true
			for lp in lamps:
				lp.set_lit(1.0)
			_pull_guards.call_deferred(true)

	func _process(delta: float) -> void:
		_t += delta
		if _hero == null:
			_hero = L1.hero_of(self)
			return
		if not placed:
			_pglow.modulate.a = 0.0
			var by := absf(_hero.global_position.x - global_position.x) < 120.0 and absf(_hero.global_position.y - global_position.y) < 150.0
			if by and _hero.pearl and _hero.is_on_floor():
				_place()
			elif by and not _told:
				_told = true
				level.call("_banner", Strings.t("a_line_socket_empty"))
			return
		_pglow.modulate.a = 0.45 + 0.1 * sin(_t * 4.0) if not done else 0.6
		if done:
			return
		# (the lamps' colours are only light now: the pearl itself draws the keeper)

	func _play_order() -> void:
		for i in 3:
			var c: Color = L1P.LAMP_COLS[int(order[i])]
			var tw := create_tween()
			tw.tween_interval(0.25 + i * 0.75)
			tw.tween_property(_pglow, "modulate", Color(c.r, c.g, c.b, 0.75), 0.15)
			tw.tween_callback(func(): (lamps[int(order[i])] as Lamp).flash())
			tw.tween_property(_pglow, "modulate", Color(1.0, 0.86, 0.5, 0.45), 0.45)

	func _place() -> void:
		placed = true
		_hero.pearl = false
		_hero.pose = "take2"
		_pearl.visible = true
		Snd.play("dew", -2.0, 0.9)
		level.call("on_puzzle_step", "socket")
		await get_tree().create_timer(0.6).timeout
		if is_instance_valid(_hero):
			_hero.pose = ""
		for lp in lamps:
			lp.set_lit(1.0)
		_solved()

	func tapped(i: int) -> void:
		if done or not placed:
			if not placed:
				level.call("_banner", Strings.t("a_line_lamp_dark"))
			return
		if int(order[next]) == i:
			(lamps[i] as Lamp).set_lit(1.0)
			next += 1
			Snd.play("dew", -3.0, 0.9 + next * 0.15)
			level.get("l1")["lamps_lit"] = next
			if next >= 3:
				_solved()
		else:
			next = 0
			level.get("l1")["lamps_lit"] = 0
			Snd.play("bump", -6.0, 0.6)
			level.call("_banner", Strings.t("a_line_lamp_wrong"))
			for lp in lamps:
				lp.set_lit(0.25)
			_show_t = 1.0

	## the pearl's light is seen: the keeper of the egg walks to it (the hero must hide meanwhile, rule 24) and stays there
	func _solved() -> void:
		done = true
		Snd.play("spring", -6.0)
		_pull_guards(false)

	func _pull_guards(snap: bool) -> void:
		var n := 0
		for g in get_tree().get_nodes_in_group("l1_guard"):
			if absf(g.global_position.x - global_position.x) < 700.0 and absf(g.global_position.y - global_position.y) < 220.0:
				n += 1
				g.lure(global_position.x, Callable(self, "_arrived"), snap)
		if n == 0 and not snap:
			_arrived()

	func _arrived() -> void:
		if bool(level.get("l1").get("keeper_lured", false)):
			return
		level.get("l1")["keeper_lured"] = true
		level.call("on_puzzle_step", "lamps")


class Lamp extends Node2D:
	var idx := 0
	var socket: Socket
	var lit := 0.0
	var _sp: Sprite2D
	var _glow: Sprite2D
	var _flash := 0.0
	var _t := 0.0
	var _hand := 0.0

	func _ready() -> void:
		_sp = L1.sprite(self, "mush_blue_on", 76.0 if idx != 1 else 104.0)
		_glow = Sprite2D.new()
		_glow.texture = BowShot._soft_dot()
		_glow.material = BowShot._add()
		var c: Color = L1P.LAMP_COLS[idx]
		_glow.modulate = Color(c.r, c.g, c.b, 0.0)
		_glow.scale = Vector2(1.4, 1.1)
		_glow.position = Vector2(0, -52 if idx != 1 else -72)
		add_child(_glow)
		_t = randf() * 3.0

	func by_hand() -> bool:
		return true

	func hit_center() -> Vector2:
		return global_position + Vector2(0, -45)

	func hit(_by: Node) -> void:
		_hand = 0.3
		socket.tapped(idx)

	func set_lit(v: float) -> void:
		lit = v

	func flash() -> void:
		_flash = 0.55

	func _process(delta: float) -> void:
		_t += delta
		_flash = maxf(0.0, _flash - delta)
		_hand = maxf(0.0, _hand - delta)
		var c: Color = L1P.LAMP_COLS[idx]
		var a := lit * (0.4 + 0.06 * sin(_t * 3.0)) + _flash * 0.7
		_glow.modulate = Color(c.r, c.g, c.b, clampf(a, 0.0, 0.42))      # (a coloured glow, never a white bloom: rule 18)
		var dark := Color(c.r * 0.45 + 0.08, c.g * 0.45 + 0.08, c.b * 0.45 + 0.1)      # (dark, but each its own colour)
		var tint := dark.lerp(c, clampf(lit + _flash, 0.0, 1.0))
		_sp.modulate = tint
		_sp.scale.y = absf(_sp.scale.x) * (1.0 - 0.08 * sin(_hand / 0.3 * PI))      # (it bobs under his hand)
