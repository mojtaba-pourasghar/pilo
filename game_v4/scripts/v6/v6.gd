class_name V6
extends RefCounted
## TASK_44/45: the shared objects of V6 levels, from the level data ("props" of type v6_*). PLACEHOLDER pictures (flat shapes
## and painted pieces that already exist): the art list is docs/art_prompts/CH01_L2_ASSETS_NEEDED.md. Never final art.


static func make(d: Dictionary, level: Node) -> Node2D:
	var n: Node2D
	match String(d.type):
		"v6_task": n = Task.new()
		"v6_gate": n = Gate.new()
		"v6_solid": n = Solid.new()
		"v6_item": n = Item.new()
		"v6_basket": n = Basket.new()
		"v6_span": n = Span.new()
		"v6_trace": n = Trace.new()
		"v6_say": n = Say.new()
		"v6_piece": n = Piece.new()
		"v6_arena": n = ArenaDoor.new()
		"v6_at": n = FlagAt.new()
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
	var rng := RandomNumberGenerator.new()
	var s := Dev.env("KEY_SEED")
	if s != "":
		rng.seed = hash(s + String(d.get("id", "")))
	else:
		rng.randomize()
	var p: Array = spots[rng.randi() % spots.size()]
	return Vector2(float(p[0]), float(p[1]))


