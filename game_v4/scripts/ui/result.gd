class_name ResultScreen
extends CanvasLayer
## Level end, exactly art_in/ui_v4/result_v4.png: the arch with three stars, the gold ribbon (title), three plates (dew, coins,
## diamonds) and a wide plate (stars line / repeat), the blue "again" and gold "next" buttons. The design has no text: the numbers
## and words are drawn on the blank plates from strings_fa.json. The values come from Economy.on_finish (level.gd passes them in).

const SIZE := Vector2(1680, 944)
## the three star slots of the design (centre, painted size)
const SLOT := [Vector2(689, 162), Vector2(832, 123), Vector2(987, 158)]
const LIT := Vector2(128, 122)

var level_id := ""
var stars := 1
var dew := 0
var coins := 0
var diamonds := 0
var repeat := false
var new_stars := false
var chapter_end := false           ## the last level of chapter 1: the title says the chapter is finished


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	var s := UI.stage(self, SIZE)
	UI.picture(s, load("res://art/ui/g1/result_bg.png"), Rect2(Vector2.ZERO, SIZE))
	var lit: Texture2D = load("res://art/ui/g1/result_star_lit_c.png")
	var grey: Texture2D = load("res://art/ui/g1/result_star_grey.png")
	for i in 3:
		if i < 2 and i < stars:
			continue                          # the design paints these two stars lit: an earned one is just the painted star
		if i < 2:
			# an unearned painted-lit star: a navy disc (the arch's colour) hides the yellow edge, the grey star goes over it
			var big := Vector2(150, 144) if i == 0 else Vector2(142, 146)
			if i == 1:
				_disc(s, SLOT[i], 72.0)
			UI.picture(s, grey, Rect2(SLOT[i] - big * 0.5, big))
		elif i < stars:
			var sz := Vector2(128, 132)       # the third slot: a gold star (the grey one recoloured) pops over the painted grey one
			var star := UI.picture(s, lit, Rect2(SLOT[i] - sz * 0.5, sz))
			star.pivot_offset = sz * 0.5
			star.scale = Vector2.ZERO
			var tw := star.create_tween()
			tw.tween_interval(0.6)
			tw.tween_property(star, "scale", Vector2(1.25, 1.25), 0.15)
			tw.tween_property(star, "scale", Vector2.ONE, 0.2)
	var gold := Color("fff3d0")
	for k in stars:                                    # a chime for each earned star, then the fanfare
		get_tree().create_timer(0.3 + 0.4 * k).timeout.connect(Snd.play.bind("star", 0.0, 1.0 + 0.12 * k))
	get_tree().create_timer(0.4 * stars + 0.5).timeout.connect(Snd.play.bind("win", -3.0, 1.0))
	if chapter_end:
		UI.text(s, Strings.t("ce_chapter_done"), Rect2(640, 226, 390, 76), 44, Color("5a3000"), 0)
	else:
		UI.text(s, Strings.t("ui_well_done"), Rect2(660, 222, 350, 82), 52, Color("5a3000"), 0)
	UI.text(s, UI.fa(dew) + " " + Strings.t("v4_dew"), Rect2(695, 332, 402, 68), 40, gold, 8)
	UI.text(s, UI.fa(coins) + " " + Strings.t("ui_coins"), Rect2(695, 437, 402, 68), 40, gold, 8)
	UI.text(s, UI.fa(diamonds) + " " + Strings.t("ui_diamonds"), Rect2(695, 543, 402, 68), 40, gold, 8)
	var line := Strings.t("ce_chapter_line") if chapter_end and not repeat else Strings.t("result_repeat") if repeat else (Strings.t("result_new_stars") if new_stars else Strings.t("result_stars_line").replace("{n}", UI.fa(stars)))
	UI.text(s, line, Rect2(545, 650, 585, 66), 36, gold, 8)
	var again := Rect2(548, 785, 278, 118)
	var next := Rect2(860, 785, 282, 118)
	UI.hot(s, again, func(): Flow.play(get_tree(), level_id, true))
	UI.hot(s, next, func():
		var n := Flow.next_of(level_id)
		if n != "":
			Flow.play(get_tree(), n, true)
		else:
			Flow.go(get_tree(), Flow.MAP))


func _disc(s: Control, c: Vector2, r: float) -> void:
	var disc := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("12275f")
	sb.set_corner_radius_all(int(r))
	disc.add_theme_stylebox_override("panel", sb)
	disc.position = c - Vector2(r, r)
	disc.size = Vector2(r, r) * 2.0
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(disc)
