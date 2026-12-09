class_name GuideArt
extends RefCounted
## TASK_36 row 3: the ONE guide arrow of the game, from the V4 kit («جنگل ساعتی»): a brass chevron with a glowing amber face, leaves and a cog
## (art/ui/v4/g_arrow_right.png, g_arrow_up.png), a soft light halo, a gentle bob and pulse. For the four directions the right-pointing art is
## flipped (left) and the up-pointing art is flipped (down); any other angle turns the right-pointing art. No code-drawn triangles or arrows.
## Also the target ring (g_ring.png, the brass cog ring).

static var _tex := {}


static func tex(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = load("res://art/ui/v4/%s.png" % n)             # kept here: a picture loaded only inside _draw is freed before it reaches the screen
	return _tex[n]


## Draws the arrow centred at `p` (in the canvas space of `ci`) pointing along `angle` (radians, 0 = right, PI/2 = down), `size` px tall, `alpha` 0..1,
## `t` = time (the pulse). `unit` = the scale of that canvas against the screen (1 / zoom for the world canvas).
static func arrow(ci: CanvasItem, p: Vector2, angle: float, size: float, alpha: float, t: float) -> void:
	var a := wrapf(angle, -PI, PI)
	var art := "g_arrow_right"
	var rot := a
	var flip := Vector2.ONE
	if absf(a) < 0.35:
		rot = 0.0
	elif absf(a) > PI - 0.35:
		rot = 0.0
		flip = Vector2(-1.0, 1.0)
	elif absf(a + PI * 0.5) < 0.35:
		art = "g_arrow_up"
		rot = 0.0
	elif absf(a - PI * 0.5) < 0.35:
		art = "g_arrow_up"
		rot = 0.0
		flip = Vector2(1.0, -1.0)
	var tx := tex(art)
	var k := size / float(tx.get_height())
	var sz := Vector2(tx.get_width(), tx.get_height()) * k
	var pulse := 1.0 + 0.06 * sin(t * 5.0)
	var halo := BowShot._soft_dot()
	var hs := Vector2(size, size) * 1.7 * pulse
	ci.draw_set_transform(p, 0.0, Vector2.ONE)
	ci.draw_texture_rect(halo, Rect2(-hs * 0.5, hs), false, Color(1.0, 0.78, 0.32, 0.5 * alpha))
	ci.draw_set_transform(p, rot, flip * pulse)
	ci.draw_texture_rect(tx, Rect2(-sz * 0.5, sz), false, Color(1, 1, 1, alpha))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## the brass cog ring round a target, `d` = outer diameter in px
static func ring(ci: CanvasItem, p: Vector2, d: float, alpha: float, t: float) -> void:
	var tx := tex("g_ring")
	var sz := Vector2(d, d) * (1.0 + 0.04 * sin(t * 3.0))
	ci.draw_set_transform(p, t * 0.25, Vector2.ONE)
	ci.draw_texture_rect(tx, Rect2(-sz * 0.5, sz), false, Color(1, 1, 1, alpha))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
