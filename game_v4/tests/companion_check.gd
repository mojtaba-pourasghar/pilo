extends Node
## TASK_43 row 7: the rules of the companions (data/companions.json through CompanionState).
##   godot --headless --path game_v4 --fixed-fps 60 res://tests/companion_check.tscn
var fails := 0
var checks := 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)


func _ready() -> void:
	for k in ["PROGRESS_PATH", "EC_PATH"]:
		var f := OS.get_user_data_dir() + "/cc_%s.json" % k.to_lower()
		DirAccess.remove_absolute(f)
		OS.set_environment(k, f)
	Economy._ready_done = false
	var d := Inventory.companions()
	for id in d.companions:
		var def: Dictionary = d.companions[id]
		for n in def.names:
			ok(Strings.t(String(n)) != String(n), "%s: the name %s is in strings_fa.json" % [id, n])
		for p in def.powers:
			ok((def.powers[p].value as Array).size() == int(d.power_levels), "%s.%s has a value for every level" % [id, p])
	var c := CompanionState.new("pilo", 1)
	ok(c.size_px() < CompanionState.new("pilo", 3).size_px(), "three sizes, growing")
	ok(c.can_use("small_gap") and not c.can_use("hold_platform"), "stage 1: small gap yes, holding a platform not yet")
	ok(c.use("spark") == 2.0 and c.state == "attack", "the spark stuns 2 s and shows the attack state")
	c.update(2.0)
	ok(c.state == "calm", "the attack state ends")
	while c.can_use("spark"):
		c.use("spark")
	ok(c.energy < 25.0 and c.can_use("weight_plate"), "no energy: no spark, the puzzle power still works")
	c.collect_spark()
	ok(c.can_use("spark"), "a time spark fills the bar")
	ok(c.order("stay") and c.command == "stay" and not c.order("sing"), "stay and come are the only commands")
	c.update(2.0, true)
	ok(c.state == "calm", "a companion told to stay does not take the moving shape")
	ok(c.evolve() and c.state == "evolve" and c.stage == 2 and not c.can_use("spark"), "evolving: stage 2, no power while it lasts")
	c.update(3.0)
	c.collect_spark()
	ok(c.can_use("hold_platform") and not c.can_use("small_gap"), "stage 2: holds a platform, no longer fits the small gap")
	ok(Inventory.stage("pilo") == 1 and Inventory.stage("pilo_elder") == 0, "Pilo comes with the story; the old-world cub must be woken")
	Flow.complete("ch01_l2_b", 1, 0)
	ok(Inventory.stage("pilo") == 2, "stage 2 is the free gift at the end of L2B")
	# Q157: spore_ease, the general companion ability: every spore cloud slows 30 % less with it, and exactly as before without
	for with_moth in [false, true]:
		if with_moth:
			Economy.add_coins(2000)
			Flow.complete("ch01_l7_a", 1, 0)
			ok(Inventory.buy_aux("dustwing") and Inventory.equip_aux("dustwing"), "Dustwing is bought and sits in the slot")
		var tag := "with Dustwing" if with_moth else "without Dustwing"
		var k4 := 0.72 if with_moth else 0.6            # Stiltmurk's cloud (arena_l4_b, k 0.6)
		var k6 := 0.755 if with_moth else 0.65          # the drowsy falling spores (L6, k 0.65)
		ok(is_equal_approx(Inventory.spore_slow(0.6), k4) and is_equal_approx(Inventory.spore_slow(0.65), k6),
			"%s: a cloud leaves %.3f / %.3f of the speed" % [tag, Inventory.spore_slow(0.6), Inventory.spore_slow(0.65)])
		var ar := Arena.make("arena_l4_b", self)
		ar.manual = true
		add_child(ar)
		await get_tree().process_frame
		var h: Dictionary = ar.hero()
		var from: Vector2 = h.pos
		ar.spore = {"pos": from, "r": 100.0, "t": 9.0, "k": 0.6}
		ar.move = Vector2.RIGHT
		ar._move_hero(0.1)
		var waded: float = h.pos.x - from.x
		h.pos = from
		ar.spore = {}
		ar._move_hero(0.1)
		var free_run: float = h.pos.x - from.x
		ok(free_run > 0.0 and absf(waded / free_run - k4) < 0.01, "%s: in the arena's cloud he covers %.2f of a clear step" % [tag, waded / maxf(free_run, 0.001)])
		ar.queue_free()
		get_tree().paused = false
		await get_tree().process_frame
	# TASK_51 (Q161): the antlet: a half-heart shield in the campaign only, nothing in a race, a duel or level 1
	Flow.complete("ch01_l8_b", 1, 0)
	Economy.add_coins(2000)
	ok(Inventory.buy_aux("antlet") and Inventory.equip_aux("antlet"), "the Antlet is bought (900) and sits in the slot")
	for c2 in [["campaign", "ch01_l2_a", true], ["race", "ch01_l2_a", false], ["duel", "ch01_l2_a", false], ["campaign", "ch01_l1_a", false]]:
		var lv := FakeLevel.new()
		lv.set_meta("play_mode", c2[0])
		lv.level_id = c2[1]
		lv.hero = HeroBody.new()
		lv.add_child(lv.hero)
		add_child(lv)
		AuxMate.attach(lv)
		ok(lv.health == 6 and bool(lv.get_meta("shield_half", false)) == c2[2], "Antlet, %s %s: shield %s, hearts unchanged" % [c2[0], c2[1], str(c2[2])])
		lv.queue_free()
	Inventory.equip_aux("")
	var bare := FakeLevel.new()
	bare.level_id = "ch01_l2_a"
	bare.health = 4
	add_child(bare)
	AuxMate.attach(bare)
	ok(bare.health == 4 and AuxMate.of(bare) == null and not bare.has_meta("shield_half"), "without the Antlet there is no shield")
	await antlet_harm()
	print("companion_check: %d checks, %d failed" % [checks, fails])
	get_tree().quit(1 if fails > 0 else 0)


