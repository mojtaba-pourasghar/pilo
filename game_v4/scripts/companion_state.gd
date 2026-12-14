class_name CompanionState
extends RefCounted
## TASK_43 row 2: the rules of one companion while a level runs (no pictures): state (calm / move / attack / evolve), size by stage,
## the "stay" and "come" commands, the powers of data/companions.json and the energy bar filled by time sparks.
## Running out of energy only stops the powers that cost energy - the ones a puzzle needs cost nothing (rule: never a dead end).

var id := ""
var stage := 1
var state := "calm"
var command := "come"
var energy := 0.0
var _left := 0.0                  ## seconds left of a timed state
var _data: Dictionary
var _def: Dictionary


func _init(companion_id: String, at_stage := 0) -> void:
	_data = Inventory.companions()
	id = companion_id
	_def = _data.companions[id]
	stage = clampi(at_stage if at_stage > 0 else Inventory.stage(id), 1, 3)
	energy = float(_data.energy_max)


func size_px() -> float:
	return float(_data.sizes_px[stage - 1])


func name_key() -> String:
	return String(_def.names[stage - 1])


## "stay": it holds its place (a weight plate); "come": it follows again.
func order(c: String) -> bool:
	if not (_data.commands as Array).has(c):
		return false
	command = c
	return true


func can_use(power: String) -> bool:
	var p: Dictionary = _def.powers.get(power, {})
	if p.is_empty() or stage < int(p.stage) or state == "evolve":
		return false
	if p.has("only_stage") and stage != int(p.only_stage):
		return false
	return energy >= float(p.energy)


## Uses a power: returns its strength at the bought level (seconds of stun, weight ...), or 0 when it cannot be used.
func use(power: String) -> float:
	if not can_use(power):
		return 0.0
	var p: Dictionary = _def.powers[power]
	energy -= float(p.energy)
	if float(p.energy) > 0.0:
		_timed("attack")
	var lv := Inventory.companion_level(id)
	if bool(p.get("duration", false)):          # a power that lasts: 25% longer at every bought level
		return float(p.value[0]) * (1.0 + float(_data.upgrade.duration_step) * lv)
	return float(p.value[mini(lv, (p.value as Array).size() - 1)])


func collect_spark() -> void:
	energy = minf(float(_data.energy_max), energy + float(_data.energy_per_time_spark))


func evolve() -> bool:
	if stage >= 3:
		return false
	stage += 1
	_timed("evolve")
	return true


func _timed(s: String) -> void:
	state = s
	_left = float(_data.state_seconds[s])


func update(delta: float, moving := false) -> void:
	if _left > 0.0:
		_left -= delta
		if _left > 0.0:
			return
	state = "move" if moving and command == "come" else "calm"
