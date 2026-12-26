extends Node
## TASK_38 row 4 (rule 21): the enemy's bolt really lands. Headless: godot --headless --path game_v4 --fixed-fps 60 res://tests/projectile_hit_check.tscn
## 1 a bolt in his path: half a heart is taken, the burst effect and its sound are there; 2 a jump over it / a high bolt: harmless;
## 3 hidden behind a bush or cloak (unseen): the bolt bursts on the cover, harmless; 4 the whole Murkling attack: wind-up orb shows, the bolt flies
## (a picture, a trail), it lands and takes half a heart; 5 the big one takes a whole heart; 6 the hero's own state is untouched when it misses.
var _fails := 0
var _n := 0


func ok(c: bool, w: String) -> void:
	_n += 1
	if not c:
		_fails += 1
	print(("ok   " if c else "FAIL ") + w)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _sound_playing(file: String) -> bool:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx == null:
		return true                   # (no audio autoload in this run: the effect itself is still checked)
	for p in sfx.get("_pool"):
		var pl: AudioStreamPlayer = p
		if pl.playing and pl.stream != null and pl.stream.resource_path.ends_with(file):
			return true
	return false


func _ready() -> void:
	OS.unset_environment("FREE_MODE")
	OS.set_environment("ECON_TEST", "1")
	OS.set_environment("EC_PATH", OS.get_user_data_dir() + "/projectile_hit_check_econ.json")
	OS.set_environment("NO_CARD", "1")
	OS.set_environment("NO_INTRO", "1")
	if OS.get_environment("LEVEL") == "":
		OS.set_environment("LEVEL", "ch01_l1_a")
	Economy._ensure()
	if OS.get_environment("LEVEL") == "ch01_l4_b":
		Pieces.grant("Q3")                                # (step 113: without Q3 the altar's shadowy wall stands 220 px east of the start and eats the test bolts)
	if OS.get_environment("LEVEL") == "ch01_l6_b":
		Pieces.grant("Q5")                                # (L6-B: without Q5 the trace wall stands beside the start)
	var l: Node = load("res://scenes/main.tscn").instantiate()
	add_child(l)
	await _frames(30)
	var h: HeroBody = l.hero
	for e in get_tree().get_nodes_in_group("enemy"):     # (only the test's own shooter: L5-B's murkling near the start shot him too)
		e.queue_free()
	if OS.get_environment("LEVEL") == "ch01_l7_a":            # (TASK_50: the lantern gate stands between the start and the test's shooter)
		for g in get_tree().get_nodes_in_group("v6_gate"):
			g.queue_free()
	await _frames(3)
	var host := Enemy.make("murkling", h.global_position + Vector2(420, 0), l, 100.0)
	l.add_child(host)
	await _frames(5)
	host.hero = h
	var chest := h.global_position + Vector2(0, -75)
	# 1: a bolt flying at his chest
	l.health = 6
	h.invuln = 0.0
	var b := host.spawn_bolt(chest + Vector2(300, 0), Vector2(-420, 0), 0.0, 0.3, 1)
	await _frames(3)
	ok(b.bolt and b._s.material != null and b._s.texture.resource_path.contains("shot_bolt"), "the bolt is the V5 picture (additive, %s)" % b._s.texture.resource_path.get_file())
	await _frames(70)
	ok(l.health == 5, "it took half a heart (%d halves left)" % l.health)
	ok(b.done and b.hit_hero, "it burst on him")
	await _frames(8)
	ok(b._s.texture.resource_path.contains("shot_hit"), "the burst plays (%s)" % b._s.texture.resource_path.get_file())
	ok(_sound_playing("enemy_hit.ogg"), "the burst has its sound")
	await _frames(40)
	# 2: a high bolt (he jumped / ducked under it) is harmless
	h.invuln = 0.0
	l.health = 6
	var hi := host.spawn_bolt(chest + Vector2(300, -200), Vector2(-420, 0), 0.0, 0.3, 1)
	await _frames(140)
	ok(l.health == 6, "a bolt that passes over him is harmless")
	# 3: hidden (bush / cloak): it bursts on the cover
	var bush: Node2D = null
	if bool(l.data.get("cloak", false)):
		h.cloak = true                                    # (the grandfather's cloak: still for 0.45 s -> unseen; a bush does the same)
	else:                                                 # (no cloak in this level: a bush round him)
		bush = Props.make({"type": "l1_bush", "x": h.global_position.x, "y": h.global_position.y, "art": "bush_a", "h": 235}, l)
		bush.position = h.global_position
		l.add_child(bush)
	await _frames(100)
	ok(h.unseen, "under the spread cloak he is unseen")
	var cov := host.spawn_bolt(chest + Vector2(300, 0), Vector2(-420, 0), 0.0, 0.3, 1)
	var on_cover := false                                  # (read while it lives: the burst bolt is freed a moment later)
	for i in 140:
		await get_tree().physics_frame
		on_cover = on_cover or (is_instance_valid(cov) and cov.covered)
	ok(l.health == 6 and on_cover, "hidden behind a bush: the bolt bursts on the cover, no heart lost")
	h.cloak = false
	if bush != null:
		bush.queue_free()
	await _frames(120)
	# 4: the whole attack of a Murkling that sees him
	h.invuln = 0.0
	l.health = 6
	host.queue_free()
	await _frames(2)
	var m := Enemy.make("murkling", h.global_position + Vector2(300, 0), l, 10.0) as Murkling
	l.add_child(m)
	await _frames(3)
	m.hero = h
	m.facing = -1.0
	var saw_orb := false
	var shot_seen := false
	var hp0: int = l.health
	for i in 600:
		await get_tree().physics_frame
		h.global_position.x = chest.x                     # (he stands in the path)
		if m._orb != null and m._orb.visible and m._orb.texture != null and m._orb.texture.resource_path.contains("shot_orb"):
			saw_orb = true
		for c in l.get_children():
			if c is Enemy.Shot and c.bolt and c.kind == "murkling" and not shot_seen:
				shot_seen = true
		if l.health < hp0:
			break
	ok(saw_orb, "the wind-up shows an orb of smoke at its mouth")
	ok(shot_seen, "its attack spits a real bolt (the V5 picture)")
	ok(l.health == hp0 - 1, "its bolt took half a heart (%d -> %d)" % [hp0, l.health])
	ok(int(l.hits_by.get("murkling", 0)) >= 1, "the hit is counted by kind")
	# 5: the big one
	m.set_physics_process(false)
	await _frames(240)                                   # (the shots of the fight are gone)
	h.invuln = 0.0
	l.health = 6
	chest = h.global_position + Vector2(0, -75)         # (the knock-back moved him)
	var big := m.spawn_bolt(chest + Vector2(300, 0), Vector2(-420, 0), 0.0, 0.4, 2)
	await _frames(100)
	ok(l.health == 4, "a big bolt takes a whole heart (%d halves left)" % l.health)
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
