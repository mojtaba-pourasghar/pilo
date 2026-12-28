class_name Inventory
extends RefCounted
## TASK_43 rows 5 and 8: what the player owns (companions, tools, upgrades) - the shop's logic without its screen (no design for it yet).
## Numbers in data/shop_items.json and data/companions.json; the state is saved inside the economy file (Economy.state.inv).
## Coins only. Every buy_/upgrade_ returns true when it happened; nothing is taken when it returns false.

static var _shop: Dictionary = {}
static var _comp: Dictionary = {}
static var _party: Dictionary = {}
static var _crew: Dictionary = {}


static func shop() -> Dictionary:
	if _shop.is_empty():
		_shop = JSON.parse_string(FileAccess.get_file_as_string("res://data/shop_items.json"))
	return _shop


static func companions() -> Dictionary:
	if _comp.is_empty():
		_comp = JSON.parse_string(FileAccess.get_file_as_string("res://data/companions.json"))
	return _comp


static func _st() -> Dictionary:
	Economy._ensure()
	if not Economy.state.has("inv"):
		Economy.state.inv = {}
	var inv: Dictionary = Economy.state.inv
	for k in ["companions", "tools", "self", "power", "xp", "seeds", "helpers", "comp_up"]:
		if not inv.has(k):
			inv[k] = {}
	return inv


static func _pay(coins: int) -> bool:
	if not Economy.spend_coins(coins):
		return false
	Economy._save()
	return true


static func party() -> Dictionary:
	if _party.is_empty():
		_party = JSON.parse_string(FileAccess.get_file_as_string("res://data/party.json"))
	return _party


static func helper_def(id: String) -> Dictionary:
	return party().helpers.get(id, {})


static func helper_level(id: String) -> int:
	return int(_st().helpers.get(id, 0))


## Step 129 (Q174): every helper is bought: those of the story too (needed in the parts that name them), the optional ones as before.
static func helper_open(id: String) -> bool:
	return owns_helper(id)


# ------------------------------------------------------------ TASK_46: optional helpers (V7 catalog: Kimar, Perin, ...)
## its card is in the shop once the story reached card_after (then it can be bought; it is never needed to finish: H11)
static func helper_card_open(id: String) -> bool:
	var after := String(helper_def(id).get("card_after", helper_def(id).get("join_after", "")))
	return after == "" or Flow.stars(after) > 0


static func owns_helper(id: String) -> bool:
	if bool(_st().get("own_helpers", {}).get(id, false)):
		return true
	# (a save from before step 129: whoever has finished a part that needs this story helper has him)
	return not bool(helper_def(id).get("optional", false)) and helper_def(id).size() > 0 and _worked_with(id)


static func _worked_with(id: String) -> bool:
	for pair in Flow.LEVELS:
		for part in pair:
			if Flow.stars(String(part)) > 0 and helpers_of(String(part)).has(id):
				return true
	return false


## who works in a part: the helpers of its posts (or calls), without the one who is only met there (Dravo in L5-B: Q151)
static func helpers_of(level_id: String) -> Array:
	if not _crew.has(level_id):
		var out := []
		var path := "res://data/levels/%s.json" % level_id
		if FileAccess.file_exists(path):
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
			_crew[level_id + ":data"] = {"companion": String(d.get("companion_id", "")), "companions": d.get("companions", [])}
			for p in d.get("party", {}).get("posts", []) + d.get("party", {}).get("calls", []):
				var who := String(p.get("helper", p.get("who", "")))
				if helper_def(who).is_empty() or String(helper_def(who).get("met_in", "")) == level_id or out.has(who):
					continue
				out.append(who)
		_crew[level_id] = out
	return _crew[level_id]


static func world_of(level_id: String) -> String:
	return "old" if level_id.ends_with("_a") else "new"


## tests and the owner's test menu: a helper without paying
static func grant_helper(id: String) -> void:
	if not _st().has("own_helpers"):
		_st()["own_helpers"] = {}
	_st().own_helpers[id] = true
	Economy._save()


static func buy_helper(id: String) -> bool:
	var h := helper_def(id)
	if h.is_empty() or owns_helper(id) or not helper_card_open(id) or not _pay(int(h.coins)):
		return false
	grant_helper(id)
	return true


# ------------------------------------------------------------ TASK_46 (V7 H10): the aux companion slot
static func aux_defs() -> Dictionary:
	return companions().get("aux", {})


