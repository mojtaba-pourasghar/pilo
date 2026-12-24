class_name Ritual
extends Arena
## TASK_51 part A: the ritual of light (L8-A), on the arena's own 3/4 floor and screen (V6_02), from data/arenas/arena_l8_a.json.
## Nobody is fought: the grandfather beats the song stone on the marked beats; every true blow sends a ring of light that pushes
## the Murk wave back to the edge. A wave that reaches the stone = half a heart and that round again (each round is a check
## point). Three rounds, three ways: all beats by hand; the companion (elder Pilo takes every fourth beat, elder Verdlin's root
## wall holds one side); the helpers (Fenwyl's lullaby slows the beat 20 %, Tamrel's barricade stops one wave). PLACEHOLDER.

const PREP := 2.6
const BETWEEN := 2.0

var rounds: Array = []
var round_i := 0
var state := "prep"              ## prep | play | between
var st_t := PREP
var clock := 0.0                 ## seconds of the round that is playing
var beats: Array = []            ## {t, inst ("stone"|"bell"), side, hit, ticked}
var front := {"l": 0.0, "r": 0.0}
var side := "l"                  ## the side the wave comes from now
var slow_k := 1.0                ## 1.25 while Fenwyl sings
var pilo_on := false
var wall_side := ""
var wall_left := 0               ## beats the root wall still stands
var wall_cool := 0.0
var barricade := ""              ## the side Tamrel's barricade stands on ("" = none)
var barricade_used := false
var rings: Array = []            ## {t} rings of light from the stone
var miss_flash := 0.0
var ritual := {"hits": 0, "misses": 0, "false": 0, "reaches": 0, "pilo": 0, "wall": 0, "song": 0, "barricade": 0, "rounds": 0,
	"retries": 0, "secs": 0.0}
var stone_at := Vector2(3.5, 2.0)
var bell_at := Vector2(4.1, 2.9)
var _stage: Node2D
var _waves: Node2D


func _ready() -> void:
	super()
	for c in get_children():                       # (no guardian's bar and chain here: the ritual has its own words)
		if c is Arena.Front:
			c.queue_free()
	heals.clear()
	rounds = d.rounds
	stone_at = Vector2(d.stone[0], d.stone[1])
	bell_at = Vector2(d.bell[0], d.bell[1])
	_add_member("verdlin", "verdlin", Vector2(2.3, 0.8), 1.0)
	boss.pos = Vector2(d.young[0], d.young[1])
	boss.face = -1.0
	hero().pos = stone_at + Vector2(-0.6, 0.35)
	companion().pos = Vector2(2.4, 3.3)
	_stage = Stage.new()
	_stage.a = self
	_world.add_child(_stage)
	_waves = Waves.new()
	_waves.a = self
	add_child(_waves)
	var words := Words.new()
	words.a = self
	add_child(words)
	if level != null and level.get("v6") != null:          # a round already cleared stays cleared (check point)
		for i in range(rounds.size() - 1, 0, -1):
			if level.v6.flags.has("ritual_r%d" % i):
				round_i = i
				break
	_new_round()
	_place()


func verdlin() -> Dictionary:
	for m in members:
		if m.kind == "verdlin":
			return m
	return {}


func cfg_now() -> Dictionary:
	return rounds[mini(round_i, rounds.size() - 1)]


func beat_secs() -> float:
	return 60.0 / float(cfg_now().bpm) * slow_k


## the marked beats of this round, from its pattern ("x" a beat, "." a rest), instruments ("s" stone, "b" bell) and side
## switches; the times are laid out again whenever the lullaby changes the tempo
func _new_round() -> void:
	var c := cfg_now()
	state = "prep"
	st_t = PREP
	clock = 0.0
	front = {"l": 0.0, "r": 0.0}
	side = String(c.get("sides", "l"))[0]
	slow_k = 1.0
	pilo_on = false
	wall_side = ""
	wall_left = 0
	barricade = ""
	barricade_used = false
	beats.clear()
	var pattern := String(c.pattern)
	var inst := String(c.get("inst", "s"))
	var every := int(c.get("switch", 0))
	var sides := String(c.get("sides", "l"))
	var n := 0
	var i := 0
	while n < int(c.beats):
		if pattern[i % pattern.length()] == "x":
			var sd := sides[(n / every) % sides.length()] if every > 0 else sides[0]
			beats.append({"slot": i, "n": n, "inst": "bell" if inst[n % inst.length()] == "b" else "stone", "side": sd, "hit": false, "gone": false, "t": 0.0})
			n += 1
		i += 1
	_lay(0.0)
	say("ritual_round_%d" % (round_i + 1))


