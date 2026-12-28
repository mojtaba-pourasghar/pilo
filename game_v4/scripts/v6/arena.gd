class_name Arena
extends CanvasLayer
## TASK_44 row 2 (V6_02): the 3/4 arena of a guardian, one controller for every boss, all of it from data/arenas/<id>.json
## (boss rigs, hero/companion/helper, phases, attacks with telegraph, the role chain, the secret). The floor is 7 x 4 squares
## (u, v); the party: the hero (the player), the companion and the helper (AI allies; their portraits/button use their powers).
## Rules: telegraph >= 0.7 s; without the chain at most 30 % of the bar falls; the chain opens a 4 s window and takes 20 %;
## 3 hearts each; an ally at 0 kneels (the hero revives it); the hero at 0 = the arena is lost. Nobody is killed: the murk
## leaves. ⇄ does not exist here (Q116). PLACEHOLDER floor, effects and helper; the guardian and the heroes use their rigs.

signal ended(win: bool)

const W := 7.0
const H := 4.0
const FREE_CAP := 30.0           ## share of the bar (of 100) that plain hits can take
const CHAIN_DAMAGE := 20.0
const CHAIN_WINDOW := 4.0
const ALLY_UP := 9.0

var d := {}
var level: Node
var members: Array = []          ## {id, rig, pos (u,v), hp, face, invuln, downed, revive, kind, cool}
var boss := {}                   ## rig, pos, face, state, t, attack, open, stun, distract, hp
var free_damage := 0.0
var phase := 1
var chain_i := 0                 ## next step of the role chain
var chain_t := 0.0
var window_t := 0.0
var window_damage := 0.0
var chains_done := 0
var dodge_cool := 0.0
var attack_cool := 0.0
var special := 0.0               ## the hero's special, 0..1
var shots: Array = []
var move := Vector2.ZERO         ## the joystick
var over := false
var won := false
var manual := false              ## tests step it themselves
var stats := {"hero_hits": 0, "ally_hits": 0, "dodged": 0, "attacks": 0, "tele_min": 99.0, "secret": 0, "reflected": 0}
var _rng := RandomNumberGenerator.new()
var _view := Vector2(1280, 720)
var _k := 1.0
var _draw_node: Floor
var _world: Node2D
var _end_t := 0.0
var _stick_finger := -1
var _stick_at := Vector2.ZERO
var _said := ""
var _say_t := 0.0
var _log_cool := 0.0
var shield := false               ## the Antlet's half-heart shield, not yet used in this fight
var heals: Array = []            ## {pos, t}: one heart on the floor per phase (rule 23), taken only when the hero is hurt
var combo_hits := 0              ## blows in quick succession; the third is stronger
var _combo_t := 0.0
var slam_i := 0                  ## which circle of the slam warns now (they come one after another)
var _shake := 0.0
var _show_t := 0.0               ## a phase ends: a short show (the guardian roars, the floor shakes), nothing hurts
var _fade := 1.0                 ## 1 = the screen is covered: the fight comes in and goes out through it (rule 16)
var _veil: ColorRect
var fall_t := 0.0                ## B: the rope is loosed from the pipe behind it: the log comes down (V6_04)
var chosen := ""                 ## TASK_48 (H8): the helper picked at the arena gate ("" = the data's helper / ARENA_HELPER)
var fountains := 0               ## TASK_48 (L5-A): times the guardian was led into the fountain (tests)
var springs: Array = []          ## TASK_49 (L6-A): the two planting places: {pos, t (growth left, -1 = bare)}
var swap_t := 0.0                ## TASK_49 (L6-B): between the phases the other companion may be called (the ✦ button)
var swaps := 0
var flings := 0                  ## TASK_49: times its jump was thrown off a spring mushroom (tests)
var spore := {}                  ## TASK_47 (L4-B Stiltmurk): the spore cloud on the floor {pos, r, t}: slows, no harm; Pilo's spark clears it
var blind := 0.0                 ## TASK_46 (L3-A Brinelet): the lantern's glare: the edges go dark (amber/teal, never white: H6)
var dark_t := 0.0                ## TASK_46 (L3-B Murk, phase 2): it swallows the light: 3 s only the lantern shows, then dazed 2 s
var glow_t := 0.0                ## seconds since the last glare (phase 2: one every "glow_every" s)
## TASK_51 part B (L8-B): a guardian lost part way starts again at the phase it was in ({arena id: phase}); a win clears it
static var saved := {}
var arena_id := ""
var pillars: Array = []          ## the horn pillars {pos, broken, regrow}: broken on it in phase 2, a light ever after
var strong_arrows := 0           ## the arrows a broken pillar leaves (strong ones)
var mist := {}                   ## Murk mist on the floor {spots, r, t}: low sight, no harm
var notes: Array = []            ## phase 3, the lullaby: the three places on the floor
var lit: Array = [0.0, 0.0, 0.0] ## how long each note still sounds after the hero's own blow
var song_step := 0               ## right beats of the running lullaby (3 = one lullaby)
var lullabies := 0
var box_note := -1               ## Dravo's music box holds this note by itself
var beat_t := 0.0
var _beat_used := -1
## Q166: variety instead of repetition (all from the data; an arena without these keys is as before)
var fawns: Array = []            ## smoke-stricken fawns {pos, cool}: calmed by Pilo or by a horn light, never hurt
var knots: Array = []            ## the root shield's knots: while one stands nothing reaches the guardian
var need_swap := false           ## the forced change of helper in the middle of phase 2 (H9)
var chasm := -1.0                ## the lullaby's last part: the floor opens at this u (-1 = whole)
var bridged := false             ## Pilo lies across it
const BRIDGE_GROW := 1.5         ## grown this much to reach over it (GIANT for the arena, the cub still seen whole)
var _rot := {}                   ## the next attack of each rotating phase
var _variant := 0                ## the next order of the chain
var _forced := false
var _rest := 0                   ## Q166: after a chain its shield stays up until it has shown this many attacks ("rest")
var giant_t := -1.0              ## the win: Pilo grows and makes the bridge of his body


static func load_data(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/arenas/%s.json" % id))


static func make(id: String, lvl: Node) -> Arena:
	var data := load_data(id)
	var a: Arena = Ritual.new() if String(data.get("mode", "")) == "ritual" else Arena.new()   # TASK_51 (L8-A)
	a.arena_id = id
	a.d = data
	a.level = lvl
	return a


func _ready() -> void:
	layer = 28
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("arena")
	get_tree().paused = true
	_rng.seed = int(Dev.env("KEY_SEED")) if Dev.env("KEY_SEED") != "" else randi()
	_view = get_viewport().get_visible_rect().size
	_k = _view.y / 720.0
	_draw_node = Floor.new()
	_draw_node.a = self
	add_child(_draw_node)
	_world = Node2D.new()
	_world.y_sort_enabled = true
	add_child(_world)
	var front := Front.new()
	front.a = self
	add_child(front)
	if d.has("companions"):                                  # TASK_49 (L6-B): the companion with him at the door fights
		var who := OS.get_environment("ARENA_COMPANION")
		if who == "" and level != null and level.get("companion") != null:
			who = String(level.companion.kind_id)
		if who in d.companions:
			d.companion = who
	_pick_chain()
	if d.has("helpers") and not (d.helpers as Array).has(d.helper):      # Q171: an optional helper picked for L8-B takes his turn too
		d.helpers = [d.helper] + (d.helpers as Array)
	var mate := AuxMate.of(level)                            # (the owner: the Antlet's shield works in an arena too;
	shield = mate != null and not mate.trial and String((mate.def.get("perk", {}) as Dictionary).get("id", "")) == "shield_half_heart" and AuxMate.perk_allowed(level)   # the arena has its own hearts, so its own half)
	_add_member("hero", String(d.hero), Vector2(1.2, 2.4), 1.0)
	_add_member("companion", String(d.companion), Vector2(0.6, 3.2), 1.0)
	_add_member("helper", String(d.helper), Vector2(0.7, 1.4), 1.0)
	if d.has("helper2"):                                     # TASK_47 (L4-A, the exception before H8): both helpers fight here
		_add_member("helper2", String(d.helper2), Vector2(0.5, 2.2), 1.0)
	var rig := PartRig.new()
	_world.add_child(rig)
	rig.build(String(d.boss.rig))
	_cap(rig)
	boss = {"rig": rig, "pos": Vector2(5.2, 2.0), "face": -1.0, "state": "idle", "t": 1.6, "attack": {}, "stun": 0.0, "distract": 0.0, "hp": 100.0, "stuck": 0.0, "goto": Vector2.INF}
	for s in (d.get("secret", {}) as Dictionary).get("spring", []):
		springs.append({"pos": Vector2(float(s[0]), float(s[1])), "t": 0.0 if bool(d.secret.get("grown", false)) else -1.0, "wait": 0.0})
	for p2 in d.get("pillars", []):
		pillars.append({"pos": Vector2(float(p2[0]), float(p2[1])), "broken": false, "regrow": 0.0})
	if d.has("deed") and Deeds.has(String(d.deed)):          # TASK_51: the song stone kept lit: the first phase's bar is shorter
		boss.hp = float(d.deed_hp)
	if d.has("intro"):
		say(String(d.intro))
	if int(saved.get(arena_id, 1)) > 1:                       # (L8-B): again from the phase it was lost in
		phase = int(saved[arena_id])
		boss.hp = float(d.phases[phase - 1].at)
		if d.has("phase_chains"):
			_pick_chain()
		if d.has("lullaby"):
			_start_lullaby()
		say("arena_resume")
	var top := CanvasLayer.new()
	top.layer = 40
	add_child(top)
	_veil = ColorRect.new()
	_veil.color = Color("101c36")
	_veil.size = _view
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_veil)
	_fade = 0.0 if manual else 1.0
	_veil.modulate.a = _fade
	Snd.play("arena_in", -4.0)
	_drop_heal()
	_place()


## TASK_49: a PLACEHOLDER mushroom cap over a guardian whose own rig sheet is not made yet ("boss": {"cap": colour})
func _cap(rig: PartRig) -> void:
	if not d.boss.has("cap"):
		return
	V6Mush.attach_cap(rig, Color(String(d.boss.cap)))


## TASK_48 (V7 H8): from L5 one helper of the world fights, picked at the gate; the chain is role-based: "chains" holds one for
## each role an allowed helper's active power plays (shield / calm / bind ...), and the picked helper's role chooses it.
func _pick_chain() -> void:
	if not d.has("chains") and not d.has("phase_chains"):
		return
	var who := chosen
	if who == "":
		who = OS.get_environment("ARENA_HELPER")
	if who == "" or not Party.load_cfg().helpers.has(who):
		who = String(d.helper)
	d.helper = who
	var role := String(Party.load_cfg().helpers[who].active.role)
	if d.has("chains"):
		d.chain = _for_role(d.chains, role)
	if d.has("phase_chains"):                                 # TASK_49 (L6-B): the chain of this phase, the helper's role and who is with him
		var by_role: Variant = _for_role(d.phase_chains[str(phase)], role)           # (H9: with both companions in, no per-companion key)
		d.chain = by_role[String(d.companion)] if by_role is Dictionary else by_role
		if not (d.chain as Array).is_empty() and d.chain[0] is Array:      # Q166: several orders, one after another
			d.chain = d.chain[_variant % (d.chain as Array).size()]


## Q171: an optional helper whose role has no chain of its own here (Tasho, Kimar, Zago: they bind) plays the shield breaker's place
## with his own act, so every helper the gate allows has a way to win (V7: a chain is made of roles, not of persons).
func _for_role(chains: Dictionary, role: String) -> Variant:
	if chains.has(role):
		return chains[role]
	return _own_act((chains.get("shield", chains.values()[0]) as Variant), role)


func _own_act(v: Variant, role: String) -> Variant:
	if v is Array:
		return (v as Array).map(func(x): return _own_act(x, role))
	var out: Dictionary = (v as Dictionary).duplicate()
	if out.has("by"):
		if String(out.by) == "helper" and String(out.act) == "active" and role == "bind":
			out.icon = "bind"
		elif String(out.act) == "grab" and role == "bind":        # (two who bind: together they do not hold it twice as long)
			out.secs = minf(float(out.get("secs", 2.0)), 2.0)
		return out
	for k in out:
		out[k] = _own_act(out[k], role)
	return out


func _drop_heal() -> void:
	heals.clear()
	heals.append({"pos": Vector2(1.0 + 0.9 * phase, 3.3 if phase % 2 == 1 else 0.6), "t": 0.0})


func _add_member(kind: String, who: String, pos: Vector2, face: float) -> void:
	var rig: Node2D
	var s := 1.0
	match who:
		"arsam":
			var r := ArsamRig.new()
			r.set_base_scale(0.2)
			rig = r
		"grandfather":
			var r := GrandfatherRig.new()
			r.build("grandfather_v6")
			r.set_base_scale(0.226)
			rig = r
		"verdlin":
			rig = BlankRig.make("verdlin_elder")
		"pilo", "pilo_elder":                  # the old world's cub: the same fox rig, stage 1, dark (never a grey doll)
			var f := FoxRig.new()
			var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/companion_fox.json"))
			var stage := 1 if who == "pilo_elder" else Companion.stage_for_progress()
			f.build(cfg.stages[stage - 1].rig)
			if who == "pilo_elder":
				f.modulate = Companion.ELDER_TINT
			s = maxf(float(cfg.stage_rules[str(stage)].scale) * 0.72, Companion.ARENA_CUB_SCALE)
			rig = f
		_:
			rig = BlankRig.make(who)
	_world.add_child(rig)
	var hp := 6 + (int(Inventory.helper_fx(who).halves) if kind == "helper" else 0)      # (helper upgrade 2)
	members.append({"kind": kind, "who": who, "rig": rig, "scale": s, "base": s, "pos": pos, "hp": hp, "max": hp, "face": face, "invuln": 0.0, "downed": false, "revive": 0.0, "speed": 0.0, "cool": 0.0, "act": 0.0})


