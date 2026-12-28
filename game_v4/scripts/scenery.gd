class_name Scenery
extends RefCounted
## The layered look of the reference videos (docs/45 section 1-2), as code placeholders until the painted layers
## arrive (CLAUDE.md rule 10):
##   far haze forest (pale, foggy) -> big mid trunks -> a hazy BACK TIER of terrain behind the path -> light shafts
##   -> the MAIN PATH (mossy rock masses in steps, dark hollows) -> a dark blurred FOREGROUND at the frame's edge.
## One colour atmosphere per level (here: green forest morning); depth = more haze, less contrast.

const PAL := {
	"sky_top": Color("6fbf9a"), "sky_low": Color("d6efc9"), "far": Color("a9dcbc"), "mid": Color("6aae8a"), "mid_dark": Color("4f8f70"),
	"back": Color("4d8f6c"), "back_top": Color("78b874"), "moss": Color("4e9a3e"), "moss_light": Color("9fd65e"),
	"rock_top": Color("6a8f5e"), "rock_low": Color("223a2c"), "slab": Color("7c9c6a"), "crack": Color("2c4433"), "hole": Color("15261c"),
	"fg": Color("0d2419"), "fg_leaf": Color("163a27"),
}


## The main path's look: a mossy rock mass (the collision is made by the level from the same polygon).
## how far the painted grass reaches ABOVE the walking line (px). Level 1: 5, so whatever stands on the line stands IN the grass
## (TASK_28 A1; before it the grass began 4 px UNDER the line and everything looked to hang in the air).
static func surface_rise(l1 := true) -> float:
	return 5.0 if l1 else -4.0


