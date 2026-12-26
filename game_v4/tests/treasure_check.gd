extends "res://tests/v6_base.gd"
## TASK_46 (H11, V7 «اتاق گنج»): the treasure room behind a cracked wall opens only with its aux creature's power (L3-A: Shardling);
## the free trial lends the creature once (per creature, for the whole save) and it leaves after; the reward is only coins,
## material and a skin piece (never something the way needs). Every treasure in every level is checked for its reward keys.
##   godot --headless --path . --fixed-fps 60 -s res://tests/treasure_check.gd

const ALLOWED := ["coins", "materials", "skin"]


func run() -> void:
	# 1) rewards in the data: only coins / materials / skin, and no gate, task or arena waits on a treasure
	var dir := DirAccess.open("res://data/levels")
	var n := 0
	for f in dir.get_files():
		if not f.ends_with(".json"):
			continue
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/" + f))
		for d in data.get("props", []):
			if String(d.get("type", "")) == "v6_treasure":
				n += 1
				var bad: Array = (d.get("reward", {}) as Dictionary).keys().filter(func(k): return not ALLOWED.has(String(k)))
				ok(bad.is_empty() and not d.has("set") and not d.has("flag"), "%s: the treasure (%s) gives only coins / material / skin %s and sets no flag" % [f, d.aux, str(d.get("reward", {}))])
	ok(n >= 1, "%d treasure rooms in the levels" % n)

	OS.set_environment("NO_AUX", "")
	Flow.complete("ch01_l2_b", 3, 0)               # Shardling's card opens after L2-B
	await load_level("ch01_l3_a")
	var t: Node2D = prop("v6_treasure")
	var hud = level.v6.get_meta("hud")
	ok(t.body != null and not t.open, "the room is closed by its cracked wall (a solid body)")
	ok(not t.can_open("nimbeak") and not t.can_open("brinelet") and t.can_open("shardling"), "only Shardling's power opens it")
	# 2) away from it: no trial offered
	put(t.global_position.x - 700.0, 900.0)
	await secs(0.5)
	ok(hud.trial_door() == null, "far from the room the aux button offers nothing")
	# 3) beside it, with no Shardling: the free trial
	put(t.global_position.x - 120.0, t.global_position.y - 100.0)
	await secs(0.6)
	ok(hud.trial_door() == t and hud.has_aux_button(), "beside the room (no Shardling) the aux button offers the free trial")
	var c0 := Economy.coins()
	ok(hud.press_aux(), "the trial lends Shardling")
	await secs(0.5)
	ok(t.open and t.body == null or t.open and not is_instance_valid(t.body), "the lent Shardling breaks the wall")
	ok(Inventory.aux_trial_used("shardling"), "the trial is spent")
	await secs(3.0)
	var lent := AuxMate.of(level)
	ok(lent == null or bool(lent.trial) and lent._leave >= 0.0, "the lent creature leaves after the room is open")
	# 4) the reward
	var at: Vector2 = t.chest_at()
	put(at.x, at.y - 100.0)
	await secs(0.6)
	ok(t.taken and Economy.coins() - c0 == int(t.d.reward.coins), "the chest: +%d coins" % (Economy.coins() - c0))
	ok(Inventory.material("iron") >= 1 and Inventory.skin_pieces(String(t.d.reward.skin)) > 0, "the chest: iron and the skin piece %s" % t.d.reward.skin)
	ok(Inventory.treasure_taken(t.key()), "the room remembers it was taken")
	# 5) the trial is once: a second room of the same creature offers no trial
	await load_level("ch01_l3_a")
	var t2: Node2D = prop("v6_treasure")
	ok(t2.open, "reloaded: the taken room stays open")
	var other := V6.make({"type": "v6_treasure", "x": t2.global_position.x - 420.0, "y": t2.global_position.y, "aux": "shardling", "key": "test_second_room", "reward": {"coins": 1}}, level)
	level.add_child(other)
	await secs(0.3)
	put(other.global_position.x - 120.0, other.global_position.y - 100.0)
	await secs(0.6)
	ok(not other.offers_trial() and not other.open, "a second Shardling room offers no second trial")
	# 6) owned and equipped: its own power opens it
	Economy.add_coins(1000)
	ok(Inventory.buy_aux("shardling") and Inventory.aux() == "shardling", "Shardling bought (450 coins) and in the slot")
	await load_level("ch01_l3_a")
	var other2 := V6.make({"type": "v6_treasure", "x": 3060.0, "y": 560.0, "aux": "shardling", "key": "test_second_room", "reward": {"coins": 1}}, level)
	level.add_child(other2)
	await secs(0.3)
	put(other2.global_position.x - 70.0, other2.global_position.y - 100.0)
	await secs(1.2)
	var mate := AuxMate.of(level)
	ok(mate != null and String(mate.id) == "shardling" and not mate.trial, "the owned Shardling follows the grandfather")
	ok(mate != null and mate.use() and other2.open, "its power (crack_wall) opens the room")
	await l3b_nest()
	await l4a_flooded()
	await l4b_shardling()
	await l5a_hive()
	await l5b_rooms()
	await l6b_cellar()
	await l8a_horns()
	await unload()