func hero() -> Dictionary:
	return members[0]


func companion() -> Dictionary:
	return members[1]


func helper() -> Dictionary:
	return members[2]


func helper2() -> Dictionary:
	return members[3] if members.size() > 3 else {}


## TASK_47 (L4-A): the second helper (Fenwyl) takes her own step of the chain by herself (her song), a moment after it comes up,
## when she is standing (downed = the chain waits until she is up again)
var _h2_t := 0.0
var songs := 0


func _helper2_step(delta: float) -> void:
	var st := _step()
	var h2 := helper2()
	if h2.is_empty() or st.is_empty() or String(st.by) != "helper2" or h2.downed or gated() or resting():
		_h2_t = 0.0
		return
	_h2_t += delta
	if _h2_t >= float(d.get("helper2_delay", 0.6)):
		_h2_t = 0.0
		h2.act = 0.7
		songs += 1
		Snd.play("dew", -4.0, 0.8)
		if String(st.act) == "grab":                         # TASK_51 (L8-B): Verdlin's roots hold its legs
			boss.stuck = maxf(float(boss.stuck), float(st.get("secs", 3.0)))
			boss.state = "idle"
			boss.t = 0.8
		_advance_chain()


# ------------------------------------------------------------------------------------------------ TASK_51 part B (L8-B)
func in_lullaby() -> bool:
	return d.has("lullaby") and phase == (d.phases as Array).size() and not notes.is_empty()


## the three note places: the SAME draw the note-writer showed outside the arena (V6.pair_pick)
static func note_places(cfg: Dictionary, renew := false) -> Array:
	var sets: Array = cfg.sets
	var pick: Array = sets[V6.pair_pick("ch01_l8_notes", sets.size(), renew)]
	return pick.map(func(p): return Vector2(float(p[0]), float(p[1])))


func _start_lullaby() -> void:
	notes = note_places(d.lullaby)
	lit = [0.0, 0.0, 0.0]
	song_step = 0
	lullabies = 0
	chasm = -1.0
	bridged = false
	knots.clear()
	fawns.clear()
	mist = {}
	chain_i = 0
	window_t = 0.0
	beat_t = 0.0


func _send_to_note() -> bool:
	var who: Array = [companion()]
	if not helper2().is_empty():
		who.append(helper2())
	for i in who.size():
		var m: Dictionary = who[i]
		if not m.has("post") and not (bridged and i == 0):
			m.post = notes[i]
			m.act = 0.5
			Snd.play("dew", -3.0, 1.2 + 0.2 * i)
			return true
	return false


## is this note sounding: a companion stays on it, the music box plays it, or the hero's own blow still rings
func note_on(i: int) -> bool:
	if box_note == i or float(lit[i]) > 0.0:
		return true
	for m in members.slice(1):
		if m.has("post") and not m.downed and (m.post as Vector2) == (notes[i] as Vector2) and (m.pos as Vector2).distance_to(notes[i]) < 0.45:
			return true
	return false


## seconds from the nearest beat (negative before it)
func beat_len() -> float:
	if lullabies >= int(d.lullaby.get("fast_after", 99)):
		return float(d.lullaby.get("fast_beat", 1.0))
	return float(d.lullaby.get("beat", 1.2))


func off_beat() -> float:
	var p := beat_len()
	return fposmod(beat_t + p * 0.5, p) - p * 0.5


## the hero's blow on a note: on the beat it sounds; with all three sounding it is the next note of the lullaby
func _strike_note(at: Vector2) -> bool:
	var i := -1
	for k in notes.size():
		if at.distance_to(notes[k]) < float(d.lullaby.get("r", 0.55)):
			i = k
	if i < 0:
		return false
	var beat := roundi(beat_t / beat_len())
	if absf(off_beat()) > float(d.lullaby.get("window", 0.32)) or beat == _beat_used:
		stats["off_beat"] = int(stats.get("off_beat", 0)) + 1
		Snd.play("deny", -12.0)
		return true
	_beat_used = beat
	lit[i] = float(d.lullaby.get("hold", 6.0))
	Snd.play("dew", -2.0, 0.8 + 0.2 * i)
	if note_on(0) and note_on(1) and note_on(2):
		song_step += 1
		stats["notes"] = int(stats.get("notes", 0)) + 1
		boss.t = float(boss.t) + float(d.lullaby.get("slow", 0.35))     # each right note slows its attacks
		if song_step >= int(d.lullaby.get("steps", 3)):
			song_step = 0
			lullabies += 1
			var need := int(d.lullaby.get("rounds", 3))
			var floor_at := float(d.phases[phase - 1].at)
			boss.hp = maxf(0.0, floor_at * (1.0 - float(lullabies) / need))
			lit = [0.0, 0.0, 0.0]
			boss.stun = 1.5
			boss.state = "idle"
			boss.t = 1.0
			say("arena_lullaby_%d" % mini(lullabies, 3))
			if lullabies == int(d.lullaby.get("fast_after", 99)):
				beat_t = 0.0
				_beat_used = -1
				say("arena_lull_fast")
			var gap: Dictionary = d.lullaby.get("chasm", {})
			if not gap.is_empty() and lullabies == int(gap.after) and lullabies < need:
				_open_chasm()
			Snd.play("boss_stagger", -5.0, 1.3)
			if lullabies >= need:
				boss.hp = 0.0
				_win()
	return true


func _calm(i: int) -> void:
	fawns.remove_at(i)
	stats["calmed"] = int(stats.get("calmed", 0)) + 1
	Snd.play("dew", -4.0, 1.8)


## Q166: the opening in the floor: only along Pilo's body does one cross it
func _blocked(from: Vector2, to: Vector2) -> Vector2:
	if chasm < 0.0:
		return to
	var half := float(d.lullaby.chasm.half)
	if absf(to.x - chasm) >= half or (bridged and absf(to.y - float(d.lullaby.chasm.v)) < float(d.lullaby.chasm.w)):
		return to
	return Vector2(chasm + (half if from.x > chasm else -half), to.y)


## between the farthest note and the other two
func _open_chasm() -> void:
	var xs: Array = notes.map(func(n): return (n as Vector2).x)
	xs.sort()
	chasm = (float(xs[1]) + float(xs[2])) * 0.5
	var half := float(d.lullaby.chasm.half)
	for m in members:
		if absf(m.pos.x - chasm) < half:
			m.pos.x = chasm - half
	var c := companion()
	c.erase("post")                                          # Pilo leaves his note: he is needed as the bridge
	say("arena_chasm")
	_shake = 0.9
	Snd.play("log_break", -3.0)


func _lair_step(delta: float) -> void:
	for p in pillars:
		if p.broken and not in_lullaby():                    # (a fight never runs out of horns)
			p.regrow = float(p.regrow) - delta
			if float(p.regrow) <= 0.0:
				p.broken = false
	if not mist.is_empty():
		mist.t = float(mist.t) - delta
		var h2 := helper2()
		if not h2.is_empty() and not h2.downed:
			mist.flower = float(mist.flower) - delta
		if float(mist.t) <= 0.0 or float(mist.get("flower", 1.0)) <= 0.0:
			if float(mist.get("flower", 1.0)) <= 0.0:
				stats["flowers"] = int(stats.get("flowers", 0)) + 1
				Snd.play("dew", -5.0, 1.6)
			mist = {}
	var h := hero()
	for i in range(fawns.size() - 1, -1, -1):                # Q166: the fawns drift to him; a horn's light calms them
		var f: Dictionary = fawns[i]
		f.cool = maxf(0.0, float(f.cool) - delta)
		f.pos = _clamp((f.pos as Vector2).move_toward(h.pos, delta * float(d.get("fawn_speed", 0.6))))
		for p in pillars:
			if p.broken and (p.pos as Vector2).distance_to(f.pos) < float(d.get("pillar_r", 0.9)):
				_calm(i)
				f = {}
				break
		if not f.is_empty() and f.cool <= 0.0 and (f.pos as Vector2).distance_to(h.pos) < 0.35:
			f.cool = 3.0
			stats["fawn_bumps"] = int(stats.get("fawn_bumps", 0)) + 1
			hurt(h, 1)
	if in_lullaby():
		beat_t += delta
		for i in 3:
			lit[i] = maxf(0.0, float(lit[i]) - delta)


# ------------------------------------------------------------------------------------------------ geometry
func screen(p: Vector2) -> Vector2:
	var persp := 0.84 + 0.2 * p.y / H
	return Vector2(_view.x * 0.5 + (p.x - W * 0.5) * 150.0 * _k * persp, (250.0 + p.y * 96.0) * _k)


func _clamp(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, 0.35, W - 0.35), clampf(p.y, 0.3, H - 0.2))


func say(key: String) -> void:
	_said = Strings.t(key)
	_say_t = 3.4
	Snd.voice(key)


# ------------------------------------------------------------------------------------------------ the player's actions
func do_dodge() -> bool:
	var h := hero()
	if over or dodge_cool > 0.0:
		return false
	dodge_cool = float(d.get("dodge_cool", 1.3))
	h.invuln = 0.3
	var dir := move.normalized() if move.length() > 0.2 else Vector2(-h.face, 0)
	h.pos = _blocked(h.pos, _clamp(h.pos + dir * 1.25))
	Snd.play("jump", -6.0, 1.4)
	return true


func do_attack() -> bool:
	var h := hero()
	if over or attack_cool > 0.0 or h.downed:
		return false
	attack_cool = 0.55 / (Inventory.bow_speed(level) if String(d.hero) == "arsam" else 1.0)
	h.act = 0.3
	combo_hits = combo_hits + 1 if _combo_t > 0.0 else 1
	_combo_t = 1.0
	var hard := 1.0
	if combo_hits >= 3:
		combo_hits = 0
		hard = 1.6
		h.act = 0.45
	var dist: float = (boss.pos - h.pos).length()
	h.face = signf(boss.pos.x - h.pos.x) if absf(boss.pos.x - h.pos.x) > 0.05 else h.face
	if in_lullaby() and _strike_note(h.pos):
		return true
	for i in knots.size():
		if (h.pos - (knots[i] as Vector2)).length() < float(d.get("knot_r", 0.8)):
			knots.remove_at(i)
			Snd.play("rope_cut", -4.0)
			_shake = 0.2
			return true
	var pl := _step()
	if not pl.is_empty() and String(pl.act) == "pillar" and (chain_i > 0 or is_open()):
		for p2 in pillars:
			if not p2.broken and (h.pos - (p2.pos as Vector2)).length() < float(d.get("pillar_r", 0.9)):
				p2.broken = true
				p2.regrow = float(d.get("pillar_regrow", 16.0))
				strong_arrows += 3
				stats.secret += 1
				_shake = 0.6
				Snd.play("log_break", -3.0)
				_advance_chain()
				return true
	var secret: Dictionary = d.get("secret", {})
	if secret.has("log") and _log_cool <= 0.0 and (h.pos - Vector2(secret.log[0], secret.log[1])).length() < 0.9:
		_hit_log(secret)
		return true
	if secret.has("lever") and _log_cool <= 0.0 and (h.pos - Vector2(secret.lever[0], secret.lever[1])).length() < 0.9:
		_drain(secret)                                       # TASK_46: the drain lever: the water goes down, it lies on the mud
		return true
	if secret.has("pipe") and _log_cool <= 0.0 and (h.pos - Vector2(secret.pipe[0], secret.pipe[1])).length() < 0.9:
		_drain(secret)                                       # TASK_46 (L3-B): an arrow into the east hill's pipe: a mud spout covers the lantern 3 s
		return true
	if secret.has("hang") and _log_cool <= 0.0 and (boss.pos - Vector2(secret.hang[0], secret.hang[1])).length() < float(secret.get("r", 0.7)):
		Snd.play("arrow", -3.0)                              # TASK_47 (L4-B secret): an arrow at the hanging root while it stands
		_drain(secret)                                       # under it: the root drops and ties its legs 3 s (double window)
		return true
	for s in springs:
		if float(s.t) < 0.0 and not secret.has("regrow") and (h.pos - (s.pos as Vector2)).length() < 0.6:
			s.t = float((d.secret as Dictionary).get("grow", 1.5))
			say("arena_spring_planted")
			Snd.play("dew", -4.0, 1.7)
			return true
	var first := _step()
	if not first.is_empty() and String(first.by) == "hero" and String(first.act) == "hook" and dist < float(first.get("reach", 2.6)) and (chain_i > 0 or is_open()):
		Snd.play("rope_cut", -4.0, 1.3)                      # the grandfather's hook catches its lantern from a few steps
		_advance_chain()
		return true
	if String(d.hero) == "arsam":
		Snd.play("arrow", -3.0)
		if strong_arrows > 0:                                # the horn arrows of a broken pillar
			strong_arrows -= 1
			hard = maxf(hard, 1.6)
		shots.append({"pos": h.pos, "vel": (boss.pos - h.pos).normalized() * 9.0, "t": 0.0, "from_back": _behind(h.pos), "hard": hard})
		return true
	Snd.play("hit", -2.0, 0.8 if hard <= 1.0 else 0.55)
	if dist < 1.7:
		if hard > 1.0:
			_shake = 0.25
		_strike_boss(7.0 * hard, _behind(h.pos))
	return true


func do_special() -> bool:
	var h := hero()
	if over or special < 1.0 or h.downed:
		return false
	special = 0.0
	h.act = 0.6
	Snd.play("gate", -4.0, 1.5)
	if (boss.pos - h.pos).length() < 2.6 or String(d.hero) == "arsam":
		_strike_boss(12.0, _behind(h.pos))
	return true


