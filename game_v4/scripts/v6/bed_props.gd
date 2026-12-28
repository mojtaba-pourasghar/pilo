class_name V6Bed
extends RefCounted
## TASK_46 part B (CH01_L3_PUZZLES_AND_SURVIVAL, L3-B «بستر خشک», Arsam): the dry river bed's things, from the level data:
## OB37 slick mud (v6_mud "slick": shiny = it slides; a jump brakes; sliding too fast into the dip costs half a heart), OB39 soft
## mud (v6_mud "soft": slows him; standing still in it he sinks and is carried back to the save point), OB38 the slide of the
## gorge (v6_slide: a steep stone chute he cannot stop on, with a cracked lip and a dust line before each gap; falling into a gap
## drops him to the gorge floor below, half a heart, and the stone steps there lead back up). Every danger shows first (rule
## 16/21) and has a way back. PLACEHOLDER flat drawing (rule 10): docs/art_prompts/CH01_L3_ASSETS_NEEDED.md (part B).


## OB37 / OB39 the mud of the bed. "kind": "slick" | "soft". x0..x1 on the ground (its y follows the ground).
class Mud extends V6.Base:
	var slides := 0               ## times he slid into the dip (slick)
	var sinks := 0                ## times it took him back (soft)
	var brakes := 0               ## jumps that braked on it (slick)
	var _was_floor := true
	var _in_pit := false
	var _still := 0.0

	func _ready() -> void:
		z_index = 1
		add_to_group("v6_mud")

	func on_it(a: HeroBody) -> bool:
		if a == null or a.global_position.x < float(d.x0) or a.global_position.x > float(d.x1):
			return false
		var y: float = level.floor_below(a.global_position.x, a.global_position.y - 60.0)
		return absf(a.global_position.y - y) < 30.0

	func _physics_process(delta: float) -> void:
		var a: HeroBody = st().actor() if level != null and level.get("v6") != null else null
		if a == null:
			return
		var on := on_it(a)
		var floor_now := a.is_on_floor()
		if String(d.get("kind", "slick")) == "slick":
			if on and floor_now:
				a.slip = 1.0
				var dir := float(d.get("down", 1.0))       # the bed falls this way: it pulls him on (no stopping on the shine)
				a.velocity.x += dir * 520.0 * delta
			if on and _was_floor and not floor_now and a.velocity.y < -300.0:
				a.velocity.x *= 0.35                      # a jump brakes (the contract: «پرش برای ترمز»)
				brakes += 1
			if d.has("pit"):
				var p: Array = d.pit
				var inside := a.global_position.x > float(p[0]) and a.global_position.x < float(p[1]) and a.global_position.y > float(p[2]) - 20.0
				if inside and not _in_pit and absf(a.velocity.x) > 330.0:
					slides += 1
					Snd.play("splash_small", -4.0, 0.7)
					level.call("hurt", a.global_position.x - signf(a.velocity.x) * 40.0, "mud", 1)
				_in_pit = inside
		else:
			if on and floor_now:
				a.mud = 1.0
				_still = _still + delta if absf(a.velocity.x) < 25.0 and st().actor_id() == "hero" else maxf(0.0, _still - delta * 2.0)
				if _still > float(d.get("sink", 3.0)):
					_still = 0.0
					sinks += 1
					Snd.play("splash_small", -4.0, 0.5)
					level.say_queued(Strings.t("l3b_say_sank"), 2.6, "l3b_say_sank")
					level.call("rescue", "mud")
			else:
				_still = 0.0
		_was_floor = floor_now

	func sinking() -> float:
		return clampf(_still / float(d.get("sink", 3.0)), 0.0, 1.0)

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		var slick := String(d.get("kind", "slick")) == "slick"
		var t := KitArt.pic("mud" if slick else "soil_wet")
		var tw := t.get_width() / 3.0                              # the painted puddle in three parts: its left end, its middle, its right end
		var n := maxi(3, int(round(w / 44.0)))
		var each := w / n
		for i in n:
			var x := i * each
			var gy: float = level.floor_below(float(d.x0) + x, global_position.y - 200.0) - global_position.y
			var gy2: float = level.floor_below(float(d.x0) + minf(w, x + each), global_position.y - 200.0) - global_position.y
			var part := 0 if i == 0 else (2 if i == n - 1 else 1)
			var src := Rect2(tw * part, 0, tw, t.get_height())
			if part == 1:                                          # (the middle repeats back and forth: no seam)
				src = Rect2(tw * (1.0 + 0.25 * float(i % 3)), 0, tw * 0.5, t.get_height())
			draw_set_transform(Vector2(x, gy), atan2(gy2 - gy, each), Vector2.ONE)
			draw_texture_rect_region(t, Rect2(-1.0, -15.0, each / maxf(0.2, cos(atan2(gy2 - gy, each))) + 3.0, 36.0), src)
			draw_set_transform(Vector2.ZERO)
			if slick:                                    # the shine says «it slides» (amber-cream, never white: rule 18)
				if i % 2 == 0:
					KitArt.mid(self, "spark", Vector2(x + each * 0.5, (gy + gy2) * 0.5 - 6.0), 15.0, Color(1, 1, 1, 0.35 + 0.35 * sin(_t * 3.0 + x * 0.05)))
			elif i % 3 == 1:                                         # soft mud bubbles
				var b := fmod(_t * 0.7 + x * 0.013, 1.0)
				KitArt.mid(self, "bubble", Vector2(x + 20, gy - 8 - b * 6.0), 10.0 + b * 8.0, Color(0.85, 0.6, 0.4, 0.9 * (1.0 - b)))