static func aux_def(id: String) -> Dictionary:
	var d: Variant = aux_defs().get(id, {})
	return d if d is Dictionary and (d as Dictionary).has("power") else {}


static func aux_ids() -> Array:
	return aux_defs().keys().filter(func(k): return not aux_def(String(k)).is_empty())


static func aux_card_open(id: String) -> bool:
	var after := String(aux_def(id).get("open_after", ""))
	return not aux_def(id).is_empty() and (after == "" or Flow.stars(after) > 0)


static func has_aux(id: String) -> bool:
	return bool(_st().get("aux", {}).get(id, false))


static func buy_aux(id: String) -> bool:
	var d := aux_def(id)
	if d.is_empty() or has_aux(id) or not aux_card_open(id) or not _pay(int(d.coins)):
		return false
	if not _st().has("aux"):
		_st()["aux"] = {}
	_st().aux[id] = true
	if aux() == "":
		_st()["aux_slot"] = id
	Economy._save()
	return true


## Q166: the «کمان رد» (TOOLS_WEAPONS_UPGRADE_BIBLE §4): rank 2 is the reward of chapter 1: 25 % quicker. Only the saved rank and
## its effect; the upgrade screen is not designed yet. (BOW_RANK: tests only.)
static func bow_rank() -> int:
	var forced := Dev.env("BOW_RANK")
	return int(forced) if forced != "" else int(_st().get("bow_rank", 1))


static func grant_bow(rank: int) -> void:
	_st()["bow_rank"] = maxi(rank, int(_st().get("bow_rank", 1)))
	Economy._save()


## how much quicker the bow is drawn and let fly in this level: rank 2 in the campaign only (rule 5) and never in level 1 (rule 28)
static func bow_speed(lvl: Node) -> float:
	if bow_rank() < 2 or (lvl != null and (String(lvl.get_meta("play_mode", "campaign")) != "campaign" or str(lvl.get("level_id")).begins_with("ch01_l1"))):
		return 1.0
	return 1.25


## the one in the slot ("" = empty)
static func aux() -> String:
	var id := String(_st().get("aux_slot", ""))
	return id if has_aux(id) else ""


static func equip_aux(id: String) -> bool:
	if id != "" and not has_aux(id):
		return false
	_st()["aux_slot"] = id
	Economy._save()
	return true


## Q171: the helper picked in the preparation window for the arenas of a world ("old" / "new"; H8, from L5). "" = the gate's first.
static func fight_helper(world: String) -> String:
	return String(_st().get("fight_helper", {}).get(world, ""))


static func set_fight_helper(world: String, id: String) -> void:
	if not _st().has("fight_helper"):
		_st()["fight_helper"] = {}
	_st().fight_helper[world] = id
	Economy._save()


## Q157: how much of a spore cloud's slowness is left, with the companion's perk "spore_ease" (30 % less); 1.0 without it,
## so every level plays exactly as before. slow(k): the speed factor a cloud of factor k gives now.
static func spore_left() -> float:
	if OS.get_environment("NO_AUX") != "" or aux() == "":
		return 1.0
	return 0.7 if String(aux_def(aux()).get("perk", {}).get("id", "")) == "spore_ease" else 1.0


static func spore_slow(k: float) -> float:
	return 1.0 - (1.0 - k) * spore_left()


## one free trial per aux creature (V7 §sales: «یک بار امتحان رایگان»)
## TASK_47: the optional helpers' (Kimar, Perin, ...) one free trial in the whole game, like the aux companions'
static func helper_trial_used(id: String) -> bool:
	return bool(_st().get("helper_trial", {}).get(id, false))


static func use_helper_trial(id: String) -> bool:
	if not bool(helper_def(id).get("optional", false)) or helper_trial_used(id) or owns_helper(id):
		return false
	if not _st().has("helper_trial"):
		_st()["helper_trial"] = {}
	_st().helper_trial[id] = true
	Economy._save()
	return true


static func aux_trial_used(id: String) -> bool:
	return bool(_st().get("aux_trial", {}).get(id, false))


static func use_aux_trial(id: String) -> bool:
	if aux_def(id).is_empty() or aux_trial_used(id):
		return false
	if not _st().has("aux_trial"):
		_st()["aux_trial"] = {}
	_st().aux_trial[id] = true
	Economy._save()
	return true


# ------------------------------------------------------------ TASK_46 (H11): what treasure rooms give (never progress)
static func add_material(id: String, n: int) -> void:
	if not _st().has("materials"):
		_st()["materials"] = {}
	_st().materials[id] = int(_st().materials.get(id, 0)) + n
	Economy._save()