## the companion button: the role the chain waits for, else a short distraction
func do_companion() -> bool:
	var c := companion()
	if chasm >= 0.0 and not bridged and not over:            # Q166: «پل»: GIANT Pilo lies across the opening
		bridged = true
		c.post = Vector2(chasm, float(d.lullaby.chasm.v))
		c.act = 0.7
		say("arena_bridge")
		Snd.play("piece_found", -4.0, 0.7)
		return true
	if not fawns.is_empty() and not over and c.cool <= 0.0 and not c.downed:      # Q166: SMALL Pilo slips to the nearest fawn
		var best := 0
		for i in fawns.size():
			if (fawns[i].pos as Vector2).distance_to(c.pos) < (fawns[best].pos as Vector2).distance_to(c.pos):
				best = i
		c.pos = _clamp((fawns[best].pos as Vector2) + Vector2(-0.3, 0.1))
		c.cool = float(d.get("fawn_cool", 2.0))
		c.act = 0.7
		_calm(best)
		return true
	if in_lullaby() and not over:                            # TASK_51: «بمان»: the next companion goes to its note and stays
		return _send_to_note()
	if over or c.cool > 0.0 or c.downed:
		return false
	c.cool = 2.0
	c.act = 0.7
	Snd.play("dew", -3.0, 1.5)
	if not spore.is_empty():                                 # TASK_47 (L4-B): Pilo's spark burns the spore cloud away
		spore = {}
		stats["spore_cleared"] = int(stats.get("spore_cleared", 0)) + 1
	var step := _step()
	if not step.is_empty() and String(step.by) == "companion" and (chain_i > 0 or is_open()):
		if String(step.act) == "distract":
			boss.distract = 3.0
		elif String(step.act) == "grab":                     # TASK_49: elder Verdlin's roots hold its feet 3 s
			boss.stuck = maxf(float(boss.stuck), float(step.get("secs", 3.0)))
			boss.state = "idle"
			boss.t = 0.8
		_advance_chain()
	else:
		boss.distract = 1.5
	if d.get("distract_turns", false):                       # TASK_46: the elder cub turns its back to the hero for 1.5 s
		boss.face = signf(c.pos.x - boss.pos.x) if absf(c.pos.x - boss.pos.x) > 0.05 else boss.face
		boss.turned = 1.5
	return true


## TASK_49 (L6-B): between the phases the other companion comes in (the ✦ button while it is offered)
func do_swap() -> bool:
	if over or swap_t <= 0.0 or not (d.has("companions") or d.has("helpers")):
		return false
	swap_t = 0.0
	need_swap = false
	if d.has("helpers"):                                     # TASK_51 (V7 H9, L8-B): four fight, the helper changes between phases
		return _swap_helper()
	var list: Array = d.companions
	var next := String(list[(list.find(String(d.companion)) + 1) % list.size()])
	d.companion = next
	var old: Dictionary = members[1]
	old.rig.queue_free()
	_add_member("companion", next, old.pos, old.face)
	members[1] = members.pop_back()
	swaps += 1
	chain_i = 0
	_pick_chain()
	Snd.play("switch_role", -4.0, 1.1)
	return true


## H9: the next of "helpers" comes in where the last one stood, with his own hearts and the chain of his role
func _swap_helper() -> bool:
	var list: Array = d.helpers
	var next := String(list[(list.find(String(d.helper)) + 1) % list.size()])
	var old: Dictionary = members[2]
	old.rig.queue_free()
	_add_member("helper", next, old.pos, old.face)
	members[2] = members.pop_back()
	d.helper = next
	chosen = next
	swaps += 1
	chain_i = 0
	_pick_chain()
	Snd.play("switch_role", -4.0, 1.1)
	return true


## the helper's portrait: its active power
func do_helper() -> bool:
	var p := helper()
	if over or p.cool > 0.0 or p.downed:
		return false
	var cfg: Dictionary = Party.load_cfg().helpers[String(d.helper)]
	var first := _step()
	if (gated() or resting()) and not first.is_empty() and String(first.by) == "helper" and not in_lullaby():
		say("arena_wait_opening" if resting() else "arena_gated")
		return false
	if String(first.get("on", "")) == "mushroom" and not on_mushroom():
		say("arena_wait_mushroom")     # TASK_48 (L5-B): the flash flings it only off a mushroom: nothing is spent
		return false
	if String(cfg.active.role) != "distract" and not first.is_empty() and String(first.by) == "helper" and chain_i == 0 and not opening():
		say("arena_wait_opening")          # its shield is up: nothing is spent; the chain starts in the opening after its attack
		return false
	var fx := Inventory.helper_fx(String(d.helper))      # the bought levels (V6_01 §1.8)
	p.cool = float(cfg.active.cooldown) * float(fx.cooldown_k)
	p.act = 0.7
	Snd.play("shield_spark" if String(cfg.active.role) != "distract" else "quorin_flash", -3.0)
	if String(cfg.active.role) == "calm" and not spore.is_empty() and d.get("song_clears", false):
		spore = {}                                           # TASK_49 (L6-A): the calm song clears the sleeping spores
		stats["spore_cleared"] = int(stats.get("spore_cleared", 0)) + 1
	if String(cfg.active.role) == "distract":
		boss.stun = maxf(boss.stun, float(d.get("flash_stun", 2.0)) * float(fx.effect_k))
		boss.flash = 0.5
		if String(boss.state) == "tele" and String(boss.attack.get("shape", "")) == "reflect":
			boss.state = "idle"
			boss.t = 1.0
	if in_lullaby() and String(cfg.active.role) == "shield" and box_note < 0:      # Dravo's music box plays one note itself
		box_note = 2
		say("arena_music_box")
	var step := _step()
	if not step.is_empty() and String(step.by) == "helper":
		if chain_i > 0 or opening():
			_advance_chain()
			if chain_i > 0:
				chain_t *= float(fx.effect_k)      # (its blow holds the guardian off longer: more time for the next step)
	return true


## TASK_48 (L5-B): the guardian stands on one of the arena's mushroom trampolines
func on_mushroom() -> bool:
	for m in d.get("trampolines", []):
		if (boss.pos as Vector2).distance_to(Vector2(float(m[0]), float(m[1]))) < float(d.get("trampoline_r", 0.7)):
			return true
	return false


## TASK_49: the jump ended on a grown spring mushroom: it is thrown and lies upside down "secs" (the mushroom is used up)
func _on_spring() -> bool:
	var secret: Dictionary = d.get("secret", {})
	for s in springs:
		if float(s.t) == 0.0 and (boss.pos as Vector2).distance_to(s.pos) < float(secret.get("r", 0.8)):
			s.t = -1.0
			s.wait = float(secret.get("regrow", 0.0))
			flings += 1
			stats.secret += 1
			boss.stuck = float(secret.get("secs", 3.0))
			boss.state = "idle"
			boss.t = 0.8
			boss.combo = 0
			say("arena_spring_fling")
			Snd.play("jump", -2.0, 0.5)
			_shake = 0.6
			return true
	return false


## the active role of the helper in the fight (shield / calm / bind / distract)
func role() -> String:
	return String(Party.load_cfg().helpers[String(d.helper)].active.role)


## TASK_48: the opening for the FIRST link of a chain. In the fountain arena (L5-A) only just after its attack (its roll can be
## turned then), not while it still sits dazed from the last chain (else one helper could keep it there for ever)
func opening() -> bool:
	if d.get("open_when_spent", false):                      # TASK_49: only when its combo is over (else it could be held for ever)
		return String(boss.state) == "recover" and int(boss.get("combo", 0)) <= 0
	if d.has("fountain"):                                    # (Tamrel's plank: after the last roll of a combo, when it is spent)
		return String(boss.state) == "recover" and (int(boss.get("combo", 0)) <= 0 or role() != "shield")
	return is_open()


## the opening: just after an attack, or while it is dazed / stuck
func is_open() -> bool:
	return String(boss.state) == "recover" or float(boss.stun) > 0.0 or float(boss.stuck) > 0.0


## TASK_46 (L3-A secret): the drain lever by the arena: the water drops for 3 s and the guardian sits on the mud (double window)
func _drain(secret: Dictionary) -> void:
	_log_cool = 9.0
	Snd.play("gate", -2.0, 0.6)
	say(String(secret.get("say", "arena_drain")))
	boss.stuck = float(secret.get("secs", 3.0))
	boss.state = "idle"
	boss.t = 0.8
	stats.secret += 1


## TASK_46: a lily column between the guardian and p hides p from the glare
func covered(p: Vector2) -> bool:
	for c in d.get("columns", []):
		var col := Vector2(float(c[0]), float(c[1]))
		var bp: Vector2 = boss.pos
		if (p - bp).length() > (col - bp).length() and Geometry2D.get_closest_point_to_segment(col, bp, p).distance_to(col) < float(d.get("column_r", 0.42)):
			return true
	return false


## the nearest place behind a column (as the guardian stands now)
func cover_spot(from: Vector2) -> Vector2:
	var best := Vector2.INF
	for c in d.get("columns", []):
		var col := Vector2(float(c[0]), float(c[1]))
		var spot := _clamp(col + (col - (boss.pos as Vector2)).normalized() * 0.6)
		if best == Vector2.INF or spot.distance_to(from) < best.distance_to(from):
			best = spot
	return best


func _hit_log(secret: Dictionary) -> void:
	_log_cool = 9.0
	Snd.play("gate", -2.0, 0.5)
	say(String(secret.say))
	boss.state = "rush"
	boss.goto = Vector2(secret.log[0], secret.log[1])
	stats.secret += 1


func _step() -> Dictionary:
	var c: Array = d.chain
	return c[chain_i] if window_t <= 0.0 and chain_i < c.size() else {}


## Q166: something stands between the party and the guardian: the chain waits
func gated() -> bool:
	return need_swap or not fawns.is_empty() or not knots.is_empty()


## Q166: the chain cannot start again before the guardian has shown its next patterns
func resting() -> bool:
	return int(stats.attacks) < _rest


func _advance_chain() -> void:
	if gated() or resting():
		return
	if String((d.chain as Array)[chain_i].act) == "small":
		fall_t = 1.4
		Snd.play("rope_cut", -4.0)
		_shake = 0.3
	chain_i += 1
	chain_t = 4.0
	var ft: Dictionary = d.get("fountain", {})
	if not ft.is_empty() and chain_i == 1 and (d.chain as Array).size() > 1:
		# TASK_48 (L5-A): the first link sends it into the fountain (Tamrel's plank turns its roll; Fenwyl's song slows it and
		# it is led there; a bind holds and drags it): wet, its thorns go soft and it sits there a moment
		boss.state = "rush"
		boss.goto = Vector2(float(ft.at[0]), float(ft.at[1]))
		boss["to_fountain"] = true
		boss.stun = 0.0
		chain_t = float(ft.get("chain_t", 6.0))
	if chain_i >= (d.chain as Array).size():
		chain_i = 0
		chains_done += 1
		window_t = float(d.get("chain_window", CHAIN_WINDOW)) * (2.0 if float(boss.stuck) > 0.0 else 1.0)
		window_damage = 0.0
		boss.stun = window_t
		boss.state = "idle"
		boss.t = 1.0
		_rest = int(stats.attacks) + int((d.phases[phase - 1] as Dictionary).get("rest", 0))
		_lower(float((d.get("chain_damage_role", {}) as Dictionary).get(role(), (d.phases[phase - 1] as Dictionary).get("chain_damage", d.get("chain_damage", CHAIN_DAMAGE)))))
		say("arena_chain")
		Snd.play("boss_stagger", -4.0)
		_shake = 0.35
		(stats.get_or_add("chain_log", []) as Array).append([phase, " ".join((d.chain as Array).map(func(c): return String(c.icon)))])
		if d.has("phase_chains"):
			_variant += 1
			var keep := chain_i
			_pick_chain()
			chain_i = keep


## behind it: on the side its face is turned away from
func _behind(p: Vector2) -> bool:
	return (p.x - float(boss.pos.x)) * float(boss.face) < 0.0


func _strike_boss(amount: float, from_back: bool) -> void:
	if in_lullaby():                                         # only the song reaches it now
		if int(stats.get("deaf", 0)) == 0:
			say("arena_only_song")
		stats["deaf"] = int(stats.get("deaf", 0)) + 1
		return
	if not knots.is_empty() or not fawns.is_empty():         # Q166: behind its roots, or minding its fawns
		boss.rig.modulate = Color(0.8, 0.9, 0.7)
		return
	var step := _step()
	if not step.is_empty() and not gated() and not resting() and String(step.by) == "hero" and String(step.act) != "pillar" and (String(step.act) != "attack_back" or from_back):
		_advance_chain()
		return
	if window_t > 0.0:
		var extra := minf(amount, float(d.get("window_extra", 8.0)) - window_damage)
		window_damage += maxf(0.0, extra)
		if extra > 0.0:
			_lower(extra)
	else:
		var free := minf(amount * 0.5, FREE_CAP - free_damage)
		if free > 0.0:
			free_damage += free
			_lower(free)
	special = minf(1.0, special + 0.16)
	boss.rig.modulate = Color(1.0, 0.75, 0.6)


