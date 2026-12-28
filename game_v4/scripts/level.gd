extends Node2D
## v4 sample level (docs/45 section 5): the first two "chunks" of the old meadow plus a glide gap and a hidden cage,
## to try the movement and the finger controls. The ground, layers and props are placeholders drawn by code until the
## painted kit arrives (art/kits, art/bg); then the same layout is dressed with the painted pieces.

var BOTTOM := 1600.0
const ERA_ART := "forest_old"          ## which painted layers (art/layers/<ERA_ART>_*.png)

## The way of the sample level (old meadow): an organic route, no floating blocks.
##  A  rolling meadow, a smoke creature, a bounce mushroom up into the big tree
##  B  wall-run up the trunk, along curved branches through the crown (a cage at the far end)
##  C  vines over the ravine: grab, swing, let go
##  D  a steep bank: slide down along a ribbon of dew, onto sinking lily leaves over the pond
##  E  a petal wind stream up the cliff (glide in it); a hidden cage behind the leaves at the top
##  F  the last run, two creatures, the gate
## Ground runs (smooth curves; each a solid piece): the gaps are the ravine and the pond.
var GROUND: Array = [
	[[-400, 900], [250, 900], [330, 880], [360, 800], [640, 790], [760, 820], [980, 830], [1010, 900], [1350, 900], [1420, 860], [1700, 900], [2300, 900], [2650, 880]],
	[[3750, 760], [3950, 700], [4100, 700], [4350, 820], [4650, 1000], [4900, 1140], [5050, 1180]],
	[[5750, 1180], [5900, 1180], [6050, 1180]],
	[[6050, 560], [6400, 540], [6800, 580], [7200, 560], [7800, 560]],
]
var TRUNKS: Array = [[1850, 300, 900, 130]]                                   ## x, top, bottom, width
var BRANCHES: Array = [
	[[1915, 640], [2100, 620], [2280, 640]],
	[[1785, 470], [1600, 450], [1480, 470]],
	[[1915, 360], [2150, 330], [2400, 350], [2620, 330]],
]
var VINES: Array = [[2900, 240, 290, 0.5], [3250, 220, 300, -0.4], [3600, 250, 280, 0.3]]    ## x, y, length, start angle
var MUSHROOMS: Array = [[1550, 900]]
var PONDS: Array = [[5050, 1190, 700]]
var LEAVES: Array = [[5180, 1180], [5390, 1175], [5600, 1180]]
var WINDS: Array = [[5960, 1180, 170, 760]]                                    ## x, bottom, width, height
var BUSHES: Array = [[6420, 520]]
## Dew ribbons: smooth paths the drops follow (they show the way, like a trail): [points], spacing
var DEW_PATHS: Array = [
	[[[300, 820], [600, 770], [900, 820], [1200, 810]], 60],
	[[[1480, 820], [1520, 600], [1580, 420]], 60],
	[[[1960, 290], [2200, 260], [2450, 280], [2620, 270]], 70],
	[[[2700, 600], [2900, 680], [3080, 600], [3250, 690], [3420, 600], [3600, 680], [3760, 620]], 70],
	[[[4150, 640], [4400, 760], [4650, 930], [4900, 1080]], 60],
	[[[5180, 1100], [5290, 1040], [5390, 1100], [5500, 1040], [5600, 1100]], 55],
	[[[5960, 1050], [5960, 850], [5960, 650], [6060, 480]], 70],
	[[[6600, 480], [6900, 430], [7200, 480], [7400, 470]], 70],
]
## Enemies (TASK_07): kind, x, y (the ground), patrol range. Level 1 has no lives: they only push the hero back.
var ENEMIES: Array = [["murkling", 1200, 900, 240], ["murkling_big", 2150, 900, 150], ["murkmoth", 5450, 930, 260],
		["murkling", 6700, 560, 200], ["spinroot", 7150, 560, 240]]
var CAGES: Array = [[2600, 330], [6420, 545], [5600, 1170]]
var CHECKPOINTS: Array = [[120, 880], [1700, 880], [3850, 700], [5000, 1160], [6150, 540]]
var EXIT: Vector2 = Vector2(7600, 560)
## The story on the path (docs/47 section 2): a short goal banner when the hero enters each chunk.
var SECTIONS: Array = [[0, "v4_s1"], [1700, "v4_s2"], [2750, "v4_s3"], [3900, "v4_s4"], [5750, "v4_s5"], [6600, "v4_s6"]]
var GOLD_DEW: Array = [[3250, 440]]                       ## big golden dew: 8 s of double dew
var TREASURES: Array = [[6480, 470, 8], [2400, 200, 6]]   ## hidden dew caches: x, y, drops (the companion guides there)
var BURIED: Array = [[1250, 900], [4200, 700]]            ## sparkles in the ground: strike to dig out drops
var EGG: Vector2 = Vector2(6520, 548)                       ## the time egg, hidden behind the leaves
var STARS: Array = [50, 100, 150]                         ## dew for 1, 2, 3 stars

var hero: HeroBody
var rig: HeroView
var control: TouchControl
var cam: Camera2D
var hud_dew: Label
var hud_cages: Label
var dew := 0
var freed_cages := 0
var coins_got := 0                   ## coins and hearts picked up in this play (TASK_17-ت)
var hearts_got := 0
var clockets := 0
var dew_total := 0                   ## the dew the level holds (for the star rule)
var dew_hidden := 0                  ## Q151: dew from hidden stores (Rootstomp): a bonus, never counted for the stars
var _trail: Line2D
var _dust: CPUParticles2D
var _finished := false
var _checkpoint := 0
var golden_t := 0.0
var combo := 0
var _combo_t := 0.0
var _section := -1
var egg_found := false
var companion: Companion
var _combo_label: Label
var _fg: Node2D
## Level data (TASK_08): data/levels/<id>.json overrides the sample layout above. LEVEL=<id> (env) picks another; "sample"
## keeps the built-in sample level. Default: the real level 1, new part (CH01_LV01_B).
const DEFAULT_LEVEL := "ch01_l1_b"
## Lives (CLAUDE.md rule 6): levels after the first cost lives. The economy layer is not in this repository, so this only
## HOLDS the number (a tunable constant); nothing is taken and nothing is sold here. Continuing after the last life
## (a purchase or a rewarded ad) is next, in the economy layer.
const LIVES := 3
var level_id := "sample"
var data: Dictionary = {}
var PROPS: Array = []
var KEY_SPOTS: Array = []
var key_spot := -1
var has_key := false
var key_node: Node2D
var gate_node: Node2D
var world: WorldLayers
## Environments along the level (TASK_08): [x from, env]; a level's data may override it.
var ZONES: Array = [[-100000, "envA_new"], [3700, "envC"]]
var _bar: Control
var hud_dist: Label
var hud: HudV4
var hint_bar: HintBar
var hints: L1Hints                       ## TASK_35 row 5: level 1's three layers of help
var _story_done := {}
var boss_pending := false            ## TASK_26: a keeper (Antlerion) still has to be freed before the gate opens
var boss_freed := false
var deed_flags := {}                 ## the deeds done in this play (for tests and the result)
var v6: V6State                      ## TASK_44/45: flags, carried things, party of a V6 level (null in level 1)
var _return_offered := false
var l1 := {}                         ## TASK_24: the shared state of level 1's objects (scripts/l1): egg, carry, nest, berries, house ...
var _rescuing := false
var pilo: L1B.Pilo                   ## the baby fox that follows in the new part of level 1
var _goal_chip: PanelContainer
var _goal_count: Label
var _light_chip: PanelContainer
var _key_count: Label
var _light_count: Label
var _berry_icon: TextureRect
var _berry_count: Label
var _pouch_glow: Sprite2D
var _goal_key := ""
var _goal_icon: TextureRect
## the steps of level 1's goal, for the little count on the marker
const PIT_X := 6400.0                ## TASK_40 row 4: the pit of the pond with the octopus's lair in B
const BLADE_HILL_X := 1800.0          ## TASK_40 row 3: the hill of the hollow log in B
const GOAL_STEPS := {"a": ["a_goal_pearl", "a_goal_lamps", "a_goal_approach", "a_goal_escape", "a_goal_nest", "a_goal_done"],
	"b": ["b_goal_light", "b_goal_blade", "b_goal_food", "b_goal_key1", "b_goal_key2", "b_goal_house", "b_goal_night", "b_goal_keeper", "b_goal_cage", "b_goal_gate"]}
var _goal_label: Label
var _safe: Array = []                ## recent safe standing places (the rescue bubble's targets after a fall)
var _safe_t := 0.0
var _carry_icon: Sprite2D


func deed_done(key: String) -> void:
	deed_flags[key] = true


func _load_level() -> void:
	var id := Flow.level if Flow.level != "" else OS.get_environment("LEVEL")
	if id == "":
		id = DEFAULT_LEVEL
	if id == "sample":
		return
	var file := id
	# the new part of level 1 shows the root bridge only if the old part's deed was done (Deeds, TASK_10)
	# (level 1's new part has a single file: the nest deed only makes the house start one piece ahead - scripts/l1/l1_b.gd)
	# level 2: the memory bridge stands whole only if the old part's wedges are in (deed bridge_wedges)
	if id == "ch01_l2_b" and not Deeds.has("bridge_wedges"):
		file = "ch01_l2_b_nodeed"
	# level 3 (TASK_46, V7): the cave pond of B is shallow and its arena drier only if A's new channel was knocked open (deed new_channel)
	if id == "ch01_l3_b" and not Deeds.has("new_channel"):
		file = "ch01_l3_b_nodeed"
	# level 4 (TASK_47, V7): the roots and the knots of B beat 20 % slower only if the old part sang all three rhythms on the fifth trunk (deed root_song)
	if id == "ch01_l4_b" and not Deeds.has("root_song"):
		file = "ch01_l4_b_nodeed"
	# level 6 (TASK_49, V7): B's springs throw 20 % higher only if elder Verdlin watered the mushrooms in A (deed mushroom_water)
	if id == "ch01_l6_b" and not Deeds.has("mushroom_water"):
		file = "ch01_l6_b_nodeed"
	# level 5 (TASK_48, V7): the trunk has more bark handholds only if the old part fenced the sapling with roots (deed root_fence)
	if id == "ch01_l5_b" and not Deeds.has("root_fence"):
		file = "ch01_l5_b_nodeed"
	# level 7: the notes stay carved on the trunks only if the old part's lullaby was played (deed lullaby_notes)
	if id == "ch01_l7_b" and not Deeds.has("memory_bell"):
		file = "ch01_l7_b_nodeed"
	# level 8: the keeper reads the actions of the lullaby slower (the telegraphs 1.3 s instead of 0.9 s) only if the song stone was carried (deed song_stone)
	if id == "ch01_l8_b" and not Deeds.has("song_stone"):
		file = "ch01_l8_b_nodeed"
	var f := FileAccess.open("res://data/levels/%s.json" % file, FileAccess.READ)
	if f == null:
		push_warning("level data missing: " + id)
		return
	data = JSON.parse_string(f.get_as_text())
	level_id = id
	BowShot.painted = not bool(data.get("l1", false))      # (step 131: the painted soft light, from level 2 on)
	var arr := {"ground": "GROUND", "trunks": "TRUNKS", "branches": "BRANCHES", "vines": "VINES", "mushrooms": "MUSHROOMS",
		"ponds": "PONDS", "leaves": "LEAVES", "winds": "WINDS", "bushes": "BUSHES", "dew_paths": "DEW_PATHS",
		"enemies": "ENEMIES", "cages": "CAGES", "checkpoints": "CHECKPOINTS", "sections": "SECTIONS", "gold_dew": "GOLD_DEW",
		"treasures": "TREASURES", "buried": "BURIED", "stars": "STARS", "zones": "ZONES", "props": "PROPS", "key_spots": "KEY_SPOTS"}
	for k in arr:
		set(arr[k], data.get(k, []) if k != "stars" else data.get(k, STARS))
	EXIT = Vector2(data.exit[0], data.exit[1])
	BOTTOM = float(data.get("bottom", 1600.0))
	EGG = Vector2.INF
	# the time key: one of its possible spots, chosen by the seed (KEY_SEED env for tests; else random each play)
	if not KEY_SPOTS.is_empty():
		var seed_s := Dev.env("KEY_SEED")
		var rng := RandomNumberGenerator.new()
		if seed_s != "":
			rng.seed = int(seed_s)
		else:
			rng.randomize()
		key_spot = rng.randi() % KEY_SPOTS.size()


## Q83: under the loading screen the level builds in time slices (a frame every ~25 ms of work) so the bar can show the build too;
## `staged` is set by Loading before add_child. Anywhere else (tests, a retry) _ready runs in one go, exactly as before.
var staged := false
var build_progress := 0.0
var _slice := 0
signal built


func _due(p: float) -> bool:
	if not staged:
		return false
	build_progress = maxf(build_progress, p)
	if Time.get_ticks_usec() - _slice < 25000:
		return false
	_slice = Time.get_ticks_usec()
	return true


func _ready() -> void:
	V6.kid = false
	_slice = Time.get_ticks_usec()
	_load_level()
	if _due(0.02): await get_tree().process_frame
	Props.preload_all()
	if _due(0.06): await get_tree().process_frame
	_build_background()
	if _due(0.1): await get_tree().process_frame
	for run in GROUND:
		if run is Dictionary:
			_no_climb = bool(run.get("no_climb", false))   # a thin ledge: no wall-run up its edge
			_ground(run.pts, float(run.get("depth", 0.0)), bool(run.get("float", false)))
			_no_climb = false
		else:
			_ground(run)
	if _due(0.15): await get_tree().process_frame
	_ground_looks()
	if _due(0.35): await get_tree().process_frame
	for lg in _ledges:
		if bool(data.get("cave_fill", true)):            # (L5-B, a tree in the open sky: no cavity painted under its boughs)
			_cave_fill(lg[0], float(lg[1]))
	for zi in range(1, ZONES.size()):
		var bx := float(ZONES[zi][0])
		var gyv := INF
		for run in _smooth_runs:
			for i in run.size() - 1:
				var a: Vector2 = run[i]
				var b: Vector2 = run[i + 1]
				if a.x <= bx and bx <= b.x:
					gyv = minf(gyv, a.y + (b.y - a.y) * (bx - a.x) / maxf(b.x - a.x, 0.001))
		var l1_mouth := has_system("painted_ground")
		var caves := ["envB", "l1_trunk", "l1_cage"] if l1_mouth else ["envB", "l1_trunk", "l1_cage", "l1_k2_hollow"]      # (Q177: the later parts use level 1's paintings)
		if l1_mouth and not (String(ZONES[zi][1]) in ["l1_trunk", "l1_cage"] or (String(ZONES[zi][1]) == "l1_dusk" and String(ZONES[zi - 1][1]) == "l1_cage")):
			continue                       # level 1: a gate only where a real cave / hollow trunk is entered or left (the other borders are soft painted blends)
		if gyv < INF:
			var mouth := ZoneMouth.new()
			mouth.bx = bx
			mouth.gy = gyv
			mouth.dark = String(ZONES[zi][1]) in caves
			var new_world := String(ZONES[0][1]).ends_with("new") or String(data.get("era", "")) == "new"
			var into_cave: bool = String(ZONES[zi][1]) in caves
			mouth.gate = ("roots" if into_cave else "rock") if new_world else ("tree" if into_cave else "stone")
			add_child(mouth)
	for t in TRUNKS:
		var trunk := PathParts.Trunk.new()
		trunk.position = Vector2(t[0], 0)
		trunk.top = float(t[1])
		trunk.bottom = float(t[2])
		trunk.w = float(t[3])
		add_child(trunk)
	for br in BRANCHES:
		var branch := PathParts.Branch.new()
		branch.points = PathParts.vecs(br)
		add_child(branch)
	for v in VINES:
		var vine := PathParts.Vine.new()
		vine.position = Vector2(v[0], v[1])
		vine.length = float(v[2])
		vine.angle = float(v[3])
		add_child(vine)
	for m in MUSHROOMS:
		var mush := PathParts.Mushroom.new()
		mush.position = Vector2(m[0], m[1])
		add_child(mush)
	for pd in PONDS:
		var pond := PathParts.Pond.new()
		pond.position = Vector2(pd[0], pd[1])
		pond.w = float(pd[2])
		pond.level = self
		add_child(pond)
	for lf in LEAVES:
		var leaf := PathParts.Leaf.new()
		leaf.position = Vector2(lf[0], lf[1])
		add_child(leaf)
	for wd in WINDS:
		var wind := PathParts.Wind.new()
		wind.position = Vector2(wd[0], wd[1])
		wind.size = Vector2(wd[2], wd[3])
		add_child(wind)
	for dp in DEW_PATHS:
		_dew_path(PathParts.vecs(dp[0]), float(dp[1]))
	for e in ENEMIES:
		add_child(Enemy.make(String(e[0]), Vector2(float(e[1]), float(e[2])), self, float(e[3])))
	for c in CAGES:
		var cage := Cage.new()
		cage.position = Vector2(c[0], snap_y(float(c[0]), float(c[1])))
		cage.level = self
		if int(c[0]) == 6420 and level_id == "sample" or c.size() > 2 and String(c[2]) == "hidden":
			cage.add_to_group("hidden")
		add_child(cage)
	for g in GOLD_DEW:
		var gd := Dew.new()
		gd.big = true
		gd.position = Vector2(g[0], g[1])
		gd.level = self
		add_child(gd)
	for tr in TREASURES:
		var cache := Treasure.new()
		cache.position = Vector2(tr[0], tr[1])
		cache.drops = int(tr[2])
		cache.level = self
		add_child(cache)
	for bd in BURIED:
		var spot := Buried.new()
		spot.position = Vector2(bd[0], bd[1])
		spot.level = self
		add_child(spot)
	if EGG != Vector2.INF:
		var egg := TimeEgg.new()
		egg.position = EGG
		egg.level = self
		add_child(egg)
	# the level's ends: walls the hero cannot pass (no running off the world past the gate)
	if data.has("bounds"):
		for bx in data.bounds:
			var wall := StaticBody2D.new()
			var ws := CollisionShape2D.new()
			var wr := RectangleShape2D.new()
			wr.size = Vector2(60, 4000)
			ws.shape = wr
			wall.position = Vector2(float(bx), 0)
			wall.add_child(ws)
			add_child(wall)
	if bool(data.get("v6", false)):
		v6 = V6State.new()
		v6.level = self
		add_child(v6)
		_v6_given = Pieces.on_enter(level_id)
		v6.flag_set.connect(_v6_flag)
	var _pi := 0
	for pd in PROPS:
		_pi += 1
		if _due(0.4 + 0.45 * float(_pi) / float(maxi(1, PROPS.size()))): await get_tree().process_frame
		var pn := Props.make(pd, self)
		if pn and bool(data.get("v6", false)) and String(pd.type) in ["walkway", "bridge", "log"]:
			# V6 (L3 on): a one-way board is a floor too for the props dropped onto it (L1/L2 have none)
			_smooth_runs_boards.append(PackedVector2Array([Vector2(float(pd.x0), float(pd.y)), Vector2(float(pd.x1), float(pd.get("y1", pd.y)))]))
		if pn:
			if String(pd.type) in ["deco", "spring", "chest", "work", "l1_deco", "l1_bush", "l1_item", "l1_spring", "l1_nest", "l1_house", "l1_mush", "l1_lamp", "l1_train", "l1_log", "l1_rope", "l1_berry_ground", "l1_light_ground"] and not bool(pd.get("raw", false)):
				pn.position.y = snap_y(pn.position.x, pn.position.y)
			add_child(pn)
			if bool(data.get("l1", false)):
				_seat(pd, pn)
	if key_spot >= 0 and bool(data.get("l1", false)) and level_id.ends_with("_b"):
		# TASK_40 row 6: in level B the seeded key (one of three places, rule 3) is the second key of Pilo's cage
		key_node = L1K.make({"type": "l1_ckey", "x": KEY_SPOTS[key_spot][0], "y": KEY_SPOTS[key_spot][1], "slot": 2}, self)
		add_child(key_node)
	elif key_spot >= 0:
		key_node = TimeKey.new()
		key_node.position = Vector2(KEY_SPOTS[key_spot][0], KEY_SPOTS[key_spot][1])
		key_node.set("level", self)
		add_child(key_node)
	var gate := ExitGate.new()
	gate.position = Vector2(EXIT.x, snap_y(EXIT.x, EXIT.y))
	gate.level = self
	gate.locked = key_spot >= 0
	add_child(gate)
	gate_node = gate
	if bool(data.get("no_gate", false)):                 # TASK_32: the level ends by its own scene (the rescue of level B), no gate
		gate.visible = false
		gate.monitoring = false
		gate.position.x = -60000.0
	for cp in CHECKPOINTS.slice(1):
		if bool(data.get("l1", false)):
			var sign_sp := L1.sprite(self, "sign_clock", 150.0)
			sign_sp.position = Vector2(float(cp[0]) - 60.0, snap_y(float(cp[0]) - 60.0, float(cp[1]) + 22.0) + 2.0)
			if level_id == "ch01_l1_a":                   # contact_check: these three stand on uneven ground, nudged until they touch it
				sign_sp.position += {15260: Vector2(60, 0), 16950: Vector2(0, 14), 19950: Vector2(10, 22)}.get(int(cp[0]), Vector2.ZERO)
			sign_sp.z_index = 1
			continue
		var lantern := Sprite2D.new()
		lantern.texture = Props.tex("props/items/p14")
		if lantern.texture:
			lantern.scale = Vector2.ONE * 120.0 / lantern.texture.get_height()
			lantern.offset = Vector2(0, -lantern.texture.get_height() * 0.5 + float(Props.bottom_pad(lantern.texture)))
			lantern.position = Vector2(float(cp[0]) - 40.0, snap_y(float(cp[0]) - 40.0, float(cp[1]) + 22.0) + 2.0)
			add_child(lantern)
	for bu in BUSHES:
		var bush := PathParts.Bush.new()
		bush.position = Vector2(bu[0], bu[1])
		bush.z_index = 20
		add_child(bush)
	if _due(0.88): await get_tree().process_frame
	# the hero
	control = TouchControl.new()
	add_child(control)
	hero = HeroBody.new()
	hero.position = Vector2(CHECKPOINTS[0][0], CHECKPOINTS[0][1])
	hero.control = control
	hero.z_index = 5
	add_child(hero)
	rig = HeroView.new()          # the hero's painted puppet (the body keeps all the movement)
	rig.who = String(data.get("hero_id", "arsam"))
	rig.body = hero
	hero.add_child(rig)
	control.hero = hero
	cam = Camera2D.new()
	cam.set_script(load("res://scripts/follow_camera.gd"))
	cam.set("hero", hero)
	add_child(cam)
	if has_system("camera"):
		# Q49: the hero is ~30% of the screen height, and little empty earth is under the path
		cam.zoom = Vector2.ONE * float(data.get("camera_zoom", 1.22))     # (H12: a level may set its own; pilo_size_check re-measures it)
		cam.set("drop", 0.26)
		cam.set("look_k", 0.4)
	control.camera = cam
	world.cam = cam
	cam.set("look_zones", data.get("camera_look", []))
	world.ref_y = hero.global_position.y - 120.0
	hero.landed.connect(_on_landed)
	hero.jumped.connect(func(): Snd.play("jump", -4.0))
	hero.shot_requested.connect(func(_at: Vector2, _tg: Node2D): Snd.play("arrow", -3.0))
	hero.ammo_empty.connect(_on_ammo_empty)
	_arrows_start.call_deferred()
	Snd.voice_stop()
	Snd.music("level")
	if String(data.get("companion_id", "")) != "":
		companion = Companion.new()
		companion.kind_id = "pilo_elder" if String(data.companion_id) == "pilo_elder" else "pilo"
		companion.hero = hero
		companion.level = self
		_second_companion()
		companion.trail = String(data.get("party_model", "")) == "call"       # step 132 (Q180): the animal is beside him from start to end
		add_child(companion)
	if bool(data.get("l1", false)):
		_l1_setup()
		_walker_shadows.call_deferred()
	if v6 != null:
		_v6_setup()
	Living.air(self, get_viewport_rect().size)
	hero.jumped.connect(func(): _puff(hero.global_position, 6))
	_dust = CPUParticles2D.new()
	_dust.texture = BowShot._soft_dot()
	_dust.emitting = false
	_dust.one_shot = true
	_dust.amount = 14
	_dust.lifetime = 0.5
	_dust.explosiveness = 0.95
	_dust.direction = Vector2(0, -1)
	_dust.spread = 80.0
	_dust.initial_velocity_min = 80.0
	_dust.initial_velocity_max = 220.0
	_dust.gravity = Vector2(0, 400)
	_dust.scale_amount_min = 10.0 / float(_dust.texture.get_width())
	_dust.scale_amount_max = 22.0 / float(_dust.texture.get_width())
	_dust.color = Color(0.92, 0.85, 0.7, 0.8)
	_dust.z_index = 6
	add_child(_dust)
	_build_hud()
	if bool(data.get("l1", false)):
		hints = L1Hints.new()
		hints.level = self
		add_child(hints)
		l1_goal(String(data.get("goal_start", "")))
	build_progress = 1.0
	built.emit()


