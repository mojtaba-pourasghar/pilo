class_name L1Hints
extends Node2D
## TASK_35 row 5 (rule 19): three layers of help to solve level 1, never a penalty:
##   1. a short comment of the character (a half-dark bubble, 1-2 lines) when a task begins and again when he is stuck (20 s)
##   2. a visual cue on the target: after 8 s without moving on a golden ring and an arrow over it; after 20 s also a dotted line to it
##   3. the lamp button in the HUD (the lantern of the kit): at once shows the next target and says the comment again
## The goal keys are level.l1_goal's; texts are in strings_fa.json (hint_<goal> and hintstuck_<goal>); the list is docs/HINTS_L1.md.

const SHOW1 := 8.0
const SHOW2 := 20.0
const COMMENTS := ["a_goal_pearl", "a_goal_lamps", "a_goal_approach", "a_goal_take", "a_goal_escape", "a_goal_nest", "b_goal_light", "b_goal_blade", "b_goal_key1", "b_goal_key2", "b_goal_food", "b_goal_house", "b_goal_night", "b_goal_keeper", "b_goal_cage", "b_goal_gate"]

var level: Node2D
var hero: HeroBody
var goal := ""
var idle := 0.0
var stage := 0
var _anchor := Vector2.INF
var _force := 0.0
var _t := 0.0
var _a := 0.0
var _said_stuck := false


func _ready() -> void:
	z_index = 30
	process_mode = Node.PROCESS_MODE_PAUSABLE


## the task changed (level.l1_goal): the comment of the character, a little after the scene has settled
func on_goal(key: String) -> void:
	goal = key
	idle = 0.0
	stage = 0
	_said_stuck = false
	if key in COMMENTS:
		var g := key
		await get_tree().create_timer(2.2).timeout
		if goal == g and is_inside_tree():
			level.say_queued(Strings.t("hint_" + g), 4.2)


## the lamp button of the HUD
func request() -> void:
	_force = 6.5
	idle = maxf(idle, SHOW1)
	if goal in COMMENTS:
		level.say_queued(Strings.t("hintstuck_" + goal), 4.2)
	Snd.play("dew", -4.0, 1.5)