func _lower(amount: float) -> void:
	var low := 0.0
	if d.has("lullaby") and phase < (d.phases as Array).size():   # (the last part of the bar is the lullaby's alone)
		low = float(d.phases[(d.phases as Array).size() - 1].at)
	boss.hp = maxf(low, float(boss.hp) - amount)
	var next := phase
	for i in (d.phases as Array).size():
		if float(boss.hp) <= float(d.phases[i].at):
			next = maxi(next, i + 1)
	if d.has("forced_swap") and not _forced and next == int(d.forced_swap.phase) and phase == next and float(boss.hp) <= float(d.forced_swap.at):
		_forced = true
		need_swap = true
		chain_i = 0
		say("arena_forced_swap")
		_drop_heal()                                         # (the long phase is two halves: a heart for the second)
	if next != phase:
		_rest = 0
		knots.clear()
		fawns.clear()
		phase = next
		say(String(d.phases[phase - 1].get("say", "arena_phase")))
		_show_t = 1.3
		_shake = 0.9
		shots.clear()
		boss.state = "idle"
		boss.t = 1.0
		boss.combo = 0
		if d.has("companions") or d.has("helpers"):          # TASK_49: the other companion may come in now (H9: the other helper)
			swap_t = float(d.get("swap_secs", 6.0))
			say("arena_swap_helper" if d.has("helpers") else "arena_swap_offer")
		if d.has("phase_chains"):
			chain_i = 0
			window_t = 0.0
			_pick_chain()
		if d.has("lullaby") and phase == (d.phases as Array).size():
			_start_lullaby()
		Snd.play("boss_roar", -3.0)
		_drop_heal()
	if float(boss.hp) <= 0.0:
		_win()


func _win() -> void:
	if over:
		return
	over = true
	won = true
	saved.erase(arena_id)
	mist = {}
	_end_t = 2.0
	if d.has("lullaby"):                                     # TASK_51: Pilo's third evolution: GIANT, a bridge to the antler
		giant_t = 0.0
		_end_t = 4.0
		Snd.play("piece_found", -3.0, 0.6)
	shots.clear()
	var at: Vector2 = boss.rig.position
	boss.rig.build(String(d.boss.freed))
	_cap(boss.rig)
	boss.rig.position = at
	Snd.play("boss_free", -2.0)
	heals.clear()
	say(String(d.get("won_say", "arena_freed")))        # (TASK_51: the ritual frees no stone beast)


func _lose() -> void:
	if over:
		return
	over = true
	_end_t = 2.0
	if d.has("lullaby"):
		saved[arena_id] = phase
	say("arena_lost")


func hurt(m: Dictionary, halves: int) -> bool:
	if over or m.downed:
		return false
	if m.invuln > 0.0:
		stats.dodged += 1
		return false
	m.invuln = 1.0 if m.kind == "hero" else 3.0      # (an ally is not worn down by one combo)
	if shield and m.kind == "hero" and halves > 0:
		shield = false
		halves -= 1
		say("aux_shield_used")
		Snd.play("dew", -3.0, 0.8)
	m.hp = maxi(0, int(m.hp) - halves)
	Snd.play("hurt", -4.0)
	if m.kind == "hero":
		stats.hero_hits += 1
		var by := String(boss.attack.get("id", "?")) if boss.attack is Dictionary else "?"
		stats["by"] = str(stats.get("by", "")) + by + " "
		if m.hp <= 0:
			m.downed = true
			_lose()
	else:
		stats.ally_hits += 1
		if m.hp <= 0:
			m.downed = true
	return true


# ------------------------------------------------------------------------------------------------ one frame
func _process(delta: float) -> void:
	if not manual:
		_keys()
		step(delta)
		_fade = move_toward(_fade, 1.0 if over and _end_t < 0.45 else 0.0, delta * 2.4)
		if _veil != null:
			_veil.modulate.a = _fade
	_shake = maxf(0.0, _shake - delta)
	offset = Vector2(sin(_shake * 93.0), cos(_shake * 71.0)) * minf(_shake, 0.4) * 22.0 * _k


func step(delta: float) -> void:
	_say_t = maxf(0.0, _say_t - delta)
	fall_t = maxf(0.0, fall_t - delta)
	if over:
		_end_t -= delta
		if giant_t >= 0.0:
			giant_t += delta
			var p: Dictionary = companion()
			p.pos = (p.pos as Vector2).move_toward(Vector2(boss.pos.x - 1.6, boss.pos.y), delta * 1.8)
			p.speed = 0.0
			p.scale = move_toward(float(p.scale), float(d.get("giant_scale", 2.4)), delta * 1.4)
		elif boss.rig != null and won:
			boss.pos.x += delta * 1.1
		_place()
		_animate(delta)
		if _end_t <= 0.0 and not is_queued_for_deletion():
			get_tree().paused = false
			_uncover()
			ended.emit(won)
			queue_free()
		return
	dodge_cool = maxf(0.0, dodge_cool - delta)
	attack_cool = maxf(0.0, attack_cool - delta)
	_log_cool = maxf(0.0, _log_cool - delta)
	window_t = maxf(0.0, window_t - delta)
	if chain_i > 0:
		chain_t -= delta
		if chain_t <= 0.0:
			chain_i = 0
	for m in members:
		m.invuln = maxf(0.0, m.invuln - delta)
		m.cool = maxf(0.0, m.cool - delta)
		m.act = maxf(0.0, m.act - delta)
	_combo_t = maxf(0.0, _combo_t - delta)
	blind = maxf(0.0, blind - delta)
	for s in springs:
		if float(s.t) > 0.0:
			s.t = maxf(0.0, float(s.t) - delta)
		elif float(s.t) < 0.0 and float(s.get("wait", 0.0)) > 0.0:   # TASK_49 (L6-B): its own springs stand up again
			s.wait = float(s.wait) - delta
			if float(s.wait) <= 0.0:
				s.t = 0.0
	swap_t = maxf(0.0, swap_t - delta)
	if need_swap:
		swap_t = maxf(swap_t, 1.0)                           # the button stays until it is pressed
	if not spore.is_empty():
		spore.t = float(spore.t) - delta
		if float(spore.t) <= 0.0:
			spore = {}
	dark_t = maxf(0.0, dark_t - delta)
	glow_t += delta
	boss.turned = maxf(0.0, float(boss.get("turned", 0.0)) - delta)
	boss.flash = maxf(0.0, float(boss.get("flash", 0.0)) - delta)
	if bridged:
		companion().scale = move_toward(float(companion().scale), float(companion().base) * BRIDGE_GROW, delta * 1.2)
	_move_hero(delta)
	_allies(delta)
	_helper2_step(delta)
	_lair_step(delta)
	if _show_t > 0.0:
		_show_t -= delta
	else:
		_boss(delta)
	_shots(delta)
	_heals(delta)
	boss.rig.modulate = boss.rig.modulate.lerp(Color.WHITE, 1.0 - exp(-delta * 6.0))
	_place()
	_animate(delta)


func _move_hero(delta: float) -> void:
	var h := hero()
	var v := move.limit_length(1.0) * 3.0 * float(d.get("slow", 1.0))
	if in_spore(h.pos):                                      # TASK_47 (L4-B): inside the spore cloud it wades (no harm)
		v *= Inventory.spore_slow(float(spore.get("k", 0.6)))      # Q157: spore_ease
		stats["spore_slowed"] = float(stats.get("spore_slowed", 0.0)) + delta
	h.pos = _blocked(h.pos, _clamp(h.pos + v * delta))
	h.speed = v.length()
	if absf(v.x) > 0.2:
		h.face = signf(v.x)


## the veil stays a moment over the level as the arena leaves it
func _uncover() -> void:
	if manual or level == null:
		return
	var top := CanvasLayer.new()
	top.layer = 40
	level.add_child(top)
	var veil := ColorRect.new()
	veil.color = Color("101c36")
	veil.size = _view
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(veil)
	var tw := top.create_tween()
	tw.tween_property(veil, "modulate:a", 0.0, 0.45)
	tw.tween_callback(top.queue_free)


func _heals(delta: float) -> void:
	var h := hero()
	for p in heals.duplicate():
		p.t += delta
		if int(h.hp) < int(h.max) and (h.pos - p.pos).length() < 0.45:
			h.hp = mini(int(h.max), int(h.hp) + 2)
			Snd.play("heart", -3.0)
			heals.erase(p)


func in_spore(p: Vector2) -> bool:
	return not spore.is_empty() and (p - (spore.pos as Vector2)).length() < float(spore.r)


## TASK_47 (L4-B quake): the nearest crack to a place (its angle) and how far off it the place is
func crack_off(p: Vector2) -> Vector2:
	var to: Vector2 = p - (boss.attack.get("from", boss.pos) as Vector2)
	var best := Vector2(0.0, 99.0)
	for an in boss.attack.get("angles", []):
		var dir := Vector2.from_angle(float(an))
		var along := to.dot(dir)
		if along < -0.3 or along > float(boss.attack.get("len", 4.5)):
			continue
		var off := absf(to.cross(dir))
		if off < best.y:
			best = Vector2(float(an), off)
	return best


## is the place inside what the telegraphed attack will hit
func in_danger(p: Vector2) -> bool:
	if String(boss.state) != "tele":
		return false
	var a: Dictionary = boss.attack
	if a.get("cover", false) and covered(p):                # TASK_48: behind a root wall the roll goes by
		return false
	match String(a.shape):
		"line":
			if a.get("both", false):                          # TASK_46: the tail sweeps both sides of its row as the body turns
				return absf(p.y - float(a.row)) < float(a.get("w", 0.55)) and absf(p.x - float(boss.pos.x)) < float(a.get("len", 99.0))
			return absf(p.y - float(a.row)) < float(a.get("w", 0.55)) and (p.x - float(boss.pos.x)) * float(a.dir) > -0.4 and (p.x - float(boss.pos.x)) * float(a.dir) < float(a.get("len", 99.0))
		"radius":
			return (p - (boss.pos as Vector2)).length() < float(a.r)
		"leap", "spore":
			return (p - (a.spots[0] as Vector2)).length() < float(a.r)
		"cracks":
			return crack_off(p).y < float(a.get("w", 0.35))
		"circles":
			var spots: Array = a.spots
			for i in range(mini(slam_i, spots.size() - 1), spots.size()):
				if (p - (spots[i] as Vector2)).length() < float(a.r) and (i == slam_i or not a.get("seq", false)):
					return true
		"cone":
			var to: Vector2 = p - (boss.pos as Vector2)
			return to.length() < float(a.get("len", 4.5)) and absf(angle_difference(to.angle(), float(a.angle))) < float(a.get("half", 0.55))
		"glow":
			return not covered(p)
	return false


func _allies(delta: float) -> void:
	var h := hero()
	for m in members.slice(1):
		if m.downed:
			m.down_t = float(m.get("down_t", 0.0)) + delta
			if m.down_t >= ALLY_UP:                  # it gets up by itself after a while: a fight never deadlocks
				m.downed = false
				m.hp = 3
				m.down_t = 0.0
			elif (h.pos - m.pos).length() < 0.9 and move.length() < 0.2:
				m.revive += delta
				if m.revive >= 3.0:
					m.downed = false
					m.hp = 3
					m.revive = 0.0
					m.down_t = 0.0
			else:
				m.revive = 0.0
			m.speed = 0.0
			continue
		var want: Vector2 = h.pos + Vector2(-0.8, 0.8 if m.kind == "companion" else -0.8)
		if m.has("post"):                                    # «بمان»: it stays on its note
			want = m.post
		elif in_danger(m.pos):
			want = m.pos + Vector2(-1.2 * signf(boss.pos.x - m.pos.x), 1.2 if m.pos.y < 2.0 else -1.2)
		elif m.kind == "helper" and String(boss.state) == "recover":
			want = boss.pos + Vector2(-float(boss.face) * 1.3, 0.0)
		var to: Vector2 = _clamp(want) - m.pos
		var v := to.limit_length(1.0) * (2.6 if to.length() > 0.15 else 0.0)
		m.pos = _clamp(m.pos + v * delta) if m.kind == "companion" and bridged else _blocked(m.pos, _clamp(m.pos + v * delta))
		m.speed = v.length()
		m.face = signf(boss.pos.x - m.pos.x) if absf(boss.pos.x - m.pos.x) > 0.05 else m.face
		if m.kind == "helper" and not in_lullaby() and m.act <= 0.0 and m.cool <= 0.0 and (boss.pos - m.pos).length() < 1.6 and String(boss.state) == "recover":
			m.act = 0.5                                    # its own small blows (they count in the 30 %)
			var free := minf(1.5, FREE_CAP - free_damage)
			if free > 0.0 and fmod(float(boss.t), 1.0) < delta * 2.0:
				free_damage += free
				_lower(free)


func _pick_attack() -> Dictionary:
	var list: Array = d.phases[phase - 1].attacks
	var a: Dictionary = (list[_rng.randi() % list.size()] as Dictionary).duplicate(true)
	if d.phases[phase - 1].get("rotate", false):              # Q166: the patterns come in turn
		a = (list[int(_rot.get(phase, 0)) % list.size()] as Dictionary).duplicate(true)
		_rot[phase] = int(_rot.get(phase, 0)) + 1
	var every := float(d.phases[phase - 1].get("glow_every", 0.0))
	if every > 0.0 and glow_t >= every:                       # TASK_46: phase 2 glares every 8 s
		for x in list:
			if String(x.shape) == "glow":
				a = (x as Dictionary).duplicate(true)
	if String(a.shape) == "glow":
		glow_t = 0.0
	var target := hero()
	if boss.distract > 0.0 and not companion().downed:
		target = companion()
	boss.face = signf(target.pos.x - boss.pos.x) if absf(target.pos.x - boss.pos.x) > 0.05 else boss.face
	match String(a.shape):
		"line":
			a.row = target.pos.y
			a.dir = boss.face
			if int(a.get("n", 1)) > 1:                       # TASK_48 (L5-A triple roll): the next rows come one after another
				var rows: Array = [target.pos.y]
				for i in int(a.n) - 1:
					rows.append(clampf(target.pos.y + _rng.randf_range(-1.4, 1.4), 0.5, 3.5))
				a.rows = rows
		"cracks":                                            # TASK_47 (L4-B): radial cracks from its feet; between them is safe
			var base := _rng.randf() * TAU
			var angles: Array = []
			for i in int(a.get("n", 6)):
				angles.append(base + TAU * i / float(a.get("n", 6)))
			a.angles = angles
			a.from = boss.pos
		"spore":
			a.spots = [target.pos]
		"circles" when a.get("ring", false):                  # TASK_49: n places round the hero, one of them left open
			var gap := _rng.randi() % int(a.get("n", 6))
			var turn := _rng.randf() * TAU
			var ring: Array = []
			for i in int(a.get("n", 6)):
				if i != gap:
					ring.append(target.pos + Vector2.from_angle(turn + TAU * i / float(a.get("n", 6))) * Vector2(float(a.get("d", 1.1)), float(a.get("d", 1.1))))
			a.spots = ring
			a.gap_at = target.pos + Vector2.from_angle(turn + TAU * gap / float(a.get("n", 6))) * float(a.get("d", 1.1))
		"circles", "leap":
			var spots: Array = [target.pos]
			for i in (int(a.get("n", 3)) - 1 if String(a.shape) == "circles" else 0):
				spots.append(_clamp(target.pos + Vector2(_rng.randf_range(-1.6, 1.6), _rng.randf_range(-1.2, 1.2))))
			a.spots = spots
		"cone":
			a.angle = (target.pos - (boss.pos as Vector2)).angle()
		"mist":
			var fogs: Array = [target.pos]
			for i in int(a.get("n", 4)) - 1:
				fogs.append(Vector2(_rng.randf_range(0.8, W - 0.8), _rng.randf_range(0.6, H - 0.6)))
			a.spots = fogs
	return a