var _step_d := 0.0
var _last_env := ""
var _was_swimming := false
var _swim_t := 0.0
var _was_head_under := false
var _was_reed_out := false
var _was_pocket := false
var _bubble_t := 0.0
var _pulse_t := 0.0
var _air_low := false
var _max_fall := 0.0


## TASK_41 row 3 (rule 17: every thing its own sound). Into the water: a splash (small / medium / dive by the speed of the fall); out of it: a
## splash_exit; strokes differ at the surface and under it; the head under water: the low-pass filter + the underwater ambience; the reed in his
## lips: small bubbles in a steady beat; the reed out of the lips: reed_pull_out + a big bubble; a gasp on reaching the air after a held breath;
## the air under an arch refilling; a pulse that quickens while the air runs out (up to the half heart). The event list is in docs/audio/.
func _exit_tree() -> void:
	Snd.underwater(false)                                 # (never leave the low-pass on when the level goes)


func _water_sounds(delta: float) -> void:
	var sw: bool = hero.swimming
	var depth: float = hero.global_position.y - 70.0 - hero.surface_y if sw else -999.0
	var head_under: bool = sw and depth > 30.0
	if sw and not _was_swimming:
		var k := 0 if _max_fall < 380.0 else (1 if _max_fall < 800.0 else 2)      # (how fast he was falling just before the water)
		Snd.play("splash_enter_%d" % k, -5.0, randf_range(0.96, 1.04))
	elif not sw and _was_swimming:
		Snd.play("splash_exit", -6.0, randf_range(0.96, 1.04))
	if not sw:
		_max_fall = maxf(hero.velocity.y, _max_fall * maxf(0.0, 1.0 - 4.0 * delta))
	_was_swimming = sw
	if head_under != _was_head_under:
		Snd.underwater(head_under)
		if not head_under and sw and float(hero.breath) < hero.BREATH_MAX * 0.7 and not hero.reed_ok:
			Snd.play("air_gasp", -4.0)                       # the held breath is let go at the surface
		_was_head_under = head_under
	if sw and hero.velocity.length() > 80.0:
		_swim_t -= delta
		if _swim_t <= 0.0:
			_swim_t = 0.62 if not head_under else 0.8
			if head_under:
				Snd.play("swim_under_stroke_%d" % (randi() % 4), -8.0, randf_range(0.94, 1.06))
			else:
				Snd.play("swim_surface_stroke_%d" % (randi() % 4), -8.0, randf_range(0.94, 1.06))
	# the reed
	if sw and head_under and hero.reed_ok and hero.reed:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_bubble_t = 1.25
			Snd.play("bubbles_small", -12.0, randf_range(0.95, 1.08))
	if hero.reed_out and not _was_reed_out:
		Snd.play("reed_pull_out", -6.0)
		Snd.play("bubbles_big", -9.0)
	_was_reed_out = hero.reed_out
	# the air under an arch
	var pocket: bool = hero.in_pocket != null
	if pocket and not _was_pocket:
		Snd.play("air_pocket_refill", -6.0)
	_was_pocket = pocket
	# the air running out: a pulse that quickens (from a quarter of the breath until the half heart goes)
	var low: bool = sw and head_under and not hero.reed_ok and hero.in_pocket == null and float(hero.breath) < hero.BREATH_MAX * 0.3
	if low:
		_pulse_t -= delta
		if _pulse_t <= 0.0:
			_pulse_t = lerpf(0.35, 0.95, clampf(float(hero.breath) / (hero.BREATH_MAX * 0.3), 0.0, 1.0))
			Snd.play("drown_pulse", -7.0)
	_air_low = low

## TASK_34 row 9: the surfaces (CLAUDE.md rule 17). Each has its own step / landing sounds (audio/sfx/step_<s>_<0..2>, land_<s>,
## tools/audio/synth_surfaces.py) and the colour of what flies up at the feet. Checked by tests/surface_sound_check.gd.
const SURFACES := ["grass", "stone", "wood", "dirt", "mud", "snow", "water"]
const STEP_DB := {"grass": -8.0, "stone": -9.0, "wood": -8.0, "dirt": -8.0, "mud": -7.0, "snow": -8.0, "water": -7.0}
const SURF_DUST := {"grass": Color(0.62, 0.78, 0.42, 0.75), "stone": Color(0.78, 0.76, 0.72, 0.8), "wood": Color(0.8, 0.66, 0.46, 0.75),
	"dirt": Color(0.6, 0.47, 0.32, 0.8), "mud": Color(0.36, 0.27, 0.18, 0.85), "snow": Color(0.97, 0.98, 1.0, 0.9), "water": Color(0.75, 0.9, 1.0, 0.85)}
const SURF_WORDS := [["mud", ["mud", "bog"]], ["snow", ["snow", "ice"]],
	["stone", ["rock", "stone", "cliff", "boulder", "ruin", "pillar", "arch", "pebble"]],
	["wood", ["log", "branch", "bridge", "plank", "stump", "trunk", "house", "wood", "lift", "rope", "root", "tree", "post", "stub", "knot"]]]
## the environments whose bare ground is not grass
const GROUND_SURF := {"l1_trunk": "wood", "l1_cage": "dirt", "envB": "stone", "l1_k2_canopy": "wood", "l1_k2_hollow": "wood", "l1_k2_fall": "stone"}


## What the hero stands on: water where his feet are under a pond's surface, else the floor he touches - a prop by its type or
## picture name (rock -> stone, log/branch/bridge -> wood ...), the bare ground by the environment (grass in the open).
func surface_under() -> String:
	if hero == null:
		return "grass"
	var hp := hero.global_position
	for w in get_tree().get_nodes_in_group("l1_water"):
		var d: Dictionary = w.get("d") if w.get("d") is Dictionary else {}
		if d.has("x0") and hp.x > float(d.x0) and hp.x < float(d.x1) and hp.y > float(d.y) - 4.0:
			return "water"
	var col: Object = null
	for i in hero.get_slide_collision_count():
		var c := hero.get_slide_collision(i)
		if c.get_normal().y < -0.5:
			col = c.get_collider()
			break
	if col == null:
		var q := PhysicsRayQueryParameters2D.create(hp + Vector2(0, -10), hp + Vector2(0, 40))
		q.exclude = [hero.get_rid()]
		var r := get_world_2d().direct_space_state.intersect_ray(q)
		col = r.get("collider")
	var n := col as Node
	for k in 4:
		if n == null or n == self:
			break
		if n.has_meta("surface"):
			return String(n.get_meta("surface"))
		var words := ""
		var d = n.get("d")
		if d is Dictionary:
			words = (String(d.get("type", "")) + " " + String(d.get("art", ""))).to_lower()
		words += " " + String(n.name).to_lower()
		for sw in SURF_WORDS:
			for w in sw[1]:
				if words.contains(w):
					return String(sw[0])
		n = n.get_parent()
	if int(data.get("level_id", 0)) != 1 and zone_env(hp.x) in ["l1_trunk", "l1_k2_canopy", "l1_k2_hollow", "l1_k2_fall"]:
		return "grass"                          # (Q177: from level 2 on the bare ground of these scenes is painted with grass)
	return String(GROUND_SURF.get(zone_env(hp.x), "grass"))


func _process(_delta: float) -> void:
	if is_instance_valid(_last_banner) and hero != null:      # Q50: the words never sit on the climbing hands
		_last_banner.self_modulate.a = move_toward(_last_banner.self_modulate.a, 0.0 if hero.climbing else 1.0, _delta * 6.0)
	_tick_text(_delta)
	if is_instance_valid(_last_banner):
		off_hub_map(_last_banner)
	health_flash = maxf(0.0, health_flash - _delta)
	_ammo_t = maxf(0.0, _ammo_t - _delta)
	if hero != null and int(l1.get("berries_held", 0)) > 0:      # TASK_37 row 3: the pouch at his belt glows a little while it holds berries
		if _pouch_glow == null:
			_pouch_glow = Sprite2D.new()
			_pouch_glow.texture = BowShot._soft_dot()
			_pouch_glow.material = BowShot._add()
			_pouch_glow.z_index = 7
			hero.add_child(_pouch_glow)
		_pouch_glow.visible = true
		_pouch_glow.position = Vector2(-hero.facing * 16.0, -74.0)
		var pg := 0.32 + 0.05 * float(l1.berries_held) + 0.04 * sin(Time.get_ticks_msec() * 0.004)
		_pouch_glow.scale = Vector2(pg, pg)
		_pouch_glow.modulate = Color(0.55, 0.85, 1.0, 0.55)
	elif _pouch_glow != null:
		_pouch_glow.visible = false
	ammo_flash = maxf(0.0, ammo_flash - _delta)
	if hero != null and hero.ranged and _arrows_ready and int(hero.ammo) != Economy.arrows():
		Economy.set_arrows(int(hero.ammo))      # every arrow spent or found is kept (the quiver goes on to the next level)
	# sound: footsteps by distance run, the ambience of the zone the hero stands in (it cross-fades at the gate between two)
	if hero != null and hero.control != null:
		if hero.is_on_floor() and absf(hero.velocity.x) > 70.0:
			_step_d += absf(hero.velocity.x) * _delta
			if _step_d > 150.0:
				_step_d = 0.0
				var surf := surface_under()
				Snd.play("step_%s_%d" % [surf, randi() % 3], STEP_DB.get(surf, -7.0), randf_range(0.92, 1.08))
				if surf in ["water", "snow", "mud"]:                   # splashes / powder / clods at the feet
					_dust.color = SURF_DUST.get(surf, Color(0.92, 0.85, 0.7, 0.8))
					_puff(hero.global_position, 4)
		_water_sounds(_delta)
		var env := zone_env(hero.global_position.x)
		if env != _last_env:
			_last_env = env
			Snd.ambient(env)
	# TASK_33 row 6: the goal follows the place too. The cage is only in the last scene; whoever stands in it (having skipped the
	# earlier errands) is told what to do here, never the first goal («ردّ نور») while he stands beside the cage.
	if hero != null and level_id.ends_with("_b") and _goal_key != "" and not bool(l1.get("pilo", false)):
		if zone_env(hero.global_position.x) == "l1_cage" and not (_goal_key in ["b_goal_keeper", "b_goal_cage", "b_goal_gate"]):
			l1_goal(_cage_goal())
		elif _goal_key in ["b_goal_light", "b_goal_blade"] and zone_env(hero.global_position.x) != "l1_grey":
			l1_goal("b_goal_food")
		elif _goal_key == "b_goal_light" and not bool(l1.get("blade", false)) and _has_blade_log() and absf(hero.global_position.x - BLADE_HILL_X) < 800.0:
			l1_goal("b_goal_blade")         # TASK_40 row 3: the hill with the hollow log: the blade is the goal while he is on it
		elif _goal_key == "b_goal_food" and not bool(l1.get("key1", false)) and absf(hero.global_position.x - PIT_X) < 330.0 and hero.global_position.y > 1250.0:
			l1_goal("b_goal_key1")          # TASK_40 row 4: in the pit of the pond the goal is the key of the octopus' lair
		elif _goal_key == "b_goal_food" and not bool(l1.get("key2", false)) and hero.global_position.x > 7500.0 and hero.global_position.x < 14500.0 and hero.global_position.y < 1100.0:
			l1_goal("b_goal_key2")          # TASK_40 row 5: at the carved stone and the three arches the goal is the second key
		elif _goal_key == "b_goal_key2" and (bool(l1.get("key2", false)) or (hero.global_position.x < 7300.0 or hero.global_position.x > 14600.0)):
			l1_goal("b_goal_food")
		elif _goal_key == "b_goal_key1" and (bool(l1.get("key1", false)) or absf(hero.global_position.x - PIT_X) > 650.0 or hero.global_position.y < 1100.0):
			l1_goal("b_goal_food")          # (out of the pit again: the errand he had)
		elif _goal_key == "b_goal_blade" and absf(hero.global_position.x - BLADE_HILL_X) > 1500.0:
			l1_goal("b_goal_light")         # (he walked on without it: the trail of light is his goal again; the blade stays there)          # the first scene is behind him: the light goal never holds him back
	# a soft light trail under the finger
	_trail.clear_points()
	for q in control.trail:
		_trail.add_point(q)
	if hero.global_position.y > BOTTOM:
		respawn()
	if bool(data.get("l1", false)):
		_l1_tick(_delta)
	elif v6 != null:
		_v6_hide()
		if kid():
			_kid_tick(_delta)
	golden_t = maxf(0.0, golden_t - _delta)
	_combo_t -= _delta
	if _combo_t <= 0.0:
		combo = 0
	if _combo_label:
		_combo_label.modulate.a = clampf(_combo_t * 2.0, 0.0, 1.0)
	for i in range(SECTIONS.size() - 1, -1, -1):
		if int(l1.get("k2_at", -1)) >= 0:
			break                                    # (inside a space of key 2 the main path's sections do not run)
		if hero.global_position.x >= float(SECTIONS[i][0]):
			if i > _section and not kid():
				_section = i
				_banner(Strings.t(String(SECTIONS[i][1])))
			break
	# the companion's / grandfather's lines on the way (data "story_events": at x, who, line)
	for ev in data.get("story_events", []):
		if hero.global_position.x >= float(ev.at) and not _story_done.has(ev.line):
			_story_done[ev.line] = true
			var vid := String(ev.line)                       # the line's id is also its voice clip (audio/voice/<id>.ogg, optional)
			if String(ev.who) == "fox" and companion != null and companion.visible:
				say_queued(Strings.t(vid), 4.0, vid)
			elif String(ev.who) in ["grandfather", "hero"]:
				_banner(Strings.t(vid), vid)
			if ev.has("cue"):
				Snd.voice(String(ev.cue))                   # a wordless cue (Antlerion's song, Murk's murmur)
	if hud_dist:
		hud_dist.text = _fa(maxi(0, int((hero.global_position.x - 120.0) / 100.0)))
		_bar.set("k", clampf((hero.global_position.x - 120.0) / (EXIT.x - 120.0), 0.0, 1.0))
	for i in CHECKPOINTS.size():
		if hero.global_position.x > float(CHECKPOINTS[i][0]) and hero.is_on_floor():
			if i > _checkpoint and has_system("scarcity"):
				heal(2)                           # TASK_38 row 8 / rule 23: a save point gives back ONE heart only (it no longer fills them)
				if hero.ranged and hero.ammo < L1_MIN_ARROWS:
					hero.ammo = L1_MIN_ARROWS     # ... and a thin quiver (one pack); the arrows are found in the level
			_checkpoint = maxi(_checkpoint, i)


func _on_landed(speed: float) -> void:
	var surf := surface_under()
	if speed > 350.0:
		Snd.play("land_" + surf, clampf((speed - 900.0) / 600.0, -9.0, 0.0))
	_dust.color = SURF_DUST.get(surf, Color(0.92, 0.85, 0.7, 0.8))
	if speed > 500.0:
		_puff(hero.global_position, int(clampf(speed / 90.0, 6.0, 16.0)))
		cam.call("shake", clampf((speed - 900.0) / 1500.0, 0.0, 0.5) * 10.0)


