extends "res://tests/v6_base.gd"
## TASK_45 row 5: a job is done only by the one it asks for (hero / helper / Pilo), only with its tool and its carried thing;
## the way past it stays closed (a solid body) until then.


func run() -> void:
	await load_level("ch01_l2_a")
	var p: Party = level.v6.party
	var beam := task("s1_beam")
	put(1060.0)
	await secs(3.0)
	ok(not beam.done, "the hero cannot do Tamrel's job")
	var gate := prop("v6_gate", func(d): return d.needs.has("s1_beam"))
	ok(gate.body != null and not gate.open, "the gate is closed until it is done")
	put(880.0)
	await secs(0.4)
	p.switch_to_near()
	put(1060.0)
	await secs(2.6)
	ok(beam.done and gate.open, "Tamrel does it and the gate opens")
	p.switch_back("button")
	# the hero's own job: needs the tool from the shop and the wedge in his bag
	var wedge := task("wedge_a")
	put(7050.0)
	await secs(2.0)
	ok(not wedge.done and wedge.why == "tool", "no wedge without the bought kit (why=%s)" % wedge.why)
	Economy.add_coins(500)
	Inventory.buy_tool("wedge_rope_kit")
	await secs(2.0)
	ok(not wedge.done and wedge.why == "carry", "no wedge without the wedge in his bag (why=%s)" % wedge.why)
	level.v6.give("wedge_sun")
	await secs(2.0)
	ok(wedge.done and level.v6.has("wedge_a"), "with tool and wedge the hero drives it in")
	await load_level("ch01_l2_b")
	var pipe := task("b_pipe")
	level.companion.order_stay = true
	level.companion.global_position = Vector2(300.0, 940.0)
	put(2720.0)
	await secs(3.0)
	ok(not pipe.done, "the pipe waits for Pilo: it does nothing while Pilo stays far behind")
	level.companion.order_stay = false
	level.companion.global_position = level.hero.global_position + Vector2(-80, 0)
	await secs(2.4)
	ok(pipe.done, "with Pilo beside him the pipe is used")
	var rope := task("b_rope")
	put(1420.0)
	await secs(2.0)
	ok(not rope.done, "Arsam cannot do Quorin's job")
	await unload()
