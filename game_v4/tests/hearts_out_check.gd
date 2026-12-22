extends Node
## Out of hearts: the screen waits (paused) until the timer gives a heart (10 s now), or a test video gives one (one heart each).
var _n := 0
var _fails := 0

func ok(c: bool, m: String) -> void:
	_n += 1
	if not c:
		_fails += 1
		print("FAIL: ", m)

## Q149: heart regen runs on the device clock (Economy._now), but under --fixed-fps scene timers run faster than real time,
## so the test waits in REAL seconds.
func _real(secs: float) -> void:
	var until := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame

func _ready() -> void:
	Economy._ensure()
	Economy.state.hearts = 0
	Economy.state.regen_at = Economy._now()
	var res := {"got": false, "closed": false}
	var ho := HeartsOut.new()
	ho.pause = true
	ho.closed.connect(func(g): res.closed = true; res.got = g)
	add_child(ho)
	await _real(1.0)
	ok(get_tree().paused and not res.closed, "with no heart the screen stays and the game is paused")
	# a test video: one heart
	ho._row(0)
	await _real(6.5)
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
	await _real(5.0)
	ok(not res.closed and get_tree().paused, "5 s in: still waiting, still paused")
	await _real(6.5)
	ok(res.closed and res.got and Economy.hearts() >= 1, "after the 10 s timer the heart comes and the game goes on")
	print("%d checks, %d failed" % [_n, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
