extends SceneTree
## Font candidates sheet (owner's order): each row = one font, a light half and a dark half, with a title ("آفرین!"), the hint line,
## the digits, a "شروع بازی" glossy button and a dialogue bubble, all with the GameFont outline + shadow recipe.
##   OUT=file.png xvfb-run godot --path game_v4 --rendering-driver opengl3 -s res://tools/font_candidates.gd
const FONTS := [
	["Vazirmatn FD Black (current)", "res://fonts/Vazirmatn-FD-Black.ttf", {}],
	["Lalezar", "res://fonts/candidates/Lalezar-Regular.ttf", {}],
	["Estedad Black", "res://fonts/candidates/Estedad-Black.ttf", {}],
	["Estedad ExtraBold", "res://fonts/candidates/Estedad-ExtraBold.ttf", {}],
	["Rakkas", "res://fonts/candidates/Rakkas-Regular.ttf", {}],
	["Baloo Bhaijaan 2 ExtraBold", "res://fonts/candidates/BalooBhaijaan2-VF.ttf", {"wght": 800}],
	["Changa ExtraBold", "res://fonts/candidates/Changa-VF.ttf", {"wght": 800}],
	["Lemonada Bold", "res://fonts/candidates/Lemonada-VF.ttf", {"wght": 700}],
	["El Messiri Bold", "res://fonts/candidates/ElMessiri-VF.ttf", {"wght": 700}],
	["Cairo Black", "res://fonts/candidates/Cairo-VF.ttf", {"wght": 900}],
	["Mada Black", "res://fonts/candidates/Mada-VF.ttf", {"wght": 900}],
]
const ROW := 250.0
const HALF := 800.0


func _lbl(parent: Control, text: String, font: Font, size: int, pos: Vector2, light: bool, w := 360.0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("fff6dc"))
	l.add_theme_constant_override("outline_size", maxi(4, int(size * 0.16)))
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.16, 0.95))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.4))
	l.add_theme_constant_override("shadow_offset_y", maxi(2, int(size * 0.07)))
	l.position = pos
	l.size = Vector2(w, size * 1.6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


func _panel(parent: Control, r: Rect2, col: Color, radius: int, border := Color(0, 0, 0, 0)) -> void:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(3 if border.a > 0.0 else 0)
	p.add_theme_stylebox_override("panel", sb)
	p.position = r.position
	p.size = r.size
	parent.add_child(p)


func _init() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(int(HALF * 2), int(ROW * FONTS.size()))
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var top := Control.new()
	top.size = Vector2(vp.size)
	vp.add_child(top)
	for i in FONTS.size():
		var f: Array = FONTS[i]
		var font: Font
		if f[2].is_empty():
			font = load(f[1])
		else:
			var fv := FontVariation.new()
			fv.base_font = load(f[1])
			fv.variation_opentype = f[2]
			font = fv
		for h in 2:
			var light := h == 0
			var x0 := h * HALF
			var y0 := i * ROW
			var bg := ColorRect.new()
			bg.color = Color("cfe3a8") if light else Color("14182e")
			bg.position = Vector2(x0, y0)
			bg.size = Vector2(HALF, ROW)
			top.add_child(bg)
			var name := Label.new()
			name.text = String(f[0])
			name.position = Vector2(x0 + 8, y0 + 4)
			name.add_theme_font_size_override("font_size", 16)
			name.add_theme_color_override("font_color", Color.BLACK if light else Color.WHITE)
			top.add_child(name)
			_lbl(top, "آفرین!", font, 64, Vector2(x0 + 10, y0 + 24), light)
			_lbl(top, "۱۲۳۴۵۶۷۸۹۰", font, 44, Vector2(x0 + 400, y0 + 30), light, 390.0)
			# the glossy button
			_panel(top, Rect2(x0 + 40, y0 + 130, 250, 80), Color("f2b632"), 40, Color("a8641a"))
			_lbl(top, "شروع بازی", font, 40, Vector2(x0 + 40, y0 + 134), light, 250.0)
			# the dialogue bubble (dark, 62 % opaque) with a body line, at the new bigger size
			_panel(top, Rect2(x0 + 320, y0 + 115, 465, 112), Color(0.04, 0.07, 0.1, 0.78), 22)
			_lbl(top, "انگشت را بکش تا بدوی", font, 34, Vector2(x0 + 330, y0 + 140), light, 445.0)
	await process_frame
	await process_frame
	await process_frame
	vp.get_texture().get_image().save_png(OS.get_environment("OUT"))
	quit()
