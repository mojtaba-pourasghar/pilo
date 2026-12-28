class_name KidGuide
extends Node
## Step 132 (Q180 row 3): what the player is led to, always ONE thing: the next step toward the goal of now ("target"). It carries the one
## glowing mark (or, out of the picture, the one arrow at the edge). 15 s without getting on, or 3 failures in one place, and the guide
## shows one step more by itself: first the large arrow and a short line, then the job itself (a painted hand on the button or at the
## place). A new kind of action is shown once in the same way when it first comes up; from then on only its sign.

const IDLE := 15.0                 ## seconds without getting on
const FAILS := 3
const NEAR := 420.0                ## failures within this distance are "in one place"
const DEMO := 2.8                  ## seconds of a first-time show
const TAUGHT := "user://guide.cfg"

var level: Node2D
var st: V6State
var target := {}                   ## {"at": where the mark stands, "foot", "kind", "node", "key"}
var stage := 0                     ## 0 the sign only, 1 the large arrow and a line, 2 the job is shown
var stage_t := 0.0
var demo := ""                     ## the action the hand shows now
var demo_t := 0.0
var idle := 0.0
var shown := {}                    ## tests: stage -> times
var taught := {}
var _best := INF
var _was := ""
var _fails: Array = []
var _still := 0.0
var _hero_at := Vector2.INF


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	var cfg := ConfigFile.new()
	if cfg.load(_path()) == OK and cfg.has_section("done"):
		for k in cfg.get_section_keys("done"):
			taught[k] = true


static func _path() -> String:
	var p := OS.get_environment("GUIDE_PATH")
	return p if p != "" else TAUGHT


func _learn(kind: String) -> void:
	taught[kind] = true
	var cfg := ConfigFile.new()
	for k in taught:
		cfg.set_value("done", k, true)
	cfg.save(_path())


func party() -> PartyCall:
	return st.party as PartyCall


# ------------------------------------------------------------------------------------------------ the next step
func resolve() -> Dictionary:
	var pc := party()
	if pc != null and pc.is_switched():
		if pc.finished(pc.active):
			return _mark((level.hero as HeroBody).global_position, "back", level.hero, "back", 170.0)
		for n in get_tree().get_nodes_in_group("v6_task"):
			if (pc.active.d.get("jobs", []) as Array).has(String(n.d.flag)) and String(n.d.get("who", "hero")) == pc.actor_id() and not bool(n.done):
				return _mark((n as Node2D).global_position, "power", n, String(n.d.flag))
		return _mark(pc.place(pc.active), "power", null, String(pc.active.d.id))
	if pc != null and not pc.pal.at_work.is_empty():
		var w: Dictionary = pc.pal.at_work
		return _mark((w.task as Node2D).global_position if w.task != null and is_instance_valid(w.task) else pc.place(w.p), "wait", w.task, "work")
	if pc != null:                                  # (a work place he stands at: what the button offers there comes first)
		var here := pc.near_post()
		if not here.is_empty() and not bool(here.d.get("opt", false)):
			return _mark(pc.place(here), "call", null, String(here.d.id))
		here = pc.pal.near()
		if not here.is_empty() and not bool(here.d.get("opt", false)):
			return _mark(pc.place(here), "pal", null, String(here.d.id))
	var g := st.goal()
	if g.is_empty():
		return {}
	var got := _provider(String(g.until), 0)
	if not got.is_empty():
		return got
	return _mark(Vector2(float(g.x), _ground(float(g.x), g)), "go", null, String(g.until))


func _ground(x: float, g: Dictionary) -> float:
	if g.has("y"):
		return float(g.y)
	var hy: float = (level.hero as HeroBody).global_position.y
	var y: float = level.floor_below(x, hy - 260.0)
	return y if y < 1e7 and absf(y - hy) < 700.0 else hy


func _mark(foot: Vector2, kind: String, node: Node, key: String, up := 130.0) -> Dictionary:
	return {"at": foot + Vector2(0, -up), "foot": foot, "kind": kind, "node": node, "key": kind + ":" + key}


func _unmet(list: Array, deep: int) -> Dictionary:
	for f in list:
		if not st.has(String(f)):
			return _provider(String(f), deep + 1)
	return {}


## who or what sets this flag, and what is still missing for it
func _provider(flag: String, deep: int) -> Dictionary:
	if deep > 8 or st.has(flag):
		return {}
	for r in level.data.get("rules", []):
		if String(r.set) == flag:
			var got := _unmet(r.all, deep)
			if not got.is_empty():
				return got
	var pc := party()
	if pc != null:
		for p in pc.posts + pc.pal.posts:
			if not ((p.d.get("jobs", []) as Array).has(flag)) or pc.finished(p) or bool(p.d.get("opt", false)):
				continue
			var need := _unmet(p.d.get("needs", []), deep)
			if not need.is_empty():
				return need
			if pc.ripe(p):
				return _mark(pc.place(p), "pal" if pc.pal.posts.has(p) else "call", null, String(p.d.id))
	var other := {}
	for n in level.get_children():
		var d: Variant = n.get("d")
		if not (d is Dictionary) or not (n is Node2D) or _yes(n.get("done")) or _yes(n.get("taken")):
			continue
		if String(d.get("flag", "")) != flag and String(d.get("set", "")) != flag and not (String(d.get("kind", "")) == "clockpiece" and flag == "got_piece"):
			continue
		var type := String(d.type)
		if type == "v6_dark" or type == "v6_night" or type == "v6_pool" or type == "v6_span":
			continue
		var at := (n as Node2D).global_position
		if type == "v6_task":
			if not (n as Node2D).visible or String(d.get("who", "hero")) != "hero":
				continue
			match String(n.call("missing")):
				"needs":
					var need := _unmet(d.get("needs", []), deep)
					if not need.is_empty():
						return need
				"carry":
					return _carry(String(d.carry), n)
				"piece":
					return _piece(d.pieces, n)
			return _mark(at, "strike" if d.has("strike") else ("dive" if bool(d.get("swim", false)) else "hold"), n, flag)
		var need2 := _unmet(d.get("needs", []), deep)
		if not need2.is_empty():
			return need2
		if type == "v6_basket":
			if int(st.carry.get("stone", 0)) <= 0:
				return _carry("stone", n)
			return _mark(at, "hold", n, flag, 290.0)
		if n.has_method("next_step"):                 # (a thing of several places says itself which one is next)
			var ns: Dictionary = n.call("next_step")
			if not ns.is_empty():
				return _mark(ns.at, String(ns.get("kind", "go")), n, flag + String(ns.get("id", "")), float(ns.get("up", 130.0)))
		if other.is_empty():
			var kind: String = {"v6_target": "shoot", "v6_item": "go"}.get(type, "go")
			if type == "v6_item":
				other = _mark(at, "go", n, flag, 84.0)
			elif type == "v6_target":
				other = _mark(at, kind, n, flag, 70.0)
	return other


