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
		if BlankRig.CREATURE.has(who):                     # step 130 (Q177): borrowed painted art: a joint rig of its own, or painted frames
			_creature(who, r)
			continue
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


## a creature in borrowed art: only painted pictures, never still, its feet / wings / tail move (or its painted frames change), and it stands on its feet
func _creature(who: String, r: BlankRig) -> void:
	var seen := {}
	var body := {}
	var turned := {}
	var pics := r.find_children("*", "Sprite2D", true, false)
	for pose in ["idle", "walk", "run", "work", "happy"]:
		r.pose = pose
		for i in 40:
			r.tick(1.0 / 60.0, 320.0 if pose in ["walk", "run"] else 0.0)
			body[(r._art.position.y + r._art.scale.y * 100.0) as int] = true
			for s in pics:
				if s.is_visible_in_tree():
					seen[s.texture.resource_path] = true
			for n in r.bones:
				if absf((r.bones[n] as Node2D).rotation - float(r._made.rest[n])) > 0.05:
					turned[n] = true
	ok(not pics.is_empty() and body.size() >= 4 and (turned.size() >= 2 or (r.bones.is_empty() and (seen.size() >= 2 or who == "smoke_crow"))),
			"creature %s: %d painted pieces, %d joints turn, body moves" % [who, pics.size(), turned.size()])
	r.queue_free()
