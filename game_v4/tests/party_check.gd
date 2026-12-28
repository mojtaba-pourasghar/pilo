extends "res://tests/v6_base.gd"
## TASK_44 row 1: every placeholder helper and the elder Pilo are real part rigs that move (rule 27).
## Step 130 (Q177): the posts model is gone: every V6 level has calls only (how they play: switch_check).


func run() -> void:
	_rigs()
	for f in DirAccess.get_files_at("res://data/levels"):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels/" + f))
		if d.has("party"):
			ok(String(d.get("party_model", "")) == "call" and not d.party.has("posts") and not (d.party.get("calls", []) as Array).is_empty(), "%s: calls, no posts" % f)


func _rigs() -> void:
	for who in BlankRig.db():
		var r := BlankRig.make(who)
		root.add_child(r)
		var parts: int = BlankRig.db()[who].parts.size()
		var moving := {}
		var rest := {}
		for pose in ["idle", "walk", "run", "jump", "work", "attack", "special", "hurt", "down", "happy"]:
			r.pose = pose
			for i in 30:
				r.tick(1.0 / 60.0, 320.0 if pose in ["walk", "run"] else 0.0)
				if r.paint != null and r.paint.has_method("_process"):        # (a painted person moves in his own _process)
					r.paint._process(1.0 / 60.0)
				for n in r.bones:
					var a := r.angle_of(n)
					if not rest.has(n):
						rest[n] = a
					elif absf(a - float(rest[n])) > 0.05:
						moving[n] = true
		if BlankRig.PAINT.has(who):                       # step 129: painted: its own part sheet (Verdlin's golem has 8 pieces)
			parts = r.bones.size()
		ok(r.bones.size() == parts and parts >= (8 if who == "verdlin_elder" else 12) and moving.size() >= (4 if who == "verdlin_elder" else 6), "rig %s: %d jointed parts, %d of them turn across 10 poses" % [who, r.bones.size(), moving.size()])
		r.queue_free()