func _boss(delta: float) -> void:
	boss.distract = maxf(0.0, float(boss.distract) - delta)
	if float(boss.stuck) > 0.0:
		boss.stuck = float(boss.stuck) - delta
		return
	if float(boss.stun) > 0.0:
		boss.stun = float(boss.stun) - delta
		return
	boss.wet = maxf(0.0, float(boss.get("wet", 0.0)) - delta)
	if String(boss.state) == "rush" and boss.get("to_fountain", false):
		var ft: Dictionary = d.fountain
		var speed := float(ft.get("speed", 3.4)) * (float(ft.get("calm_k", 0.5)) if String(Party.load_cfg().helpers[String(d.helper)].active.role) == "calm" else 1.0)
		boss.face = signf(boss.goto.x - boss.pos.x) if absf(boss.goto.x - boss.pos.x) > 0.05 else boss.face
		boss.pos = (boss.pos as Vector2).move_toward(boss.goto, delta * speed)
		if (boss.pos as Vector2).distance_to(boss.goto) < 0.05:
			boss.erase("to_fountain")
			boss.stuck = float((ft.get("secs_role", {}) as Dictionary).get(role(), ft.get("secs", 2.5)))
			boss.wet = float(ft.get("wet", 8.0))
			boss.state = "idle"
			boss.t = 0.8
			fountains += 1
			say(String(ft.get("say", "arena_fountain")))
			Snd.play("splash", -4.0)
		return
	if String(boss.state) == "rush":                       # the hollow log calls it: over the weight basket it sticks
		var secret: Dictionary = d.get("secret", {})
		var basket := Vector2(secret.basket[0], secret.basket[1])
		boss.face = signf(boss.goto.x - boss.pos.x) if absf(boss.goto.x - boss.pos.x) > 0.05 else boss.face
		var before: Vector2 = boss.pos
		boss.pos = (boss.pos as Vector2).move_toward(boss.goto, delta * 3.4)
		if Geometry2D.get_closest_point_to_segment(basket, before, boss.pos).distance_to(basket) < float(secret.r):
			boss.pos = basket
			boss.stuck = 3.0
			boss.state = "idle"
			boss.t = 0.8
			say("arena_stuck")
		elif (boss.pos as Vector2).distance_to(boss.goto) < 0.2:
			boss.state = "idle"
			boss.t = 0.8
		return
	boss.t = float(boss.t) - delta
	match String(boss.state):
		"idle":
			# patrol toward its side of the floor
			var home := Vector2(5.2 if hero().pos.x < 4.0 else 1.8, clampf(hero().pos.y, 0.8, 3.2))
			boss.pos = (boss.pos as Vector2).move_toward(home, delta * 0.55)
			if boss.t <= 0.0:
				boss.combo = int(d.phases[phase - 1].get("combo", 1)) - 1
				_warn()
		"tele":
			if boss.t <= 0.0:
				_strike()
		"dark":                                            # TASK_46 (L3-B): the dark: it drifts; then dazed (the opening)
			boss.pos = (boss.pos as Vector2).move_toward(Vector2(3.5, 2.0), delta * 0.8)
			if boss.t <= 0.0:
				boss.stun = float(boss.attack.get("daze", 2.0))
				boss.state = "recover"
				boss.t = float(boss.attack.get("window", 1.0))
				say("arena_dark_end")
		"recover":
			if boss.t <= 0.0:
				if int(boss.get("combo", 0)) > 0:
					boss.combo = int(boss.combo) - 1
					_warn(true)
				else:
					boss.state = "idle"
					boss.t = float(d.phases[phase - 1].get("pause", 1.2))


func _warn(follow_up := false) -> void:
	boss.attack = _pick_attack()
	slam_i = 0
	boss.state = "tele"
	var floor_t := float(d.get("tele_floor", 0.7))         # TASK_47: from L4 a warning may be as short as 0.5 s (the arena says so)
	boss.t = maxf(floor_t, float(boss.attack.get("follow", d.get("follow_tele", 0.8)))) if follow_up else maxf(floor_t, float(boss.attack.tele))      # (a follow-up comes faster, never under 0.7 s)
	boss.attack.tele = boss.t
	stats.tele_min = minf(float(stats.tele_min), float(boss.t))
	stats.attacks += 1
	(stats.get_or_add("patterns", []) as Array).append([phase, String(boss.attack.get("id", boss.attack.shape))])
	Snd.play("tele_" + String(boss.attack.get("sound", boss.attack.get("id", "push"))), -6.0)      # ("sound": a placeholder reuse)


func _strike() -> void:
	var a: Dictionary = boss.attack
	var shape := String(a.shape)
	if shape == "circles" and a.get("seq", false):
		var spot: Vector2 = a.spots[slam_i]
		if a.get("lands", false):                            # TASK_48 (L5-B): its jump lands there (bait it onto a mushroom)
			boss.pos = _clamp(spot)
		for m in members:
			if (m.pos - spot).length() < float(a.r):
				hurt(m, int(a.halves))
		Snd.play("atk_slam", -4.0)
		_shake = 0.3
		if a.get("lands", false) and _on_spring():          # TASK_49: it came down on his spring mushroom: flung, upside down
			return
		if a.get("lands", false) and on_mushroom():          # it came down on a mushroom: it bounces and sits dazed there
			stats["on_mushroom"] = int(stats.get("on_mushroom", 0)) + 1
			boss.state = "recover"
			boss.t = float(a.window) + 0.4
			boss.combo = 0
			return
		if slam_i < (a.spots as Array).size() - 1:
			slam_i += 1
			boss.t = 0.7
			a.tele = 0.7
			return
		boss.state = "recover"
		boss.t = float(a.window)
		return
	if shape == "glow":                                      # TASK_46: the glare blinds (no harm) whoever no column hides
		if not covered(hero().pos):
			blind = float(a.get("blind", 1.5))
			stats.hero_hits += 0
			stats["blinded"] = int(stats.get("blinded", 0)) + 1
		Snd.play("atk_glow", -4.0)
		boss.state = "recover"
		boss.t = minf(float(a.window), 0.2) if int(boss.get("combo", 0)) > 0 else float(a.window)
		return
	if shape == "dark":                                      # TASK_46 (L3-B): the lantern goes out; only it shows (no harm)
		dark_t = float(a.get("dark", 3.0))
		boss.state = "dark"
		boss.t = dark_t
		boss.combo = 0
		stats["dark"] = int(stats.get("dark", 0)) + 1
		Snd.play("atk_glow", -4.0, 0.6)
		return
	if shape == "rhythm":                                    # TASK_47 (L4-A): its roots glowed in order (the notes); no harm: the
		boss.state = "recover"                               # long opening after it is the chain's moment (answer the same order)
		boss.t = float(a.window)
		boss.combo = 0
		stats["rhythm"] = int(stats.get("rhythm", 0)) + 1
		say("arena_rhythm")
		Snd.play("wood_work", -4.0, 1.2)
		return
	if shape == "fawns" or shape == "roots":                 # Q166: its fawns come out of the smoke / it raises its root shield
		if shape == "fawns" and fawns.is_empty():
			for i in int(a.get("n", 3)):
				fawns.append({"pos": Vector2(_rng.randf_range(0.8, W - 0.8), 0.5 + i * 1.2), "cool": 2.0})
			say("arena_fawns")
		elif shape == "roots" and knots.is_empty():
			for i in int(a.get("n", 3)):
				knots.append(_clamp((boss.pos as Vector2) + Vector2.from_angle(TAU * i / float(a.get("n", 3)) + 0.5) * 1.5))
			say("arena_roots")
		chain_i = 0
		Snd.play("wood_work", -4.0, 0.8)
		boss.state = "recover"
		boss.t = minf(float(a.window), 0.2) if int(boss.get("combo", 0)) > 0 else float(a.window)
		return
	if shape == "mist":                                      # TASK_51 (L8-B): Murk mist (no harm): Verdlin's flower clears it
		mist = {"spots": a.spots, "r": float(a.r), "t": float(a.get("stay", 7.0)), "flower": float(a.get("flower", 2.5))}
		stats["mists"] = int(stats.get("mists", 0)) + 1
		Snd.play("atk_glow", -6.0, 0.7)
		boss.state = "recover"
		boss.t = minf(float(a.window), 0.2) if int(boss.get("combo", 0)) > 0 else float(a.window)
		return
	if shape == "spore":                                     # TASK_47 (L4-B): the spore cloud settles (no harm; it slows whoever wades in)
		spore = {"pos": a.spots[0], "r": float(a.r), "t": float(a.get("stay", 4.0)), "k": float(a.get("slow_k", 0.6))}
		stats["spores"] = int(stats.get("spores", 0)) + 1
		Snd.play("atk_glow", -6.0, 0.8)
		boss.state = "recover"
		boss.t = minf(float(a.window), 0.2) if int(boss.get("combo", 0)) > 0 else float(a.window)
		return
	if shape == "leap":                                      # it lands where the shadow was, then sits dazed
		var spot: Vector2 = a.spots[0]
		boss.pos = spot
		for m in members:
			if (m.pos - spot).length() < float(a.r):
				hurt(m, int(a.halves))
		Snd.play("atk_slam", -4.0)
		_shake = 0.3
		boss.stun = float(a.get("daze", 1.5))
		boss.state = "recover"
		boss.t = float(a.window)
		return
	var halves := int(a.halves)
	if a.get("soft_when_wet", false) and float(boss.get("wet", 0.0)) > 0.0:
		halves = 0                                           # TASK_48: wet from the fountain, its thorns are soft
	if shape == "line" and a.has("rows") and slam_i < (a.rows as Array).size() - 1:
		for m in members:                                    # one roll of the row; the next row warns again (>= 0.6 s)
			if in_danger(m.pos):
				hurt(m, halves)
		Snd.play("atk_" + String(a.get("sound", "slam")), -5.0)
		_shake = 0.2
		slam_i += 1
		a.row = a.rows[slam_i]
		a.dir = -float(a.dir)
		boss.t = float(a.get("next_tele", 0.6))
		a.tele = boss.t
		stats.tele_min = minf(float(stats.tele_min), float(boss.t))
		return
	if shape != "reflect":
		for m in members:
			if in_danger(m.pos) and halves > 0:
				if hurt(m, halves) and shape == "line":
					m.pos = _clamp(m.pos + Vector2(float(a.dir) * 1.1, 0))
	if shape == "line" and not a.get("both", false):
		boss.pos = _clamp((boss.pos as Vector2) + Vector2(float(a.dir) * 2.2, float(a.row) - float(boss.pos.y)))
		var soft: Dictionary = d.get("secret", {})
		if soft.has("soft") and _log_cool <= 0.0 and (boss.pos - Vector2(soft.soft[0], soft.soft[1])).length() < float(soft.get("r", 0.6)):
			_drain(soft)                                     # TASK_47 (L4-A secret): lured onto the soft earth, its roots sink 3 s
	Snd.play("atk_" + String(a.get("sound", a.get("id", "push"))), -5.0)
	if shape == "line" or shape == "radius" or shape == "cracks":
		_shake = 0.2
	boss.state = "recover"
	boss.t = minf(float(a.window), 0.2) if int(boss.get("combo", 0)) > 0 else float(a.window)


func _shots(delta: float) -> void:
	for s in shots.duplicate():
		s.pos += s.vel * delta
		s.t += delta
		var reflecting := String(boss.state) == "tele" and String(boss.attack.get("shape", "")) == "reflect"
		if s.vel.dot(boss.pos - s.pos) > 0.0 or s.get("back_to_hero", false):
			if not s.get("back_to_hero", false) and (boss.pos - s.pos).length() < 0.55:
				if reflecting:                            # the raised shield sends the arrow back
					s.vel = (hero().pos - s.pos).normalized() * 6.0
					s["back_to_hero"] = true
					stats.reflected += 1
					say("arena_reflect")
					continue
				shots.erase(s)
				Snd.play("arrow_hit", -5.0)
				_strike_boss(6.0 * float(s.get("hard", 1.0)), bool(s.from_back))
				continue
		if s.get("back_to_hero", false) and (hero().pos - s.pos).length() < 0.4:
			shots.erase(s)
			hurt(hero(), 1)
			continue
		if s.t > 2.0:
			shots.erase(s)


