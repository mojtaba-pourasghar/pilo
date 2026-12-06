class_name GameFont
extends RefCounted
## The ONE text theme of the game (TASK font, owner's order): the fonts named in data/font_theme.json (title / body; today Lalezar / Estedad ExtraBold).
##   "title": Black + a dark outline (~16 % of the size) + a soft drop shadow - headings, buttons, numbers, counters.
##   "body":  Bold + a thin dark outline + a faint shadow - dialogue, hints, bubbles (readable on any background).
## Everything that makes a Label calls GameFont.style(label, kind). Env FONT_OLD=1 skips it (the previous look: Bold with each
## place's own outline) - only for the before/after comparison pages in docs/screens/fonts/.

static var _f := {}


static func font(weight: String) -> Font:
	if not _f.has(weight):
		var path := OS.get_environment("FONT_THEME")
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path if path != "" else "res://data/font_theme.json"))
		_f[weight] = load(String(d["title" if weight == "black" else "body"]))
	return _f[weight]


static func style(l: Label, kind: String, size := -1) -> Label:
	if OS.get_environment("FONT_OLD") != "":
		return l
	var sz := size if size > 0 else l.get_theme_font_size("font_size")
	var title := kind == "title"
	l.add_theme_font_override("font", font("black" if title else "bold"))
	l.add_theme_constant_override("outline_size", maxi(5, int(sz * 0.16)) if title else maxi(3, int(sz * 0.09)))
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.16, 0.95) if title else Color(0.1, 0.07, 0.05, 0.9))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.4 if title else 0.28))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", maxi(2, int(sz * 0.07)) if title else 2)
	l.add_theme_constant_override("shadow_outline_size", maxi(2, int(sz * 0.08)) if title else 1)
	return l