func _puff(at: Vector2, n: int) -> void:
	_dust.global_position = at
	_dust.amount = maxi(n, 2)
	_dust.restart()
	_dust.emitting = true


## TASK_25 damage: hits taken in this play (tests read them).
## TASK_37 row 1 / rule 20: the hero has HEALTH inside a level - 3 hearts, counted in half hearts - shown in the HUD in every level, level 1
## too. A hit takes a heart (a light one, a spit or a drip, half); at 0 he is defeated: a short fall to his knees, then back to the save point
## with full hearts. Only in levels after the first does a defeat also cost an economic life (rule 6, Economy.on_death).
var lives_lost := 0                  ## hits taken (enemies, traps, smoke, falls)
var hits_by := {}                    ## {kind: n} of the hurts (enemy id, "drip", "pit", "water")
const HEALTH_MAX := 6                ## half hearts (3 hearts)
var health := HEALTH_MAX
var health_flash := 0.0              ## the HUD flashes the heart that was lost
var _defeated := false
var defeats := 0


## TASK_42 row 2 (Q121): which SHARED systems a level switches on. `l1: true` (level 1, as approved) means all of them; a later level lists
## the ones it uses in its data: "systems": ["camera", "scarcity", "painted_ground"]. Being free of the life economy is NOT one of them:
## only economy.json's free_levels says that (rule 6), so a later level with every system still costs lives.
const SHARED_SYSTEMS := ["camera", "scarcity", "painted_ground"]


func has_system(sys_name: String) -> bool:
	return bool(data.get("l1", false)) or (data.get("systems", []) as Array).has(sys_name)


func lives_on() -> bool:
	return not (Economy.cfg.free_levels as Array).has(level_id)


func _econ_on() -> bool:
	return Flow.level != "" or OS.get_environment("ECON_TEST") != ""


## A dangerous touch (an enemy's attack, a drip, a thorn pit): `halves` of health (default: a heart; 1 = half a heart), a short knock-back
## away from `from_x`, then 1.2 s of blinking safety (no second hurt meanwhile). No blood: a small "ouch", the blink and a little shake.
func hurt(from_x: float, kind: String, halves := 2) -> bool:
	if hero == null or hero.invuln > 0.0 or _defeated or _finished or _rescuing or hero.frozen:
		return false
	if v6 != null and v6.party != null and v6.party.is_switched():
		return false                      # TASK_44: the hero is safe while the helper works
	Snd.play("hurt")
	Snd.play("hit", -4.0)
	hits_by[kind] = int(hits_by.get(kind, 0)) + 1
	_lose(maxi(1, halves))
	hero.invuln = 1.2
	hero.hurt_knock(signf(hero.global_position.x - from_x) if absf(hero.global_position.x - from_x) > 4.0 else -hero.facing)
	cam.call("shake", 7.0)
	_banner_ouch()
	if health <= 0:
		_defeat("down")
	return true


## TASK_38 row 5 (rule 21): out of air under water: first a warning line, then half a heart every 2.5 s (no knock-back: he is under water);
## at no hearts he is carried back to the save point with full hearts (nothing else is lost in level 1)
func drown_warn() -> void:
	_banner(Strings.t("no_reed"))
	Snd.play("dew", -4.0, 0.6)


func reed_short() -> void:
	_banner(Strings.t("reed_short"))
	Snd.play("dew", -4.0, 0.7)


func drown_hit() -> void:
	if hero == null or _defeated or _rescuing or _finished:
		return
	Snd.play("hurt", -3.0, 0.8)
	hits_by["drown"] = int(hits_by.get("drown", 0)) + 1
	_lose(1)
	WaterFx.breath(self, hero.global_position + Vector2(hero.facing * 14.0, -84.0), hero.surface_y)
	cam.call("shake", 3.0)
	if health <= 0:
		_defeat("drown")


## Damage to the hearts, in halves. The Antlet's shield (the owner, after Q162) takes the first half heart of the level's harm
## (aux_mate.gd sets "shield_half", campaign only); a hit it takes whole costs no heart and no life.
func _lose(halves: int) -> void:
	if get_meta("shield_half", false):
		remove_meta("shield_half")
		halves -= 1
		say_queued(Strings.t("aux_shield_used"), 2.4, "aux_shield_used")
		Snd.play("dew", -3.0, 0.8)
	if halves <= 0:
		return
	lives_lost += 1
	if kid() and health - halves > 0 and v6.has_meta("hud") and hero != null:
		v6.get_meta("hud").guide.fail(hero.global_position)
	health = maxi(0, health - halves)
	health_flash = 0.6


## health back (a heart pickup, a checkpoint of level 1)
func heal(halves: int) -> bool:
	if health >= HEALTH_MAX:
		return false
	health = mini(HEALTH_MAX, health + halves)
	return true


## No heart left: he sinks to his knees (his own puppet), dizzy motes over his head, then back to the save point with full hearts.
## Level 1: nothing else is lost (the bubble carries him). Later levels: an economic life too (rule 6) and, at none, the out-of-hearts screen.
func _defeat(then_kind: String) -> void:
	if _defeated or hero == null:
		return
	_defeated = true
	defeats += 1
	_kid_fail_t = 0.0
	var land_t := 0.0
	while not hero.is_on_floor() and land_t < 1.0 and not hero.swimming and hero.vine == null:      # the knock-back lands first: never frozen in the air
		await get_tree().physics_frame
		land_t += get_physics_process_delta_time()
	hero.frozen = true
	hero.velocity = Vector2.ZERO
	hero.pose = "down"
	Snd.play("hurt", -2.0, 0.8)
	var dz := DizzyMotes.new()
	hero.add_child(dz)
	await get_tree().create_timer(0.9 if kid() else 1.4, false).timeout
	if is_instance_valid(dz):
		dz.queue_free()
	if hero == null or _finished:
		return
	if death_window_on() and not (kid() and Economy.hearts() > int(Economy.cfg.death_hearts)):      # (step 132: with hearts left he goes on at once)
		# TASK_41 row 4: he stays on his knees behind the window until a way to go on is chosen
		var dw := DeathWindow.new()
		dw.level_id = level_id
		add_child(dw)
		var go_on: bool = await dw.closed
		if not go_on:
			_defeated = false
			Flow.go(get_tree(), Flow.MAP)
			return
		if hero == null or _finished:
			return
	hero.pose = ""
	hero.frozen = false
	health = HEALTH_MAX
	if not lives_on():
		rescue(then_kind)                     # (still _defeated: the carry costs nothing more)
		_defeated = false
		return
	_defeated = false
	if _econ_on():
		Economy.on_death(level_id)
	_to_checkpoint()


## The window of the three ways to go on (shop / video / wait) only in a real game; the bots and tests (Flow.level == "") skip it.
func death_window_on() -> bool:
	return Flow.level != "" and not bool(get_meta("no_death_window", false))


## TASK_37 row 2 (rule 20): Arsam's arrows are spent. The quiver starts with what he has (Economy.arrows()); level 1 always gives him at
## least L1_ARROWS and its save points fill it to that. Empty: a line and a guide arrow toward the nearest pack of arrows.
const L1_MIN_ARROWS := 3.0         ## TASK_38 row 8: what a save point of level 1 leaves in the quiver at least (one pack)
const L1_ARROWS := 12.0
var _arrows_ready := false
var _ammo_t := 0.0
var ammo_flash := 0.0                ## the HUD quiver glows after a pack


func _arrows_start() -> void:
	if hero == null or not hero.ranged:
		return
	hero.ammo = float(Economy.arrows())
	if has_system("scarcity") and hero.ammo < L1_ARROWS:
		hero.ammo = L1_ARROWS
	_arrows_ready = true


func _on_ammo_empty() -> void:
	if _ammo_t > 0.0:
		return
	_ammo_t = 4.0
	_banner(Strings.t("ammo_out"))
	var best: Node2D = null
	for p in get_tree().get_nodes_in_group("pickup"):
		if p.get("d") is Dictionary and String(p.d.get("kind", "")) == "arrows" and not bool(p.get("_taken")):
			if best == null or absf(p.global_position.x - hero.global_position.x) < absf(best.global_position.x - hero.global_position.x):
				best = p
	if best != null:
		var g := AmmoPointer.new()
		g.hero = hero
		g.target = best
		add_child(g)


func _float_text(t: String, at: Vector2) -> void:
	if kid():
		return                                    # (step 132: the number at the top says it)
	var l := _label(t, 40)
	l.add_theme_color_override("font_color", Color("ffe9a8"))
	var sp: Vector2 = cam.get_canvas_transform() * (at + Vector2(-40, -90))
	l.position = sp
	var tw := create_tween()
	tw.tween_property(l, "position:y", sp.y - 70.0, 0.9)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9)
	tw.tween_callback(l.queue_free)


## the art guide arrow over the hero, turned toward the nearest pack of arrows, for 4 s
class AmmoPointer extends Node2D:
	var hero: Node2D
	var target: Node2D
	var _t := 0.0
	func _ready() -> void:
		z_index = 30
	func _process(delta: float) -> void:
		_t += delta
		if _t > 4.0 or not is_instance_valid(target) or not is_instance_valid(hero):
			queue_free()
			return
		var dir := signf(target.global_position.x - hero.global_position.x)
		global_position = hero.global_position + Vector2(dir * 150.0, -110.0)       # beside him, on the side of the pack
		queue_redraw()
	func _draw() -> void:
		var to := target.global_position - global_position
		GuideArt.arrow(self, Vector2.ZERO, 0.0 if to.x >= 0.0 else PI, 90.0, minf(1.0, _t * 3.0) * minf(1.0, (4.0 - _t) * 2.0), _t)


## a ring of soft gold motes turning over the head of the defeated hero
class DizzyMotes extends Node2D:
	var _t := 0.0
	func _ready() -> void:
		z_index = 20
		position = Vector2(0, -190)
	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
	func _draw() -> void:
		var dot := BowShot._soft_dot()
		for i in 4:
			var a := _t * 4.0 + TAU * float(i) / 4.0
			var p := Vector2(cos(a) * 46.0, sin(a) * 14.0)
			var r := 15.0 + 4.0 * sin(a)
			draw_texture_rect(dot, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.85, 0.4, 0.85))


func _banner_ouch() -> void:
	if kid():
		return
	var l := _label(Strings.t("ouch"), 44)
	l.add_theme_color_override("font_color", Color("ffe9a8"))
	var sp: Vector2 = cam.get_canvas_transform() * (hero.global_position + Vector2(-20, -230))
	l.position = sp
	var tw := create_tween()
	tw.tween_property(l, "position:y", sp.y - 60.0, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7)
	tw.tween_callback(l.queue_free)


## step 132 (Q180 row 3ز): close save points: the last firm, quiet ground he stood on, taken again every time he got on (a job done, or
## some way gone). A retry starts at most a few steps before the place he failed at, and under two seconds later.
var _kid_goal := ""
var _kid_safe := Vector2.INF
var _kid_flags := -1
var _kid_quiet := 0.0
var kid_retry := 0.0                 ## seconds from the failure to having the game again (tests)
var _kid_fail_t := -1.0


var _kid_clock := 0.0


func _kid_tick(delta: float) -> void:
	_kid_clock += delta
	if _kid_fail_t >= 0.0:
		_kid_fail_t += delta
		if not hero.frozen and not _defeated:
			kid_retry = maxf(kid_retry, _kid_fail_t)
			_kid_fail_t = -1.0
	var g: Dictionary = v6.goal()
	var key := String(g.get("key", "")) + ":" + String(g.get("until", ""))
	if key != _kid_goal and not g.is_empty() and v6.has_meta("hud"):
		_kid_goal = key
		kid_say(Strings.t(String(g.key)), 3.4, String(g.key), "goal")
	_kid_quiet = _kid_quiet + delta if hero.is_on_floor() and absf(hero.velocity.y) < 5.0 and hero.invuln <= 0.0 and not _defeated else 0.0
	if _kid_quiet < 0.25 or hero.swimming or hero.frozen or v6.party.is_switched():
		return
	var n: int = v6.flags.size()
	var at := hero.global_position
	if _kid_safe != Vector2.INF and n == _kid_flags and at.distance_to(_kid_safe) < 240.0:
		return
	if not _kid_firm(at):
		return
	_kid_flags = n
	_kid_safe = at


## ground to come back to: still, wide enough, not on a span that falls, nobody near who hurts
func _kid_firm(at: Vector2) -> bool:
	if hero.get_platform_velocity().length() > 1.0:
		return false
	for dx in [-46.0, 46.0]:
		if absf(floor_below(at.x + dx, at.y - 60.0) - at.y) > 30.0:
			return false
	for i in hero.get_slide_collision_count():
		var k := hero.get_slide_collision(i)
		if k.get_normal().y < -0.5 and (k.get_collider() is AnimatableBody2D or (k.get_collider() as Node).get_parent() is V6.Span or (k.get_collider() as Node).has_meta("unsure")):
			return false
	for s in get_tree().get_nodes_in_group("v6_span"):             # (a bridge that is falling behind him: he starts before it again)
		if float(s.chain_t) >= 0.0 and at.x > float(s.d.x0) - 60.0:
			return false
	for e in get_tree().get_nodes_in_group("enemy"):
		if not bool(e.get("released")) and (e as Node2D).global_position.distance_to(at) < 300.0:
			return false
	return true


func _to_checkpoint() -> void:
	if kid() and _kid_safe != Vector2.INF:
		hero.global_position = _kid_safe + Vector2(0, -4)
		hero.velocity = Vector2.ZERO
		hero.invuln = maxf(hero.invuln, 2.0)
		if v6.has_meta("hud"):
			v6.get_meta("hud").guide.fail(_kid_safe)
		if hero.vine:
			hero.vine.call("let_go")
			hero.vine = null
		cam.call("snap")
		return
	var c: Array = CHECKPOINTS[_checkpoint]
	hero.global_position = Vector2(c[0], c[1])
	if l1.has("cp_override") and l1.has("k2_at") and int(l1["k2_at"]) >= 0:        # TASK_40 row 5: defeated inside a space of key 2: back at its entrance
		hero.global_position = l1["cp_override"]
	hero.velocity = Vector2.ZERO
	hero.invuln = 1.5
	if hero.vine:
		hero.vine.call("let_go")
		hero.vine = null
	cam.call("snap")


## a fall into an abyss or the water: a heart, and back (level 1: the bubble carries him to the last safe place)
func respawn() -> void:
	hits_by["fall"] = int(hits_by.get("fall", 0)) + 1
	_lose(2)
	if not lives_on():
		if health <= 0:
			health = HEALTH_MAX                # (a defeat: he is carried to the save point with full hearts)
		rescue("fall")                    # level 1: no lives, a bubble carries him back (TASK_24 fix 4)
		return
	if health <= 0:
		_defeat("down")
		return
	_to_checkpoint()


## No heart left after a fall: the designed "out of hearts" screen over the paused level; closing without a heart leaves to the map.
func _show_hearts_out() -> void:
	var ho := HeartsOut.new()
	ho.pause = true
	ho.closed.connect(func(got: bool):
		if not got:
			Flow.go(get_tree(), Flow.MAP))
	add_child(ho)


func add_dew(n := 1) -> void:
	var value := n * (2 if golden_t > 0.0 else 1)
	dew += value
	Snd.play("dew", -6.0, minf(1.0 + combo * 0.06, 1.6))
	hud_dew.text = _fa(dew)
	combo += 1
	_combo_t = 0.7
	if combo >= 3 and not kid():
		if _combo_label == null:
			_combo_label = _label("", 34)
		_combo_label.text = "×" + _fa(combo)
		_combo_label.position = Vector2(get_viewport_rect().size.x - 300.0, 88.0)       # Q49-6: under the counters, never over the scene or a hint
		_combo_label.add_theme_color_override("font_color", Color("ffd34d") if golden_t > 0.0 else Color("fff6dc"))


## Q151: a hidden store found with Rootstomp: the dew is the player's, but it is not part of the level's star count.
func add_dew_hidden(n: int) -> void:
	var before := dew
	add_dew(n)
	dew_hidden += dew - before


## Drops burst out of something (a pouch) and fly to the hero.
func burst_dew(at: Vector2, n: int, to: Node2D) -> void:
	for i in n:
		var d := Dew.new()
		d.level = self
		d.position = at + Vector2.from_angle(-PI * 0.5 + (i - n * 0.5) * 0.4) * 40.0
		add_child(d)
		d.attract(to)


func golden() -> void:
	golden_t = 8.0
	_banner(Strings.t("v4_golden"))
	if companion:
		companion.cheer()


func egg() -> void:
	egg_found = true
	_banner(Strings.t("v4_egg"))
	if companion:
		companion.cheer()


## TASK_26 text queue: banners (goal lines, sections, deeds) and the companion's bubbles never show together - one line at a time, in order;
## a repeat of a line already waiting is dropped and the queue keeps at most 3 lines (the oldest are dropped). The tutorial bubble waits
## while `text_busy()` (scripts/guidance.gd).
var _last_banner: Label
var _text_q: Array = []                 ## {kind: "banner"|"bubble", text, dur}
var _text_t := 0.0                      ## seconds left of the line being shown

func text_busy() -> bool:
	return _text_t > 0.0 or not _text_q.is_empty()


## step 132 (Q180 row 3): the levels of the party model are read by children: one line at a time in one place, short, with a picture
func kid() -> bool:
	return v6 != null and v6.party is PartyCall


## the mark of who speaks is a picture, not a name before the words
const KID_SHORT := ["reed_seen", "reed_got", "reed_short", "fish_warn", "glyph_done", "air_pocket_seen", "air_pocket_in"]
const SPEAKERS := {"پدربزرگ:": "ui/v4/i_hero", "تامرل:": "ui/v4/i_friends", "کورین:": "ui/v4/i_friends", "فنویل:": "ui/v4/i_friends", "درآوو:": "ui/v4/i_friends"}


## the goal's line never waits behind another goal's, and it is told once ("icon": goal / guide / said)
func kid_say(text: String, dur: float, vid := "", icon := "said") -> void:
	for it in _text_q.duplicate():
		if it.text == text or (icon == "goal" and String(it.get("icon", "")) == "goal"):
			_text_q.erase(it)
	_text_q.append({"kind": "banner", "text": text, "dur": dur, "vid": vid, "icon": icon, "at": _kid_clock})
	while _text_q.size() > 2:
		_text_q.pop_front()
	if _text_t <= 0.0:
		_next_text()


func _kid_line(it: Dictionary) -> void:
	var text := String(it.text)
	var icon: String = {"goal": "ui/v4/gl_goal", "guide": "props/items/p06"}.get(String(it.get("icon", "")), "ui/v4/i_paw" if it.kind == "bubble" and companion != null else "ui/v4/i_hero")
	for who in SPEAKERS:
		if text.begins_with(who):
			text = text.trim_prefix(who).strip_edges()
			icon = SPEAKERS[who]
	for key in KID_SHORT:                        # (lines shared with level 1, which stays as it is: their short form here)
		if text == Strings.t(key):
			text = Strings.t("kid_" + key)
	v6.get_meta("hud").say_line(text, float(it.dur), icon)


func _enqueue_text(kind: String, text: String, dur: float, vid := "") -> void:
	if kid():
		dur = minf(dur, 2.8)
	for it in _text_q:
		if it.text == text:
			return
	_text_q.append({"kind": kind, "text": text, "dur": dur, "vid": vid, "at": _kid_clock})
	while _text_q.size() > (2 if kid() else 3):
		_text_q.pop_front()
	if _text_t <= 0.0:
		_next_text()