static func text(ci: CanvasItem, at: Vector2, value: String, size := 24, color := Color("fff6dc")) -> void:
	var f := GameFont.font("title")
	var w := f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_string_outline(f, at - Vector2(w * 0.5, 0), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color("2a1d12"))
	ci.draw_string(f, at - Vector2(w * 0.5, 0), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## the same words on a dark plate with a gold rim: they read over anything
static func tag(ci: CanvasItem, at: Vector2, value: String, size := 24, color := Color("fff6dc")) -> void:
	var f := GameFont.font("title")
	var w := f.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.05, 0.08, 0.14, 0.86)
	box.border_color = Color(0.91, 0.72, 0.29, 0.85)
	box.set_border_width_all(2)
	box.set_corner_radius_all(int(size * 0.5))
	ci.draw_style_box(box, Rect2(at + Vector2(-w * 0.5 - 14.0, -size * 1.05), Vector2(w + 28.0, size * 1.5)))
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
	var top: Array = [Rect2(view.x * 0.25, 0.0, view.x * 0.5, 170.0 * view.y / 720.0)]     # progress bar and goal chip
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

	func _draw() -> void:
		var to_screen := get_global_transform_with_canvas()
		var zoom := to_screen.get_scale().y
		for l in of.call("labels"):
			var size := int(l[2])
			var at: Vector2 = l[0]
			var w := GameFont.font("title").get_string_size(l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 28.0
			var box := Rect2(at + Vector2(-w * 0.5, -size * 1.05), Vector2(w, size * 1.5))
			var on: Rect2 = to_screen * box
			if on.end.x > 0.0 and on.position.x < get_viewport_rect().size.x:
				at.y += V6.clear_of(of.get("level"), on) / zoom
			V6.tag(self, at, l[1], size, l[3])


## a soft pulsing gold marker: "something can be done here" (rule 16)
static func marker(ci: CanvasItem, at: Vector2, t: float, color := Color(1.0, 0.82, 0.38)) -> void:
	var r := 17.0 + 3.0 * sin(t * 4.0)
	ci.draw_texture_rect(BowShot._soft_dot(), Rect2(at - Vector2(34, 34), Vector2(68, 68)), false, Color(color.r, color.g, color.b, 0.4 + 0.15 * sin(t * 4.0)))
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, r), at + Vector2(-r * 0.62, -r * 0.2), at + Vector2(0, -r * 0.6), at + Vector2(r * 0.62, -r * 0.2)]), color)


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
		if a == null or not near_actor(r) or not a.is_on_floor() or a.frozen:
			return false
		if absf(a.velocity.x) > 40.0 or (level.control != null and absf(level.control.run) > 0.05):
			return false
		if who == "pilo":
			var c: Node2D = level.companion
			return s.actor_id() == "hero" and c != null and absf(c.global_position.x - global_position.x) < 260.0
		return s.actor_id() == who

	## wooden posts from a platform down to the ground under it (rule 17)
	func posts(xs: Array) -> void:
		for x in xs:
			var y: float = level.floor_below(global_position.x + float(x), global_position.y + 4.0)
			var len := minf(y - global_position.y, 900.0)
			draw_rect(Rect2(float(x) - 9.0, 18.0, 18.0, len - 14.0), Color("5f4126"))
			draw_rect(Rect2(float(x) - 9.0, 18.0, 5.0, len - 14.0), Color("7d5932"))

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
		drop_to_floor.call_deferred()

	func missing() -> String:
		if not st().all_of(d.get("needs", [])):
			return "needs"
		var tool := String(d.get("tool", ""))
		if tool != "" and Inventory.tool_level(tool) <= 0:
			return "tool"
		var c := String(d.get("carry", ""))
		if c != "" and int(st().carry.get(c, 0)) < int(d.get("n", 1)):
			return "carry"
		return ""

	func _working(on: bool) -> void:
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
		why = missing()
		_offer_shop()
		if why == "" and ready_hands(String(d.get("who", "hero")), float(d.get("r", 95.0))):
			progress += delta / float(d.get("hold", 1.4))
			_working(true)
			if progress >= 1.0:
				_finish()
		else:
			if progress > 0.0:
				_working(false)
			progress = maxf(0.0, progress - delta * 2.0)

	func _finish() -> void:
		done = true
		progress = 1.0
		_working(false)
		var c := String(d.get("carry", ""))
		if c != "":
			st().take(c, int(d.get("n", 1)))
		if d.has("grant"):
			Pieces.grant(String(d.grant))
		Snd.play("gate", -6.0, 1.3)
		if d.has("say"):
			level.say_queued(Strings.t(String(d.say)), 3.4)
		st().set_flag(String(d.flag))

	func _draw() -> void:
		var look := String(d.get("look", "beam"))
		var wood := Color("8a5a2b")
		var stone := Color("6f7f6a")
		match look:
			"beam", "pier":
				draw_rect(Rect2(-46, -34, 92, 22), wood)
				draw_rect(Rect2(-40, -14, 12, 14), wood.darkened(0.3))
				draw_rect(Rect2(28, -14, 12, 14), wood.darkened(0.3))
				if done and look == "pier":
					for i in 4:
						draw_circle(Vector2(0, -12 - i * 30), 24 - i * 2, stone.darkened(0.08 * i))
			"wedge":                                   # a standing stone with a mossy head, its sign and the slot for the wedge
				var rock: Texture2D = L1.tex("stone_b")
				Props.draw_at(self, rock, Vector2(0, 8), 56.0)
				Props.draw_at(self, rock, Vector2(3, -26), 52.0, true)
				Props.draw_at(self, rock, Vector2(-2, -58), 42.0)
				var sun := String(d.get("mark", "sun")) == "sun"
				draw_circle(Vector2(0, -44), 14.0, Color(0.16, 0.13, 0.1, 0.9))
				draw_circle(Vector2(0, -44), 9.0, Color("ffd27a") if sun else Color("bcd2f0"))
				if not sun:
					draw_circle(Vector2(5, -47), 8.0, Color(0.16, 0.13, 0.1))
				draw_colored_polygon(PackedVector2Array([Vector2(-12, -18), Vector2(12, -18), Vector2(8, -4), Vector2(-8, -4)]), wood if done else Color("2a241c"))
			"rope":
				draw_line(Vector2(0, -200), Vector2(0, -8), Color("c8a15a") if not done else Color("c8a15a", 0.25), 6.0)
				draw_circle(Vector2(0, -8), 12, wood)
			"lever":
				draw_rect(Rect2(-22, -20, 44, 20), stone.darkened(0.2))
				var a := -0.6 if not done else 0.6
				draw_line(Vector2(0, -16), Vector2(0, -16) + Vector2(sin(a), -cos(a)) * 60.0, Color("c8a15a"), 9.0)
			"lamp":
				draw_rect(Rect2(-4, -60, 8, 60), wood)
				draw_circle(Vector2(0, -72), 14, Color("ffd27a") if done else Color("3a4a55"))
		if done:
			return
		V6.marker(self, Vector2(0, -130), _t)
		if progress > 0.0:
			draw_arc(Vector2(0, -130), 30.0, -PI / 2, -PI / 2 + TAU * progress, 32, Color("fff6dc"), 7.0, true)


	func labels() -> Array:
		var out := []
		if done:
			return out
		var who := String(d.get("who", "hero"))
		var p: Variant = st().party if level != null else null
		var offered: bool = p != null and ((p.is_switched() and String(p.active.d.helper) == who) or (p.can_switch() and String(p.near_post().d.helper) == who))
		if who != "hero" and not offered:
			out.append([Vector2(0, -214), Strings.t(("companion_" if who == "pilo" else "helper_") + who + "_short"), 22, Color("ffd27a")])
		if level != null and near_actor(float(d.get("r", 95.0)) * 2.2):
			if why == "tool":
				out.append([Vector2(0, -256), Strings.t("v6_need_tool"), 24, Color("ffb070")])
			elif why == "carry":
				out.append([Vector2(0, -256), Strings.t("v6_need_" + String(d.carry).split("_")[0]), 24, Color("ffb070")])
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
			Snd.play("gate", -4.0)
		if open:
			_fade = move_toward(_fade, 0.0, delta * 1.4)

	func _draw() -> void:
		if _fade <= 0.0:
			return
		var rock: Texture2D = L1.tex("stone_b")
		var sink := (1.0 - _fade) * 90.0
		for i in 20:                             # a tumble of rock as tall as the view
			var at := Vector2((i % 2) * 22.0 - 11.0, -i * 52.0 + sink)
			Props.draw_at(self, rock, at, 130.0 - float(i % 3) * 10.0, i % 2 == 1, Color(1, 1, 1, _fade))

	func labels() -> Array:                      # rule 16: the way is closed for a reason that can be read
		if not open and level != null and near_actor(420.0, 400.0):
			return [[Vector2(0, -250), Strings.t(String(d.get("why", "v6_closed"))), 24, Color("ffd27a")]]
		return []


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
				draw_rect(Rect2(p - 14, -4, 28, 14), Color("5a4a36"))
			return
		posts([14.0, w - 14.0])
		var x := 0.0
		while x < w - 1.0:
			var seg := minf(64.0, w - x)
			draw_rect(Rect2(x, (1.0 - _k) * -60.0, seg - 3.0, 26.0), Color("8a5a2b", _k))
			draw_rect(Rect2(x, (1.0 - _k) * -60.0, seg - 3.0, 6.0), Color("b98a52", _k))
			x += 64.0


