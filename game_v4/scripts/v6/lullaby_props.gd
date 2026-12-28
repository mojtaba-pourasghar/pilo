class_name V6Lull
extends RefCounted
## TASK_50 part B (L7-B «لالایی»): PLACEHOLDER pictures, never final art.
##   Lullaby  v6_lullaby  three note stones (SPARK by Pilo, GROW by Verdlin, ARROW by Arsam's bow) to be sounded in a seeded
##                        order. The order is shown by the memory of the room (piece W7), or read from the old tablet without it.
##                        Ways: all three by hand (✦ and the bow); «بمان»: a companion left on its stone keeps answering;
##                        Dravo's music box plays one note by itself.
##                        "encore" {needs, set, verses}: (Q158, only with A's deed) after the waves the memory bell shows more verses of
##                        the song, in the other seeded orders; they stand where the removed wave stood.
##   Bloom    v6_bloom    something of this place that wakes with a flag: "kind": flowers | big_flower | crystal | bells | keepsake

const ORDERS := [["spark", "grow", "arrow"], ["grow", "arrow", "spark"], ["arrow", "spark", "grow"]]
const WHO := {"spark": "pilo", "grow": "verdlin"}
const COL := {"spark": Color("9ad3e6"), "grow": Color("e58fb0"), "arrow": Color("c9963e")}
const PITCH := {"spark": 1.25, "grow": 1.0, "arrow": 0.8}


static func note_icon(ci: CanvasItem, note: String, at: Vector2, col: Color, k := 1.0) -> void:
	match note:
		"spark":                                     # a four-pointed spark
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -16) * k, at + Vector2(4, -4) * k, at + Vector2(16, 0) * k, at + Vector2(4, 4) * k,
				at + Vector2(0, 16) * k, at + Vector2(-4, 4) * k, at + Vector2(-16, 0) * k, at + Vector2(-4, -4) * k]), col)
		"grow":                                      # a flower
			for i in 5:
				ci.draw_circle(at + Vector2.from_angle(TAU * i / 5.0 - PI / 2) * 9.0 * k, 6.0 * k, col)
			ci.draw_circle(at, 5.0 * k, Color("fff6dc", col.a))
		_:                                           # an arrow
			ci.draw_line(at + Vector2(-13, 13) * k, at + Vector2(9, -9) * k, col, 5.0 * k)
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(15, -15) * k, at + Vector2(1, -13) * k, at + Vector2(13, -1) * k]), col)


## the bell of the third note: a thing only an arrow reaches (and no creature)
class Chime extends Node2D:
	var song: Node

	func hit_center() -> Vector2:
		return global_position

	func hit(by: Variant) -> void:
		if not (by is Companion):
			song.call("sound", "arrow", false)