func _next_text() -> void:
	if _text_q.is_empty():
		return
	if _sign_t > 0.0:                    # the scene-name banner has the top of the screen for its three seconds
		_text_t = _sign_t + 0.1
		return
	var it: Dictionary = _text_q.pop_front()
	while kid() and _kid_clock - float(it.get("at", _kid_clock)) > 2.6 and not _text_q.is_empty():
		it = _text_q.pop_front()                  # (it waited too long: what it was about is over)
	_text_t = float(it.dur) + 0.35
	if String(it.get("vid", "")) != "":
		Snd.voice(String(it.vid))
	if kid():
		_kid_line(it)
	elif it.kind == "bubble" and companion != null and companion.visible:
		companion.say(String(it.text), float(it.dur))
	else:
		_show_banner(String(it.text), float(it.dur))


func _tick_text(delta: float) -> void:
	if _text_t > 0.0:
		_text_t -= delta
		if _text_t <= 0.0:
			_text_t = 0.0
			_next_text()


func _banner(text: String, vid := "") -> void:
	_enqueue_text("banner", text, 2.9, vid)


func say_queued(text: String, dur := 4.0, vid := "") -> void:
	_enqueue_text("bubble", text, dur, vid)


func _show_banner(text: String, dur: float) -> void:
	if is_instance_valid(_last_banner):
		_last_banner.queue_free()
	var l := _label(text, 38)
	_last_banner = l
	var view := get_viewport_rect().size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", Color("ffe9a8"))
	l.add_theme_font_size_override("font_size", 32)
	var soft := StyleBoxFlat.new()                      # Q49-6: a soft half-dark ground under the words
	soft.bg_color = Color(0.03, 0.07, 0.10, 0.62)
	soft.set_corner_radius_all(24)
	soft.shadow_color = Color(0.03, 0.07, 0.10, 0.30)
	soft.shadow_size = 12
	soft.content_margin_left = 28
	soft.content_margin_right = 28
	soft.content_margin_top = 6
	soft.content_margin_bottom = 8
	l.add_theme_stylebox_override("normal", soft)
	l.reset_size()
	var wrap := view.x * (0.64 if v6 != null else 0.8)       # Q136: a long line takes two lines in V6 levels
	if l.size.x > wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(wrap, 0)     # (without it the label keeps the width of the unwrapped line)
		l.size = Vector2(wrap, 0)
	l.position = Vector2((view.x - l.size.x) * 0.5, -90)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", _line_top(view), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(dur - 0.5, 0.5))
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


## where a line of words stands: in V6 levels under the goal chip (Q136), elsewhere where it always was
func _line_top(view: Vector2) -> float:
	return 182.0 * UI.fit(view) if v6 != null else 160.0


func _count_dew() -> void:
	dew_total = get_tree().get_nodes_in_group("dew").size()


## A pickup that appears during play (the keeper's heart).
func add_pickup_at(kind: String, at: Vector2) -> void:
	var pn := Props.make({"type": "pickup", "kind": kind, "x": at.x, "y": at.y}, self)
	if pn != null:
		add_child(pn)


func add_pickup(kind: String, at: Vector2, n_arrows := 4) -> void:
	Snd.play("heart" if kind == "heart" else "coin", -3.0)
	if kind == "arrows":                      # TASK_37 row 2: a pack of arrows into the quiver
		hero.ammo += float(n_arrows)
		ammo_flash = 0.8
		_float_text("+" + _fa(n_arrows) + " " + Strings.t("shop_unit_arrows"), at)
		_puff(at, 6)
		return
	if kind == "wedge" or kind == "rope":     # Q141: a spare wedge / rope of the grandfather (side path), into his pack
		Inventory.add_supply(kind, 1)
		_float_text("+" + _fa(1) + " " + Strings.t("supply_" + kind), at)
		_puff(at, 6)
		return
	if kind == "heart":
		hearts_got += 1
		if not heal(2):                       # TASK_37 row 1: a heart heals first; at full health it is a life for later
			Economy.add_heart(1)
	else:
		coins_got += 1
		Economy.add_coins(1)
	_puff(at, 6)
	_refresh_counters()


func _refresh_counters() -> void:
	if hud != null:
		hud.hud_coins.text = _fa(Economy.coins())


func cage_freed() -> void:
	Snd.play("free")
	freed_cages += 1
	clockets += 1
	hud_cages.text = _fa(freed_cages) + "/" + _fa(CAGES.size())


func finish() -> void:
	if _finished:
		return
	_finished = true
	Snd.play("gate")
	hero.control = null
	hero.velocity.x = 0.0
	if Flow.level != "":
		# started from the menus: keep the progress and show the designed result screen
		var got_before := Flow.stars(level_id)
		var res := Economy.on_finish({"level_id": level_id, "part": "a" if level_id.ends_with("_a") else "b", "dew": dew - dew_hidden, "dew_extra": dew_hidden, "dew_total": maxi(dew_total, dew - dew_hidden), "clockets": clockets, "deaths": Economy.deaths()})
		var shown := int(res.stars)            # the stars of the economy rules (they also decide the rewards)
		Flow.complete(level_id, shown, dew)
		await get_tree().create_timer(0.8).timeout
		if level_id == "ch01_l2_b" and companion != null and companion.stage < 2:
			await get_tree().create_timer(0.7).timeout
			companion.evolve(2)                             # V6: the free gift of the end of level 2
			_banner(Strings.t("l2b_say_pilo_grew"))
			await get_tree().create_timer(2.6).timeout
		if v6 != null and level_id.ends_with("_b"):
			var cards := Cards.open(self, level_id.trim_suffix("_b"), "out")
			if cards != null:
				await cards.done
		var chapter_end: bool = level_id == "ch01_l8_b"
		if chapter_end:                                      # TASK_51: the two map keys of chapter 2
			Economy.state["map_keys"] = maxi(2, int(Economy.state.get("map_keys", 0)))
			Inventory.grant_bow(2)                           # Q166: the chapter's reward (saves)
		if chapter_end and OS.get_environment("NO_CHAPTER_END") == "":
			var ce := ChapterEnd.new()
			add_child(ce)
			await ce.done
		var screen := ResultScreen.new()
		screen.chapter_end = chapter_end
		screen.level_id = level_id
		screen.stars = shown
		screen.dew = dew
		screen.coins = int(res.coins)
		screen.diamonds = int(res.diamonds)
		screen.repeat = bool(res.repeat)
		screen.new_stars = shown > got_before
		add_child(screen)
		return
	var view := get_viewport_rect().size
	var panel := ResultPanel.new()
	panel.dew = dew
	panel.stars = STARS
	panel.cages = freed_cages
	panel.cages_total = CAGES.size()
	panel.egg = egg_found
	panel.size = view
	for c in get_children():
		if c is CanvasLayer and c.layer == 20:
			c.add_child(panel)


# ---------------------------------------------------------------- V6 levels (TASK_44 / TASK_45)
var _v6_given: Array = []
var _cloak_t := 0.0


## TASK_49: the second companion, when he has it (✦ changes)
var second: Companion = null            ## step 132 (Q180 row 2): the second animal beside him (Verdlin, where the part has it)


func _second_companion() -> void:
	if companion.trail:
		if not AuxMate.needs_second(data):
			return
		for other in data.get("companions", []):
			if String(other) != companion.kind_id and String(other) != String(data.get("hatch", "")) and Inventory.has_companion(String(other)):
				walk_along(String(other))
		return
	for other in data.get("companions", []):
		if String(other) != companion.kind_id and String(other) != String(data.get("hatch", "")) and Inventory.has_companion(String(other)) \
				and not companion.others.has(String(other)):
			companion.others.append(String(other))


## step 132: another animal goes with him from now on (from `at`: the egg it came out of; else beside him)
func walk_along(id: String, at := Vector2.INF) -> void:
	if second != null:
		return
	second = Companion.new()
	second.kind_id = id
	second.hero = hero
	second.level = self
	second.trail = true
	second.lag = 205.0
	add_child(second)
	if at != Vector2.INF:
		second.enter_at(at)


## Q171: the group chosen (and what was bought) in the preparation window takes its places: the aux companion, a companion just
## woken, the helper at the arena's gate, an optional helper's golden path
func _v6_group() -> void:
	if companion != null:
		_second_companion()
	if AuxMate.of(self) == null:
		AuxMate.attach(self)                      # TASK_46 (H10): the bought aux companion in its slot follows the hero
	for g in ["v6_arena_gate", "v6_golden"]:
		get_tree().call_group(g, "refresh")


func _v6_setup() -> void:
	if data.has("party"):
		var party: Party = PartyCall.new() if String(data.get("party_model", "")) == "call" else Party.new()      # step 129 (Q174)
		party.level = self
		add_child(party)
		v6.party = party
	var hud6 := V6Hud.new()
	hud6.level = self
	hud6.st = v6
	add_child(hud6)
	v6.set_meta("hud", hud6)
	V6.kid = kid()
	var x := Pieces.take_resume(level_id)
	if x != INF:                              # back from the past: from where he was stopped
		for f in data.get("resume_flags", []):
			if float(f.x) < x:
				v6.set_flag(String(f.flag))
		var y := floor_below(x, -2000.0)
		hero.global_position = Vector2(x, (y if y < 1e8 else hero.global_position.y) - 2.0)
		cam.call("snap")
	var real := (Flow.level != "" or OS.get_environment("STORY") != "") and OS.get_environment("NO_INTRO") == ""
	if real:
		_v6_intro.call_deferred(x != INF)
	else:
		_v6_group()
		if data.has("gift"):
			_v6_gift.call_deferred()


## S3 (the preparation window, before every part: Q171), then the story cards (entry before A, middle before B). Not on a trip to the
## past for a missing work, nor when he comes back from it ("resumed").
func _v6_intro(resumed := false) -> void:
	var pair := level_id.trim_suffix("_a").trim_suffix("_b")
	var part := "in" if level_id.ends_with("_a") else "mid"
	if Pieces.back().is_empty() and not resumed:
		var prep := PrepWindow.new()
		prep.level_id = level_id
		add_child(prep)
		var go: bool = await prep.closed
		if not go:
			Flow.go(get_tree(), Flow.MAP)
			return
	_v6_group()
	var c := Cards.open(self, pair, part, "story_%s_given" % pair if not _v6_given.is_empty() and part == "in" else "")
	if data.has("gift"):
		if c != null:
			await c.done
		_v6_gift()


## TASK_48 (L5-A): the entry card's gift - the elder cub's evolution 2 ("gift": {"companion", "stage", "say"}), shown growing here
func _v6_gift() -> void:
	var g: Dictionary = data.gift
	if not Inventory.gift_stage(String(g.companion), int(g.stage)) and (companion == null or int(companion.stage) >= int(g.stage)):
		return
	if companion != null and String(companion.get("kind_id")) == String(g.companion):
		companion.evolve(int(g.stage))
	if g.has("say"):
		say_queued(Strings.t(String(g.say)), 3.4, String(g.say))


## after a trip to the past: once everything the later part needs is done, offer the way back (V6_03 §3.4 step 3)
func _v6_flag(_flag: String) -> void:
	var back := Pieces.back()
	if back.is_empty() or _return_offered or not Pieces.missing(String(back.level)).is_empty():
		return
	_return_offered = true
	var layer := CanvasLayer.new()
	layer.layer = 24
	layer.add_to_group("return_button")
	add_child(layer)
	var view := get_viewport_rect().size
	var b := Cards.button(layer, Strings.t("trace_back"), Vector2(view.x * 0.5 - 180.0, 150.0), Vector2(360.0, 72.0), Color("2f7d4f"))
	b.pressed.connect(return_to_future)


func return_to_future() -> void:
	var back := Pieces.back()
	if back.is_empty():
		return
	Pieces.clear_back()
	Pieces.set_resume(String(back.level), float(back.x))
	Flow.play(get_tree(), String(back.level))


## the arena was lost: the hero has no hearts (the death window / the save point, as everywhere)
func arena_lost() -> void:
	health = 0
	_defeat("down")


## TASK_51 (L8-A): sent back a few steps (a woken Antlet): the screen dims and comes back, so the move is never a jump cut
## (rule 16)
func fade_blink() -> void:
	var top := CanvasLayer.new()
	top.layer = 30
	add_child(top)
	var veil := ColorRect.new()
	veil.color = Color("101c36")
	veil.size = get_viewport().get_visible_rect().size
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(veil)
	var tw := top.create_tween()
	tw.tween_property(veil, "modulate:a", 0.0, 0.55)
	tw.tween_callback(top.queue_free)


## level 2 on: a bush hides whoever the player is steering while they go slowly inside it
func _v6_hide() -> void:
	var who: HeroBody = v6.actor()
	var in_bush := false
	for b in get_tree().get_nodes_in_group("l1_bush"):
		if b.call("inside", who.global_position):
			in_bush = true
			break
	var spread := false
	if hero.cloak:                                   # the old world's cloak (§5): it folds as he moves (as in level 1)
		_cloak_t += get_process_delta_time()
		var still := absf(hero.velocity.x) < 40.0 and hero.is_on_floor()
		if (not still and _cloak_t > 0.5) or hero.velocity.y < -200.0 or absf(hero.velocity.x) > 70.0 or who != hero:
			hero.cloak = false
		spread = hero.cloak and _cloak_t > 0.45 and still
	else:
		_cloak_t = 0.0
	who.unseen = (in_bush and absf(who.velocity.x) < 230.0 and who.is_on_floor()) or (spread and who == hero)


# ---------------------------------------------------------------- level 1 (TASK_24)
func _l1_setup() -> void:
	l1 = {"carry": "", "egg": false, "nest": 0, "berries": 0, "house": 0, "points": 0}
	_carry_icon = Sprite2D.new()
	_carry_icon.z_index = 12
	_carry_icon.visible = false
	hero.add_child(_carry_icon)
	l1_goal(String(data.get("goal_start", "")))


## The small goal chip (icon-less: a few words) under the pause button. TASK_24 fix 1: there is no separate goal card any more.
func l1_goal(key: String) -> void:
	if key == "" or _goal_label == null:
		return
	_goal_key = key
	if hints != null:
		hints.on_goal(key)
	_goal_label.text = Strings.t(key)
	var steps: Array = GOAL_STEPS["b" if level_id.ends_with("_b") else "a"]
	var at := steps.find(key)
	_goal_count.text = _fa(at + 1) + "/" + _fa(steps.size())
	if key == "b_goal_light":
		_goal_count.text = _fa(int(l1.get("points", 0))) + "/" + _fa(light_total())      # TASK_33 row 5: the counter = the real points of light
	_goal_count.get_parent().visible = at >= 0
	_goal_icon.texture = V4.tex("goal_run" if key in ["a_goal_escape", "b_goal_gate"] else ("goal_pilo" if level_id.ends_with("_b") else "goal_egg"))
	_goal_chip.visible = true
	_goal_chip.modulate.a = 1.0
	_place_goal_chip()
	var tw := create_tween()
	_goal_chip.scale = Vector2.ONE * CHIP_S * 1.25
	tw.tween_property(_goal_chip, "scale", Vector2.ONE * CHIP_S, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## TASK_34 row 5: the chip as wide as its words (never cut: a long goal gets a smaller font), the gears of the plate whole (the words
## and the counter stay inside the blue, clear of the corner gears), centred under the progress bar with a gap, never over it.
const CHIP_S := 0.55                    ## the chip is built at the plate's own size (151 px high) and drawn at this scale: 9-slice whole


func _place_goal_chip() -> void:
	var vw := get_viewport_rect().size.x
	_goal_label.add_theme_font_size_override("font_size", 44)
	_goal_chip.reset_size()
	var size_now := 44
	var max_w := vw * 0.52
	if hud != null and hud.has_method("progress_rect"):        # Q107/Q87: the chip never reaches over the third heart (the hearts' frame ends left of it)
		var hr: Rect2 = hud._rect("hearts_frame")
		max_w = minf(max_w, 2.0 * (hud.progress_rect().get_center().x - hr.end.x - 10.0))
	while _goal_chip.get_combined_minimum_size().x * CHIP_S > max_w and size_now > 24:
		size_now -= 1
		_goal_label.add_theme_font_size_override("font_size", size_now)
	_goal_chip.size = _goal_chip.get_combined_minimum_size()
	_goal_chip.scale = Vector2(CHIP_S, CHIP_S)
	var top := 56.0
	var cx := vw * 0.5
	if hud != null and hud.has_method("progress_rect"):
		var pr: Rect2 = hud.progress_rect()
		top = pr.end.y + 6.0
		cx = pr.get_center().x
	_goal_chip.pivot_offset = _goal_chip.size * 0.5          # it scales about its centre: the centre is put under the bar's centre
	_goal_chip.position = (Vector2(cx, top + _goal_chip.size.y * CHIP_S * 0.5) - _goal_chip.pivot_offset).round()
	_place_light_chip()


## the small counter of the points of light: under the right end of the goal chip, drawn at 0.62
func _place_light_chip() -> void:
	if _light_chip == null:
		return
	_light_count.text = "✦ " + _fa(int(l1.get("points", 0))) + "/" + _fa(light_total())
	var held := int(l1.get("berries_held", 0))
	_berry_icon.visible = held > 0 or int(l1.get("berries", 0)) > 0
	_berry_count.visible = _berry_icon.visible
	_berry_count.text = _fa(held)
	if _key_count != null:                             # TASK_40 row 6: the two keys of the cage, 0/2 .. 2/2
		_key_count.text = _fa(int(l1.get("keys", 0))) + "/" + _fa(2)
	_light_chip.reset_size()
	_light_chip.size = _light_chip.get_combined_minimum_size()
	_light_chip.pivot_offset = Vector2(_light_chip.size.x, 0.0)
	var right := _goal_chip.position.x + _goal_chip.pivot_offset.x + _goal_chip.size.x * CHIP_S * 0.5
	var bottom := _goal_chip.position.y + _goal_chip.pivot_offset.y + _goal_chip.size.y * CHIP_S * 0.5
	_light_chip.position = Vector2(right - _light_chip.size.x, bottom + 2.0).round()
	_light_chip.visible = _goal_chip.visible


func _build_goal_chip(layer: CanvasLayer) -> void:
	_goal_chip = PanelContainer.new()
	var sb := StyleBoxTexture.new()                 # the brass-and-blue plate of the V4 kit
	sb.texture = V4.tex("plate_wide")
	sb.texture_margin_left = 92                    # the corner gear clusters (~88 x 75 px) must lie wholly in the corner cells (not stretched)
	sb.texture_margin_right = 92
	sb.texture_margin_top = 75
	sb.texture_margin_bottom = 75
	sb.content_margin_left = 100                   # clear of the corner gears
	sb.content_margin_right = 100
	sb.content_margin_top = 30
	sb.content_margin_bottom = 30
	_goal_chip.add_theme_stylebox_override("panel", sb)
	_goal_label = Label.new()
	_goal_label.add_theme_font_size_override("font_size", 44)
	_goal_label.add_theme_color_override("font_color", Color("fff6dc"))
	_goal_label.add_theme_constant_override("outline_size", 9)
	_goal_label.add_theme_color_override("font_outline_color", Color("2a1d12"))
	GameFont.style(_goal_label, "body")
	# the permanent goal marker (TASK_28 ب-3): step count, the words, the picture of the goal
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_chip.add_child(row)
	_goal_count = Label.new()
	_goal_count.add_theme_font_size_override("font_size", 38)
	_goal_count.add_theme_color_override("font_color", Color("ffd76a"))
	GameFont.style(_goal_count, "body")
	_goal_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_goal_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cbox := PanelContainer.new()               # the counter in its own little glass box
	var cs := StyleBoxTexture.new()
	cs.texture = V4.tex("plate_s")
	cs.texture_margin_left = 40
	cs.texture_margin_right = 40
	cs.texture_margin_top = 30
	cs.texture_margin_bottom = 30
	cs.content_margin_left = 30
	cs.content_margin_right = 30
	cs.content_margin_top = 8
	cs.content_margin_bottom = 12
	cbox.add_theme_stylebox_override("panel", cs)
	cbox.custom_minimum_size = Vector2(150, 92)
	cbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cbox.add_child(_goal_count)
	row.add_child(cbox)
	_goal_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_goal_label)
	_goal_icon = TextureRect.new()
	_goal_icon.custom_minimum_size = Vector2(84, 84)
	_goal_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_goal_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_goal_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	row.add_child(_goal_icon)
	_goal_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goal_chip.visible = false
	layer.add_child(_goal_chip)
	if level_id.ends_with("_b"):                       # Q87-4: the points of light stay counted in a small chip to the end of the level
		_light_chip = PanelContainer.new()
		var ls := StyleBoxTexture.new()
		ls.texture = V4.tex("plate_s")
		ls.texture_margin_left = 40
		ls.texture_margin_right = 40
		ls.texture_margin_top = 30
		ls.texture_margin_bottom = 30
		ls.content_margin_left = 34
		ls.content_margin_right = 34
		ls.content_margin_top = 4
		ls.content_margin_bottom = 8
		_light_chip.add_theme_stylebox_override("panel", ls)
		_light_count = Label.new()
		_light_count.add_theme_font_size_override("font_size", 40)
		_light_count.add_theme_color_override("font_color", Color("ffd76a"))
		_light_count.add_theme_constant_override("outline_size", 7)
		_light_count.add_theme_color_override("font_outline_color", Color("2a1d12"))
		GameFont.style(_light_count, "body")
		var row2 := HBoxContainer.new()                # TASK_37 row 3: + the light berries in his pouch
		row2.add_theme_constant_override("separation", 10)
		_light_chip.add_child(row2)
		row2.add_child(_light_count)
		_berry_icon = TextureRect.new()
		_berry_icon.texture = L1.tex("berry_blue")
		_berry_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_berry_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_berry_icon.custom_minimum_size = Vector2(44, 44)
		_berry_icon.visible = false
		row2.add_child(_berry_icon)
		_berry_count = Label.new()
		_berry_count.add_theme_font_size_override("font_size", 40)
		_berry_count.add_theme_color_override("font_color", Color("bfe6ff"))
		_berry_count.add_theme_constant_override("outline_size", 7)
		_berry_count.add_theme_color_override("font_outline_color", Color("2a1d12"))
		GameFont.style(_berry_count, "body")
		_berry_count.visible = false
		row2.add_child(_berry_count)
		var kic := TextureRect.new()                   # TASK_40 row 6: the cage's two keys (the V5-15 key icon)
		kic.texture = L1K.uw("key_icon")
		kic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		kic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		kic.custom_minimum_size = Vector2(48, 48)
		row2.add_child(kic)
		_key_count = Label.new()
		_key_count.add_theme_font_size_override("font_size", 40)
		_key_count.add_theme_color_override("font_color", Color("ffd76a"))
		_key_count.add_theme_constant_override("outline_size", 7)
		_key_count.add_theme_color_override("font_outline_color", Color("2a1d12"))
		GameFont.style(_key_count, "body")
		row2.add_child(_key_count)
		_light_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_light_chip.scale = Vector2(0.62, 0.62)
		_light_chip.visible = false
		layer.add_child(_light_chip)


