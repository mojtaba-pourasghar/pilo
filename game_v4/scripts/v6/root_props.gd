class_name V6Root
extends RefCounted
## TASK_47 (L4 «تونل ریشه‌ها») and the shared things L7 / L8 use too. PLACEHOLDER drawing (rule 10): CH01_L4_ASSETS_NEEDED.md.
##   Beat        OB42 the rhythm platform: data-driven (bpm, pattern) on ONE clock per level; a wedge can pin it out (Q143)
##   HelperZone  the staged acts of the OPTIONAL helpers (Kimar: 12 s dive + the paddle that breaks a current; Perin: 4 s glide)
##               with one FREE TRIAL each (V7 §sales); never needed to go on (H11)


## the level's one beat clock (seconds), so every rhythm platform, the drums and the arena keep the same time
static func clock() -> float:
	return float(Engine.get_physics_frames()) / float(Engine.physics_ticks_per_second)


## the beat number now and the part of it gone (0..1); "slow" < 1 makes it slower (the deed of B: 0.8)
static func beat_of(bpm: float, slow := 1.0, phase := 0.0) -> Vector2:
	var b := clock() * bpm / 60.0 * slow + phase
	return Vector2(floorf(b), b - floorf(b))


## L4-B (TASK_47): the order of the four roots / knots: the three W4 marks carved in L4-A show its first three, the fourth is the
## one left. One seed for the pair (drawn when A starts, kept for B), as L3's levers and gates.
static func w4_order(lvl: Node) -> Array:
	var perms: Array = []
	for a in 4:
		for b in 4:
			for c in 4:
				for e in 4:
					if a != b and a != c and a != e and b != c and b != e and c != e:
						perms.append([a, b, c, e])
	return perms[V6.pair_pick("ch01_l4_w4", perms.size(), String(lvl.get("level_id")).ends_with("_a"))]


## OB42: a root platform that comes OUT on some beats and goes IN on the others. "pattern": "10" (1 = out), "bpm", "phase"
## (in beats), "x0".."x1" at "y". It pulses and a wooden drum knocks half a beat before it changes (the telegraph). A wedge job
## ("wedge": its flag) pins it out for good (Q143, from L4). "slow_by": a deed name: with it the beat is 20 % slower (L4-B).
class Beat extends V6.Base:
	var body: StaticBody2D
	var col: CollisionShape2D
	var solid := true
	var flips := 0
	var _last := -1.0

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_beat")
		body = Props.one_way_body(self, Vector2.ZERO, Vector2(float(d.x1) - float(d.x0), 0.0), 22.0)
		body.set_meta("surface", "wood")
		col = body.get_child(0)

	func slow() -> float:
		return 0.8 if d.has("slow_by") and Deeds.has(String(d.slow_by)) else 1.0

	var _hold_t := 0.0
	var holds := 0

	func pinned() -> bool:
		return (d.has("wedge") and st().has(String(d.wedge))) or _hold_t > 0.0

	## L4-B: "needs": the roots sleep (in, never out) until the altar wakes them; "w4_slot": k - its beat follows the W4 order
	## (the seed shared with L4-A: the order the marks show); "hold": {"flag", "secs"} - Quorin's sling holds its knot out that long,
	## then the job can be done again
	## TASK_50 (OB66): "lit_only": it is there (to see and to stand on) only in firefly or lantern light
	func seen() -> bool:
		return not d.has("lit_only") or V6Memory.lit(self, global_position + Vector2((float(d.x1) - float(d.x0)) * 0.5, 0), 120.0)

	func asleep() -> bool:
		return not st().all_of(d.get("needs", []))

	func phase() -> float:
		if d.has("w4_slot"):
			return float(V6Root.w4_order(level).find(int(d.w4_slot))) * float(d.get("slot_beats", 1.0)) + float(d.get("phase", 0.0))
		return float(d.get("phase", 0.0))

	func now() -> Vector2:
		return V6Root.beat_of(float(d.get("bpm", 90.0)), slow(), phase())

	func out_at(b: float) -> bool:
		var p := String(d.get("pattern", "10"))
		return p[int(b) % p.length()] == "1"

	## true when it will change at the next beat (for the pulse and the knock)
	func changing() -> bool:
		var n := now()
		return out_at(n.x) != out_at(n.x + 1.0)

	func step(_delta: float) -> void:
		if d.has("hold"):
			var hf := String(d.hold.flag)
			if _hold_t > 0.0:
				_hold_t -= _delta
				if _hold_t <= 0.0:                               # the sling lets go: the job can be done again
					for t in get_tree().get_nodes_in_group("v6_task"):
						if String(t.d.flag) == hf:
							t.call("reset")
			elif st().has(hf):
				_hold_t = float(d.hold.get("secs", 4.0))
				holds += 1
		var n := now()
		var want := (pinned() or out_at(n.x)) and not asleep() and seen()
		if want != solid:
			solid = want
			flips += 1
			col.set_deferred("disabled", not solid)
		if n.x != _last:
			_last = n.x
			if bool(d.get("drum", false)) and near_actor(700.0, 500.0) and not pinned():
				Snd.play("wood_work", -10.0, 1.6 if out_at(n.x) else 1.1)      # the wooden drum on every beat (placeholder knock)

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		var n := now()
		var wd := KitArt.world(level)
		var c := KitArt.tone(wd)
		if not seen():
			for i in 3:                                          # (a faint hint where it waits)
				KitArt.mid(self, "spark", Vector2(w * (0.2 + 0.3 * i), 8.0 + 4.0 * sin(_t * 2.0 + i)), 14.0, Color(1, 1, 1, 0.35))
			return
		if asleep():                                            # asleep: curled into the wall, dull (no pulse)
			KitArt.mid(self, "art_pass/named/root_in", Vector2(4, 14), 74.0, Color(0.62, 0.62, 0.66))
			return
		if solid:
			KitArt.span(self, "root_log", Vector2(-24, 12), Vector2(w + 22, 12), 48.0, c)
		else:                                                   # drawn back: its shadow waits where it will come
			KitArt.span(self, "root_log", Vector2(-24, 12), Vector2(w + 22, 12), 48.0, Color(0.6, 0.85, 0.7, 0.26))
		if pinned():                                            # the wedge in its joint
			KitArt.wedge(self, wd, Vector2(w * 0.5, 34), Vector2(56, 26))
		elif changing() and n.y > 0.5:                          # the telegraph: the half beat before a change it pulses (amber, never white)
			var k := (n.y - 0.5) * 2.0
			draw_texture_rect(BowShot._soft_dot(), Rect2(-30, -30, w + 60, 84), false, Color(1.0, 0.76, 0.35, 0.6 * k))
		# the stub it grows from (rule 17): it comes out of the wall of roots at its left end
		KitArt.mid(self, "art_pass/named/root_in", Vector2(-16, 12), 62.0, c)


