class_name Loading
extends CanvasLayer
## TASK_33 row 1: the loading screen. Before every level (each old/new part, and after a retry) the game scene and the level's art are loaded on
## worker threads (ResourceLoader.load_threaded_request / load_threaded_get_status): the bar shows the REAL progress (the share of the requests done),
## never a made-up one. It stays at least MIN_SHOW seconds so it never flashes. Flow: story (first time) -> loading -> level card -> 3-2-1 -> play.
##   Flow.level / Flow.intro are already set by Flow.play.

const SIZE := Vector2(1680, 944)
const MIN_SHOW := 0.8
const BAR := Rect2(500, 760, 680, 62)
## the environment whose painting is behind each level's loading screen
const BG := {"ch01_l1_a": "l1_dawn", "ch01_l1_b": "l1_dusk"}

var _paths: Array = []
var _prog: Array = []             ## the last progress (0..1) of each request
var _shown := 0.0                 ## the bar as drawn (it only follows the real progress, never runs ahead)
var _real := 0.0                  ## the real progress 0..1
var _t := 0.0
var _done := false
var done_at := 0.0               ## seconds on screen when it was ready
var _fill: TextureRect
var _clip: Control
var _halo: Sprite2D
var _orb: Sprite2D
var _pct: Label
var _gears: Array = []
var _scene: PackedScene
var _lv: Node = null                ## Q83: the level being built under this screen (its build is the last share of the bar)
const RES_SHARE := 0.6              ## the share of the bar for loading the files; the rest is the level's build