## TASK_51 (L8-A): the dark nook under the slope: only Dustwing's pollen light opens its gift; never needed
func l8a_horns() -> void:
	print("--- L8-A the dark nook")
	OS.set_environment("NO_AUX", "")
	Economy.add_coins(3000)
	Flow.complete(String(Inventory.aux_def("dustwing").open_after), 3, 0)
	Inventory.buy_aux("dustwing")
	Inventory.equip_aux("dustwing")
	await load_level("ch01_l8_b")
	var nb: Node2D = prop("v6_treasure")
	ok(nb != null and String(nb.d.aux) == "nimbeak" and not nb.open and nb.can_open("nimbeak") and not nb.can_open("dustwing"), "L8-B: the cloud nest is shut, only Nimbeak opens it")
	ok(int(nb.d.reward.coins) == 200 and String(nb.d.reward.skin) == "skin_pilo_hornlight", "L8-B: the reward is 200 coins and Pilo's hornlight skin")
	await load_level("ch01_l8_a")
	var t: Node2D = prop("v6_treasure")
	ok(t != null and String(t.d.aux) == "dustwing" and not t.open and t.can_open("dustwing") and not t.can_open("shardling"), "L8-A: the nook's gift is shut, only Dustwing's light opens it")
	ok(int(t.d.reward.coins) == 200 and int(t.d.reward.materials.guardian_part) == 1 and String(t.d.reward.skin) == "skin_gf_clockmaker_coat", "L8-A: the reward is 200 coins, 1 guardian part, the clockmaker's coat piece")
	put(t.global_position.x + 60.0, t.global_position.y - 100.0)
	await secs(1.2)
	var mate := AuxMate.of(level)
	ok(mate != null and String(mate.id) == "dustwing" and mate.use() and t.open, "L8-A: the owned Dustwing's power opens it")
	var c0 := Economy.coins()
	var at: Vector2 = t.chest_at()
	put(at.x, at.y - 100.0)
	await secs(0.6)
	ok(t.taken and Economy.coins() - c0 == 200 and Inventory.skin_pieces("skin_gf_clockmaker_coat") > 0, "L8-A: the chest: +%d coins and the skin piece" % (Economy.coins() - c0))