class MossTerrain extends Node2D:
	var top: PackedVector2Array
	var depth := 1600.0

	var era := "new"                     ## which painted ground (art/ground/<era>_rock/_lip.png, tools/build_ground.py)
	var no_lip := false                  ## soil only, no grass lip (Q149 soft steps)
	var caps := true                     ## mossy cliff pieces from the kit at both ends of the run
	var cap_l := true                    ## ... the left one (not where another run continues this one)
	var cap_r := true
	var deep_caps := false               ## V6 pond parts: a second column under the first one
	var cap_soft := false                ## the run ends at the exit gate: its column is lower, rounder and fades out downward (no dark block under the gate)
	var ledge_l := 0.0                   ## > ledge: a thicker ledge ends where this one begins: the soil tapers from that (no cut between them)
	var ledge := 0.0                     ## > 0: a ledge this thick (its underside is drawn as the hanging rock edge)
	var under := PackedVector2Array()    ## a floating rock: its own underside line (left to right)
	var fog := Color(0.06, 0.12, 0.1)    ## the colour the stone melts into with depth (per environment)
	var fog_soft := false
	var mottle := false                  ## Q150 (L3 on): the deep earth keeps a stony grain instead of one flat colour
	var side_grass := false              ## (Q177, level 2 on) where a run ends its grass turns the corner and hangs down the face: no straight cut
	var wet: Array = []                  ## [[x0, x1, water y], ...]: under water the ground has no grass and no cliff columns

	func _under_water(q: Vector2) -> bool:
		for w in wet:
			if q.x >= float(w[0]) and q.x <= float(w[1]) and q.y > float(w[2]) + 14.0 and not (side_grass and w.size() > 3 and q.y > float(w[3])):      # (Q177: the ground far below a pond's own floor is dry)
				return true
		return false

	func _painted() -> bool:
		return ResourceLoader.exists("res://art/ground/%s_rock.png" % era)

	func _ready() -> void:
		if not _painted():
			return
		var rock: Texture2D = load("res://art/ground/%s_rock.png" % era)
		var lip_t: Texture2D = load("res://art/ground/%s_lip.png" % era)
		# the painted ground: the stone body (seamless both ways), darker deeper down; the mossy lip follows the curve
		var core := top                                 # (the soil keeps inside the round corners of the grass)
		var turns := side_grass and caps and not no_lip and era.begins_with("l1")
		if turns and under.is_empty():
			var inset := minf(lip_t.get_height() * 1.45, maxf(30.0, (top[top.size() - 1].x - top[0].x) * 0.4)) * 0.36
			if cap_l and not _under_water(top[0]):
				core = _trim(core, top[0].x + inset, true)
			if cap_r and not _under_water(top[top.size() - 1]):
				core = _trim(core, top[top.size() - 1].x - inset, false)
		var poly := core.duplicate()
		if not under.is_empty():
			for i in range(under.size() - 1, -1, -1):
				poly.append(under[i])
		elif ledge > 0.0:
			for i in range(core.size() - 1, -1, -1):
				poly.append(core[i] + Vector2(0, ledge + maxf(0.0, ledge_l - ledge) * (1.0 - smoothstep(0.0, 190.0, core[i].x - core[0].x)) + 30.0 + 18.0 * sin(core[i].x * 0.02)))
		else:
			poly.append(Vector2(core[core.size() - 1].x, depth))
			poly.append(Vector2(core[0].x, depth))
		var body := Polygon2D.new()
		# the grass / rock lip has a ragged top: the earth starts under it, not at the walking line (else a ruled line shows above)
		for i in core.size():
			poly[i] += Vector2(0, 14.0)
		body.polygon = poly
		body.texture = rock
		body.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		var uv := PackedVector2Array()
		var cols := PackedColorArray()
		for q in poly:
			uv.append(q / 1.4)
			var dy := q.y - _top_y(q.x)
			cols.append(Color(1, 1, 1).lerp(Color(0.12, 0.2, 0.18), clampf((dy - 30.0) / 330.0, 0.0, 1.0)))
		body.uv = uv
		# no vertex colours: on a fan of long triangles they draw visible streaks; the Shade bands darken instead
		add_child(body)
		if under.is_empty():
			var shade := Shade.new()
			shade.fog = fog
			shade.fog_soft = fog_soft
			shade.top = core
			shade.mottle = mottle
			shade.thick_l = maxf(0.0, ledge_l - ledge) if ledge > 0.0 else 0.0
			shade.near = side_grass and ledge <= 0.0
			shade.max_d = ledge + 50.0 if ledge > 0.0 else 3000.0
			add_child(shade)
		else:
			_underside()
		var lw: float = lip_t.get_height() * 1.45
		var lip := Line2D.new()
		var pts := PackedVector2Array()
		# the lip picture has transparent rows on top: put its first opaque row 4 px under the surface the hero walks on
		var first_row := 0
		var lim: Image = lip_t.get_image()
		if lim != null:
			for yy in lim.get_height():
				var cnt := 0
				for xx in range(0, lim.get_width(), 8):
					if lim.get_pixel(xx, yy).a > 0.5:
						cnt += 1
				if cnt > lim.get_width() / 8 / 2:
					first_row = yy
					break
		var lip_dy: float = -Scenery.surface_rise(true if era.begins_with("l1") else false) - float(first_row) * 1.45 + lw * 0.5
		# the grass stops at the water: the lip is drawn in as many pieces as there are dry stretches
		var stretches: Array = [PackedVector2Array()]
		var fine := top if wet.is_empty() else _subdivide(top, 24.0)
		for q in fine:
			if _under_water(q):
				if not stretches[stretches.size() - 1].is_empty():
					stretches.append(PackedVector2Array())
			else:
				stretches[stretches.size() - 1].append(q + Vector2(0, lip_dy))
		if side_grass:
			for i in stretches.size():
				stretches[i] = _rounded(stretches[i])
		pts = stretches[0]
		if turns and ledge > 0.0:
			for side in [0, 1]:                          # (the bare cut end of a pond's floor: painted boulders down its side)
				var qw: Vector2 = top[0] if side == 0 else top[top.size() - 1]
				if (cap_l if side == 0 else cap_r) and _under_water(qw):
					_boulder_side(qw, side == 0)
		if turns:
			for side in [0, 1]:
				if (side == 0 and not cap_l) or (side == 1 and not cap_r):
					continue
				var q0: Vector2 = top[0] if side == 0 else top[top.size() - 1]
				if _under_water(q0):
					continue
				var rx := minf(lw, maxf(30.0, (top[top.size() - 1].x - top[0].x) * 0.4))
				var at_x := q0.x + (rx - 10.0) * (1.0 if side == 0 else -1.0)
				var k: int = 0 if side == 0 else stretches.size() - 1
				stretches[k] = _trim(stretches[k], at_x, side == 0)
				var u0 := 0.0
				if side == 1:
					var len_ := 0.0
					for i in stretches[k].size() - 1:
						len_ += (stretches[k][i] as Vector2).distance_to(stretches[k][i + 1])
					u0 = len_ / (lw * lip_t.get_width() / lip_t.get_height())
				if stretches[k].size() < 2:
					continue
				var last: int = stretches[k].size() - 1
				var qe: Vector2 = stretches[k][0] if side == 0 else stretches[k][last]
				var qi: Vector2 = stretches[k][1] if side == 0 else stretches[k][last - 1]
				_corner(lip_t, qe, (qe - qi).normalized(), lw, side == 0, rx, u0)
			for side in [0, 1]:                          # (where the next run goes on: the band reaches under it, no notch between the two)
				var k: int = 0 if side == 0 else stretches.size() - 1
				if (cap_l if side == 0 else cap_r) or stretches[k].size() < 2 or _under_water(top[0] if side == 0 else top[top.size() - 1]):
					continue
				var last: int = stretches[k].size() - 1
				if side == 0:
					stretches[k].insert(0, (stretches[k][0] as Vector2) + ((stretches[k][0] as Vector2) - stretches[k][1]).normalized() * 16.0)
				else:
					stretches[k].append((stretches[k][last] as Vector2) + ((stretches[k][last] as Vector2) - stretches[k][last - 1]).normalized() * 16.0)
			pts = stretches[0]
		lip.points = pts
		lip.width = lw
		lip.texture = lip_t
		lip.texture_mode = Line2D.LINE_TEXTURE_TILE
		lip.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		lip.joint_mode = Line2D.LINE_JOINT_ROUND
		if ResourceLoader.exists("res://art/ground/%s_lip_b.png" % era):
			var under: Line2D = lip.duplicate()
			under.texture = load("res://art/ground/%s_lip_b.png" % era)
			add_child(under)
		if no_lip:
			return
		add_child(lip)
		for i in range(1, stretches.size()):
			if stretches[i].size() > 1:
				var more: Line2D = lip.duplicate()
				more.points = stretches[i]
				add_child(more)
		if caps:
			# the cliff ends: the kit's tall mossy column at each end (it hides the straight cut of the body)
			var col: Texture2D = load("res://art/kit/%s_04.png" % era) if ResourceLoader.exists("res://art/kit/%s_04.png" % era) else null
			if col:
				for side in [0, 1]:
					if (side == 0 and not cap_l) or (side == 1 and not cap_r):
						continue
					var q: Vector2 = top[0] if side == 0 else top[top.size() - 1]
					if _under_water(q):
						continue
					var sp := Sprite2D.new()
					sp.texture = col
					var sc := 1.45
					sp.scale = Vector2(sc * (-1.0 if side == 0 else 1.0), sc)
					sp.centered = false
					sp.offset = Vector2(-col.get_width() * 0.62, -12.0 / sc)
					sp.position = q
					if era == "new":            # this piece has 66 empty rows on top: without them its rock starts at the edge it covers
						sp.region_enabled = true
						sp.region_rect = Rect2(0, 58, col.get_width(), col.get_height() - 58)
					if cap_soft and side == 1:
						sp.scale = Vector2(sc * 1.05, sc * 0.9)
						var sh := Shader.new()
						sh.code = "shader_type canvas_item;\nvoid fragment(){ vec4 c = texture(TEXTURE, UV); float fy = 1.0 - smoothstep(0.45, 1.0, UV.y) * 0.85; vec3 moss = vec3(0.34, 0.42, 0.2); COLOR = vec4(mix(c.rgb, moss, 0.28 + 0.35 * smoothstep(0.3, 1.0, UV.y)), c.a * fy); }"
						var mat := ShaderMaterial.new()
						mat.shader = sh
						sp.material = mat
					add_child(sp)
					if deep_caps:                     # rule 25: beside a deep pond the camera goes down past the column: its rock goes on below
						var step := (sp.region_rect.size.y if sp.region_enabled else float(col.get_height())) * sc * 0.6
						for k in [1, 2, 3]:
							var more := sp.duplicate() as Sprite2D
							more.position.y += step * k
							if k % 2 == 1:            # mirrored in place, so the same stones do not stack
								more.flip_h = true
								more.offset.x = -col.get_width() * 0.38
							add_child(more)
							move_child(more, sp.get_index())

	func _boulder_side(q: Vector2, left: bool) -> void:
		var y := q.y + 26.0
		var k := 0
		while y < q.y + ledge + 60.0:
			var sp := Sprite2D.new()
			var stone := KitArt.pic("ch01_items/hazards/boulder_a")
			sp.texture = stone
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			sp.scale = Vector2.ONE * ((128.0 + 22.0 * (k % 2)) / stone.get_height())
			sp.flip_h = (k % 2 == 1) != left
			sp.rotation = 0.5 * k
			sp.position = Vector2(q.x + (10.0 - 14.0 * (k % 2)) * (1.0 if left else -1.0), y)
			sp.modulate = Color(0.62, 0.66, 0.62)
			sp.z_index = 1
			add_child(sp)
			y += 76.0
			k += 1

	## the end of the grass band: it turns a round corner on one pivot (its soil side) and hangs down the face, one unbroken picture
	func _corner(tex: Texture2D, e: Vector2, dir: Vector2, lw: float, left: bool, rx: float, u0: float) -> void:
		var s := -1.0 if left else 1.0
		var slope := clampf(atan2(dir.y, absf(dir.x)), -0.9, 0.9)     # the band's own fall where it ends: the turn starts from there
		var pivot := e + Vector2(-s * sin(slope), cos(slope)) * lw * 0.5
		var per := lw * tex.get_width() / tex.get_height()          # one picture's length along the band
		var rows: Array = []                                         # [outer, inner, u, alpha]
		var u := u0
		for i in 13:
			var a := lerpf(slope, PI * 0.5, i / 12.0)
			rows.append([pivot + Vector2(s * sin(a) * lerpf(lw, rx, i / 12.0), -cos(a) * lw), pivot, u, 1.0])
			u += (rx + lw) * 0.5 * (PI * 0.5 - slope) / 12.0 * 0.8 / per * (-1.0 if left else 1.0)
		var bottom := (e.y + ledge + 62.0) if ledge > 0.0 else maxf(depth, e.y + 620.0)
		var y := pivot.y
		var k := 0
		while y < bottom:
			y = minf(y + 40.0, bottom)
			u += 40.0 / per * (-1.0 if left else 1.0)
			k += 1
			var wob := 6.0 * sin(k * 1.7 + e.x) * minf(1.0, k * 0.5)       # (the face is not a ruled line either)
			var al := clampf((bottom - y) / 90.0, 0.0, 1.0)
			rows.append([Vector2(pivot.x + s * (rx + wob), y), Vector2(pivot.x, y), u, al])
		var verts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		for i in rows.size() - 1:
			var m: Array = rows[i]
			var n: Array = rows[i + 1]
			for c in [[m[0], m[2], 0.0, m[3]], [n[0], n[2], 0.0, n[3]], [n[1], n[2], 1.0, n[3]], [m[0], m[2], 0.0, m[3]], [n[1], n[2], 1.0, n[3]], [m[1], m[2], 1.0, m[3]]]:
				verts.append(c[0])
				uvs.append(Vector2(c[1], c[2]))
				cols.append(Color(1, 1, 1, c[3]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = cols
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance2D.new()
		mi.mesh = mesh
		mi.texture = tex
		mi.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		add_child(mi)

	## the band shortened to where its corner begins
	static func _trim(line: PackedVector2Array, x: float, left: bool) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in line.size():
			var p := line[i]
			if (p.x >= x) if left else (p.x <= x):
				out.append(p)
		if line.size() > 1:
			for i in line.size() - 1:
				if line[i].x <= x and line[i + 1].x > x:
					var at := line[i].lerp(line[i + 1], (x - line[i].x) / (line[i + 1].x - line[i].x))
					if left:
						out.insert(0, at)
					else:
						out.append(at)
		return out

	## the band's own line, its sharp bends rounded (a wide band breaks into steps on a sharp bend); both ends stay where they are
	static func _rounded(line: PackedVector2Array) -> PackedVector2Array:
		if line.size() < 3:
			return line
		var fine := _subdivide(line, 16.0)
		var out := PackedVector2Array()
		for i in fine.size():
			var r := mini(4, mini(i, fine.size() - 1 - i))
			var sum := Vector2.ZERO
			for k in range(-r, r + 1):
				sum += fine[i + k]
			out.append(sum / (2.0 * r + 1.0))
		return out

	static func _subdivide(line: PackedVector2Array, step: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in line.size() - 1:
			var n := maxi(1, int(ceil(line[i].distance_to(line[i + 1]) / step)))
			for k in n:
				out.append(line[i].lerp(line[i + 1], float(k) / n))
		out.append(line[line.size() - 1])
		return out

	## the floating rock grows darker toward its underside, has a dark rim and trailing weed
	func _underside() -> void:
		var verts := PackedVector2Array()
		var cols := PackedColorArray()
		var dark := Color(0.05, 0.14, 0.16)
		for i in under.size() - 1:
			var a := under[i]
			var b := under[i + 1]
			var ta := Vector2(a.x, _top_y(a.x) + 40.0)
			var tb := Vector2(b.x, _top_y(b.x) + 40.0)
			ta.y = minf(ta.y, a.y)
			tb.y = minf(tb.y, b.y)
			var q := [ta, tb, b, a]
			var qc := [Color(dark, 0.0), Color(dark, 0.0), Color(dark, 0.5), Color(dark, 0.5)]
			for idx in [0, 1, 2, 0, 2, 3]:
				verts.append(q[idx])
				cols.append(qc[idx])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_COLOR] = cols
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mi := MeshInstance2D.new()
		mi.mesh = m
		add_child(mi)
		var weed: Texture2D = load("res://art/v3/l1_pond_v3/09.png")
		var rng := RandomNumberGenerator.new()
		rng.seed = int(top[0].x)
		var i2 := 2
		while i2 < under.size() - 2:
			var sp := Sprite2D.new()
			sp.texture = weed
			sp.centered = false
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			var h := rng.randf_range(50.0, 120.0)
			sp.scale = Vector2.ONE * (h / weed.get_height())
			sp.flip_v = true
			sp.offset = Vector2(-weed.get_width() * 0.5, -10.0)
			sp.position = under[i2] - Vector2(0, 8)
			sp.modulate = Color(0.45, 0.66, 0.56)
			add_child(sp)
			i2 += rng.randi_range(3, 6)
		# painted boulders along the underside break its outline: no flat dark shape under the water
		var total := 0.0
		for j in under.size() - 1:
			total += under[j].distance_to(under[j + 1])
		var at := 40.0
		var walked := 0.0
		var j2 := 0
		while at < total - 40.0 and j2 < under.size() - 1:
			var seg := under[j2].distance_to(under[j2 + 1])
			if walked + seg < at:
				walked += seg
				j2 += 1
				continue
			var q := under[j2].lerp(under[j2 + 1], (at - walked) / maxf(seg, 1.0))
			var stone: Texture2D = load("res://art/l1/n/rock_%s.png" % ["a", "b", "c"][rng.randi() % 3])
			var room := q.y - _top_y(q.x)                      # never up over the grass
			var hh := minf(rng.randf_range(95.0, 150.0), room * 1.25)
			if hh > 30.0:
				var r := Sprite2D.new()
				r.texture = stone
				r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				r.scale = Vector2.ONE * (hh / stone.get_height())
				r.flip_h = rng.randf() < 0.5
				r.flip_v = true                                # hanging stone
				r.position = q - Vector2(0, hh * 0.32)
				r.modulate = Color(0.5, 0.64, 0.66)
				add_child(r)
			at += rng.randf_range(70.0, 105.0)

	func _draw() -> void:
		if _painted():
			return
		var rng := RandomNumberGenerator.new()
		rng.seed = int(top[0].x * 7.0 + top[0].y)
		var poly := top.duplicate()
		poly.append(Vector2(top[top.size() - 1].x, depth))
		poly.append(Vector2(top[0].x, depth))
		var cols := PackedColorArray()
		for q in poly:
			var ground_y := _top_y(q.x)
			cols.append(PAL.rock_top.lerp(PAL.rock_low, clampf((q.y - ground_y) / 420.0, 0.0, 1.0)))
		draw_colored_polygon(poly, PAL.rock_low)
		draw_polygon(poly, cols)
		# big rounded stone slabs under the moss, lit from above
		var x := top[0].x + 40.0
		while x < top[top.size() - 1].x - 40.0:
			var gy := _top_y(x)
			var w := rng.randf_range(90.0, 180.0)
			var h := rng.randf_range(60.0, 110.0)
			var c := Vector2(x + w * 0.5, gy + 30.0 + h * 0.5 + rng.randf_range(0.0, 30.0))
			_slab(c, Vector2(w, h), rng)
			if rng.randf() < 0.6:
				_slab(c + Vector2(rng.randf_range(-40, 40), h + rng.randf_range(10, 40)), Vector2(w * 0.8, h * 0.9), rng, 0.55)
			x += w + rng.randf_range(10.0, 50.0)
		# dark hollows deeper down
		for i in int((top[top.size() - 1].x - top[0].x) / 420.0):
			var hx := top[0].x + 200.0 + i * 420.0 + rng.randf_range(-60, 60)
			var hy := _top_y(hx) + rng.randf_range(260.0, 380.0)
			draw_set_transform(Vector2(hx, hy), 0.0, Vector2(1.0, 0.6))
			draw_circle(Vector2.ZERO, rng.randf_range(80.0, 140.0), PAL.hole)
			draw_set_transform(Vector2.ZERO)
		# moss: a thick rounded lip, a light top, drips hanging over the stone, tufts
		draw_polyline(top, PAL.moss.darkened(0.35), 46.0)
		var lip := PackedVector2Array()
		for q in top:
			lip.append(q + Vector2(0, 4))
		draw_polyline(lip, PAL.moss, 34.0)
		var hi := PackedVector2Array()
		for q in top:
			hi.append(q + Vector2(0, -6))
		draw_polyline(hi, PAL.moss_light, 10.0)
		for i in range(0, top.size(), 3):
			var q: Vector2 = top[i]
			if rng.randf() < 0.45:
				var dl := rng.randf_range(20.0, 60.0)
				draw_line(q + Vector2(0, 14), q + Vector2(0, 14 + dl), PAL.moss.darkened(0.15), rng.randf_range(8.0, 16.0))
				draw_circle(q + Vector2(0, 14 + dl), 6.0, PAL.moss.darkened(0.15))
			if rng.randf() < 0.35:
				for k in 3:
					var a := -PI * 0.5 + (k - 1) * 0.4
					draw_line(q + Vector2(0, -8), q + Vector2(0, -8) + Vector2.from_angle(a) * rng.randf_range(16, 30), PAL.moss_light, 4.0)

	func _slab(c: Vector2, s: Vector2, rng: RandomNumberGenerator, k := 1.0) -> void:
		draw_set_transform(c, rng.randf_range(-0.12, 0.12), Vector2(1.0, s.y / s.x))
		draw_circle(Vector2.ZERO, s.x * 0.5 + 4.0, PAL.crack)
		draw_circle(Vector2.ZERO, s.x * 0.5, PAL.slab.lerp(PAL.rock_low, 1.0 - k))
		draw_circle(Vector2(-s.x * 0.12, -s.x * 0.16), s.x * 0.3, PAL.slab.lightened(0.12).lerp(PAL.rock_low, 1.0 - k))
		draw_set_transform(Vector2.ZERO)

	func _top_y(x: float) -> float:
		for i in top.size() - 1:
			if x >= top[i].x and x <= top[i + 1].x:
				var t := (x - top[i].x) / maxf(top[i + 1].x - top[i].x, 0.001)
				return lerpf(top[i].y, top[i + 1].y, t)
		return top[0].y if x < top[0].x else top[top.size() - 1].y


## Darkness that grows under the mossy top (the deep rock goes almost black-green, like the hollows in the videos).
class Shade extends MeshInstance2D:
	var fog := Color(0.06, 0.12, 0.1)
	var fog_soft := false
	var top: PackedVector2Array
	var max_d := 3000.0
	var mottle := false
	static var _grain: ShaderMaterial

	## Rules 16 + 25: where the dark is almost solid, noise in WORLD space lets the painted stone show through in patches
	## and shifts the colour, so a deep slab reads as rock and not as a flat rectangle with ruled sides.
	static func _grain_material() -> ShaderMaterial:
		if _grain == null:
			var sh := Shader.new()
			sh.code = """shader_type canvas_item;
varying vec2 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	float big = n(wp / 190.0);
	float mid = n(wp / 64.0 + 17.0);
	float fine = n(wp / 17.0 + 41.0);
	float deep = smoothstep(0.55, 0.9, COLOR.a);
	COLOR.a -= deep * (0.06 + 0.30 * smoothstep(0.38, 0.78, big * 0.55 + mid * 0.45) + 0.08 * fine);
	COLOR.rgb *= 1.0 + deep * ((mid - 0.5) * 0.55 + (fine - 0.5) * 0.3);
}
"""
			_grain = ShaderMaterial.new()
			_grain.shader = sh
		return _grain

	## One mesh for the whole run (TASK_08 item 6: one draw call instead of three polygons per segment).
	func _ready() -> void:
		var dark := fog
		# the ground melts into a fog instead of standing as a dark wall: clear at the lip, thickening with depth to
		# the fog colour of the environment (pale mist in the dead forest, deep violet in the root hall)
		var bands := ([[30.0, 0.0], [110.0, 0.5], [230.0, 0.9], [3000.0, 0.96]] if fog.v < 0.3 else [[40.0, 0.0], [170.0, 0.32], [330.0, 0.74], [3000.0, 0.88]]) if fog_soft else [[60.0, 0.0], [220.0, 0.55], [460.0, 0.92], [3000.0, 0.96]]
		var verts := PackedVector2Array()
		var cols := PackedColorArray()
		if near:
			_by_distance(bands, verts, cols)
		for i in (0 if near else top.size() - 1):
			var a: Vector2 = top[i]
			var b: Vector2 = top[i + 1]
			for k in bands.size() - 1:
				var deep := max_d + thick_l * (1.0 - smoothstep(0.0, 190.0, (a.x + b.x) * 0.5 - top[0].x))
				var y0: float = minf(float(bands[k][0]), deep)
				var y1: float = minf(float(bands[k + 1][0]), deep)
				if y1 <= y0:
					continue
				var c0 := Color(dark, float(bands[k][1]))
				var c1 := Color(dark, float(bands[k + 1][1]))
				var q := [a + Vector2(0, y0), b + Vector2(0, y0), b + Vector2(0, y1), a + Vector2(0, y1)]
				var qc := [c0, c0, c1, c1]
				for idx in [0, 1, 2, 0, 2, 3]:
					verts.append(q[idx])
					cols.append(qc[idx])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_COLOR] = cols
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh = m
		if mottle and not use_parent_material:
			material = _grain_material()


	var thick_l := 0.0          ## how much thicker the ledge is where it begins (MossTerrain.ledge_l)
	var near := false           ## (Q177) the dark follows the distance to the nearest surface, walls too: no straight step of light under the foot of a wall

	func _by_distance(bands: Array, verts: PackedVector2Array, cols: PackedColorArray) -> void:
		const ROWS := 15
		var full: float = bands[bands.size() - 2][0]
		var line := MossTerrain._subdivide(top, 48.0)
		var table: Array = []
		var j0 := 0
		for p in line:
			while j0 < line.size() - 1 and line[j0].x < p.x - full:
				j0 += 1
			var j1 := j0
			var low := p.y
			while j1 < line.size() and line[j1].x <= p.x + full:
				low = maxf(low, line[j1].y)
				j1 += 1
			var reach := low - p.y + full
			var col: Array = []
			for k in ROWS + 1:
				var q := p + Vector2(0, reach * k / ROWS)
				var d := INF
				for j in range(maxi(0, j0 - 1), mini(j1, line.size() - 1)):
					d = minf(d, q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q, line[j], line[j + 1])))
				d = sqrt(d)
				var a := 0.0
				for b in bands.size() - 1:
					if d >= float(bands[b][0]):
						a = lerpf(float(bands[b][1]), float(bands[b + 1][1]), clampf((d - float(bands[b][0])) / (float(bands[b + 1][0]) - float(bands[b][0])), 0.0, 1.0))
				col.append([q, Color(fog, a)])
			col.append([Vector2(p.x, p.y + max_d), Color(fog, float(bands[bands.size() - 1][1]))])
			table.append(col)
		for i in table.size() - 1:
			for k in ROWS + 1:
				for c in [table[i][k], table[i + 1][k], table[i + 1][k + 1], table[i][k], table[i + 1][k + 1], table[i][k + 1]]:
					verts.append(c[0])
					cols.append(c[1])


