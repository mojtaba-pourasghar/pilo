class_name Economy
extends RefCounted
## The economy core (TASK_17, static class `Economy` (not an autoload: the test robots run as `-s` scripts, which see no autoloads); numbers in data/economy.json, state in user://economy.json (EC_PATH env
## overrides; deeds are stored separately)). No UI, no real payments: request_purchase / request_rewarded_ad are placeholders that
## answer "soon" and call the parent gate hook. FREE_MODE=1 (env, for the test robots) makes every level free and lifeless.
## API: can_enter(level_id) · on_enter(level_id) · on_death(level_id)->bool (continue possible?) · on_finish(stats)->result
##      hearts() · next_heart_in() · coins() · diamonds() · add_coins(n) · spend_coins(n) · add_heart(n) · request_purchase(item) ...

static var listeners: Array = []        ## Callables called when anything changes (HUD)
static var on_heart_lost: Array = []
static var on_result: Array = []


const CHAPTER_BONUS_COINS := 100
const CHAPTER_BONUS_DIAMONDS := 2


static func _emit(list: Array, arg = null) -> void:
	for c in list.duplicate():
		if not (c as Callable).is_valid():
			list.erase(c)                     # its level/HUD was freed (TASK_25: a dead listener raised a script error)
			continue
		if arg == null:
			(c as Callable).call()
		else:
			(c as Callable).call(arg)

static var cfg: Dictionary = {}
static var state: Dictionary = {}
static var _ready_done := false
static var _deaths := 0                 ## deaths in the running level
static var _continues := 0
static var _hits := 0                   ## hurts in the running level (TASK_25)
static var _entered := ""


static func _ensure() -> void:
	if _ready_done:
		return
	_ready_done = true
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/economy.json"))
	_load()


static func _path() -> String:
	var p := OS.get_environment("EC_PATH")
	return p if p != "" else "user://economy.json"


static func free_mode() -> bool:
	_ensure()
	return Dev.env("FREE_MODE") != ""


static func _load() -> void:
	state = {"coins": int(cfg.start_coins), "diamonds": 0, "hearts": int(cfg.start_hearts), "regen_at": 0.0, "stars": {}, "dew_total": 0, "clockets_total": 0, "finished": {}, "arrows": int(cfg.get("start_arrows", 12))}
	if FileAccess.file_exists(_path()):
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path()))
		if v is Dictionary:
			state.merge(v, true)
	_regen()


static func _save() -> void:
	var f := FileAccess.open(_path(), FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(state))


static func _now() -> float:
	return Time.get_unix_time_from_system()


## Hearts come back one per `heart_regen_seconds` of REAL device time (also while the game is closed).
static func _regen() -> void:
	var mx := int(cfg.hearts_max)
	if int(state.hearts) >= mx:
		state.regen_at = 0.0
		return
	if float(state.regen_at) <= 0.0:
		state.regen_at = _now()
		return
	var gain := int((_now() - float(state.regen_at)) / float(cfg.heart_regen_seconds))
	if gain > 0:
		state.hearts = mini(mx, int(state.hearts) + gain)
		state.regen_at = 0.0 if int(state.hearts) >= mx else float(state.regen_at) + gain * float(cfg.heart_regen_seconds)
		_emit(listeners)


static func hearts() -> int:
	_ensure()
	_regen()
	return int(state.hearts)


static func coins() -> int:
	_ensure()
	return int(state.coins)


static func diamonds() -> int:
	_ensure()
	return int(state.diamonds)


## Seconds until the next heart (0 when full).
static func next_heart_in() -> float:
	_ensure()
	_regen()
	if int(state.hearts) >= int(cfg.hearts_max) or float(state.regen_at) <= 0.0:
		return 0.0
	return maxf(0.0, float(cfg.heart_regen_seconds) - (_now() - float(state.regen_at)))


static func add_coins(n: int) -> void:
	_ensure()
	state.coins = int(state.coins) + n
	_save()
	_emit(listeners)


static func add_diamonds(n: int) -> void:
	_ensure()
	state.diamonds = int(state.diamonds) + n
	_save()
	_emit(listeners)