class Lullaby extends V6.Base:
	var order: Array = []
	var at := 0                      ## notes of the song heard so far
	var sounds := 0                  ## (tests)
	var wrong := 0                   ## (tests)
	var seated := {}                 ## note -> true: a companion was told to stay there
	var by_box := 0                  ## notes the music box played (tests)
	var verse := 0                   ## 0: the lullaby itself; 1..: the verses of the encore
	var _first := 0                  ## the seeded order of the lullaby
	var flash := {}                  ## note -> seconds it still glows
	var memory_t := -1.0             ## the memory show (W7)
	var chime: V6Lull.Chime
	var _left := 0.0                 ## the time left for the next note by hand
	var _auto := 0.0
	var _hold := {}                  ## note -> seconds its companion has stood there
	var _done_say := {}

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_lullaby")
		add_to_group("v6_power")
		_first = V6.pair_pick("ch01_l7_lullaby", V6Lull.ORDERS.size())
		order = V6Lull.ORDERS[_first]
		chime = V6Lull.Chime.new()
		chime.song = self
		chime.position = Vector2(float(d.stones.arrow) - float(d.x), -float(d.get("chime_h", 250.0)))
		add_child(chime)

	func ready_now() -> bool:
		if not st().all_of(d.get("needs", [])):
			return false
		return not st().has(String(d.set)) or encore_open()

	## the further verses may be sung now
	func encore_open() -> bool:
		var e: Dictionary = d.get("encore", {})
		return not e.is_empty() and st().has(String(d.set)) and st().all_of(e.get("needs", [])) and not st().has(String(e.set))

	## every verse there is in this level has been sung
	func finished() -> bool:
		var e: Dictionary = d.get("encore", {})
		return st().has(String(d.set)) and (e.is_empty() or st().has(String(e.set)))

	func _next_verse() -> void:
		verse += 1
		order = V6Lull.ORDERS[(_first + verse) % V6Lull.ORDERS.size()]
		at = 0
		_left = 0.0
		_hold.clear()
		memory_t = 0.0                                       # the bell shows this verse, then it is played
		level.say_queued(Strings.t("l7b_say_encore%d" % mini(verse, 3)), 3.5, "l7b_say_encore%d" % verse)

	func stone(note: String) -> Vector2:
		return Vector2(float(d.stones[note]), global_position.y)

	func sound(note: String, auto: bool) -> void:
		if not ready_now() or (verse > 0 and memory_t >= 0.0) or at >= order.size():
			return
		flash[note] = 1.2
		sounds += 1
		Snd.play("piece_found", -6.0, V6Lull.PITCH[note])
		if note != String(order[at]):
			if not auto:
				wrong += 1
				at = 0
				_left = 0.0
				Snd.play("deny", -8.0)
				level.say_queued(Strings.t("l7b_say_wrong_note"), 3.0, "l7b_say_wrong_note%d" % wrong)
			return
		at += 1
		if not auto:
			_left = float(d.get("window", 14.0))
		_auto = 0.9
		st().set_flag("note_%d_played" % at)
		if at >= order.size():
			if verse == 0:
				st().set_flag(String(d.set))
				level.say_queued(Strings.t("l7b_say_sung"), 3.5, "l7b_say_sung")
			elif verse < int(d.encore.verses):
				_next_verse()
			else:
				st().set_flag(String(d.encore.set))
				level.say_queued(Strings.t("l7b_say_encore_done"), 3.5, "l7b_say_encore_done")

	func step(delta: float) -> void:
		for n in flash.keys():
			flash[n] = maxf(0.0, float(flash[n]) - delta)
		var a: HeroBody = st().actor()
		# the order: shown by the room's memory (W7); without it a ghost of the missing light and the tablet to read by hand
		var near_hall: bool = a != null and absf(a.global_position.x - float(d.x)) < 260.0 and absf(a.global_position.y - float(d.y)) < 200.0
		if near_hall and not st().has("order_read") and not _done_say.has("room"):
			_done_say["room"] = true
			if Pieces.has_all(["W7"]):
				memory_t = 0.0
				level.say_queued(Strings.t("l7b_say_memory"), 3.5, "l7b_say_memory")
			else:
				level.say_queued(Strings.t("l7b_say_empty_room"), 4.0, "l7b_say_empty_room")
		if memory_t >= 0.0:
			memory_t += delta
			if memory_t >= float(d.get("memory_secs", 6.0)):
				memory_t = -1.0
				st().set_flag("order_read")
		if encore_open() and verse == 0:
			_next_verse()
		if finished() or (st().has(String(d.set)) and not encore_open()):
			at = order.size()
			chime.remove_from_group("strikeable")
			return
		if not ready_now() or (verse > 0 and memory_t >= 0.0):
			return
		if not chime.is_in_group("strikeable"):
			chime.add_to_group("strikeable")
		if a != null and a.ranged and a.ammo < 1.0 and near_hall:          # never stuck for lack of arrows (rule 20)
			a.ammo = 3.0
			level.say_queued(Strings.t("v6_arrows_given"), 3.0, "v6_arrows_given")
		if _left > 0.0:
			_left -= delta
			if _left <= 0.0:
				at = 0
				Snd.play("deny", -12.0)
		_companion(delta, a)
		_auto = maxf(0.0, _auto - delta)
		if at >= order.size():
			return
		var next := String(order[at])
		var box: bool = next == String(d.get("box_note", "spark")) and st().has(String(d.get("box", "music_box")))
		if _auto <= 0.0 and (seated.has(next) or box):
			if box and not seated.has(next):
				by_box += 1
			sound(next, true)

	## step 130 (Q177): Pilo / Verdlin is called to its stone; its power wakes the stone and it keeps answering in its turn
	func call_open(key: String) -> bool:
		return ready_now() and not seated.has(key)

	func power_by(who: String, body: HeroBody) -> bool:
		for note in V6Lull.WHO:
			if String(V6Lull.WHO[note]) == who and call_open(note) and body.global_position.distance_to(stone(note)) < 150.0:
				seated[note] = true
				flash[note] = 1.2
				Snd.play("piece_found", -6.0, V6Lull.PITCH[note])
				st().set_flag("stone_" + String(note))
				return true
		return false

	func _companion(delta: float, a: HeroBody) -> void:
		if st().party is PartyCall:
			return
		var c: Companion = level.companion
		if c == null or a == null:
			return
		for note in V6Lull.WHO:
			var p := stone(note)
			var mine := String(c.kind_id) == String(V6Lull.WHO[note])
			var there := mine and c.global_position.distance_to(p) < 190.0      # (a companion walks a little behind him)
			if mine and seated.has(note) and not c.order_stay:        # it gets up and comes with him again
				seated.erase(note)
			if there and c.order_stay:
				seated[note] = true
			var with_him: bool = there and st().actor_id() == "hero" and a.is_on_floor() and absf(a.velocity.x) < 40.0 \
				and absf(a.global_position.x - p.x) < 110.0
			if with_him and not seated.has(note):
				var before := float(_hold.get(note, 0.0))
				_hold[note] = before + delta
				if before < 0.6 and float(_hold[note]) >= 0.6:       # once each time they come to the stone together
					sound(note, false)
			elif not there or absf(a.global_position.x - p.x) > 150.0:
				_hold[note] = 0.0

	func _draw() -> void:
		var o := global_position
		var live := st().has(String(d.set)) and not encore_open()
		for note in d.stones:
			var p := stone(note) - o
			var lit: bool = live or float(flash.get(note, 0.0)) > 0.0
			var col: Color = V6Lull.COL[note]
			draw_colored_polygon(PackedVector2Array([p + Vector2(-40, 0), p + Vector2(40, 0), p + Vector2(26, -34), p + Vector2(-26, -34)]), Color("5e6b5a"))
			draw_circle(p + Vector2(0, -52), 22.0, Color(col, 0.35 if not lit else 0.95))
			V6Lull.note_icon(self, note, p + Vector2(0, -52), Color(col.lightened(0.3), 1.0 if lit else 0.7))
			if seated.has(note) and not (st().party is PartyCall):
				var c: Companion = level.companion
				if c == null or String(c.kind_id) != String(V6Lull.WHO[note]):    # it waits there while the other walks
					var b := p + Vector2(46, 0)
					var fur := Color("c2703a") if note == "spark" else Color("6f8f4a")
					draw_circle(b + Vector2(0, -20), 20.0, fur)
					draw_circle(b + Vector2(12, -46), 14.0, fur.lightened(0.1))
					draw_circle(b + Vector2(17, -48), 3.0, Color("241a14"))
		# the bell over the arrow stone hangs on its frame, which stands on the floor
		var bp := chime.position
		var wood := Color("5f4126")
		draw_rect(Rect2(bp.x - 70, bp.y - 44, 14, -bp.y + 44), wood)
		draw_rect(Rect2(bp.x - 70, bp.y - 44, 92, 12), wood.lightened(0.12))
		draw_line(Vector2(bp.x, bp.y - 34), Vector2(bp.x, bp.y - 18), Color("c8a15a"), 4.0)
		var gold := Color("c9963e") if float(flash.get("arrow", 0.0)) <= 0.0 and not live else Color("ffd27a")
		draw_colored_polygon(PackedVector2Array([bp + Vector2(-24, 18), bp + Vector2(24, 18), bp + Vector2(14, -14), bp + Vector2(-14, -14)]), gold)
		draw_circle(bp + Vector2(0, 22), 6.0, wood)
		# the tablet: the order, once it is known
		var tab := Vector2(float(d.tablet) - o.x, -150.0)
		draw_rect(Rect2(tab.x - 8, tab.y + 40, 16, 110), wood)
		draw_rect(Rect2(tab.x - 80, tab.y - 34, 160, 74), Color("6a6e86"))
		for i in 3:
			var q := tab + Vector2(-48.0 + 48.0 * i, 4)
			if st().has("order_read") and not (verse > 0 and memory_t >= 0.0):
				var note := String(order[i])
				V6Lull.note_icon(self, note, q, Color(V6Lull.COL[note], 1.0 if i >= at else 0.35))
			else:
				draw_circle(q, 9.0, Color(0.2, 0.22, 0.3, 0.8))
		if not Pieces.has_all(["W7"]) and not st().has("order_read"):       # the trace of time: the lantern of the past is dark
			var g := tab + Vector2(0, -78.0 + 4.0 * sin(_t * 2.0))
			var ghost := Color(0.6, 0.82, 0.95, 0.55)
			draw_colored_polygon(PackedVector2Array([g + Vector2(-14, -22), g + Vector2(14, -22), g]), ghost)
			draw_colored_polygon(PackedVector2Array([g + Vector2(-14, 22), g + Vector2(14, 22), g]), ghost)
		if memory_t >= 0.0:                                                  # grandfather's lantern shows the three notes in turn
			var k := int(memory_t / (float(d.get("memory_secs", 6.0)) / 3.0))
			var c := Vector2(0, -285)                                               # (under the HUD's goal card)
			var frame := PackedVector2Array()
			for n in 28:
				var ang := TAU * n / 28.0
				frame.append(c + Vector2(cos(ang) * 150.0, sin(ang) * 100.0) * (1.0 + 0.03 * sin(ang * 5.0)))
			draw_colored_polygon(frame, Color(0.84, 0.72, 0.52, 0.93))
			var ink := Color("4a3528")
			var man := c + Vector2(-92, 4)                                      # the grandfather, standing, with his lantern
			draw_circle(man, 14.0, ink)
			draw_colored_polygon(PackedVector2Array([man + Vector2(-16, 56), man + Vector2(-8, 14), man + Vector2(8, 14), man + Vector2(16, 56)]), ink)
			draw_line(man + Vector2(6, 22), man + Vector2(30, 34), ink, 5.0)
			draw_circle(man + Vector2(33, 40), 8.0, Color("f7b955"))
			var deer := c + Vector2(84, 26)                                     # the young guardian, antlers up
			draw_colored_polygon(PackedVector2Array([deer + Vector2(-30, 6), deer + Vector2(-12, -10), deer + Vector2(28, -6), deer + Vector2(30, 14), deer + Vector2(-24, 18)]), ink)
			for lx in [-22.0, -10.0, 16.0, 26.0]:
				draw_line(deer + Vector2(lx, 12), deer + Vector2(lx, 36), ink, 5.0)
			var head := deer + Vector2(-34, -20)
			draw_line(deer + Vector2(-22, -4), head, ink, 11.0)
			draw_circle(head, 11.0, ink)
			for side in [-1.0, 1.0]:
				var tip: Vector2 = head + Vector2(12.0 * side - 2.0, -30)
				draw_line(head + Vector2(3.0 * side, -8), tip, ink, 4.0)
				draw_line(head.lerp(tip, 0.6), head.lerp(tip, 0.6) + Vector2(11.0 * side, -8), ink, 3.0)
			var note := String(order[mini(k, 2)])
			V6Lull.note_icon(self, note, c + Vector2(0, -34), V6Lull.COL[note].darkened(0.3), 2.0)
			for i in 3:
				draw_circle(c + Vector2(-22 + 22 * i, 72), 6.0, Color("4a3528") if i <= k else Color(0.29, 0.21, 0.16, 0.28))