## Something to pick up and carry (stones, a wedge): walking over it takes it.
class Item extends Base:
	var taken := false

	func _ready() -> void:
		z_index = 5
		add_to_group("v6_item")
		position = V6.spot_of(d)
		drop_to_floor.call_deferred()

	func step(_delta: float) -> void:
		if not taken and near_actor(70.0, 110.0) and st().actor_id() == "hero" and st().all_of(d.get("needs", [])):
			taken = true
			st().give(String(d.kind), int(d.get("n", 1)))
			if String(d.kind) == "clockpiece":
				st().set_flag("got_piece")
			Snd.play("heart", -6.0, 1.3)
			if d.has("say"):
				level.say_queued(Strings.t(String(d.say)), 3.0)
			visible = false

	func _draw() -> void:
		var kind := String(d.kind)
		var n := int(d.get("n", 1))
		if kind == "stone":
			for i in n:
				draw_circle(Vector2(i * 22 - 11 * (n - 1), -14), 14.0, Color("8a978a").darkened(0.08 * i))
		elif kind.begins_with("wedge"):
			draw_colored_polygon(PackedVector2Array([Vector2(-22, -4), Vector2(24, -18), Vector2(-22, -32)]), Color("b98a52"))
		else:
			draw_circle(Vector2(0, -18), 16.0, Color("c8a15a"))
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
		Snd.play("dew", -4.0, 0.7)
		if count > int(d.need):                    # too heavy: it tips and every stone comes back
			s.give("stone", count)
			count = 0
			level.say_queued(Strings.t("v6_too_heavy"), 3.0)
			s.flags.erase(String(d.flag))
		elif count == int(d.need):
			s.set_flag(String(d.flag))

	func _draw() -> void:
		var drop := 14.0 * float(count) / maxf(1.0, float(d.need))
		for side in [-64.0, 52.0]:                  # its frame stands on the ground
			draw_rect(Rect2(side, -222, 12, 222), Color("5f4126"))
		draw_rect(Rect2(-70, -232, 140, 14), Color("7d5932"))
		draw_line(Vector2(-30, -218), Vector2(-34, -40 + drop), Color("c8a15a"), 5.0)
		draw_line(Vector2(30, -218), Vector2(34, -40 + drop), Color("c8a15a"), 5.0)
		draw_rect(Rect2(-44, -40 + drop, 88, 26), Color("7a5230"))
		for i in count:
			draw_circle(Vector2(-26 + i * 24, -48 + drop), 13.0, Color("8a978a"))
		var sun := String(d.mark) == "sun"
		draw_circle(Vector2(0, -252), 16.0, Color("ffd27a") if sun else Color("bcd2f0"))
		if not sun:
			draw_circle(Vector2(8, -258), 14.0, Color("2a3a40"))
		for i in int(d.need):                      # the grooves: how many stones it wants
			draw_rect(Rect2(-int(d.need) * 9 + i * 18 + 3, -206, 12, 6), Color("2a1d12"))


## A flag set by simply arriving (the end of a stretch, the bridge test).
class FlagAt extends Base:
	func step(_delta: float) -> void:
		if not st().has(String(d.flag)) and st().all_of(d.get("needs", [])) and st().actor_id() == "hero" and near_actor(float(d.get("r", 80.0)), 260.0):
			st().set_flag(String(d.flag))
			if d.has("say"):
				level.say_queued(Strings.t(String(d.say)), 3.0)