static func spend_coins(n: int) -> bool:
	_ensure()
	if int(state.coins) < n:
		return false
	state.coins = int(state.coins) - n
	_save()
	_emit(listeners)
	return true


static func add_heart(n := 1) -> void:
	_ensure()
	state.hearts = clampi(int(state.hearts) + n, 0, int(cfg.hearts_max) * 2)
	_save()
	_emit(listeners)


## TASK_37 row 2 (rule 20): Arsam's light arrows are spent, one a shot; found in the levels (packs of 3-5) and bought with coins.
static func arrows() -> int:
	_ensure()
	return int(state.get("arrows", int(cfg.get("start_arrows", 12))))


static func set_arrows(n: int) -> void:
	_ensure()
	if int(state.get("arrows", -1)) == maxi(n, 0):
		return
	state.arrows = maxi(n, 0)
	_save()
	_emit(listeners)


## a pack of the shop: [arrows, coins]. Returns true when bought.
static func buy_arrows(pack: int) -> bool:
	_ensure()
	var packs: Array = cfg.get("arrow_packs", [])
	if pack < 0 or pack >= packs.size():
		return false
	if not spend_coins(int(packs[pack][1])):
		return false
	set_arrows(arrows() + int(packs[pack][0]))
	return true


## Hearts for coins / diamonds (the prices are placeholders, data/economy.json). Returns true when bought.
static func buy_heart_coins() -> bool:
	_ensure()
	if int(state.hearts) >= int(cfg.hearts_max):
		return false
	if not spend_coins(int(cfg.heart_price_coins)):
		return false
	add_heart(1)
	return true


static func buy_heart_diamonds() -> bool:
	_ensure()
	var n := int(cfg.heart_price_diamonds)
	if int(state.hearts) >= int(cfg.hearts_max) or int(state.diamonds) < n:
		return false
	state.diamonds = int(state.diamonds) - n
	add_heart(1)
	return true


static func is_free(level_id: String) -> bool:
	_ensure()
	return free_mode() or (cfg.free_levels as Array).has(level_id)


static func can_enter(level_id: String) -> bool:
	_ensure()
	if is_free(level_id):
		return true
	return hearts() >= int(cfg.entry_hearts) or coins() >= int(cfg.entry_coins_alternative)


static func on_enter(level_id: String) -> bool:
	_ensure()
	_hits = 0
	_deaths = 0
	_continues = 0
	_entered = level_id
	if is_free(level_id):
		return true
	if hearts() >= int(cfg.entry_hearts):
		state.hearts = int(state.hearts) - int(cfg.entry_hearts)
		if float(state.regen_at) <= 0.0:
			state.regen_at = _now()
	elif coins() >= int(cfg.entry_coins_alternative):
		state.coins = int(state.coins) - int(cfg.entry_coins_alternative)
	else:
		return false
	_save()
	_emit(listeners)
	return true


## A loss (a fall): level 1 costs nothing; later levels take a heart; returns true when the player may CONTINUE from the
## checkpoint (up to `continue_max` times, each continue costs a heart - or an ad / purchase later). Story paths never need money.
static func on_death(level_id: String) -> bool:
	_ensure()
	_deaths += 1
	if is_free(level_id):
		return true
	state.hearts = maxi(0, int(state.hearts) - int(cfg.death_hearts))
	if float(state.regen_at) <= 0.0:
		state.regen_at = _now()
	_save()
	_emit(on_heart_lost)
	_emit(listeners)
	_continues += 1
	return _continues <= int(cfg.continue_max) and (int(state.hearts) > 0)


## TASK_25: a hit by an enemy or a dangerous obstacle takes one heart (level 1 of both parts takes none). Returns the hearts left.
## It is NOT a death (`deaths` and the continue counter are the falls); at 0 hearts the level sends the hero back to the checkpoint and
## shows the out-of-hearts screen.
static func on_hit(level_id: String) -> int:
	_ensure()
	_hits += 1
	if (cfg.free_levels as Array).has(level_id):
		return hearts()
	state.hearts = maxi(0, int(state.hearts) - int(cfg.hit_hearts))
	if float(state.regen_at) <= 0.0:
		state.regen_at = _now()
	_save()
	_emit(on_heart_lost)
	_emit(listeners)
	return int(state.hearts)


