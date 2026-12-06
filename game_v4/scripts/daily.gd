class_name Daily
extends RefCounted
## The daily reward (a 7-day streak) and the three daily missions. State: user://daily.json (DAILY_PATH env overrides; DAILY_DATE=YYYY-MM-DD
## overrides "today", for tests). A missed day restarts the streak at day 1. All numbers are placeholders (NEEDS_OWNER_APPROVAL).
## The icons are the design's: day 1 coins, 2 heart, 3 coins, 4 sparkles (= coins), 5 coins, 6 diamond, 7 chest (= diamonds).

const REWARDS := [
	{"coins": 50}, {"hearts": 1}, {"coins": 100}, {"coins": 150}, {"coins": 200}, {"diamonds": 3}, {"diamonds": 5},
]
## Daily missions: [counter key, target, coin reward]
const MISSIONS := [["levels", 1, 20], ["dew", 30, 30], ["star3", 1, 50]]

static var _s: Dictionary = {}
static var _loaded := false


static func _path() -> String:
	var p := OS.get_environment("DAILY_PATH")
	return p if p != "" else "user://daily.json"


static func today() -> String:
	var d := OS.get_environment("DAILY_DATE")
	return d if d != "" else Time.get_date_string_from_system()


static func _day_no(date: String) -> int:
	return int(Time.get_unix_time_from_datetime_string(date + "T00:00:00") / 86400)


static func _load() -> void:
	if _loaded and OS.get_environment("DAILY_PATH") == "":
		return
	_loaded = true
	_s = {"last": "", "streak": 0, "m_date": "", "m": {"levels": 0, "dew": 0, "star3": 0}, "m_claimed": [false, false, false]}
	if FileAccess.file_exists(_path()):
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path()))
		if v is Dictionary:
			_s.merge(v, true)
	if String(_s.m_date) != today():
		_s.m_date = today()
		_s.m = {"levels": 0, "dew": 0, "star3": 0}
		_s.m_claimed = [false, false, false]


static func _save() -> void:
	var f := FileAccess.open(_path(), FileAccess.WRITE)
	f.store_string(JSON.stringify(_s))


static func can_claim() -> bool:
	_load()
	return String(_s.last) != today()


## How many days of the week are already taken (0..7) as the screen should show them.
static func claimed_days() -> int:
	_load()
	var last := String(_s.last)
	if last == "":
		return 0
	var gap := _day_no(today()) - _day_no(last)
	if gap == 0:
		return int(_s.streak)
	if gap == 1:
		return int(_s.streak) % 7
	return 0


## The day (0..6) that can be taken now, or -1 when today's is already taken.
static func current_day() -> int:
	return claimed_days() % 7 if can_claim() else -1


## Takes today's reward (returns the reward dictionary, or {} when already taken).
static func claim() -> Dictionary:
	if not can_claim():
		return {}
	var day := claimed_days() % 7
	var r: Dictionary = REWARDS[day]
	if r.has("coins"):
		Economy.add_coins(int(r.coins))
	if r.has("hearts"):
		Economy.add_heart(int(r.hearts))
	if r.has("diamonds"):
		Economy.add_diamonds(int(r.diamonds))
	_s.streak = day + 1
	_s.last = today()
	_save()
	return r


static func progress(i: int) -> int:
	_load()
	return mini(int(_s.m.get(MISSIONS[i][0], 0)), int(MISSIONS[i][1]))


static func mission_done(i: int) -> bool:
	return progress(i) >= int(MISSIONS[i][1])


static func mission_claimed(i: int) -> bool:
	_load()
	return bool(_s.m_claimed[i])


static func claim_mission(i: int) -> bool:
	_load()
	if not mission_done(i) or mission_claimed(i):
		return false
	_s.m_claimed[i] = true
	Economy.add_coins(int(MISSIONS[i][2]))
	_save()
	return true


## Called by Economy.on_finish for every finished level.
static func record(dew: int, stars: int) -> void:
	_load()
	_s.m.levels = int(_s.m.levels) + 1
	_s.m.dew = int(_s.m.dew) + dew
	if stars >= 3:
		_s.m.star3 = int(_s.m.star3) + 1
	_save()