## OB38 a stone chute down the gorge: on it he runs downhill at its own speed (he cannot stop); "gaps": [[x0, x1], ...] after it
## have a cracked lip and a line of dust over them (seen before); dropping into one: half a heart on the gorge floor below.
class Slide extends V6.Base:
	var falls := 0
	var _fell := {}

	func _ready() -> void:
		z_index = 2
		add_to_group("v6_slide")

	func _physics_process(delta: float) -> void:
		var a: HeroBody = st().actor() if level != null and level.get("v6") != null else null
		if a == null:
			return
		if not st().all_of(d.get("needs", [])):
			return                                    # TASK_48 (L5-A OB52): the water chute is a slide only while water runs on it
		var x := a.global_position.x
		if x > float(d.x0) and x < float(d.x1) and a.is_on_floor():
			var y: float = level.floor_below(x, a.global_position.y - 60.0)
			if bool(d.get("top_only", false)):          # (L5-A: rocks and a path run UNDER the chute: only its own top slides)
				y = level.floor_below(x, global_position.y - 60.0)
			if absf(a.global_position.y - y) < 30.0:
				var want := float(d.get("dir", 1.0)) * float(d.get("speed", 620.0))
				a.velocity.x = move_toward(a.velocity.x, want, 1400.0 * delta)
				a.slip = 1.0
		for g in d.get("gaps", []):
			var key := str(g)
			var below := x > float(g[0]) - 40.0 and x < float(g[1]) + 40.0 and a.global_position.y > float(g[2]) + 160.0
			if below and not _fell.get(key, false):
				_fell[key] = true                       # (once per drop: given again only after he is back up on the chute)
				falls += 1
				Snd.play("bump", -4.0)
				level.call("hurt", x, "fall", 1)
			elif a.is_on_floor() and a.global_position.y < float(g[2]) + 60.0:
				_fell[key] = false

	func _draw() -> void:
		if d.has("needs") and level != null and st().all_of(d.needs):     # (L5-A: the water running down the chute)
			var n := int((float(d.x1) - float(d.x0)) / 60.0)
			for i in n:
				var x := lerpf(float(d.x0), float(d.x1), float(i) / n)
				var x2 := lerpf(float(d.x0), float(d.x1), float(i + 1) / n)
				var y: float = level.floor_below(x, global_position.y - 400.0)
				var y2: float = level.floor_below(x2, global_position.y - 400.0)
				if y < 1e8 and y2 < 1e8 and absf(y2 - y) < 200.0:
					KitArt.rill(self, Vector2(x, y - 5.0) - global_position, Vector2(x2, y2 - 5.0) - global_position, _t * 2.0, 15.0)
		for g in d.get("gaps", []):                      # the broken lip and the dust line (the warning: «a gap»)
			var lip := Vector2(float(g[0]), float(g[2])) - global_position
			var far := Vector2(float(g[1]), float(g[2])) - global_position
			KitArt.put(self, "ch01_items/hazards/plank_chunk", lip + Vector2(-16, 8), 40.0, Color.WHITE, false, -0.4)
			KitArt.put(self, "ch01_items/hazards/plank_chunk", far + Vector2(16, 8), 40.0, Color.WHITE, true, 0.4)
			var n := int((far.x - lip.x) / 24.0)
			for i in n:
				var p := lip + Vector2(i * 24.0 + 12.0, -14.0 - 6.0 * sin(_t * 3.0 + i))
				KitArt.mid(self, "spark", p, 13.0, Color(1, 1, 1, 0.45 + 0.2 * sin(_t * 4.0 + i)))
