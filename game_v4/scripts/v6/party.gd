class_name Party
extends Node2D
## TASK_44 row 1 (V6_01, Q115): hero + companion + helpers. A helper does NOT follow: it waits at its HELPER POST. In the post's
## switch zone the ⇄ button shows the helper's role; control, camera and body go to the helper for a short job (≤ work_seconds,
## ≤ work_radius from the post), then come back; then a cooldown. The hero stays safe meanwhile. Data: data/party.json + the level's
## "party" {hero, companion, posts:[{id, helper, x, y}]}. (In the arena the helper is an ally, not switched: scripts/arena.)

signal switched(helper: String)
signal returned(reason: String)

const APART := 105.0            ## a waiting helper keeps this far from the hero

var level: Node2D
var cfg := {}
var posts: Array = []           ## {d, node (Node2D), rig (BlankRig)}
var active := {}                ## the post in use ({} = the hero)
var body: HeroBody = null       ## the helper's body while switched
var work_left := 0.0
var work_total := 1.0           ## the time this switch started with (the ring around the button)
var cooldown := 0.0
var switches := {}              ## post id -> times used (tests)
var _body_rig: BlankRig


static func load_cfg() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/party.json"))


func _ready() -> void:
	z_index = 4
	cfg = load_cfg()
	add_to_group("party")
	for d in (level.data.get("party", {}) as Dictionary).get("posts", []):
		var h: Dictionary = cfg.helpers[d.helper]
		var node := Node2D.new()
		node.position = Vector2(float(d.x), float(d.y))
		var y: float = level.floor_below(node.position.x, node.position.y - 200.0)
		if y < 1e8:
			node.position.y = y
		add_child(node)
		var rig := BlankRig.make(String(h.rig))
		node.add_child(rig)
		posts.append({"d": d, "node": node, "rig": rig, "h": h})


func actor() -> HeroBody:
	return body if body != null else level.hero


## "hero" or the helper's id
func actor_id() -> String:
	return String(active.d.helper) if body != null else "hero"


func is_switched() -> bool:
	return body != null


## the post whose switch zone the hero stands in ({} = none)
func near_post() -> Dictionary:
	var hero: HeroBody = level.hero
	if hero == null or body != null:
		return {}
	for p in posts:
		var at: Vector2 = p.node.global_position
		if absf(hero.global_position.x - at.x) < float(cfg.switch.zone) and absf(hero.global_position.y - at.y) < 120.0:
			return p
	return {}


func can_switch() -> bool:
	var hero: HeroBody = level.hero
	return cooldown <= 0.0 and not near_post().is_empty() and hero.is_on_floor() and hero.pose == "" and not hero.frozen


func switch_to_near() -> bool:
	if not can_switch():
		return false
	var p := near_post()
	var hero: HeroBody = level.hero
	active = p
	body = HeroBody.new()
	body.name = "HelperBody"
	body.control = level.control
	body.position = p.node.position + Vector2((p.rig as Node2D).position.x, -2)
	body.z_index = 5
	level.add_child(body)
	body.remove_from_group("hero")            # nothing (enemies, pickups, water lines) takes it for the hero
	body.add_to_group("helper_body")
	body.collision_layer = 16
	body.add_collision_exception_with(hero)   # they stand in the same place: neither pushes the other
	hero.add_collision_exception_with(body)
	body.ranged = false
	_body_rig = BlankRig.make(String(p.h.rig))
	body.add_child(_body_rig)
	p.node.visible = false
	hero.control = null
	hero.velocity.x = 0.0
	level.control.hero = body
	level.cam.set("hero", body)
	work_left = float(cfg.switch.work_seconds) + float(Inventory.helper_fx(String(p.d.helper)).work_seconds)
	work_total = work_left
	switches[p.d.id] = int(switches.get(p.d.id, 0)) + 1
	if int(switches[p.d.id]) == 1 and p.d.has("line"):
		level.say_queued(Strings.t(String(p.d.line)), 3.0, String(p.d.line))
	Snd.play("switch_role", -6.0)
	switched.emit(String(p.d.helper))
	return true


func switch_back(reason := "button") -> void:
	if body == null:
		return
	var hero: HeroBody = level.hero
	level.control.hero = hero
	hero.control = level.control
	level.cam.set("hero", hero)
	body.queue_free()
	body = null
	_body_rig = null
	active.node.visible = true
	active = {}
	cooldown = float(cfg.switch.cooldown)
	if reason == "time" or reason == "far":
		level.say_queued(Strings.t("helper_back_" + reason), 2.6, "helper_back_" + reason)
	returned.emit(reason)


func _physics_process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	var hero: HeroBody = level.hero
	var nearest: Dictionary = {}
	if hero != null:
		for p in posts:
			if nearest.is_empty() or absf(hero.global_position.x - (p.node as Node2D).global_position.x) < absf(hero.global_position.x - (nearest.node as Node2D).global_position.x):
				nearest = p
	for p in posts:
		var rig: BlankRig = p.rig
		var shown: bool = nearest.is_empty() or p == nearest
		rig.modulate.a = move_toward(rig.modulate.a, 1.0 if shown else 0.0, delta * 3.0)
		rig.pose = "idle"
		if hero != null:
			var off: float = hero.global_position.x - (p.node as Node2D).global_position.x
			var side := float(p.get("side", 0.0))
			if absf(off) >= APART:
				side = 0.0
			elif side == 0.0:
				side = -signf(off) if absf(off) > 6.0 else 1.0
			p["side"] = side                                   # (kept while he is near, so it does not hop to and fro)
			rig.position.x = move_toward(rig.position.x, 0.0 if side == 0.0 else off + side * APART, 320.0 * delta)
			rig.facing = 1.0 if hero.global_position.x > p.node.global_position.x else -1.0
		rig.tick(delta)
	if body == null:
		return
	_body_rig.facing = body.facing
	var working := body.pose == "build"
	_body_rig.pose = "work" if working else ("jump" if not body.is_on_floor() else ("run" if absf(body.velocity.x) > 300.0 else ("walk" if absf(body.velocity.x) > 40.0 else "idle")))
	_body_rig.tick(delta, body.velocity.x)
	work_left -= delta
	var post_at: Vector2 = active.node.global_position
	if body.global_position.y > float(level.BOTTOM) - 200.0 or body.swimming:
		switch_back("far")
	elif work_left <= 0.0 and not working:
		switch_back("time")
	elif absf(body.global_position.x - post_at.x) > float(cfg.switch.work_radius):
		switch_back("far")
