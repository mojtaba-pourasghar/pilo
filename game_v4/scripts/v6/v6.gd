class_name V6
extends RefCounted
## TASK_44/45: the shared objects of V6 levels, from the level data ("props" of type v6_*). PLACEHOLDER pictures (flat shapes
## and painted pieces that already exist): the art list is docs/art_prompts/CH01_L2_ASSETS_NEEDED.md. Never final art.


static func make(d: Dictionary, level: Node) -> Node2D:
	var n: Node2D
	match String(d.type):
		"v6_task": n = Task.new()
		"v6_gate": n = Gate.new()
		"v6_vine_drop": n = VineDrop.new()
		"v6_night": n = V6Memory.Night.new()
		"v6_ember": n = V6Memory.Ember.new()
		"v6_emblems": n = V6Memory.Emblems.new()
		"v6_painting": n = V6Memory.Painting.new()
		"v6_waves": n = V6Memory.Waves.new()
		"v6_chord": n = V6Memory.Chord.new()
		"v6_lullaby": n = V6Lull.Lullaby.new()
		"v6_bloom": n = V6Lull.Bloom.new()
		"v6_memory": n = V6Memory.Memory.new()
		"v6_oil": n = V6Memory.Oil.new()
		"v6_solid": n = Solid.new()
		"v6_item": n = Item.new()
		"v6_basket": n = Basket.new()
		"v6_span": n = Span.new()
		"v6_trace": n = Trace.new()
		"v6_say": n = Say.new()
		"v6_piece": n = Piece.new()
		"v6_arena": n = ArenaDoor.new()
		"v6_antlet": n = V6Lair.Antlet.new()                # TASK_51 (L8-A)
		"v6_splinter": n = V6Lair.Splinter.new()
		"v6_sidestones": n = V6Lair.SideStones.new()
		"v6_lairshow": n = V6Lair.Show.new()
		"v6_noteshow": n = V6Lair.NoteShow.new()         # TASK_51 (L8-B)
		"v6_morning": n = V6Lair.Morning.new()
		"v6_at": n = FlagAt.new()
		"v6_loose": n = Loose.new()
		"v6_target": n = Target.new()
		"v6_wall": n = Wall.new()
		"v6_secret": n = Secret.new()
		"v6_sound": n = Water.new()
		"v6_treasure": n = Treasure.new()
		"v6_dew_store": n = DewStore.new()
		"v6_soil": n = V6Mush.Soil.new()
		"v6_soil_bed": n = V6Mush.Bed.new()
		"v6_rings": n = V6Mush.Rings.new()
		"v6_sporefall": n = V6Mush.SporeFall.new()
		"v6_spork": n = V6Mush.Spork.new()
		"v6_golden": n = Golden.new()
		"v6_zip": n = Zip.new()
		"v6_beat": n = V6Root.Beat.new()
		"v6_helper_zone": n = V6Root.HelperZone.new()
		"v6_drums": n = V6Root.Drums.new()
		"v6_carving": n = V6Root.Carving.new()
		"v6_stump": n = V6Root.Stump.new()
		"v6_pods": n = V6Root.Pods.new()
		"v6_dark": n = V6Root.Dark.new()
		"v6_beetle": n = V6Root.Beetle.new()
		"v6_grate": n = V6Root.Grate.new()
		"v6_knots": n = V6Shaft.Knots.new()
		"v6_spores": n = V6Shaft.Spores.new()
		"v6_fallhurt": n = V6Shaft.FallHurt.new()
		"v6_fountain": n = V6Water.Fountain.new()
		"v6_pool": n = V6Water.Pool.new()
		"v6_levers": n = V6Water.Levers.new()
		"v6_curtain": n = V6Water.Curtain.new()
		"v6_boulder": n = V6Water.Boulder.new()
		"v6_wet": n = V6Water.Wet.new()
		"v6_mud": n = V6Bed.Mud.new()
		"v6_slide": n = V6Bed.Slide.new()
		"v6_gutters": n = V6Gutter.Gutters.new()
		"v6_crow": n = V6Gutter.Crow.new()
		"v6_wheel": n = V6Gutter.Wheel.new()
		"v6_channels": n = V6Gutter.Channels.new()
		"v6_petals": n = V6Gutter.Petals.new()
		"v6_sapling": n = V6Gutter.Sapling.new()
		"v6_flower": n = V6Gutter.Flower.new()
		"v6_arena_gate": n = ArenaGate.new()
		"v6_branch": n = V6Crown.Branch.new()
		"v6_bend": n = V6Crown.Bend.new()
		"v6_hold": n = V6Crown.Hold.new()
		"v6_gears": n = V6Crown.Gears.new()
		"v6_leafman": n = V6Crown.LeafMan.new()
		"v6_hatch": n = V6Valley.Hatch.new()
		"v6_fling": n = V6Valley.Fling.new()
		"v6_crumble": n = V6Valley.Crumble.new()
		"v6_root": n = V6Valley.Root.new()
		"v6_capdoor": n = V6Valley.CapDoor.new()
		_:
			push_warning("unknown prop " + String(d.type))
			return null
	n.set("d", d)
	n.set("level", level)
	n.position = Vector2(float(d.get("x", d.get("x0", 0.0))), float(d.get("y", 0.0)))
	return n


## the seeded spot of a thing with "spots": [[x, y], ...] (KEY_SEED for tests; else random each play)
static func spot_of(d: Dictionary) -> Vector2:
	var spots: Array = d.get("spots", [])
	if spots.is_empty():
		return Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
	var s := Dev.env("KEY_SEED")
	var p: Array
	if s != "":
		p = spots[seeded_index(s, String(d.get("id", "")), spots.size())]
	else:
		p = spots[randi() % spots.size()]
	return Vector2(float(p[0]), float(p[1]))


