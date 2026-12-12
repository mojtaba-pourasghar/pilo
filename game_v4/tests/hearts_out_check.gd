extends Node
## Out of hearts: the screen waits (paused) until the timer gives a heart (10 s now), or a test video gives one (one heart each).
var _n := 0
var _fails := 0

func ok(c: bool, m: String) -> void:
	_n += 1
	if not c:
		_fails += 1
		print("FAIL: ", m)

func _ready() -> void:
	Economy._ensure()
	Economy.state.hearts = 0
	Economy.state.regen_at = Economy._now()
	var res := {"got": false, "closed": false}
	var ho := HeartsOut.new()
	ho.pause = true
	ho.closed.connect(func(g): res.closed = true; res.got = g)
	add_child(ho)
	await get_tree().create_timer(1.0, true, false, true).timeout
	ok(get_tree().paused and not res.closed, "with no heart the screen stays and the game is paused")
	# a test video: one heart
	ho._row(0)
	await get_tree().create_timer(6.5, true, false, true).timeout
	ok(res.closed and res.got, "after the video one heart is given and the screen closes")
	ok(Economy.hearts() == 1, "one video = one heart (%d)" % Economy.hearts())
	ok(not get_tree().paused, "the game is unpaused")
	# the timer: 10 s
	Economy.state.hearts = 0
	Economy.state.regen_at = Economy._now()
	res.closed = false
	var h2 := HeartsOut.new()
	h2.pause = true
	h2.closed.connect(func(g): res.closed = true; res.got = g)
	add_child(h2)
	await get_tree().create_timer(5.0, true, false, true).timeout
	ok(not res.closed and get_tree().paused, "5 s in: still waiting, still paused")
	await get_tree().create_timer(6.5, true, false, true).timeout
	ok(res.closed and res.got and Economy.hearts() >= 1, "after the 10 s timer the heart comes and the game goes on")
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