func _lay(from: float) -> void:
	var secs := beat_secs()
	var first := -1
	for b in beats:
		if b.gone:
			continue
		if first < 0:
			first = int(b.slot)
		b.t = from + secs * (1.0 + float(int(b.slot) - first))


func next_beat() -> Dictionary:
	for b in beats:
		if not b.gone:
			return b
	return {}


func in_reach(inst: String) -> bool:
	var at := bell_at if inst == "bell" else stone_at
	return (hero().pos as Vector2).distance_to(at) <= float(d.get("reach", 1.4))


## the grandfather's blow on the stone / on the bell: true on a marked beat of that instrument, near it
func strike(inst: String) -> bool:
	if over or state != "play" or hero().downed or attack_cool > 0.0:
		return false
	attack_cool = 0.16
	hero().act = 0.25
	Snd.play("wood_work" if inst == "stone" else "bell_ring", -5.0, 1.0 if inst == "stone" else 1.25)
	if not in_reach(inst):
		say("ritual_near")
		return false
	var w := float(cfg_now().get("window", 0.18))
	for b in beats:
		if b.gone or b.hit:
			continue
		if absf(float(b.t) - clock) <= w and String(b.inst) == inst:
			_true_blow(b)
			ritual.hits += 1
			return true
		if float(b.t) > clock + w:
			break
	ritual["false"] += 1                        # (beating anyhow only feeds the smoke)
	front[side] = minf(1.0, float(front[side]) + float(d.get("false_step", 0.05)))
	miss_flash = 0.25
	return false


func _true_blow(b: Dictionary) -> void:
	b.hit = true
	front[b.side] = maxf(0.0, float(front[b.side]) - float(d.get("push", 0.22)))
	rings.append({"t": 0.0, "bell": b.inst == "bell"})


func do_attack() -> bool:
	return strike("stone")


func do_special() -> bool:
	return strike("bell")


func do_dodge() -> bool:
	return false


## the called companion: elder Pilo takes every fourth beat until the round ends; elder Verdlin raises a root wall
func do_companion() -> bool:
	if over or state == "between":
		return false
	if String(companion().who) == "pilo_elder" and String(d.companion) == "pilo_elder":
		if pilo_on:
			return false
		pilo_on = true
		companion().act = 0.5
		say("ritual_pilo")
		return true
	if wall_left > 0 or wall_cool > 0.0:
		return false
	wall_side = side
	wall_left = int(d.get("wall_beats", 8))
	wall_cool = float(d.get("wall_cool", 14.0))
	verdlin().act = 0.8
	ritual.wall += 1
	Snd.play("gate_fall", -10.0, 1.4)
	say("ritual_wall")
	return true


## ✦ call the other companion (elder Pilo / elder Verdlin); what the first one already does stays
func do_swap() -> bool:
	if over:
		return false
	d.companion = "verdlin_elder" if String(d.companion) == "pilo_elder" else "pilo_elder"
	Snd.play("switch_role", -6.0, 0.8 if d.companion == "verdlin_elder" else 1.2)
	say("ritual_call_" + String(d.companion))
	return true


## Tamrel: a barricade on the side the wave comes from (one a round)
func do_helper() -> bool:
	if over or barricade_used or state == "between":
		return false
	barricade_used = true
	barricade = side
	helper().act = 0.8
	ritual.barricade += 1
	Snd.play("wood_work", -3.0, 0.7)
	say("ritual_barricade")
	return true