## The pause menu's green flag: show the goal again (a short pulse of the chip, not a card).
func l1_show_goal() -> void:
	if _goal_chip == null:
		return
	_goal_chip.visible = true
	_place_goal_chip()
	var tw := create_tween()
	_goal_chip.scale = Vector2.ONE * CHIP_S * 1.5
	tw.tween_property(_goal_chip, "scale", Vector2.ONE * CHIP_S, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner(_goal_label.text)


## TASK_28 ب-3: the name of a scene on a ribbon when the hero walks into it
func _scene_sign() -> void:
	if int(data.get("level_id", 0)) != 1:
		return                                  # (these names belong to level 1's scenes; the later parts only borrow its paintings)
	var zones: Array = data.get("zones", [])
	var here := ""
	for z in zones:
		if hero.global_position.x >= float(z[0]):
			here = String(z[1])
	if here == "" or here == String(l1.get("scene", "")):
		return
	for c in get_children():                       # the first sign waits for the count to be over
		if c is Countdown or c is GoalCard:
			return
	l1["scene"] = here
	var key := "scene_" + here
	if Strings.t(key) == key or hud == null:
		return
	if is_instance_valid(_sign_holder):
		_sign_holder.queue_free()
	var holder := Control.new()
	_sign_holder = holder
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.get_parent().add_child(holder)
	var view := get_viewport_rect().size
	# TASK_30 row 8: a flat 3-slice banner high in the scene (never on the hero); it fades after about three seconds
	V4.banner(holder, Strings.t(key), Vector2(view.x * 0.5, view.y * 0.225), view.y * 0.14, 36)
	_sign_t = 3.0
	holder.modulate.a = 0.0
	var tw := holder.create_tween()
	tw.tween_property(holder, "modulate:a", 1.0, 0.35)
	tw.tween_interval(2.2)
	tw.tween_property(holder, "modulate:a", 0.0, 0.5)
	tw.tween_callback(holder.queue_free)


var _sign_holder: Control
var _sign_t := 0.0                      ## seconds the scene-name banner is still on screen (text banners sit lower meanwhile)


## Q83: the scene-name banner and the line of words never lie on a branch, the house (and its knots), the nest or the cage, nor on the hero:
## each slides to the first free height (the HUD is drawn in screen pixels; the props' painted rectangles are taken to the screen).
var _avoid: Array = []
var _dodge_t := 0.0
var _sign_dy := 0.0
var _sign_dx := 0.0
var _line_y := -1.0
var _line_x := 0.0


func _avoid_rects() -> Array:
	if _avoid.is_empty():
		for c in get_children():
			if c is L1.Branch or c is L1.Nest or c is L1B.House or c is L1B.HouseKnot or c is L1B.Cage:
				_avoid.append(c)
	var ct := get_viewport().get_canvas_transform()
	var out: Array = []
	for n in _avoid:
		if not is_instance_valid(n) or not (n as CanvasItem).is_visible_in_tree():
			continue
		var skip: Array = n.get("_leaves") if n.get("_leaves") is Array else []      # (the knot's gust of loose leaves is not the thing)
		for sp in n.find_children("*", "Sprite2D", true, false):
			var spr := sp as Sprite2D
			if not spr.is_visible_in_tree() or spr.texture == null or spr.modulate.a < 0.3 or skip.has(spr) or spr.material is CanvasItemMaterial:
				continue
			var g: Rect2 = ct * (spr.get_global_transform() * spr.get_rect())
			if g.size.x < 40.0 or g.size.y < 24.0 or g.size.y > get_viewport_rect().size.y * 0.6:
				continue                              # (a thin pole or rope, standing through the whole picture, is no place to avoid)
			out.append(g.grow(-12.0))
	if _light_chip != null and _light_chip.visible:
		out.append(Rect2(_light_chip.position + Vector2(_light_chip.size.x * (1.0 - 0.62), 0.0), _light_chip.size * 0.62).grow(8.0))
	if hero != null:
		var hp: Vector2 = ct * hero.global_position
		out.append(Rect2(hp.x - 70.0, hp.y - 215.0, 140.0, 225.0))
	if hud != null and hud.has_method("air_rect"):          # TASK_40 row 1: nor on the brass air gauge and its bubbles (in the water)
		var ar: Rect2 = hud.call("air_rect")
		if ar.size.x > 0.0:
			out.append(ar)
	return out


## of the heights `ys` (screen y of the box's top), the first at which a box of `size` centred on x `cx` is free - or, if none is, the one
## it covers least of (an earlier height wins a tie: the words stay where they belong when they can)
static func _free_spot(rects: Array, size: Vector2, spots: Array) -> Vector2:
	var best: Vector2 = spots[0]
	var best_a := INF
	for sp in spots:
		var box := Rect2(sp.x - size.x * 0.5, sp.y, size.x, size.y)
		var a := 0.0
		for r in rects:
			var c: Rect2 = box.intersection(r)
			a += c.get_area()
		if a <= 0.0:
			return sp
		if a < best_a - 1.0:
			best_a = a
			best = sp
	return best


func _dodge_words(delta: float) -> void:
	_dodge_t -= delta
	var view := get_viewport_rect().size
	var need := (is_instance_valid(_sign_holder) and _sign_holder.get_child_count() > 0) or is_instance_valid(_last_banner)
	if not need:
		_sign_dy = 0.0
		_sign_dx = 0.0
		_line_y = -1.0
		return
	if _dodge_t <= 0.0:
		_dodge_t = 0.15
		var rects := _avoid_rects()
		if is_instance_valid(_sign_holder) and _sign_holder.get_child_count() > 0:
			var b: Control = _sign_holder.get_child(0)
			var base := b.position.y
			var cx := b.position.x + b.size.x * 0.5
			var lx := maxf(b.size.x * 0.5 + 20.0, view.x * 0.3)              # (the left third: the right one holds the buttons)
			var spots: Array = [Vector2(cx, base), Vector2(lx, base), Vector2(cx, base + view.y * 0.13), Vector2(lx, base + view.y * 0.13),
				Vector2(cx, base + view.y * 0.27), Vector2(cx, base + view.y * 0.40)]
			var got := _free_spot(rects, b.size, spots)
			_sign_dy = got.y - base
			_sign_dx = got.x - cx
		if is_instance_valid(_last_banner) and float(_last_banner.get_meta("age", 0.0)) > 0.4:
			if is_instance_valid(_sign_holder) and _sign_holder.get_child_count() > 0:      # nor on the scene banner
				var sb: Control = _sign_holder.get_child(0)
				rects.append(Rect2(sb.position + Vector2(_sign_dx, _sign_dy), sb.size))
			var lw := _last_banner.size
			var llx := maxf(lw.x * 0.5 + 20.0, view.x * 0.3)
			var top := _line_top(view)
			var spots2: Array = [Vector2(view.x * 0.5, top), Vector2(llx, top), Vector2(view.x * 0.5, view.y * 0.36), Vector2(llx, view.y * 0.36),
				Vector2(view.x * 0.5, view.y * 0.5), Vector2(view.x * 0.5, view.y * 0.64)]
			var g2 := _free_spot(rects, lw, spots2)
			_line_y = g2.y
			_line_x = g2.x - lw.x * 0.5
	if is_instance_valid(_sign_holder):
		_sign_holder.position = _sign_holder.position.lerp(Vector2(_sign_dx, _sign_dy), minf(1.0, delta * 8.0))
	if is_instance_valid(_last_banner):
		_last_banner.set_meta("age", float(_last_banner.get_meta("age", 0.0)) + delta)
		if _line_y >= 0.0 and float(_last_banner.get_meta("age", 0.0)) > 0.4:
			_last_banner.position = _last_banner.position.lerp(Vector2(_line_x, _line_y), minf(1.0, delta * 8.0))


## Q159: no spoken line or banner lies on the small map of a hub level ("hubmap"): it moves to the right of it.
func off_hub_map(box: Control) -> void:
	var h6: Variant = v6.get_meta("hud") if v6 != null and v6.has_meta("hud") else null
	if h6 == null:
		return
	var m: Rect2 = h6.call("map_rect")
	if m.size.x <= 0.0 or not box.get_global_rect().intersects(m.grow(6.0)):
		return
	box.position.x = m.end.x + 10.0
	var right := box.get_viewport_rect().size.x - 8.0
	if box.position.x + box.size.x > right:                     # too wide to stand beside it: above it
		box.position = Vector2(maxf(8.0, right - box.size.x), m.position.y - box.size.y - 10.0)


func _l1_tick(delta: float) -> void:
	_sign_t = maxf(0.0, _sign_t - delta)
	_scene_sign()
	_dodge_words(delta)
	# hiding: crouching slowly inside a bush, or under the spread cloak (it needs 0.45 s of stillness; a move folds it)
	var still := absf(hero.velocity.x) < 40.0 and hero.is_on_floor()
	if hero.cloak:
		l1["cloak_t"] = float(l1.get("cloak_t", 0.0)) + delta
		if not still and float(l1.cloak_t) > 0.5 or hero.velocity.y < -200.0 or _rescuing:
			hero.cloak = false
		if absf(hero.velocity.x) > 70.0:
			hero.cloak = false
	else:
		l1["cloak_t"] = 0.0
	var in_bush := false
	for b in get_tree().get_nodes_in_group("l1_bush"):
		if b.call("inside", hero.global_position):
			in_bush = true
			break
	hero.unseen = not _rescuing and ((in_bush and absf(hero.velocity.x) < 230.0 and hero.is_on_floor()) or (hero.cloak and float(l1.cloak_t) > 0.45 and still))
	_safe_t -= delta
	if _safe_t <= 0.0 and hero.is_on_floor() and not hero.swimming and not hero.climbing and not _rescuing and hero.global_position.y < BOTTOM - 400.0:
		_safe_t = 0.2
		_safe.append(hero.global_position)
		if _safe.size() > 14:
			_safe.pop_front()
	# the carried piece shows above the hero
	if _carry_icon != null:
		var c := String(l1.get("carry", ""))
		_carry_icon.visible = c != ""
		if c != "":
			_carry_icon.position = Vector2(hero.facing * 30.0, -78.0 + sin(Time.get_ticks_msec() * 0.006) * 2.0)      # TASK_31 row 6: in both arms in front of the chest (not above the head)


func l1_carry_changed() -> void:
	var c := String(l1.get("carry", ""))
	if c == "":
		return
	var names := {"sticks": "sticks", "moss": "moss", "leaves": "leaves", "roof": "roof"}
	var t := L1.tex(String(names.get(c, "sticks")))
	_carry_icon.texture = t
	if t != null:
		var k := 62.0 / float(t.get_height())
		_carry_icon.scale = Vector2(k, k)
		_carry_icon.offset = Vector2.ZERO
	_banner(Strings.t("a_line_item" if level_id.ends_with("_a") else "b_line_item"))


## A fall, a catch by a guard or the smoke: the rescue bubble (RescueBubble) floats the hero to the last safe place.
var rescue_kind := ""
func rescue(kind: String) -> void:
	if _rescuing or _finished or hero == null or hero.frozen:
		return
	if kind in ["smoke", "chase"] and not _defeated:     # TASK_37 row 1: the smoke (and its guard) that reach him take a heart
		hits_by[kind] = int(hits_by.get(kind, 0)) + 1
		_lose(2)
		Snd.play("hurt")
		if health <= 0:
			_defeat(kind)                 # (his knees first; then this same carry back, with full hearts)
			return
	_rescuing = true
	rescue_kind = kind
	var target: Vector2
	var cp: Array = CHECKPOINTS[_checkpoint]
	target = Vector2(float(cp[0]), float(cp[1]))
	if kind == "chase" and l1.has("chase_respawn"):
		target = l1["chase_respawn"]
	elif l1.has("cp_override"):
		target = l1["cp_override"]
	elif kind == "chase" and l1.has("chase_respawn"):
		target = l1["chase_respawn"]                # the smoke guard caught him: back at the start of the garden (the egg stays in his arms)
	elif kind == "fall" and _safe.size() > 3:
		target = _safe[maxi(0, _safe.size() - 12)]
	target.y = snap_y(target.x, target.y) if target.y < BOTTOM else target.y
	if kind == "air":                          # out of breath: the bubble only lifts him to the surface, nothing is repeated
		target = Vector2(hero.global_position.x, hero.surface_y + 75.0)
	if hero.vine:
		hero.vine.call("let_go")
		hero.vine = null
	hero.climb_x = INF
	hero.cloak = false
	hero.unseen = false
	var b := RescueBubble.new()
	b.level = self
	b.hero = hero
	b.target = target
	b.kind = kind
	add_child(b)


func on_rescue_done(kind: String) -> void:
	_rescuing = false
	_safe.clear()
	for g in get_tree().get_nodes_in_group("l1_guard"):
		g.call("reset")
	if kind == "smoke" or kind == "caught":
		for w in get_tree().get_nodes_in_group("l1_smoke"):
			if bool(l1.get("egg", false)) and kind == "caught":
				continue
			w.call("reset")
			if bool(l1.get("egg", false)):
				w.call("start")


func on_egg_taken() -> void:
	l1["egg"] = true
	l1["cp_override"] = hero.global_position + Vector2(-60, 0)
	for w in get_tree().get_nodes_in_group("l1_smoke"):
		w.call("start")
	_banner(Strings.t("a_line_alarm"))
	l1_goal("a_goal_escape")
	cam.call("shake", 6.0)
	Snd.play("gate", -4.0)


func on_nest_stage(n: int) -> void:
	l1["nest"] = n
	if n >= 4:
		l1.erase("cp_override")
		Deeds.set_done("nest_built")
		deed_done("nest_built")
		hero.pose = "joy" if rig.who == "grandfather" else ""
		l1_goal("a_goal_done")
		_banner(Strings.t("a_line_nest_done"))
		await get_tree().create_timer(2.2).timeout
		if hero.pose == "joy":
			hero.pose = ""
		l1_finale()                                              # Q79: the goal bar says it is done, then on to the end and the result
	else:
		_banner(Strings.t("a_line_nest_stage"))
		if n == 3:
			l1_goal("a_goal_nest")


## The points of light the level really has (the counter of the first goal counts them).
func light_total() -> int:
	var n := 0
	for pd in PROPS:
		if String(pd.type) == "l1_light":
			n += 1
	return n


## TASK_40 row 3: does this level have the hollow log with the blade (and is the blade still there)?
func _has_blade_log() -> bool:
	for pd in PROPS:
		if String(pd.type) == "l1_hollowlog":
			return true
	return false


func on_light_point(_p: Node) -> void:
	_place_light_chip()
	if _goal_key != "b_goal_light":
		return                              # Q83: the later points lie in later scenes: they never pull the goal back
	if int(l1.get("points", 0)) >= light_total():
		l1_goal("b_goal_food")
	else:
		l1_goal("b_goal_light")


func on_puzzle_step(step: String) -> void:
	match step:
		"rope":
			_banner(Strings.t("b_line_rope"))
		"log":
			_banner(Strings.t("b_line_log"))
		"lamp":
			_banner(Strings.t("b_line_lamp"))
		"gate":
			l1["cage_gate"] = true
		"keeper":                                # TASK_38 row 9: the keeper turned to light: now the two locks
			l1_goal("b_goal_cage")
			_place_light_chip()
		"blade":                                 # TASK_40 row 3: the blade in his hand: the cut button is there
			_banner(Strings.t("b_line_blade_got"))
			if _goal_key == "b_goal_blade":
				l1_goal("b_goal_light")
		"pearl":                                 # TASK_40 row 2: the pearl in his hand: to the socket on the island
			_banner(Strings.t("a_line_pearl_got"))
			l1_goal("a_goal_lamps")
		"socket":
			_banner(Strings.t("a_line_socket_set"))
		"lamps":                                 # the keeper goes to the light: the egg is free
			_banner(Strings.t("a_line_keeper_lured"))
			l1_goal("a_goal_approach")


## TASK_38 row 9: in the cage cave the goal is the keeper first (while he stands in front of the cage), then the two locks
func _cage_goal() -> String:
	if get_tree().get_first_node_in_group("l1_keeper") != null and not bool(l1.get("keeper_freed", false)):
		return "b_goal_keeper"
	return "b_goal_cage"


## TASK_40 row 6: a key of the cage's two locks (slot 1 under water, slot 2 by the seed)
func on_cage_key(slot: int) -> void:
	l1["key%d" % slot] = true
	l1["keys"] = int(l1.get("keys", 0)) + 1
	var stale := Strings.t("b_line_need_keys").split("{n}")[0]
	_text_q = _text_q.filter(func(it): return not String(it.text).begins_with(stale))     # (an old "you have n of 2" line no longer holds)
	Snd.play("key")
	_banner(Strings.t("b_line_key").replace("{n}", _fa(int(l1.keys))))
	_place_light_chip()
	cam.call("shake", 2.0)


func on_pilo_freed(at: Vector2) -> void:
	pilo = L1B.Pilo.new()
	pilo.level = self
	pilo.hero = hero
	pilo.global_position = at
	add_child(pilo)
	pilo.set_mode("scared")
	l1["pilo"] = true
	l1["cp_override"] = hero.global_position
	l1.erase("cp_override")
	_banner(Strings.t("b_line_free"))
	l1_goal("b_goal_gate")
	cam.call("shake", 3.0)


## TASK_32: the end of level B. Arsam and Pilo walk off together towards the light (the game holds the control), the picture fades and the
## level is complete (the result screen shows the deed and Pilo as the companion).
func l1_finale() -> void:
	if _finished:
		return
	_banner(Strings.t("b_line_walk" if level_id.ends_with("_b") else "a_line_walk"))
	hero.facing = 1.0
	var fake := TouchControl.new()                       # (not in the tree: it never reads the fingers) - the walk is the game's
	fake.run = 0.55
	hero.control = fake
	var fl := CanvasLayer.new()
	fl.layer = 30
	var cr := ColorRect.new()
	cr.color = Color(0.96, 0.93, 0.8, 0.0)
	cr.size = Vector2(4000, 3000)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_child(cr)
	add_child(fl)
	await get_tree().create_timer(1.6).timeout
	var tw := create_tween()
	tw.tween_property(cr, "color:a", 1.0, 1.2)
	await tw.finished
	hero.control = null
	if level_id.ends_with("_b"):
		Deeds.set_done("pilo_freed")
	finish()
	await get_tree().create_timer(0.3).timeout
	var tw2 := create_tween()
	tw2.tween_property(cr, "color:a", 0.0, 0.8)
	tw2.tween_callback(fl.queue_free)


func on_berry(kind: String, at: Vector2) -> void:
	l1["berries"] = int(l1.get("berries", 0)) + 1
	add_pickup_fx(at)
	Snd.play("dew", -3.0)
	if level_id.ends_with("_b"):
		l1["berries_held"] = int(l1.get("berries_held", 0)) + 1     # TASK_37 row 3: in the pouch (for Pilo, after the cage)
		_place_light_chip()
		_place_light_chip.call_deferred()                          # (the chip's row takes its new size a frame later)
		_banner(Strings.t("b_line_eat"))
		if int(l1.berries) >= 3:
			l1_goal("b_goal_house")
	elif int(l1.berries) >= 2:
		Deeds.set_done("berries_stored")


## TASK_31 row 6: the place where the carried piece rides: in the arms, in front of the chest.
func l1_hand_pos() -> Vector2:
	# TASK_35 row 6: the REAL hand of the puppet (the piece flies to it / from it), not a fixed offset
	if rig != null and rig.get("rig") != null:
		var hb: Variant = (rig.rig as PartRig).bones.get("hand_n")
		if hb is Node2D:
			return (hb as Node2D).global_position
	return hero.global_position + Vector2(hero.facing * 30.0, -78.0)


## A piece flying in an arc from one place to another (the pick-up into the arms, the placing onto the nest/house): it lands with a small
## spring and a puff of dust/leaves. Nothing jumps: the whole path is seen.
func l1_fly_piece(kind: String, from: Vector2, to: Vector2, dur: float, h := 62.0, settle := true) -> void:
	var t := L1.tex(kind)
	var sp := Sprite2D.new()
	sp.texture = t
	sp.z_index = 12
	sp.position = from
	if t != null:
		var k := h / float(t.get_height())
		sp.scale = Vector2(k, k)
	add_child(sp)
	var tw := create_tween()
	tw.tween_method(func(f: float) -> void:
		sp.position = from.lerp(to, f) + Vector2(0, -50.0 * sin(f * PI)), 0.0, 1.0, dur)
	await tw.finished
	if not settle:
		sp.queue_free()
		return
	var base := sp.scale
	sp.scale = Vector2(base.x * 1.18, base.y * 0.78)
	var sq := create_tween()
	sq.tween_property(sp, "scale", base, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_puff(to + Vector2(0, 20), 6)
	await sq.finished
	sp.queue_free()


func add_pickup_fx(at: Vector2) -> void:
	_puff(at, 8)
	Snd.play("dew", -3.0)


func on_house_stage(n: int) -> void:
	l1["house"] = n
	if n >= 4:
		l1["house_done"] = true
		_banner(Strings.t("b_line_house_done"))
		l1_goal("b_goal_night")
	else:
		_banner(Strings.t("b_line_house_stage"))


func on_night() -> void:
	l1["night"] = true
	if pilo != null:
		pilo.set_mode("sleep")
	hero.control = null
	hero.pose = "ar_think"
	_banner(Strings.t("b_line_night"))
	await get_tree().create_timer(3.4).timeout
	hero.control = control
	hero.pose = ""
	l1["night_done"] = true
	if pilo != null:
		pilo.set_mode("follow")
	l1_goal(_cage_goal())


func on_train_ready() -> void:
	_banner(Strings.t("b_line_train"))


func on_train_touch(lamp: Node) -> void:
	hero.pose = "ar_tap"
	await get_tree().create_timer(0.9).timeout
	hero.pose = ""
	var home := pilo.global_position if pilo != null else hero.global_position
	for i in 3:
		if pilo != null:
			pilo.set_mode("try")
		await get_tree().create_timer(1.0).timeout
		if i < 2:
			if pilo != null:
				pilo.set_mode("fail")
			hero.pose = "ar_think"
			_banner(Strings.t("b_line_fail"))
			await get_tree().create_timer(1.5).timeout
			hero.pose = ""
	if pilo != null:
		pilo.set_mode("ok")
	lamp.call("set_lit", true)
	hero.pose = "ar_cheer"
	for l in get_tree().get_nodes_in_group("l1_ledge"):
		l.call("light")
	l1["trained"] = true
	_banner(Strings.t("b_line_ok"))
	l1_goal("b_goal_gate")
	cam.call("shake", 2.0)
	Snd.play("gate", -4.0)
	await get_tree().create_timer(2.2).timeout
	hero.pose = ""
	if pilo != null:
		pilo.set_mode("follow")


# ---------------------------------------------------------------- building (placeholders until the painted kit)

func _smooth(points: Array) -> PackedVector2Array:
	var pts: Array = []
	for q in points:
		pts.append(Vector2(q[0], q[1]))
	var out := PackedVector2Array()
	for i in pts.size() - 1:
		var p0: Vector2 = pts[maxi(i - 1, 0)]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p3: Vector2 = pts[mini(i + 2, pts.size() - 1)]
		var seg := p1.distance_to(p2)
		# tangents no longer than the piece itself: beside a far longer neighbour the plain spline looped back (a bump + smeared grass)
		var m1 := ((p2 - p0) * 0.5).limit_length(seg)
		var m2 := ((p3 - p1) * 0.5).limit_length(seg)
		var steps := int(maxf(4.0, seg / 24.0))
		for s in steps:
			var tt := float(s) / steps
			var t2 := tt * tt
			var t3 := t2 * tt
			out.append(p1 * (2.0 * t3 - 3.0 * t2 + 1.0) + m1 * (t3 - 2.0 * t2 + tt) + p2 * (-2.0 * t3 + 3.0 * t2) + m2 * (t3 - t2))
	out.append(pts[pts.size() - 1])
	return out


## A floating rock (a ledge or island standing in the pond): its underside is round and rough, thickest in the middle. The collision
## and the picture use the same line, and the painted water world shows all the way round it (Q54).
func _rock_under(top: PackedVector2Array, depth: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var x0 := top[0].x
	var x1 := top[top.size() - 1].x
	var n := maxi(8, int((x1 - x0) / 34.0))
	for i in n + 1:
		var u := float(i) / n
		var x := lerpf(x0, x1, u)
		var k := pow(maxf(sin(PI * u), 0.0), 0.68)
		var rough := (16.0 * sin(x * 0.031) + 11.0 * sin(x * 0.083 + 1.7)) * k
		out.append(Vector2(x, _y_on(top, x) + 22.0 + (depth - 22.0) * k + rough))
	return out


var _no_climb := false


func _ground(run: Array, depth := 0.0, floating := false) -> void:
	var top := _smooth(run)
	_smooth_runs.append(top)
	if floating:
		var under := _rock_under(top, depth)
		var fpoly := top.duplicate()
		for i in range(under.size() - 1, -1, -1):
			fpoly.append(under[i])
		var fbody := StaticBody2D.new()
		var fcol := CollisionPolygon2D.new()
		fcol.polygon = fpoly
		fbody.add_child(fcol)
		add_child(fbody)
		_ground_look(top, depth, under)
		return
	if depth > 0.0:
		_ledges.append([top, depth])
	var poly := top.duplicate()
	var bottom := BOTTOM + 400.0
	if depth > 0.0:
		# a ledge: its underside follows the top `depth` lower (the lower route runs beneath it)
		for i in range(top.size() - 1, -1, -1):
			poly.append(top[i] + Vector2(0, depth))
	else:
		poly.append(Vector2(top[top.size() - 1].x, bottom))
		poly.append(Vector2(top[0].x, bottom))
	var body := StaticBody2D.new()
	if _no_climb:
		body.set_meta("no_climb", true)
	var col := CollisionPolygon2D.new()
	col.polygon = poly
	body.add_child(col)
	add_child(body)
	if depth <= 0.0 and has_system("painted_ground"):
		_to_draw.append(top)                  # level 1: runs that continue each other are painted as ONE strip (no hairline seam)
		return
	if depth > 0.0 and int(data.get("level_id", 0)) != 1:
		_late_looks.append([top, depth])      # (Q177: a ledge is painted over the plain ground it grows out of)
		return
	_ground_look(top, depth)


var _late_looks: Array = []


func _ground_looks() -> void:
	var chain := PackedVector2Array()
	_to_draw.sort_custom(func(a, b): return a[0].x < b[0].x)       # (the data lists the runs in any order: neighbours must meet)
	for top in _to_draw:
		if not chain.is_empty() and chain[chain.size() - 1].distance_to(top[0]) < 2.0 				and ground_era(chain[0].x + 1.0) == ground_era((top[0].x + top[top.size() - 1].x) * 0.5):
			chain.append_array(top.slice(1))
			continue
		if not chain.is_empty():
			_ground_look(chain, 0.0)
			if chain[chain.size() - 1].distance_to(top[0]) < 2.0:
				_ground_blend(chain, ground_era((top[0].x + top[top.size() - 1].x) * 0.5))
		chain = top.duplicate()
	if not chain.is_empty():
		_ground_look(chain, 0.0)
	for l in _late_looks:
		_ground_look(l[0], l[1])
	for st_ in data.get("soft_steps", []):
		_soft_step(st_)


## Q149 / rules 16 + 25: a step UP in the ground is a wall whose face was a ruled vertical line (L3-A at x 1990). Paint only:
## below the floor the lower soil runs on into the wall and dissolves with a ragged noise edge; above the floor the face gets
## an irregular rock silhouette, roots and a low mist. The collision stays the straight wall.
func _soft_step(s: Dictionary) -> void:
	var x := float(s.x)
	var low := float(s.low)          # the lower floor (left of the wall)
	var high := float(s.high)        # the top of the wall
	var w := float(s.get("w", 320.0))
	var era := ground_era(x - 1.0)
	var under := Scenery.MossTerrain.new()
	under.top = PackedVector2Array([Vector2(x - 260.0, low), Vector2(x + w + 120.0, low)])
	under.caps = false
	under.no_lip = true
	under.era = era
	under.depth = BOTTOM + 400.0
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float x0;
uniform float w;
uniform float y0;
varying vec2 wp;
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(12.9898, 78.233))) * 43758.5453); float b = fract(sin(dot(i + vec2(1, 0), vec2(12.9898, 78.233))) * 43758.5453);
	float c = fract(sin(dot(i + vec2(0, 1), vec2(12.9898, 78.233))) * 43758.5453); float d = fract(sin(dot(i + vec2(1, 1), vec2(12.9898, 78.233))) * 43758.5453);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	float wob = (n(wp / 90.0) - 0.5) * 220.0 + (n(wp / 31.0) - 0.5) * 80.0;
	COLOR.a *= (1.0 - smoothstep(x0 + 20.0, x0 + w, wp.x + wob)) * smoothstep(x0 - 230.0, x0 - 80.0, wp.x + wob * 0.5) * smoothstep(y0 + 10.0, y0 + 90.0, wp.y + wob * 0.35);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("x0", x)
	m.set_shader_parameter("w", w)
	m.set_shader_parameter("y0", low)
	under.material = m
	add_child(under)
	var parts: Array = under.get_children()
	while not parts.is_empty():
		var nd_: Node = parts.pop_back()
		if nd_ is CanvasItem:
			(nd_ as CanvasItem).use_parent_material = true
		parts.append_array(nd_.get_children())
	# the face above the floor: the kit's own painted mossy column (the one already on top of the wall) repeated down the
	# face, mirrored and nudged in turn, so its ragged painted silhouette replaces the ruled line (never more than ~40 px out)
	var col: Texture2D = load("res://art/kit/%s_04.png" % era) if ResourceLoader.exists("res://art/kit/%s_04.png" % era) else null
	if col == null:
		return
	var sc := 1.45
	var step := col.get_height() * sc * 0.42
	var y := high + step * 0.55
	var k := 0
	while y < low - 30.0:
		var sp := Sprite2D.new()
		sp.texture = col
		sp.centered = false
		sp.scale = Vector2(-sc, sc * (0.9 if k % 2 == 0 else 1.05))
		var flip := k % 2 == 1
		sp.flip_h = flip
		sp.offset = Vector2(-col.get_width() * (0.38 if flip else 0.62), -12.0 / sc)
		sp.position = Vector2(x + (14.0 if k % 2 == 0 else -8.0), y)
		var shade_k := clampf((y - high) / (low - high), 0.0, 1.0)
		sp.modulate = Color(1, 1, 1).lerp(Color(0.55, 0.6, 0.48), shade_k)
		add_child(sp)
		y += step
		k += 1


