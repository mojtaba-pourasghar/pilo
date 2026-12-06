class_name Antlerion
extends Node2D
## EN08 Antlerion, the chapter's keeper (TASK_26; docs/CHAPTER_01_ROUTE_DESIGN.md section 8). He is NEVER killed: he is freed (rule 3).
## One painted picture with procedural life (InterimSprite, placeholder_anim: true; the art sheet has no parts yet - comms/ART_REQUESTS).
##   mode "ally"  (CH01_LV08_A, the old part): a gentle host, no attack; he stands in his nest hall; the song stone is carried to his altar.
##   mode "boss"  (CH01_LV08_B): three phases of three attacks each, then he calms and the SONG STONE can be woken (one activation per phase);
##        F1 Antlerslam  (head down, the floor cracks 0.9 s under the hero's place, then the slam: harms whoever still stands on the floor there)
##        F2 roar wave   (a ring of sound runs along the floor both ways at 400 px/s; jump it or stand behind a stone column: a column stops it)
##        F3 summoned roots (cracks at the hero's place and 220 px to each side for 0.9 s, then roots rise 0.4 s: harm to those standing low on
##                           a crack; the platforms (170 px up) are out of reach of all three attacks)
##   Every hit is Level.hurt (1 heart, 1.5 s safety). After the third activation he is freed with light: calm, the heart appears, the gate opens.
## Data (level json "boss"): {x, floor, stone: x, tele: seconds (0.9; in the new part WITH the old part's deed `song_stone` the file says 1.3: the lullaby slows him), arena: [x0, x1]}
## Tests: the state history; `attacks_done`, `act` (activations), `phase`, `state`.

signal freed_signal

const WAVE_SPEED := 400.0
const WAVE_R := 100.0                 ## half width of the ring (px)
const WAVE_H := 120.0                 ## how high it reaches above the floor (jump over it)
const ROOT_H := 170.0
const ATTACKS_PER_PHASE := 3
const SLAM_HALF := 100.0

var d: Dictionary
var level: Node
var mode := "boss"
var hero: HeroBody
var state := "calm"
var state_t := 0.0
var phase := 1
var act := 0
var attacks_done := 0
var history: Array = []
var floor_y := 980.0
var tele_time := 0.9
var facing := -1.0
var interim: InterimSprite
var _wrap: Node2D
var _t := 0.0
var _marks: Array = []                ## [x, kind] crack marks during a telegraph
var _waves: Array = []                ## [x, dir]
var _roots_t := -1.0
var _roots_x: Array = []
var _hit_done := false
var _motes: Array = []


func _ready() -> void:
	add_to_group("keeper")
	mode = String(d.get("mode", "boss"))
	add_to_group("enemy_boss")
	z_index = 3
	floor_y = float(d.get("floor", position.y))
	tele_time = float(d.get("tele", 0.9))
	hero = level.get("hero")
	interim = InterimSprite.new()
	interim.tex = Props.ap("antlerion")
	interim.h = float(d.get("h", 360.0))
	_wrap = Node2D.new()
	_wrap.scale.x = facing
	_wrap.add_child(interim)
	add_child(_wrap)
	if mode == "boss":
		level.set("boss_pending", true)             # the gate stays shut until he is freed; the fight keeps its progress when the hero falls back
	else:
		phase = 2                                   # the ally's practice wave uses the wave look
		facing = float(d.get("dir", 1.0))
		_wrap.scale.x = facing
	goto("calm")


func goto(s: String) -> void:
	state = s
	state_t = 0.0
	history.append([s, _t])
	match s:
		"tele":
			_make_marks()
		"strike":
			_hit_done = false
			if phase == 1:
				level.cam.call("shake", 9.0)
			elif phase == 2:
				_waves = [[position.x - 60.0, -1.0], [position.x + 60.0, 1.0]]
			else:
				_roots_t = 0.0
		"open":
			for st in get_tree().get_nodes_in_group("song_stone"):
				st.call("ready_glow", true)
			level.call("_banner", Strings.t("ch01.lv08.b.5"), "ch01.lv08.b.5")


func _make_marks() -> void:
	_marks.clear()
	var hx := hero.global_position.x if hero != null else position.x - 400.0
	if phase == 1:
		_marks = [[hx, "slam"]]
	elif phase == 3:
		_marks = [[hx, "root"], [hx - 220.0, "root"], [hx + 220.0, "root"]]
		_roots_x = [hx, hx - 220.0, hx + 220.0]