## TASK_46 part B: the Nimbeak cloud nest over the slide landing of L3-B: only Nimbeak's puff opens its cloud door; the free
## trial lends it once; owned, its double jump beside the door opens it (the reward is coins / iron / a skin piece only)
func l3b_nest() -> void:
	print("--- L3-B the Nimbeak cloud nest")
	OS.set_environment("NO_AUX", "")
	await load_level("ch01_l3_b")
	var t: Node2D = prop("v6_treasure")
	ok(t != null and String(t.d.aux) == "nimbeak" and not t.open and t.body != null, "L3-B: the cloud nest is shut by its cloud door")
	ok(t.can_open("nimbeak") and not t.can_open("shardling"), "L3-B: only Nimbeak opens it (Shardling, now owned, does not)")
	var hud = level.v6.get_meta("hud")
	put(t.global_position.x - 110.0, t.global_position.y - 100.0)
	await secs(0.6)
	ok(hud.trial_door() == t, "L3-B: beside the nest (no Nimbeak) the aux button offers the free trial")
	var c0 := Economy.coins()
	ok(hud.press_aux(), "L3-B: the trial lends Nimbeak")
	await secs(0.6)
	ok(t.open, "L3-B: the lent Nimbeak puffs the cloud door away")
	var at: Vector2 = t.chest_at()
	put(at.x, at.y - 100.0)
	await secs(0.6)
	ok(t.taken and Economy.coins() - c0 == int(t.d.reward.coins), "L3-B: the nest chest +%d coins, skin piece %s" % [Economy.coins() - c0, t.d.reward.skin])
	# owned: its double jump beside a second cloud door opens it
	Economy.add_coins(1000)
	ok(Inventory.buy_aux("nimbeak"), "L3-B: Nimbeak bought (300 coins)")
	Inventory.equip_aux("nimbeak")
	await load_level("ch01_l3_b")
	var other := V6.make({"type": "v6_treasure", "x": 2290.0, "y": 1060.0, "aux": "nimbeak", "key": "test_nest_2", "reward": {"coins": 1}}, level)
	level.add_child(other)
	await secs(0.3)
	put(other.global_position.x - 90.0, 1150.0)
	await secs(1.2)
	var mate := AuxMate.of(level)
	ok(mate != null and String(mate.id) == "nimbeak", "L3-B: the owned Nimbeak follows Arsam (slot: %s)" % Inventory.aux())
	var used := false
	for tries in 3:                                      # (a jump, then the aux button while in the air; again if it landed first)
		if used:
			break
		level.control.jump_power = 1.0
		for f in 40:
			await process_frame
			if mate != null and not level.hero.is_on_floor() and level.hero.velocity.y < 0.0:
				used = mate.use()
				break
		await secs(1.0)
	ok(used and other.open, "L3-B: its double jump beside the cloud door opens it")


