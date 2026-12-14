class_name V6State
extends Node
## TASK_44/45: the shared state of a V6 level (L2 and later): flags of the finished jobs, what is carried, the party, the goals.
## Level data: "rules": [{"all":[flags], "set": flag, "deed": key}], "goals": [{"key": strings_fa key, "x", "y", "until": flag}],
## "party": {...}. Props of type v6_* (scripts/v6/v6.gd) read and write it.

signal flag_set(flag: String)

var level: Node2D
var flags := {}
var carry := {}                  ## item id -> count
var party: Party


func actor() -> HeroBody:
	return party.actor() if party != null else level.hero


func actor_id() -> String:
	return party.actor_id() if party != null else "hero"


func has(flag: String) -> bool:
	return bool(flags.get(flag, false))


func all_of(list: Array) -> bool:
	for f in list:
		if not has(String(f)):
			return false
	return true


func set_flag(flag: String) -> void:
	if flag == "" or has(flag):
		return
	flags[flag] = true
	flag_set.emit(flag)
	for r in level.data.get("rules", []):
		if not has(String(r.set)) and all_of(r.all):
			if r.has("deed"):
				Deeds.set_done(String(r.deed))
				level.call("deed_done", String(r.deed))
			set_flag(String(r.set))


func take(id: String, n := 1) -> bool:
	if int(carry.get(id, 0)) < n:
		return false
	carry[id] = int(carry[id]) - n
	return true


func give(id: String, n := 1) -> void:
	carry[id] = int(carry.get(id, 0)) + n


## the first goal whose flag is not set yet ({} = none left)
func goal() -> Dictionary:
	for g in level.data.get("goals", []):
		if not has(String(g.until)):
			if g.has("at_task"):                          # (its place is seeded: the arrow points where the job really is)
				for n in level.get_tree().get_nodes_in_group("v6_task"):
					if String(n.d.flag) == String(g.at_task):
						var out: Dictionary = (g as Dictionary).duplicate()
						out.x = n.global_position.x
						out.y = n.global_position.y
						return out
			return g
	return {}