## The OPTIONAL helpers' own acts in a part (V7 catalog; H11: never needed to go on). Present when bought, or lent ONCE for the
## free trial (the HUD's aux button at the zone, like a treasure door). "helper":
##   kimar  "x0".."x1", "y" (the water line): his dive gives 12 s more air while swimming in the zone, and his paddle breaks the
##          zone's "current" (px/s pushing west; negative = east, Q145: against the swim to L4-A's chest) that otherwise slows him
##   perin  "x0".."x1": in the air over the zone her glider holds him up for 4 s and carries him forward (to far ledges)
##   zago   "x0".."x1" (TASK_48, L5-A): the angry beehive's hollow. Without his honey smoke the bees sting (half a heart every
##          "sting" s, after a 0.8 s buzz warning) and cover the chest; with him the smoke calms them for "calm" s (6) each time
##          the hero steps in, and the chest at "x1" - 60 gives "reward" (coins / materials / skin only, H11), once per save ("key")
class HelperZone extends V6.Base:
	var lent := false
	var _offer := false
	var _in := false
	var glide_t := 0.0
	var glides := 0
	var dives := 0
	var rescues := 0
	var _air0 := 0.0
	var rig: BlankRig
	var calm_t := 0.0               ## zago: the honey smoke's calm left
	var smokes := 0
	var stings := 0
	var _buzz := 0.0
	var hooks := 0                  ## tasho: golden hook points reached
	var _hook := -1
	var taken := false

	func _ready() -> void:
		z_index = 6
		add_to_group("v6_treasure")                             # (the HUD's aux button asks it for the free trial, like a door)
		add_to_group("v6_helper_zone")
		rig = BlankRig.make(String(Inventory.helper_def(hid()).get("rig", hid())))
		rig.scale = Vector2.ONE * 0.8
		rig.visible = false
		add_child(rig)
		if hid() == "zago":
			taken = Inventory.treasure_taken(key())

	func key() -> String:
		return String(d.get("key", "%s_%s_hive" % [String(level.get("level_id")) if level != null else "", hid()]))

	func chest_at() -> Vector2:
		return Vector2(float(d.get("chest", float(d.x1) - 60.0)), global_position.y)

	func hid() -> String:
		return String(d.helper)

	func trial_id() -> String:
		return hid()

	func present() -> bool:
		return lent or Inventory.owns_helper(hid())

	func inside(a: HeroBody) -> bool:
		return a.global_position.x > float(d.x0) and a.global_position.x < float(d.x1)

	func offers_trial() -> bool:
		return _offer

	func try_free() -> bool:
		if not _offer or not Inventory.use_helper_trial(hid()):
			return false
		_offer = false
		lent = true
		Snd.play("switch_role", -4.0)
		level.say_queued(Strings.t("helper_trial_on") % Strings.t("helper_" + hid()), 3.2, "helper_trial_on")
		return true

	func step(delta: float) -> void:
		var a: HeroBody = st().actor()
		if a == null or st().actor_id() != "hero":
			return
		var near := absf(a.global_position.x - float(d.get("mouth", d.x0))) < 320.0 and absf(a.global_position.y - float(d.get("y", a.global_position.y))) < 500.0
		_offer = not present() and not Inventory.helper_trial_used(hid()) and near
		var was := _in
		_in = inside(a)
		match hid():
			"kimar":
				var dive_k := (HeroBody.BREATH_MAX + float(d.get("dive", 12.0))) / HeroBody.BREATH_MAX
				if _in and a.swimming:
					if present():
						if a.air_k < dive_k - 0.01:              # the dive: 12 s more air (8 s -> 20 s), counted once each time in
							dives += 1
							_air0 = a.air_k
							a.air_k = dive_k
					else:
						a.drift_x = -float(d.get("current", 0.0))         # the current pushes him back (no paddle)
						if d.has("drag") and a.velocity.x < 0.0:          # Q145: swimming west into it, it takes this share of his stroke
							a.drift_x += -a.velocity.x * float(d.drag)
						a.drift_hold = 2
					# "rescue_empty" (L4-A's flooded tunnel): out of air here the rescue bubble takes him back at once (no slow
					# loss of hearts that would let a player buy the chest with hearts: only Kimar or Brinelet reach it)
					if bool(d.get("rescue_empty", false)) and a.breath <= 0.0 and not a.frozen:
						rescues += 1
						level.say_queued(Strings.t("l4a_say_breathless"), 2.6, "l4a_say_breathless")
						level.call("rescue", "flooded")
				elif was and not _in and _air0 > 0.0:
					a.air_k = _air0                               # (back to what it was: Brinelet's own perk stays)
					_air0 = 0.0
			"zago":
				calm_t = maxf(0.0, calm_t - delta)
				if _in and not was and present():
					calm_t = float(d.get("calm", 6.0))         # the honey smoke: the bees grow calm for 6 s
					smokes += 1
					Snd.play("switch_role", -6.0, 0.8)
					level.say_queued(Strings.t("l5_say_honey_smoke"), 2.6, "l5_say_honey_smoke")
				if _in and calm_t <= 0.0 and not taken:
					_buzz += delta
					if _buzz >= 0.8 and fmod(_buzz - 0.8, float(d.get("sting", 1.2))) < delta:
						if level.call("hurt", chest_at().x, "bees", 1):
							stings += 1
				else:
					_buzz = 0.0
				if _in and not present() and not was:
					level.say_queued(Strings.t("l5_say_bees_angry"), 3.0, "l5_say_bees_angry")
				if not taken and calm_t > 0.0 and absf(a.global_position.x - chest_at().x) < 70.0 and absf(a.global_position.y - chest_at().y) < 140.0:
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
					if lent:
						level.say_queued(Strings.t("treasure_trial_over") % [Strings.t("helper_zago"), UI.fa(int(Inventory.helper_def("zago").get("coins", 600)))], 4.0, "treasure_trial_over")
			"tasho":                                       # TASK_49: golden hooks: in the air beside one, his rope pulls him up to it
				if not present():
					_hook = -1
					return
				var pts: Array = d.get("points", [])
				if _hook < 0 and _in and not a.is_on_floor() and a.velocity.y < 200.0:
					for i in pts.size():
						var p := Vector2(float(pts[i][0]), float(pts[i][1]))
						if p.y < a.global_position.y - 60.0 and p.distance_to(a.global_position) < float(d.get("reach", 330.0)):
							_hook = i
							Snd.play("rope_cut", -6.0, 1.5)
							break
				if _hook >= 0:
					var to := Vector2(float(pts[_hook][0]), float(pts[_hook][1])) - a.global_position
					if to.length() < 50.0:
						hooks += 1
						_hook = -1
						a.velocity = Vector2(a.facing * 260.0, -720.0)     # let go with a last swing up
						a.state = "jump"
					else:
						a.velocity = to.normalized() * 950.0
			"perin":
				if present() and _in and not a.is_on_floor() and not a.swimming:
					# (L5-B: a negative "fall" is the crown's wind: the glider rises with it)
					if glide_t < float(d.get("glide", 4.0)) and a.velocity.y > minf(-50.0, float(d.get("fall", 90.0)) - 60.0):
						if glide_t <= 0.0:
							glides += 1
						glide_t += delta
						a.fall_cap = float(d.get("fall", 90.0))
						a.push_x = signf(float(d.get("dir", 1.0))) * float(d.get("speed", 460.0))
				elif a.is_on_floor():
					glide_t = 0.0
		# the helper itself, beside him while he is in its zone (placeholder blank rig)
		rig.visible = present() and (_in or near)
		if rig.visible:
			rig.global_position = rig.global_position.lerp(a.global_position + Vector2(-80.0 * a.facing, -30.0), 1.0 - exp(-delta * 5.0))
			rig.facing = a.facing
			rig.pose = "special" if (_in and (a.swimming or glide_t > 0.0 or calm_t > 0.0)) else "idle"
			rig.tick(delta, a.velocity.x)

	func labels() -> Array:
		if level == null or not _offer:
			return []
		var a: HeroBody = st().actor()
		return [[a.global_position - global_position + Vector2(0, -260), Strings.t("treasure_trial") % Strings.t("helper_" + hid()), 22, Color("9fe6c8")]]

	func _draw() -> void:
		var wd := KitArt.world(level) if level != null else "old"
		if hid() == "tasho":                                     # the golden hooks on their pegs, and his rope while it pulls
			for i in (d.get("points", []) as Array).size():
				var q := Vector2(float(d.points[i][0]), float(d.points[i][1])) - global_position
				if i == _hook:
					KitArt.rope(self, wd, q + Vector2(0, 16), st().actor().global_position + Vector2(0, -70) - global_position, 8.0)
				KitArt.span(self, "v3/long_branches_v4/01", q + Vector2(-46, -62), q + Vector2(46, -62), 22.0, KitArt.tone(wd))
				KitArt.mid(self, "hook", q + Vector2(0, -14), 92.0, Color(1.1, 0.95, 0.6))
			return
		if hid() == "zago":
			var hx := chest_at().x - global_position.x           # the hive hangs from the branch over the chest (rule 17)
			KitArt.span(self, "branch", Vector2(hx - 110, -258), Vector2(hx + 110, -258), 58.0)
			KitArt.rope(self, wd, Vector2(hx, -250), Vector2(hx, -184), 8.0)
			KitArt.mid(self, "props/setpieces/p25", Vector2(hx, -146), 104.0, Color(1.35, 1.05, 0.6))
			if not taken:
				KitArt.put(self, "chest", Vector2(hx, 4), 62.0)
			var n := 7 if calm_t <= 0.0 and not taken else 3
			for i in n:                                          # the bees: fast and in a swarm when angry, slow and few when calm
				var sp := 4.0 if calm_t <= 0.0 else 1.2
				var p := Vector2(hx + sin(_t * sp + i * 1.7) * (90.0 + i * 12.0), -140.0 + cos(_t * sp * 1.3 + i) * 60.0)
				KitArt.mid(self, "bee_a" if int(_t * 14.0 + i) % 2 == 0 else "bee_b", p, 26.0, Color.WHITE, 0.0, cos(_t * sp + i * 1.7) > 0.0)
			if calm_t > 0.0:                                     # the honey smoke: warm amber puffs (never white, rule 18)
				for i in 6:
					var q := Vector2(hx - 40 + i * 18.0, -60.0 - fmod(_t * 40.0 + i * 30.0, 160.0))
					KitArt.mid(self, "ui/v4/cloud_b", q, 44.0, Color(1.0, 0.76, 0.4, 0.4))
			return
		if hid() == "kimar" and (absf(float(d.get("current", 0.0))) > 0.0 or d.has("drag")) and not present():
			var w := float(d.x1) - float(d.x0)               # the current: streaks drifting through the tunnel (west; a negative one east)
			for i in int(w / 120.0):
				var east := float(d.get("current", 0.0)) < 0.0
				var x := fposmod(w - i * 120.0 - _t * (float(d.get("current", 0.0)) if absf(float(d.get("current", 0.0))) > 0.0 else -90.0), w)
				KitArt.mid(self, "wind", Vector2(x, 50 + (i % 3) * 50), 34.0, Color(0.6, 0.9, 1.0, 0.45), 0.0, not east)


