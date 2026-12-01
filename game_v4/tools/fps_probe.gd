extends SceneTree
## Frame-rate probe (TASK_08 item 6): loads the level, runs right for SECONDS and prints the average real fps and the
## frame-time split. No robot measurements (they cost time themselves).
##   godot --path game_v4 --resolution 1280x720 -s res://tools/fps_probe.gd [-- --off=world,ground,props,fx]

var level: Node2D
var t := 0.0
var t0 := 0
var t_start := 0
var frames := 0
var fps_sum := 0.0
const SECONDS := 12.0


func _init() -> void:
	level = load("res://scenes/main.tscn").instantiate()
	root.add_child(level)
	await process_frame
	level.control.set_process(false)
	level.control.set_process_unhandled_input(false)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--off="):
			for what in a.trim_prefix("--off=").split(","):
				_switch_off(what)
	t0 = Time.get_ticks_usec()
	process_frame.connect(_frame)


func _switch_off(what: String) -> void:
	match what:
		"world":
			level.world.queue_free()
		"ground":
			for n in level.get_children():
				if n is Scenery.MossTerrain:
					n.visible = false
		"props":
			for n in level.get_children():
				if n.get_script() != null and String(n.get_script().resource_path).ends_with("props.gd"):
					n.visible = false
		"fx":
			for n in level.get_children():
				if n is CanvasLayer and n.layer == 4:
					n.queue_free()


func _frame() -> void:
	t = (Time.get_ticks_usec() - t0) / 1000000.0
	level.control.run = 1.0
	if t > 1.0:
		if t_start == 0:
			t_start = Time.get_ticks_usec()
		frames += 1
	if t > SECONDS:
		var real := frames / ((Time.get_ticks_usec() - t_start) / 1000000.0)
		print("fps %.1f (%d frames in %.1f s); process %.2f ms, physics %.2f ms per frame" % [real, frames, (Time.get_ticks_usec() - t_start) / 1000000.0,
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
		print("draw calls %d, objects %d, nodes %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
		quit()
