extends Node
## TASK_17 economy checks (headless): godot --headless --path game_v4 res://tests/economy_check.tscn
var _fails := 0
var _n := 0


func ok(c: bool, w: String) -> void:
	_n += 1
	if not c:
		_fails += 1
	print(("ok   " if c else "FAIL ") + w)


func _ready() -> void:
	OS.set_environment("EC_PATH", OS.get_user_data_dir() + "/economy_check_save.json")      # (never the player's own save)
	var e = Economy
	Economy._ensure()
	e.state = {"coins": 30, "diamonds": 0, "hearts": 5, "regen_at": 0.0, "stars": {}, "dew_total": 0, "clockets_total": 0, "finished": {}}
	ok(e.can_enter("ch01_l1_a") and e.can_enter("ch01_l1_b"), "pair 1 (A and B) can always be entered")
	var h0: int = e.hearts()
	e.on_enter("ch01_l1_a")
	e.on_death("ch01_l1_a")
	ok(e.hearts() == h0, "pair 1 is free of lives: entering and dying cost no heart")
	e.on_enter("ch01_l2_a")
	ok(e.hearts() == h0 - 1, "level 2 costs a heart to enter")
	e.on_death("ch01_l2_a")
	ok(e.hearts() == h0 - 2, "a loss in level 2 takes a heart")
	var cont := true
	for i in 4:
		cont = e.on_death("ch01_l2_a")
	ok(not cont, "after 3 continues (or no heart) the continue is no longer offered (the hint to buy/ad is shown)")
	# heart regeneration with real device time
	e.state.hearts = 2
	e.state.regen_at = Time.get_unix_time_from_system() - 2.0 * float(e.cfg.heart_regen_seconds) - 5.0
	ok(e.hearts() == 4, "two heart periods of real time bring two hearts back (%d)" % e.hearts())
	e.state.hearts = 5
	e.state.regen_at = 0.0
	ok(e.next_heart_in() == 0.0, "full hearts: no timer")
	e.state.hearts = 1
	e.state.regen_at = Time.get_unix_time_from_system() - 0.4 * float(e.cfg.heart_regen_seconds)
	ok(absf(e.next_heart_in() - (0.6 * float(e.cfg.heart_regen_seconds))) < 0.5, "next_heart_in counts down")
	# stars and rewards
	var c0: int = e.coins()
	e.state.hearts = 3
	e.on_enter("ch01_l2_b")
	var r: Dictionary = e.on_finish({"level_id": "ch01_l2_b", "part": "b", "dew": 95, "dew_total": 100, "clockets": 3, "deaths": 0})
	ok(r.stars == 3 and r.diamonds == 1, "3 stars: >= 90 % dew, 3 clockets, no death (+1 diamond)")
	ok(e.coins() == c0 + 95 + 15 + 60 + 10 + 20 + 30, "coins: dew + clockets*5 + 60 (B) + star rewards 10+20+30 (%d)" % (e.coins() - c0))
	ok(e.hearts() == 3 - 0 + 0 or e.hearts() >= 3, "3 stars give a heart back")
	var c1: int = e.coins()
	var r2: Dictionary = e.on_finish({"level_id": "ch01_l2_b", "part": "b", "dew": 95, "dew_total": 100, "clockets": 3, "deaths": 0})
	ok(r2.repeat and e.coins() - c1 == int(round((95 + 15) * 0.5)) + 30, "a repeat pays the base coins x0.5 and no star prize (%d)" % (e.coins() - c1))
	ok(e.stars_for({"dew": 71, "dew_total": 100, "deaths": 2, "clockets": 0}) == 2 and e.stars_for({"dew": 10, "dew_total": 100, "deaths": 0, "clockets": 0}) == 1, "star rules 1/2")
	ok(e.request_purchase("x") == "soon" and e.request_rewarded_ad() == "soon", "purchase and ad are placeholders that answer 'soon'")
	# no story path behind money: every level of the campaign data has a free way (the two levels of chapter 1 are enterable with coins only)
	e.state.hearts = 0
	e.state.coins = 10
	ok(e.can_enter("ch01_l2_a"), "with no heart, 10 coins still open a level (never a story wall behind real money)")
	# TASK_25: a hit by an enemy / obstacle takes a heart (not in pair 1), is no death, and 0 hearts is reported
	OS.unset_environment("FREE_MODE")
	e.state.hearts = 3
	e.state.coins = 40
	var d0: int = e.deaths()
	var left: int = e.on_hit("ch01_l3_a")
	ok(left == 2 and e.hearts() == 2, "a hit in level 3 takes exactly one heart (%d left)" % left)
	ok(e.deaths() == d0, "a hit is not a death (the continue counter is untouched)")
	e.on_hit("ch01_l1_a")
	e.on_hit("ch01_l1_b")
	ok(e.hearts() == 2, "a hit in level 1 (old or new part) takes no heart")
	ok(e.on_hit("ch01_l4_b") == 1 and e.on_hit("ch01_l4_b") == 0 and e.hearts() == 0, "hits count down to 0 hearts and report 0")
	ok(e.on_hit("ch01_l5_a") == 0 and e.hearts() == 0, "hearts never go below 0")
	ok(e.hits() >= 5, "the hit counter counts the play's hurts (%d)" % e.hits())
	e.state.hearts = 0
	ok(e.can_enter("ch01_l2_a"), "with 0 hearts after hits the level can still be re-entered with coins (never a wall behind real money)")
	# FREE_MODE for the robots
	OS.set_environment("FREE_MODE", "1")
	e.state.hearts = 0
	ok(e.can_enter("ch01_l2_b") and e.on_enter("ch01_l2_b") and e.on_death("ch01_l2_b") and e.hearts() == 0, "FREE_MODE: the robots run without lives")
	OS.unset_environment("FREE_MODE")
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