## ------------------------------------------------------------------------------------------------ L4-A «تونل ریشه‌ها»
## the four carved trunks of the central hall (low, mid, high, dry) and the three rhythms (one carved at the end of each tunnel,
## seeded: set الف / ب / ج, struck in the tunnels' order west, deep, up). "solutions" (TASK_47 / V6_01 §1.8): the easy way, Fenwyl
## reads the carvings and the next trunk glows; the harder way, without her, the grandfather listens ("echo") and the next trunk
## answers with its own note for a moment. A wrong blow wakes a root beetle and that rhythm starts again. With "tool" the blows
## count only with the bought rhythm hammer (the required purchase of L4-A).
const NOTE_PITCH := [0.7, 1.0, 1.35, 1.85]


class Drums extends V6.Base:
	var stage := 0                  ## rhythms done (0..3)
	var pos := 0                    ## blows of the rhythm now
	var wrongs := 0
	var good := 0
	var lit := -1                   ## the trunk that glows now (Fenwyl) or echoes (listen), -1 none
	var _flash := [0.0, 0.0, 0.0, 0.0]
	var _echo_t := 0.0
	var _echo_cd := 0.0
	var _said := {}

	func _ready() -> void:
		z_index = 2
		add_to_group("v6_drums")
		_hook.call_deferred()
		V6Root.w4_order.call_deferred(level)        # (L4-B: the order W4's marks will show is drawn once, as part A starts)

	func _hook() -> void:
		var h: HeroBody = level.get("hero")
		if h != null and not h.struck.is_connected(_on_struck):
			h.struck.connect(_on_struck)

	func trunk_x(i: int) -> float:
		return float(d.trunks[i])

	var _picks := {}

	## the seeded set of rhythm i (chosen once per load: a fresh draw each time part A begins, shared with part B)
	func pick(i: int) -> int:
		if not _picks.has(i):
			_picks[i] = V6.pair_pick("ch01_l4_rhythm_%d" % i, (d.sets[i] as Array).size(), String(level.get("level_id")).ends_with("_a"))
		return int(_picks[i])

	func rhythm(i: int) -> Array:
		return d.sets[i][pick(i)]

	func letter(i: int) -> int:
		return pick(i)

	func seen(i: int) -> bool:
		return st().has(String(d.seen[i]))

	func done() -> bool:
		return stage >= 3

	func expected() -> int:
		return -1 if done() else int(rhythm(stage)[pos])

	func armed() -> bool:
		return not d.has("tool") or Inventory.tool_level(String(d.tool)) > 0

	func by_fenwyl() -> bool:
		return st().has(String(d.get("read", "drums_read")))

	func by_echo() -> bool:
		return st().has(String(d.get("echo", "drums_echo")))

	func trunk_at(at: Vector2) -> int:
		var best := -1
		for i in 4:
			if absf(at.x - trunk_x(i)) < 70.0 and absf(at.y - global_position.y) < 260.0:
				if best < 0 or absf(at.x - trunk_x(i)) < absf(at.x - trunk_x(best)):
					best = i
		return best

	func _on_struck(at: Vector2) -> void:
		if done() or st().actor_id() != "hero":
			return
		var a: HeroBody = st().actor()
		for b in get_tree().get_nodes_in_group("v6_beetle"):    # (a blow at a root beetle beside him is for the beetle, not a note)
			if a != null and absf(b.global_position.x - a.global_position.x) < 170.0 and absf(b.global_position.y - a.global_position.y) < 160.0 \
					and (not bool(b.freed) or float(b.get("_t2")) < 0.3):
				return
		var j := -1
		if a != null:                                         # (standing at a trunk he strikes that one; else the one the blow reaches)
			for i in 4:
				if absf(a.global_position.x - trunk_x(i)) < 55.0 and absf(a.global_position.y - global_position.y) < 120.0:
					j = i
		if j < 0 and a != null and absf(a.global_position.y - global_position.y) < 200.0:
			j = trunk_at(at)
		if j < 0:
			return
		_flash[j] = 0.5
		Snd.play("wood_work", -3.0, NOTE_PITCH[j])
		if not armed():
			_say_once("l4a_say_need_hammer")
			return
		if not seen(stage):
			_say_once("l4a_say_unseen_%d" % stage)
			return
		if j == expected():
			pos += 1
			good += 1
			_echo_cd = 0.25
			if pos >= (rhythm(stage) as Array).size():
				pos = 0
				stage += 1
				Snd.play("piece_found", -6.0, 0.8 + 0.15 * stage)
				st().set_flag("rhythm_%d" % stage)
				if done():
					st().set_flag(String(d.set))
					level.say_queued(Strings.t("l4a_say_door"), 3.0, "l4a_say_door")
				else:
					level.say_queued(Strings.t("l4a_say_rhythm_ok"), 2.2, "l4a_say_rhythm_ok")
		else:
			wrongs += 1
			pos = 0
			Snd.play("lever_wrong", -4.0)
			level.say_queued(Strings.t("l4a_say_wrong"), 2.4, "l4a_say_wrong")
			_wake_beetle()

	func _say_once(key: String) -> void:
		if not _said.has(key) or Time.get_ticks_msec() - int(_said[key]) > 6000:
			_said[key] = Time.get_ticks_msec()
			level.say_queued(Strings.t(key), 2.6, key)

	func _wake_beetle() -> void:
		for b in get_tree().get_nodes_in_group("v6_beetle"):
			if bool(b.get("from_drums")) and not bool(b.get("freed")):
				return                                         # (one awake at a time)
		var w: Array = d.get("beetle", [global_position.x - 200.0, global_position.y])
		var a: HeroBody = st().actor()
		if a != null and absf(a.global_position.x - float(w[0])) < 260.0:      # (it comes out of the root wall away from him)
			w = [float(w[0]) + 700.0, float(w[1])]
		var b = V6.make({"type": "v6_beetle", "x": float(w[0]), "y": float(w[1]), "x0": float(w[0]) - 400.0, "x1": float(w[0]) + 600.0}, level)
		b.set("from_drums", true)
		level.add_child(b)

	## which trunk the hint shows now (-1 = none): Fenwyl's glow, or the echo for a short moment
	func hint_now() -> int:
		if done() or not seen(stage) or not armed():
			return -1
		if by_fenwyl():
			return expected()
		if by_echo() and _echo_t > 0.0:
			return expected()
		return -1

	func step(delta: float) -> void:
		for i in 4:
			_flash[i] = maxf(0.0, float(_flash[i]) - delta)
		_echo_cd -= delta
		_echo_t = maxf(0.0, _echo_t - delta)
		if by_echo() and not by_fenwyl() and _echo_cd <= 0.0 and not done() and seen(stage) and near_actor(900.0, 400.0):
			_echo_t = 0.7                                   # the trunk answers: its note, softly, then quiet again
			_echo_cd = 2.4
			Snd.play("wood_work", -14.0, NOTE_PITCH[expected()])
		lit = hint_now()

	func labels() -> Array:
		var out := []
		if not done() and near_actor(700.0, 400.0) and not armed():
			out.append([Vector2(trunk_x(1) - global_position.x + 80.0, -420.0), Strings.t("l4a_tag_hammer"), 22, Color("ffd27a")])
		return out

	func _draw() -> void:
		var wd := KitArt.world(level)
		var hs := [300.0, 360.0, 420.0, 260.0]
		for i in 4:
			var x := trunk_x(i) - global_position.x
			var h: float = hs[i]
			var col := KitArt.tone(wd).lerp(Color(1.5, 1.3, 1.0), clampf(float(_flash[i]) * 0.6, 0.0, 1.0))
			if lit == i:
				var warm := Color(1.0, 0.8, 0.42) if by_fenwyl() else Color(0.55, 0.95, 0.5)
				var k := 0.55 + 0.35 * sin(_t * 8.0)
				draw_texture_rect(BowShot._soft_dot(), Rect2(x - 130, -h - 90, 260, h + 150), false, Color(warm.r, warm.g, warm.b, 0.85 * k))
			KitArt.fill(self, "trunk" if i != 3 else "trunk_grey", Rect2(x - 56, -h, 112, h + 6), col)
			KitArt.box(self, wd, "trunk_base", Rect2(x - 82, -88, 164, 100), col)
			KitArt.fill(self, "slab", Rect2(x - 62, -h - 14, 124, 30), Color(1.0, 0.85, 0.62) * col)
			for r in i + 1:                                 # the carved rings: as many as its note is high (dry: a split trunk)
				KitArt.mid(self, "swirl", Vector2(x, -120.0 - r * 48.0), 44.0, Color(1.0, 0.72, 0.36, 0.95 if lit == i else 0.7))
			if lit == i:
				KitArt.mid(self, "spark", Vector2(x, -h - 48), 44.0 + 6.0 * sin(_t * 8.0), Color.WHITE if by_fenwyl() else Color(0.6, 1.0, 0.6))
		# progress: three rows of little lamps on a board over the hall (one row per rhythm), gold when struck
		var most := 0
		for r in 3:
			most = maxi(most, (rhythm(r) as Array).size())
		var o := Vector2(trunk_x(0) - global_position.x, -560.0)
		var bw := (most - 1) * 26.0 + 84.0
		KitArt.fill(self, "board", Rect2(o + Vector2(-42, -34), Vector2(bw, 128)), KitArt.tone(wd))
		for r in 3:
			var notes: Array = rhythm(r)
			for n in notes.size():
				var c := o + Vector2(n * 26.0, r * 30.0)
				var on := r < stage or (r == stage and n < pos)
				if on:
					KitArt.mid(self, "spark", c, 28.0)
				else:
					KitArt.mid(self, "swirl", c, 20.0, Color(0.7, 0.85, 0.7, 0.9) if seen(r) else Color(0.35, 0.36, 0.4, 0.6))