## Called by the song stone when the hero touches it while it glows.
func activate() -> void:
	if state != "open":
		return
	act += 1
	level.call("_banner", Strings.t("c1_l8b_act%d" % act))
	if act >= 3:
		free_it()
	else:
		phase += 1
		attacks_done = 0
		goto("rest")


func free_it() -> void:
	goto("freed")
	for i in 24:
		_motes.append({"p": Vector2(randf_range(-0.6, 0.6) * 200.0, -randf_range(0.05, 1.0) * 340.0), "v": Vector2(randf_range(-30.0, 30.0), -randf_range(50.0, 130.0)), "t": randf() * 0.5})
	level.set("boss_pending", false)
	if level.gate_node != null and level.has_key:
		level.gate_node.set("locked", false)
	level.set("boss_freed", true)
	level.call("_banner", Strings.t("ch01.lv08.b.6"), "ch01.lv08.b.6")
	Snd.voice("ch01.lv08.b.c2")
	level.call("add_pickup_at", "heart", position + Vector2(-260.0, -120.0))
	freed_signal.emit()


func _process(delta: float) -> void:
	_t += delta
	state_t += delta
	if hero == null:
		hero = level.get("hero")
	if hero != null and state != "strike" and mode == "boss":
		facing = -1.0 if hero.global_position.x < position.x else 1.0
		_wrap.scale.x = lerpf(_wrap.scale.x, facing, 0.2)
	_drive_look()
	if mode == "boss":
		_think(delta)
	else:
		_think_ally()
	_waves_step(delta)
	_roots_step(delta)
	for m in _motes:
		m.t += delta
		m.p += m.v * delta
	queue_redraw()


func _drive_look() -> void:
	match state:
		"tele":
			_wrap.rotation = -0.05 * facing
			interim.position.x = sin(_t * 60.0) * 3.0
			interim.state = "idle"
		"strike":
			interim.state = "attack"
			_wrap.rotation = 0.06 * facing
		"freed":
			interim.state = "idle"
			_wrap.rotation = 0.0
			interim.position.x = 0.0
		_:
			interim.state = "idle"
			_wrap.rotation = lerpf(_wrap.rotation, 0.0, 0.2)
			interim.position.x = 0.0


func _think(delta: float) -> void:
	match state:
		"calm":
			# the fight starts when the hero walks into the arena
			var a: Array = d.get("arena", [position.x - 1500.0, position.x + 1500.0])
			if hero != null and hero.global_position.x > float(a[0]) + 250.0 and state_t > 1.5:
				goto("rest")
				level.call("_banner", Strings.t("ch01.lv08.b.4"), "ch01.lv08.b.4")
				Snd.voice("ch01.lv08.b.c1")
		"rest":
			if state_t >= (1.8 if attacks_done == 0 else 1.3):
				goto("tele")
		"tele":
			if state_t >= tele_time:
				goto("strike")
		"strike":
			_strike_check()
			if state_t >= (0.35 if phase != 2 else 0.5):
				attacks_done += 1
				_marks.clear()
				if attacks_done >= ATTACKS_PER_PHASE:
					goto("open")
				else:
					goto("rest")
		"open":
			pass
		"freed":
			pass


## The gentle host of the old part: now and then he rings a practice wave toward the way ahead (jump it or wait behind a column).
func _think_ally() -> void:
	var every := float(d.get("every", 5.5))
	match state:
		"calm":
			if state_t > every and hero != null and absf(hero.global_position.x - position.x - 500.0) < 1700.0:
				goto("tele")
		"tele":
			if state_t >= 0.9:
				practice_wave()
				goto("strike")
		"strike":
			if state_t >= 0.5:
				goto("calm")


## F1 / F3 damage windows (F2 is the moving waves).
func _strike_check() -> void:
	if _hit_done or hero == null:
		return
	var low: bool = hero.global_position.y > floor_y - 60.0           # standing on the floor (a hop of less than 60 px counts as low too)
	if phase == 1 and state_t > 0.05:
		var m: Array = _marks[0] if not _marks.is_empty() else [position.x, "slam"]
		if low and absf(hero.global_position.x - float(m[0])) < SLAM_HALF:
			_hit_done = true
			level.call("hurt", float(m[0]), "antlerion")
	elif phase == 3 and _roots_t > 0.1:
		for rx in _roots_x:
			if hero.global_position.y > floor_y - ROOT_H + 10.0 and absf(hero.global_position.x - float(rx)) < 55.0:
				_hit_done = true
				level.call("hurt", float(rx), "antlerion")
				break


