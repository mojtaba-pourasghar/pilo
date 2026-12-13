extends Node
## Chapter map, «Clockwork Forest» (TASK_29): the painted valley of map_bg_v4, a pair of medallions on each of its round
## places (clock = the old part, A; leaf = the new part, B), light running along the golden path up to where the player is.
## The picture has seven round places; the eighth level stands before the stone gate (comms/DECISION_QUEUE.md).

const SIZE := Vector2(1680, 944)
## centre of the pair of each level, in walking order
const SPOTS := [
	Vector2(225, 795), Vector2(462, 685), Vector2(492, 378), Vector2(868, 264),
	Vector2(940, 492), Vector2(1405, 628), Vector2(1265, 388), Vector2(1468, 268),
]
## the way from each place to the next, along the painted paths
const WAYS := [
	[Vector2(330, 750)],
	[Vector2(350, 640), Vector2(300, 440)],
	[Vector2(640, 390), Vector2(700, 300)],
	[Vector2(885, 380)],
	[Vector2(1100, 545), Vector2(1260, 640)],
	[Vector2(1345, 500)],
	[Vector2(1385, 340)],
]
const HALF := 50.0

var _s: Control
var _t := 0.0
var _open_medals: Array = []      ## [medal, glow]
var _sparks: Array = []           ## [node, points, phase]
var _flies: Array = []            ## [node, home, phase]


func _ready() -> void:
	get_tree().paused = false
	Snd.music("menu")
	Snd.ambient("")
	_s = UI.stage(self, SIZE)
	UI.picture(_s, V4.painting("map_bg"), Rect2(Vector2.ZERO, SIZE))
	_path()
	for i in SPOTS.size():
		_number(i)
		for part in 2:
			_node(i, part)
	_chapter2()
	_chrome()
	_fireflies()


func _chrome() -> void:
	V4.ribbon(_s, Strings.t("map_title"), Vector2(520, 100), 420.0, 46)
	V4.button(_s, "f_close", Vector2(78, 80), 112.0, "", func(): get_tree().change_scene_to_file(Flow.MENU))
	var gear := V4.button(_s, "b_blue", Vector2(1592, 866), 132.0, "i_gear", func():
		var p := PauseMenu.new()
		p.settings_only = true
		add_child(p), "", 40, 0.4)
	if not Cards.seen().is_empty():                  # TASK_44 row 6 (S5): the memory book, once there is a memory in it
		V4.button(_s, "b_blue", Vector2(1592, 716), 132.0, "", func(): Cards.open_book(self), Strings.t("book_open"), 24)
	gear.set_meta("turns", true)
	set_meta("gear", gear.get_meta("icon"))
	V4.plate(_s, Rect2(162, 50, 190, 60))
	V4.fit(_s, "i_dew", Rect2(146, 40, 80, 80))
	UI.text(_s, UI.fa(int(Flow.progress().get("dew", 0))), Rect2(222, 50, 110, 60), 32, Color("ffe9a8"), 6)
	# what the two medallions mean
	V4.plate(_s, Rect2(620, 872, 420, 62), "plate_wide")
	V4.fit(_s, "medal_old", Rect2(962, 872, 62, 62))
	UI.text(_s, Strings.t("map_old"), Rect2(856, 872, 100, 62), 28, Color("fff3d0"), 5)
	V4.fit(_s, "medal_new", Rect2(760, 872, 62, 62))
	UI.text(_s, Strings.t("map_new"), Rect2(654, 872, 100, 62), 28, Color("fff3d0"), 5)


func _number(i: int) -> void:
	var c: Vector2 = SPOTS[i]
	V4.plate(_s, Rect2(c + Vector2(-38, 38), Vector2(76, 40)))
	UI.text(_s, UI.fa(i + 1), Rect2(c + Vector2(-38, 38), Vector2(76, 40)), 26, Color("fff3d0"), 5)