## a rhythm carved in the root wall at the end of a tunnel: walking up to it the grandfather reads it ("flag" set); the notes show
## as rings of four heights (low, mid, high, dry) - the same marks as on the hall's trunks
class Carving extends V6.Base:
	var read := false

	func _ready() -> void:
		z_index = 2
		read = st().has(String(d.flag))

	func drums() -> Node:
		return get_tree().get_first_node_in_group("v6_drums")

	func step(_delta: float) -> void:
		if not read and near_actor(float(d.get("r", 130.0)), 260.0):
			read = true
			st().set_flag(String(d.flag))
			Snd.play("piece_found", -8.0, 1.4)
			level.say_queued(Strings.t(String(d.say)), 3.0, String(d.say))

	func _draw() -> void:
		var wd := KitArt.world(level)
		KitArt.fill(self, "trunk", Rect2(-104, -346, 208, 352), KitArt.tone(wd))            # a flat face cut into the great root
		KitArt.box(self, wd, "trunk_base", Rect2(-140, -110, 280, 124), KitArt.tone(wd))
		KitArt.fill(self, "board", Rect2(-88, -322, 176, 250), Color(0.72, 0.66, 0.6) * KitArt.tone(wd))
		var dr := drums()
		if dr == null:
			return
		var notes: Array = dr.rhythm(int(d.set_i))
		for n in notes.size():
			var x := -62.0 + n * (124.0 / maxf(1.0, notes.size() - 1.0))
			var h := 24.0 + int(notes[n]) * 46.0
			KitArt.span(self, "v3/env_moving_v3/02", Vector2(x, -96), Vector2(x, -96 - h), 9.0, Color(1.1, 0.95, 0.7) if read else Color(0.75, 0.42, 0.35))
			KitArt.mid(self, "gold_drop" if read else "gear", Vector2(x, -96 - h), 34.0 if read else 22.0, Color.WHITE if read else Color(0.8, 0.5, 0.42))