static func hits() -> int:
	return _hits


static func deaths() -> int:
	return _deaths


static func stars_for(stats: Dictionary) -> int:
	_ensure()
	var r: Dictionary = cfg.star_rules
	var dew_total := maxf(float(stats.get("dew_total", 1)), 1.0)
	var f: float = float(stats.get("dew", 0)) / dew_total
	var s := 1
	if f >= float(r["2_dew_fraction"]) and int(stats.get("deaths", 0)) <= int(r["2_max_deaths"]):
		s = 2
		if f >= float(r["3_dew_fraction"]) and int(stats.get("clockets", 0)) >= int(r["3_clockets"]) and int(stats.get("deaths", 0)) <= int(r["3_max_deaths"]):
			s = 3
	return s


## Q139: the finish reward of a part (larger from level 3 on) and the coins for freeing its guardian (0 before level 3).
static func level_no(lid: String) -> int:
	var m := RegEx.create_from_string("_l(\\d+)_").search(lid)
	return int(m.get_string(1)) if m != null else 0


static func finish_reward(lid: String, part: String) -> int:
	_ensure()
	if level_no(lid) >= 3 and cfg.has("finish_reward_from_l3"):
		return int(cfg.finish_reward_from_l3[part])
	return int(cfg.finish_reward[part])


static func guardian_reward(lid: String) -> int:
	_ensure()
	return int(cfg.get("guardian_reward", 0)) if level_no(lid) >= int(cfg.get("guardian_reward_from", 3)) else 0


## stats: {level_id, part ("a"|"b"), dew, dew_total, clockets, deaths}. Returns {stars, coins, dew, clockets, diamonds, repeat}.
static func on_finish(stats: Dictionary) -> Dictionary:
	_ensure()
	var lid := String(stats.get("level_id", _entered))
	var st := stars_for(stats)
	var repeat: bool = int(state.finished.get(lid, 0)) > 0
	var mult: float = float(cfg.repeat_multiplier) if repeat else 1.0
	var dew := int(stats.get("dew", 0)) + int(stats.get("dew_extra", 0))     # (Q151: hidden dew pays, but stars_for() above never saw it)
	var clk := int(stats.get("clockets", 0))
	var coins_got := int(round((dew * float(cfg.dew_to_coin) + clk * float(cfg.clocket_coins)) * mult))
	coins_got += int(round(float(finish_reward(lid, String(stats.get("part", "a")))) * mult))
	var best: int = int(state.stars.get(lid, 0))
	var dia := 0
	if st > best:
		for k in range(best + 1, st + 1):
			coins_got += int(cfg.star_rewards[str(k)])
		if st >= 3:
			dia = int(cfg.star3_diamonds)
			if not is_free(lid):
				state.hearts = mini(int(cfg.hearts_max) * 2, int(state.hearts) + int(cfg.star3_refund_hearts))
	if lid == "ch01_l8_b" and not repeat:            # the chapter-1 bonus (first time only); the numbers are provisional
		coins_got += CHAPTER_BONUS_COINS
		dia += CHAPTER_BONUS_DIAMONDS
	state.stars[lid] = maxi(best, st)
	state.finished[lid] = int(state.finished.get(lid, 0)) + 1
	state.coins = int(state.coins) + coins_got
	state.diamonds = int(state.diamonds) + dia
	state.dew_total = int(state.dew_total) + dew
	state.clockets_total = int(state.clockets_total) + clk
	_save()
	Daily.record(dew, st)
	_emit(listeners)
	var res := {"stars": st, "coins": coins_got, "dew": dew, "clockets": clk, "diamonds": dia, "repeat": repeat}
	_emit(on_result, res)
	return res


## Placeholders: no real payment or ad exists yet (the screens have no design); both call the parent gate hook and answer "soon".
static func request_purchase(item: String) -> String:
	_parent_gate()
	return "soon"


static func request_rewarded_ad() -> String:
	_parent_gate()
	return "soon"


static func _parent_gate() -> void:
	pass          # the gate is a screen (ParentGate, scripts/ui/parent_gate.gd); the UI asks it BEFORE calling request_purchase