func _place() -> void:
	for m in members:
		var rig: Node2D = m.rig
		rig.position = screen(m.pos)
		var persp: float = 0.9 + 0.18 * m.pos.y / H
		if rig is BlankRig:
			rig.scale = Vector2.ONE * persp * _k
		elif rig is FoxRig:
			rig.scale = Vector2.ONE * float(m.scale) * persp * _k
		else:
			(rig as PartRig).call("set_base_scale", (0.2 if m.who == "arsam" else 0.226) * persp * _k)
		rig.modulate.a = 1.0 if m.invuln <= 0.0 else 0.45 + 0.55 * absf(sin(m.invuln * 20.0))
	var b: PartRig = boss.rig
	var bp: float = (0.9 + 0.18 * boss.pos.y / H) * float(d.boss.get("scale", 0.62)) * _k
	b.position = screen(boss.pos)
	b.scale = Vector2(float(boss.face) * bp, bp)


func _animate(delta: float) -> void:
	for m in members:
		var rig: Node2D = m.rig
		var moving: bool = m.speed > 0.2
		if rig is BlankRig:
			rig.facing = m.face
			rig.pose = "down" if m.downed else ("attack" if m.act > 0.0 else ("run" if moving else "idle"))
			rig.tick(delta, m.speed * 150.0)
		elif rig is FoxRig:
			rig.scale.x = absf(rig.scale.x) * m.face
			m["phase_t"] = float(m.get("phase_t", 0.0)) + delta * (1.6 if moving else 1.0)
			rig.anim("hit" if m.downed else ("attack" if m.act > 0.0 else ("run" if moving else "idle")), m.phase_t, delta)
		else:
			var h := rig as PartRig
			h.set("facing", m.face)
			h.set("vel", Vector2(m.face * m.speed * 160.0, 0.0))
			h.set("on_floor", true)
	# the guardian breathes, leans back while it warns, rocks while it walks
	var b: PartRig = boss.rig
	var t := Time.get_ticks_msec() / 1000.0
	b.rotation = sin(t * 2.0) * 0.015
	if String(boss.state) == "tele":
		b.rotation = -float(boss.face) * 0.09 + sin(t * 40.0) * 0.012
	elif float(boss.stuck) > 0.0 or float(boss.stun) > 0.0:
		b.rotation = sin(t * 11.0) * 0.05
	b.position.y += sin(t * 2.6) * 3.0 * _k
	var at: Vector2 = boss.pos
	var moved: bool = not over and boss.has("was") and at.distance_to(boss.was) > delta * 0.2
	boss["was"] = at
	beast(b, t, moved or won, String(boss.state) == "tele", float(boss.stuck) > 0.0 or float(boss.stun) > 0.0)
	_draw_node.queue_redraw()


## the guardian's own joints (rule 27): steps while it walks or charges, a lowered head and dug-in legs while it warns,
## a shaken head while dazed; the tail never rests
static func beast(rig: PartRig, t: float, moving: bool, warning := false, dazed := false) -> void:
	var step := sin(t * 11.0) * 0.3 if moving else 0.0
	for pair in [["leg_f_near", 1.0], ["leg_b_far", 1.0], ["leg_f_far", -1.0], ["leg_b_near", -1.0]]:
		if rig.bones.has(pair[0]):
			rig.set_angle(pair[0], step * float(pair[1]) + (0.16 if warning and String(pair[0]).begins_with("leg_f") else 0.0))
	if rig.bones.has("head"):
		var head := 0.05 * sin(t * 1.7)
		if warning:
			head = 0.22 + 0.04 * sin(t * 30.0)
		elif dazed:
			head = 0.24 * sin(t * 5.0)
		rig.set_angle("head", head)
	if rig.bones.has("tail"):
		rig.set_angle("tail", 0.16 * sin(t * (7.0 if moving or warning else 2.3)))


func _keys() -> void:
	var k := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if _stick_finger == -1:
		move = k


# ------------------------------------------------------------------------------------------------ touch
## rect of a button: attack / special / dodge / companion bottom right, the portraits top left
func button_rect(name: String) -> Rect2:
	var k := _k
	var r := {"attack": Vector3(150, 140, 70), "dodge": Vector3(300, 100, 54), "special": Vector3(140, 300, 52), "companion": Vector3(290, 240, 52), "swap": Vector3(430, 210, 46)}
	if r.has(name):
		var v: Vector3 = r[name]
		var c := Vector2(_view.x - v.x * k, _view.y - v.y * k)
		return Rect2(c - Vector2.ONE * v.z * k, Vector2.ONE * v.z * 2.0 * k)
	return Rect2(Vector2(24, 92 + (78 if name == "helper" else 0)) * k, Vector2(70, 70) * k)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if swap_t > 0.0 and button_rect("swap").grow(8.0).has_point(event.position):
				do_swap()
				get_viewport().set_input_as_handled()
				return
			for n in ["attack", "dodge", "special", "companion", "helper"]:
				if button_rect(n).grow(8.0).has_point(event.position):
					call("do_" + n)
					get_viewport().set_input_as_handled()
					return
			if event.position.x < _view.x * 0.45 and event.position.y > _view.y * 0.4:
				_stick_finger = event.index
				_stick_at = event.position
		elif event.index == _stick_finger:
			_stick_finger = -1
			move = Vector2.ZERO
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == _stick_finger:
			move = ((event.position - _stick_at) / (70.0 * _k)).limit_length(1.0)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_X: do_attack()
			KEY_C: do_special()
			KEY_Z: do_dodge()
			KEY_V: do_companion()
			KEY_B: do_helper()
			KEY_N: do_swap()