## the world position of what the player should do next (Vector2.INF = nothing to show)
func target() -> Vector2:
	if hero == null:
		return Vector2.INF
	var tree := get_tree()
	var best := Vector2.INF
	var bd := INF
	match goal:
		"a_goal_pearl":                                   # TASK_40 row 2: the shell on the bed of the lake
			for n in tree.get_nodes_in_group("l1_shell"):
				return (n as Node2D).global_position + Vector2(0, -90)
		"a_goal_lamps":                                   # the socket, then the next lamp of the order
			for n in tree.get_nodes_in_group("l1_socket"):
				if not bool(n.get("placed")):
					return (n as Node2D).global_position + Vector2(0, -80)
				for b in tree.get_nodes_in_group("l1_bush"):          # then the bush to hide in (the nearest to the socket)
					var bn := b as Node2D
					if best == Vector2.INF or absf(bn.global_position.x - (n as Node2D).global_position.x) < bd:
						bd = absf(bn.global_position.x - (n as Node2D).global_position.x)
						best = bn.global_position + Vector2(0, -150)
				return best
		"a_goal_approach", "a_goal_take":
			for n in tree.get_nodes_in_group("l1_egg"):
				if not bool(n.get("taken")):
					return (n as Node2D).global_position + Vector2(0, -130)
		"a_goal_escape", "a_goal_nest":
			for n in tree.get_nodes_in_group("l1_nest"):
				var w := String(n.call("wants"))
				if w != "" and w != "egg" and not hero.egg:         # a berry or a stick is what the nest asks for next: the piece lying about
					for it in tree.get_nodes_in_group("l1_item"):
						if not bool(it.get("taken")) and String(it.d.kind) == w:
							var dd := absf((it as Node2D).global_position.x - hero.global_position.x)
							if dd < bd:
								bd = dd
								best = (it as Node2D).global_position + Vector2(0, -60)
					if best != Vector2.INF:
						return best
				return (n as Node2D).global_position + Vector2(0, -120)
		"b_goal_light":
			for n in tree.get_nodes_in_group("l1_light_point"):
				var dd := absf((n as Node2D).global_position.x - hero.global_position.x)
				if dd < bd:
					bd = dd
					best = (n as Node2D).global_position + Vector2(0, -90)
			if best != Vector2.INF:
				return best
			for n in tree.get_nodes_in_group("l1_trail"):             # no point left in this part: the trail itself goes on toward the cage
				for q in (n.d.get("pts", []) as Array):
					if float(q[0]) > hero.global_position.x + 260.0:
						return Vector2(float(q[0]), float(q[1]) - 60.0)
		"b_goal_blade":                                       # TASK_40 row 3: the bell first (it scares the keeper), then the log
			if L1Bl.keeper_here(tree) != null:
				for n in tree.get_nodes_in_group("l1_bell"):
					return (n as Node2D).call("hit_center") + Vector2(0, -20)
			for n in tree.get_nodes_in_group("l1_hollowlog"):
				return (n as Node2D).call("mouth") + Vector2(0, -60)
		"b_goal_key2":                                        # on the main path: the carved stone, then the right arch; in a space: the end of it
			var spot := int(level.get("key_spot"))
			if hero.global_position.y < 840.0 and hero.global_position.x > 9500.0:       # on the raised path: the key at the end of the right stretch
				for k in tree.get_nodes_in_group("l1_ckey"):
					if int(k.get("slot")) == 2:
						return (k as Node2D).global_position + Vector2(0, -80)
			for n in tree.get_nodes_in_group("l1_portal"):                             # on the main path: the foot of the way up
				if bool(n.d.get("entry", false)) and hero.global_position.x < 14000.0:
					return (n as Node2D).global_position + Vector2(0, -130)
			for n in tree.get_nodes_in_group("l1_portal"):
				if int(n.get("idx")) == spot:
					return (n as Node2D).global_position + Vector2(0, -130)
		"b_goal_key1":                                        # the key in the niche (the octopus lurks beside it)
			for k in tree.get_nodes_in_group("l1_ckey"):
				if int(k.get("slot")) == 1:
					return (k as Node2D).global_position + Vector2(0, -80)
		"b_goal_food":
			for n in tree.get_nodes_in_group("l1_berry"):
				if not bool(n.get("collected")):
					var dd := absf((n as Node2D).global_position.x - hero.global_position.x)
					if dd < bd:
						bd = dd
						best = (n as Node2D).global_position + Vector2(0, -40)
			return best
		"b_goal_house", "b_goal_night":
			for n in tree.get_nodes_in_group("l1_house"):
				return (n as Node2D).global_position + Vector2(0, -170)
		"b_goal_keeper":                                     # TASK_38 row 9: the mirror whose turn it is (the tablet's order)
			var ord: Array = L1K.order(level)
			var want := int(ord[mini(int(level.l1.get("mirror_next", 0)), 2)])
			for m in tree.get_nodes_in_group("l1_mirror"):
				if int(m.get("sym")) == want:
					return (m as Node2D).global_position + Vector2(0, -230)
		"b_goal_cage", "b_goal_gate":
			if int(level.l1.get("keys", 0)) < 2:                 # TASK_40 row 6: a key still lying somewhere
				for k in tree.get_nodes_in_group("l1_ckey"):
					var dd := absf((k as Node2D).global_position.x - hero.global_position.x)
					if dd < bd:
						bd = dd
						best = (k as Node2D).global_position + Vector2(0, -80)
				if best != Vector2.INF:
					return best
			for n in tree.get_nodes_in_group("l1_cage_b"):
				return (n as Node2D).global_position + Vector2(0, float(n.d.get("h", 330.0)) * 0.6)
	return Vector2.INF