func _carry(kind: String, asks: Node2D) -> Dictionary:
	var a: Vector2 = (level.hero as HeroBody).global_position
	var best: Node2D = null
	for n in get_tree().get_nodes_in_group("v6_item"):
		if String(n.d.kind) == kind and not bool(n.taken) and st.all_of(n.d.get("needs", [])) \
				and (best == null or (n as Node2D).global_position.distance_to(a) < best.global_position.distance_to(a)):
			best = n
	if best != null:
		return _mark(best.global_position, "go", best, "item" + str(best.get_instance_id()), 84.0)
	for n in get_tree().get_nodes_in_group("v6_task"):        # (somebody makes it)
		if (n.d.get("give", {}) as Dictionary).has(kind) and not bool(n.done):
			return _provider(String(n.d.flag), 1)
	return _mark(asks.global_position, "go", asks, "carry" + kind)


func _piece(ids: Array, asks: Node2D) -> Dictionary:
	for id in ids:
		if Pieces.has(String(id)):
			continue
		for n in get_tree().get_nodes_in_group("v6_piece"):
			if String(n.d.id) == String(id) and not bool(n.taken):
				return _mark((n as Node2D).global_position, "go", n, "piece" + String(id), 84.0)
	return _mark(asks.global_position, "go", asks, "piece")


# ------------------------------------------------------------------------------------------------ does he get on?
## he failed here (a hit, a fall, a mistake)
func fail(at: Vector2) -> void:
	_fails.append(at)
	if _fails.size() > 12:
		_fails.pop_front()
	var n := 0
	for p in _fails:
		if (p as Vector2).distance_to(at) < NEAR:
			n += 1
	if n >= FAILS:
		_fails = _fails.filter(func(p): return (p as Vector2).distance_to(at) >= NEAR)
		_more()


## one step more
func _more() -> void:
	stage = mini(stage + 1, 2)
	stage_t = 0.0
	idle = 0.0
	shown[stage] = int(shown.get(stage, 0)) + 1
	Snd.play("dew", -8.0, 0.8)
	if stage == 1:
		var g := st.goal()
		var key := String(g.get("key", "")) + "_hint"
		if not g.is_empty() and Strings.t(key) != key and Strings.t(key) != "":
			level.kid_say(Strings.t(key), 4.0, key, "guide")
	else:
		_show(String(target.get("kind", "go")), 4.5)


func _show(kind: String, secs: float) -> void:
	if kind == "wait":
		return
	demo = kind
	demo_t = secs


func _process(delta: float) -> void:
	if level == null or level.hero == null or bool(level.get("_finished")):
		target = {}
		return
	target = resolve()
	V6.goal_at = target.get("at", Vector2.INF)
	var key := String(target.get("key", ""))
	if key != _was:                                  # a step done: from the beginning again
		_was = key
		_best = INF
		idle = 0.0
		stage = 0
		demo = ""
		demo_t = 0.0
	var a: HeroBody = st.actor()
	if a == null or target.is_empty():
		return
	var d: float = a.global_position.distance_to(target.foot)
	if d < _best - 120.0:
		_best = d
		idle = 0.0
		if stage == 1:
			stage = 0
	if String(target.kind) == "wait" or level.hero.frozen or bool(a.get_meta("working", false)):
		idle = 0.0
	idle += delta
	stage_t += delta
	if idle > (IDLE if stage == 0 else IDLE * 0.6):
		_more()
	if stage > 0 and stage_t > 9.0 and demo_t <= 0.0 and idle < 1.0:
		stage = 0
	demo_t = maxf(0.0, demo_t - delta)
	if demo_t <= 0.0:
		demo = ""
	# the first time an action comes up it is shown, when he is there
	var kind := String(target.kind)
	if demo == "" and not taught.has(kind) and kind != "wait" and (d < 240.0 or kind in ["back", "power"] or (kind == "go" and level.hero.is_on_floor())):
		_learn(kind)
		_show(kind, DEMO)
	elif demo == "" and stage == 0 and kind in ["call", "pal"] and not taught.has(kind + "2") and d < 240.0 and idle > 6.0:
		_learn(kind + "2")
		_show(kind, DEMO)


static func _yes(v: Variant) -> bool:
	return v is bool and v