## TASK_30: where the soil changes from one environment to the next, the new one fades in over the end of the old one
## (never a straight vertical seam).
const GROUND_BLEND := 900.0


func _ground_blend(left: PackedVector2Array, era: String) -> void:
	var end := left[left.size() - 1].x
	var from := 0
	while from < left.size() - 2 and left[from].x < end - GROUND_BLEND:
		from += 1
	var look := Scenery.MossTerrain.new()
	look.top = left.slice(maxi(0, from - 1))
	look.caps = false
	look.era = era
	look.depth = BOTTOM + 400.0
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float x0;
uniform float x1;
varying float wx;
void vertex() { wx = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x; }
void fragment() { COLOR.a *= smoothstep(x0, x1, wx); }
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("x0", end - GROUND_BLEND)
	m.set_shader_parameter("x1", end - 2.0)
	look.material = m
	add_child(look)
	var parts: Array = look.get_children()          # the soil is painted by its children
	while not parts.is_empty():
		var n: Node = parts.pop_back()
		if n is CanvasItem:
			(n as CanvasItem).use_parent_material = true
		parts.append_array(n.get_children())


func _ground_look(top: PackedVector2Array, depth: float, under := PackedVector2Array()) -> void:
	var look := Scenery.MossTerrain.new()
	look.top = _no_undercut(top) if under.is_empty() and _mottled() else top
	look.under = under
	look.caps = under.is_empty()
	# the cliff-end columns only where the run really ends (not where the next run continues it)
	look.cap_l = not _run_continues(top[0], true, depth)
	look.cap_r = not _run_continues(top[top.size() - 1], false, depth)
	var sunk_l := false
	var sunk_r := false
	if depth > 0.0 and int(data.get("level_id", 0)) != 1:
		# (Q177) a ledge that grows out of the wall of the plain ground has no cliff of its own there; one that goes on from a thicker one tapers from it
		look.cap_l = look.cap_l and not _on_plain(top[0])
		look.cap_r = look.cap_r and not _on_plain(top[top.size() - 1])
		sunk_l = _buried(top[0])
		sunk_r = _buried(top[top.size() - 1])
		look.cap_l = look.cap_l and not sunk_l
		look.cap_r = look.cap_r and not sunk_r
		for run in GROUND:
			if run is Dictionary and float(run.get("depth", 0.0)) > depth and Vector2(run.pts[run.pts.size() - 1][0], run.pts[run.pts.size() - 1][1]).distance_to(top[0]) < 30.0:
				look.ledge_l = float(run.depth)
	look.cap_soft = absf(top[top.size() - 1].x - EXIT.x) < 900.0
	look.era = ground_era((top[0].x + top[top.size() - 1].x) * 0.5)        # the zone most of the run lies in
	look.depth = BOTTOM + 400.0
	look.ledge = depth
	var env := zone_env((top[0].x + top[top.size() - 1].x) * 0.5)
	if env == "envA_new":
		look.fog = Color(0.52, 0.6, 0.7)
		look.fog_soft = true
	elif env == "envB":
		look.fog = Color(0.09, 0.08, 0.16)
		look.fog_soft = true
	# TASK_30: beside a pond the soil is wet, not black, and no grass grows under the water
	for q in PROPS:
		if String(q.type) == "l1_water" and top[top.size() - 1].x > float(q.x0) - 700.0 and top[0].x < float(q.x1) + 700.0:
			look.wet.append([float(q.x0) - 120.0, float(q.x1) + 120.0, float(q.y), float(q.get("floor", INF)) + 160.0])
			look.fog = Color(0.24, 0.15, 0.09)
			look.fog_soft = true
	look.deep_caps = bool(data.get("v6", false)) and not look.wet.is_empty()
	look.mottle = _mottled()
	look.side_grass = int(data.get("level_id", 0)) != 1
	# (Q177: a run shorter than the fade would stay a ghost to its end: it starts whole, hidden by the run it leaves)
	var short := int(data.get("level_id", 0)) != 1 and top[top.size() - 1].x - top[0].x < BRANCH_FADE * 1.5
	var branch := under.is_empty() and _branch_start(top[0])
	if branch and short:
		look.cap_l = false
		look.top = look.top.duplicate()
		look.top.insert(0, top[0] - Vector2(110, 0))          # (it begins under the grass of the run it leaves, before that one turns its corner)
	var lap := 0.0
	if depth > 0.0 and int(data.get("level_id", 0)) != 1:
		if not look.cap_r and _level_plain(top[top.size() - 1], 90.0):      # (the plain ground goes on level: the ledge's grass runs over its edge and melts)
			look.top = look.top.duplicate()
			look.top.append(top[top.size() - 1] + Vector2(90, 0))
			lap = 90.0
	add_child(look)
	if lap > 0.0:
		_fade_in(look, top[top.size() - 1].x + lap, top[top.size() - 1].x + 10.0)
	elif sunk_r and not sunk_l:
		_fade_in(look, top[top.size() - 1].x + 20.0, top[top.size() - 1].x - 40.0)
	elif sunk_l and not sunk_r:
		_fade_in(look, top[0].x - 20.0, top[0].x + 40.0)
	elif branch and short:
		_fade_in(look, top[0].x - 110.0, top[0].x - 20.0)
	if branch and not short:
		_fade_in(look, top[0].x, top[0].x + BRANCH_FADE)


## the end of a ledge lies inside the plain ground (it sticks out of a wall)
func _buried(p: Vector2) -> bool:
	for run in GROUND:
		if run is Dictionary and float(run.get("depth", 0.0)) > 0.0:
			continue
		var pts: Array = run.pts if run is Dictionary else run
		for i in pts.size() - 1:
			if float(pts[i][0]) <= p.x and float(pts[i + 1][0]) >= p.x and float(pts[i + 1][0]) > float(pts[i][0]):
				if lerpf(float(pts[i][1]), float(pts[i + 1][1]), (p.x - float(pts[i][0])) / (float(pts[i + 1][0]) - float(pts[i][0]))) < p.y - 40.0:
					return true
	return false


func _level_plain(p: Vector2, dx: float) -> bool:
	for run in GROUND:
		if run is Dictionary and float(run.get("depth", 0.0)) > 0.0:
			continue
		var pts: Array = run.pts if run is Dictionary else run
		for i in pts.size() - 1:
			if float(pts[i][0]) <= p.x + dx and float(pts[i + 1][0]) >= p.x + dx and absf(float(pts[i][1]) - p.y) < 8.0 and absf(float(pts[i + 1][1]) - p.y) < 8.0:
				return true
	return false


func _on_plain(p: Vector2) -> bool:
	for run in GROUND:
		if run is Dictionary and float(run.get("depth", 0.0)) > 0.0:
			continue
		var pts: Array = run.pts if run is Dictionary else run
		for i in pts.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, Vector2(pts[i][0], pts[i][1]), Vector2(pts[i + 1][0], pts[i + 1][1])).distance_to(p) < 30.0:
				return true
	return false


