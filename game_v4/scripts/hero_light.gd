class_name HeroLight
extends RefCounted
## Keeps the hero readable against a busy or dark background (TASK_09 item 2), without redrawing him:
##   - a soft warm light under and around him (Add blend) that grows with the darkness of the place,
##   - a very fine rim light (<= 2 px on the screen) on every part of the puppet, from the upper left, in the dark.
## The strength follows WorldLayers.darkness_at(x).

const RIM := """shader_type canvas_item;
uniform float strength = 0.0;
uniform float lift = 1.0;           // a gentle brightening of the whole picture (the grandfather's dark browns)
uniform float reach = 12.0;          // texels that make ~1.5 screen px
uniform vec3 rim_color = vec3(0.96, 0.74, 0.44);      // amber, never near-white (rule 18)
varying vec4 tint;                   // the part's own modulate (COLOR in fragment already holds the picture: never multiply by it)
void vertex() { tint = COLOR; }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 d = TEXTURE_PIXEL_SIZE * reach;
	float a_up = texture(TEXTURE, UV + vec2(0.0, -d.y)).a;
	float a_left = texture(TEXTURE, UV + vec2(-d.x, 0.0)).a;
	float a_ul = texture(TEXTURE, UV + vec2(-d.x, -d.y) * 0.7).a;
	float edge = c.a * (1.0 - min(min(a_up, a_left), a_ul));
	vec3 lit = mix(c.rgb, rim_color, clamp(edge * strength, 0.0, 0.85));
	COLOR = vec4(min(lit * lift, vec3(1.0)), c.a) * tint;
}
"""

static var _rim: Shader


static func rim_shader() -> Shader:
	if _rim == null:
		_rim = Shader.new()
		_rim.code = RIM
	return _rim


## Gives every sprite of the rig a rim material; returns them (the strength is set each frame).
static func install_rim(rig: PartRig, zoom: float, lift := 1.0, head_lift := 1.0) -> Array:
	var mats := []
	var all: Array = []
	for n in rig.sprites:
		all.append(rig.sprites[n])
	var head_set := {}
	for n in rig.variants:
		for v in rig.variants[n]:
			all.append(rig.variants[n][v])
			if n == "head":
				head_set[rig.variants[n][v]] = true
	for sk in rig.skin_nodes:
		var pm := ShaderMaterial.new()
		pm.shader = rim_shader()
		var pscr: float = maxf(absf((sk.scale as Vector2).x * float(rig.call("BODY_SCALE_USED")) * zoom), 0.01)
		pm.set_shader_parameter("reach", clampf(1.5 / pscr, 2.0, 40.0))
		pm.set_shader_parameter("lift", lift)
		(sk.node as Polygon2D).material = pm
		mats.append(pm)
	for sp in all:
		var s := sp as Sprite2D
		if s == null or s.texture == null:
			continue
		var m := ShaderMaterial.new()
		m.shader = rim_shader()
		# the sprite's size on the screen: rig scale * part scale * camera zoom -> texels per screen px
		var scr: float = maxf(absf(s.scale.x * float(rig.call("BODY_SCALE_USED")) * zoom), 0.01)
		m.set_shader_parameter("reach", clampf(1.5 / scr, 2.0, 40.0))
		m.set_shader_parameter("lift", head_lift if head_set.has(s) else lift)
		s.material = m
		mats.append(m)
	return mats
