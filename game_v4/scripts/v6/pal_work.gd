class_name PalWork
extends Node
## Step 132 (Q180 row 2): the work of the animals. They are always beside the hero; there is no switch to them. ONE button (the
## companion's face, bottom left) does everything: at a work place it glows, and the animal goes there by itself, does the job and comes
## back; near a creature Pilo frees it; at the door of the chosen helper animal that one opens it. The hero stays the player's all the time.
## Level data: the "calls" of "party" whose "who" is pilo / verdlin.

const ANIMALS := ["pilo", "verdlin"]
const TIRED := 7.0                ## seconds at most on the way to a job: then it is put right (never seen in a sound level)

var level: Node
var party: PartyCall
var posts: Array = []             ## the animals' work places
var at_work := {}                 ## {"p", "pal", "todo": [tasks], "task", "t"}
var done_n := 0                   ## jobs done (tests)
var used := {}                    ## post id -> times


## the animal that does this post's work, as it walks in the level
func pal(who: String) -> Companion:
	for c in pals():
		if String(c.kind_id).begins_with(who):
			return c
	return null


func pals() -> Array:
	var out: Array = []
	for c in [level.companion, level.get("second")]:
		if c != null and is_instance_valid(c) and (c as Companion).trail:
			out.append(c)
	return out


func near() -> Dictionary:
	var hero: HeroBody = level.hero
	if hero == null or party.is_switched() or not at_work.is_empty():
		return {}
	var best: Dictionary = {}
	var bd := INF
	for p in posts:
		if party.finished(p) or not level.v6.all_of(p.d.get("needs", [])) or not party.ripe(p) or pal(String(p.d.who)) == null:
			continue
		var at := party.place(p)
		var dx := absf(hero.global_position.x - at.x)
		if dx < float(p.d.get("zone", 170.0)) + 60.0 and absf(hero.global_position.y - at.y) < 170.0 and dx < bd:
			bd = dx
			best = p
	return best


## whose face the button wears now: "pilo", "verdlin", or the chosen helper animal's id
func face() -> String:
	if not at_work.is_empty():
		return String(at_work.p.d.who)
	var p := near()
	if not p.is_empty():
		return String(p.d.who)
	var a := AuxMate.of(level)
	if door() != null or (a != null and a.wanted()):
		return a.id if a != null and door() == null else (String(door().call("trial_id")) if door() != null else a.id)
	return "pilo" if pal("pilo") != null else ("verdlin" if pal("verdlin") != null else (a.id if a != null else ""))


## a treasure door that lends its animal once
func door() -> Node:
	for t in get_tree().get_nodes_in_group("v6_treasure"):
		if bool(t.call("offers_trial")):
			return t
	return null


## the button glows: there is work here for one of them
func glows() -> bool:
	if not at_work.is_empty():
		return false
	var a := AuxMate.of(level)
	return not near().is_empty() or door() != null or (a != null and a.wanted())


## the companion button
func press() -> bool:
	if party.is_switched() or level.hero == null or level.hero.frozen:
		return false
	if not at_work.is_empty():
		return true
	var p := near()
	if not p.is_empty():
		_begin(p)
		return true
	var way := door()
	var a := AuxMate.of(level)
	if way != null and (a == null or String(a.id) != String(way.call("trial_id"))):
		return bool(way.call("try_free"))
	if a != null and a.wanted():
		return a.use()
	var fox := pal("pilo")
	if fox != null and fox.command_attack():
		return true
	if a != null:
		return a.use()
	if fox != null:                                 # nothing here for it: it answers him
		fox.cheer()
	return false


func _begin(p: Dictionary) -> void:
	var c := pal(String(p.d.who))
	c.act = "follow"
	at_work = {"p": p, "pal": c, "todo": [], "task": null, "t": 0.0, "asked": false}
	used[String(p.d.id)] = int(used.get(String(p.d.id), 0)) + 1
	for f in p.d.get("jobs", []):
		for n in get_tree().get_nodes_in_group("v6_task"):
			if String(n.d.flag) == String(f) and String(n.d.get("who", "hero")) == String(p.d.who) and not bool(n.done):
				at_work.todo.append(n)
	c.wear(int(p.d.get("form", 0)))
	Snd.play("dew", -4.0, 1.3)
	_next()


func _next() -> void:
	var c: Companion = at_work.pal
	at_work.t = 0.0
	at_work.task = null
	while not at_work.todo.is_empty():
		var n: Node2D = at_work.todo.pop_front()
		if is_instance_valid(n) and not bool(n.done) and String(n.call("missing")) == "":
			at_work.task = n
			c.follow.go(n.global_position + Vector2(-26.0 * signf(n.global_position.x - c.global_position.x + 0.01), 0.0))
			return
	if at_work.p.d.has("ask") and not at_work.asked:
		at_work.asked = true
		c.follow.go(party.place(at_work.p))
		return
	_end()


func _end() -> void:
	var c: Companion = at_work.pal
	at_work = {}
	c.busy = ""
	c.wear(0)
	c.cheer()
	c.follow.release()


## is an animal's power at work on this job right now (V6.Task asks)
func works_on(task: Node) -> bool:
	return not at_work.is_empty() and at_work.task == task and (at_work.pal as Companion).follow.arrived()


func _physics_process(delta: float) -> void:
	if at_work.is_empty():
		return
	var c: Companion = at_work.pal
	if not is_instance_valid(c):
		at_work = {}
		return
	at_work.t = float(at_work.t) + delta
	var there := c.follow.arrived()
	c.busy = "work" if there else ""
	if at_work.task != null:
		if not is_instance_valid(at_work.task) or bool(at_work.task.done):
			done_n += 1
			_next()
		elif there and String(at_work.task.call("missing")) != "":
			_next()
		elif float(at_work.t) > TIRED:
			_end()
		return
	if at_work.asked and there:                             # a thing that takes its power by itself: when it wants it (a beat)
		var ask := String(at_work.p.d.ask).split(":")
		if party.finished(at_work.p):
			done_n += 1
			_end()
			return
		for n in get_tree().get_nodes_in_group(ask[0]):
			if n.has_method("glowing") and not (bool(n.call("glowing")) and float((n.call("now") as Vector2).y) < 0.25):
				continue
			if float(at_work.t) > 0.5 and bool(n.call("power_by", String(at_work.p.d.who), c)):
				c.follow.phase = "there"
		if float(at_work.t) > TIRED:
			_end()