static func material(id: String) -> int:
	return int(_st().get("materials", {}).get(id, 0))


static func add_skin_piece(id: String) -> void:
	if not _st().has("skins"):
		_st()["skins"] = {}
	_st().skins[id] = int(_st().skins.get(id, 0)) + 1
	Economy._save()


static func skin_pieces(id: String) -> int:
	return int(_st().get("skins", {}).get(id, 0))


## Q141: the grandfather's spare wedges and ropes found on side paths (scarcity, rule 23). Kept in the save.
static func add_supply(id: String, n: int) -> void:
	if not _st().has("supplies"):
		_st()["supplies"] = {}
	_st().supplies[id] = int(_st().supplies.get(id, 0)) + n
	Economy._save()


static func supply(id: String) -> int:
	return int(_st().get("supplies", {}).get(id, 0))


## Q143: a wedge / rope bought in the shop (the supplies tab), one at a time
static func buy_supply(id: String) -> bool:
	var d: Dictionary = shop().get("supplies", {}).get(id, {})
	if d.is_empty() or not _pay(int(d.coins)):
		return false
	add_supply(id, 1)
	return true


## Q143: one wedge / rope used up in a level (false: none left)
static func use_supply(id: String) -> bool:
	if supply(id) <= 0:
		return false
	_st().supplies[id] = supply(id) - 1
	Economy._save()
	return true


static func treasure_taken(key: String) -> bool:
	return bool(_st().get("treasures", {}).get(key, false))


static func take_treasure(key: String) -> void:
	if not _st().has("treasures"):
		_st()["treasures"] = {}
	_st().treasures[key] = true
	Economy._save()


static func upgrade_helper(id: String) -> bool:
	var lv := helper_level(id)
	var coins: Array = party().upgrade.coins
	if helper_def(id).is_empty() or not helper_open(id) or lv >= coins.size() or not _pay(int(coins[lv])):
		return false
	_st().helpers[id] = lv + 1
	Economy._save()
	return true


## what the bought levels change (V6_01 §1.8), each level keeping the ones before it
static func helper_fx(id: String) -> Dictionary:
	var up: Dictionary = party().upgrade
	var lv := helper_level(id)
	return {"cooldown_k": float(up.cooldown_k) if lv >= 1 else 1.0,
		"halves": int(up.halves) if lv >= 2 else 0,
		"work_k": float(up.work_k) if lv >= 2 else 1.0,       # step 130: a called companion has no time limit; level 2 makes his hands quicker
		"charge_k": float(up.charge_k) if lv >= 3 else 1.0,
		"effect_k": float(up.effect_k) if lv >= 3 else 1.0}


# ------------------------------------------------------------ companions
static func _def(id: String) -> Dictionary:
	return companions().companions.get(id, {})


static func has_companion(id: String) -> bool:
	var d := _def(id)
	return not d.is_empty() and (bool(d.from_story) or _st().companions.has(id))


static func awaken(id: String) -> bool:
	var d := _def(id)
	if d.is_empty() or has_companion(id) or not _pay(int(d.awaken_coins)):
		return false
	_st().companions[id] = 1
	Economy._save()
	return true


## The evolution stage: the one bought, or the free one the story gave (whichever is higher). 0 = not owned.
static func stage(id: String) -> int:
	if not has_companion(id):
		return 0
	var s := int(_st().companions.get(id, 1))
	var free: Dictionary = _def(id).free_stage_after
	for lid in free:
		if Flow.stars(String(lid)) > 0:
			s = maxi(s, int(free[lid]))
	return s


static func xp(id: String) -> int:
	return int(_st().xp.get(id, 0))


static func add_xp(id: String, n: int) -> void:
	if has_companion(id) and n > 0:
		_st().xp[id] = xp(id) + n
		Economy._save()


static func add_seeds(n: int) -> void:
	_st().seeds["growth"] = seeds() + n
	Economy._save()


static func seeds() -> int:
	return int(_st().seeds.get("growth", 0))


## TASK_48: a stage the story gives (L5-A's entry card: the elder cub's evolution 2). Kept in the save; never lowers it.
static func gift_stage(id: String, to: int) -> bool:
	if not has_companion(id) or stage(id) >= to:
		return false
	_st().companions[id] = to
	Economy._save()
	return true


