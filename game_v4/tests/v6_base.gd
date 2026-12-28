extends SceneTree
## Shared by the V6 checks (TASK_44 / TASK_45): temporary save files (never the player's), ok(), level loading, placing bodies.
## Run: godot --headless --path game_v4 --fixed-fps 60 -s res://tests/<check>.gd

var checks := 0
var fails := 0
var level: Node2D
var grant_crew := true         ## false in a check that buys them itself (set it in _init before super())


func _init() -> void:
	var dir := OS.get_user_data_dir() + "/v6check_" + OS.get_environment("V6_TAG")      # (V6_TAG: runs side by side keep their own files)
	for pair in [["EC_PATH", "eco"], ["PIECES_PATH", "pieces"], ["CARDS_PATH", "cards"], ["DEEDS_PATH", "deeds"], ["PROGRESS_PATH", "progress"]]:
		var path: String = dir + String(pair[1]) + ".json"
		if OS.get_environment("KEEP_SAVE") != "" and OS.get_environment(String(pair[0])) != "":
			continue                                   # (tests/chain_bot_l7.sh: part B goes on from the save part A left)
		OS.set_environment(String(pair[0]), path)
		DirAccess.remove_absolute(path)
	OS.set_environment("SKIP_LOADING", "1")
	OS.set_environment("OWNER_MENU", "0")        # Q170: a robot never meets the owner's test menu
	OS.set_environment("NO_INTRO", "1")
	_start.call_deferred()


func _start() -> void:
	await process_frame
	if OS.get_environment("KEEP_SAVE") == "" and grant_crew:      # step 129 (Q174): the story helpers are bought; the robots have them
		for h in Inventory.party().helpers:
			if not bool(Inventory.helper_def(h).get("optional", false)):
				Inventory.grant_helper(h)
	await run()
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func run() -> void:
	pass


func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond:
		print("ok   " + what)
	else:
		fails += 1
		print("FAIL " + what)


func load_level(id: String) -> Node2D:
	await unload()
	Flow.level = ""
	OS.set_environment("LEVEL", id)
	level = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	await frames(12)
	level.control.set_process(false)            # no finger: the test sets run / jump itself
	if OS.get_environment("KID_WATCH") != "" and level.v6 != null:      # step 132 (Q180): every frame of this run is looked at
		watch = load("res://tests/kid_watch.gd").new()
		watch.level = level
		root.add_child(watch)
	return level


var watch: Node = null


func unload() -> void:
	paused = false
	if watch != null:
		watch.report(ok)
		watch.queue_free()
		watch = null
	if level != null and is_instance_valid(level):
		level.queue_free()
		level = null
		await process_frame
		await process_frame


## rendered frames (--fixed-fps 60: each is 1/60 s of game time; physics ticks twice as often)
func frames(n: int) -> void:
	for i in n:
		await process_frame


func secs(s: float) -> void:
	await frames(int(s * 60.0))


## put the acting body (hero or helper) on the ground at x
func put(x: float, from_y := 200.0) -> HeroBody:
	var a: HeroBody = level.v6.actor()
	var y: float = level.floor_below(x, from_y)
	a.global_position = Vector2(x, (y if y < 1e8 else from_y) - 1.0)
	a.velocity = Vector2.ZERO
	level.control.run = 0.0
	return a


func prop(type: String, pick: Callable = Callable()) -> Node2D:
	for n in level.get_children():
		var d: Variant = n.get("d")
		if d is Dictionary and String(d.get("type", "")) == type and (not pick.is_valid() or pick.call(d)):
			return n
	return null


func task(flag: String) -> Node2D:
	return prop("v6_task", func(d): return String(d.flag) == flag)


const REACTION := Vector2(0.2, 0.55)

