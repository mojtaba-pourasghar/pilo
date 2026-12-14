class_name Inventory
extends RefCounted
## TASK_43 rows 5 and 8: what the player owns (companions, tools, upgrades) - the shop's logic without its screen (no design for it yet).
## Numbers in data/shop_items.json and data/companions.json; the state is saved inside the economy file (Economy.state.inv).
## Coins only. Every buy_/upgrade_ returns true when it happened; nothing is taken when it returns false.

static var _shop: Dictionary = {}
static var _comp: Dictionary = {}
static var _party: Dictionary = {}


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
	for k in ["companions", "tools", "self", "power", "xp", "seeds", "helpers"]:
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


## the card opens (free) once the story has reached the meeting
static func helper_open(id: String) -> bool:
	var join := String(helper_def(id).get("join_after", ""))
	return join == "" or Flow.stars(join) > 0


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
		"work_seconds": float(up.work_seconds) if lv >= 2 else 0.0,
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


static func power_level(id: String, power: String) -> int:
	return int(_st().power.get(id + "." + power, 1))


static func upgrade_power(id: String, power: String) -> bool:
	if not has_companion(id) or not _def(id).powers.has(power):
		return false
	var next := power_level(id, power) + 1
	if next > int(companions().power_levels) or not _pay(int(companions().power_upgrade_coins[str(next)])):
		return false
	_st().power[id + "." + power] = next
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
## What the level's role gates need and the player does not have yet: [{"kind": "tool"|"companion", "id", "coins"}].
## It never blocks entering the level.
static func missing(level_id: String) -> Array:
	var need: Dictionary = shop().required.get(level_id, {})
	var out := []
	for t in need.get("tools", []):
		if tool_level(t) == 0:
			out.append({"kind": "tool", "id": t, "coins": int(shop().tools[t].coins)})
	for c in need.get("companions", []):
		if not has_companion(c):
			out.append({"kind": "companion", "id": c, "coins": int(_def(c).awaken_coins)})
	return out
