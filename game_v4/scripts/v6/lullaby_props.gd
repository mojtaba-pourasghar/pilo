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
	var c := Color(1, 1, 1, col.a)
	match note:
		"spark":                                     # a four-pointed spark
			KitArt.mid(ci, "spark", at, 44.0 * k, c)
		"grow":                                      # a flower
			KitArt.mid(ci, "bloom", at, 34.0 * k, c)
		_:                                           # an arrow
			KitArt.mid(ci, "bow/arrow", at, 8.0 * k, c, -PI * 0.25)


## the memory picture that hangs in the air: the painted dawn meadow in a ring of light, soft at its rim (never a flat oval)
static func vision(ci: CanvasItem, c: Vector2, w: float, t: float, a: float) -> void:
	KitArt.glow(ci, c, w * 0.74, Color(1.0, 0.82, 0.5, 0.8 * a))
	var pic := KitArt.pic("world/l1_mdawn_L0")
	var n := 40
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var cols := PackedColorArray()
	for i in n:
		var v := Vector2.from_angle(TAU * i / n)
		pts.append(c + v * Vector2(w * 0.5, w * 0.33))
		uv.append(Vector2(0.5, 0.52) + v * Vector2(0.42, 0.42))
		cols.append(Color(1.0, 0.93, 0.8, a))
	ci.draw_polygon(pts, cols, uv, pic)
	ci.draw_texture_rect(KitArt.pic("swirl"), Rect2(c - Vector2(w * 0.61, w * 0.42), Vector2(w * 1.22, w * 0.84)), false, Color(1.0, 0.86, 0.6, a * (0.9 + 0.1 * sin(t * 2.0))))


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
		var wd := KitArt.world(level)
		var tone := KitArt.tone(wd)
		var live := st().has(String(d.set)) and not encore_open()
		for note in d.stones:
			var p := stone(note) - o
			var lit: bool = live or float(flash.get(note, 0.0)) > 0.0
			var col: Color = V6Lull.COL[note]
			if lit:
				KitArt.glow(self, p + Vector2(0, -56), 100.0, Color(col.r, col.g, col.b, 0.8))
			KitArt.box(self, wd, "slab", Rect2(p + Vector2(-54, -34), Vector2(108, 44)), tone)
			KitArt.mid(self, "v3/l1_pond_v3/05", p + Vector2(0, -56), 62.0, col.lerp(Color.WHITE, 0.45) if lit else tone * Color(0.8, 0.8, 0.86))
			V6Lull.note_icon(self, note, p + Vector2(0, -56), Color(1, 1, 1, 1.0 if lit else 0.75), 1.2)
			if seated.has(note) and not (st().party is PartyCall):
				var c: Companion = level.companion
				if c == null or String(c.kind_id) != String(V6Lull.WHO[note]):    # it waits there while the other walks
					KitArt.put(self, "art_pass/named/fox_face" if note == "spark" else "art_pass/named/verdlin", p + Vector2(58, 2), 62.0)
		# the bell over the arrow stone hangs on its frame, which stands on the floor
		var bp := chime.position
		KitArt.post(self, wd, bp.x - 63, bp.y - 52, 6.0, 20.0)
		KitArt.along(self, wd, "beam", bp + Vector2(-80, -42), bp + Vector2(34, -42), 20.0)
		KitArt.rope(self, wd, bp + Vector2(0, -36), bp + Vector2(0, -16), 6.0)
		if float(flash.get("arrow", 0.0)) > 0.0 or live:
			KitArt.glow(self, bp, 74.0, Color(1.0, 0.8, 0.42, 0.8))
		KitArt.mid(self, "bell", bp + Vector2(0, 4), 66.0, Color.WHITE, sin(_t * 18.0) * 0.2 if float(flash.get("arrow", 0.0)) > 0.0 else 0.0)
		# the tablet: the order, once it is known
		var tab := Vector2(float(d.tablet) - o.x, -150.0)
		KitArt.post(self, wd, tab.x, tab.y + 30, 6.0, 20.0)
		KitArt.fill(self, "board", Rect2(tab + Vector2(-92, -46), Vector2(184, 100)), tone)
		for i in 3:
			var q := tab + Vector2(-48.0 + 48.0 * i, 4)
			if st().has("order_read") and not (verse > 0 and memory_t >= 0.0):
				V6Lull.note_icon(self, String(order[i]), q, Color(1, 1, 1, 1.0 if i >= at else 0.35), 1.1)
			else:
				KitArt.mid(self, "swirl", q, 24.0, Color(0.6, 0.62, 0.75, 0.8))
		if not Pieces.has_all(["W7"]) and not st().has("order_read"):       # the trace of time: the lantern of the past is dark
			KitArt.mid(self, "ui/v4/i_hero", tab + Vector2(0, -84.0 + 4.0 * sin(_t * 2.0)), 58.0, Color(0.7, 0.9, 1.0, 0.6))
		if memory_t >= 0.0:                                                  # grandfather's lantern shows the three notes in turn
			var k := int(memory_t / (float(d.get("memory_secs", 6.0)) / 3.0))
			var c := Vector2(0, -285)                                               # (under the HUD's goal card)
			V6Lull.vision(self, c, 330.0, _t, 1.0)
			KitArt.put(self, "art_pass/named/antlerion", c + Vector2(76, 74), 118.0, Color(0.92, 0.84, 0.72), true)      # the young guardian
			var note := String(order[mini(k, 2)])
			KitArt.glow(self, c + Vector2(-58, -8), 70.0, Color(1.0, 0.8, 0.42, 0.7))
			V6Lull.note_icon(self, note, c + Vector2(-58, -8), Color.WHITE, 2.2)
			for i in 3:
				KitArt.mid(self, "gold_drop", c + Vector2(-88 + 30 * i, 66), 26.0, Color.WHITE if i <= k else Color(0.5, 0.45, 0.42, 0.5))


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
		var w := float(d.get("w", 240.0))
		var wd := KitArt.world(level)
		var grey := Color(0.66, 0.68, 0.74)
		match String(d.kind):
			"flowers":                                  # the silent garden: colour comes back with the first note
				var plain := ["v3/grey_kit_v3/27", "v3/grey_kit_v3/17", "props/envA_new/p09"]
				var full := ["v3/dawn_kit_v3/35", "v3/dawn_kit_v3/37", "v3/garden_kit_v3/44", "v3/dawn_kit_v3/36"]
				for i in int(w / 56.0):
					var x := -w * 0.5 + 56.0 * i + 12.0 * sin(i * 2.7)
					var h := 54.0 + 22.0 * absf(sin(i * 1.7))
					if awake < 1.0:
						KitArt.put(self, plain[i % 3], Vector2(x, 6), h, Color(1, 1, 1, 1.0 - awake))
					if awake > 0.0:
						KitArt.put(self, full[i % 4], Vector2(x, 6), h * (0.8 + 0.3 * awake), Color(1, 1, 1, awake), false, sin(_t * 1.3 + i) * 0.04)
			"big_flower":
				KitArt.put(self, "v3/env_moving_v3/01", Vector2(0, 4), 130.0, grey.lerp(Color.WHITE, awake))
				KitArt.put(self, "v3/dawn_kit_v3/29", Vector2(0, 6), 64.0, grey.lerp(Color.WHITE, awake))
				KitArt.mid(self, "bloom" if awake > 0.35 else "ch01_items/giant_tree/bud_half", Vector2(0, -132), 84.0 + 66.0 * awake, grey.lerp(Color.WHITE, awake), sin(_t) * 0.04)
			"crystal":
				if awake > 0.0:
					KitArt.glow(self, Vector2(0, -44), 130.0, Color(0.6, 0.83, 0.95, 0.6 * awake * (0.8 + 0.2 * sin(_t * 5.0))))
				KitArt.put(self, "crystal", Vector2(0, 8), 116.0, Color(0.5, 0.55, 0.66).lerp(Color(1.1, 1.1, 1.1), awake))
			"bells":                                     # bells on a frame that stands on the floor
				KitArt.post(self, wd, -w * 0.5 + 8, -254, 6.0, 24.0)
				KitArt.post(self, wd, w * 0.5 - 8, -254, 6.0, 24.0)
				KitArt.along(self, wd, "beam", Vector2(-w * 0.5 - 14, -254), Vector2(w * 0.5 + 14, -254), 26.0)
				for i in 3:
					var x := -w * 0.25 + w * 0.25 * i
					var len := 48.0 + 16.0 * (i % 2)
					var sw := 0.12 * sin(_t * 2.0 + i) * awake
					var p := Vector2(x, -246) + Vector2(0, len + 24.0).rotated(-sw)
					KitArt.rope(self, wd, Vector2(x, -246), Vector2(x, -246) + Vector2(0, len).rotated(-sw), 6.0)
					KitArt.mid(self, "bell", p, 62.0, grey.lerp(Color(1.1, 1.05, 0.95), awake), -sw)
			"keepsake":                                   # the memory bell of the old part (its deed): rung silver over a low board
				KitArt.post(self, wd, -53, -178, 6.0, 20.0)
				KitArt.post(self, wd, 53, -178, 6.0, 20.0)
				KitArt.along(self, wd, "beam", Vector2(-74, -178), Vector2(74, -178), 22.0)
				KitArt.mid(self, "bell", Vector2(0, -130), 78.0, Color(0.95, 1.1, 1.4), 0.05 * sin(_t * 1.6))
