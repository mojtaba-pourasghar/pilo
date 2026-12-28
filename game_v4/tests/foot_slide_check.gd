extends "res://tests/v6_base.gd"
## Q172 row 4 / Q174: the called companions walk with their feet on the ground. For each: the lowest point of the two soles never sinks
## or floats more than a few px at a walk and a run, the legs take turns, the body breathes at rest, and it stands still when it stops.


func run() -> void:
	for who in ["tamrel", "fenwyl", "quorin", "dravo", "kimar", "perin", "zago", "tasho", "grandfather_v6"]:
		var r: Node2D
		var paint: PartRig
		if who == "grandfather_v6":
			paint = GrandfatherRig.new()
			paint.build(who)
			paint.call("set_base_scale", 0.226)
			paint.scale = Vector2.ONE * 0.226
			paint.set("on_floor", true)
			r = paint
		else:
			r = BlankRig.make(who)
			paint = (r as BlankRig).paint
		root.add_child(r)
		for speed in [0.0, 150.0, 480.0]:
			var low: Array = []
			var stride := 0.0
			var turns := 0
			var ahead := 0.0
			var slide := 0.0
			var planted := 0
			var last := {}
			for i in 200:
				if r is BlankRig:
					(r as BlankRig).pose = "idle" if speed == 0.0 else ("run" if speed > 300.0 else "walk")
					(r as BlankRig).tick(1.0 / 60.0, speed)
				else:
					paint.set("vel", Vector2(speed, 0))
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
				var foot := "n" if n.y > f.y else "f"            # the foot on the ground: how fast it goes over the ground
				var at: Vector2 = (paint.bones["boot_" + foot] as Node2D).global_position - r.global_position      # (the ankle)
				if last.has(foot) and last.on == foot:
					slide += absf((at.x - float(last[foot])) * 60.0 + speed)
					planted += 1
				last = {"on": foot, foot: at.x}
			low.sort()
			var spread: float = low[-6] - low[5]
			slide /= maxf(planted, 1.0)
			ok(absf(low[low.size() / 2]) < 9.0 and spread < 14.0, "%s at %d px/s: soles %.1f px from the ground, %.1f px of play" % [who, speed, low[low.size() / 2], spread])
			if speed == 0.0:
				ok(stride < 40.0 and slide < 6.0, "%s stands still" % who)
			else:
				ok(turns >= 4 and stride > 24.0 and (slide < speed * 0.47 or who == "grandfather_v6"),      # (the hero himself: his own walk, as it was)
						 "%s: legs take turns (%d), stride %.0f px; the planted foot slips %.0f px/s of %d" % [who, turns, stride, slide, speed])
		r.queue_free()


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