class Bloom extends V6.Base:
	var awake := 0.0

	func _ready() -> void:
		z_index = int(d.get("z", 1))
		add_to_group("v6_bloom")
		drop_to_floor.call_deferred()

	func step(delta: float) -> void:
		if st().all_of(d.get("needs", [])):
			awake = minf(1.0, awake + delta * 0.7)

	func _draw() -> void:
		var grey := Color("8c8f91")
		var w := float(d.get("w", 240.0))
		match String(d.kind):
			"flowers":                                  # the silent garden: colour comes back with the first note
				var cols := [Color("e58fb0"), Color("f2c14e"), Color("9ad3e6"), Color("c58bd8")]
				for i in int(w / 46.0):
					var x := -w * 0.5 + 46.0 * i + 12.0 * sin(i * 2.7)
					var h := 30.0 + 18.0 * absf(sin(i * 1.7))
					var c: Color = grey.lerp(cols[i % 4], awake)
					draw_line(Vector2(x, 0), Vector2(x + 3, -h), grey.lerp(Color("3f6b4a"), awake), 4.0)
					for j in 5:
						draw_circle(Vector2(x + 3, -h) + Vector2.from_angle(TAU * j / 5.0) * 8.0, 6.0, c)
					draw_circle(Vector2(x + 3, -h), 4.0, grey.lerp(Color("fff6dc"), awake))
			"big_flower":
				draw_line(Vector2.ZERO, Vector2(0, -110), Color("3f6b4a"), 14.0)
				var open := 0.25 + 0.75 * awake
				for j in 7:
					var a := -PI / 2 + (j - 3) * 0.5 * open
					draw_circle(Vector2(0, -120) + Vector2.from_angle(a) * 52.0 * open, 24.0, grey.lerp(Color("e58fb0"), 0.35 + 0.65 * awake))
				draw_circle(Vector2(0, -122), 18.0, Color("f2c14e"))
			"crystal":
				if awake > 0.0:
					draw_circle(Vector2(0, -44), 80.0, Color(0.6, 0.83, 0.9, 0.16 * awake * (0.8 + 0.2 * sin(_t * 5.0))))
				for s in [[-30, 62, -0.25], [0, 96, 0.05], [28, 54, 0.3]]:
					var base := Vector2(float(s[0]), 0)
					var tip := base + Vector2(float(s[2]) * float(s[1]), -float(s[1]))
					draw_colored_polygon(PackedVector2Array([base + Vector2(-15, 0), tip + Vector2(-9, 16), tip, tip + Vector2(11, 14), base + Vector2(15, 0)]),
						Color("5d7480").lerp(Color("9ad3e6"), awake))
			"bells":                                     # bells on a frame that stands on the floor
				var wood := Color("5f4126")
				draw_rect(Rect2(-w * 0.5, -250, 16, 250), wood)
				draw_rect(Rect2(w * 0.5 - 16, -250, 16, 250), wood)
				draw_rect(Rect2(-w * 0.5, -262, w, 16), wood.lightened(0.12))
				for i in 3:
					var x := -w * 0.25 + w * 0.25 * i
					var sway := 7.0 * sin(_t * 2.0 + i) * awake
					var p := Vector2(x + sway, -198.0 + 16.0 * (i % 2))
					draw_line(Vector2(x, -246), p, Color("c8a15a"), 3.0)
					draw_colored_polygon(PackedVector2Array([p + Vector2(-20, 34), p + Vector2(20, 34), p + Vector2(11, 2), p + Vector2(-11, 2)]), Color("c9963e"))
			"keepsake":                                   # the memory bell of the old part (its deed): rung silver over a low board
				var wood2 := Color("5f4126")
				draw_rect(Rect2(-60, -170, 14, 170), wood2)
				draw_rect(Rect2(46, -170, 14, 170), wood2)
				draw_rect(Rect2(-66, -182, 132, 14), wood2.lightened(0.12))
				draw_colored_polygon(PackedVector2Array([Vector2(-28, -108), Vector2(28, -108), Vector2(16, -156), Vector2(-16, -156)]), Color("d7dee8"))
				draw_circle(Vector2(0, -102), 7.0, Color("8a93a6"))
