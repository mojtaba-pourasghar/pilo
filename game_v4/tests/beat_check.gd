extends "res://tests/v6_base.gd"
## TASK_47 (OB42): the data-driven rhythm platform (bpm, pattern, phase) on the level's one clock; the half-beat telegraph;
## the wedge pins it (Q143); the deed "slow_by" makes it 20 % slower (L4-B). L4 / L7 / L8 use the same prop.
##   godot --headless --path . --fixed-fps 60 -s res://tests/beat_check.gd


func run() -> void:
	await load_level("ch01_l3_a")
	var b = V6.make({"type": "v6_beat", "x": 900.0, "y": 500.0, "x0": 900.0, "x1": 1100.0, "bpm": 90.0, "pattern": "10", "wedge": "beat_wedged"}, level)
	level.add_child(b)
	await frames(3)
	# 1) the pattern: out on the even beats, in on the odd ones
	var seen := {}
	for i in 240:
		await frames(1)
		var n: Vector2 = b.now()
		seen[b.solid] = true
		if n.y > 0.1 and n.y < 0.9:
			ok_once(b.solid == b.out_at(n.x), "the platform follows its pattern (beat %d: %s)" % [n.x, "out" if b.solid else "in"])
	ok(seen.has(true) and seen.has(false), "it was both out and in")
	# 2) the bpm: 90 beats a minute, "10" = a change every beat -> about 6 changes in 4 s
	var f0: int = b.flips
	await secs(4.0)
	ok(absi(b.flips - f0 - 6) <= 1, "90 BPM: %d changes in 4 s (6 expected)" % (b.flips - f0))
	# 3) the telegraph: in the half beat before a change it pulses
	ok(b.changing(), "with \"10\" every beat is a change (the drum and the amber pulse come half a beat early)")
	var b2 = V6.make({"type": "v6_beat", "x": 1300.0, "y": 500.0, "x0": 1300.0, "x1": 1500.0, "bpm": 90.0, "pattern": "1100"}, level)
	level.add_child(b2)
	await frames(2)
	var tele := 0
	var quiet := 0
	for i in 200:
		await frames(1)
		if b2.changing():
			tele += 1
		else:
			quiet += 1
	ok(tele > 0 and quiet > 0, "with \"1100\" only the beats before a change telegraph (%d / %d frames)" % [tele, quiet])
	# 4) the wedge pins it out
	st().set_flag("beat_wedged")
	await secs(2.0)
	f0 = b.flips
	var all_out := true
	for i in 120:
		await frames(1)
		all_out = all_out and b.solid
	ok(all_out and b.flips == f0, "wedged: it stays out and does not change")
	# 5) the slow deed: 0.8 x the beat
	var b3 = V6.make({"type": "v6_beat", "x": 1700.0, "y": 500.0, "x0": 1700.0, "x1": 1900.0, "bpm": 90.0, "pattern": "10", "slow_by": "test_slow_deed"}, level)
	level.add_child(b3)
	Deeds.set_done("test_slow_deed")
	await frames(2)
	ok(is_equal_approx(b3.slow(), 0.8), "with its deed the beat is 20 % slower")
	f0 = b3.flips
	await secs(5.0)
	ok(absi(b3.flips - f0 - 6) <= 1, "slowed: %d changes in 5 s (6 expected at 72 BPM)" % (b3.flips - f0))
	# 6) the hero stands on it when it is out and falls through when in
	var b4 = V6.make({"type": "v6_beat", "x": 600.0, "y": 300.0, "x0": 600.0, "x1": 900.0, "bpm": 30.0, "pattern": "10"}, level)
	level.add_child(b4)
	await frames(2)
	while not (b4.solid and b4.out_at(b4.now().x) and b4.now().y > 0.05 and b4.now().y < 0.3):
		await frames(1)
	var a: HeroBody = level.v6.actor()
	a.global_position = Vector2(750.0, 280.0)
	a.velocity = Vector2.ZERO
	await secs(0.7)
	ok(a.is_on_floor() and absf(a.global_position.y - 300.0) < 30.0, "out: the hero stands on it (y %d)" % a.global_position.y)
	while b4.solid:
		await frames(1)
	await secs(0.5)
	ok(a.global_position.y > 360.0, "in: he drops through (y %d)" % a.global_position.y)
	Deeds.clear()


var _once := {}
func ok_once(cond: bool, what: String) -> void:
	var k := what.get_slice("(", 0)
	if not cond:
		ok(false, what)
		_once[k] = true
	elif not _once.has(k):
		_once[k] = true
		ok(true, what)


func st():
	return level.v6