## OB45 the sleeping stump guard: its eye light looks one way for "turn" s, then (telegraph: the light sweeps 0.8 s) the other.
## Seen inside its light (not behind a bush, not under the spread cloak) = back to the foot of the vine chimney ("back"). Right
## under it ("blind" px) its eye cannot look: the way past is to slip under it in the telegraph and out on the side it turned from.
class Stump extends V6.Base:
	var face := -1.0
	var catches := 0
	var rig: PartRig
	var _cool := 0.0

	func _ready() -> void:
		z_index = 3
		add_to_group("v6_stump")
		rig = PartRig.new()
		add_child(rig)
		rig.build(String(d.get("rig", "en07_stumpguard")))
		rig.scale = Vector2(0.55, 0.55)
		drop_to_floor.call_deferred()

	func turn() -> float:
		return float(d.get("turn", 3.0))

	func phase() -> float:
		return fmod(V6Root.clock() + float(d.get("phase", 0.0)), turn() * 2.0)

	func facing() -> float:
		return -1.0 if phase() < turn() else 1.0

	## the telegraph: the last 0.8 s before it turns
	func turning() -> bool:
		return fmod(phase(), turn()) > turn() - 0.8

	func sees(a: HeroBody) -> bool:
		var dx := a.global_position.x - global_position.x
		return signf(dx) == facing() and absf(dx) > float(d.get("blind", 70.0)) and absf(dx) < float(d.get("range", 560.0)) and absf(a.global_position.y - global_position.y) < 240.0 and not a.unseen

	func step(delta: float) -> void:
		_cool = maxf(0.0, _cool - delta)
		face = facing()
		rig.scale.x = 0.55 * face
		var a: HeroBody = st().actor()
		if a == null or _cool > 0.0 or a.frozen:
			return
		if sees(a):
			catches += 1
			_cool = 1.5
			Snd.play("guard_alert", -4.0)
			var back: Array = d.back
			a.global_position = Vector2(float(back[0]), float(back[1]) - 4.0)
			a.velocity = Vector2.ZERO
			level.say_queued(Strings.t("l4a_say_seen"), 2.6, "l4a_say_seen")

	func _draw() -> void:
		var r := float(d.get("range", 560.0))
		var k := 0.34 if not turning() else 0.34 + 0.3 * absf(sin(_t * 12.0))
		var f := facing()
		# its look: a painted ray of light from the eye, wide at its far end
		var ray := KitArt.pic("v3/atmosphere_v3/01")
		var from := Vector2(f * 14.0, -128.0)
		for i in 2:
			draw_set_transform_matrix(_ray(f, r * (1.0 - 0.12 * i), 0.16 - 0.2 * i, from, ray))
			draw_texture(ray, Vector2.ZERO, Color(1.0, 0.86, 0.5, k))
		draw_set_transform(Vector2.ZERO)
		KitArt.glow(self, from, 34.0, Color(1.0, 0.8, 0.4, 0.8))


	## the painted ray goes from its top left corner to its bottom right one: laid along the eye's line, `r` px long
	func _ray(f: float, r: float, turn: float, from: Vector2, ray: Texture2D) -> Transform2D:
		var size := ray.get_size()
		var k := r / size.length()
		var m := Transform2D(turn - size.angle(), Vector2(k, k * 1.15), 0.0, Vector2.ZERO)
		return Transform2D(Vector2(f, 0), Vector2(0, 1), from) * m