func _process(delta: float) -> void:
	_t += delta
	if hero == null:
		hero = level.get("hero")
		return
	if _anchor == Vector2.INF or hero.global_position.distance_to(_anchor) > 90.0 or hero.frozen:
		_anchor = hero.global_position
		idle = 0.0
		_said_stuck = false
	else:
		idle += delta
	var st := 0
	if idle >= SHOW2 or _force > 0.0:
		st = 2
	elif idle >= SHOW1:
		st = 1
	_force = maxf(0.0, _force - delta)
	if idle >= SHOW2 and not _said_stuck and goal in COMMENTS:
		_said_stuck = true
		level.say_queued(Strings.t("hintstuck_" + goal), 4.2)
	stage = st
	_a = move_toward(_a, 1.0 if st > 0 and target() != Vector2.INF else 0.0, delta * 2.0)
	queue_redraw()


func _draw() -> void:
	if _a <= 0.01 or hero == null:
		return
	var tg := target()
	if tg == Vector2.INF:
		return
	var gold := Color(1.0, 0.78, 0.3)
	var ct := get_viewport().get_canvas_transform()
	var view := get_viewport_rect().size
	var zoom := maxf(ct.get_scale().x, 0.01)
	var sp := ct * tg
	# a target the HUD or the edge hides (above, behind the buttons, off screen): an arrow on the nearest free edge of the picture points to it
	var free := Rect2(Vector2(150.0, 190.0), Vector2(view.x - 150.0 - 330.0, view.y - 190.0 - 250.0))
	if not free.has_point(sp):
		var c := free.get_center()
		var dir := (sp - c).normalized()
		var k := minf(free.size.x * 0.5 / maxf(absf(dir.x), 0.001), free.size.y * 0.5 / maxf(absf(dir.y), 0.001))
		var edge := c + dir * k
		var ang := dir.angle()
		var bobb := 10.0 * sin(_t * 4.0)
		var base := edge + dir * bobb
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		GuideArt.arrow(self, ct.affine_inverse() * base, ang, 110.0 / zoom, _a, _t)       # V4 art (TASK_36 row 3); the world canvas is zoomed
	# the ring on the target and an arrow bobbing above it
	var r := 46.0 + 5.0 * sin(_t * 3.0)
	GuideArt.ring(self, tg, r * 2.2, 0.85 * _a, _t)
	var bob := 8.0 * sin(_t * 4.0)
	GuideArt.arrow(self, tg + Vector2(0, -r - 70.0 + bob), PI * 0.5, 104.0, _a, _t)       # bobbing over the target, pointing down at it
	# after 20 s (or the lamp): a dotted line from the hero toward it
	if stage >= 2:
		var from := hero.global_position + Vector2(0, -80)
		var d := tg - from
		var len := d.length()
		if len > 120.0:
			var dir := d / len
			var n := int(minf(len - 70.0, 900.0) / 38.0)
			var flow := fposmod(_t * 40.0, 38.0)
			for i in n:
				var p := from + dir * (60.0 + float(i) * 38.0 + flow)
				var k := 1.0 - float(i) / float(maxi(n, 1))
				var mote := BowShot._soft_dot()                                 # a soft glowing mote, not a code-drawn disc
				# a dark halo under a doubled gold heart: one faint gold mote was lost on the bright sky and grass (Q124, row 15)
				var size := 30.0 / zoom
				draw_texture_rect(mote, Rect2(p - Vector2.ONE * size * 0.85, Vector2.ONE * size * 1.7), false, Color(0.2, 0.08, 0.0, _a))
				draw_texture_rect(mote, Rect2(p - Vector2.ONE * size * 0.85, Vector2.ONE * size * 1.7), false, Color(0.2, 0.08, 0.0, _a))
				for twice in 3:
					draw_texture_rect(mote, Rect2(p - Vector2.ONE * size * 0.45, Vector2.ONE * size * 0.9), false, Color(gold, (0.75 + 0.25 * k) * _a))