## a simple arena player: steps out of the warnings (dodging late), gets behind it, uses the chain ("win"); "stand",
## "hit_only" and "dodge_only" are the other behaviours arena_check compares
func arena_drive(a: Arena, mode: String) -> void:
	var h: Dictionary = a.hero()
	a.move = Vector2.ZERO
	if a.swap_t > 0.0 and mode in ["win", "skilled", "with_companion"] and OS.get_environment("NOSWAP") == "":
		a.do_swap()                                      # TASK_49 (L6-B): the other companion comes in between the phases
	if mode == "stand":
		# right in front of it, never moving
		h.pos = (a.boss.pos as Vector2) + Vector2(float(a.boss.face) * 1.2, 0.0)
		return
	# Q127: "alone" / "with_helper" / "with_companion" = the chain-using player, pressing only those allies' buttons
	var helper_ok := mode != "alone" and mode != "with_companion"
	var companion_ok := mode != "alone" and mode != "with_helper"
	if mode in ["alone", "with_helper", "with_companion"]:
		mode = "win"
	# "skilled": a good but human player: it answers a warning only after its reaction time
	var seen := true
	if mode == "skilled":
		mode = "win"
		var rng := RandomNumberGenerator.new()          # its reaction differs from warning to warning (0.2 .. 0.55 s), seeded
		rng.seed = hash("%s %d" % [Dev.env("KEY_SEED"), int(a.stats.attacks)])
		seen = String(a.boss.state) == "tele" and float(a.boss.attack.tele) - float(a.boss.t) >= rng.randf_range(REACTION.x, REACTION.y)
		seen = seen and a.blind <= 0.0                       # TASK_46: blinded by the glare it does not see the next warning
	if seen and a.in_danger(h.pos) and mode != "hit_only" and String(a.boss.attack.shape) == "glow":
		var spot: Vector2 = a.cover_spot(h.pos)              # TASK_46: the glare: behind the nearest lily column
		a.move = (spot - (h.pos as Vector2)).limit_length(1.0) if spot.distance_to(h.pos) > 0.1 else Vector2.ZERO
		return
	if seen and a.in_danger(h.pos) and mode != "hit_only":
		var away := Vector2(0.0, 1.0 if h.pos.y < 2.0 else -1.0)
		if String(a.boss.attack.shape) == "radius" or (String(a.boss.attack.shape) == "cone" and float(a.boss.attack.get("half", 0.55)) > 1.0):
			away = (h.pos - (a.boss.pos as Vector2)).normalized()
			var next: Vector2 = (h.pos as Vector2) + away * 0.7        # with its back to the edge it goes round, not into it
			if a._clamp(next).distance_to(next) > 0.1:
				away = away.orthogonal()
				if away.dot(Vector2(Arena.W * 0.5, Arena.H * 0.5) - (h.pos as Vector2)) < 0.0:
					away = -away
		elif String(a.boss.attack.shape) == "line" and a.boss.attack.has("row"):
			# off its row, the near way (it used to turn round at the middle of the field and stay there on a row near y 2)
			var off := float(h.pos.y) - float(a.boss.attack.row)
			away = Vector2(0.0, signf(off) if absf(off) > 0.05 else away.y)
			if float(h.pos.y) + away.y * 0.7 > Arena.H - 0.2 or float(h.pos.y) + away.y * 0.7 < 0.3:
				away = -away
		elif String(a.boss.attack.shape) == "circles" or String(a.boss.attack.shape) == "spore":
			away = Vector2(-1.0 if h.pos.x > 3.5 else 1.0, away.y)
		elif String(a.boss.attack.shape) == "cracks":         # TASK_47 (L4-B): step sideways off the nearest crack, between two
			var dir := Vector2.from_angle(a.crack_off(h.pos).x)
			var to2: Vector2 = (h.pos as Vector2) - (a.boss.attack.from as Vector2)
			var perp: Vector2 = to2 - dir * to2.dot(dir)
			away = perp.normalized() if perp.length() > 0.02 else dir.orthogonal()
			if a._clamp((h.pos as Vector2) + away * 0.6).distance_to((h.pos as Vector2) + away * 0.6) > 0.1:
				away = -away
		if a.boss.attack.has("gap_at"):                       # TASK_49: the ring of little shrooms: out through its gap
			var gap: Vector2 = a._clamp(a.boss.attack.gap_at)
			away = (gap - (h.pos as Vector2)).limit_length(1.0) if gap.distance_to(h.pos) > 0.1 else Vector2.ZERO
		a.move = away
		if float(a.boss.t) < 0.3:
			a.do_dodge()
		return
	if mode == "dodge_only":
		return
	if mode == "win" and companion_ok and a.in_spore(h.pos) and float(a.companion().cool) <= 0.0:
		a.do_companion()                                     # TASK_47 (L4-B): wading in the spores: Pilo's spark clears them
	var back := Vector2(float(a.boss.pos.x) - float(a.boss.face) * (1.2 if String(a.d.hero) != "arsam" else 2.0), a.boss.pos.y)
	if back.x < 0.4 or back.x > 6.6:
		back = Vector2(clampf(back.x, 0.4, 6.6), a.boss.pos.y)
	var chain: Array = a.d.chain
	var step: Dictionary = chain[a.chain_i] if a.window_t <= 0.0 and a.chain_i < chain.size() and not a.resting() else {}
	if mode == "win" and not step.is_empty():
		if helper_ok and String(step.by) == "helper" and (a.chain_i > 0 or a.opening()):
			a.do_helper()
		elif companion_ok and String(step.by) == "companion" and (a.chain_i > 0 or a.opening()):
			a.do_companion()
	if mode == "win" and companion_ok and a.chasm >= 0.0 and not a.bridged:
		a.do_companion()                                     # Q166: «پل»
	if mode == "win" and companion_ok and not a.fawns.is_empty() and float(a.companion().cool) <= 0.0:
		a.do_companion()                                     # Q166: the fawns
	if mode == "win" and not a.knots.is_empty():             # Q166: cut the knots, the nearest first
		var kn: Vector2 = a.knots[0]
		for q in a.knots:
			if (q as Vector2).distance_to(h.pos) < kn.distance_to(h.pos):
				kn = q
		a.move = (kn - (h.pos as Vector2)).limit_length(1.0) if kn.distance_to(h.pos) > 0.4 else Vector2.ZERO
		if kn.distance_to(h.pos) < 0.7:
			a.do_attack()
		return
	if mode == "win" and a.in_lullaby():                     # TASK_51 (L8-B): the three notes
		if companion_ok and a.chasm < 0.0 and not (a.companion().has("post") and a.helper2().has("post")) and float(a.companion().cool) <= 0.0:
			a.do_companion()                                 # «بمان»
		if helper_ok and a.box_note < 0 and float(a.helper().cool) <= 0.0:
			a.do_helper()
		var want := -1                                       # the note he must sound next: a silent one, else the nearest
		for i in a.notes.size():
			if not a.note_on(i) and (want < 0 or (a.notes[i] as Vector2).distance_to(h.pos) < (a.notes[want] as Vector2).distance_to(h.pos)):
				want = i
		if want < 0:
			for i in a.notes.size():
				if a.box_note != i and (want < 0 or (a.notes[i] as Vector2).distance_to(h.pos) < (a.notes[want] as Vector2).distance_to(h.pos)):
					want = i
		if want < 0:
			want = 0
		var at: Vector2 = a.notes[want]
		a.move = (at - (h.pos as Vector2)).limit_length(1.0) if at.distance_to(h.pos) > 0.2 else Vector2.ZERO
		if a.chasm >= 0.0 and (at.x - a.chasm) * (h.pos.x - a.chasm) < 0.0:      # across: over Pilo's back
			var bv := float(a.d.lullaby.chasm.v)
			var side := signf(h.pos.x - a.chasm)
			var mouth := Vector2(a.chasm + side * 0.55, bv)
			var goal := mouth if absf(h.pos.y - bv) > 0.15 else Vector2(a.chasm - side * 0.7, bv)
			a.move = (goal - (h.pos as Vector2)).limit_length(1.0) if goal.distance_to(h.pos) > 0.05 else Vector2.ZERO
		if at.distance_to(h.pos) < 0.45 and absf(a.off_beat()) < 0.15:
			a.do_attack()
		return
	for m in [a.companion(), a.helper()]:          # a kneeling ally first: stand by it until it gets up
		if bool(m.downed):
			var go: Vector2 = (m.pos as Vector2) - (h.pos as Vector2)
			a.move = go.limit_length(1.0) if go.length() > 0.6 else Vector2.ZERO
			return
	if mode == "win" and String(step.get("on", "")) == "mushroom" and not a.on_mushroom():
		var best := Vector2.INF                       # TASK_48 (L5-B): stand on a mushroom: its jump comes down there
		for m in a.d.trampolines:
			var p := Vector2(float(m[0]), float(m[1]))
			if best == Vector2.INF or p.distance_to(a.boss.pos) < best.distance_to(a.boss.pos):
				best = p
		back = best
	if mode == "win" and not step.is_empty() and String(step.get("act", "")) == "pillar" and a.chain_i > 0:
		var best2 := Vector2.INF                             # TASK_51: to the nearest whole pillar and break it onto him
		for p in a.pillars:
			if not p.broken and (best2 == Vector2.INF or (p.pos as Vector2).distance_to(h.pos) < best2.distance_to(h.pos)):
				best2 = p.pos
		if best2 != Vector2.INF:
			a.move = (best2 - (h.pos as Vector2)).limit_length(1.0) if best2.distance_to(h.pos) > 0.5 else Vector2.ZERO
			if best2.distance_to(h.pos) < 0.8:
				a.do_attack()
			return
	var to: Vector2 = back - h.pos
	a.move = to.limit_length(1.0) if to.length() > 0.2 else Vector2.ZERO
	if seen and String(a.boss.state) == "tele" and a.in_danger((h.pos as Vector2) + a.move * 0.2):
		a.move = Vector2.ZERO                      # it does not walk back into the warning it has just left
	var close_enough: bool = (h.pos - (a.boss.pos as Vector2)).length() < (1.65 if String(a.d.hero) != "arsam" else 4.0)
	var hero_step: bool = not step.is_empty() and String(step.by) == "hero"
	if mode == "win" and hero_step and String(step.act) == "hook" and (a.chain_i > 0 or a.is_open()) and (h.pos - (a.boss.pos as Vector2)).length() < float(step.get("reach", 2.6)) - 0.2:
		a.do_attack()                                        # TASK_46: the hook flies from a few steps
		return
	if close_enough and (a.window_t > 0.0 or (hero_step and a._behind(h.pos)) or mode == "hit_only"):
		a.do_attack()
		a.do_special()