# ------------------------------------------------------------------------------------------------ drawing (placeholder)
class Floor extends Node2D:
	var a: Arena

	## step 129 (Q174 row 7): behind the arena stands one of the owner's painted scenes, and its ground is painted stone
	const BACK := {"l2_a": "river_old", "l2_b": "valley_new", "l3": "wheels", "l4": "roots", "l5": "canopy", "l6": "mushrooms", "l7": "garden", "l8": "heart"}

	func _ready() -> void:
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

	var _far: Texture2D                                  ## (held: a texture nobody holds is gone before it is drawn)
	var _wave: Texture2D = load("res://art/kit_v6/wave.png")

	func _scene() -> Texture2D:
		var id := a.arena_id
		for k in BACK:
			if id.contains(String(k)):
				return load("res://art/cards/%s.jpg" % BACK[k])
		return load("res://art/cards/%s.jpg" % ("river_old" if String(a.d.get("era", "old")) == "old" else "valley_new"))

	func _draw() -> void:
		var v := a._view
		var t := Time.get_ticks_msec() / 1000.0
		var old := String(a.d.get("era", "old")) == "old"
		var kit := "old" if old else "new"
		if _far == null:
			_far = _scene()
		var far := _far                                  # the painted scene, drifting a little (rule 22)
		var fk := (v.x + 60.0) / far.get_width()
		var fh := far.get_height() * fk
		draw_texture_rect(far, Rect2(-30.0 + sin(t * 0.12) * 28.0, 330.0 * a._k - fh * 0.78, v.x + 60.0, fh), false, Color(0.86, 0.88, 0.9))
		var low := 330.0 * a._k + fh * 0.2               # the near ground outside the ring, in the scene's own dark
		var dark := Color("2c3a22") if old else Color("252b38")
		draw_polygon(PackedVector2Array([Vector2(0, 236.0 * a._k), Vector2(v.x, 236.0 * a._k), Vector2(v.x, low), Vector2(0, low)]), PackedColorArray([Color(dark, 0.0), Color(dark, 0.0), dark, dark]))
		draw_rect(Rect2(0, low - 1.0, v.x, maxf(0.0, v.y - low) + 1.0), dark)
		var corners := PackedVector2Array([a.screen(Vector2(0, 0)), a.screen(Vector2(Arena.W, 0)), a.screen(Vector2(Arena.W, Arena.H)), a.screen(Vector2(0, Arena.H))])
		var stone := KitArt.tex(kit, "floor")
		for i in 8:                                      # (in strips, so the stones follow the slant of the ground)
			for j in 5:
				var u0 := Arena.W * i / 8.0
				var u1 := Arena.W * (i + 1) / 8.0
				var v0 := Arena.H * j / 5.0
				var v1 := Arena.H * (j + 1) / 5.0
				draw_colored_polygon(PackedVector2Array([a.screen(Vector2(u0, v0)), a.screen(Vector2(u1, v0)), a.screen(Vector2(u1, v1)), a.screen(Vector2(u0, v1))]), Color.WHITE,
					PackedVector2Array([Vector2(u0, v0) / 3.4, Vector2(u1, v0) / 3.4, Vector2(u1, v1) / 3.4, Vector2(u0, v1) / 3.4]), stone)
		draw_polygon(corners, PackedColorArray([Color(dark, 0.55), Color(dark, 0.55), Color(dark, 0.1), Color(dark, 0.1)]))
		if a.d.has("water"):                            # a water edge along the near side
			var w := PackedVector2Array([a.screen(Vector2(0, Arena.H - 0.25)), a.screen(Vector2(Arena.W, Arena.H - 0.25)), a.screen(Vector2(Arena.W, Arena.H + 0.4)), a.screen(Vector2(0, Arena.H + 0.4))])
			draw_colored_polygon(w, Color(0.75, 0.85, 0.95), PackedVector2Array([Vector2(t * 0.05, 0.06 + 0.02 * sin(t * 2.0)), Vector2(3.0 + t * 0.05, 0.06 + 0.02 * sin(t * 2.0)), Vector2(3.0 + t * 0.05, 0.95), Vector2(t * 0.05, 0.95)]), _wave)
		# the edge of the ground: rocks and grass, so it never ends in a ruled line (rules 16, 25)
		for i in 26:
			var u := (i + 0.5) * Arena.W / 26.0
			var at3 := a.screen(Vector2(u, -0.04))
			var r3 := (15.0 + 9.0 * fmod(i * 0.618, 1.0)) * a._k
			KitArt.stand(self, kit, "rocks" if i % 3 == 0 else "rock", at3 + Vector2(0, 14) * a._k, r3 * 2.3, Color.WHITE, i % 2 == 1)
			KitArt.put(self, "ui/v4/grass", at3 + Vector2(r3, 12.0 * a._k), 40.0 * a._k, KitArt.tone(kit), i % 2 == 0, sin(t * 1.7 + i) * 0.05)
		for side in [0.0, Arena.W]:
			for j in 7:
				var at4 := a.screen(Vector2(side, (j + 0.5) * Arena.H / 7.0))
				KitArt.stand(self, kit, "rock" if j % 2 else "rocks", at4 + Vector2(0, 16) * a._k, (36.0 + 18.0 * fmod(j * 0.618, 1.0)) * a._k, Color.WHITE, side > 0.0)
		if a.d.has("logs"):                             # A: the two logs of the bridge bank
			for l in a.d.logs:
				_log(a.screen(Vector2(l[0], l[1])), 1.0)
		if a.d.has("pipe"):                             # B: the hollow pipe and the rope that holds the log up
			var pp := a.screen(Vector2(a.d.pipe[0], a.d.pipe[1]))
			KitArt.stand(self, kit, "hollow", pp + Vector2(0, 8) * a._k, 74.0 * a._k)
			var high := a.screen(a.boss.pos).x
			if a.fall_t <= 0.0:
				KitArt.rope(self, kit, Vector2(high, 168.0 * a._k), pp + Vector2(0, -50 * a._k), 6.0 * a._k)
				_log(Vector2(high, 186.0 * a._k), 0.8)
		for s in a.springs:                              # TASK_49: the two planting places (and the spring grown there)
			var sp := a.screen(s.pos)
			KitArt.put(self, "soil", sp + Vector2(0, 14) * a._k, 40.0 * a._k)
			if float(s.t) < 0.0:
				KitArt.mid(self, "ring", sp, (64.0 + 5.0 * sin(t * 3.0)) * a._k, Color(0.7, 1.0, 0.95), t * 0.4)
			else:
				var k := 1.0 - clampf(float(s.t) / 1.5, 0.0, 1.0)
				KitArt.put(self, "cap_purple", sp + Vector2(0, 8) * a._k, (30.0 + 56.0 * k) * a._k)
		for m in a.d.get("trampolines", []):             # TASK_48 (L5-B): the mushroom trampolines (placeholder)
			var tp := a.screen(Vector2(float(m[0]), float(m[1])))
			KitArt.mushroom(self, "cap_red", tp.x, tp.y - 30.0 * a._k, float(a.d.get("trampoline_r", 0.7)) * 230.0 * a._k, tp.y + 8.0 * a._k)
		for c in a.d.get("columns", []):                 # TASK_46: the lily columns (cover from the glare)
			var cp := a.screen(Vector2(float(c[0]), float(c[1])))
			if a.d.get("hills", false):                  # L3-B: mud hills (cover), placeholder
				KitArt.put(self, "soil", cp + Vector2(0, 26) * a._k, 74.0 * a._k)
				KitArt.put(self, "ch01_items/hazards/boulder_b", cp + Vector2(-22, 8) * a._k, 132.0 * a._k, KitArt.tone(kit))
				KitArt.put(self, "boulder", cp + Vector2(40, 12) * a._k, 84.0 * a._k, KitArt.tone(kit), true)
				KitArt.put(self, "ui/v4/grass", cp + Vector2(-58, 14) * a._k, 40.0 * a._k)
				continue
			KitArt.stand(self, kit, "pillar", cp + Vector2(0, 8) * a._k, 176.0 * a._k)
		var secret: Dictionary = a.d.get("secret", {})
		if secret.has("lever"):                          # the drain lever by the pond
			var lv := a.screen(Vector2(secret.lever[0], secret.lever[1]))
			KitArt.along(self, kit, "stick", lv + Vector2(0, -12) * a._k, lv + Vector2(-34 if a._log_cool > 0.0 else 34, -84) * a._k, 20.0 * a._k)
			KitArt.stand(self, kit, "slab", lv + Vector2(0, 8) * a._k, 36.0 * a._k)
		if secret.has("pipe"):                           # L3-B: the clay pipe on the east hill
			var pp2 := a.screen(Vector2(secret.pipe[0], secret.pipe[1]))
			KitArt.stand(self, kit, "hollow", pp2 + Vector2(0, -60) * a._k, 50.0 * a._k)
			if a._log_cool > 6.0:
				for i in 5:
					KitArt.mid(self, "smoke", pp2 + Vector2(-40 - i * 26, -110 - 30 * sin(i * 0.8)) * a._k, (44 - i * 4) * a._k)
		if secret.has("log"):
			var lg := a.screen(Vector2(secret.log[0], secret.log[1]))
			KitArt.stand(self, kit, "log", lg + Vector2(0, 8) * a._k, 66.0 * a._k)
			var bk := a.screen(Vector2(secret.basket[0], secret.basket[1]))
			KitArt.mid(self, "nest", bk, 78 * a._k)
		var sec2: Dictionary = a.d.get("secret", {})
		if sec2.has("hang"):                                 # TASK_47 (L4-B): the root hanging over the middle (falls when shot)
			var hp2 := a.screen(Vector2(sec2.hang[0], sec2.hang[1]))
			var drop := 0.0 if a._log_cool <= 0.0 else 150.0
			KitArt.fill(self, "braid_up", Rect2(hp2 + Vector2(-26, -350 + drop * 0.5) * a._k, Vector2(52, 190 + drop * 0.5) * a._k))
			KitArt.mid(self, "root_foot", hp2 + Vector2(0, -160 + drop) * a._k, 46 * a._k)
		if not a.spore.is_empty():                           # TASK_47 (L4-B): the purple spore cloud (#7E4FB0), never white (H6)
			_cloud(a.spore.pos, float(a.spore.r), "spores", 0.8, t)
		if sec2.has("soft"):                                 # TASK_47 (L4-A): the soft earth patch (darker, crumbly)
			var sf := a.screen(Vector2(sec2.soft[0], sec2.soft[1]))
			var sr := float(sec2.get("r", 0.6)) * 150.0 * a._k
			KitArt.fill(self, "soil", Rect2(sf - Vector2(sr, sr * 0.42), Vector2(sr * 2.0, sr * 0.84)))
		for p in a.pillars:                                  # TASK_51: the horn pillars (broken: a stump that shines)
			var pp3 := a.screen(p.pos)
			if p.broken:
				draw_texture_rect(BowShot._soft_dot(), Rect2(pp3 - Vector2(110, 80) * a._k, Vector2(220, 160) * a._k), false, Color(0.95, 0.76, 0.42, 0.45))
				KitArt.put(self, "root_foot", pp3 + Vector2(0, 10) * a._k, 46.0 * a._k, Color(1.3, 1.1, 0.75))
			else:
				KitArt.put(self, "v3/l1_safe_nest_v3/10", pp3 + Vector2(0, 12) * a._k, 200.0 * a._k, Color(1.35, 1.12, 0.78), int(p.pos.x * 10.0) % 2 == 0)
		if a.chasm >= 0.0:                                   # Q166: the opening: ragged rocky edges, dark below
			var half := float(a.d.lullaby.chasm.half)
			var left := PackedVector2Array()
			var right := PackedVector2Array()
			for i in 13:
				var vv := Arena.H * i / 12.0
				left.append(a.screen(Vector2(a.chasm - half + 0.09 * sin(i * 2.3), vv)))
				right.append(a.screen(Vector2(a.chasm + half + 0.09 * sin(i * 3.1 + 1.0), vv)))
			var back := right.duplicate()
			back.reverse()
			draw_colored_polygon(left + back, Color("151a22"))        # (the dark below; its rim is painted rock)
			for edge in [left, right]:
				for q in edge:
					KitArt.stand(self, kit, "rock", q + Vector2(0, 12) * a._k, 30.0 * a._k)
			if a.bridged:                                    # Pilo's long warm body across it
				var bv := float(a.d.lullaby.chasm.v)
				var b0 := a.screen(Vector2(a.chasm - half - 0.15, bv))
				var b1 := a.screen(Vector2(a.chasm + half + 0.15, bv))
				KitArt.span(self, "root_log", b0, b1, 58.0 * a._k, Color(1.5, 0.82, 0.42))
				KitArt.mid(self, "art_pass/named/fox_face", b1 + Vector2(6, -24) * a._k, 64.0 * a._k)
		for kn in a.knots:                                   # Q166: the root shield's knots, and the roots up to it
			var kp := a.screen(kn)
			KitArt.span(self, "v3/long_branches_v4/00", kp, a.screen(a.boss.pos) + Vector2(0, -60) * a._k, 26.0 * a._k)
			KitArt.put(self, "root_foot", kp + Vector2(0, 14) * a._k, 58.0 * a._k)
			KitArt.put(self, "art_pass/named/sprout", kp + Vector2(0, -30) * a._k, 26.0 * a._k)
		for f in a.fawns:                                    # Q166: smoke-stricken fawns (placeholder), purple smoke round them
			var fp := a.screen(f.pos)
			KitArt.put(self, "art_pass/named/antlerion", fp + Vector2(0, 6) * a._k, 78.0 * a._k, Color(1.05, 0.86, 0.72), true)
			_cloud(f.pos, 0.36, "smoke_low", 0.75, t)
		if a.in_lullaby():                                   # the three notes: a ring that closes on the beat
			var period := a.beat_len()
			var close := 1.0 - fposmod(a.beat_t, period) / period
			for i in a.notes.size():
				var on := a.note_on(i)
				_oval(a.notes[i], 0.5, Color(0.94, 0.63, 0.23, 0.5) if on else Color(0.42, 0.34, 0.55, 0.35), 0.0)
				_oval(a.notes[i], 0.5 + 0.45 * close, Color(1.0, 0.82, 0.48, 0.06), 1.0)
				var np := a.screen(a.notes[i]) + Vector2(0, -20) * a._k
				KitArt.mid(self, "ui/v4/gl_music", np + Vector2(0, -10) * a._k, 46.0 * a._k)
				for n in i + 1:                              # one, two or three stars: which note it is
					KitArt.mid(self, "spark", np + Vector2((n - i * 0.5) * 20.0, 22.0) * a._k, 24.0 * a._k)
		if not a.mist.is_empty():                            # Murk mist (#5B3F7A): it hides what lies under it
			for sp2 in a.mist.spots:
				var cleared := false
				for p in a.pillars:
					cleared = cleared or (p.broken and (p.pos as Vector2).distance_to(sp2) < 1.6)
				if not cleared:
					_cloud(sp2, float(a.mist.r), "spores", 0.9, t)
		# telegraphs: where it will hit, filling as the moment comes
		if String(a.boss.state) == "tele":
			var at: Dictionary = a.boss.attack
			var k := clampf(1.0 - float(a.boss.t) / maxf(float(a.d.get("tele_floor", 0.7)), float(at.tele)), 0.0, 1.0)
			var col := Color(1.0, 0.35, 0.2, 0.22 + 0.34 * k)
			match String(at.shape):
				"line":
					var x0 := float(a.boss.pos.x)
					var x1: float = Arena.W if float(at.dir) > 0.0 else 0.0
					var r := float(at.row)
					var hw := float(at.get("w", 0.55))
					if at.has("len"):                            # TASK_46: the drawn strip is the real one (length, both sides)
						x1 = clampf(x0 + float(at.dir) * float(at.len), 0.0, Arena.W)
						if at.get("both", false):
							x0 = clampf(float(a.boss.pos.x) - float(at.len), 0.0, Arena.W)
							x1 = clampf(float(a.boss.pos.x) + float(at.len), 0.0, Arena.W)
					else:
						hw = 0.55
					_strip(Vector2(x0, r), Vector2(x1, r), hw, col, k, bool(at.get("both", false)), t)
				"radius":
					_oval(a.boss.pos, float(at.r), col, k)
				"circles":
					var spots: Array = at.spots
					if at.get("seq", false):
						_oval(spots[a.slam_i], float(at.r), col, k)
						for i in range(a.slam_i + 1, spots.size()):
							_oval(spots[i], float(at.r), Color(col, 0.1), 0.05)
					else:
						for c in spots:
							_oval(c, float(at.r), col, k)
				"cone":
					var pts := PackedVector2Array([a.screen(a.boss.pos)])
					var half := float(at.get("half", 0.55))
					for i in 9:
						var an := float(at.angle) - half + 2.0 * half * i / 8.0
						pts.append(a.screen((a.boss.pos as Vector2) + Vector2.from_angle(an) * float(at.get("len", 4.5))))
					draw_colored_polygon(pts, col)
					for i in 3:
						var an2 := float(at.angle) + half * 0.62 * (i - 1)
						_arrows(a.boss.pos, (a.boss.pos as Vector2) + Vector2.from_angle(an2) * float(at.get("len", 4.5)), k, t)
				"glow":                                  # the lantern swells and hums (amber, never white: H6)
					var bp := a.screen(a.boss.pos) + Vector2(0, -150) * a._k
					var gc := Color(String(a.d.get("glow_color", "ffb84a")))     # (L3-B Murk: purple #7E4FB0)
					draw_texture_rect(BowShot._soft_dot(), Rect2(bp - Vector2(120, 120) * a._k * (0.5 + k), Vector2(240, 240) * a._k * (0.5 + k)), false, Color(gc, 0.35 + 0.4 * k))
				"leap":
					_oval(at.spots[0], float(at.r), Color(0.05, 0.1, 0.12, 0.3 + 0.4 * k), k)
				"mist":
					for sp3 in at.spots:
						_oval(sp3, float(at.r), Color(0.36, 0.25, 0.48, 0.15 + 0.3 * k), k)
				"spore":
					_oval(at.spots[0], float(at.r), Color(0.49, 0.31, 0.69, 0.18 + 0.3 * k), k)
				"cracks":
					for an in at.angles:
						var f: Vector2 = at.from
						_strip(f, f + Vector2.from_angle(float(an)) * float(at.get("len", 4.5)), float(at.get("w", 0.35)), col, k, false, t)
				"rhythm":                                # TASK_47: the raised roots glow one by one (the notes), amber
					var cols: Array = a.d.get("columns", [])
					for i in cols.size():
						var on := k * cols.size() > i
						_oval(Vector2(cols[i][0], cols[i][1]), 0.5, Color(1.0, 0.82, 0.48, 0.55 if on else 0.08), k)
				"reflect":
					var rc := a.screen(a.boss.pos) + Vector2(float(a.boss.face) * 100.0, -110.0) * a._k
					KitArt.fill(self, "swirl", Rect2(rc - Vector2(44, 110) * a._k, Vector2(88, 220) * a._k), Color(0.55, 0.85, 1.25, 0.5 + 0.5 * k))
		for p in a.heals:                                # a heart lies on the floor: taken only when hurt
			var at2 := a.screen(p.pos) + Vector2(0, -14.0 - 5.0 * sin(float(p.t) * 4.0)) * a._k
			draw_texture_rect(BowShot._soft_dot(), Rect2(at2 - Vector2(40, 40) * a._k, Vector2(80, 80) * a._k), false, Color(1.0, 0.45, 0.55, 0.5))
			KitArt.heart(self, at2, 46.0 * a._k, 2)
		if float(a.boss.get("flash", 0.0)) > 0.0:
			draw_texture_rect(BowShot._soft_dot(), Rect2(a.screen(a.boss.pos) - Vector2(190, 260) * a._k, Vector2(380, 380) * a._k), false, Color(1.0, 0.92, 0.55, float(a.boss.flash)))
		if a.giant_t > 0.6:                                  # Pilo's body is the bridge up to the antler
			var from := a.screen(a.companion().pos) + Vector2(20, -120) * a._k
			var to := a.screen(a.boss.pos) + Vector2(0, -250) * a._k
			var reach := clampf((a.giant_t - 0.6) / 1.4, 0.0, 1.0)
			var tip := from.lerp(to, reach)
			KitArt.span(self, "root_log", from, tip, 46.0 * a._k, Color(1.5, 0.82, 0.42))
			if reach >= 1.0:                                 # the amber heart is free
				var hp3 := to + Vector2(0, -60.0 - 30.0 * sin(a.giant_t * 3.0)) * a._k
				draw_texture_rect(BowShot._soft_dot(), Rect2(hp3 - Vector2(90, 90) * a._k, Vector2(180, 180) * a._k), false, Color(0.94, 0.63, 0.23, 0.8))
				KitArt.mid(self, "heart", hp3, 62.0 * a._k, Color(1.0, 1.0, 0.7))
		for m in a.members:
			_shadow(a.screen(m.pos), 46.0)
		_shadow(a.screen(a.boss.pos), 120.0)

	func _log(at: Vector2, s: float) -> void:
		var k := a._k * s
		KitArt.stand(self, "old" if String(a.d.get("era", "old")) == "old" else "new", "log", at + Vector2(0, 8) * k, 66.0 * k)

	func _shadow(at: Vector2, w: float) -> void:
		draw_texture_rect(BowShot._soft_dot(), Rect2(at - Vector2(w, w * 0.28) * a._k, Vector2(w, w * 0.28) * 2.0 * a._k), false, Color(0.02, 0.04, 0.03, 0.55))

	## the mark on the ground: a soft light over exactly the place that is hit, a painted ring at its rim, a second one that closes
	func _oval(c: Vector2, r: float, col: Color, k: float) -> void:
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		var ring := PackedVector2Array()
		var ring2 := PackedVector2Array()
		var ruv := PackedVector2Array()
		for i in 28:
			var v := Vector2.from_angle(TAU * i / 28.0)
			pts.append(a.screen(c + v * r))
			uv.append(Vector2(0.5, 0.5) + v * 0.3)
			ring.append(a.screen(c + v * r * 1.06))
			ring2.append(a.screen(c + v * r * maxf(0.12, k)))
			ruv.append(Vector2(0.5, 0.5) + v * 0.5)
		draw_colored_polygon(pts, Color(col, minf(1.0, col.a * 1.35)), uv, BowShot._soft_dot())
		draw_colored_polygon(ring, Color(col.r * 0.6 + 0.4, col.g * 0.7 + 0.3, col.b * 0.8 + 0.2, minf(0.7, 0.25 + col.a * 0.7)), ruv, KitArt.pic("swirl"))
		if k > 0.0 and k < 1.0:
			draw_colored_polygon(ring2, Color(1.0, 0.82, 0.5, 0.9), ruv, KitArt.pic("ring"))

	## smoke or spores lying over a place
	func _cloud(c: Vector2, r: float, name: String, al: float, t: float) -> void:
		for i in 5:
			var v := Vector2.from_angle(TAU * i / 5.0 + 0.4) * r * (0.55 if i > 0 else 0.0)
			KitArt.mid(self, name, a.screen(c + v) + Vector2(sin(t * 0.9 + i * 2.0) * 8.0, -14.0) * a._k, r * 150.0 * a._k, Color(1, 1, 1, al), 0.0, i % 2 == 0)

	## a strip that will be hit: soft at both long sides, painted arrows run along it
	func _strip(p: Vector2, q: Vector2, hw: float, col: Color, k: float, both: bool, t: float) -> void:
		var n := (q - p).normalized().orthogonal() * hw
		var no := Color(col, col.a * 0.35)
		for s in [-1.0, 1.0]:
			draw_polygon(PackedVector2Array([a.screen(p), a.screen(q), a.screen(q + n * s), a.screen(p + n * s)]), PackedColorArray([col, col, no, no]))
		if both:
			_arrows(p.lerp(q, 0.5), p, k, t)
			_arrows(p.lerp(q, 0.5), q, k, t)
		else:
			_arrows(p, q, k, t)

	func _arrows(p: Vector2, q: Vector2, k: float, t: float) -> void:
		var n := maxi(1, int(p.distance_to(q) / 0.9))
		var turn := (a.screen(q) - a.screen(p)).angle()
		for i in n:
			var u := (i + fmod(t * 1.6, 1.0)) / n
			KitArt.mid(self, "arrow_right", a.screen(p.lerp(q, u)), 34.0 * a._k, Color(1.0, 0.62, 0.45, (0.35 + 0.6 * k) * minf(1.0, 5.0 * minf(u, 1.0 - u))), turn)