## Q149: a test seed maps evenly onto the choices: seeds 1, 2, 3 give three DIFFERENT layouts ((seed-1) * 7 mod n; 7 also spreads
## the longer lists, e.g. the 24 orders of L4). A real play draws uniformly with randi(); this is only for KEY_SEED.
static func seeded_index(s: String, key: String, n: int) -> int:
	if s.is_valid_int():
		return posmod((int(s) - 1) * 7, n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(s + key)
	return rng.randi() % n


## TASK_46: ONE seed shared by the two parts of a level (the order of L3-A's levers is the order of L3-B's current gates).
## "key" names the pair (e.g. "ch01_l3_order"). Tests: KEY_SEED decides it. A real play draws it when part A starts (renew) and
## keeps it in the save until the next A, so B reads the same.
static func pair_pick(key: String, n: int, renew := false) -> int:
	var s := Dev.env("KEY_SEED")
	if s != "":
		return seeded_index(s, key, n)
	Economy._ensure()
	if not Economy.state.has("pair_seeds"):
		Economy.state["pair_seeds"] = {}
	if renew or not Economy.state.pair_seeds.has(key):
		Economy.state.pair_seeds[key] = randi() % n
		Economy._save()
	return int(Economy.state.pair_seeds[key]) % n


static func text(ci: CanvasItem, at: Vector2, value: String, size := 24, color := Color("fff6dc")) -> void:
	var f := GameFont.font("title")
	var w := f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_string_outline(f, at - Vector2(w * 0.5, 0), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color("2a1d12"))
	ci.draw_string(f, at - Vector2(w * 0.5, 0), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## the same words on a dark plate with a gold rim: they read over anything
static var drawn: Array = [-1, []]      ## [frame, the words of every label drawn in it] (tests/kid_watch.gd counts them)


static func tag(ci: CanvasItem, at: Vector2, value: String, size := 24, color := Color("fff6dc")) -> void:
	if int(drawn[0]) != Engine.get_process_frames():
		drawn = [Engine.get_process_frames(), []]
	(drawn[1] as Array).append(value)
	var f := GameFont.font("title")
	var w := f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	KitArt.plate(ci, Rect2(at + Vector2(-w * 0.5 - size * 0.9, -size * 1.3), Vector2(w + size * 1.8, size * 1.95)), "ui/v4/plate_s")
	text(ci, at, value, size, color)


const GAP := 24.0
static var _placed: Array = []          ## screen rects taken by labels already laid out in this frame
static var _placed_at := -1


## Where a label of `rect` (screen px) goes so it keeps GAP from the line at the top of the screen, the goal chip and the other
## labels: returns how far it moves down (+) or up (-).
static func clear_of(level: Node, rect: Rect2) -> float:
	var frame := Engine.get_process_frames()
	if frame != _placed_at:
		_placed_at = frame
		_placed.clear()
	var view := level.get_viewport().get_visible_rect().size
	var top: Array = [Rect2(view.x * 0.25, 0.0, view.x * 0.5, 170.0 * UI.fit(view))]     # progress bar and goal chip
	var line: Variant = level.get("_last_banner")
	if line != null and is_instance_valid(line) and (line as Control).visible:
		top.append((line as Control).get_global_rect())
	var comp: Variant = level.get("companion")
	if comp != null and comp.get("_bubble") != null and (comp._bubble as Control).visible:
		top.append((comp._bubble as Control).get_global_rect())
	var r := rect
	for i in 8:
		var hit := false
		for o in top:                                            # under what holds the top of the screen
			if (o as Rect2).grow(GAP - 1.0).intersects(r):
				r.position.y = (o as Rect2).end.y + GAP
				hit = true
		for o in _placed:
			if (o as Rect2).grow(GAP - 1.0).intersects(r):
				r.position.y = (o as Rect2).end.y + GAP           # (downwards only: it can never bounce back under the top line)
				hit = true
		if not hit:
			break
	_placed.append(r)
	return r.position.y - rect.position.y


## The labels of a thing, drawn on their own layer above heroes and helpers: owner.labels() -> [[at, words, size, colour]].
class Labels extends Node2D:
	var of: Node2D

	func _ready() -> void:
		z_as_relative = false
		z_index = 60

	func _process(_delta: float) -> void:
		queue_redraw()
		if V6.kid and of.is_visible_in_tree():
			_offer()

	## step 132: of all the labels in the picture ONE is shown: the nearest to the hero
	static var _best: Labels
	static var _best_l: Array = []
	static var _best_d := INF
	static var _frame := -1

	func _offer() -> void:
		var f := Engine.get_process_frames()
		if f != _frame:
			_frame = f
			_best = null
			_best_l = []
			_best_d = INF
		var l: Variant = of.get("level")
		if l == null or l.hero == null or l.v6 == null or not l.v6.has_meta("hud"):
			return
		var a: HeroBody = l.v6.actor()
		if (of as Node2D).global_position.distance_to(a.global_position) > 700.0:
			return
		for q in of.call("labels"):
			var d: float = to_global(q[0]).distance_to(a.global_position)
			if d < _best_d:
				_best_d = d
				_best = self
				_best_l = q

	## the words of the one label of this frame (tests)
	static func shown() -> String:
		return String(_best_l[1]) if is_instance_valid(_best) and not _best_l.is_empty() and _frame >= Engine.get_process_frames() - 1 else ""

	func level_calls() -> bool:
		var l: Variant = of.get("level")
		return l != null and l.v6 != null and l.v6.party is PartyCall

	func _draw() -> void:
		var to_screen := get_global_transform_with_canvas()
		var zoom := to_screen.get_scale().y
		for l in ([_best_l] if V6.kid and _best == self and not _best_l.is_empty() else ([] if V6.kid else of.call("labels"))):
			var size := int(l[2])
			var at: Vector2 = l[0]
			var w := GameFont.font("title").get_string_size(l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 28.0
			var box := Rect2(at + Vector2(-w * 0.5, -size * 1.05), Vector2(w, size * 1.5))
			var on: Rect2 = to_screen * box
			var view := get_viewport_rect().size
			if on.end.x > view.x - 190.0 * UI.fit(view) and on.position.x < view.x and level_calls():
				continue                                  # (step 129: never under the faces and the buttons at the right edge)
			if on.end.x > 0.0 and on.position.x < view.x:
				at.y += V6.clear_of(of.get("level"), on) / zoom
			V6.tag(self, at, l[1], size, l[3])


## a soft pulsing gold marker: "something can be done here" (rule 16)
static var kid := false                 ## step 132 (Q180 row 3): a level where only ONE thing carries the glowing mark (guide.gd draws it)
static var goal_at := Vector2.INF


static func marker(ci: CanvasItem, at: Vector2, t: float, color := Color(1.0, 0.82, 0.38)) -> void:
	if kid:
		if (ci as Node2D).to_global(at).distance_to(goal_at) > 60.0:
			KitArt.glow(ci, at, 26.0, Color(color.r, color.g, color.b, 0.16 + 0.06 * sin(t * 3.0)))
		return
	KitArt.glow(ci, at, 40.0, Color(color.r, color.g, color.b, 0.45 + 0.15 * sin(t * 4.0)))
	var cool := color.b > color.r                      # (the sign is a painted drop that points down: gold; blue for the glowing soil; red for a danger)
	KitArt.mid(ci, "drop" if cool else "gold_drop", at + Vector2(0, 3.0 * sin(t * 4.0)), 34.0 if cool else 50.0, Color.WHITE if color.g > 0.7 else Color(1.0, 0.5, 0.36), PI)


class Base extends Node2D:
	var d: Dictionary
	var level: Node
	var _t := 0.0

	func st() -> V6State:
		return level.get("v6")

	func labels() -> Array:
		return []

	func _enter_tree() -> void:
		if get_node_or_null("labels") == null:
			var l := Labels.new()
			l.name = "labels"
			l.of = self
			add_child(l)

	func near_actor(r: float, dy := 140.0) -> bool:
		var a: HeroBody = st().actor()
		return a != null and absf(a.global_position.x - global_position.x) < r and absf(a.global_position.y - global_position.y) < dy

	## the actor is the one `who` asks for, stands near, on the ground, and rests
	func ready_hands(who: String, r: float) -> bool:
		var s := st()
		var a: HeroBody = s.actor()
		if s.party is PartyCall and PalWork.ANIMALS.has(who):   # step 132: the animal goes there and does it (the companion button)
			return (s.party as PartyCall).pal.works_on(self)
		if a == null or not near_actor(r) or not a.is_on_floor() or a.frozen:
			return false
		if absf(a.velocity.x) > 40.0 or (level.control != null and absf(level.control.run) > 0.05):
			return false
		if s.party is PartyCall and who != "hero":              # step 129: he was called, and his power button started this job
			return s.actor_id() == who and (s.party as PartyCall).works_on(self)
		if who == "pilo":
			var c: Node2D = level.companion
			return s.actor_id() == "hero" and c != null and absf(c.global_position.x - global_position.x) < 260.0
		return s.actor_id() == who

	## wooden posts from a platform down to the ground under it (rule 17)
	func posts(xs: Array) -> void:
		for x in xs:
			var y: float = level.floor_below(global_position.x + float(x), global_position.y + 4.0)
			var len := minf(y - global_position.y, 900.0)
			KitArt.post(self, kit(), float(x), 14.0, len + 4.0)

	## which world's wood and stone this prop is made of
	func kit() -> String:
		return KitArt.world(level)

	func drop_to_floor() -> void:
		var y: float = level.floor_below(global_position.x, global_position.y - 160.0)
		if y < 1e8:
			global_position.y = y

	func _process(delta: float) -> void:
		_t += delta
		step(delta)
		queue_redraw()

	func step(_delta: float) -> void:
		pass


## A job held for "hold" seconds by "who" (hero / a helper id / pilo). It may need flags, a tool from the shop, a carried item.
class Task extends Base:
	var progress := 0.0
	var done := false
	var why := ""                 ## what is missing (shown over it): "", "needs", "tool", "carry"

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_task")
		if String(d.get("companion", "")).begins_with("verdlin") and String(level.data.get("party_model", "")) == "call":
			d = d.duplicate()                          # step 130: Verdlin is called by its own name
			d.who = "verdlin"
		if d.has("spots"):
			position = V6.spot_of(d)
		if d.has("alt_for"):
			visible = false
		if d.has("unless_deed") and Deeds.has(String(d.unless_deed)):      # (step 129: the past has done it already)
			done = true
			visible = false
		drop_to_floor.call_deferred()
		if d.has("strike"):
			_hook_strikes.call_deferred()

	## TASK_46 (L3-A lever L1, rusted): "strike": n - knocked loose with n blows of the grandfather's hammer instead of a hold
	var hits := 0

	func _hook_strikes() -> void:
		var h: HeroBody = level.get("hero")
		if h != null and not h.struck.is_connected(_on_struck):
			h.struck.connect(_on_struck)

	func _on_struck(at: Vector2) -> void:
		if done or missing() != "" or st().actor_id() != String(d.get("who", "hero")):
			return
		var h: HeroBody = st().actor()
		var on_it: bool = h != null and absf(h.global_position.x - global_position.x) < float(d.get("r", 95.0)) * 0.6 \
				and absf(h.global_position.y - global_position.y) < 200.0      # (not a blow on a floor above or below it: L4-A's hub)
		if not on_it and (absf(at.x - global_position.x) > float(d.get("r", 95.0)) + 60.0 or absf(at.y - global_position.y) > 200.0):
			return                                     # (a blow toward it, or any blow while standing on it)
		hits += 1
		progress = float(hits) / float(d.strike)
		Snd.play("lever_pull", -6.0, 0.7 + 0.1 * hits)
		if hits >= int(d.strike):
			_finish()

	var _wrong_t := 0.0
	var _wrong_said := false
	var _spark := 0.0

	## a second way to a piece that lies under water (rule 26): the helper pulls it up from the bank; only when it is down there
	func sunk() -> bool:
		if Pieces.has(String(d.alt_for)):
			return false
		for p in get_tree().get_nodes_in_group("v6_piece"):
			if String(p.d.id) == String(d.alt_for):
				for w in get_tree().get_nodes_in_group("l1_water"):
					if p.global_position.x > float(w.left) and p.global_position.x < float(w.right) and p.global_position.y > float(w.d.y) + 4.0:
						return true
		return false

	## someone else stands on the job: a short line says whose it is; the other wedge at a socket is thrown back with a red spark
	func _wrong(delta: float) -> void:
		_spark = maxf(0.0, _spark - delta)
		var who := String(d.get("who", "hero"))
		var a: HeroBody = st().actor()
		var mine: bool = st().actor_id() == ("hero" if who == "pilo" and not (st().party is PartyCall) else who)
		var other := ""
		if String(d.get("carry", "")).begins_with("wedge") and why == "carry":
			for k in ["wedge_sun", "wedge_moon"]:
				if k != String(d.carry) and int(st().carry.get(k, 0)) > 0:
					other = k
		if not near_actor(float(d.get("r", 95.0))) or not a.is_on_floor() or absf(a.velocity.x) > 40.0:
			_wrong_t = 0.0
			_wrong_said = _wrong_said and near_actor(260.0, 260.0)
			return
		_wrong_t += delta
		if _wrong_said or _wrong_t < 0.7:
			return
		if other != "":
			_wrong_said = true
			_spark = 1.0
			Snd.play("wrong_wedge", -3.0)
			level.say_queued(Strings.t("v6_wrong_wedge"), 2.8, "v6_wrong_wedge")
		elif not mine and who != "hero" and not PalWork.ANIMALS.has(who):
			_wrong_said = true
			Snd.play("deny", -6.0)
			var pc := st().party as PartyCall
			if pc != null and (pc.is_switched() or not pc.near_post().is_empty()):
				pass                                   # (the goal chip already says whom to call or what to press)
			elif pc != null:                           # step 129: whose job it is, called by name
				level.say_queued(Strings.t("v6_not_yours_call") % (pc.hero_name() if who == "hero" else Strings.t(String(pc.def_of(who).name))), 2.8)
			else:
				level.say_queued(Strings.t("v6_not_yours") % Strings.t("helper_%s_short" % who), 2.8)

	func missing() -> String:
		if not st().all_of(d.get("needs", [])):
			return "needs"
		if not Pieces.has_all(d.get("pieces", [])):           # TASK_46 (H2): P2 sits on the side hatch: W3 needs it
			return "piece"
		var pc := st().party as PartyCall
		if pc == null and d.has("companion") and (level.companion == null or String(level.companion.get("kind_id")) != String(d.companion)):
			return "companion"                                  # TASK_49: only the companion walking with him now (✦)
		if pc == null and d.has("form") and level.companion != null and int(level.companion.call("current_form")) != int(d.form):
			return "form"                                       # TASK_46 part B (H4): Pilo has to be in this form (✦)
		var tool := String(d.get("tool", ""))
		if tool != "" and Inventory.tool_level(tool) <= 0:
			return "tool"
		if d.has("supply") and Inventory.supply(String(d.supply)) <= 0:
			return "supply"                                     # Q143: an optional job that uses up a wedge / rope from the bag
		var c := String(d.get("carry", ""))
		if c != "" and int(st().carry.get(c, 0)) < int(d.get("n", 1)):
			return "carry"
		return ""

	## step 130: a helper at upgrade level 2 works quicker
	func _quick() -> float:
		var who := String(d.get("who", "hero"))
		return 1.0 if who in ["hero", "pilo", "verdlin"] else float(Inventory.helper_fx(who).work_k)

	func _working(on: bool) -> void:
		if PalWork.ANIMALS.has(String(d.get("who", "hero"))):
			return                                     # (the animal's own body works, not the hero's)
		var a: HeroBody = st().actor()
		if a != null:
			a.set_meta("working", on)

	var _asked := false

	## a job that needs a tool from the shop: standing at it once opens the preparation window (the way back to the shop)
	func _offer_shop() -> void:
		if why != "tool" or String(d.get("who", "hero")) != st().actor_id() or not near_actor(float(d.get("r", 95.0))):
			_asked = _asked and near_actor(400.0, 400.0)
			return
		if _asked or Flow.level == "" and OS.get_environment("STORY") == "":
			return
		_asked = true
		var prep := PrepWindow.new()
		prep.level_id = String(level.level_id)
		prep.in_level = true
		level.add_child(prep)

	func step(delta: float) -> void:
		if done:
			return
		if d.has("alt_for"):
			visible = sunk()
			if not visible:
				return
		why = missing()
		_wrong(delta)
		_offer_shop()
		if d.has("strike"):
			return                                     # (knocked, not held: _on_struck)
		if why == "" and (ready_hands(String(d.get("who", "hero")), float(d.get("r", 95.0))) or _swim_hands()):
			progress += delta / (float(d.get("hold", 1.4)) * (_quick() if st().party is PartyCall else 1.0))
			_working(true)
			if progress >= 1.0:
				_finish()
		else:
			if progress > 0.0:
				_working(false)
			progress = maxf(0.0, progress - delta * 2.0)

	## TASK_46: a job under water ("swim": true): the swimming hero holds still beside it
	func _swim_hands() -> bool:
		if PalWork.ANIMALS.has(String(d.get("who", "hero"))):
			return false
		var who := String(d.get("who", "hero")) if st().party is PartyCall else "hero"
		if not bool(d.get("swim", false)) or st().actor_id() != who or (who != "hero" and not (st().party as PartyCall).works_on(self)):
			return false
		var a: HeroBody = st().actor()
		return a.swimming and a.global_position.distance_to(global_position + Vector2(0, -40)) < float(d.get("r", 95.0)) + 40.0 and a.velocity.length() < 160.0

	## TASK_46 (L3-A levers): back to undone (the wrong order: the levers spring back)
	func reset() -> void:
		done = false
		progress = 0.0
		hits = 0
		st().flags.erase(String(d.flag))

	func _finish() -> void:
		done = true
		progress = 1.0
		_working(false)
		var c := String(d.get("carry", ""))
		if c != "":
			st().take(c, int(d.get("n", 1)))
		if d.has("supply"):
			Inventory.use_supply(String(d.supply))
		if d.has("grant"):
			Pieces.grant(String(d.grant))
		if d.has("alt_for"):                       # the sunk piece comes up: it is not lying down there any more
			Pieces.grant(String(d.alt_for))
			level.call("_banner", Strings.t("piece_got") % Strings.t("piece_" + String(d.alt_for)))
			for p in get_tree().get_nodes_in_group("v6_piece"):
				if String(p.d.id) == String(d.alt_for):
					p.taken = true
					p.visible = false
		for k in (d.get("give", {}) as Dictionary):
			st().give(String(k), int(d.give[k]))
		var looks := {"rope": "sling" if String(d.get("who", "")) == "quorin" else "rope_cut", "lever": "lever_pull", "wedge": "wedge_hammer",
			"beam": "wood_work", "pier": "wood_work", "lamp": "lamp_on", "hook": "splash_exit", "crack": "stone_take"}
		Snd.play(String(d.get("sound", looks.get(String(d.get("look", "beam")), "wood_work"))), -6.0, 1.0)
		if d.has("say"):
			level.say_queued(Strings.t(String(d.say)), 3.4, String(d.say))
		st().set_flag(String(d.flag))

	func _draw() -> void:
		if d.has("alt_for") and not sunk() and not done:
			return
		if _spark > 0.0:
			KitArt.mid(self, "burst", Vector2(0, -40), 60.0 + 80.0 * (1.0 - _spark), Color(1.0, 0.42, 0.3, _spark), _t)
		var look := String(d.get("look", "beam"))
		var wood := Color("8a5a2b")
		var stone := Color("6f7f6a")
		match look:
			"beam":                                    # a log fallen across the way / what the builder works on
				if not done:
					KitArt.stand(self, kit(), "rock", Vector2(-34, 6), 34.0)
					KitArt.along(self, kit(), "beam_moss", Vector2(-74, -40), Vector2(72, -12), 30.0)
				else:
					KitArt.box(self, kit(), "bench", Rect2(-56, -74, 112, 80))
			"pier":                                    # the props under the bridge, then the stones on them
				KitArt.box(self, kit(), "bench", Rect2(-66, -88, 132, 94))
				if done:
					for i in 4:
						KitArt.box(self, kit(), "slab", Rect2(-52 + i * 5, -116 - i * 30, 104 - i * 10, 40))
			"wedge":                                   # a standing stone with a mossy head, its sign and the slot for the wedge
				var rock: Texture2D = KitArt.pic("boulder")
				Props.draw_at(self, rock, Vector2(0, 8), 56.0)
				Props.draw_at(self, rock, Vector2(3, -26), 52.0, true)
				Props.draw_at(self, rock, Vector2(-2, -58), 42.0)
				var sun := String(d.get("mark", "sun")) == "sun"
				KitArt.mark(self, Vector2(0, -44), 9.0, sun)
				KitArt.glow(self, Vector2(0, -11), 16.0, Color(0.05, 0.04, 0.03, 1.0))
				if done:
					KitArt.wedge(self, kit(), Vector2(0, 0), Vector2(62, 26))
			"rope":
				if not done:
					KitArt.rope(self, kit(), Vector2(0, -210), Vector2(0, -56), 10.0)
					KitArt.box(self, kit(), "rope_knot", Rect2(-13, -72, 26, 73))
				else:                                  # the cut end, swinging a little
					KitArt.rope(self, kit(), Vector2(0, -210), Vector2(sin(_t * 2.0) * 7.0, -168), 10.0)
			"lever":
				var a := -0.6 if not done else 0.6
				KitArt.along(self, kit(), "stick", Vector2(0, -14), Vector2(0, -14) + Vector2(sin(a), -cos(a)) * 92.0, 24.0)
				KitArt.box(self, kit(), "slab", Rect2(-42, -34, 84, 42))
			"pawplate":                                # step 129: the plate that Pilo locks: up, then pressed home and glowing
				KitArt.box(self, kit(), "slab", Rect2(-52, -26.0 if not done else -15.0, 104, 40))
				if done:
					KitArt.glow(self, Vector2(0, -8), 56.0, Color(1.0, 0.72, 0.29, 0.6))
				KitArt.fill(self, "paw", Rect2(-20, (-30.0 if not done else -19.0), 40, 26), Color.WHITE if done else Color(0.5, 0.48, 0.46))      # a paw print in the stone
			"crack":                                   # a crack in a rock: only a small body goes in
				var rk: Texture2D = KitArt.pic("boulder")
				Props.draw_at(self, rk, Vector2(-30, 6), 110.0)
				Props.draw_at(self, rk, Vector2(34, 8), 96.0, true)
				draw_texture_rect(BowShot._soft_dot(), Rect2(-20, -64, 42, 80), false, Color(0.05, 0.04, 0.03))
				draw_texture_rect(BowShot._soft_dot(), Rect2(-14, -54, 30, 66), false, Color(0.05, 0.04, 0.03))
				if not done:
					KitArt.mid(self, "paw", Vector2(1, -14), 26.0)
			"hook":                                    # a rope from a forked stick, down into the water
				KitArt.along(self, kit(), "fork", Vector2(30, 6), Vector2(-30, -118), 66.0)
				KitArt.rope(self, kit(), Vector2(-30, -112), Vector2(-60.0, -10.0 if done else 70.0), 7.0)
				if done:
					KitArt.mid(self, "hook", Vector2(-60, 6), 40.0)
			"wheel", "hatch", "latch", "channel":     # TASK_46 placeholders: a sluice wheel, the side hatch, a small latch, the channel stone
				var rk2: Texture2D = KitArt.pic("boulder")
				if look == "wheel":
					KitArt.post(self, kit(), 0, -96, 4, 22.0)
					var a2 := _t * (3.0 if progress > 0.0 else 0.0) + (1.2 if done else 0.0)
					for i in 3:
						var v2 := Vector2.from_angle(a2 + i * PI / 3.0) * 44.0
						KitArt.along(self, kit(), "stick_thick", Vector2(0, -96) - v2, Vector2(0, -96) + v2, 16.0)
				elif look == "hatch":
					KitArt.box(self, kit(), "sluice_open" if done else "sluice_shut", Rect2(-56, -150, 112, 158))
				elif look == "latch":
					Props.draw_at(self, rk2, Vector2(0, 6), 90.0)
					KitArt.mid(self, "ui/v4/i_lock", Vector2(0, -44), 40.0, Color.WHITE if not done else Color(0.45, 0.42, 0.42))
				else:
					Props.draw_at(self, rk2, Vector2(0, 8), 84.0)
					KitArt.box(self, kit(), "slab", Rect2(-66, -30, 132, 40))
					if done:
						KitArt.rill(self, Vector2(-56, -20), Vector2(56, -20), _t, 12.0)
			"pipe":                                    # TASK_46 part B: a narrow stone pipe into the lock (only Pilo's small form fits)
				KitArt.box(self, kit(), "log", Rect2(-70, -84, 140, 92))
			"plate":                                   # a stone plate in the floor and the block that has to be pushed onto it
				KitArt.box(self, kit(), "slab", Rect2(-52, -12 if done else -22, 104, 36))
				var rk3: Texture2D = KitArt.pic("boulder")
				Props.draw_at(self, rk3, Vector2(0 if done else -110, 4), 70.0)
			"lamp":
				KitArt.post(self, kit(), 0, -96, 4, 18.0)
				KitArt.along(self, kit(), "stick", Vector2(-4, -88), Vector2(46, -96), 14.0)
				if done:
					KitArt.glow(self, Vector2(38, -58), 74.0 + 4.0 * sin(_t * 5.0), Color(1.0, 0.72, 0.29, 0.55))
				KitArt.box(self, "old", "lantern", Rect2(20, -94, 36, 74), Color.WHITE if done else Color(0.34, 0.38, 0.5))
		if done:
			return
		V6.marker(self, Vector2(0, -130), _t)
		if progress > 0.0:
			KitArt.progress(self, Vector2(0, -130), 32.0, progress)


	func labels() -> Array:
		var out := []
		if done or (d.has("alt_for") and not sunk()):
			return out
		if V6.kid and why in ["", "needs"] and not d.has("tag") and not d.has("supply"):
			return out                                  # (step 132: the mark and the buttons say it; no names over the jobs)
		var pc := st().party as PartyCall if level != null else null
		if not V6.kid and pc != null and pc.is_switched() and pc.actor_id() == String(d.get("who", "hero")) and why == "" and pc.phase == "work" and near_actor(float(d.get("r", 95.0))) and progress <= 0.0:
			out.append([Vector2(0, -214), Strings.t("call_power") % Strings.t(String(pc.active.h.utility.name)), 24, Color("ffd27a")])
			return out
		var who := String(d.get("who", "hero"))
		var elder: bool = level != null and String(level.data.get("companion_id", "")) == "pilo_elder"
		var p: Variant = st().party if level != null else null
		var offered: bool = p != null and ((p.is_switched() and String(p.active.d.helper) == who) or (p.can_switch() and String(p.near_post().d.helper) == who))
		if not V6.kid and who != "hero" and not offered and st().all_of(d.get("needs", [])):     # (a job that has to wait names nobody yet)
			if who in ["pilo", "verdlin"]:
				who = "companion_" + who + ("_elder" if elder else "")
			else:
				who = "helper_" + who
			out.append([Vector2(0, -214), Strings.t(who + "_short"), 22, Color("ffd27a")])
		if level != null and near_actor(float(d.get("r", 95.0)) * 2.2):
			if d.has("tag"):
				out.append([Vector2(0, -256), Strings.t(String(d.tag)), 22, Color("fff6dc")])
			if why == "tool":
				out.append([Vector2(0, -256), Strings.t("v6_need_tool"), 24, Color("ffb070")])
			elif why == "carry":
				out.append([Vector2(0, -256), Strings.t("v6_need_" + String(d.carry).split("_")[0]), 24, Color("ffb070")])
			elif why == "piece":
				out.append([Vector2(0, -256), Strings.t("v6_need_piece") % Strings.t("piece_" + String(d.pieces[0])), 24, Color("ffb070")])
			elif why == "form":
				out.append([Vector2(0, -256), Strings.t("v6_need_form") % UI.fa(int(d.form)), 24, Color("ffb070")])
			elif why == "supply":
				out.append([Vector2(0, -256), Strings.t("v6_need_supply") % Strings.t("supply_" + String(d.supply)), 24, Color("ffb070")])
			elif d.has("supply"):
				out.append([Vector2(0, -256), Strings.t("v6_use_supply") % [Strings.t("supply_" + String(d.supply)), UI.fa(Inventory.supply(String(d.supply)))], 22, Color("fff6dc")])
		return out


## A closed way (a fallen log / a rock): a solid wall until every flag of "needs" is set.
class Gate extends Base:
	var body: StaticBody2D
	var open := false
	var _fade := 1.0

	func _ready() -> void:
		z_index = 4
		add_to_group("v6_gate")
		drop_to_floor()
		var h := float(d.get("h", 1300.0))
		body = StaticBody2D.new()
		body.set_meta("no_climb", true)
		var col := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(float(d.get("w", 70.0)), h)
		col.shape = rect
		col.position = Vector2(0, -h * 0.5)
		body.add_child(col)
		add_child(body)

	func step(delta: float) -> void:
		if not open and st().all_of(d.get("needs", [])):
			open = true
			body.queue_free()
			Snd.play("gate_fall", -4.0)
		if open:
			_fade = move_toward(_fade, 0.0, delta * 1.4)

	func _draw() -> void:
		if _fade <= 0.0:
			return
		if d.has("look"):
			_draw_growth()
			return
		var sink := (1.0 - _fade) * 90.0
		var tone := KitArt.tone(kit(), _fade)
		var names := ["ch01_items/hazards/boulder_a", "ch01_items/hazards/boulder_b", "ch01_items/hazards/boulder_c"]
		for i in range(int(ceil(float(d.get("draw_h", 1040.0)) / 62.0)) - 1, -1, -1):      # a tumble of rock as tall as the view (L4-A "draw_h": a low tunnel)
			var at := Vector2((i % 2) * 26.0 - 13.0 + 5.0 * sin(i * 2.3), 8.0 - i * 62.0 + sink)
			KitArt.put(self, names[(i * 2 + i / 3) % 3], at, 112.0 - float(i % 3) * 8.0, tone, i % 2 == 1, 0.25 * sin(i * 1.7))

	## Q155 (L6-A): a wall of old roots ("roots"), or a root net and, once it is pulled away, a spore cloud ("net"). No ruled
	## edge (rules 16 / 25): every strand waves.
	func _draw_growth() -> void:
		var hh := float(d.get("draw_h", 600.0))
		var netted := d.has("net") and not st().has(String(d.net))
		var tone := KitArt.tone(kit(), _fade)
		if String(d.look) == "roots" or netted:
			var n := 5 if String(d.look) == "roots" else 4
			var up := KitArt.pic("braid_up")
			for r in n:                                          # living roots, twisted: each a painted root repeated upwards
				var y := 10.0
				var i := 0
				while y > -hh:
					var h := 150.0
					var c := Vector2((r - (n - 1) * 0.5) * 19.0 + 5.0 * sin(i * 1.9 + r), y - h * 0.5)
					draw_set_transform(c, 0.06 * sin(i * 2.1 + r * 1.3), Vector2(-1.0 if (i + r) % 2 == 0 else 1.0, 1.0))
					draw_texture_rect(up, Rect2(-24, -h * 0.5 - 8.0, 48, h + 16.0), false, tone)
					draw_set_transform(Vector2.ZERO)
					y -= h
					i += 1
			if netted:
				for r in 5:
					KitArt.mid(self, "lattice", Vector2(0, -hh * (r + 0.5) / 5.5), 58.0, tone)
			KitArt.put(self, "root_foot", Vector2(0, 16), 66.0, tone)
		else:
			for i in 9:
				var u := fposmod(i * 0.137 + _t * 0.06, 1.0)
				KitArt.mid(self, "spores" if i % 2 == 0 else "smoke", Vector2(sin(i * 2.4 + _t) * 30.0, -hh * u), 100.0 + 16.0 * sin(i * 1.3 + _t * 2.0), Color(1, 1, 1, 0.8 * _fade * minf(1.0, 6.0 * minf(u + 0.05, 1.0 - u))))

	func labels() -> Array:                      # rule 16: the way is closed for a reason that can be read
		if not open and level != null and near_actor(float(d.get("why_r", 420.0)), 400.0):
			return [[Vector2(0, -250), Strings.t(String(d.get("why", "v6_closed"))), 24, Color("ffd27a")]]
		return []


## Q155 (L6-A): a vine that is let down when its job is done: an ordinary climbing vine from then on ("y0" top, "y1" foot).
class VineDrop extends Base:
	var vine: Node2D

	func _ready() -> void:
		add_to_group("v6_vine_drop")

	func step(_delta: float) -> void:
		if vine == null and st().all_of(d.get("needs", [])):
			vine = L1.make({"type": "l1_climb", "x": d.x, "y": float(d.y1) + 20.0, "y0": d.y0, "y1": d.y1, "exit_dir": d.get("exit_dir", 1)}, level)
			vine.position = Vector2(float(d.x), float(d.y1) + 20.0)
			level.add_child(vine)
			Snd.play("log_creak", -6.0, 1.2)


## A platform that appears when its job is done (the helper's plank, the lowered bridge).
class Solid extends Base:
	var body: StaticBody2D
	var up := false
	var _k := 0.0

	func _ready() -> void:
		z_index = 2
		add_to_group("v6_solid")

	func step(delta: float) -> void:
		if not up and st().all_of(d.get("needs", [])):
			up = true
			var w := float(d.x1) - float(d.x0)
			if bool(d.get("oneway", false)):             # TASK_47 (L4-B): a vine-ladder rung: jumped up through from below
				body = Props.one_way_body(self, Vector2.ZERO, Vector2(w, 0.0), 22.0)
				body.set_meta("surface", "wood")
				Snd.play("gate", -8.0, 0.8)
				return
			body = StaticBody2D.new()
			var col := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2(w, 26.0)
			col.shape = rect
			col.position = Vector2(w * 0.5, 13.0)
			body.add_child(col)
			body.set_meta("surface", "wood")
			add_child(body)
			Snd.play("gate", -8.0, 0.8)
		if up:
			_k = move_toward(_k, 1.0, delta * 2.0)

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		if not up:
			for p in [0.0, w]:                       # the two empty seats show where it will lie
				KitArt.stand(self, kit(), "stump", Vector2(p, 12), 26.0)
			return
		if d.has("trunk"):                           # a high bough: one thick tree holds it, down into the ground
			var tx: float = float(d.trunk)
			var fy: float = level.floor_below(global_position.x + tx, global_position.y + 30.0)
			var h: float = minf((fy - global_position.y if fy < 1e8 else 900.0) + 10.0, 900.0)
			KitArt.tree(self, kit(), tx, -26.0, h, 74.0, _t)
			KitArt.along(self, kit(), "beam_moss", Vector2(-26, 13), Vector2(w + 26, 13), 36.0)
			return
		posts([14.0, w - 14.0])
		KitArt.deck(self, kit(), 0.0, w, (1.0 - _k) * -60.0, Color(1, 1, 1, _k))


## Something to pick up and carry (stones, a wedge): walking over it takes it.
class Item extends Base:
	var taken := false
	var look := ""          ## what it lies in at this spot: "" | "hollow" (a hollow log, to be knocked) | "branch" | "nest"
	var knock := 0.0

	func _ready() -> void:
		z_index = 5
		add_to_group("v6_item")
		position = V6.spot_of(d)
		var looks: Array = d.get("looks", [])
		var spots: Array = d.get("spots", [])
		for i in mini(looks.size(), spots.size()):
			if Vector2(float(spots[i][0]), float(spots[i][1])) == position:
				look = String(looks[i])
		drop_to_floor.call_deferred()

	func step(delta: float) -> void:
		if not taken and look == "hollow":               # the hammer knocks on the log: the stones roll out
			var a: HeroBody = st().actor()
			if near_actor(80.0, 110.0) and st().actor_id() == "hero" and a.is_on_floor() and absf(a.velocity.x) < 60.0:
				if knock == 0.0:
					Snd.play("hollow_drum", -3.0)
				knock += delta
				a.set_meta("working", true)
				if knock < 0.9:
					return
				a.set_meta("working", false)
				look = "open"
			else:
				if knock > 0.0 and a != null:
					a.set_meta("working", false)
				knock = 0.0
				return
		if not taken and near_actor(70.0, 110.0) and st().actor_id() == "hero" and st().all_of(d.get("needs", [])):
			taken = true
			st().give(String(d.kind), int(d.get("n", 1)))
			if String(d.kind) == "clockpiece":
				st().set_flag("got_piece")
			if d.has("flag"):                                  # (TASK_46 part B: the کلیدک at the bottom of the shaft)
				st().set_flag(String(d.flag))
			Snd.play("stone_take" if String(d.kind) == "stone" else "piece_found", -6.0)
			if d.has("say"):
				level.say_queued(Strings.t(String(d.say)), 3.0, String(d.say))
			queue_redraw()

	func _container() -> void:
		match look:
			"hollow", "open":
				KitArt.box(self, kit(), "log", Rect2(-72, -88, 132, 92))
				if knock > 0.0 and look == "hollow":
					KitArt.mid(self, "ring", Vector2(0, -40), 120.0 + 60.0 * fmod(_t * 2.0, 1.0), Color(1.0, 0.86, 0.5, 0.8))
			"branch":                                  # a fallen bough
				KitArt.box(self, kit(), "bough_fallen", Rect2(-66, -84, 132, 94))
			"nest":
				KitArt.box(self, kit(), "nest", Rect2(-48, -76, 96, 82))
		if look != "":                                 # footprints that lead to it (the hint of the secret)
			for i in 5:
				var p := Vector2(-96.0 - i * 40.0, -3.0 - (i % 2) * 4.0)
				KitArt.mid(self, "leaf_long", p, 9.0, Color(0.35, 0.26, 0.16, 0.75), 0.2 * (1 - 2 * (i % 2)))

	func _draw() -> void:
		var kind := String(d.kind)
		var n := int(d.get("n", 1))
		_container()
		if taken:
			return
		if kind == "stone":
			for i in n:
				KitArt.stand(self, kit(), "rock", Vector2(i * 26 - 13 * (n - 1), 3 - (i % 2) * 2 - (52 if look == "nest" else 0)), 28.0, Color.WHITE, i % 2 == 1)
		elif kind.begins_with("wedge"):
			KitArt.wedge(self, kit(), Vector2(0, 2), Vector2(66, 40), "sun" if kind.contains("sun") else ("moon" if kind.contains("moon") else ""))
		elif kind == "clockpiece":
			KitArt.box(self, "old", "clock", Rect2(-26, -58 + sin(_t * 2.0) * 3.0, 52, 52))
		elif kind == "pierstone":
			KitArt.box(self, kit(), "slab", Rect2(-40, -40, 80, 46))
		else:
			KitArt.put(self, "props/items/p12", Vector2(0, 2), 46.0)
		V6.marker(self, Vector2(0, -74), _t)


## A scale basket of the weight puzzle: resting beside it puts one stone in; a stone too many tips it and all come back.
class Basket extends Base:
	var count := 0
	var _hold := 0.0
	var _armed := true            ## after one stone the hero must step away (or move) before the next

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_basket")
		drop_to_floor.call_deferred()

	func step(delta: float) -> void:
		var s := st()
		if s.has(String(d.lock)):
			return
		var here := s.all_of(d.get("needs", [])) and int(s.carry.get("stone", 0)) > 0 and ready_hands("hero", 80.0)
		if not here:
			_hold = 0.0
			_armed = true
			return
		_hold += delta
		if _hold > 0.6 and (_armed or _hold > 1.3):
			_hold = 0.0
			_armed = false
			add_stone()

	func add_stone() -> void:
		var s := st()
		if not s.take("stone"):
			return
		count += 1
		Snd.play("stone_pan", -3.0)
		if count > int(d.need):                    # too heavy: it tips and every stone comes back
			s.give("stone", count)
			count = 0
			Snd.play("basket_tip", -3.0)
			level.say_queued(Strings.t("v6_too_heavy"), 3.0, "v6_too_heavy")
			s.flags.erase(String(d.flag))
		elif count == int(d.need):
			s.set_flag(String(d.flag))

	func _draw() -> void:
		var drop := 14.0 * float(count) / maxf(1.0, float(d.need))
		for side in [-62.0, 62.0]:                  # its frame stands on the ground
			KitArt.post(self, kit(), side, -226, 6, 24.0)
		KitArt.along(self, kit(), "beam", Vector2(-88, -226), Vector2(88, -226), 26.0)
		KitArt.rope(self, kit(), Vector2(-32, -216), Vector2(-38, -44 + drop), 7.0)
		KitArt.rope(self, kit(), Vector2(32, -216), Vector2(38, -44 + drop), 7.0)
		for i in count:
			KitArt.stand(self, kit(), "rock", Vector2(-25 + i * 25, -30 + drop), 28.0, Color.WHITE, i % 2 == 1)
		KitArt.plank(self, kit(), 1, Rect2(-52, -42 + drop, 104, 26))
		var sun := String(d.mark) == "sun"
		KitArt.mark(self, Vector2(0, -258), 15.0, sun)
		for i in int(d.need):                      # the grooves: how many stones it wants
			KitArt.stand(self, kit(), "rock", Vector2(-int(d.need) * 9 + i * 18 + 9, -218), 15.0, Color.WHITE if i < count else Color(0.3, 0.27, 0.26))


## A flag set by simply arriving (the end of a stretch, the bridge test).
class FlagAt extends Base:
	func step(_delta: float) -> void:
		if not st().has(String(d.flag)) and st().all_of(d.get("needs", [])) and st().actor_id() == "hero" and near_actor(float(d.get("r", 80.0)), 260.0):
			st().set_flag(String(d.flag))
			if d.has("say"):
				level.say_queued(Strings.t(String(d.say)), 3.0, String(d.say))
			# TASK_48 (L5-A): "intro": the opening look (the camera shows the thirsty sapling) belongs to the intro: not under NO_INTRO
			if d.has("pan") and level.get("cam") != null and not (bool(d.get("intro", false)) and OS.get_environment("NO_INTRO") != ""):      # Q141: once, a soft 2 s look around the room (no second time)
				level.cam.call("pan", Vector2(float(d.pan[0]), float(d.pan[1])), float(d.get("pan_secs", 2.0)))


## A line of a character when the hero reaches x (rule 19).
class Say extends Base:
	var said := false

	func step(_delta: float) -> void:
		if not said and near_actor(float(d.get("r", 120.0)), 320.0) and st().all_of(d.get("needs", [])) \
				and not (d.has("without") and Pieces.has_all(d.without)):     # TASK_47 (L4-B): said only while a piece is missing
			said = true
			level.say_queued(Strings.t(String(d.key)), float(d.get("secs", 3.6)), String(d.key))


## A bridge span (the new world): it holds only while a weight keeps it (Pilo on its plate) or the old world's work made it
## firm ("deed" / "flag"); else it shakes and falls under Arsam, who drops to the lower path, and it comes back.
class Span extends Base:
	var body: StaticBody2D
	var col: CollisionShape2D
	var shake := 0.0
	var fallen := 0.0
	var falls := 0
	var chain_t := -1.0          ## the falling bridge after the clock piece: seconds since it was taken

	func _ready() -> void:
		z_index = 2
		add_to_group("v6_span")
		var w := float(d.x1) - float(d.x0)
		body = StaticBody2D.new()
		col = CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(w, 26.0)
		col.shape = rect
		col.position = Vector2(w * 0.5, 13.0)
		body.add_child(col)
		body.set_meta("surface", "wood")
		add_child(body)
		if held():                                       # the old world's stone pier stands under it
			for k in 3:
				var stone := L1.sprite(self, "stone_b", 66.0 + k * 9.0, k % 2 == 1)
				stone.position = Vector2(w * 0.5, 96.0 + k * 58.0)
				stone.show_behind_parent = true

	## firm for good: the old world's deed or a job done here
	func held() -> bool:
		return (d.has("deed") and Deeds.has(String(d.deed))) or (d.has("flag") and st().has(String(d.flag)))

	func firm() -> bool:
		if d.has("collapse") and not st().has(String(d.collapse)):
			return true
		return held() or weighted()

	## Pilo sits on the plate (told to stay)
	func weighted() -> bool:
		if d.has("plate_flag") and st().party is PartyCall:      # step 129: Pilo's paw pressed the plate home; it stays down when he goes
			return st().has(String(d.plate_flag))
		if not d.has("plate") or (d.has("needs_flag") and not st().has(String(d.needs_flag))):
			return false
		var c: Companion = level.companion
		return c != null and c.order_stay and absf(c.global_position.x - float(d.plate)) < 90.0

	func step(delta: float) -> void:
		var h: HeroBody = level.hero
		if fallen > 0.0:
			fallen -= delta
			# who fell with it is carried back to the near end, half a heart poorer
			if h != null and h.global_position.x > float(d.x0) - 40.0 and h.global_position.x < float(d.x1) + 40.0 and h.global_position.y > global_position.y + 380.0:
				h.global_position = Vector2(float(d.x0) - 90.0, global_position.y - 6.0)
				h.velocity = Vector2.ZERO
				level.call("hurt", h.global_position.x + 10.0, "span", 1)
			if fallen <= 0.0:
				col.disabled = false
				shake = 0.0
			return
		var on := h != null and h.is_on_floor() and h.global_position.x > float(d.x0) - 20.0 and h.global_position.x < float(d.x1) + 20.0 and absf(h.global_position.y - global_position.y) < 30.0
		var chained := false
		if d.has("chain") and st().has(String(d.collapse)):
			chain_t = 0.0 if chain_t < 0.0 else chain_t + delta
			chained = chain_t > float(d.chain) and chain_t < float(d.chain) + float(d.get("warn", 0.6)) + 0.1
		if (on and not firm()) or chained:
			if shake == 0.0:
				Snd.play("log_creak", -5.0)
			shake += delta
			if shake > float(d.get("warn", 0.6)):
				fallen = 3.0
				falls += 1
				col.disabled = true
				Snd.play("collapse" if d.has("collapse") else "log_break", -3.0)
				if not d.has("collapse"):
					level.say_queued(Strings.t("v6_span_fell"), 2.4, "v6_span_fell")
		else:
			shake = 0.0

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		posts([-12.0, w + 12.0])
		var x := 0.0
		var i := 0
		while x < w - 1.0:
			var seg := minf(70.0, w - x)
			var off := Vector2.ZERO
			if shake > 0.0:
				off = Vector2(0, sin(_t * 46.0 + i * 2.0) * 4.0)
			var a := 1.0
			if fallen > 0.0:
				off = Vector2(0, (3.0 - fallen) * (3.0 - fallen) * 380.0 + i * 6.0)
				a = clampf(fallen - 1.8, 0.0, 1.0)
			KitArt.along(self, kit(), "beam", Vector2(x + off.x - 4.0, off.y + 26.0), Vector2(x + off.x + seg + 2.0, off.y + 26.0), 18.0, Color(1, 1, 1, a))
			KitArt.plank(self, kit(), i, Rect2(x + off.x - 3.0, off.y - 3.0, seg + 4.0, 25.0), Color(1, 1, 1, a))
			if shake > 0.0:                            # the warning: dust sifts down from the joints
				KitArt.stand(self, kit(), "rock", Vector2(x + 8.0, 40.0 + fmod(_t * 90.0 + i * 23.0, 70.0)), 9.0, Color(1, 1, 1, 0.8))
			x += 70.0
			i += 1
		if d.has("plate") and not (d.has("plate_flag") and st().party is PartyCall):      # (step 129: the plate is a job of its own)
			var px := float(d.plate) - float(d.x0)
			var down := 8.0 if weighted() else 0.0
			KitArt.box(self, kit(), "slab", Rect2(px - 52, -26 + down, 104, 38))
			if not firm():
				V6.marker(self, Vector2(px, -96), _t)


## TASK_44 row 3 (V6_03 §3.4): a part the past did not finish: the ghost of what is missing, an hourglass, and the "trace of
## time" window. It never traps: the way back stays open and the window offers the way to the past.
class Trace extends Base:
	var body: StaticBody2D
	var open := false
	var shown := false
	var waited := 0.0

	func _ready() -> void:
		z_index = 4
		add_to_group("v6_trace")
		if not bool(d.get("air", false)):                  # (TASK_49: a trace at a height stays there: the way below is free)
			drop_to_floor()
		if Pieces.has_all(d.get("need", [])):
			open = true
			return
		body = StaticBody2D.new()
		body.set_meta("no_climb", true)
		var col := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(60.0, 1300.0)
		col.shape = rect
		col.position = Vector2(0, -650)
		body.add_child(col)
		add_child(body)

	func step(delta: float) -> void:
		if open:
			return
		if Pieces.has_all(d.get("need", [])):          # taken at the lock itself (the L1 piece): the wall goes
			open = true
			body.queue_free()
			Snd.play("gate_fall", -6.0)
			return
		if near_actor(160.0, 300.0):
			waited += delta
			if not shown:
				shown = true
				level.say_queued(Strings.t("trace_companion" if not d.has("lock") else "trace_lock_l1"), 3.2, "trace_companion" if not d.has("lock") else "trace_lock_l1")
				open_window()
			elif waited > 300.0:                   # 5 minutes at the closed place: offer the way again
				waited = 0.0
				open_window()
		elif not near_actor(420.0, 500.0):
			shown = false

	func open_window() -> void:
		if not get_tree().get_nodes_in_group("trace_window").is_empty():
			return
		var w := TraceWindow.new()
		w.level = level
		w.need = d.get("need", [])
		w.return_x = global_position.x - 260.0
		level.add_child(w)

	func _draw() -> void:
		if open:
			return
		for k in 9:                                         # a pale breath of time where the way is shut
			KitArt.mid(self, "swirl", Vector2((k % 2) * 16.0 - 8.0, -50 - k * 116), 120.0, Color(0.6, 0.85, 1.0, 0.42 + 0.12 * sin(_t * 2.4 + k)), _t * 0.3 * (1.0 if k % 2 == 0 else -1.0))
		KitArt.mid(self, "ui/v4/i_hero", Vector2(0, -248), 84.0, Color(1, 1, 1, 0.95))

	func labels() -> Array:
		if not open and level != null and near_actor(520.0, 500.0):
			return [[Vector2(0, -290), Strings.t("trace_missing"), 24, Color("ffd27a")]]
		return []


## A required piece (V6_03): hidden in one of its spots, with a marker over it.
class Piece extends Base:
	var taken := false

	func _ready() -> void:
		z_index = 5
		add_to_group("v6_piece")
		if Pieces.has(String(d.id)):
			visible = false
			taken = true
			return
		position = V6.spot_of(d)
		drop_to_floor.call_deferred()

	var _ring := 0.0

	func step(delta: float) -> void:
		if not taken and bool(d.get("ring", false)):            # TASK_46 (P3): the root bell rings when he comes near
			_ring -= delta
			if _ring <= 0.0 and near_actor(600.0, 500.0):
				_ring = 1.8
				Snd.play("bell_ring", -10.0 + 8.0 * (1.0 if near_actor(250.0, 300.0) else 0.0))
		if not taken and near_actor(70.0, 110.0) and st().actor_id() == "hero":
			taken = true
			visible = false
			Pieces.grant(String(d.id))
			st().set_flag("piece_" + String(d.id))
			Snd.play("piece_found", -3.0)
			level.call("_banner", Strings.t("piece_got") % Strings.t("piece_" + String(d.id)))

	func _draw() -> void:
		draw_texture_rect(BowShot._soft_dot(), Rect2(-44, -70, 88, 88), false, Color(1.0, 0.82, 0.35, 0.45 + 0.2 * sin(_t * 3.0)))
		KitArt.box(self, "old", "clock", Rect2(-25, -52, 50, 50))          # a piece of the clock
		V6.marker(self, Vector2(0, -112), _t)


## The guardian stands in the way (rule 24): its body is the wall; walking up to it starts the arena; winning frees it.
class ArenaDoor extends Base:
	var body: StaticBody2D
	var rig: PartRig
	var arena: Node = null
	var freed := false
	var _cool := 0.0

	func _ready() -> void:
		z_index = 4
		add_to_group("v6_arena")
		drop_to_floor()
		rig = PartRig.new()
		add_child(rig)
		rig.build(String(d.get("rig", "en02_barkshield_murk")))
		var k := float(d.get("scale", 0.62))
		rig.scale = Vector2(-k, k)
		rig.position.y = 6.0
		if d.has("cap"):                                     # TASK_49: placeholder mushroom cap over the borrowed rig
			V6Mush.attach_cap(rig, Color(String(d.cap)))
		body = StaticBody2D.new()
		body.set_meta("no_climb", true)
		var col := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(150.0, 600.0)
		col.shape = rect
		col.position = Vector2(20, -300)
		body.add_child(col)
		add_child(body)

	func step(delta: float) -> void:
		_cool = maxf(0.0, _cool - delta)
		if freed and bool(d.get("stay", false)):             # TASK_51 (L8-A): the young Antlerion stays in its lair
			rig.position.y = 6.0 + sin(_t * 2.2) * 3.0
			Arena.beast(rig, _t, false)
			return
		if freed:
			modulate.a = move_toward(modulate.a, 0.0, delta * 0.7)
			rig.position.x += 90.0 * delta
			Arena.beast(rig, _t, true)
			return
		rig.position.y = 6.0 + sin(_t * 2.2) * 3.0                       # it breathes (rule 22)
		rig.rotation = sin(_t * 1.1) * 0.02
		Arena.beast(rig, _t, false, near_actor(420.0, 300.0))
		if arena == null and _cool <= 0.0 and st().all_of(d.get("needs", [])) and st().actor_id() == "hero" and near_actor(260.0, 200.0):
			start()

	func start() -> void:
		if OS.get_environment("NO_ARENA") != "":
			won()
			return
		arena = Arena.make(String(d.arena), level)
		for g in get_tree().get_nodes_in_group("v6_arena_gate"):      # TASK_48 (H8): the helper picked at the gate fights
			arena.set("chosen", String(g.chosen))
		arena.ended.connect(_ended)
		level.add_child(arena)

	func _ended(win: bool) -> void:
		arena = null
		if win:
			won()
		else:
			_cool = 2.0
			level.call("arena_lost")

	func won() -> void:
		freed = true
		body.queue_free()
		rig.build(String(d.get("freed", "en02_barkshield_freed")))
		if d.has("cap"):                                     # its cap takes its colour back
			V6Mush.attach_cap(rig, Color(String(d.get("cap_freed", "#d9643a"))))
		Snd.play("boss_free", -2.0)
		var pay := Economy.guardian_reward(String(level.get("level_id")))      # Q139: freeing the guardian pays (from level 3)
		if pay > 0:
			Economy.add_coins(pay)
			level.set("coins_got", int(level.get("coins_got")) + pay)
		for m in (d.get("materials", {}) as Dictionary):       # TASK_48 (L5-A): «۲۵ سکه + آهن»
			Inventory.add_material(String(m), int(d.materials[m]))
		var won_key := String(d.get("won_say", "arena_freed"))
		level.say_queued(Strings.t(won_key), 3.0, won_key)
		if d.has("after"):
			level.say_queued(Strings.t(String(d.after)), 3.4, String(d.after))
		st().set_flag(String(d.flag))

	func _draw() -> void:
		if not freed:
			V6.marker(self, Vector2(0, -330), _t, Color(1.0, 0.45, 0.3))


## TASK_48 (V7 H8, from L5): the arena's helper gate. Before the door stand the helpers of this world the player may take in:
## the story helpers of the part ("helpers"; those in the party) and the OPTIONAL ones of the same world they own. Standing still
## by one for "hold" s picks it (a gold ring over it; the first is picked at first, so nobody is stuck at the door). The arena
## asks it who fights: the arena data has a chain for each role ("chains"), so every allowed helper has its own way (H8).
## ARENA_HELPER (env, tests) picks one directly.
class ArenaGate extends Base:
	var allowed: Array = []
	var chosen := ""
	var rigs := {}
	var picks := 0
	var _hold := 0.0
	var _at := ""

	func _ready() -> void:
		z_index = 4
		add_to_group("v6_arena_gate")
		drop_to_floor()
		refresh()

	## who stands here; the one picked in the preparation window (Q171) is picked already, else the first
	func refresh() -> void:
		for id in rigs:
			(rigs[id] as Node).queue_free()
		rigs.clear()
		allowed = allowed_ids()
		var i := 0
		for id in allowed:
			var rig := BlankRig.make(String(Inventory.helper_def(id).get("rig", id)))
			rig.position = Vector2(i * float(d.get("gap", 130.0)), 0)
			rig.facing = -1.0
			add_child(rig)
			rigs[id] = rig
			i += 1
		chosen = String(allowed[0]) if not allowed.is_empty() else ""
		if allowed.has(Inventory.fight_helper(String(d.get("world", "old")))):
			chosen = Inventory.fight_helper(String(d.get("world", "old")))
		var env := OS.get_environment("ARENA_HELPER")
		if env != "" and allowed.has(env):
			chosen = env

	## the story helpers named here, and the owned optional helpers of this world
	func allowed_ids() -> Array:
		var out: Array = []
		var cfg: Dictionary = Party.load_cfg().helpers
		for id in d.get("helpers", []):
			if cfg.has(id):
				out.append(String(id))
		for id in cfg:
			var h: Dictionary = cfg[id]
			if bool(h.get("optional", false)) and String(h.get("world", "")) == String(d.get("world", "old")) and not out.has(id) \
					and (Inventory.owns_helper(String(id)) or OS.get_environment("ARENA_HELPER") == String(id)):
				out.append(String(id))
		return out

	func pick(id: String) -> void:
		if chosen == id or not allowed.has(id):
			return
		chosen = id
		picks += 1
		Snd.play("switch_role", -5.0)
		level.say_queued(Strings.t("arena_gate_picked") % Strings.t("helper_" + id), 2.6, "arena_gate_picked")

	func step(delta: float) -> void:
		for id in rigs:
			var rig: BlankRig = rigs[id]
			rig.pose = "idle"
			rig.tick(delta)
		var a: HeroBody = st().actor()
		if a == null or st().actor_id() != "hero" or not a.is_on_floor() or absf(a.velocity.x) > 40.0:
			_hold = 0.0
			return
		var near := ""
		for id in rigs:
			if absf(a.global_position.x - (rigs[id] as Node2D).global_position.x) < 60.0 and absf(a.global_position.y - global_position.y) < 120.0:
				near = id
		if near == "" or near == chosen:
			_hold = 0.0
			return
		if near != _at:
			_at = near
			_hold = 0.0
		_hold += delta
		if _hold >= float(d.get("hold", 0.8)):
			pick(near)

	func labels() -> Array:
		if level == null or allowed.size() < 2 or not near_actor(float(d.get("gap", 130.0)) * allowed.size() + 260.0, 260.0):
			return []
		var out: Array = [[Vector2(float(d.get("gap", 130.0)) * (allowed.size() - 1) * 0.5, -300), Strings.t("arena_gate_choose"), 22, Color("fff6dc")]]
		if rigs.has(chosen):
			out.append([(rigs[chosen] as Node2D).position + Vector2(0, -230), Strings.t("helper_%s_short" % chosen), 22, Color("ffd27a")])
		return out

	func _draw() -> void:
		if rigs.has(chosen):
			var p: Vector2 = (rigs[chosen] as Node2D).position
			KitArt.fill(self, "ring", Rect2(p + Vector2(-60, -24), Vector2(120, 40)), Color(1.0, 0.86, 0.5))
			V6.marker(self, p + Vector2(0, -200), _t)


## OB03 (CH01_L2 §3): a loose log over a shallow dip. It shakes under slow feet and drops them to the dip (which has a slope out:
## never a trap); running or jumping across is the way. "halves" (the new world) costs that much on a fall. It comes back.
class Loose extends Base:
	var body: StaticBody2D
	var col: CollisionShape2D
	var shake := 0.0
	var fallen := 0.0
	var falls := 0

	func _ready() -> void:
		z_index = 2
		add_to_group("v6_loose")
		var w := float(d.x1) - float(d.x0)
		body = StaticBody2D.new()
		col = CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(w, 24.0)
		col.shape = rect
		col.one_way_collision = bool(d.get("oneway", false))       # TASK_51: a side bridge overhead is jumped up through
		col.position = Vector2(w * 0.5, 12.0)
		body.add_child(col)
		body.set_meta("surface", "wood")
		add_child(body)

	func step(delta: float) -> void:
		var h: HeroBody = st().actor()
		var w := float(d.x1) - float(d.x0)
		if fallen > 0.0:
			fallen -= delta
			if fallen <= 0.0 and h != null and h.global_position.x > global_position.x - 30.0 and h.global_position.x < global_position.x + w + 30.0 and h.global_position.y > global_position.y + 30.0:
				fallen = 0.3          # it does not rise into someone standing in the dip
			elif fallen <= 0.0:
				col.disabled = false
			return
		var on := h != null and h.is_on_floor() and h.global_position.x > global_position.x + 14.0 and h.global_position.x < global_position.x + w - 14.0 and absf(h.global_position.y - global_position.y) < 26.0
		if not on:
			shake = maxf(0.0, shake - delta * 2.0)
			return
		if shake == 0.0:
			Snd.play("log_creak", -4.0)
		shake += delta * (1.0 if absf(h.velocity.x) < 320.0 else 0.4)
		if shake > float(d.get("warn", 0.6)):
			fallen = 3.5
			shake = 0.0
			falls += 1
			col.disabled = true
			Snd.play("log_break", -3.0)
			if int(d.get("halves", 0)) > 0:
				level.call("hurt", h.global_position.x + 10.0, "loose", int(d.halves))

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		var drop := 0.0
		var a := 1.0
		if fallen > 0.0:
			drop = minf(92.0, (3.5 - fallen) * 260.0)
			a = 1.0 if fallen < 3.0 else 1.0
		var off := Vector2(0, drop + (sin(_t * 44.0) * 3.5 if shake > 0.0 else 0.0))
		var tilt := drop * 0.0016
		draw_set_transform(off + Vector2(0, 0), tilt, Vector2.ONE)
		if String(d.get("look", "")) != "horn":
			draw_texture_rect(KitArt.tex(kit(), "beam"), Rect2(-34, -5, w + 68.0, 38), false, Color(1, 1, 1, a))
		else:
			draw_texture_rect(KitArt.pic("v3/long_branches_v4/01"), Rect2(-34, -5, w + 68.0, 40), false, Color(1.35, 1.12, 0.78, a))
		for i in 3:                                   # the cracks that give it away (rule 16)
			var x := w * (0.3 + 0.2 * i)
			draw_texture_rect(BowShot._soft_dot(), Rect2(x - 7, -2, 15, 32), false, Color(0.09, 0.05, 0.03, a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if shake > 0.0:
			for i in 6:
				KitArt.stand(self, kit(), "rock", Vector2(w * (i + 0.5) / 6.0, 34.0 + fmod(_t * 80.0 + i * 31.0, 64.0)), 9.0, Color(1, 1, 1, 0.8))


## RANGED role (ROLE_SWAP §1): a weight rope only an arrow reaches; cutting it drops the counterweight and the flag is set.
## With no arrows left, a few are handed over right there (rule 20: never stuck for lack of them).
class Target extends Base:
	var done := false
	var _fall := 0.0
	var _wait := 0.0

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_target")
		add_to_group("strikeable")

	func hit_center() -> Vector2:
		return global_position

	func hit(by: Variant) -> void:
		if done or by is Companion:
			return
		done = true
		remove_from_group("strikeable")
		Snd.play("rope_cut", -3.0)
		if d.has("say"):
			level.say_queued(Strings.t(String(d.say)), 3.0, String(d.say))
		st().set_flag(String(d.flag))

	func step(delta: float) -> void:
		if done:
			_fall = minf(1.0, _fall + delta * 2.2)
			return
		var h: HeroBody = level.hero
		_wait = maxf(0.0, _wait - delta)
		if _wait <= 0.0 and h.ranged and h.ammo < 1.0 and near_actor(520.0, 600.0):
			_wait = 6.0
			h.ammo = 3.0
			level.say_queued(Strings.t("v6_arrows_given"), 3.0, "v6_arrows_given")

	func _floor() -> float:
		var y: float = level.floor_below(global_position.x - 90.0, global_position.y)
		return (y - global_position.y) if y < 1e8 else 260.0

	func _draw() -> void:
		var fy := _floor()
		KitArt.post(self, kit(), -93, -112, fy + 6.0, 24.0)          # the post stands on the ground, its arm holds the rope
		KitArt.along(self, kit(), "beam", Vector2(-112, -104), Vector2(26, -104), 22.0)
		if not done:
			KitArt.rope(self, kit(), Vector2(4, -96), Vector2(0, 12), 8.0)
			KitArt.mid(self, "v3/vines_v3/12", Vector2(0, 0), 26.0, Color(1.0, 0.72, 0.6), PI * 0.5)
			KitArt.mid(self, "ring", Vector2(0, 0), 62.0 + 6.0 * sin(_t * 4.0), Color(1.0, 0.86, 0.5), _t * 0.5)
		else:
			KitArt.rope(self, kit(), Vector2(4, -96), Vector2(2, -70), 8.0)
		var under: float = level.floor_below(global_position.x, global_position.y)
		var wy: float = lerpf(30.0, (under - global_position.y if under < 1e8 else fy) - 22.0, _fall * _fall)
		var rk: Texture2D = KitArt.pic("boulder")
		Props.draw_at(self, rk, Vector2(0, wy + 22.0), 54.0)

	func labels() -> Array:
		if not done and level != null and near_actor(420.0, 500.0):
			return [[Vector2(0, -150), Strings.t("v6_shoot_rope"), 22, Color("ffd27a")]]
		return []


## A standing rock column (the wall jump of CH01_L2 S2/S4): kick up it to the ledge on top. It stands on the ground or a ledge.
class Wall extends Base:
	func _ready() -> void:
		z_index = 2
		add_to_group("v6_wall")
		var w := float(d.get("w", 54.0))
		var h := float(d.get("h", 240.0))
		var body := StaticBody2D.new()
		var col := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(w, h)
		col.shape = rect
		col.position = Vector2(0, -h * 0.5)
		body.add_child(col)
		body.set_meta("surface", "stone")
		add_child(body)

	func _draw() -> void:
		var w := float(d.get("w", 54.0))
		var h := float(d.get("h", 240.0))
		KitArt.column(self, kit(), "stone_wall", 0.0, -h + 8.0, 0.0, w)
		var rk: Texture2D = KitArt.pic("boulder")
		var y := 0.0
		var i := 0
		while y < h - 20.0:
			Props.draw_at(self, rk, Vector2((i % 2) * 6.0 - 3.0, -y + 6.0), minf(w * 1.25, h - y), i % 2 == 1)
			y += 40.0
			i += 1


## The hidden ساعتک: a small clockwork bird in a side place (counted on the result screen).
class Secret extends Base:
	var taken := false

	func _ready() -> void:
		z_index = 5
		add_to_group("v6_secret")

	func step(_delta: float) -> void:
		if not taken and near_actor(62.0, 110.0):
			taken = true
			level.clockets += 1
			Snd.play("piece_found", -4.0, 1.25)
			level.call("_banner", Strings.t("v6_clocket"))

	func _draw() -> void:
		if taken:
			return
		var y := -30.0 + sin(_t * 2.6) * 5.0
		draw_texture_rect(BowShot._soft_dot(), Rect2(-34, y - 34, 68, 68), false, Color(1.0, 0.82, 0.35, 0.5))
		var flap := sin(_t * 12.0) * 7.0
		for s in [-1.0, 1.0]:
			KitArt.mid(self, "v3/atmosphere_v3/07", Vector2(s * 23.0, y - 5.0 - flap * 0.4), 32.0, Color.WHITE, s * (1.2 + flap * 0.04), s < 0.0)
		KitArt.box(self, "old", "clock", Rect2(-17, y - 17, 34, 34))


## The sound of running water near it (rule 17): louder the nearer; silent far away.
class Water extends Base:
	var player: AudioStreamPlayer

	func step(_delta: float) -> void:
		if player == null:
			player = Snd.loop(String(d.get("sound", "waterfall_loop_near")))
			if player == null:
				return
			add_child(player)
		var a: HeroBody = st().actor()
		var k := 1.0 - clampf((a.global_position - global_position).length() / float(d.get("r", 900.0)), 0.0, 1.0)
		if k <= 0.02:
			if player.playing:
				player.stop()
			return
		player.volume_db = lerpf(-34.0, float(d.get("db", -10.0)), k)
		if not player.playing:
			player.play()


## TASK_46 (V7 H11): a companion's TREASURE ROOM. Only the power of its aux companion ("aux") opens the door (Shardling breaks the
## cracked wall, ...). The door shows that creature; standing at it the first time offers ONE FREE TRIAL (the creature is lent,
## opens it and leaves); after that its price is shown. Inside: only coins, a material or a skin piece (never a W/P/Q, clocket or
## story piece - treasure_check reads the data). Taken once per save ("key").
## Q151: a HIDDEN DEW STORE (Rootstomp's perk hidden_dew). Only with Rootstomp in the aux slot: within "see" px (300) it
## glows faintly, and walking into it gives "n" dew. A bonus only: it never counts for the stars and nothing needs it.
class DewStore extends Base:
	var taken := false
	var seen := false

	func _ready() -> void:
		z_index = 4
		add_to_group("v6_dew_store")
		drop_to_floor.call_deferred()

	func _sniffs() -> bool:
		return Inventory.aux() == "rootstomp"

	func step(_delta: float) -> void:
		if taken:
			return
		var a: HeroBody = st().actor()
		seen = a != null and _sniffs() and near_actor(float(d.get("see", 300.0)), 260.0)
		if not seen:
			return
		if st().actor_id() == "hero" and absf(a.global_position.x - global_position.x) < 56.0 and absf(a.global_position.y - global_position.y) < 100.0:
			taken = true
			seen = false
			level.add_dew_hidden(int(d.get("n", 5)))
			level.say_queued(Strings.t("dew_store_found"), 2.6, "dew_store_found")

	func _draw() -> void:
		if not seen:
			return
		var p := 0.5 + 0.5 * sin(_t * 3.0)
		draw_texture_rect(BowShot._soft_dot(), Rect2(Vector2(-64, -98), Vector2(128, 128)), false, Color(1.0, 0.76, 0.3, 0.30 + 0.12 * p))
		var drop := Props.tex("props/items/p00")
		for i in 3:
			var at := Vector2((i - 1) * 22.0, -4.0 - (14.0 if i == 1 else 0.0) - sin(_t * 2.6 + i * 2.0) * 3.0)
			if drop:
				Props.draw_at(self, drop, at, 34.0 if i == 1 else 28.0, false, Color(1.15, 0.92, 0.6, 0.85))
			else:
				KitArt.mid(self, "gold_drop", at + Vector2(0, -12), 30.0)


class Treasure extends Base:
	var body: StaticBody2D
	var open := false
	var taken := false
	var _offer := false
	var _shown := false
	var _flash := 0.0

	func _ready() -> void:
		z_index = 4
		add_to_group("v6_crack")
		add_to_group("v6_treasure")
		if d.has("wall_h"):
			z_index = 9                                     # (Q155: the root curtain is seen through the water)
		drop_to_floor.call_deferred()
		taken = Inventory.treasure_taken(key())
		open = taken or not bool(d.get("wall", true))        # TASK_47 (L4-A): "wall": false - the long flooded way itself is the door
		if open:
			return
		body = StaticBody2D.new()
		body.set_meta("no_climb", true)
		var col := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		var wall := float(d.get("wall_h", d.get("h", 260.0)))   # (Q155: a flooded room's curtain fills the whole water column)
		rect.size = Vector2(60.0, wall)
		col.shape = rect
		col.position = Vector2(0, -wall * 0.5)
		body.add_child(col)
		add_child(body)

	func key() -> String:
		return String(d.get("key", "%s_%s" % [String(level.get("level_id")) if level != null else "", String(d.aux)]))

	func chest_at() -> Vector2:
		return global_position + Vector2(float(d.get("room", 160.0)), 0.0)

	func can_open(by: String) -> bool:
		return not open and by == String(d.aux)

	func trial_id() -> String:
		return String(d.aux)

	## its creature's power was used beside it
	func open_by(mate: Node) -> void:
		if open:
			return
		open = true
		_flash = 1.0
		if body != null:
			body.queue_free()
		Snd.play("gate_fall", -4.0, 1.2)
		level.say_queued(Strings.t("treasure_open"), 2.6, "treasure_open")
		if mate != null and bool(mate.get("trial")):
			mate.call("leave")
			level.say_queued(Strings.t("treasure_trial_over") % [Strings.t(String(Inventory.aux_def(String(d.aux)).name)), UI.fa(int(Inventory.aux_def(String(d.aux)).coins))], 4.0, "treasure_trial_over")

	## the HUD's aux button offers the trial while the hero stands here and it is still unused
	func offers_trial() -> bool:
		return _offer

	func try_free() -> bool:
		if not _offer or not Inventory.use_aux_trial(String(d.aux)):
			return false
		_offer = false
		var lent := AuxMate.spawn(level, String(d.aux), true)
		lent.position = global_position + Vector2(-120, -120)
		open_by.call_deferred(lent)
		return true

	func step(delta: float) -> void:
		_flash = maxf(0.0, _flash - delta)
		var a: HeroBody = st().actor()
		var mine := Inventory.aux() == String(d.aux)
		_offer = not open and not mine and not Inventory.has_aux(String(d.aux)) and not Inventory.aux_trial_used(String(d.aux)) \
			and st().actor_id() == "hero" and near_actor(260.0, 220.0)
		if not open and near_actor(300.0, 260.0) and not _shown:
			_shown = true
			level.say_queued(Strings.t("treasure_door_" + String(d.aux)), 3.2, "treasure_door_" + String(d.aux))
		if open and not taken and a != null and absf(a.global_position.x - chest_at().x) < 70.0 and absf(a.global_position.y - chest_at().y) < 120.0:
			taken = true
			var r: Dictionary = d.get("reward", {})
			if int(r.get("coins", 0)) > 0:
				Economy.add_coins(int(r.coins))
				level.set("coins_got", int(level.get("coins_got")) + int(r.coins))
			for m in (r.get("materials", {}) as Dictionary):
				Inventory.add_material(String(m), int(r.materials[m]))
			if r.has("skin"):
				Inventory.add_skin_piece(String(r.skin))
			Inventory.take_treasure(key())
			Snd.play("piece_found", -3.0, 0.9)
			level.call("_banner", Strings.t("treasure_got") % UI.fa(int(r.get("coins", 0))))

	func _draw() -> void:
		var h := float(d.get("h", 260.0))
		var room := float(d.get("room", 160.0))
		var wd := KitArt.world(level) if level != null else "old"
		var tone := KitArt.tone(wd)
		# the room behind: a dark hollow in the rock with the chest (it dissolves into the rock: no edge anywhere)
		if bool(d.get("wall", true)):
			KitArt.hollow_dark(self, Rect2(0, -h, room + 80.0, h))
		if d.has("wall_h") and not open:                  # (Q155: what bars the way under water is seen: a curtain of old roots)
			var wh := float(d.wall_h)
			for r in 3:
				KitArt.fill(self, "braid_up", Rect2(-42.0 + r * 24.0 + 3.0 * sin(_t * 1.1 + r), -wh - 10.0, 40.0, wh + 20.0), tone)
		if not taken:
			var c := Vector2(room, 0)
			KitArt.glow(self, c + Vector2(0, -30), 90.0, Color(1.0, 0.76, 0.35, 0.4 + 0.1 * sin(_t * 2.0)))
			KitArt.put(self, "chest", c + Vector2(0, 5), 72.0)
			if open:
				V6.marker(self, c + Vector2(0, -110), _t)
		if open and not bool(d.get("wall", true)):
			return
		if open:
			for i in 6:                                       # the broken stones lie at its foot
				KitArt.put(self, "boulder", Vector2(-30 + i * 14.0, 8.0), 24.0 + (i % 3) * 7.0, tone, i % 2 == 1)
			return
		if String(d.aux) == "nimbeak":                    # L3-B: the cloud nest's door: a puffed cloud bank (blue-grey, never white: H6)
			for j in 6:
				KitArt.mid(self, "cloud", Vector2(sin(j * 1.7 + _t) * 8.0, -h + 34.0 + j * (h - 50.0) / 5.0), 66.0, Color(0.72, 0.82, 0.96), 0.0, j % 2 == 1)
		else:                                              # the cracked wall: stones that only the right friend can move
			for i in range(int(ceil((h - 20.0) / 50.0)) - 1, -1, -1):
				KitArt.put(self, "ch01_items/hazards/boulder_b" if i % 2 == 0 else "boulder", Vector2((i % 2) * 14.0 - 7.0, 8.0 - i * 50.0), 82.0, tone, i % 2 == 1)
		var pic := Vector2(0, -h * 0.55)                    # the sign: whose door it is
		KitArt.glow(self, pic, 62.0, Color(0.56, 0.88, 0.9, 0.55 + 0.25 * sin(_t * 3.0)))
		KitArt.mid(self, "paw", pic, 58.0)

	func labels() -> Array:
		if open or level == null or not near_actor(340.0, 300.0):
			return []
		var name := Strings.t(String(Inventory.aux_def(String(d.aux)).get("name", "")))
		if Inventory.aux() == String(d.aux):
			return [[Vector2(0, -float(d.get("h", 260.0)) - 40.0), Strings.t("treasure_use_power") % name, 22, Color("ffd27a")]]
		if _offer:
			return [[Vector2(0, -float(d.get("h", 260.0)) - 40.0), Strings.t("treasure_trial") % name, 22, Color("9fe6c8")]]
		return [[Vector2(0, -float(d.get("h", 260.0)) - 40.0), Strings.t("treasure_invite") % [name, UI.fa(int(Inventory.aux_def(String(d.aux)).get("coins", 0)))], 22, Color("ffd27a")]]


## TASK_46 (V7 «مسیر طلایی»): a fourth, faster way only an OWNED optional helper opens ("helper": kimar / perin / ...): a gold
## plank from x0 to x1 (one way) with dew on it. Nothing the way needs is on it (H11). First used in L4; built here for L3+.
class Golden extends Base:
	var on := false

	func _ready() -> void:
		z_index = 2
		add_to_group("v6_golden")
		refresh()

	func refresh() -> void:                                  # (again after the preparation window: the helper may be bought there)
		if on:
			return
		on = Inventory.owns_helper(String(d.helper))
		if on:
			Props.one_way_body(self, Vector2.ZERO, Vector2(float(d.x1) - float(d.x0), float(d.get("y1", d.y)) - float(d.y)))

	func _draw() -> void:
		if not on:
			return
		var end := Vector2(float(d.x1) - float(d.x0), float(d.get("y1", d.y)) - float(d.y))
		var n := maxi(1, int(end.length() / 260.0))
		for i in n:
			KitArt.span(self, "branch", end * (float(i) / n) - Vector2(8, 0), end * (float(i + 1) / n) + Vector2(8, 0), 52.0, Color(1.35, 1.15, 0.7))
		for i in n * 3:
			KitArt.mid(self, "spark", end * ((i + 0.5) / (n * 3.0)) + Vector2(0, -12 - 4.0 * sin(_t * 3.0 + i)), 19.0, Color(1, 1, 1, 0.75))


## Q143: a rope slide from a marked rope peg ("needs": the flag of the job that tied the grandfather's rope there). Standing at
## the peg and running toward the far end he hangs from the rope and slides down it to (x1, y1) (his feet). Optional shortcut.
class Zip extends Base:
	var riding := false
	var u := 0.0
	var rides := 0
	var _cool := 0.0
	const HANG := 215.0                ## from his feet up to his hands on the rope

	func _ready() -> void:
		z_index = 4
		add_to_group("v6_zip")

	func tied() -> bool:
		return st().all_of(d.get("needs", []))

	func _ends() -> Array:
		return [Vector2(float(d.x), float(d.y) - HANG), Vector2(float(d.x1), float(d.y1) - HANG)]

	func step(delta: float) -> void:
		_cool = maxf(0.0, _cool - delta)
		var a: HeroBody = st().actor()
		if a == null or st().actor_id() != "hero":
			return
		var e: Array = _ends()
		var dir := signf(float(d.x1) - float(d.x))
		if not riding:
			if tied() and _cool <= 0.0 and a.is_on_floor() and absf(a.global_position.x - float(d.x)) < 50.0 and absf(a.global_position.y - float(d.y)) < 40.0 \
					and level.control.run * dir > 0.2:
				riding = true
				u = 0.0
				rides += 1
				a.frozen = true
				Snd.play("rope_cut", -6.0, 1.3)
			return
		var e0: Vector2 = e[0]
		var e1: Vector2 = e[1]
		u = minf(1.0, u + delta * float(d.get("speed", 560.0)) / e0.distance_to(e1))
		a.global_position = e0.lerp(e1, u) + Vector2(0, HANG)
		a.facing = dir
		if u >= 1.0:
			riding = false
			_cool = 1.0
			a.frozen = false
			a.velocity = Vector2(dir * 160.0, 0.0)

	func _draw() -> void:
		var e := _ends()
		var o := global_position
		var wd := KitArt.world(level)
		# the peg: a stake with its rope collar, always seen; the rope only once it is tied
		KitArt.post(self, wd, 0.0, -78.0, 6.0, 24.0)
		if tied():
			var sag := Vector2(0, 26)
			var e0: Vector2 = e[0]
			var e1: Vector2 = e[1]
			var prev: Vector2 = e[0] - o
			KitArt.post(self, wd, e1.x - o.x, e1.y - o.y - 12.0, e1.y - o.y + HANG, 24.0)
			for i in range(1, 9):
				var k := i / 8.0
				var p2: Vector2 = e0.lerp(e1, k) - o + sag * sin(k * PI)
				KitArt.rope(self, wd, prev, p2, 8.0)
				prev = p2
