extends "res://tests/v6_base.gd"
## Q132 6, changed by Q174 / Q177: at the water of the four parts with a pond no companion waits, floats or follows.


func run() -> void:
	# steps 129 + 130 (Q174, Q177): from level 2 on nobody follows, so nobody waits at the water either: the companion is out of sight,
	# also while the hero swims and when he comes out on the other bank
	for spec in [["ch01_l2_a", 4000.0, 0.0, 0.0], ["ch01_l2_b", 4520.0, 0.0, 0.0], ["ch01_l3_a", 4240.0, 4620.0, 5250.0], ["ch01_l3_b", 5700.0, 6100.0, 6700.0]]:
		Economy._ensure()
		Inventory.awaken("pilo_elder")
		await load_level(String(spec[0]))
		var hero: HeroBody = level.hero
		put(float(spec[1]), 700.0)
		await secs(1.0)
		ok(level.companion.parked and not level.companion.visible, "%s: no companion follows the hero (parked, not drawn)" % spec[0])
		if float(spec[2]) > 0.0:
			hero.global_position = Vector2(float(spec[2]), hero.global_position.y + 260.0)
			hero.velocity = Vector2.ZERO
			await secs(3.5)
			ok(hero.swimming and not level.companion.visible, "%s: he swims, nobody is drawn over the water" % spec[0])
			put(float(spec[3]), 700.0)
			await secs(2.0)
			ok(not level.companion.visible, "%s: out on the other bank, still alone" % spec[0])