func _waves_step(delta: float) -> void:
	if hero == null:
		return
	for w in _waves.duplicate():
		w[0] += float(w[1]) * WAVE_SPEED * delta
		# a stone column stops it
		var blocked := false
		for cx in d.get("columns", []):
			if absf(w[0] - float(cx)) < 40.0:
				blocked = true
		var a: Array = d.get("arena", [position.x - 1500.0, position.x + 1500.0])
		if blocked or w[0] < float(a[0]) - 200.0 or w[0] > float(a[1]) + 200.0:
			_waves.erase(w)
			continue
		if hero.global_position.y > floor_y - WAVE_H and absf(hero.global_position.x - w[0]) < WAVE_R * 0.5 + 24.0 and not w.has(2):
			w.append(true)
			level.call("hurt", float(w[0]), "antlerion")


func _roots_step(delta: float) -> void:
	if _roots_t >= 0.0:
		_roots_t += delta
		if _roots_t > 1.2:
			_roots_t = -1.0


## practice wave of the ally (the old part): a single ring toward the right
func practice_wave() -> void:
	var dr := float(d.get("dir", 1.0))
	_waves.append([position.x + 80.0 * dr, dr])


func hit_center() -> Vector2:
	return global_position + Vector2(0, -180.0)


func _draw() -> void:
	var fl := floor_y - global_position.y
	# the crack marks (telegraph): pulsing lines on the floor
	var k := clampf(state_t / maxf(tele_time, 0.01), 0.0, 1.0) if state == "tele" else 0.0
	for m in _marks:
		var x: float = float(m[0]) - global_position.x
		var col := Color(1.0, 0.55, 0.3, 0.35 + 0.5 * k)
		draw_line(Vector2(x - 90.0, fl + 4.0), Vector2(x + 90.0, fl + 4.0), col, 6.0)
		for i in 5:
			var cx := x - 80.0 + i * 40.0
			draw_line(Vector2(cx, fl + 4.0), Vector2(cx + (14.0 if i % 2 == 0 else -14.0), fl + 4.0 + 16.0 * k), col, 3.0)
	if state == "tele" and phase == 2:
		draw_circle(Vector2(0, -170), 70.0 + 40.0 * k, Color(1.0, 0.85, 0.5, 0.15 + 0.3 * k))       # the chest ring that warns of the wave
		draw_arc(Vector2(0, -170), 60.0 + 70.0 * k, 0.0, TAU, 40, Color(1.0, 0.92, 0.6, 0.8 * k), 5.0)
	if state == "strike" and phase == 1:
		var x1: float = (float(_marks[0][0]) if not _marks.is_empty() else 0.0) - global_position.x
		draw_circle(Vector2(x1, fl - 10.0), 70.0, Color(1.0, 0.85, 0.5, 0.25))
	# waves: the painted light ring (fox_fx/ring_swirl) running along the floor
	var ring: Texture2D = Props.tex("ch01_items/fox_fx/ring_swirl")
	for w in _waves:
		var x: float = float(w[0]) - global_position.x
		if ring != null:
			draw_texture_rect(ring, Rect2(x - WAVE_R, fl - WAVE_H, WAVE_R * 2.0, WAVE_H + 10.0), false, Color(1.0, 0.9, 0.55, 0.9))
		else:
			draw_arc(Vector2(x, fl), WAVE_R, PI, TAU, 24, Color(1.0, 0.9, 0.55), 6.0)
	# roots rising (phase 3)
	if _roots_t >= 0.0 and phase == 3:
		var vine: Texture2D = Props.tex("ch01_items/giant_tree/vine_thick")
		var rise := clampf(_roots_t / 0.4, 0.0, 1.0)
		for rx in _roots_x:
			var x: float = float(rx) - global_position.x
			var h := ROOT_H * rise * (1.0 if _roots_t < 0.9 else clampf((1.2 - _roots_t) / 0.3, 0.0, 1.0))
			if vine != null and h > 4.0:
				draw_texture_rect(vine, Rect2(x - 50.0, fl - h + 8.0, 100.0, h), false)
	# the light of the freed keeper
	if state == "freed":
		draw_circle(Vector2(0, -180), 200.0 + 20.0 * sin(_t * 2.0), Color(1.0, 0.9, 0.5, 0.12))
		for m in _motes:
			var a := clampf(1.0 - float(m.t) / 3.0, 0.0, 1.0)
			if m.t < 3.0:
				draw_circle(m.p, 6.0, Color(1.0, 0.95, 0.6, a))
