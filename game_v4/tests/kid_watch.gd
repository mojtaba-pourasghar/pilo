extends Node
## Step 132 (Q180): looks at EVERY frame of a robot's way through a part (KID_WATCH=1 with any level robot; tests/kid_clarity_check.sh and
## tests/companion_follow_check.sh run them all). Kid clarity: at most one line of speech and one label, no text over 8 words, the goal in
## the picture or its arrow on the screen, none of the technical signs. Animals: beside the hero from start to end, no sliding away, never
## put somewhere in sight, never in the air without a jump, never played by the player.

const WORDS := 8

var level: Node2D
var n := 0
var bubbles := 0                  ## frames with more than one
var tags := 0
var no_goal := 0
var most_no_goal := 0
var long := {}
var said := {}
var hidden := 0                   ## frames in which an animal is not there
var far := 0                      ## frames far from a calm hero
var far_at := {}
var floats := 0
var float_at := {}
var played := 0
var _ng := 0
var _calm := 0.0
var _float := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000


static func count(t: String) -> int:
	var c := 0
	for w in t.replace("\n", " ").split(" ", false):
		var letters := false
		for i in w.length():
			var u := w.unicode_at(i)
			letters = letters or (u >= 0x620 and u <= 0x64A) or (u >= 0x66E and u <= 0x6D3) or (u >= 0x6F0 and u <= 0x6F9) or (u >= 65 and u <= 122)
		if letters:
			c += 1
	return c


func _text(t: String) -> void:
	said[t] = true
	if count(t) > WORDS:
		long[t] = count(t)


func _process(delta: float) -> void:
	if level == null or not is_instance_valid(level) or level.hero == null or get_tree().paused or bool(level._finished) or not level.v6.has_meta("hud"):
		return
	var hud: Node = level.v6.get_meta("hud")
	n += 1
	# speech
	var b := 0
	if hud.words() != "":
		b += 1
		_text(hud.words())
	if is_instance_valid(level._last_banner) and level._last_banner.visible:
		b += 1
		_text(level._last_banner.text)
	for c in [level.companion, level.second]:
		if c != null and is_instance_valid(c) and c.get("_bubble") != null and (c._bubble as CanvasItem).visible:
			b += 1
	if b > 1:
		bubbles += 1
	# labels (of the frame that was drawn last)
	if int(V6.drawn[0]) >= Engine.get_process_frames() - 1:
		if (V6.drawn[1] as Array).size() > 1:
			tags += 1
		for t in V6.drawn[1]:
			_text(String(t))
	# the goal
	if not level.v6.goal().is_empty() and hud.mark == "" and not level.hero.frozen:
		_ng += 1
		no_goal += 1
		most_no_goal = maxi(most_no_goal, _ng)
	else:
		_ng = 0
	# the animals
	var pc: PartyCall = level.v6.party
	if pc.is_switched() and PalWork.ANIMALS.has(pc.actor_id()):
		played += 1
	var h: HeroBody = level.hero
	_calm = _calm + delta if h.velocity.length() < 40.0 and pc.pal.at_work.is_empty() and not h.frozen else 0.0
	for c in pc.pal.pals():
		if not c.visible or c._rig == null or not c._rig.visible or c.modulate.a < 0.9:
			hidden += 1
		if _calm > 3.0 and c.global_position.distance_to(h.global_position) > c.lag + 160.0:
			far += 1
			far_at["%d,%d<-%d,%d" % [int(h.global_position.x / 50) * 50, int(h.global_position.y / 50) * 50, int(c.global_position.x / 50) * 50, int(c.global_position.y / 50) * 50]] = c.follow.phase + ":" + c.follow.mode
		var up: float = level.floor_below(c.global_position.x, c.global_position.y - 40.0) - c.global_position.y
		var fl: float = float(_float.get(c, 0.0)) + delta if c.follow.mode == "ground" and absf(up) > 34.0 and not c.follow._riding else 0.0
		_float[c] = fl
		if fl > 0.6:
			floats += 1
			float_at["%d,%d" % [int(c.global_position.x / 50) * 50, int(c.global_position.y / 50) * 50]] = int(up)


func report(ok: Callable) -> void:
	if n == 0 or not is_instance_valid(level):
		return
	var id := String(level.level_id)
	var pc: PartyCall = level.v6.party
	print("--- kid_clarity %s: %d frames, %d different texts" % [id, n, said.size()])
	ok.call(bubbles == 0, "%s: never more than one line of speech (%d frames)" % [id, bubbles])
	ok.call(tags == 0, "%s: never more than one label (%d frames)" % [id, tags])
	ok.call(long.is_empty(), "%s: no text over %d words %s" % [id, WORDS, long])
	ok.call(most_no_goal <= 6, "%s: the goal is in the picture or its arrow is on the screen (%d frames without, longest %d)" % [id, no_goal, most_no_goal])
	print("--- companion_follow %s" % id)
	var pals := pc.pal.pals()
	ok.call(not pals.is_empty(), "%s: the animal is there (%s)" % [id, pals.map(func(c): return String(c.kind_id))])
	ok.call(hidden == 0, "%s: from start to end, never out of the scene (%d frames)" % [id, hidden])
	ok.call(pals.size() <= 2, "%s: at most Pilo and one animal" % id)
	ok.call(played == 0, "%s: no switch to an animal" % id)
	var seen := 0
	var w := 0
	for c in pals:
		seen += c.follow.seen_warps
		w += c.follow.warps
	ok.call(seen == 0, "%s: never put somewhere in sight (%d of %d)" % [id, seen, w])
	ok.call(far == 0, "%s: beside the hero when he stands (%d frames) %s" % [id, far, far_at])
	ok.call(floats <= 12, "%s: on the ground, not over it (%d frames) %s" % [id, floats, float_at])
	print("    animals' jobs done: %d, retry at most %.1f s, guide steps %s" % [pc.pal.done_n, float(level.kid_retry), level.v6.get_meta("hud").guide.shown])
	if float(level.kid_retry) > 0.0:
		ok.call(float(level.kid_retry) < 2.0, "%s: a retry in under 2 s (%.1f)" % [id, float(level.kid_retry)])
