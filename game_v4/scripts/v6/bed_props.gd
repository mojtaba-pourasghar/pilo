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
		var x := 0.0
		while x < w:
			var gx := float(d.x0) + x
			var gy: float = level.floor_below(gx, global_position.y - 200.0) - global_position.y
			var x2 := minf(w, x + 40.0)
			var gy2: float = level.floor_below(float(d.x0) + x2, global_position.y - 200.0) - global_position.y
			var col := Color("8a6a46") if slick else Color("6e5238")
			draw_colored_polygon(PackedVector2Array([Vector2(x, gy - 8), Vector2(x2, gy2 - 8), Vector2(x2, gy2 + 10), Vector2(x, gy + 10)]), col)
			if slick:                                    # the shine says «it slides» (amber-cream, never white: rule 18)
				var sh := 0.3 + 0.2 * sin(_t * 3.0 + x * 0.05)
				draw_line(Vector2(x + 6, gy - 6), Vector2(x2 - 10, gy2 - 6), Color(0.96, 0.86, 0.66, sh), 3.0)
			else:                                         # soft mud bubbles
				if int(x / 40.0) % 3 == 0:
					var b := fmod(_t * 0.7 + x * 0.013, 1.0)
					draw_arc(Vector2(x + 20, gy - 6 - b * 6.0), 5.0 + b * 4.0, PI, TAU, 10, Color(0.55, 0.42, 0.3, 1.0 - b), 2.0)
			x += 40.0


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
			var n := int((float(d.x1) - float(d.x0)) / 40.0)
			for i in n:
				var x := float(d.x0) + fposmod(i * 40.0 + _t * 300.0, float(d.x1) - float(d.x0))
				var y: float = level.floor_below(x, global_position.y - 400.0)
				if y < 1e8:
					draw_circle(Vector2(x, y - 4.0) - global_position, 6.0, Color("4aa8c2"))
		for g in d.get("gaps", []):                      # the cracked lip and the dust line (the warning: «a gap»)
			var lip := Vector2(float(g[0]), float(g[2])) - global_position
			for i in 4:
				draw_line(lip + Vector2(-8 - i * 10, 2), lip + Vector2(-2 - i * 10, -10 - (i % 2) * 6), Color("3b2a1c"), 3.0)
			var far := Vector2(float(g[1]), float(g[2])) - global_position
			var n := int((far.x - lip.x) / 24.0)
			for i in n:
				var p := lip + Vector2(i * 24.0 + 12.0, -14.0 - 6.0 * sin(_t * 3.0 + i))
				draw_circle(p, 4.0, Color(0.72, 0.58, 0.4, 0.45 + 0.2 * sin(_t * 4.0 + i)))