## the shield in a real level: the first half heart of harm is taken, once; the next harm is whole again
func antlet_harm() -> void:
	OS.set_environment("NO_CARD", "1")
	OS.set_environment("NO_INTRO", "1")
	OS.set_environment("NO_AUX", "1")
	OS.set_environment("LEVEL", "ch01_l2_a")
	var l: Node = load("res://scenes/main.tscn").instantiate()
	add_child(l)
	for i in 30:
		await get_tree().physics_frame
	l.set_meta("shield_half", true)
	l.health = 6
	l.lives_lost = 0
	l.hero.invuln = 0.0
	l.hurt(l.hero.global_position.x + 50.0, "test", 1)
	ok(l.health == 6 and l.lives_lost == 0 and not l.has_meta("shield_half"), "the first half-heart hit is taken whole by the shield")
	l.hero.invuln = 0.0
	l.hurt(l.hero.global_position.x + 50.0, "test", 1)
	ok(l.health == 5 and l.lives_lost == 1, "the next hit costs its half heart (the shield works once)")
	l.set_meta("shield_half", true)
	l.health = 6
	l.hero.invuln = 0.0
	l.hurt(l.hero.global_position.x + 50.0, "test", 2)
	ok(l.health == 5, "of a whole-heart hit the shield takes half")
	l.set_meta("shield_half", true)
	l.health = 6
	l.drown_hit()
	ok(l.health == 6 and not l.has_meta("shield_half"), "it also takes the first half heart of drowning")
	l.queue_free()
	await get_tree().process_frame
	for mode in ["campaign", "race", "none"]:                 # (and in an arena: its own half heart, the campaign only)
		var lv := FakeLevel.new()
		lv.level_id = "ch01_l8_b"
		lv.set_meta("play_mode", "campaign" if mode == "none" else mode)
		lv.hero = HeroBody.new()
		lv.add_child(lv.hero)
		add_child(lv)
		if mode != "none":
			AuxMate.spawn(lv, "antlet", false)
		var ar := Arena.make("arena_l8_b", lv)
		ar.manual = true
		lv.add_child(ar)
		await get_tree().process_frame
		var h: Dictionary = ar.hero()
		ar.hurt(h, 1)
		var first := int(h.hp)
		h.invuln = 0.0
		ar.hurt(h, 1)
		var want := [6, 5] if mode == "campaign" else [5, 4]
		ok(first == want[0] and int(h.hp) == want[1], "arena, %s: after two half-heart hits %d then %d halves" % [mode, first, int(h.hp)])
		get_tree().paused = false
		lv.queue_free()
		await get_tree().process_frame


class FakeLevel extends Node2D:
	const HEALTH_MAX := 6
	var health := 6
	var level_id := ""
	var hero: HeroBody