## A background layer of the forest (drawn over a strip `width` wide, repeated by its ParallaxLayer).
class ForestLayer extends Node2D:
	var kind := "far"          ## sky, far, mid, back, shafts
	var width := 3200.0
	var _t := 0.0

	func _process(delta: float) -> void:
		if kind == "shafts":
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = {"sky": 1, "far": 2, "mid": 3, "back": 4, "shafts": 5}[kind]
		match kind:
			"sky":
				for i in 16:
					draw_rect(Rect2(-100, -800 + i * 140, width + 200, 142), PAL.sky_top.lerp(PAL.sky_low, i / 15.0))
			"far":
				# pale far forest in the mist: tall thin trunks and soft round crowns
				for i in 40:
					var x := rng.randf() * width
					var h := rng.randf_range(500.0, 900.0)
					draw_line(Vector2(x, 900), Vector2(x + rng.randf_range(-30, 30), 900 - h), PAL.far.darkened(0.06), rng.randf_range(10, 22))
					draw_circle(Vector2(x, 900 - h), rng.randf_range(90, 160), PAL.far)
				draw_rect(Rect2(-100, 760, width + 200, 1400), PAL.far)
			"mid":
				# huge twisted trunks with roots and drooping crowns
				for i in 7:
					var x := 200.0 + i * width / 7.0 + rng.randf_range(-80, 80)
					var w := rng.randf_range(120, 220)
					var pts := PackedVector2Array([Vector2(x - w * 1.4, 1000), Vector2(x - w * 0.5, 820), Vector2(x - w * 0.45, 150),
						Vector2(x - w * 0.9, -120), Vector2(x + w * 0.9, -120), Vector2(x + w * 0.45, 150), Vector2(x + w * 0.5, 820), Vector2(x + w * 1.5, 1000)])
					draw_colored_polygon(pts, PAL.mid_dark)
					for k in 5:
						draw_circle(Vector2(x + rng.randf_range(-260, 260), -160 + rng.randf_range(-60, 80)), rng.randf_range(140, 230), PAL.mid)
					for k in 4:
						var vx := x + rng.randf_range(-200, 200)
						draw_line(Vector2(vx, -80), Vector2(vx + rng.randf_range(-20, 20), rng.randf_range(150, 420)), PAL.mid_dark, 5.0)
				draw_rect(Rect2(-100, 960, width + 200, 1400), PAL.mid_dark)
			"back":
				# a hazy tier of terrain behind the path: stepped rock masses with moss tops
				var x := -100.0
				var y := 760.0
				var pts2 := PackedVector2Array([Vector2(-100, 2000)])
				while x < width + 100.0:
					pts2.append(Vector2(x, y))
					x += rng.randf_range(160, 380)
					pts2.append(Vector2(x, y + rng.randf_range(-20, 20)))
					y = clampf(y + rng.randf_range(-120, 120), 600.0, 860.0)
					x += rng.randf_range(20, 50)
				pts2.append(Vector2(width + 100, 2000))
				draw_colored_polygon(pts2, PAL.back)
				var top_line := PackedVector2Array()
				for i in range(1, pts2.size() - 1):
					top_line.append(pts2[i])
				draw_polyline(top_line, PAL.back_top, 20.0)
			"shafts":
				for i in 6:
					var x0 := 300.0 + i * width / 6.0
					var a := 0.05 + 0.03 * sin(_t * 0.6 + i)
					draw_colored_polygon(PackedVector2Array([Vector2(x0, -400), Vector2(x0 + 120, -400), Vector2(x0 + 520, 1100), Vector2(x0 + 260, 1100)]),
						Color(1, 1, 0.85, a))


## The dark foreground at the bottom and corners of the frame (screen space, slides faster than the path).
class Foreground extends Node2D:
	var width := 2600.0

	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 9
		for i in 14:
			var x := i * width / 14.0 + rng.randf_range(-40, 40)
			var big := rng.randf() < 0.35
			var h := rng.randf_range(90, 170) if not big else rng.randf_range(220, 320)
			_leaf_clump(Vector2(x, 760), h, rng)

	func _leaf_clump(base: Vector2, h: float, rng: RandomNumberGenerator) -> void:
		for k in 5:
			var a := -PI * 0.5 + rng.randf_range(-0.9, 0.9)
			var tip := base + Vector2.from_angle(a) * h * rng.randf_range(0.6, 1.0)
			var side := Vector2.from_angle(a).orthogonal() * h * 0.16
			var mid := base.lerp(tip, 0.5)
			draw_colored_polygon(PackedVector2Array([base, mid + side, tip, mid - side]), PAL.fg_leaf if k % 2 else PAL.fg)
		draw_circle(base + Vector2(0, 20), h * 0.35, PAL.fg)