## OB43 seed pods on an overhanging branch: each shakes 0.8 s (telegraph) every 4 s, then drops; under it = half a heart. Where a
## thick branch is below ("shelters": [x0, x1]) no pod falls through: the safe places to wait.
class Pods extends V6.Base:
	var hits := 0
	var drops := 0
	var _fall := {}

	func _ready() -> void:
		z_index = 4

	func cycle(i: int) -> float:
		return fmod(V6Root.clock() + i * 1.3, float(d.get("every", 4.0)))

	func shaking(i: int) -> bool:
		var c := cycle(i)
		return c > float(d.get("every", 4.0)) - float(d.get("shake", 0.8))

	func sheltered(x: float) -> bool:
		for s in d.get("shelters", []):
			if x > float(s[0]) and x < float(s[1]):
				return true
		return false

	func step(_delta: float) -> void:
		var a: HeroBody = st().actor()
		var pods: Array = d.pods
		for i in pods.size():
			var c := cycle(i)
			if c < 0.05 and not _fall.has(i):
				_fall[i] = true
				drops += 1
				Snd.play("leaves", -10.0, 0.8)
			elif c > 0.5:
				_fall.erase(i)
			if c >= 0.05 and c < 0.12 and a != null and absf(a.global_position.x - float(pods[i])) < 60.0 \
					and absf(a.global_position.y - float(d.y)) < 220.0 and not sheltered(a.global_position.x) and not a.frozen:
				if level.call("hurt", float(pods[i]), "pod", 1):
					hits += 1

	func _draw() -> void:
		var top := float(d.top) - global_position.y
		var pods: Array = d.pods
		var wd := KitArt.world(level)
		KitArt.span(self, "v3/long_branches_v4/00", Vector2(float(pods[0]) - global_position.x - 90, top), Vector2(float(pods[pods.size() - 1]) - global_position.x + 90, top), 48.0, KitArt.tone(wd))
		for s in d.get("shelters", []):                          # the thick branch under which nothing falls
			KitArt.span(self, "root_log", Vector2(float(s[0]) - global_position.x - 14.0, top + 44), Vector2(float(s[1]) - global_position.x + 14.0, top + 44), 62.0, KitArt.tone(wd))
		for i in pods.size():
			var x := float(pods[i]) - global_position.x
			var c := cycle(i)
			var y := top + 30.0
			if c < 0.4:
				y = lerpf(top + 30.0, 0.0 - 20.0, minf(1.0, c / 0.35))
			var wob := sin(_t * 40.0) * 5.0 if shaking(i) else 0.0
			KitArt.mid(self, "props/setpieces/p25", Vector2(x + wob, y + 6.0), 62.0, KitArt.tone(wd), wob * 0.03)