## Q150: the smoothed line of a tall wall can loop back under itself; the dark of the deep earth then hangs over open air as
## a flat ruled band. PAINT ONLY (the collision keeps the curve): the hollow is filled with rock up to a ragged face.
func _no_undercut(top: PackedVector2Array) -> PackedVector2Array:
	var steep := func(a: Vector2, b: Vector2) -> bool: return absf(b.x - a.x) < absf(b.y - a.y) * 0.25
	var out := PackedVector2Array()
	var hi := -INF
	var i := 0
	while i < top.size():
		if top[i].x >= hi - 4.0:
			hi = maxf(hi, top[i].x)
			out.append(top[i])
			i += 1
			continue
		# (the whole tall wall around the loop becomes one upright face at its foot: nothing hangs over, nothing to shade twice)
		while out.size() > 1 and steep.call(out[out.size() - 2], out[out.size() - 1]):
			out.remove_at(out.size() - 1)
		var e := i
		while e < top.size() - 1 and (top[e].x < hi or steep.call(top[e], top[e + 1])):
			e += 1
		hi = maxf(hi, top[e].x)
		out.append(Vector2(hi, out[out.size() - 1].y))
		out.append(Vector2(hi, top[e].y))
		i = e + 1
	return out


## Q150: stony grain in the deep earth, from level 3 on (levels 1 and 2 are accepted as they are)
func _mottled() -> bool:
	return bool(data.get("v6", false)) and int(data.get("level_id", 0)) >= 3


## TASK_39 row 2 / rule 25: a run that BRANCHES off the surface of another one (its first point lies on it) must not begin with a straight vertical
## edge: its soil and grass fade in over BRANCH_FADE px and grow out of the surface it leaves.
const BRANCH_FADE := 520.0


func _branch_start(p: Vector2) -> bool:
	for sr in _smooth_runs:
		if sr.size() > 1 and p.x > sr[0].x + 40.0 and p.x < sr[sr.size() - 1].x - 40.0:
			for i in sr.size() - 1:
				if sr[i].x <= p.x and p.x <= sr[i + 1].x:
					var y: float = sr[i].y + (sr[i + 1].y - sr[i].y) * (p.x - sr[i].x) / maxf(sr[i + 1].x - sr[i].x, 0.001)
					if absf(y - p.y) <= 16.0 and absf(y - p.y) > 0.01:
						return true
	return false


func _fade_in(look: Node, x0: float, x1: float) -> void:
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float x0;
uniform float x1;
varying float wx;
void vertex() { wx = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x; }
void fragment() { COLOR.a *= smoothstep(x0, x1, wx); }
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("x0", x0)
	m.set_shader_parameter("x1", x1)
	(look as CanvasItem).material = m
	var parts: Array = look.get_children()
	while not parts.is_empty():
		var n: Node = parts.pop_back()
		if n is CanvasItem:
			(n as CanvasItem).use_parent_material = true
		parts.append_array(n.get_children())


## Does another run of the ground start/end at (about) this end of a run? (then no cliff column is drawn there)
func _run_continues(end: Vector2, is_start: bool, depth := 0.0) -> bool:
	for run in GROUND:
		var pts: Array = run.pts if run is Dictionary else run
		var nd: float = float(run.get("depth", 0.0)) if run is Dictionary else 0.0
		if (nd > 0.0) != (depth > 0.0):
			continue                       # a ledge beside plain ground is a different body: it keeps its cliff column
		var q: Array = pts[pts.size() - 1] if is_start else pts[0]
		if absf(float(q[0]) - end.x) < 30.0 and absf(float(q[1]) - end.y) < 30.0 and not (absf(float(pts[0][0]) - end.x) < 1.0 and is_start):
			return true
	return false


## The smoothed ground surface nearest to `y_near` at x (the polyline the data was written on is only an approximation of
## the curve the ground really has): things that stand on the ground are snapped to it (TASK_16 item A).
## level 1: a soft contact shadow under the hero and every creature that walks
func _walker_shadows() -> void:
	for n in get_children():
		if n == hero or n.is_in_group("l1_guard") or (n is Enemy and not String((n as Enemy).id).ends_with("moth")):
			var s := Seat.Walker.new()
			s.level = self
			s.body = n
			s.width = 62.0 if n == hero else 96.0
			add_child(s)


## level 1: whatever stands is seated into the ground (or onto its branch) by what is SEEN of it, with a contact shadow
const SEATED := ["l1_deco", "l1_bush", "l1_item", "l1_spring", "l1_nest", "l1_house", "l1_mush", "l1_lamp", "l1_train", "l1_log",
	"l1_rope", "l1_berry", "l1_lure", "l1_pilogate"]


func _seat(pd: Dictionary, pn: Node2D) -> void:
	if not (String(pd.type) in SEATED) or bool(pd.get("wall", false)) or bool(pd.get("hang", false)) or bool(pd.get("float", false)):
		return
	if String(pd.type) == "l1_deco" and String(pd.get("art", "")) in ["lily_bud", "berry_branch", "smoke_col_a", "smoke_col_b", "cliff_b", "cliff_a", "slide_fork"]:
		return
	var branch := INF
	for q in PROPS:
		if String(q.type) == "l1_branch" and absf(float(q.x) - pn.position.x) < float(q.get("w", 300)) * 0.5 and absf(float(q.y) - pn.position.y) < 24.0:
			branch = float(q.y)
	Seat.seat(self, pn, branch)


func snap_y(x: float, y_near: float, tol := 70.0) -> float:
	var best := y_near
	var bd := tol
	for run in _smooth_runs:
		for i in run.size() - 1:
			var a: Vector2 = run[i]
			var b: Vector2 = run[i + 1]
			if a.x <= x and x <= b.x:
				var y := a.y + (b.y - a.y) * (x - a.x) / maxf(b.x - a.x, 0.001)
				if absf(y - y_near) < bd:
					bd = absf(y - y_near)
					best = y
	return best


## The ground (smoothed surface y) of the nearest run BELOW `y_from` at x, or INF.
func floor_below(x: float, y_from: float) -> float:
	var best := INF
	for run in _smooth_runs + _smooth_runs_boards:
		for i in run.size() - 1:
			var a: Vector2 = run[i]
			var b: Vector2 = run[i + 1]
			if a.x <= x and x <= b.x:
				var y := a.y + (b.y - a.y) * (x - a.x) / maxf(b.x - a.x, 0.001)
				if y > y_from and y < best:
					best = y
	return best


var _smooth_runs: Array = []
var _smooth_runs_boards: Array = []
var _to_draw: Array = []
var _ledges: Array = []


## A ledge over a cave: the dark painted cavity between its underside and the floor below, so the (bright) painted
## world behind never shows through under the ledge (TASK_16 item B).
func _cave_fill(top: PackedVector2Array, depth: float) -> void:
	var xs := []
	var x := top[0].x
	while x < top[top.size() - 1].x:
		xs.append(x)
		x += 40.0
	xs.append(top[top.size() - 1].x)
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	var cols_u := PackedColorArray()
	var cols_l := PackedColorArray()
	for xx in xs:
		var ty := _y_on(top, xx)
		var under := ty + depth + 24.0
		var fl := floor_below(xx, under + 60.0)
		if fl == INF:
			continue
		upper.append(Vector2(xx, under))
		lower.append(Vector2(xx, fl + 70.0))
	if upper.size() < 2:
		return
	if int(data.get("level_id", 0)) != 1:             # (Q177) the shade of a hollow has no upright edge: it grows in from both sides
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var x0 := upper[0].x
		var x1 := upper[upper.size() - 1].x
		var soft := minf(260.0, (x1 - x0) * 0.42)
		var tone := func(p: Vector2, low: bool) -> Color:
			var k := smoothstep(0.0, 1.0, clampf(minf(p.x - x0, x1 - p.x) / maxf(soft, 1.0), 0.0, 1.0))
			return Color(0.04, 0.05, 0.1, 0.5 * k) if low else Color(0.03, 0.04, 0.09, 0.8 * k)
		for i in upper.size() - 1:
			for q in [[upper[i], false], [upper[i + 1], false], [lower[i + 1], true], [upper[i], false], [lower[i + 1], true], [lower[i], true]]:
				st.set_color(tone.call(q[0], q[1]))
				st.add_vertex(Vector3(q[0].x, q[0].y, 0.0))
		var mi := MeshInstance2D.new()
		mi.mesh = st.commit()
		mi.z_index = -3
		add_child(mi)
		return
	var poly := PackedVector2Array()
	var cols := PackedColorArray()
	for i in upper.size():
		poly.append(upper[i])
		cols.append(Color(0.03, 0.04, 0.09, 0.94))
	for i in range(lower.size() - 1, -1, -1):
		poly.append(lower[i])
		cols.append(Color(0.04, 0.05, 0.1, 0.78))
	var mesh := Polygon2D.new()
	mesh.polygon = poly
	mesh.vertex_colors = cols
	mesh.z_index = -3
	add_child(mesh)


func _y_on(top: PackedVector2Array, x: float) -> float:
	for i in top.size() - 1:
		if top[i].x <= x and x <= top[i + 1].x:
			return top[i].y + (top[i + 1].y - top[i].y) * (x - top[i].x) / maxf(top[i + 1].x - top[i].x, 0.001)
	return top[top.size() - 1].y


func _ledge(at: Vector2, w: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, 20)
	shape.shape = rect
	shape.one_way_collision = true
	shape.position = Vector2(0, 10)
	body.add_child(shape)
	body.position = at
	add_child(body)
	var plank := Log.new()
	plank.w = w
	body.add_child(plank)


func _wall(x: float, top: float, bottom: float, w: float) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, bottom - top)
	shape.shape = rect
	body.position = Vector2(x, (top + bottom) * 0.5)
	body.add_child(shape)
	add_child(body)
	var stone := Pillar.new()
	stone.size = rect.size
	body.add_child(stone)


## Drops spaced evenly along a smooth path.
func _dew_path(pts: Array, spacing: float) -> void:
	var line := PathParts.smooth(pts, 8.0)
	var acc := spacing
	var i := 0
	for k in line.size() - 1:
		var seg := line[k].distance_to(line[k + 1])
		while acc <= seg:
			var d := Dew.new()
			d.position = line[k].lerp(line[k + 1], acc / seg)
			d.level = self
			d.phase = i * 0.35
			add_child(d)
			acc += spacing
			i += 1
		acc -= seg


func _dew_arc(a: Vector2, b: Vector2, h: float, n: int) -> void:
	for i in n:
		var k := float(i) / maxf(n - 1, 1)
		var d := Dew.new()
		d.position = a.lerp(b, k) + Vector2(0, -h * 4.0 * k * (1.0 - k)) + Vector2(0, -40)
		d.level = self
		d.phase = i * 0.4
		add_child(d)


## Which painted ground a run uses: the coloured (old) moss where the colour has come back (envC), the grey new-era
## ground elsewhere (TASK_08 item 2).
func zone_env(x: float) -> String:
	var env := String(ZONES[0][1])
	for z in ZONES:
		if x + 1.0 >= float(z[0]):
			env = String(z[1])
	return env


func ground_era(x: float) -> String:
	var env := String(ZONES[0][1])
	for z in ZONES:
		if x + 1.0 >= float(z[0]):
			env = String(z[1])
	if String(env).begins_with("l1_"):
		return "l1g" if env in ["l1_grey", "l1_cage", "l1_k2_hollow"] else "l1c"
	return "old" if env in ["envC", "envA_old", "envD", "envE"] else "new"


func _build_background() -> void:
	# the painted world (TASK_08): sky, far, middle and foreground layers per environment, cross-faded between zones
	RenderingServer.set_default_clear_color(Color("1d3a36"))
	world = WorldLayers.new()
	world.zones = ZONES
	world.steady = int(data.get("level_id", 0)) != 1
	add_child(world)
	var sky := SkyLife.new()                  # TASK_38 row 3 (rule 22): clouds, birds, leaves, seeds, butterflies, stars: always moving
	sky.level = self
	add_child(sky)


func _add_mist(pl: Node, width: float, y: float, col: Color, drift: float) -> void:
	var m := Living.Mist.new()
	m.width = width
	m.y = y
	m.color = col
	m.drift = drift
	pl.add_child(m)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_trail = Line2D.new()
	_trail.width = 14.0
	_trail.default_color = Color(1, 0.95, 0.7, 0.45)
	_trail.joint_mode = Line2D.LINE_JOINT_ROUND
	_trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	layer.add_child(_trail)
	var view := get_viewport_rect().size
	# the HUD of the approved design (HudV4): pause + hearts, progress + keys, coins + dew, companion + ammo, fire/jump/skill
	hud = HudV4.new()
	hud.level = self
	layer.add_child(hud)
	hud_dist = Label.new()                 # (kept for the code that reads it; the distance is not shown in the new design)
	_bar = hud
	hud_dew = hud.hud_dew
	hud.hud_coins.text = _fa(Economy.coins())
	Economy.listeners.append(_refresh_counters)
	call_deferred("_count_dew")
	if Flow.level != "":
		Economy.on_enter(level_id)
	# the cage (crystal) counter: a dark gold-edged pill under the dew pill so the figures read on any background (no cages, no pill)
	var cpill := Panel.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.06, 0.12, 0.3, 0.92)
	csb.border_color = Color("e8b94a")
	csb.set_border_width_all(3)
	csb.set_corner_radius_all(18)
	cpill.add_theme_stylebox_override("panel", csb)
	cpill.position = Vector2(view.x - 190, 94)
	cpill.size = Vector2(112, 44)
	cpill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(cpill)
	var cage_icon := Cage.new()
	cage_icon.icon = true
	cage_icon.position = Vector2(view.x - 166, 118)
	cage_icon.scale = Vector2(0.34, 0.34)
	layer.add_child(cage_icon)
	hud_cages = _label("۰/" + _fa(CAGES.size()), 30)
	hud_cages.position = Vector2(view.x - 138, 93)
	hud_cages.add_theme_color_override("font_color", Color("fff2b8"))
	for n in [cpill, cage_icon, hud_cages]:
		n.visible = not CAGES.is_empty()
	if bool(data.get("l1", false)):
		_build_goal_chip(layer)
	hint_bar = HintBar.new()
	layer.add_child(hint_bar)
	hint_bar.setup(hero)
	if v6 == null:                                  # (a V6 level has its own goal chip, arrow and story cards)
		var guide := Guidance.new()
		guide.level = self
		layer.add_child(guide)
	if Flow.intro:                                  # started by the player: the card, the count 3-2-1, and the lesson in level 1
		Flow.intro = false
		if bool(data.get("l1", false)):
			var lesson := TutorialHand.new()
			lesson.level = self
			add_child(lesson)
			var card := GoalCard.new()
			card.level_id = level_id
			card.started.connect(func(): add_child(Countdown.new()))
			add_child.call_deferred(card)
		elif v6 == null:
			add_child.call_deferred(Countdown.new())


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("fff6dc"))
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color("3b2416"))
	GameFont.style(l, "title")
	var layer: CanvasLayer = null
	for c in get_children():
		if c is CanvasLayer and c.layer == 20:
			layer = c
	if layer:
		layer.add_child(l)
	else:
		add_child(l)
	return l


static func _fa(n: int) -> String:
	var digits := "۰۱۲۳۴۵۶۷۸۹"
	var s := str(n)
	var out := ""
	for ch in s:
		out += digits[int(ch)] if ch >= "0" and ch <= "9" else ch
	return out


# ---------------------------------------------------------------- pieces

class Deco extends Node2D:
	var top: PackedVector2Array

	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(top[0].x)
		for i in range(0, top.size(), 2):
			var q: Vector2 = top[i]
			var r := rng.randf()
			if r < 0.35:
				for k in 3:
					var a := -PI * 0.5 + (k - 1) * 0.35 + rng.randf_range(-0.1, 0.1)
					draw_line(q + Vector2(0, -6), q + Vector2(0, -6) + Vector2.from_angle(a) * rng.randf_range(14, 26), Color("5aa845"), 4.0)
			elif r < 0.5:
				var fc: Color = [Color("f6e27a"), Color("f28fb0"), Color("ffffff"), Color("b58cf0")][rng.randi() % 4]
				draw_line(q + Vector2(0, -6), q + Vector2(0, -22), Color("3f8f3e"), 3.0)
				draw_circle(q + Vector2(0, -24), 6.0, fc)
				draw_circle(q + Vector2(0, -24), 2.5, Color("f2b632"))


class Log extends Node2D:
	var w := 200.0

	func _draw() -> void:
		var r := Rect2(-w * 0.5, 0, w, 24)
		draw_rect(Rect2(r.position - Vector2(3, 3), r.size + Vector2(6, 6)), Color("3b2416"))
		draw_rect(r, Color("a8743f"))
		draw_rect(Rect2(r.position, Vector2(w, 7)), Color("c99a5e"))
		for k in int(w / 60.0):
			var x := -w * 0.5 + 30.0 + k * 60.0
			draw_line(Vector2(x, 3), Vector2(x, 21), Color("7a522b"), 3.0)
		draw_rect(Rect2(-w * 0.5 + 6, -6, w - 12, 8), Color("5aa845"))


class Pillar extends Node2D:
	var size := Vector2(70, 400)

	func _draw() -> void:
		var r := Rect2(-size * 0.5, size)
		draw_rect(Rect2(r.position - Vector2(4, 4), r.size + Vector2(8, 8)), Color("3b2416"))
		draw_rect(r, Color("b9a58a"))
		var n := int(size.y / 60.0)
		for k in n:
			var y: float = r.position.y + k * 60.0
			draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color("8c7a63"), 3.0)
		draw_rect(Rect2(r.position + Vector2(8, 0), Vector2(10, r.size.y)), Color(1, 1, 1, 0.15))
		for k in 3:
			draw_line(Vector2(r.position.x + 6, r.position.y + 30 + k * 120), Vector2(r.position.x - 10, r.position.y + 80 + k * 120), Color("4f9a3e"), 5.0)


class Hills extends Node2D:
	var kind := "far"
	var col := Color.WHITE

	func _draw() -> void:
		if kind == "sky":
			for i in 12:
				var c := Color("cfe9f7").lerp(Color("8cc6ec"), i / 11.0)
				draw_rect(Rect2(-200, -200 + i * 80, 3000, 82), c.lerp(Color("ffe6b0"), 0.25 if i > 8 else 0.0))
			for i in 5:
				var c2 := Vector2(300 + i * 520, 140 + (i % 2) * 60)
				for k in 4:
					draw_circle(c2 + Vector2(k * 40 - 60, -abs(k - 1.5) * 10), 42.0, Color(1, 1, 1, 0.85))
			return
		var base: float = {"far": 620.0, "mid": 700.0, "near": 820.0}[kind]
		var amp: float = {"far": 140.0, "mid": 90.0, "near": 70.0}[kind]
		var pts := PackedVector2Array()
		for i in 65:
			var x := i * 40.0
			pts.append(Vector2(x, base - amp * (0.5 + 0.5 * sin(x * 0.004 + base) * cos(x * 0.0023))))
		pts.append(Vector2(2560, 1600))
		pts.append(Vector2(0, 1600))
		draw_colored_polygon(pts, col)
		if kind == "near":
			for i in 9:
				var x := 140.0 + i * 290.0
				var y: float = base - 40.0
				draw_line(Vector2(x, y + 60), Vector2(x, y - 60), Color("4a3020"), 16.0)
				draw_circle(Vector2(x, y - 90), 70.0, Color("3f7f3a"))
				draw_circle(Vector2(x - 40, y - 60), 50.0, Color("478c40"))