func _ready() -> void:
	layer = 128                 # (over everything of the level built beneath it, Q83)
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	var s := UI.stage(self, SIZE)
	var id := Flow.level
	var is_old := id.ends_with("_a")
	# TASK_34 row 6: the level's OWN painted world (its first environment's far and middle layers), softly darkened - not a flat room
	_world(s, BG.get(id, "l1_dawn"))
	V4.banner(s, Strings.t("lvname_" + id), Vector2(840, 92), 108.0, 50, 640.0)
	var sub := UI.text(s, Strings.t("lvsub_" + id), Rect2(440, 168, 800, 52), 32, Color("fff0b8"), 8)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# the level's hero, big and alive on the left (the live puppet: breath, glances, blinks)
	var holder := Node2D.new()
	holder.position = Vector2(330, 845)
	s.add_child(holder)
	var rig: Node2D = GrandfatherRig.new() if is_old else ArsamRig.new()
	if is_old and not id.begins_with("ch01_l1"):              # (step 129: his look from level 2 on)
		(rig as GrandfatherRig).build("grandfather_v6")
	rig.call("set_base_scale", 0.62)
	rig.set("on_floor", true)
	holder.add_child(rig)
	for p in ["wing_c", "wing_l", "wing_r"]:
		var bones = rig.get("bones")
		if bones is Dictionary and bones.has(p):
			(bones[p] as Node2D).visible = false
	# the brass bar, bottom centre: the frame as a 3-slice (its two gears never stretch), the fill revealed to the real progress,
	# a turning gear on each end, the percentage inside, a ball of light on its front
	var ft := V4.tex("f_bar")
	var fk := (BAR.size.y + 56.0) / float(ft.get_height())
	var frame := NinePatchRect.new()
	frame.texture = ft
	frame.patch_margin_left = 92
	frame.patch_margin_right = 92
	frame.position = BAR.position - Vector2(46.0, 28.0)
	frame.size = Vector2((BAR.size.x + 92.0) / fk, ft.get_height())
	frame.scale = Vector2(fk, fk)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(frame)
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.position = BAR.position
	_clip.size = Vector2(0.0, BAR.size.y)
	s.add_child(_clip)
	var fill := NinePatchRect.new()                     # only the golden tube of the fill picture (its leafy ends left out)
	fill.texture = V4.tex("f_bar_fill")
	fill.region_rect = Rect2(28, 14, 259, 58)
	fill.patch_margin_left = 24
	fill.patch_margin_right = 24
	fill.size = BAR.size
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(fill)
	for side in [-1.0, 1.0]:
		var g := V4.pic(s, "i_gear", Vector2(840.0 + side * (BAR.size.x * 0.5 + 18.0), BAR.get_center().y), 74.0)
		g.modulate = Color(1, 0.96, 0.85)
		_gears.append([g, side])
	# TASK_38 row 2 (owner, Dec 10): no character picture on the loading screen: a ball of light with a spark rides the front of the fill
	_halo = Sprite2D.new()
	_halo.texture = BowShot._soft_dot()
	_halo.material = BowShot._add()
	_halo.modulate = Color(1.0, 0.72, 0.28, 0.9)
	_halo.scale = Vector2(1.25, 1.25)
	s.add_child(_halo)
	_orb = Sprite2D.new()
	_orb.texture = V4.tex("hud_spark_gain")
	_orb.scale = Vector2(0.34, 0.34)
	s.add_child(_orb)
	_pct = UI.text(s, UI.fa(0) + "٪", Rect2(BAR.position.x + BAR.size.x * 0.5 - 120.0, BAR.position.y + 2.0, 240, BAR.size.y - 4.0), 38, Color("fff8e0"), 9)
	_pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pct.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# the tip on a small clean ribbon under the bar
	var tip_key := "loading_tip_%d" % (1 + int(Time.get_ticks_msec() / 997) % 6)
	V4.banner(s, Strings.t(tip_key), Vector2(840, 884), 78.0, 34, 0.0, SIZE.x * 0.8)   # (TASK_35: never wider than 80%, a long tip shrinks)
	# the real requests: the game scene and the pieces of art of the level's family
	_paths.append(Flow.GAME)
	if id.begins_with("ch01_l1_"):
		var dir := DirAccess.open("res://art/l1/n")
		if dir != null:
			for f in dir.get_files():
				var name := f.trim_suffix(".import")
				if name.ends_with(".png") and not _paths.has("res://art/l1/n/" + name):
					_paths.append("res://art/l1/n/" + name)
	# Q83: the shared prop art Props.preload_all() reads when the level is made (else ~1 s of loading in one frame under this screen)
	for dir in ["props/items", "props/setpieces", "props/envA_new", "props/envA_old", "props/envB", "props/envC", "props/waterfall", "kit", "art_pass/named"]:
		var dd := DirAccess.open("res://art/" + dir)
		if dd == null:
			continue
		for f in dd.get_files():
			var name := f.trim_suffix(".import")
			if name.ends_with(".png") and not _paths.has("res://art/%s/%s" % [dir, name]):
				_paths.append("res://art/%s/%s" % [dir, name])
	for p in _paths:
		_prog.append(0.0)
		ResourceLoader.load_threaded_request(p)


## the level's far (L0) and middle (L3) world layers, each covering the screen, darkened a little so the words read
func _world(s: Control, env: String) -> void:
	# Q100 (V5-5b): the owner's own loading painting (a painted sky, no fox; a calm green lower third for the bar) for every level
	var own := "res://art/ui/v4/loading_bg_v5.png"
	var layers: Array = [["L0", 1.0], ["L3", 1.0]]
	if ResourceLoader.exists(own):
		layers = [["OWN", 1.0]]
	for l in layers:
		var path := own if l[0] == "OWN" else "res://art/world/%s_%s.png" % [env, l[0]]
		if not ResourceLoader.exists(path):
			continue
		# TASK_35 row 2: the painting covers the WHOLE screen (anchored, any aspect ratio), the layout above it stays inside the stage
		var p := TextureRect.new()
		p.texture = load(path)
		p.set_anchors_preset(Control.PRESET_FULL_RECT)
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.modulate = Color(0.78, 0.78, 0.86) if l[0] != "OWN" else Color(0.92, 0.92, 0.95)
		if l[0] == "L3":                                # (rule 18: the layer's pale mist halo is cut away, only the solid trees and rocks stay)
			p.material = V4.shader("shader_type canvas_item;
void fragment() { vec4 c = texture(TEXTURE, UV); c.a = smoothstep(0.6, 0.92, c.a); COLOR = c; }")
		s.get_parent().add_child(p)
		s.get_parent().move_child(p, 1 + (1 if l[0] == "L3" else 0))
	var shade := ColorRect.new()                        # a soft dark band under the bar and the tip
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)      # (the whole width of any screen, the bottom 26%)
	shade.anchor_top = 0.74
	shade.color = Color(0.05, 0.04, 0.1, 0.0)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.material = V4.shader("shader_type canvas_item;\nvoid fragment() { COLOR = vec4(0.05, 0.04, 0.1, 0.55 * smoothstep(0.0, 0.6, UV.y)); }")
	s.get_parent().add_child(shade)
	s.get_parent().move_child(shade, 1 + layers.size())