func _node(i: int, part: int) -> void:
	var c: Vector2 = SPOTS[i] + Vector2((part * 2 - 1) * HALF, -8)
	var is_open := Flow.open(i, part)
	var stars := Flow.stars(Flow.LEVELS[i][part]) if i < Flow.LEVELS.size() else 0
	var glow: Control = null
	if is_open and stars == 0:
		glow = V4.pic(_s, "orb", c, 190.0)
		glow.material = V4.additive()
	var medal := V4.pic(_s, "medal_old" if part == 0 else "medal_new", c, 98.0)
	if not is_open:
		medal.modulate = Color(0.62, 0.64, 0.72)
		V4.fit(_s, "i_lock", Rect2(c + Vector2(-22, 4), Vector2(44, 48)))
	elif stars == 0:
		_open_medals.append([medal, glow])
		V4.fit(_s, "i_play", Rect2(c + Vector2(-17, -86), Vector2(34, 40))).rotation = PI * 0.5      # "play this one"
	else:
		for k in 3:
			var star := V4.fit(_s, "c_star", Rect2(c + Vector2(-44 + k * 29, -66 + (0 if k == 1 else 8)), Vector2(30, 30)))
			if k >= stars:
				star.modulate = Color(0.3, 0.3, 0.38, 0.9)
	var h := UI.hot(_s, Rect2(c - Vector2(50, 56), Vector2(100, 118)), func():
		if Flow.open(i, part):
			var id: String = Flow.LEVELS[i][part]
			if Economy.can_enter(id):
				_start_level(id)
			else:
				var ho := HeartsOut.new()
				ho.closed.connect(func(got: bool):
					if got and Economy.can_enter(id):
						_start_level(id))
				add_child(ho)
		elif i >= Flow.PLAYABLE_NODES:
			UI.toast(_s, Strings.t("ui_soon"))
		else:
			UI.toast(_s, Strings.t("ui_old_first" if part == 1 else "ui_prev_first")))
	h.button_down.connect(func(): medal.scale = Vector2.ONE * 0.9)
	h.button_up.connect(func(): medal.scale = Vector2.ONE)


## little lights walking the painted path from level 1 to the first level not yet finished
func _path() -> void:
	var reached := 0
	while reached < SPOTS.size() - 1 and Flow.stars(Flow.LEVELS[reached][1]) > 0:
		reached += 1
	var points := PackedVector2Array([SPOTS[0] + Vector2(-110, 40), SPOTS[0]])
	for i in reached:
		for p in WAYS[i]:
			points.append(p)
		points.append(SPOTS[i + 1])
	var length := 0.0
	for k in points.size() - 1:
		length += points[k].distance_to(points[k + 1])
	for k in maxi(3, int(length / 70.0)):
		var n := V4.pic(_s, "spark_a" if k % 2 == 0 else "orb", points[0], 34.0 if k % 2 == 0 else 44.0)
		n.material = V4.additive()
		_sparks.append([n, points, float(k) / maxi(3, int(length / 70.0))])


## the stone gate under the great clock leads on to chapter 2: a padlock until chapter 1 is finished, then a glow ("soon")
func _chapter2() -> void:
	var is_open := Flow.stars("ch01_l8_b") > 0
	var at := Vector2(1402, 74)
	if is_open:
		var glow := V4.pic(_s, "orb", at, 260.0)
		glow.material = V4.additive()
		_open_medals.append([glow, null])
	else:
		V4.fit(_s, "i_lock", Rect2(at - Vector2(36, -26), Vector2(72, 80)))
	UI.hot(_s, Rect2(at - Vector2(100, 70), Vector2(200, 190)), func(): UI.toast(_s, Strings.t("ce_ch2_soon" if is_open else "ce_ch2_locked")))


func _fireflies() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for k in 20:
		var home := Vector2(rng.randf_range(60.0, SIZE.x - 60.0), rng.randf_range(140.0, SIZE.y - 60.0))
		var n := V4.pic(_s, ["fly_a", "fly_b", "fly_c", "fly_d"][k % 4], home, rng.randf_range(18.0, 36.0))
		n.material = V4.additive()
		_flies.append([n, home, rng.randf_range(0.0, TAU)])


func _process(delta: float) -> void:
	_t += delta
	for m in _open_medals:
		(m[0] as Control).scale = Vector2.ONE * (1.0 + 0.07 * sin(_t * 3.2))
		if m[1] != null:
			(m[1] as Control).modulate.a = 0.5 + 0.25 * sin(_t * 3.2)
	for s in _sparks:
		var points: PackedVector2Array = s[1]
		var total := 0.0
		for k in points.size() - 1:
			total += points[k].distance_to(points[k + 1])
		var d := fposmod(float(s[2]) + _t * 60.0 / total, 1.0) * total
		var at := points[0]
		for k in points.size() - 1:
			var seg := points[k].distance_to(points[k + 1])
			if d <= seg:
				at = points[k].lerp(points[k + 1], d / seg)
				break
			d -= seg
		var n: Control = s[0]
		n.position = at - n.size * 0.5
		n.rotation = _t * 1.5 + float(s[2]) * TAU
		n.modulate.a = 0.55 + 0.45 * sin(_t * 4.0 + float(s[2]) * 20.0)
	for f in _flies:
		var n: Control = f[0]
		var ph: float = f[2]
		n.position = (f[1] as Vector2) + Vector2(sin(_t * 0.5 + ph) * 34.0, cos(_t * 0.7 + ph) * 22.0) - n.size * 0.5
		n.modulate.a = clampf(0.5 + 0.6 * sin(_t * 2.0 + ph * 3.0), 0.0, 1.0)
	if has_meta("gear"):
		(get_meta("gear") as Control).rotation = _t * 0.5


## TASK_30 row 12: the first time a level part is started its own story is told first (Flow.begin); then the card and the count 3-2-1.
func _start_level(id: String) -> void:
	Flow.begin(self, id)