## OB44 the deep dark: x0..x1, y0..y1. The light worms glow "on" s every "every" s; otherwise only their trail of small lights
## (and a small ring round the grandfather) shows the way. A root beetle (v6_beetle) is bold in the dark and flees the light.
class Dark extends V6.Base:
	func _ready() -> void:
		z_index = 60
		add_to_group("v6_dark")

	func lit() -> bool:
		if d.has("lit_by") and st().has(String(d.lit_by)):    # TASK_47 (L4-B): Pilo's spark lit the hanging lamps: light for good
			return true
		return fmod(V6Root.clock(), float(d.get("every", 6.0))) < float(d.get("on", 2.0))

	func covers(p: Vector2) -> bool:
		return p.x > float(d.x0) and p.x < float(d.x1) and p.y > float(d.y0) and p.y < float(d.y1)

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		var h := float(d.y1) - float(d.y0)
		var o := Vector2(float(d.x0), float(d.y0)) - global_position
		var k := 0.25 if lit() else 0.82
		var col := Color(0.055, 0.075, 0.09, k)
		var f := minf(maxf(float(d.get("feather", 0.0)), 150.0), minf(w, h) * 0.45)      # (the darkness fades out at its edges; never a straight cut)
		var clear := Color(col.r, col.g, col.b, 0.0)
		draw_rect(Rect2(o + Vector2(f, f), Vector2(w - 2 * f, h - 2 * f)), col)
		var a0 := o
		var b0 := o + Vector2(w, 0)
		var c0 := o + Vector2(w, h)
		var e0 := o + Vector2(0, h)
		var ia := a0 + Vector2(f, f)
		var ib := b0 + Vector2(-f, f)
		var ic := c0 + Vector2(-f, -f)
		var ie := e0 + Vector2(f, -f)
		for q in [[a0, b0, ib, ia], [b0, c0, ic, ib], [c0, e0, ie, ic], [e0, a0, ia, ie]]:
			draw_polygon(PackedVector2Array(q), PackedColorArray([clear, clear, col, col]))
		for p in d.get("trail", []):                              # the light worms: little glowing creatures on their trail
			var c := Vector2(float(p[0]), float(p[1])) - global_position
			KitArt.glow(self, c, 70.0 if lit() else 26.0, Color(0.6, 0.95, 0.5, 0.5 if lit() else 0.6))
			KitArt.mid(self, "bee_a" if int(_t * 6.0 + c.x) % 2 == 0 else "bee_b", c + Vector2(0, 3.0 * sin(_t * 3.0 + c.x)), 24.0, Color(0.75, 1.1, 0.6))
		var a: HeroBody = st().actor()
		if a != null and covers(a.global_position) and not lit():
			KitArt.glow(self, a.global_position - global_position + Vector2(0, -90), 150.0, Color(0.7, 0.95, 0.6, 0.22))