## step 130 (Q177): the call `id` done as the player does it: at the work place the switch button, the one who comes stands at each
## job, his power button, back to the hero. True = the message then says to switch back / the thing asks for nobody any more.
func do_call(id: String) -> bool:
	var p := level.v6.party as PartyCall
	var c: Dictionary = (p.posts + p.pal.posts).filter(func(q): return String(q.d.id) == id)[0]
	put(p.place(c).x, p.place(c).y - 100.0)
	await secs(0.7)
	if p.pal.posts.has(c):                             # step 132 (Q180): an animal: the companion button, and it does the rest
		if String(p.pal.near().get("d", {}).get("id", "")) != id or not p.pal.press():
			return false
		for i in 1000:
			if p.pal.at_work.is_empty():
				break
			await process_frame
		return p.finished(c)
	if not p.can_switch() or String(p.near_post().d.id) != id or not p.switch_to_near():
		return false
	for i in 240:
		if p.phase == "work":
			break
		await process_frame
	var spots: Array = []
	for f in c.d.get("jobs", []):
		for n in get_nodes_in_group("v6_task"):
			if String(n.d.flag) == String(f) and String(n.d.who) == String(c.d.who):
				spots.append(n)
	if spots.is_empty():
		spots.append(null)
	for n in spots:
		var at: Vector2 = p.place(c) if n == null else (n as Node2D).global_position
		put(at.x, at.y - 100.0)
		await secs(0.6)
		level.control.fire = true
		await secs(0.4 if n == null else float(n.d.get("hold", 1.4)) + 0.4)
	var good := p.finished(c)
	p.switch_back("button")
	await secs(0.2)
	return good