## TASK_47 (L4-A): the flooded tunnel under the hall: ~3200 px of water with no air pocket. With the hero's own 8 s of air the
## chest is out of reach (the rescue bubble takes him back first); Kimar's dive (here his free trial) or Brinelet's air reaches it
func l4a_flooded() -> void:
	print("--- L4-A the flooded tunnel (Kimar / Brinelet)")
	OS.set_environment("NO_AUX", "1")
	Inventory.awaken("pilo_elder")
	Flow.complete("ch01_l3_a", 3, 0)              # (Kimar's and Brinelet's cards open after L3-A)
	await load_level("ch01_l4_a")
	var t: Node2D = prop("v6_treasure")
	ok(t != null and t.open and t.body == null and String(t.d.aux) == "brinelet", "L4-A: the chest lies open at the end of the flooded tunnel (the water is its door)")
	var kz0: Node2D = prop("v6_helper_zone")
	ok(absf(float(kz0.d.mouth) - t.global_position.x) <= 1200.0, "L4-A (Q145): the swim from the dive hole to the chest is %.0f px (<= 1200)" % absf(float(kz0.d.mouth) - t.global_position.x))
	var gr: Node2D = prop("v6_grate")
	var pk: Node2D = prop("l1_airpocket")
	ok(gr != null and pk != null and absf(pk.global_position.x - (float(kz0.d.mouth) + t.global_position.x) * 0.5) < 250.0, "L4-A (Q145): an air pocket half way (x %.0f) under a root grate" % (pk.global_position.x if pk != null else 0.0))
	var r0 := await _swim_to_chest(t, false)
	ok(not t.taken and r0 > 0, "L4-A: on his own 8 s of air against the current he does not reach it (the rescue bubble took him back %d time(s))" % r0)
	ok(not gr.open and gr.body != null, "L4-A (Q145): on his own the grate stays shut: the air pocket cannot be reached")
	await secs(3.0)
	await load_level("ch01_l4_a")
	t = prop("v6_treasure")
	var hud = level.v6.get_meta("hud")
	var kz: Node2D = prop("v6_helper_zone")
	put(2680.0, 2300.0)
	await secs(0.6)
	ok(kz.offers_trial() and hud.trial_door() == kz, "L4-A: at the dive hole the aux button offers Kimar's free trial")
	ok(hud.press_aux() and kz.present(), "L4-A: the trial lends Kimar")
	var c0 := Economy.coins()
	await secs(0.2)
	ok(prop("v6_grate").open, "L4-A (Q145): with Kimar the roots of the grate draw aside")
	await _swim_to_chest(t, false)
	ok(t.taken and Economy.coins() - c0 == int(t.d.reward.coins), "L4-A: with Kimar's dive (air x%.1f) the chest is reached: +%d coins, iron, %s" % [level.hero.air_k, Economy.coins() - c0, t.d.reward.skin])
	# Brinelet (owned, in the slot): its lamp gives 5 s more air, used once on the way
	OS.set_environment("NO_AUX", "")
	Economy.add_coins(1000)
	Inventory.buy_aux("brinelet")
	Inventory.equip_aux("brinelet")
	await load_level("ch01_l4_a")
	await secs(0.2)
	ok(prop("v6_grate").open, "L4-A (Q145): with Brinelet in the slot the grate opens too")
	var pk2: Node2D = prop("l1_airpocket")
	var h2: HeroBody = level.v6.actor()
	var best := 0.0
	for i in 40:                                  # (held in the hollow under the arch, as a player swimming down into it)
		h2.global_position = pk2.global_position + Vector2(0, -12)
		h2.velocity = Vector2.ZERO
		if i == 5:
			h2.breath = 1.0
		await process_frame
		best = maxf(best, h2.breath) if i > 5 else best
	h2.breath = best
	ok(h2.breath > 3.0, "L4-A (Q145): in the pocket under the grate he gets his air back (%.1f s)" % h2.breath)
	var t2 := V6.make({"type": "v6_treasure", "x": 1720.0, "y": 3050.0, "aux": "brinelet", "wall": false, "room": 160, "key": "test_flooded_2", "reward": {"coins": 1}}, level)
	level.add_child(t2)
	await secs(0.3)
	await _swim_to_chest(t2, true)
	ok(t2.taken, "L4-A: with Brinelet's air (%.1f s + its lamp) the chest is reached too" % (HeroBody.BREATH_MAX * level.hero.air_k))


## dive in at the hole by the deep tunnel's east end and swim west along the bed; true = rescued count
func _swim_to_chest(t: Node2D, lamp: bool) -> int:
	var a: HeroBody = level.v6.actor()
	var w := 0.0
	while a.frozen and w < 10.0:                     # (a rescue still under way finishes first)
		await process_frame
		w += 1.0 / 60.0
	a.global_position = Vector2(2830.0, 2480.0)       # (in at the dive hole: down first, then west along the bed)
	a.velocity = Vector2.ZERO
	a.breath = HeroBody.BREATH_MAX * a.air_k
	var d0 := 0.0
	while (not a.swimming or d0 < 0.4) and d0 < 3.0:
		level.control.run = 0.0
		await process_frame
		d0 += 1.0 / 60.0
	var rescued := 0
	var was := false
	var time := 0.0
	var stuck := false
	var last_x := a.global_position.x
	while time < 22.0 and not bool(t.taken):
		var dx: float = t.global_position.x - a.global_position.x
		level.control.run = signf(dx) if absf(dx) > 20.0 else 0.0
		if a.swimming and absf(dx) < 260.0 and t.global_position.y > a.global_position.y + 30.0 and Engine.get_process_frames() % 10 == 0:
			level.control.drop = true                 # (down to the chest on the bed, as a player diving to it)
		if Engine.get_process_frames() % 20 == 0:
			stuck = absf(a.global_position.x - last_x) < 4.0
			last_x = a.global_position.x
		if a.swimming and stuck and absf(dx) > 60.0 and Engine.get_process_frames() % 20 == 0:
			level.control.jump_power = 1.0            # (held against a lip: a stroke up, as a player would)
		if Engine.get_process_frames() % 60 == 0 and OS.get_environment("TRACE") != "":
			print("     t %.1f pos %s breath %.1f swim %s air_k %.2f frozen %s vx %.0f drift %.0f" % [time, a.global_position.round(), a.breath, a.swimming, a.air_k, a.frozen, a.velocity.x, a.drift_x])
		if a.frozen and not was:
			rescued += 1
		was = a.frozen
		if rescued > 0 and not a.frozen and not a.swimming:
			break
		if lamp and a.swimming and a.breath < 2.0:
			var mate := AuxMate.of(level)
			if mate != null:
				mate.use()
		await process_frame
		time += 1.0 / 60.0
	level.control.run = 0.0
	print("   swim: %.1f s, x %.0f, taken %s, rescued %d, air_k %.2f" % [time, a.global_position.x, bool(t.taken), rescued, a.air_k])
	await secs(0.5)
	return rescued


