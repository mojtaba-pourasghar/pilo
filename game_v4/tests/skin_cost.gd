extends SceneTree
## Cost of the skinned knees/elbows: microseconds per frame for update_skins() and for a whole rig._process (both heroes).
func _init() -> void:
	for who in ["arsam", "grandfather"]:
		var r: PartRig = ArsamRig.new() if who == "arsam" else GrandfatherRig.new()
		root.add_child(r)
		await process_frame
		r.on_floor = true
		r.vel = Vector2(430, 0)
		var tp := 0
		var ts := 0
		var n := 600
		for i in n:
			var a := Time.get_ticks_usec()
			r._process(1.0 / 60.0)
			var b := Time.get_ticks_usec()
			r.update_skins()
			var c := Time.get_ticks_usec()
			tp += b - a
			ts += c - b
		print("%s: rig._process %.0f us/frame (includes one update_skins), one more update_skins %.0f us  [60 fps = 16667 us]" % [who, float(tp) / n, float(ts) / n])
	quit()
