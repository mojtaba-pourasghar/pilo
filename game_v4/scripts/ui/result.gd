class_name ResultScreen
extends CanvasLayer
## Level end in the V4 kit (TASK_29) on the clockmaker's workshop, the owner's layout kept: three stars, the title ribbon, three
## plates (dew, coins, diamonds) and a wide plate (stars line / repeat), "again" and "next". Beside the panel the goal of the part:
## the glowing egg for the old world, Arsam and a happy Pilo for the new one. The values come from Economy.on_finish.

const SIZE := Vector2(1680, 944)
const SLOT := [Vector2(716, 128), Vector2(840, 104), Vector2(964, 128)]

var level_id := ""
var stars := 1
var dew := 0
var coins := 0
var diamonds := 0
var repeat := false
var new_stars := false
var chapter_end := false           ## the last level of chapter 1: the title says the chapter is finished


var _pilo: PiloRig


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	var s := UI.stage(self, SIZE)
	V4.backdrop(s, SIZE, 0.86)
	_company(s)
	V4.frame(s, Rect2(530, 232, 620, 510), "f_wide")
	V4.ribbon(s, Strings.t("ce_chapter_done" if chapter_end else "ui_well_done"), Vector2(840, 274), 470.0, 38 if chapter_end else 50)
	for i in 3:
		V4.pic(s, "c_star", SLOT[i], 124.0 if i == 1 else 108.0).modulate = Color(0.25, 0.22, 0.3, 0.92)
	for i in mini(stars, 3):
		V4.glow(s, SLOT[i], 210.0, 0.45)
		var star := V4.pic(s, "c_star", SLOT[i], 132.0 if i == 1 else 116.0)
		star.scale = Vector2.ZERO
		var tw := star.create_tween()
		tw.tween_interval(0.3 + 0.4 * i)
		tw.tween_property(star, "scale", Vector2(1.3, 1.3), 0.16)
		tw.tween_property(star, "scale", Vector2.ONE, 0.2)
	var gold := Color("fff3d0")
	for k in stars:                                    # a chime for each earned star, then the fanfare
		get_tree().create_timer(0.3 + 0.4 * k).timeout.connect(Snd.play.bind("star", 0.0, 1.0 + 0.12 * k))
	get_tree().create_timer(0.4 * stars + 0.5).timeout.connect(Snd.play.bind("win", -3.0, 1.0))
	var rows := [["i_dew", UI.fa(dew) + " " + Strings.t("v4_dew")], ["i_coin", UI.fa(coins) + " " + Strings.t("ui_coins")],
			["i_gem", UI.fa(diamonds) + " " + Strings.t("ui_diamonds")]]
	for i in 3:
		var y := 394.0 + 86.0 * i
		V4.plate(s, Rect2(668, y - 38.0, 390, 76))
		V4.pulse(V4.fit(s, rows[i][0], Rect2(590, y - 42.0, 84, 84)), 0.07, 1.6, 0.3 * i)
		UI.text(s, rows[i][1], Rect2(690, y - 38.0, 360, 76), 36, gold, 8)
	var line := Strings.t("result_pilo_deed") if level_id == "ch01_l1_b" and not repeat else Strings.t("ce_chapter_line") if chapter_end and not repeat else Strings.t("result_repeat") if repeat else (Strings.t("result_new_stars") if new_stars else Strings.t("result_stars_line").replace("{n}", UI.fa(stars)))
	V4.plate(s, Rect2(560, 628, 560, 84), "plate_wide")
	if chapter_end and not repeat:                          # Q166: the reward card names the bow's new rank too
		UI.text(s, line, Rect2(580, 635, 520, 40), 26, gold, 8)
		UI.text(s, Strings.t("ce_bow_rank"), Rect2(580, 671, 520, 34), 21, gold, 6)
	else:
		UI.text(s, line, Rect2(580, 628, 520, 84), 32, gold, 8)
	V4.button(s, "b_blue", Vector2(688, 836), 170.0, "gl_restart", func(): Flow.play(get_tree(), level_id, true))
	var next := V4.button(s, "b_pill_m", Vector2(986, 836), 300.0, "i_play", func():
		var n := Flow.next_of(level_id)
		if n != "":
			Flow.play(get_tree(), n, true)
		else:
			Flow.go(get_tree(), Flow.MAP), "", 40, 0.4)
	V4.pulse(next, 0.05, 1.2)


func _company(s: Control) -> void:
	if level_id.ends_with("_a") or level_id == "":
		V4.glow(s, Vector2(280, 600), 520.0, 0.5)
		V4.pulse(V4.pic(s, "goal_egg", Vector2(280, 640), 330.0), 0.05, 2.0)
		V4.pulse(V4.pic(s, "medal_old", Vector2(1400, 620), 230.0), 0.03, 2.6)
		return
	var arsam := ArsamRig.new()
	arsam.set_base_scale(0.5)
	arsam.on_floor = true
	arsam.position = Vector2(240, 850)
	s.add_child(arsam)
	for p in ["wing_c", "wing_l", "wing_r"]:
		if arsam.bones.has(p):
			(arsam.bones[p] as Node2D).visible = false
	_pilo = PiloRig.make()
	_pilo.mode = "happy"
	_pilo.scale = Vector2(-0.42, 0.42)
	_pilo.position = Vector2(1400, 850)
	s.add_child(_pilo)


func _process(delta: float) -> void:
	if _pilo != null:
		_pilo.tick(delta)