## TASK_47 (L4-B): the Shardling wall in S3 of the shaft: only Shardling's power breaks it (its trial was spent in L3-A; here
## the owned, equipped Shardling opens it); the chest gives 80 coins, 2 iron and the piece of Pilo's tail-shell skin
func l4b_shardling() -> void:
	print("--- L4-B the Shardling wall (S3)")
	OS.set_environment("NO_AUX", "")
	Inventory.equip_aux("shardling")                # (Brinelet was put in the slot for L4-A's tunnel; Shardling is owned since L3-A)
	await load_level("ch01_l4_b")
	var t: Node2D = prop("v6_treasure")
	ok(t != null and String(t.d.aux) == "shardling" and not t.open and t.body != null, "L4-B: the room is shut by its cracked wall")
	ok(t.can_open("shardling") and not t.can_open("nimbeak") and not t.can_open("brinelet"), "L4-B: only Shardling opens it")
	ok(int(t.d.reward.coins) == 80 and int(t.d.reward.materials.iron) == 2 and String(t.d.reward.skin) == "skin_pilo_tailshell", "L4-B: the reward is 80 coins, 2 iron, Pilo's tail-shell skin piece")
	put(t.global_position.x - 70.0, t.global_position.y - 100.0)
	await secs(1.2)
	var mate := AuxMate.of(level)
	ok(mate != null and String(mate.id) == "shardling" and mate.use() and t.open, "L4-B: the owned Shardling's power opens the room")
	var c0 := Economy.coins()
	var at: Vector2 = t.chest_at()
	put(at.x, at.y - 100.0)
	await secs(0.6)
	ok(t.taken and Economy.coins() - c0 == 80 and Inventory.skin_pieces("skin_pilo_tailshell") > 0, "L4-B: the chest: +%d coins and the skin piece" % (Economy.coins() - c0))


## TASK_48 (L5-B): Rootstomp's room left of the tree's foot and the Burrling tunnel under the hollow: each only by its own
## creature's power, neither is needed
func l5b_rooms() -> void:
	print("--- L5-B the Rootstomp room and the Burrling tunnel")
	OS.set_environment("NO_AUX", "")
	for row in [["rootstomp", "ch01_l5_b_rootstomp", 100, "silver"], ["burrling", "ch01_l5_b_burrling", 80, "iron"]]:
		var who := String(row[0])
		Economy.add_coins(3000)
		Flow.complete(String(Inventory.aux_def(who).open_after), 3, 0)      # (his card is open)
		Inventory.buy_aux(who)
		Inventory.equip_aux(who)
		await load_level("ch01_l5_b")
		var t: Node2D = prop("v6_treasure", func(d): return String(d.aux) == who)
		ok(t != null and not t.open and t.body != null and t.can_open(who) and not t.can_open("shardling"), "L5-B: the %s room is shut, only %s opens it" % [who, who])
		var need := false
		for d in level.data.props:
			for f in d.get("needs", []):
				if String(f) == String(row[1]):
					need = true
		ok(not need, "L5-B: nothing on the way needs the %s room" % who)
		ok(int(t.d.reward.coins) == int(row[2]) and int((t.d.reward.materials as Dictionary).get(String(row[3]), 0)) == 1, "L5-B: the %s reward %s" % [who, str(t.d.reward)])
		put(t.global_position.x - 70.0, t.global_position.y - 100.0)
		level.hero.facing = 1.0
		await secs(1.2)
		var mate := AuxMate.of(level)
		ok(mate != null and String(mate.id) == who and mate.use() and t.open, "L5-B: the owned %s opens it" % who)
		var c0 := Economy.coins()
		var at: Vector2 = t.chest_at()
		put(at.x, at.y - 100.0)
		await secs(0.8)
		ok(t.taken and Economy.coins() - c0 == int(row[2]), "L5-B: the chest: +%d coins (at %s)" % [Economy.coins() - c0, str(level.hero.global_position)])
		await unload()