class Dew extends Area2D:
	var level: Node
	var phase := 0.0
	var icon := false
	var big := false
	var _t := 0.0
	var _taken := false
	var _pull: Node2D = null

	func attract(to: Node2D) -> void:
		if not _taken:
			_pull = to

	func _physics_process(delta: float) -> void:
		if _pull and not _taken:
			var goal := _pull.global_position + Vector2(0, -70)
			global_position = global_position.move_toward(goal, 900.0 * delta)
			if global_position.distance_to(goal) < 30.0:
				_take()

	func _take() -> void:
		_taken = true
		if big:
			level.golden()
			level.add_dew(5)
		else:
			level.add_dew()
		var tw := create_tween()
		tw.tween_property(self, "position:y", position.y - 50.0, 0.25)
		tw.parallel().tween_property(self, "scale", Vector2(1.6, 1.6), 0.25)
		tw.parallel().tween_property(self, "modulate:a", 0.0, 0.25)
		tw.tween_callback(queue_free)

	func _ready() -> void:
		if icon:
			return
		collision_layer = 0
		collision_mask = 1
		var s := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 26.0
		s.shape = c
		add_child(s)
		add_to_group("dew")
		body_entered.connect(func(b):
			if b is HeroBody and not _taken:
				_take())

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var bob := sin(_t * 3.0 + phase) * 4.0
		var c := Vector2(0, bob)
		var drop := Props.tex("props/items/p00")
		if drop:
			var gl: bool = level != null and level.get("golden_t") > 0.0
			var sz := (44.0 if not big else 88.0) * (1.0 + sin(_t * 4.0 + phase) * 0.05)
			if gl:                                     # (a plain drop has no disc behind it)
				draw_texture_rect(BowShot._soft_dot(), Rect2(c - Vector2(sz, sz + 2.0), Vector2(sz, sz) * 2.0), false, Color(1, 0.8, 0.35, 0.5))
			Props.draw_at(self, drop, c + Vector2(0, sz * 0.5), sz, false, Color(1.3, 0.95, 0.6) if gl else Color.WHITE)
			return
		var ft := Kit.item((6 + int(_t * 8.0) % 4) if big else int(_t * 10.0 + phase * 3.0) % 3)
		if ft:
			var gold: bool = level != null and level.get("golden_t") > 0.0
			draw_circle(c, (22.0 if not big else 46.0) + sin(_t * 5.0 + phase) * 2.0, Color(1, 0.55, 0.2, 0.3) if gold else Color(1, 0.85, 0.3, 0.18))
			Kit.draw_at(self, ft, c + Vector2(0, 22 if not big else 44), (46.0 if not icon else 40.0) * (2.0 if big else 1.0),
				0.0, false, Color(1.25, 0.85, 0.6) if gold else Color.WHITE)
			return
		draw_circle(c, 15.0 + sin(_t * 5.0 + phase) * 1.5, Color(1, 0.85, 0.3, 0.25))
		var pts := PackedVector2Array([c + Vector2(0, -15), c + Vector2(8, -3), c + Vector2(9, 5), c + Vector2(0, 11), c + Vector2(-9, 5), c + Vector2(-8, -3)])
		draw_colored_polygon(pts, Color("f2b632"))
		draw_circle(c + Vector2(-3, -1), 3.5, Color(1, 1, 0.9, 0.9))


## A smoke creature («دودک»): walks, a strike or a jump on its head frees it (it never dies).
class Murk extends CharacterBody2D:
	var level: Node
	var dir := -1.0
	var freed := false
	var _t := 0.0

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 1
		add_to_group("strikeable")
		var s := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 30.0
		s.shape = c
		s.position = Vector2(0, -32)
		add_child(s)

	func _physics_process(delta: float) -> void:
		_t += delta
		if freed:
			return
		velocity.y += 2600.0 * delta
		velocity.x = dir * 90.0
		move_and_slide()
		if is_on_wall():
			dir = -dir
		var hero: HeroBody = level.hero
		if hero and hero.global_position.distance_to(global_position + Vector2(0, -30)) < 60.0:
			if hero.velocity.y > 100.0 and hero.global_position.y < global_position.y - 30.0:
				hero.velocity.y = -800.0
				hit(hero)
			else:
				hero.velocity = Vector2(signf(hero.global_position.x - global_position.x) * 600.0, -500.0)
		queue_redraw()

	func hit(_by: Node) -> void:
		if freed:
			return
		freed = true
		remove_from_group("strikeable")
		collision_layer = 0
		var tw := create_tween()
		tw.tween_property(self, "position:y", position.y - 90.0, 0.4).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(self, "modulate", Color(1.5, 1.4, 1.0, 0.0), 0.6)
		tw.tween_callback(queue_free)

	func _draw() -> void:
		var sq := sin(_t * 8.0) * 3.0
		var c := Vector2(0, -30 - sq)
		var et := Kit.tex("enemies_forest_parts", 4 if not freed else 22)
		if et:
			var s := 96.0 / et.get_height()
			draw_set_transform(Vector2(0, 6), sin(_t * 8.0) * 0.06, Vector2(s * -dir * (1.0 + sq * 0.01), s * (1.0 - sq * 0.012)))
			draw_texture(et, Vector2(-et.get_width() * 0.5, -et.get_height()))
			draw_set_transform(Vector2.ZERO)
			return
		draw_circle(c, 33.0, Color("2a1f3d"))
		draw_circle(c, 30.0, Color("5b3f8a") if not freed else Color("f6c94a"))
		for k in 4:
			var a := _t * 2.0 + k * 1.6
			draw_circle(c + Vector2(cos(a) * 26.0, sin(a) * 10.0 - 22.0), 9.0, Color(0.5, 0.35, 0.75, 0.6))
		draw_circle(c + Vector2(dir * 10.0, -6), 8.0, Color.WHITE)
		draw_circle(c + Vector2(dir * 13.0, -5), 4.0, Color("1d100a"))
		draw_line(c + Vector2(dir * 2.0, -16), c + Vector2(dir * 18.0, -12), Color("1d100a"), 3.0)


## A smoke cage with a little clock spirit («ساعتک») inside: a strike opens it and the spirit flies off happily.
class Cage extends Area2D:
	var level: Node
	var icon := false
	var opened := false
	var _t := 0.0

	func _ready() -> void:
		if not icon:
			add_to_group("strikeable")

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	var found := false

	func hit(_by: Node) -> void:
		if opened:
			return
		opened = true
		found = true
		remove_from_group("strikeable")
		level.cage_freed()
		if level.companion:
			level.companion.cheer()
		var tw := create_tween()
		tw.tween_property(self, "_t", _t + 2.0, 1.0)

	func _draw() -> void:
		var c := Vector2(0, -60)
		var cage := Props.tex("props/setpieces/p43" if not opened else "props/setpieces/p45")
		if cage:
			if not icon:
				Props.contact(self, Vector2(0, 4), 120.0)
			if not opened:
				draw_circle(Vector2(0, -90), 70.0 + sin(_t * 3.0) * 5.0, Color(0.45, 0.32, 0.55, 0.25))
			Props.draw_at(self, cage, Vector2(0, 6), 190.0 if not icon else 190.0)
			if opened:
				var fly := minf(_t, 3.0) * 90.0
				var sp := Vector2(sin(_t * 3.0) * 8.0, -120.0 - fly)
				draw_circle(sp, 22.0, Color(1, 0.92, 0.6, 0.5 * clampf(3.0 - _t, 0.0, 1.0)))
				draw_circle(sp, 10.0, Color(1, 1, 0.9, clampf(3.0 - _t, 0.0, 1.0)))
			return
		var ct := Kit.item(16 if not opened else 18)
		if ct:
			Kit.draw_at(self, ct, Vector2(0, 10), 150.0 if not icon else 150.0, sin(_t * 1.5) * 0.04)
			var sp := Kit.item(10 if not opened else 11 + int(_t * 4.0) % 2 * 4)
			var fly := 0.0 if not opened else minf(_t, 3.0) * 70.0
			Kit.draw_at(self, sp, Vector2(sin(_t * 3.0) * 6.0, -40.0 - fly + sin(_t * 5.0) * 4.0), 70.0)
			return
		if not opened:
			draw_circle(c, 52.0, Color(0.3, 0.2, 0.45, 0.35))
			for k in 7:
				var x := -40.0 + k * 13.3
				draw_line(c + Vector2(x, -50), c + Vector2(x, 50), Color("3b2a55"), 5.0)
			draw_arc(c + Vector2(0, -50), 42.0, PI, TAU, 16, Color("3b2a55"), 6.0)
			draw_line(c + Vector2(-46, 50), c + Vector2(46, 50), Color("3b2a55"), 8.0)
		var fly := 0.0 if not opened else minf(_t, 3.0) * 60.0
		var sp := c + Vector2(sin(_t * 3.0) * 4.0, -fly + sin(_t * 5.0) * 3.0)
		draw_circle(sp, 20.0, Color("2a1f3d"))
		draw_circle(sp, 17.0, Color("f6efe0"))
		draw_line(sp, sp + Vector2(0, -11), Color("2a1f3d"), 2.5)
		draw_line(sp, sp + Vector2(cos(_t * 2.0) * 8.0, sin(_t * 2.0) * 8.0), Color("c0392b"), 2.0)
		for side in [-1.0, 1.0]:
			var wa := sin(_t * 18.0) * 0.5
			draw_colored_polygon(PackedVector2Array([sp + Vector2(side * 14, -4), sp + Vector2(side * 34, -16 + wa * 10.0), sp + Vector2(side * 30, 4)]), Color(0.8, 0.95, 1.0, 0.8))


class ExitGate extends Area2D:
	var level: Node
	var locked := false
	var _t := 0.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1
		var s := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(80, 200)
		s.shape = r
		s.position = Vector2(0, -100)
		add_child(s)
		body_entered.connect(func(b):
			if b is HeroBody:
				if locked:
					level.call("_banner", Strings.t("v4_need_key"))
				else:
					level.finish())

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if bool(level.get("data").get("l1", false)):
			var tree := L1.tex("old_tree")
			if tree != null:
				if not locked:
					draw_circle(Vector2(0, -90), 110.0 + sin(_t * 3.0) * 8.0, Color(1, 0.9, 0.5, 0.22))
				var th := 520.0
				var ts := th / float(tree.get_height())
				# the door of the great tree is at the bottom centre of the picture
				draw_set_transform(Vector2(0, 8), 0.0, Vector2(ts, ts))
				draw_texture(tree, Vector2(-tree.get_width() * 0.5, -tree.get_height() + float(Props.bottom_pad(tree))), Color(1, 1, 1, 1) if not locked else Color(0.82, 0.84, 0.86))
				draw_set_transform(Vector2.ZERO)
				return
		var door := Props.tex("props/items/p27" if locked else "props/items/p28")
		if door:
			Props.contact(self, Vector2(0, 4), 260.0)
			if not locked:
				draw_circle(Vector2(0, -130), 90.0 + sin(_t * 3.0) * 8.0, Color(1, 0.9, 0.5, 0.25))
			Props.draw_at(self, door, Vector2(0, 6), 300.0)
			return
		var arch := Kit.env(17)
		if arch:
			draw_circle(Vector2(0, -110), 70.0 + sin(_t * 3.0) * 6.0, Color(1, 0.9, 0.5, 0.3))
			for i in 3:
				var st := _t * (1.5 + i * 0.4) + i * 2.0
				draw_arc(Vector2(0, -105), 16.0 + i * 14.0, st, st + 3.5, 20, Color(1, 0.95, 0.75, 0.85 - i * 0.2), 5.0)
			Kit.draw_at(self, arch, Vector2(0, 8), 250.0)
			return
		for side in [-1.0, 1.0]:
			draw_rect(Rect2(side * 70 - 18, -230, 36, 230), Color("3b2416"))
			draw_rect(Rect2(side * 70 - 14, -226, 28, 226), Color("d8c39a"))
		draw_arc(Vector2(0, -230), 70.0, PI, TAU, 24, Color("3b2416"), 20.0)
		draw_arc(Vector2(0, -230), 70.0, PI, TAU, 24, Color("2a9d8f"), 12.0)
		draw_circle(Vector2(0, -120), 48.0 + sin(_t * 3.0) * 4.0, Color(1, 0.9, 0.5, 0.35))
		for i in 3:
			var st := _t * (1.5 + i * 0.4) + i * 2.0
			draw_arc(Vector2(0, -120), 14.0 + i * 12.0, st, st + 3.5, 20, Color(1, 0.95, 0.75, 0.8 - i * 0.2), 5.0)


## The level's progress bar next to the distance (top centre).
class HudBar extends Control:
	var k := 0.0:
		set(v):
			k = v
			queue_redraw()

	func _draw() -> void:
		var r := Rect2(0, 0, 200, 22)
		draw_rect(r.grow(4), Color(0.05, 0.12, 0.1, 0.55))
		draw_rect(r, Color(1, 1, 1, 0.85), false, 3.0)
		draw_rect(Rect2(4, 4, 192 * k, 14), Color("8fe0f0"))


## A round glass button of the HUD (retry / pause), placeholder until the UI art.
class RoundButton extends Button:
	var kind := "retry"

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		size = Vector2(76, 76)
		position -= size * 0.5
		for st in ["normal", "hover", "pressed", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, 34.0, Color(0.05, 0.15, 0.12, 0.45))
		draw_arc(c, 34.0, 0, TAU, 32, Color(1, 1, 1, 0.85), 3.0)
		if kind == "pause":
			draw_rect(Rect2(c + Vector2(-11, -13), Vector2(8, 26)), Color.WHITE)
			draw_rect(Rect2(c + Vector2(3, -13), Vector2(8, 26)), Color.WHITE)
		else:
			draw_arc(c, 15.0, -PI * 0.2, PI * 1.4, 20, Color.WHITE, 5.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(13, -16), c + Vector2(20, -2), c + Vector2(6, -4)]), Color.WHITE)


## A hidden cache of dew (behind leaves, above a hard path): touching it bursts the drops out.
class Treasure extends Area2D:
	var level: Node
	var drops := 6
	var found := false
	var _t := 0.0

	func _ready() -> void:
		add_to_group("hidden")
		collision_layer = 0
		collision_mask = 1
		var sh := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 60.0
		sh.shape = c
		add_child(sh)
		body_entered.connect(func(b):
			if b is HeroBody and not found:
				found = true
				for i in drops:
					var d := Dew.new()
					d.level = level
					d.position = position + Vector2.from_angle(-PI * 0.5 + (i - drops * 0.5) * 0.35) * 30.0
					level.add_child(d)
					d.attract(b)
				queue_redraw())

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if found:
			return
		var vase := Kit.env(26)
		draw_circle(Vector2(0, -10), 40.0 + sin(_t * 4.0) * 5.0, Color(1, 0.85, 0.3, 0.25))
		Kit.draw_at(self, vase, Vector2(0, 30), 70.0)


## A sparkle in the ground: strike it and dew jumps out.
class Buried extends Node2D:
	var level: Node
	var dug := false
	var _t := 0.0

	func _ready() -> void:
		add_to_group("strikeable")

	func hit(by: Node) -> void:
		if dug:
			return
		dug = true
		remove_from_group("strikeable")
		for i in 5:
			var d := Dew.new()
			d.level = level
			d.position = position + Vector2((i - 2) * 30.0, -60.0 - absf(i - 2) * -10.0)
			level.add_child(d)
			d.attract(by)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if dug:
			return
		for i in 4:
			var a := _t * 2.0 + i * TAU / 4.0
			var r := 10.0 + sin(_t * 5.0 + i) * 4.0
			draw_circle(Vector2(cos(a) * 18.0, -8 + sin(a) * 6.0), r * 0.35, Color(1, 0.95, 0.6, 0.85))
		draw_circle(Vector2(0, -6), 6.0, Color(1, 1, 0.85, 0.9))


## The time egg, hidden in the level (the next companion hatches from it after the level).
class TimeEgg extends Area2D:
	var level: Node
	var found := false
	var _t := 0.0

	func _ready() -> void:
		add_to_group("hidden")
		collision_layer = 0
		collision_mask = 1
		var sh := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 50.0
		sh.shape = c
		sh.position = Vector2(0, -40)
		add_child(sh)
		body_entered.connect(func(b):
			if b is HeroBody and not found:
				found = true
				level.egg()
				var tw := create_tween()
				tw.tween_property(self, "position:y", position.y - 120.0, 0.6).set_ease(Tween.EASE_OUT)
				tw.parallel().tween_property(self, "modulate:a", 0.0, 0.6)
				tw.tween_callback(queue_free))

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		draw_circle(Vector2(0, -40), 46.0 + sin(_t * 3.0) * 4.0, Color(1, 0.9, 0.55, 0.3))
		Kit.draw_at(self, Kit.tex("tikkit_parts", 9), Vector2(0, 4), 80.0, sin(_t * 6.0) * 0.08)


## The end of the level: the dew counts up, stars light at their thresholds, cages and the egg.
class ResultPanel extends Control:
	var dew := 0
	var stars: Array = []
	var cages := 0
	var cages_total := 3
	var egg := false
	var _shown := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		var tw := create_tween()
		tw.tween_property(self, "_shown", float(dew), clampf(dew / 60.0, 0.8, 2.4))
		var again := Button.new()
		again.text = Strings.t("v4_again")
		again.add_theme_font_size_override("font_size", 30)
		again.position = Vector2(size.x * 0.5 - 90, size.y * 0.72)
		again.size = Vector2(180, 64)
		again.pressed.connect(func():
			Flow.intro = true
			get_tree().reload_current_scene())
		add_child(again)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.12, 0.1, 0.55))
		draw_rect(Rect2(c - Vector2(330, 230), Vector2(660, 400)), Color(0.12, 0.25, 0.2, 0.92))
		draw_rect(Rect2(c - Vector2(330, 230), Vector2(660, 400)), Color(1, 0.9, 0.6, 0.8), false, 4.0)
		var font := ThemeDB.fallback_font
		var title := Strings.t("v4_done")
		draw_string(font, c + Vector2(-200, -160), title, HORIZONTAL_ALIGNMENT_CENTER, 400, 48, Color("ffe9a8"))
		# stars light when the counted dew passes each threshold
		for i in 3:
			var p := c + Vector2(-120 + i * 120, -80)
			var lit: bool = _shown >= float(stars[i])
			var pts := PackedVector2Array()
			for k in 10:
				var r := 40.0 if k % 2 == 0 else 17.0
				var a := -PI * 0.5 + k * PI / 5.0
				pts.append(p + Vector2(cos(a), sin(a)) * r)
			draw_colored_polygon(pts, Color("ffd34d") if lit else Color(0.25, 0.32, 0.3))
		Kit.draw_at(self, Kit.item(0), c + Vector2(-150, 40), 60.0)
		draw_string(font, c + Vector2(-110, 30), str(int(_shown)), HORIZONTAL_ALIGNMENT_LEFT, 200, 46, Color.WHITE)
		Kit.draw_at(self, Kit.item(16), c + Vector2(70, 50), 70.0)
		draw_string(font, c + Vector2(110, 30), "%d/%d" % [cages, cages_total], HORIZONTAL_ALIGNMENT_LEFT, 200, 46, Color.WHITE)
		if egg:
			Kit.draw_at(self, Kit.tex("tikkit_parts", 9), c + Vector2(240, 50), 70.0)


## The time key (CLAUDE.md rule 3): in one of three places each play (seed); it opens the gate.
class TimeKey extends Area2D:
	var level: Node
	var _t := 0.0
	var _taken := false

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1
		var sh := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 60.0
		sh.shape = c
		sh.position = Vector2(0, -60)
		add_child(sh)
		body_entered.connect(func(b):
			if b is HeroBody and not _taken:
				_taken = true
				level.has_key = true
				Snd.play("key")
				level.gate_node.set("locked", level.boss_pending)
				level.call("_banner", Strings.t("v4_key"))
				var tw := create_tween()
				tw.tween_property(self, "position:y", position.y - 140.0, 0.5).set_ease(Tween.EASE_OUT)
				tw.parallel().tween_property(self, "modulate:a", 0.0, 0.5)
				tw.tween_callback(queue_free))

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(0, -70 + sin(_t * 2.5) * 8.0)
		Props.draw_at(self, Props.tex("props/items/p09"), c + Vector2(0, 55), 110.0, false, Color.WHITE, sin(_t * 1.7) * 0.12)
