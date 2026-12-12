extends SceneTree
## TASK_41 row 6: a voice line id finds its recorded file by the vo_<speaker>_<id> name; a missing file is silent (no error).
const SFX := preload("res://scripts/sfx.gd")

func _init() -> void:
	var f := 0
	var n: Array = SFX.voice_names("hp_death_title")
	if not (n.has("vo_hp_death_title") and n.has("hp_death_title")):
		f += 1; print("FAIL names ", n)
	n = SFX.voice_names("a_line_nest_stage")
	if not n.has("vo_gf_a_line_nest_stage"):
		f += 1; print("FAIL speaker guess ", n)
	n = SFX.voice_names("vo_ar_b_line_key_1")
	if n.size() != 2:
		f += 1; print("FAIL vo_ id ", n)
	if SFX.voice_path("no_such_line_zzz") != "" or false:
		f += 1; print("FAIL missing file must be silent")
	print("voice_names_check: %d FAIL" % f)
	quit(1 if f > 0 else 0)