## TASK_49 (L6-B): the sunken cellar under S3 (Brinelet's lamp opens it; her free trial was for L4-A, here the owned one):
## down the vine through the walkway, the chest, and up again the same way. Never needed.
func l6b_cellar() -> void:
	print("--- L6-B the sunken cellar (Brinelet)")
	OS.set_environment("NO_AUX", "")
	Economy.add_coins(3000)
	Flow.complete(String(Inventory.aux_def("brinelet").open_after), 3, 0)
	Inventory.buy_aux("brinelet")
	Inventory.equip_aux("brinelet")
	Inventory.equip_aux("")
	await load_level("ch01_l6_b")
	var t: Node2D = prop("v6_treasure")
	ok(t != null and not t.open and t.body != null and t.can_open("brinelet") and not t.can_open("shardling"), "L6-B: the cellar's far room is shut, only Brinelet opens it")
	ok(int(t.d.reward.coins) == 120 and int(t.d.reward.materials.silver) == 1 and String(t.d.reward.skin) == "skin_pilo_mushroom", "L6-B: the reward is 120 coins, 1 silver, the mushroom Pilo skin piece")
	put_now(3340.0, 2000.0)
	await secs(0.3)
	await _swim_to(Vector2(3560.0, 2420.0), 6.0)
	ok(level.hero.swimming and level.hero.global_position.y > 2300.0, "L6-B: real water: he dives into the cellar (at %s)" % str(level.hero.global_position.round()))
	ok(level.hero.breath < HeroBody.BREATH_MAX - 0.2, "L6-B: under water the air runs down (%.1f s left)" % level.hero.breath)
	await _swim_to(Vector2(3720.0, 2450.0), 2.5)
	ok(level.hero.global_position.x < 3600.0, "L6-B: without Brinelet the root curtain bars the deep end (x %.0f)" % level.hero.global_position.x)
	await _swim_to(Vector2(3455.0, 2545.0), 4.0)
	var low: float = level.hero.breath
	await secs(1.0)
	ok(level.hero.in_pocket != null and level.hero.breath >= low, "L6-B: the air pocket under the arch gives air (%.1f -> %.1f)" % [low, level.hero.breath])
	await _swim_to(Vector2(3360.0, 2040.0), 6.0)
	await _swim_to(Vector2(3330.0, 1900.0), 3.0, true)
	await secs(0.5)
	ok(level.hero.global_position.y < 2040.0 and not level.hero.swimming, "L6-B: out of the water again (at %s)" % str(level.hero.global_position.round()))
	Inventory.equip_aux("brinelet")
	await load_level("ch01_l6_b")
	t = prop("v6_treasure")
	put_now(3340.0, 2000.0)
	await secs(0.3)
	await _swim_to(Vector2(3530.0, 2440.0), 6.0)
	var mate := AuxMate.of(level)
	var before: float = level.hero.breath
	var used: bool = mate != null and String(mate.id) == "brinelet" and mate.use()
	ok(used and level.hero.breath >= before + 4.9 and t.open, "L6-B: Brinelet's lamp under water: +5 s air (%.1f -> %.1f) and the curtain opens" % [before, level.hero.breath])
	var c0 := Economy.coins()
	await _swim_to(Vector2(t.chest_at().x, 2460.0), 4.0)
	await secs(0.3)
	ok(t.taken and Economy.coins() - c0 == 120, "L6-B: swum to the chest: +%d coins" % (Economy.coins() - c0))
	await _swim_to(Vector2(3360.0, 2040.0), 8.0)
	await _swim_to(Vector2(3330.0, 1900.0), 3.0, true)
	await secs(0.5)
	ok(level.hero.global_position.y < 2040.0 and level.lives_lost == 0, "L6-B: and back up, no heart lost (at %s)" % str(level.hero.global_position.round()))