## A line of a character when the hero reaches x (rule 19).
class Say extends Base:
	var said := false

	func step(_delta: float) -> void:
		if not said and near_actor(float(d.get("r", 120.0)), 320.0) and st().all_of(d.get("needs", [])):
			said = true
			level.say_queued(Strings.t(String(d.key)), float(d.get("secs", 3.6)))


## A bridge span (the new world): it holds only while a weight keeps it (Pilo on its plate) or the old world's work made it
## firm ("deed" / "flag"); else it shakes and falls under Arsam, who drops to the lower path, and it comes back.
class Span extends Base:
	var body: StaticBody2D
	var col: CollisionShape2D
	var shake := 0.0
	var fallen := 0.0
	var falls := 0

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
		if on and not firm():
			if shake == 0.0:
				Snd.play("hit", -10.0, 0.6)
			shake += delta
			if shake > float(d.get("warn", 0.6)):
				fallen = 3.0
				falls += 1
				col.disabled = true
				Snd.play("gate", -4.0, 0.6)
				level.say_queued(Strings.t("v6_span_fell"), 2.4)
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
			draw_rect(Rect2(x + off.x, off.y, seg - 4.0, 26.0), Color("8a5a2b", a))
			draw_rect(Rect2(x + off.x, off.y, seg - 4.0, 6.0), Color("b98a52", a))
			x += 70.0
			i += 1
		if d.has("plate"):
			var px := float(d.plate) - float(d.x0)
			var down := 8.0 if weighted() else 0.0
			draw_rect(Rect2(px - 40, -10 + down, 80, 12), Color("c8a15a"))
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
		drop_to_floor()
		if Pieces.has_all(d.get("need", [])):
			open = true
			return
		body = StaticBody2D.new()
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
		if near_actor(160.0, 300.0):
			waited += delta
			if not shown:
				shown = true
				level.say_queued(Strings.t("trace_companion"), 3.2)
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
		var ghost := Color(0.6, 0.82, 0.95, 0.28 + 0.1 * sin(_t * 2.4))
		for k in 20:
			draw_circle(Vector2((k % 2) * 16.0 - 8.0, -30 - k * 52), 32.0, ghost)
		draw_colored_polygon(PackedVector2Array([Vector2(-18, -268), Vector2(18, -268), Vector2(0, -248)]), Color("ffd27a"))
		draw_colored_polygon(PackedVector2Array([Vector2(0, -248), Vector2(18, -228), Vector2(-18, -228)]), Color("ffd27a"))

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

	func step(_delta: float) -> void:
		if not taken and near_actor(70.0, 110.0) and st().actor_id() == "hero":
			taken = true
			visible = false
			Pieces.grant(String(d.id))
			st().set_flag("piece_" + String(d.id))
			Snd.play("heart", -3.0, 1.1)
			level.call("_banner", Strings.t("piece_got") % Strings.t("piece_" + String(d.id)))

	func _draw() -> void:
		draw_texture_rect(BowShot._soft_dot(), Rect2(-44, -70, 88, 88), false, Color(1.0, 0.82, 0.35, 0.45 + 0.2 * sin(_t * 3.0)))
		draw_arc(Vector2(0, -26), 17.0, 0.0, TAU, 24, Color("c9932e"), 7.0)
		draw_line(Vector2(0, -44), Vector2(0, -64), Color("c9932e"), 7.0)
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
		body = StaticBody2D.new()
		var col := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(150.0, 600.0)
		col.shape = rect
		col.position = Vector2(20, -300)
		body.add_child(col)
		add_child(body)

	func step(delta: float) -> void:
		_cool = maxf(0.0, _cool - delta)
		if freed:
			modulate.a = move_toward(modulate.a, 0.0, delta * 0.7)
			rig.position.x += 90.0 * delta
			return
		rig.position.y = 6.0 + sin(_t * 2.2) * 3.0                       # it breathes (rule 22)
		rig.rotation = sin(_t * 1.1) * 0.02
		if arena == null and _cool <= 0.0 and st().all_of(d.get("needs", [])) and st().actor_id() == "hero" and near_actor(260.0, 200.0):
			start()

	func start() -> void:
		if OS.get_environment("NO_ARENA") != "":
			won()
			return
		arena = Arena.make(String(d.arena), level)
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
		level.say_queued(Strings.t("arena_freed"), 3.0)
		st().set_flag(String(d.flag))

	func _draw() -> void:
		if not freed:
			V6.marker(self, Vector2(0, -330), _t, Color(1.0, 0.45, 0.3))
