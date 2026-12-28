extends "res://tests/v6_base.gd"
## Q172 row 4 / Q174 / Q179: the heroes (as a level builds them) and the called companions walk with their feet on the ground. For each: the lower
## sole never sinks or floats, the legs take turns, the foot that stands stays on its spot of ground while the body goes on, and he stands
## still when he stops. -- --shots=<dir>: pictures of the steps.

const HEROES := ["arsam", "grandfather"]


func run() -> void:
	for who in HEROES + ["tamrel", "fenwyl", "quorin", "dravo", "kimar", "perin", "zago", "tasho"]:
		var hero := HEROES.has(who)
		var r: Node2D
		var paint: PartRig
		if hero:
			var old: bool = who == "grandfather"
			paint = GrandfatherRig.new() if old else ArsamRig.new()
			paint.build("grandfather_v6" if old else "arsam")
			paint.call("set_base_scale", HeroView.HERO_SCALE * (HeroView.GF_TALL if old else 1.0))
			paint.gait = true
			paint.set("on_floor", true)
			r = paint
		else:
			r = BlankRig.make(who)
			paint = (r as BlankRig).paint
		root.add_child(r)
		for speed in [0.0, 60.0, 150.0, 300.0, 480.0, 560.0]:
			var low: Array = []
			var stride := 0.0
			var turns := 0
			var ahead := 0.0
			var slide := 0.0
			var planted := 0
			var air := 0
			var last := {}
			for i in 200:
				if hero:
					paint.set("vel", Vector2(speed, 0))
				else:
					(r as BlankRig).pose = "idle" if speed == 0.0 else ("run" if speed > 300.0 else "walk")
					(r as BlankRig).tick(1.0 / 60.0, speed)
				await process_frame
				if i < 40:
					continue
				var n := sole(paint, "n") - r.global_position
				var f := sole(paint, "f") - r.global_position
				low.append(maxf(n.y, f.y))
				stride = maxf(stride, absf(n.x - f.x))
				if signf(n.x - f.x) != ahead and absf(n.x - f.x) > 4.0:
					ahead = signf(n.x - f.x)
					turns += 1
				for s in ["n", "f"]:                                 # every foot that is on the ground: how fast it goes over the ground
					var at: Vector2 = tread(paint, s) - r.global_position
					var down := at.y > -1.6
					if down and last.has(s):
						slide += absf((at.x - float(last[s])) * 60.0 + speed)
						planted += 1
					if down:
						last[s] = at.x
					else:
						last.erase(s)
				if n.y < -1.6 and f.y < -1.6:
					air += 1
			low.sort()
			var mid: float = low[low.size() / 2]
			slide /= maxf(planted, 1.0)
			ok(low[-1] < 6.0 and low[0] > -22.0, "%s at %d px/s: the lower sole between %.1f and %.1f px (middle %.1f)" % [who, speed, low[0], low[-1], mid])
			if speed == 0.0:
				ok(stride < 40.0 and slide < 6.0, "%s stands still" % who)
			else:
				ok(turns >= 4 and stride > (24.0 if speed > 100.0 else 10.0) and planted > 30 and slide < maxf(speed * 0.12, 12.0),
						 "%s: legs take turns (%d), stride %.0f px; the standing foot slips %.0f px/s of %d (%d looks, %d in the air)" % [who, turns, stride, slide, speed, planted, air])
		r.queue_free()


## the middle of a boot's sole (the point the rig rests on the ground)
func tread(rig: PartRig, side: String) -> Vector2:
	var b := "boot_" + side
	return (rig.bones[b] as Node2D).to_global(rig.gait_sole * (rig.scales[b] as Vector2) - (rig.pivots[b] as Vector2))


## the lowest point of a boot's picture, in the world
func sole(rig: PartRig, side: String) -> Vector2:
	var b := rig.bones["boot_" + side] as Node2D
	var p: Dictionary = rig.data.parts["boot_" + side]
	var k := float(p.get("scale", 1.0))
	var best := Vector2(0, -1e9)
	for x in [0.15, 0.5, 0.85]:
		var q := b.to_global(Vector2(float(p.size[0]) * float(x) - float(p.pivot[0]), float(p.size[1]) - float(p.pivot[1])) * k)
		if q.y > best.y:
			best = q
	return best
