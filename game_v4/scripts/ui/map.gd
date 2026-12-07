extends Node
## Chapter map, on the approved design g5v3_map_v3: paired nodes along the golden path (leaf = the old part, A;
## clock = the new part, B). Levels 1 and 2 are built; the rest keep their painted padlocks.

const SIZE := Vector2(1680, 944)
const PAIRS := [
	[Vector2(398, 668), Vector2(512, 668)], [Vector2(441, 336), Vector2(553, 336)], [Vector2(816, 240), Vector2(929, 240)],
	[Vector2(918, 486), Vector2(1031, 486)], [Vector2(1317, 600), Vector2(1429, 600)], [Vector2(1222, 376), Vector2(1335, 376)],
	[Vector2(566, 806), Vector2(679, 806)], [Vector2(1096, 808), Vector2(1209, 808)],      # levels 7 and 8: PROVISIONAL places (the map design has only six pairs; the plate is a crop of a painted one)
]
const DESIGNED := 6


func _ready() -> void:
	get_tree().paused = false
	Snd.music("menu")
	Snd.ambient("")
	var s := UI.stage(self, SIZE)
	UI.picture(s, UI.tex("map"), Rect2(Vector2.ZERO, SIZE))
	UI.text(s, UI.fa(int(Flow.progress().get("dew", 0))), Rect2(500, 26, 160, 54), 30, Color("ffe9a8"))
	UI.hot(s, Rect2(20, 740, 160, 160), func(): get_tree().change_scene_to_file(Flow.MENU))
	UI.hot(s, Rect2(1500, 740, 160, 160), func():
		var p := PauseMenu.new()
		p.settings_only = true
		add_child(p))
	_chapter2(s)
	for i in PAIRS.size():
		if i >= DESIGNED:
			var plate := UI.picture(s, load("res://art/ui/map_pair_extra.png"), Rect2((PAIRS[i][0] + PAIRS[i][1]) * 0.5 - Vector2(126, 75), Vector2(252, 150)))
			plate.modulate = Color(1, 1, 1, 0.96)
		for part in 2:
			_node(s, i, part)


## The cave at the top right is the door to chapter 2: a padlock until chapter 1 is finished, then a pulsing glow (the chapter itself is not built yet: "soon").
func _chapter2(s: Control) -> void:
	var open := Flow.stars("ch01_l8_b") > 0
	var door := Rect2(1330, 110, 240, 230)
	var mark := Chapter2Mark.new()
	mark.open = open
	mark.position = door.position + door.size * 0.5
	s.add_child(mark)
	UI.hot(s, door, func(): UI.toast(s, Strings.t("ce_ch2_soon" if open else "ce_ch2_locked")))


class Chapter2Mark extends Node2D:
	var open := false
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if open:
			var a := 0.45 + 0.25 * sin(_t * 3.0)
			draw_arc(Vector2(0, 20), 96.0 + sin(_t * 3.0) * 5.0, 0, TAU, 48, Color(0.5, 1.0, 0.4, a), 8.0)
			draw_arc(Vector2(0, 20), 80.0, 0, TAU, 48, Color(1, 0.95, 0.6, a * 0.7), 4.0)
			return
		draw_circle(Vector2(0, 40), 40.0, Color("2a1f3d"))                # a gold padlock
		draw_circle(Vector2(0, 40), 36.0, Color("f2b632"))
		draw_arc(Vector2(0, 14), 22.0, PI, TAU, 20, Color("7a5a10"), 9.0)
		draw_rect(Rect2(-8, 34, 16, 20), Color("7a3d00"))


func _node(s: Control, i: int, part: int) -> void:
	var c: Vector2 = PAIRS[i][part]
	if Flow.open(i, part):
		var m := Medal.new()
		m.position = c + Vector2(0, 44)
		m.stars = Flow.stars(Flow.LEVELS[i][part])
		s.add_child(m)
	UI.hot(s, Rect2(c - Vector2(56, 56), Vector2(112, 130)), func():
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
		elif i >= Flow.LEVELS.size():
			UI.toast(s, Strings.t("ui_soon"))
		else:
			UI.toast(s, Strings.t("ui_old_first" if part == 1 else "ui_prev_first")))


## The very first time level 1 is started the story is told first; then the count 3-2-1 in the level.
func _start_level(id: String) -> void:
	if id == "ch01_l1_a" and Flow.stars(id) == 0 and not Engine.has_meta("story_seen"):
		Engine.set_meta("story_seen", true)
		var story := StoryReel.new()
		story.done.connect(func(): Flow.play(get_tree(), id, true))
		add_child(story)
		return
	Flow.play(get_tree(), id, true)


## A gold medal over the painted padlock: a play mark when open (breathing), three small stars when finished.
class Medal extends Node2D:
	var stars := 0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if stars == 0:
			draw_arc(Vector2(0, -44), 64.0 + sin(_t * 3.0) * 4.0, 0, TAU, 48, Color(1, 0.9, 0.45, 0.45 + 0.2 * sin(_t * 3.0)), 7.0)
		draw_circle(Vector2.ZERO, 24.0, Color("2a1f3d"))
		draw_circle(Vector2.ZERO, 21.0, Color("f2b632"))
		if stars == 0:
			draw_colored_polygon(PackedVector2Array([Vector2(-6, -11), Vector2(12, 0), Vector2(-6, 11)]), Color("7a3d00"))
			return
		for i in 3:
			var p := Vector2(-13 + i * 13, 1)
			var pts := PackedVector2Array()
			for k in 10:
				var r := 6.5 if k % 2 == 0 else 2.8
				pts.append(p + Vector2.from_angle(-PI * 0.5 + k * PI / 5.0) * r)
			draw_colored_polygon(pts, Color("fff4c2") if i < stars else Color(0.45, 0.28, 0.05, 0.7))