## Fenwyl: the lullaby; the rest of this round beats 20 % slower
func do_song() -> bool:
	if over or slow_k > 1.0 or state == "between":
		return false
	var nb := next_beat()
	slow_k = float(d.get("song_slow", 1.25))
	if not nb.is_empty():
		_lay(maxf(clock, float(nb.t)) - beat_secs())
	if not helper2().is_empty():
		helper2().act = 1.0
	songs += 1
	ritual.song += 1
	Snd.play("dew", -4.0, 0.8)
	say("ritual_song")
	return true


func step(delta: float) -> void:
	_say_t = maxf(0.0, _say_t - delta)
	if over:
		_end_t -= delta
		_place()
		_animate(delta)
		if _end_t <= 0.0 and not is_queued_for_deletion():
			get_tree().paused = false
			_uncover()
			ended.emit(won)
			queue_free()
		return
	ritual.secs += delta
	attack_cool = maxf(0.0, attack_cool - delta)
	wall_cool = maxf(0.0, wall_cool - delta)
	miss_flash = maxf(0.0, miss_flash - delta)
	for m in members:
		m.invuln = maxf(0.0, m.invuln - delta)
		m.act = maxf(0.0, m.act - delta)
		if m.kind != "hero":
			m.speed = 0.0
	for r in rings.duplicate():
		r.t += delta
		if r.t > 0.7:
			rings.erase(r)
	_move_hero(delta)
	match state:
		"prep":
			st_t -= delta
			if st_t <= 0.0:
				state = "play"
		"between":
			st_t -= delta
			if st_t <= 0.0:
				if round_i >= rounds.size():
					_win()
				else:
					_new_round()
		"play":
			_play(delta)
	_place()
	_animate(delta)


func _play(delta: float) -> void:
	clock += delta
	var secs := beat_secs()
	var w := float(cfg_now().get("window", 0.18))
	var nb := next_beat()
	if not nb.is_empty():
		side = String(nb.side)
	for b in beats:
		if b.gone:
			continue
		if not b.has("ticked") and clock >= float(b.t):
			b["ticked"] = true
			Snd.play("wood_work", -16.0, 1.5 if b.inst == "stone" else 1.9)
			if pilo_on and not b.hit and (int(b.n) % 4) == 3:        # elder Pilo's own beat
				_true_blow(b)
				companion().act = 0.35
				ritual.pilo += 1
		if clock > float(b.t) + w:
			b.gone = true
			if not b.hit:
				ritual.misses += 1
				miss_flash = 0.2
			if wall_left > 0:
				wall_left -= 1
				if wall_left == 0:
					wall_side = ""
	# the smoke comes on: "advance" of the way each beat (half behind the root wall); the other side draws back
	var adv := float(cfg_now().get("advance", 0.12)) / secs * delta
	if wall_left > 0 and wall_side == side:
		adv *= float(d.get("wall_k", 0.4))
	front[side] = minf(1.0, float(front[side]) + adv)
	var other := "r" if side == "l" else "l"
	front[other] = maxf(0.0, float(front[other]) - delta * 0.5)
	if barricade == side and float(front[side]) >= float(d.get("barricade_at", 0.7)):
		front[side] = 0.15                                     # the barricade takes the wave, and falls
		barricade = ""
		Snd.play("log_break", -5.0, 0.8)
		_shake = 0.2
	if float(front[side]) >= 1.0:
		_reach()
	elif next_beat().is_empty():
		ritual.rounds += 1
		round_i += 1
		if level != null and level.get("v6") != null:
			level.v6.set_flag("ritual_r%d" % round_i)
		state = "between"
		st_t = BETWEEN
		front = {"l": 0.0, "r": 0.0}
		Snd.play("piece_found", -6.0, 0.8 + 0.15 * round_i)
		say("ritual_round_done")


## the wave touches the stone and him: half a heart, and this round from its start
func _reach() -> void:
	ritual.reaches += 1
	ritual.retries += 1
	_shake = 0.4
	hero().invuln = 0.0
	hurt(hero(), 1)
	if not over:
		_new_round()
		say("ritual_again")