## the words, bars, hearts, chain icons and buttons
class Front extends Node2D:
	var a: Arena
	const CHAIN_PIC := {"shield": "ui/v4/i_friends", "spark": "spark", "hammer": "hammer", "tool": "gear", "aim": "ui/v4/i_bow", "plank": "ch01_items/hazards/plank", "rope": "v3/vines_v3/12",
		"bind": "lattice", "hook": "hook", "song": "ui/v4/gl_music", "flash": "ui/v4/i_star", "jump": "arrow_up", "tramp": "cap_red", "horn": "v3/l1_safe_nest_v3/10"}

	func _ready() -> void:
		z_index = 50

	var _faced := false

	static func face(on: Node, who: String, at: Vector2, k: float) -> void:
		var rig: Node2D
		if who == "arsam":
			rig = ArsamRig.new()
			(rig as ArsamRig).set_base_scale(170.0 / 750.0)
		elif who == "grandfather":
			rig = GrandfatherRig.new()
			(rig as GrandfatherRig).build("grandfather_v6")
			(rig as GrandfatherRig).set_base_scale(170.0 / 778.0)
		else:
			rig = BlankRig.make(who)
			(rig as BlankRig).scale *= 170.0 / (rig as BlankRig).height
			(rig as BlankRig).tick(0.05)
		var window := Control.new()
		window.clip_contents = true
		window.mouse_filter = Control.MOUSE_FILTER_IGNORE
		window.size = Vector2(50, 52) * k
		window.position = at + Vector2(10, 9) * k
		on.add_child(window)
		rig.position = Vector2(25, 170) * k
		rig.scale *= k
		window.add_child(rig)

	func _process(_delta: float) -> void:
		if not _faced and a.members.size() > 2:          # the faces of the hero and of the helper, painted (head and chest in the ring)
			_faced = true
			face(self, String(a.members[0].who), Vector2(24, 14) * a._k, a._k)
			face(self, String(a.members[2].who), a.button_rect("helper").position, a._k)
		queue_redraw()

	func _t(at: Vector2, value: String, size: int, color := Color("fff6dc")) -> void:
		V6.text(self, at, value, size, color)

	func _draw() -> void:
		if a.blind > 0.0:                                 # TASK_46 (H6): the glare: dark edges with a teal rim, never a white flash
			var v := a._view
			var al := clampf(a.blind / 0.6, 0.0, 1.0)
			for i in 14:
				var e := Vector2(0.5, 0.5) + Vector2.from_angle(TAU * i / 14.0) * Vector2(0.62, 0.66)
				var rr := 330.0 * a._k
				draw_texture_rect(BowShot._soft_dot(), Rect2(e * v - Vector2(rr, rr), Vector2(rr, rr) * 2.0), false, Color(0.04, 0.09, 0.1, 0.85 * al))
		if a.dark_t > 0.0:                                # TASK_46 (L3-B): the dark: only the purple lantern and its bubbles show (no white)
			var vv := a._view
			draw_rect(Rect2(Vector2.ZERO, vv), Color(0.03, 0.05, 0.08, 0.88 * clampf(a.dark_t / 0.4, 0.0, 1.0)))
			var lp := a.screen(a.boss.pos) + Vector2(0, -150) * a._k
			draw_texture_rect(BowShot._soft_dot(), Rect2(lp - Vector2(60, 60) * a._k, Vector2(120, 120) * a._k), false, Color(String(a.d.get("glow_color", "7e4fb0"))))
			for i in 4:
				var bt := fmod(a.dark_t * 1.3 + i * 0.25, 1.0)
				KitArt.mid(self, "v3/smoke_fish_fx_v3/05", lp + Vector2(sin(i * 2.1) * 40.0, 60.0 - 140.0 * bt) * a._k, (18.0 + 8.0 * i) * a._k, Color(1, 1, 1, 1.0 - bt))
		var k := a._k
		var v := a._view
		if a.fall_t > 0.0:
			var to := a.screen(a.boss.pos) + Vector2(0, -150 * k)
			var f := clampf((1.4 - a.fall_t) / 0.35, 0.0, 1.0)
			var at5 := Vector2(to.x, lerpf(186.0 * k, to.y, f * f))
			KitArt.stand(self, "new", "log", at5, 96.0 * k, Color(1, 1, 1, minf(1.0, a.fall_t * 2.0)))
		var bar := Rect2(v.x * 0.5 - 260 * k, 26 * k, 520 * k, 26 * k)
		var ft := KitArt.pic("ui/v4/f_bar_fill")
		KitArt.plate(self, Rect2(bar.position - Vector2(64, 25) * k, bar.size + Vector2(128, 50) * k), "ui/v4/f_bar")
		draw_texture_rect_region(ft, Rect2(bar.position, Vector2(bar.size.x * float(a.boss.hp) / 100.0, bar.size.y)), Rect2(90, 20, 130, 45), Color(1.0, 0.42, 0.3))
		_t(Vector2(v.x * 0.5, 80 * k), Strings.t(String(a.d.boss.name)), int(26 * k), Color("ffe9a8"))
		# the chain: the icons of the roles in their order (the next one lit)
		var chain: Array = a.d.chain
		for i in chain.size():
			var c := Vector2(v.x * 0.5 + (i - (chain.size() - 1) * 0.5) * 96.0 * k, 118 * k)
			var lit: bool = i == a.chain_i and a.window_t <= 0.0 and not a.resting() and not a.gated()
			var done: bool = i < a.chain_i or a.window_t > 0.0
			KitArt.knob(self, "b_orange" if done else ("b_green" if lit else "b_blue"), c, (27.0 + 2.0 * sin(Time.get_ticks_msec() * 0.006) if lit else 21.0) * k,
				String(CHAIN_PIC.get(String(chain[i].icon), "ui/v4/i_star")), Color.WHITE if done or lit else Color(0.6, 0.62, 0.7), 1.2)
			_t(c + Vector2(0, 42 * k), Strings.t("chain_" + String(chain[i].icon)), int(17 * k), Color("fff6dc") if done or lit else Color("b8b4a4"))
		if a.in_lullaby():                                   # three notes of this lullaby, three lullabies
			for i in 3:
				KitArt.mid(self, "ui/v4/gl_music", Vector2(v.x * 0.5 + (i - 1) * 56.0 * k, 118 * k), 42.0 * k, Color.WHITE if i < a.song_step * 3 / int(a.d.lullaby.get("steps", 3)) else Color(0.4, 0.42, 0.5))
				KitArt.mid(self, "ui/v4/i_star", Vector2(v.x * 0.5 + (i - 1) * 34.0 * k, 158 * k), 26.0 * k, Color.WHITE if i < a.lullabies else Color(0.35, 0.37, 0.45))
		if a.window_t > 0.0:
			_t(Vector2(v.x * 0.5, 188 * k), Strings.t("arena_window"), int(28 * k), Color("9fe6c8"))
		# portraits and hearts (rule 20): every member 3
		for i in a.members.size():
			var m: Dictionary = a.members[i]
			var at := Vector2(24, 14 + i * 78) * k
			if i > 0:
				at = a.button_rect("companion" if i == 1 else "helper").position
			if i != 1 and i != 3:
				KitArt.knob(self, "b_teal" if i == 2 else "b_orange", at + Vector2(35, 35) * k, 34 * k, "", Color.WHITE if not m.downed else Color(0.45, 0.45, 0.5))
				if i == 2 and m.cool > 0.0:
					KitArt.progress(self, at + Vector2(35, 35) * k, 42 * k, 1.0 - clampf(m.cool / 10.0, 0.0, 1.0))
			var hx := 138.0 * k
			var hy := (30.0 + i * 32.0) * k
			KitArt.mid(self, ["ui/v4/i_hero", "paw", "ui/v4/i_friends", "ui/v4/i_friends"][mini(i, 3)], Vector2(110.0 * k, hy), 27 * k)      # whose row it is
			for h in ceili(int(m.max) / 2.0):
				KitArt.heart(self, Vector2(hx + h * 33.0 * k, hy), 31 * k, int(m.hp) - h * 2)
			if m.downed and i > 0:
				_t(a.screen(m.pos) + Vector2(0, -130 * k), Strings.t("arena_revive"), int(20 * k), Color("ffd27a"))
		for n in ["attack", "dodge", "special", "companion"]:
			var r := a.button_rect(n)
			var c := r.get_center()
			var ready_now := true
			if n == "special":
				ready_now = a.special >= 1.0
			elif n == "dodge":
				ready_now = a.dodge_cool <= 0.0
			elif n == "companion":
				ready_now = a.companion().cool <= 0.0
			var pic: Array = {"attack": ["b_red", "ui/v4/i_bow" if String(a.members[0].who) == "arsam" else "hammer"], "dodge": ["b_teal", "wind"], "special": ["b_purple", "ui/v4/i_star"], "companion": ["b_orange", "paw"]}[n]
			KitArt.knob(self, String(pic[0]), c, r.size.x * 0.5, String(pic[1]), Color.WHITE if ready_now else Color(0.55, 0.55, 0.6))
			if n == "special" and a.special < 1.0:
				KitArt.progress(self, c, r.size.x * 0.5 + 8 * k, a.special)
			_t(c + Vector2(0, r.size.y * 0.5 + 4 * k), Strings.t("btn_bridge" if n == "companion" and a.chasm >= 0.0 and not a.bridged else ("order_stay" if n == "companion" and a.in_lullaby() else "btn_" + n)), int(20 * k))
		if a.swap_t > 0.0:                                  # TASK_49: ✦ call the other companion (between the phases)
			var sr := a.button_rect("swap")
			KitArt.knob(self, "b_green", sr.get_center(), sr.size.x * 0.5, "ui/v4/i_friends")
			KitArt.progress(self, sr.get_center(), sr.size.x * 0.5 + 8 * k, a.swap_t / float(a.d.get("swap_secs", 6.0)))
		var stick := Vector2(150 * k, v.y - 140 * k)
		KitArt.mid(self, "ui/v4/g_ring", stick, 156 * k, Color(1, 1, 1, 0.8))
		KitArt.mid(self, "ui/v4/b_blue", stick + a.move.limit_length(1.0) * 40.0 * k, 84 * k, Color(1, 1, 1, 0.95))
		for s in a.shots:
			var p := a.screen(s.pos) + Vector2(0, -80 * k)
			var back := bool(s.get("back_to_hero", false))
			KitArt.mid(self, "bow/arrow", p, 13.0 * k, Color(1.0, 0.6, 0.5) if back else Color.WHITE, (s.vel as Vector2).angle())
		if a._say_t > 0.0 and a._said != "":
			var w := GameFont.font("title").get_string_size(a._said, HORIZONTAL_ALIGNMENT_LEFT, -1, int(26 * k)).x + 40 * k
			KitArt.plate(self, Rect2((v.x - w) * 0.5 - 26 * k, 200 * k, w + 52 * k, 62 * k))
			_t(Vector2(v.x * 0.5, 240 * k), a._said, int(26 * k), Color("ffe9a8"))
