class_name ResultScreen
extends CanvasLayer
## Level end, on the approved design g5v3_result_v3: the sign with the title, three stars, the dew on the gold
## plate, buttons: again, next, video ticket (no ads yet: says "soon").

const SIZE := Vector2(1680, 944)
const STAR_AT := [Vector2(652, 288), Vector2(840, 246), Vector2(1016, 290)]

var level_id := ""
var stars := 1
var dew := 0


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	var s := UI.stage(self, SIZE)
	UI.picture(s, UI.tex("result"), Rect2(Vector2.ZERO, SIZE))
	var own := ["star_lit", "star_lit2", "star_lit"]
	for i in 3:
		# the first two painted stars are lit: cover them when not earned; the third is an outline
		if i < 2 and i >= stars:
			UI.picture(s, UI.tex("star_empty"), Rect2(STAR_AT[i] - Vector2(100, 100), Vector2(200, 200)))
		if i >= stars:
			continue
		var sz := 150.0 if i < 2 else 168.0
		var star := UI.picture(s, UI.tex(own[i]), Rect2(STAR_AT[i] - Vector2(sz, sz) * 0.5, Vector2(sz, sz)))
		star.pivot_offset = Vector2(sz, sz) * 0.5
		if i == 2:
			star.scale = Vector2.ZERO
		var tw := star.create_tween()
		tw.tween_interval(0.35 + i * 0.35)
		tw.tween_property(star, "scale", Vector2(1.25, 1.25), 0.15)
		tw.tween_property(star, "scale", Vector2.ONE, 0.2)
	UI.text(s, Strings.t("ui_well_done"), Rect2(520, 46, 640, 120), 58, Color("fff3d0"), 10)
	UI.text(s, "+" + UI.fa(dew) + " " + Strings.t("v4_dew"), Rect2(930, 478, 300, 104), 44, Color("5a3000"), 0)
	UI.hot(s, Rect2(520, 700, 170, 170), func(): Flow.play(get_tree(), level_id))
	UI.hot(s, Rect2(755, 700, 170, 170), func():
		var next := Flow.next_of(level_id)
		if next != "":
			Flow.play(get_tree(), next)
		else:
			Flow.go(get_tree(), Flow.MAP))
	UI.hot(s, Rect2(985, 735, 205, 120), func(): UI.toast(s, Strings.t("ui_soon")))