## Growth to the next stage: experience (kept), coins and seeds (spent).
static func grow(id: String) -> bool:
	var s := stage(id)
	var rule: Dictionary = companions().growth.get(str(s + 1), {})
	if s < 1 or rule.is_empty() or xp(id) < int(rule.xp) or seeds() < int(rule.seeds) or not _pay(int(rule.coins)):
		return false
	_st().companions[id] = s + 1
	_st().seeds["growth"] = seeds() - int(rule.seeds)
	Economy._save()
	return true


## The companion's own upgrade (V6_01 §1.8): 0 = as it comes, up to the number of prices.
static func companion_level(id: String) -> int:
	return int(_st().comp_up.get(id, 0))


static func upgrade_companion(id: String) -> bool:
	var coins: Array = companions().upgrade.coins
	var lv := companion_level(id)
	if not has_companion(id) or lv >= coins.size() or not _pay(int(coins[lv])):
		return false
	_st().comp_up[id] = lv + 1
	Economy._save()
	return true


# ------------------------------------------------------------ tools and the grandfather himself
## 0 = not owned; the tools the story gives start at 1.
static func tool_level(id: String) -> int:
	var d: Dictionary = shop().tools.get(id, {})
	if d.is_empty():
		return 0
	return int(_st().tools.get(id, 1 if bool(d.get("from_story", false)) else 0))


static func buy_tool(id: String) -> bool:
	var d: Dictionary = shop().tools.get(id, {})
	if d.is_empty() or tool_level(id) > 0 or not _pay(int(d.coins)):
		return false
	_st().tools[id] = 1
	Economy._save()
	return true


static func upgrade_tool(id: String) -> bool:
	var lv := tool_level(id)
	if lv < 1 or lv >= int(shop().tool_max_level) or not _pay(int(shop().tool_upgrade_coins[str(lv + 1)])):
		return false
	_st().tools[id] = lv + 1
	Economy._save()
	return true


static func self_level(kind: String) -> int:
	return int(_st().self.get(kind, 0))


static func upgrade_self(kind: String) -> bool:
	var d: Dictionary = shop().self_upgrades.get(kind, {})
	var lv := self_level(kind)
	if d.is_empty() or lv >= (d.coins as Array).size() or not _pay(int(d.coins[lv])):
		return false
	_st().self[kind] = lv + 1
	Economy._save()
	return true


# ------------------------------------------------------------ the preparation window of a level (Q113)
## Step 129 (Q174 row 2): everything a part needs, owned or not: [{"kind": "tool"|"companion"|"helper", "id", "coins", "owned"}]:
## its tools, its companions (Pilo: always owned), its helpers and `fighter` (the arena's helper, "" = none).
static func needs(level_id: String, fighter := "") -> Array:
	var need: Dictionary = shop().required.get(level_id, {})
	var out := []
	for t in need.get("tools", []):
		out.append({"kind": "tool", "id": String(t), "coins": int(shop().tools[t].coins), "owned": tool_level(t) > 0})
	var helpers := helpers_of(level_id).duplicate()
	var data: Dictionary = _crew.get(level_id + ":data", {})
	var comps: Array = []
	if String(data.get("companion", "")) != "":
		comps.append("pilo" if String(data.companion) == "companion_fox" else String(data.companion))
	for c in need.get("companions", []):
		if not comps.has(String(c)):
			comps.append(String(c))
	for c in data.get("companions", []):
		var id := "pilo" if String(c) == "companion_fox" else String(c)
		if not comps.has(id) and has_companion(id):
			comps.append(id)
	for c in comps:
		out.append({"kind": "companion", "id": c, "coins": int(_def(c).awaken_coins), "owned": has_companion(c)})
	if fighter != "" and not helpers.has(fighter):
		helpers.append(fighter)
	for h in helpers:
		out.append({"kind": "helper", "id": h, "coins": int(helper_def(h).coins), "owned": owns_helper(h)})
	return out


## what of that is not owned yet
static func missing(level_id: String) -> Array:
	return needs(level_id).filter(func(n): return not bool(n.owned))


## who (and what) the player picked to bring along to a part; kept, so a replay asks nothing again
static func picked(level_id: String) -> Array:
	return _st().get("picks", {}).get(level_id, [])


static func pick(level_id: String, id: String, on := true) -> void:
	if not _st().has("picks"):
		_st()["picks"] = {}
	var list: Array = picked(level_id).duplicate()
	list.erase(id)
	if on:
		list.append(id)
	_st().picks[level_id] = list
	Economy._save()