func progress() -> float:
	return _real


func _process(delta: float) -> void:
	_t += delta
	if not _done:
		var sum := 0.0
		var all_done := true
		for i in _paths.size():
			var pr := []
			var st := ResourceLoader.load_threaded_get_status(_paths[i], pr)
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				_prog[i] = 1.0
			elif st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				_prog[i] = float(pr[0]) if pr.size() > 0 else 0.0
				all_done = false
			elif st == ResourceLoader.THREAD_LOAD_FAILED:
				_prog[i] = 1.0                           # a missing piece never blocks the level; the level reports it itself
			else:
				all_done = false
			sum += float(_prog[i])
		var res := clampf(sum / maxf(1.0, float(_paths.size())), 0.0, 1.0)
		if all_done:
			res = 1.0
			if _lv == null:
				_start_build()
		_real = res * RES_SHARE
		if _lv != null:
			_real = RES_SHARE + (1.0 - RES_SHARE) * clampf(float(_lv.get("build_progress")), 0.0, 1.0)
	# the drawn bar follows the real progress; it also never fills faster than MIN_SHOW allows (so 100% is never shown before the minimum)
	var cap := clampf(_t / MIN_SHOW, 0.0, 1.0)
	_shown = move_toward(_shown, minf(_real, cap), delta * 2.5)
	_clip.size.x = BAR.size.x * _shown
	var oc := Vector2(BAR.position.x + BAR.size.x * _shown, BAR.get_center().y)
	_halo.position = oc
	_halo.scale = Vector2.ONE * (1.25 + 0.12 * sin(_t * 6.0))
	_orb.position = oc
	_orb.rotation = _t * 0.9
	_orb.scale = Vector2.ONE * (0.34 + 0.04 * sin(_t * 7.0))
	for g in _gears:
		(g[0] as Control).rotation = _t * 1.6 * float(g[1])
	_pct.text = UI.fa(int(round(_shown * 100.0))) + "٪"
	if not _done and _real >= 1.0 and _shown >= 0.999 and _t >= MIN_SHOW:
		_done = true
		done_at = _t
		_pct.text = Strings.t("loading_ready")
		_finish.call_deferred()


## all files are in: the level is made now, under this screen, held still (no physics, no timers of its own) while it builds
func _start_build() -> void:
	var packed := ResourceLoader.load_threaded_get(Flow.GAME) as PackedScene
	if packed == null:
		packed = load(Flow.GAME) as PackedScene
	_lv = packed.instantiate()
	_lv.set("staged", true)
	_lv.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().root.add_child(_lv)


func _finish() -> void:
	_lv.set("staged", false)
	_lv.process_mode = Node.PROCESS_MODE_INHERIT
	get_tree().current_scene = _lv
	get_tree().set_meta("loading_done_at", done_at)      # (read by tests/loading_check.gd after this screen is gone)
	queue_free()