func button_rect(name: String) -> Rect2:
	if name == "helper2":
		return Rect2(Vector2(24, 248) * _k, Vector2(70, 70) * _k)
	if name == "swap":
		return Rect2(Vector2(_view.x - 476 * _k, _view.y - 176 * _k), Vector2.ONE * 92.0 * _k)
	return super(name)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		if button_rect("helper2").grow(8.0).has_point(event.position):
			do_song()
			get_viewport().set_input_as_handled()
			return
		if button_rect("swap").grow(8.0).has_point(event.position):
			do_swap()
			get_viewport().set_input_as_handled()
			return
		if button_rect("dodge").grow(8.0).has_point(event.position):
			return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M:
		do_song()
		return
	super(event)


## the two song instruments, drawn among the party (the far ones first)
class Stage extends Node2D:
	var a: Ritual

	func _process(_delta: float) -> void:
		position = a.screen(a.stone_at)
		queue_redraw()

	func _draw() -> void:
		var k: float = a._k * (0.9 + 0.18 * a.stone_at.y / Arena.H)
		var t := Time.get_ticks_msec() / 1000.0
		var lit := 0.25 + 0.05 * sin(t * 2.0)
		for r in a.rings:
			if not r.bell:
				lit = maxf(lit, 0.9 - r.t)
		draw_texture_rect(BowShot._soft_dot(), Rect2(Vector2(-120, -170) * k, Vector2(240, 220) * k), false, Color(0.95, 0.77, 0.42, lit))
		draw_colored_polygon(PackedVector2Array([Vector2(-52, 8) * k, Vector2(-42, -70) * k, Vector2(-6, -104) * k, Vector2(40, -74) * k, Vector2(54, 8) * k]), Color("4a4038"))
		for i in 3:
			draw_arc(Vector2(0, -46) * k, (14.0 + 11.0 * i) * k, -PI * 0.8, -PI * 0.2, 12, Color("f2c46b"), 5.0 * k)
		var bp := a.screen(a.bell_at) - position                  # the bell on its horn frame
		var sway := sin(t * 3.0) * 0.06
		for r in a.rings:
			if r.bell:
				sway = sin(float(r.t) * 30.0) * 0.35 * (1.0 - float(r.t))
		draw_line(bp + Vector2(-34, 6) * k, bp + Vector2(-22, -96) * k, Color("6b5a44"), 9.0 * k)
		draw_line(bp + Vector2(34, 6) * k, bp + Vector2(22, -96) * k, Color("6b5a44"), 9.0 * k)
		draw_line(bp + Vector2(-26, -96) * k, bp + Vector2(26, -96) * k, Color("6b5a44"), 9.0 * k)
		draw_set_transform(bp + Vector2(0, -94) * k, sway, Vector2.ONE)
		draw_colored_polygon(PackedVector2Array([Vector2(-10, 4) * k, Vector2(10, 4) * k, Vector2(22, 46) * k, Vector2(-22, 46) * k]), Color("c9932e"))
		draw_circle(Vector2(0, 50) * k, 7.0 * k, Color("8a5a2b"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## OB72: the Murk wave (a ring of smoke from the arena's edge toward the stone), the rings of light, the root wall and the
## barricade, and the beat cue (a circle closing on the instrument to strike)
class Waves extends Node2D:
	var a: Ritual

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var k := a._k
		var t := Time.get_ticks_msec() / 1000.0
		for s in ["l", "r"]:
			var p := float(a.front[s])
			if p <= 0.005 and not (a.side == s and a.state == "play"):
				continue
			var edge := 0.0 if s == "l" else Arena.W
			var u := lerpf(edge, a.stone_at.x, p)
			for i in 15:
				var v := (i + 0.5) * Arena.H / 15.0
				var bend := 0.35 * sin(PI * v / Arena.H) * (1.0 if s == "l" else -1.0)
				var c := a.screen(Vector2(u + bend + 0.08 * sin(t * 4.0 + i), v)) + Vector2(0, -20) * k
				draw_circle(c, (26.0 + 8.0 * sin(t * 3.0 + i * 1.7)) * k, Color(0.36, 0.25, 0.48, 0.42))
				draw_circle(c + Vector2(-14 if s == "l" else 14, -22) * k, 15.0 * k, Color(0.36, 0.25, 0.48, 0.25))
		if a.wall_left > 0:                                        # elder Verdlin's root wall
			var u := 0.75 if a.wall_side == "l" else Arena.W - 0.75
			for i in 9:
				var b := a.screen(Vector2(u, 0.2 + i * 0.45))
				draw_line(b, b + Vector2(10 * sin(i * 2.0), -72) * k, Color("6b4a2e"), 13.0 * k)
				draw_line(b + Vector2(0, -34) * k, b + Vector2(22, -58) * k, Color("5f8f3a"), 7.0 * k)
		if a.barricade != "":                                      # Tamrel's barricade of fallen horns
			var u := lerpf(0.0 if a.barricade == "l" else Arena.W, a.stone_at.x, float(a.d.get("barricade_at", 0.7)))
			for i in 6:
				var b := a.screen(Vector2(u, 0.5 + i * 0.6))
				draw_line(b + Vector2(-26, 0) * k, b + Vector2(20, -52) * k, Color("8a6a4a"), 12.0 * k)
				draw_line(b + Vector2(26, 0) * k, b + Vector2(-20, -52) * k, Color("a9854f"), 12.0 * k)
		for r in a.rings:
			var c := a.screen(a.bell_at if r.bell else a.stone_at) + Vector2(0, -50) * k
			var rr: float = (40.0 + 620.0 * float(r.t)) * k
			draw_set_transform(c, 0.0, Vector2(1.0, 0.45))
			draw_arc(Vector2.ZERO, rr, 0.0, TAU, 48, Color(0.95, 0.77, 0.42, 0.85 * (1.0 - r.t / 0.7)), 12.0 * k)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var nb := a.next_beat()
		if a.state == "play" and not nb.is_empty() and not nb.hit:
			var left := float(nb.t) - a.clock
			if left < a.beat_secs() * 1.4:
				var bell: bool = nb.inst == "bell"
				var c := a.screen(a.bell_at if bell else a.stone_at) + Vector2(0, -52) * k
				var col := Color("9ad3e6") if bell else Color("ffd27a")
				draw_arc(c, 46.0 * k, 0.0, TAU, 32, Color(col.r, col.g, col.b, 0.5), 4.0 * k)
				var on := absf(left) <= float(a.cfg_now().get("window", 0.18))
				draw_arc(c, (46.0 + 120.0 * maxf(0.0, left)) * k, 0.0, TAU, 40, col, (10.0 if on else 6.0) * k)


## the words, the round's beats in a row, the hearts, the portraits and buttons
class Words extends Node2D:
	var a: Ritual

	func _ready() -> void:
		z_index = 50

	func _process(_delta: float) -> void:
		queue_redraw()

	func _t(at: Vector2, value: String, size: int, color := Color("fff6dc")) -> void:
		V6.text(self, at, value, size, color)

	func _button(name: String, label: String, ready_now: bool, fill: Color) -> void:
		var r := a.button_rect(name)
		var c := r.get_center()
		var k := a._k
		draw_circle(c, r.size.x * 0.5, Color("101c36", 0.92))
		draw_circle(c, r.size.x * 0.5 - 7 * k, fill if ready_now else Color("3c4048"))
		draw_arc(c, r.size.x * 0.5 - 3 * k, 0, TAU, 40, Color("e8b94a"), 4.0)
		_t(c + Vector2(0, 8 * k), label, int(22 * k))

	func _draw() -> void:
		var k := a._k
		var v := a._view
		_t(Vector2(v.x * 0.5, 44 * k), Strings.t("ritual_title") % UI.fa(mini(a.round_i + 1, a.rounds.size())), int(30 * k), Color("ffe9a8"))
		# the beats of the round, right to left as the words are read: gold struck, grey missed, the next one ringed
		var n := a.beats.size()
		var gap := minf(20.0, 640.0 / maxf(1.0, n)) * k
		var nb := a.next_beat()
		for i in n:
			var b: Dictionary = a.beats[i]
			var p := Vector2(v.x * 0.5 + ((n - 1) * 0.5 - i) * gap, 82 * k)
			var col := Color("9ad3e6") if b.inst == "bell" else Color("e8b94a")
			if b.gone and not b.hit:
				col = Color("55505e")
			draw_circle(p, (7.0 if b.hit else 5.0) * k, col if b.hit or not b.gone else col)
			if b.hit:
				draw_circle(p, 3.0 * k, Color("fff0c4"))
			if not nb.is_empty() and int(nb.n) == int(b.n):
				draw_arc(p, 11.0 * k, 0, TAU, 16, Color("ffd27a"), 2.5)
		# hearts of the grandfather
		var h: Dictionary = a.hero()
		for i in ceili(int(h.max) / 2.0):
			var halves := clampi(int(h.hp) - i * 2, 0, 2)
			var p := Vector2(130.0 + i * 34.0, 46.0) * k
			draw_circle(p, 12 * k, Color("40202a"))
			if halves > 0:
				draw_circle(p, (11.0 if halves == 2 else 7.0) * k, Color("e0485a"))
		draw_circle(Vector2(59, 57) * k, 33 * k, Color("101c36"))
		draw_circle(Vector2(59, 57) * k, 27 * k, Color("7a5230"))
		var cfg: Dictionary = Party.load_cfg().helpers
		for pair in [["helper", String(a.d.helper), a.barricade_used], ["helper2", String(a.d.helper2), a.slow_k > 1.0]]:
			var r := a.button_rect(String(pair[0]))
			draw_circle(r.get_center(), r.size.x * 0.5, Color("101c36"))
			draw_circle(r.get_center(), r.size.x * 0.5 - 6 * k, Color("444444") if pair[2] else Color(String(cfg[pair[1]].color)))
			_t(r.get_center() + Vector2(0, 7 * k), Strings.t("helper_%s_short" % pair[1]), int(20 * k))
			_t(r.get_center() + Vector2(100 * k, 7 * k), Strings.t("ritual_tag_" + String(pair[1])), int(18 * k), Color("e6dcc4"))
		var two := String(a.cfg_now().get("inst", "s")).contains("b")
		_button("attack", Strings.t("ritual_btn_stone"), true, Color("8a6a2f"))
		if two:
			_button("special", Strings.t("ritual_btn_bell"), true, Color("2f6a7d"))
		var pilo_now := String(a.d.companion) == "pilo_elder"
		_button("companion", Strings.t("ritual_btn_pilo" if pilo_now else "ritual_btn_wall"),
				not a.pilo_on if pilo_now else (a.wall_left == 0 and a.wall_cool <= 0.0), Color("7a5a9a") if pilo_now else Color("4f7a3a"))
		_button("swap", "✦", true, Color("5f8f3a"))
		var stick := Vector2(150 * k, v.y - 140 * k)
		draw_circle(stick, 72 * k, Color(0.06, 0.11, 0.22, 0.5))
		draw_circle(stick + a.move.limit_length(1.0) * 40.0 * k, 32 * k, Color(0.9, 0.85, 0.7, 0.75))
		if a.miss_flash > 0.0:                                   # (H6: a purple rim, never a white flash)
			draw_rect(Rect2(Vector2.ZERO, v), Color(0.36, 0.25, 0.48, a.miss_flash), false, 26.0 * k)
		if a._say_t > 0.0 and a._said != "":
			var w := GameFont.font("title").get_string_size(a._said, HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * k)).x + 40 * k
			draw_rect(Rect2((v.x - w) * 0.5, 108 * k, w, 42 * k), Color(0.03, 0.07, 0.1, 0.72))
			_t(Vector2(v.x * 0.5, 137 * k), a._said, int(26 * k), Color("ffe9a8"))