## the root beetle (new, L4): it flees the light and comes at him in the dark; a rustle (0.6 s) before it nips (half a heart);
## a blow of the hammer frees it (it scurries off). PLACEHOLDER blank rig "root_beetle" (rule 27).
class Beetle extends V6.Base:
	var freed := false
	var from_drums := false
	var nips := 0
	var rig: BlankRig
	var state := "idle"
	var _t2 := 0.0
	var _cool := 0.0

	func _ready() -> void:
		z_index = 5
		add_to_group("v6_beetle")
		if bool(d.get("arrows", false)):                       # TASK_47 (L4-B): Arsam frees it with an arrow (his bow does not swing)
			add_to_group("strikeable")
		rig = BlankRig.make("root_beetle")
		add_child(rig)
		drop_to_floor.call_deferred()
		_hook.call_deferred()

	func _hook() -> void:
		var h: HeroBody = level.get("hero")
		if h != null and not h.struck.is_connected(_on_struck):
			h.struck.connect(_on_struck)

	func in_dark() -> bool:
		if d.get("bold", false):                              # TASK_51 (L8-B): the smoky slope: it comes at him as in the dark
			return true
		for dk in get_tree().get_nodes_in_group("v6_dark"):
			if dk.covers(global_position):
				return not dk.lit()
		return from_drums                                     # (one woken in the hall comes at him anyway)

	func _on_struck(at: Vector2) -> void:
		if freed or st().actor_id() != "hero":
			return
		var a: HeroBody = st().actor()
		if absf(at.x - global_position.x) < 120.0 or (a != null and absf(a.global_position.x - global_position.x) < 140.0 and absf(a.global_position.y - global_position.y) < 140.0):
			freed = true
			state = "freed"
			Snd.play("hit", -4.0, 1.3)
			level.say_queued(Strings.t("l4a_say_beetle_free"), 2.2, "l4a_say_beetle_free")

	func hit_center() -> Vector2:
		return global_position + Vector2(0, -30)

	func hit(by: Variant) -> void:
		if freed or by is Companion:
			return
		freed = true
		state = "freed"
		remove_from_group("strikeable")
		Snd.play("hit", -4.0, 1.3)
		level.say_queued(Strings.t("l4a_say_beetle_free"), 2.2, "l4a_say_beetle_free")

	func step(delta: float) -> void:
		var a: HeroBody = st().actor()
		_cool = maxf(0.0, _cool - delta)
		var dir := 1.0
		if freed:
			position.x += delta * 260.0 * (1.0 if a == null or global_position.x > a.global_position.x else -1.0)
			_t2 += delta
			modulate.a = maxf(0.0, 1.0 - _t2 / 1.5)
			if _t2 > 1.5:
				queue_free()
			rig.anim("run", _t, delta)
			return
		if a == null:
			return
		var dx := a.global_position.x - global_position.x
		dir = signf(dx) if absf(dx) > 1.0 else 1.0
		match state:
			"idle":
				var speed := 150.0 if in_dark() else -120.0             # dark: it comes; light: it runs off
				position.x = clampf(position.x + dir * speed * delta, float(d.get("x0", position.x - 300.0)), float(d.get("x1", position.x + 300.0)))
				if in_dark() and absf(dx) < 110.0 and absf(a.global_position.y - global_position.y) < 120.0 and _cool <= 0.0:
					state = "rustle"
					_t2 = 0.6
					Snd.play("leaves", -4.0, 1.6)
			"rustle":
				_t2 -= delta
				if _t2 <= 0.0:
					state = "idle"
					_cool = 2.0
					if absf(dx) < 130.0 and absf(a.global_position.y - global_position.y) < 130.0 and not a.frozen:
						if level.call("hurt", global_position.x, "beetle", 1):
							nips += 1
		rig.facing = dir
		rig.pose = "special" if state == "rustle" else "idle"
		rig.tick(delta, 150.0 if state == "idle" else 0.0)

	func _draw() -> void:
		if state == "rustle":
			KitArt.mid(self, "enemy_fx/smoke_hit", Vector2(0, -40), 90.0 + 10.0 * sin(_t * 30.0), Color(0.8, 1.0, 0.6, 0.8))


## Q145 (L4-A's flooded tunnel): a lattice of roots over a hollow of the bed (the air pocket in it). Closed, it is solid; it draws
## its roots aside only for a helper the data names ("opens": ["kimar", "brinelet"]): Kimar lent or owned (his zone present),
## or Brinelet in the aux slot. "x0".."x1" at "y" (its top), "h" thick. Never needed to go on (H11): only the chest is beyond.
class Grate extends V6.Base:
	var body: StaticBody2D
	var open := false
	var _k := 0.0

	func _ready() -> void:
		z_index = 9
		add_to_group("v6_grate")
		body = StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var sh := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		var w := float(d.x1) - float(d.x0)
		r.size = Vector2(w, float(d.get("h", 26.0)))
		sh.shape = r
		sh.position = Vector2(w * 0.5, float(d.get("h", 26.0)) * 0.5)
		body.add_child(sh)
		body.set_meta("surface", "wood")
		add_child(body)
		position = Vector2(float(d.x0), float(d.y))

	func helper_here() -> bool:
		var opens: Array = d.get("opens", ["kimar", "brinelet"])
		for z in get_tree().get_nodes_in_group("v6_helper_zone"):
			if opens.has(String(z.call("hid"))) and bool(z.call("present")):
				return true
		var mate: AuxMate = AuxMate.of(level)
		return mate != null and opens.has(String(mate.id))

	func step(delta: float) -> void:
		if not open and helper_here():
			open = true
			body.queue_free()
			body = null
			Snd.play("lever_pull", -6.0, 0.8)
		_k = move_toward(_k, 1.0 if open else 0.0, delta * 1.5)

	func _draw() -> void:
		var w := float(d.x1) - float(d.x0)
		var h := float(d.get("h", 26.0))
		var c := KitArt.tone(KitArt.world(level))
		var half := w * 0.5 * (1.0 - 0.82 * _k)                   # two halves of a lattice of roots; open, they draw back to the sides
		var t := KitArt.pic("lattice")
		var hh := h + 34.0
		var sx := t.get_width() * 0.5
		draw_texture_rect_region(t, Rect2(-10, h * 0.5 - hh * 0.5, half + 10.0, hh), Rect2(0, 0, sx, t.get_height()), c)
		draw_texture_rect_region(t, Rect2(w - half, h * 0.5 - hh * 0.5, half + 10.0, hh), Rect2(sx, 0, sx, t.get_height()), c)