## swim with the inputs a finger gives: left / right, a stroke up (jump), a dive (drop)
func _swim_to(at: Vector2, limit: float, leap := false) -> void:
	var time := 0.0
	var cool := 0.0
	while time < limit:
		var a: HeroBody = level.hero
		var dx := at.x - a.global_position.x
		var dy := at.y - a.global_position.y
		if absf(dx) < 16.0 and absf(dy) < 30.0 and not leap:
			break
		level.control.run = clampf(dx / 60.0, -1.0, 1.0)
		level.control.drop = dy > 40.0
		cool -= 1.0 / 60.0
		if dy < -40.0 and cool <= 0.0:
			level.control.jump_power = 1.0
			cool = 0.35
		await physics_frame
		time += 1.0 / 60.0
	level.control.run = 0.0
	level.control.drop = false


func put_now(x: float, y: float) -> void:
	level.hero.global_position = Vector2(x, y - 4.0)
	level.hero.velocity = Vector2.ZERO


func _vine(down: bool, y: float) -> bool:
	var time := 0.0
	while time < 8.0:
		var a: HeroBody = level.hero
		if a.is_on_floor() and absf(a.global_position.y - y) < 40.0:
			level.control.holding = false
			return true
		level.control.holding = not down
		level.control.drop = down and Engine.get_process_frames() % 10 == 0
		level.control.run = 0.0 if down or a.global_position.y > y - 40.0 else 0.6
		await process_frame
		time += 1.0 / 60.0
	level.control.holding = false
	return false


## TASK_48 (L5-A): Zago's beehive (a helper zone, not a v6_treasure): over the hollow's chest the angry hive stings; only his
## honey smoke (owned, or his one free trial) calms the bees. The chest: 100 coins, 1 silver, the «کلاه کندوی» skin. Never needed.
func l5a_hive() -> void:
	print("--- L5-A Zago's beehive")
	OS.set_environment("NO_AUX", "1")
	await load_level("ch01_l5_a")
	var hz: Node2D = prop("v6_helper_zone", func(d): return String(d.get("helper", "")) == "zago")
	var rw: Dictionary = hz.d.get("reward", {})
	ok(int(rw.get("coins", 0)) == 100 and int((rw.get("materials", {}) as Dictionary).get("silver", 0)) == 1 and String(rw.get("skin", "")) == "skin_gf_hive_hat", "L5-A: the hive's chest is 100 coins, 1 silver, the hive-hat skin %s" % str(rw))
	ok(Strings.t("skin_gf_hive_hat") != "skin_gf_hive_hat", "L5-A: the skin has its name in strings_fa (%s)" % Strings.t("skin_gf_hive_hat"))
	var need := false
	for d in level.data.props:
		for f in d.get("needs", []):
			if String(f) == hz.key() or String(f).begins_with("zago"):
				need = true
	ok(not need, "L5-A: nothing on the way needs the hive (optional, H11)")
	var c0 := Economy.coins()
	var at: Vector2 = hz.chest_at()
	put(at.x, at.y - 100.0)
	level.health = 6
	await secs(2.0)
	ok(not hz.taken and Economy.coins() == c0, "L5-A: without Zago the chest is not taken (the bees sting %d times)" % hz.stings)
	level.health = 6
	put(float(hz.d.x0) - 250.0, at.y - 100.0)
	await secs(0.3)
	ok(hz.try_free(), "L5-A: Zago's free trial")
	put(at.x, at.y - 100.0)
	await secs(1.0)
	ok(hz.taken and Economy.coins() - c0 == 100 and Inventory.treasure_taken(hz.key()), "L5-A: with his honey smoke: +%d coins, taken once" % (Economy.coins() - c0))
	await unload()
	await load_level("ch01_l5_a")
	hz = prop("v6_helper_zone", func(d): return String(d.get("helper", "")) == "zago")
	ok(hz.taken, "L5-A: the hive's chest stays taken on the next visit")
	await unload()
