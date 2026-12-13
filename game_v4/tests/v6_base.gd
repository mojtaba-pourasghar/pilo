extends SceneTree
## Shared by the V6 checks (TASK_44 / TASK_45): temporary save files (never the player's), ok(), level loading, placing bodies.
## Run: godot --headless --path game_v4 --fixed-fps 60 -s res://tests/<check>.gd

var checks := 0
var fails := 0
var level: Node2D


func _init() -> void:
	var dir := OS.get_user_data_dir() + "/v6check_"
	for pair in [["EC_PATH", "eco"], ["PIECES_PATH", "pieces"], ["CARDS_PATH", "cards"], ["DEEDS_PATH", "deeds"], ["PROGRESS_PATH", "progress"]]:
		var path: String = dir + String(pair[1]) + ".json"
		OS.set_environment(String(pair[0]), path)
		DirAccess.remove_absolute(path)
	OS.set_environment("SKIP_LOADING", "1")
	OS.set_environment("NO_INTRO", "1")
	_start.call_deferred()


func _start() -> void:
	await process_frame
	await run()
	print("\n%d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func run() -> void:
	pass


func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond:
		print("ok   " + what)
	else:
		fails += 1
		print("FAIL " + what)


func load_level(id: String) -> Node2D:
	await unload()
	Flow.level = ""
	OS.set_environment("LEVEL", id)
	level = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	await frames(12)
	level.control.set_process(false)            # no finger: the test sets run / jump itself
	return level


func unload() -> void:
	paused = false
	if level != null and is_instance_valid(level):
		level.queue_free()
		level = null
		await process_frame
		await process_frame


## rendered frames (--fixed-fps 60: each is 1/60 s of game time; physics ticks twice as often)
func frames(n: int) -> void:
	for i in n:
		await process_frame


func secs(s: float) -> void:
	await frames(int(s * 60.0))


## put the acting body (hero or helper) on the ground at x
func put(x: float, from_y := 200.0) -> HeroBody:
	var a: HeroBody = level.v6.actor()
	var y: float = level.floor_below(x, from_y)
	a.global_position = Vector2(x, (y if y < 1e8 else from_y) - 1.0)
	a.velocity = Vector2.ZERO
	level.control.run = 0.0
	return a


func prop(type: String, pick: Callable = Callable()) -> Node2D:
	for n in level.get_children():
		var d: Variant = n.get("d")
		if d is Dictionary and String(d.get("type", "")) == type and (not pick.is_valid() or pick.call(d)):
			return n
	return null


func task(flag: String) -> Node2D:
	return prop("v6_task", func(d): return String(d.flag) == flag)
