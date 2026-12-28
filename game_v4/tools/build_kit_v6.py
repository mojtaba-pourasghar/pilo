#!/usr/bin/env python3
"""Step 129 (Q174 row 7): the wood, rope and stone of the V6 props (platforms, scaffolds, scale, levers ...) cut from the owner's own
painted kits (art/v3, art/props, art/l1): art/kit_v6/old/*.png (warm) and art/kit_v6/new/*.png (the same, greyed: the later world).
Read by scripts/v6/kit_art.gd. Nothing is drawn here: only cut, turned, joined and toned."""
import os
from PIL import Image, ImageEnhance, ImageOps

HERE = os.path.dirname(os.path.abspath(__file__))
A = os.path.join(HERE, "..", "art")
OUT = os.path.join(A, "kit_v6")
R = "v3/rope_bridge_v3/%02d.png"
T = "v3/trunk_kit_v3/%02d.png"


def im(p):
    i = Image.open(os.path.join(A, p)).convert("RGBA")
    return i.crop(i.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())


def biggest(i):
    """only the largest piece of a cut (the sheets' neighbours leave crumbs)"""
    import cv2, numpy as np
    a = np.array(i)
    n, lab, st, _ = cv2.connectedComponentsWithStats((a[:, :, 3] > 30).astype("uint8"))
    a[:, :, 3] = np.where(lab == 1 + int(np.argmax(st[1:, 4])), a[:, :, 3], 0)
    o = Image.fromarray(a)
    return o.crop(o.getbbox())


def no_paper(i):
    """the sheet's white seen through a ring"""
    o = i.copy()
    px = o.load()
    for y in range(int(o.height * 0.3)):
        for x in range(o.width):
            r, g, b, a = px[x, y]
            if min(r, g, b) > 205:
                px[x, y] = (r, g, b, 0)
    return o


def part(i, x0, y0, x1, y1):
    return i.crop((int(i.width * x0), int(i.height * y0), int(i.width * x1), int(i.height * y1)))


def tall_loop(i):
    """a strip that repeats downwards without a seam: itself and its mirror"""
    o = Image.new("RGBA", (i.width, i.height * 2))
    o.paste(i, (0, 0))
    o.paste(ImageOps.flip(i), (0, i.height))
    return o


post = im(R % 5)
trunk = im(T % 4)
plank = [im(R % k).rotate(90, expand=True) for k in (0, 1, 2)]
WHAT = {
    "plank_a": plank[0], "plank_b": plank[1], "plank_c": plank[2],
    "beam": im("v3/long_branches_v4/01.png"), "beam_moss": im("v3/long_branches_v4/00.png"), "bough": im("v3/long_branches_v4/02.png"),
    "post_top": part(post, 0, 0, 1, 0.36), "post_mid": tall_loop(part(post, 0.02, 0.42, 0.98, 0.9)),
    "rope": im(R % 3), "rope_knot": im(R % 7),
    "stick": im("v3/branches_leaves_v3/02.png"), "stick_thick": im("v3/branches_leaves_v3/01.png"), "fork": im("v3/branches_leaves_v3/04.png"),
    "slab": im("v3/ground_tiles_v3/06.png"), "log": biggest(im("props/envA_old/p20.png")), "stump": biggest(im("props/envA_old/p18.png")),
    "hollow": biggest(im("props/envA_old/p19.png")), "bough_fallen": biggest(im("props/envA_old/p23.png")), "rocks": biggest(im("props/envA_old/p26.png")),
    "rock": biggest(im("props/envA_old/p25.png")), "nest": im("props/setpieces/p16.png"), "bench": im("props/setpieces/p20.png"),
    "trunk_mid": tall_loop(part(trunk, 0.0, 0.05, 1, 0.55)), "trunk_base": part(trunk, 0, 0.5, 1, 1), "crown": biggest(im("v3/garden_kit_v3/15.png")),
    "pillar": im(T % 19), "pillar_b": im(T % 20), "sluice_shut": im("props/setpieces/p02.png"), "sluice_open": im("props/setpieces/p03.png"),
    "wheel": im("props/setpieces/p00.png"), "lantern": no_paper(im("props/envB/p07.png")), "stone_wall": im("v3/ground_tiles_v3/04.png"),
    "sign_sun": part(im("props/setpieces/p05.png"), 0, 0.52, 1, 1), "clock": biggest(im("v3/l1_set_pieces_v3/04.png")), "bell": im("props/setpieces/p09.png"), "egg_nest": im("props/setpieces/p17.png"), "mushroom": biggest(im("props/envB/p04.png")),
    "crystal": biggest(im("props/envB/p08.png")), "tree_gold": biggest(im("v3/l1_set_pieces_v3/01.png")), "arch": biggest(im("v3/l1_set_pieces_v3/03.png")), "sign_plain": im("props/setpieces/p08.png"),
}


def grey(i):
    a = i.getchannel("A")
    c = ImageEnhance.Color(i.convert("RGB")).enhance(0.34)
    r, g, b = c.split()
    c = Image.merge("RGB", (r.point(lambda v: int(v * 0.80)), g.point(lambda v: int(v * 0.84)), b.point(lambda v: min(255, int(v * 0.98 + 6)))))
    c.putalpha(a)
    return c


def floor_tile(i, tone):
    """a stone floor that repeats both ways without a seam (the picture, its mirror, and both turned over), toned to its world"""
    i = i.convert("RGB")
    i = i.crop((14, 14, i.width - 14, i.height - 14))
    o = Image.new("RGB", (i.width * 2, i.height * 2))
    o.paste(i, (0, 0))
    o.paste(ImageOps.mirror(i), (i.width, 0))
    o.paste(ImageOps.flip(o.crop((0, 0, o.width, i.height))), (0, i.height))
    r, g, b = ImageEnhance.Color(o).enhance(0.75).split()
    return Image.merge("RGB", [c.point(lambda v, k=k: min(255, int(v * k))) for c, k in zip((r, g, b), tone)])


for w in ("old", "new"):
    os.makedirs(os.path.join(OUT, w), exist_ok=True)
for name, i in WHAT.items():
    i.thumbnail((520, 640))
    i.save(os.path.join(OUT, "old", name + ".png"))
    grey(i).save(os.path.join(OUT, "new", name + ".png"))
for w, tone in {"old": (0.98, 0.86, 0.62), "new": (0.62, 0.68, 0.82)}.items():
    floor_tile(Image.open(os.path.join(A, "v3/ground_tiles_v3/04.png")), tone).save(os.path.join(OUT, w, "floor.png"))
sea = im("v3/ground_tiles_v3/07.png")
sea = part(sea, 0.1, 0.0, 0.9, 0.95)
wave = Image.new("RGBA", (sea.width * 2, sea.height))
wave.paste(sea, (0, 0))
wave.paste(ImageOps.mirror(sea), (sea.width, 0))
wave.save(os.path.join(OUT, "wave.png"))
print(len(WHAT), "pieces, two worlds")


# ---- the story cards' grounds: the owner's painted scenes, layer on layer (their cut copies in art/world), never l3/
B = os.path.join(HERE, "..", "..", "art_in", "ch01", "backgrounds")
C = os.path.join(A, "cards")
os.makedirs(C, exist_ok=True)


def save(o, box, name):
    o = o.convert("RGB").crop(box)
    o = o.resize((1260, round(1260 * o.height / o.width)), Image.LANCZOS)
    o.save(os.path.join(C, name + ".jpg"), quality=86)


def scene(name, env, layers, box):
    W, H = 1680, 944
    o = Image.new("RGBA", (W, H), (120, 140, 130, 255))
    for k in layers:
        l = Image.open(os.path.join(A, "world", "env%s_%s.png" % (env, k))).convert("RGBA").resize((W, H), Image.LANCZOS)
        o.alpha_composite(l)
    save(o, box, name)


ALL = ("L0", "L1", "L3")
scene("river_old", "A_old", ("L0", "L1"), (90, 90, 1590, 800))
scene("forest_old", "A_old", ALL, (60, 60, 1620, 860))
scene("forest_new", "A_new", ALL, (60, 60, 1620, 860))
scene("valley_new", "A_new", ("L0", "L1"), (60, 80, 1620, 860))
scene("roots", "B", ALL, (60, 60, 1620, 860))
scene("wheels", "C", ALL, (60, 60, 1620, 820))
scene("mushrooms", "D", ALL, (60, 60, 1620, 820))
scene("garden", "E", ("L0", "L1"), (60, 60, 1620, 860))
scene("heart", "E", ALL, (60, 60, 1620, 860))
for n, f in {"falls": "key2_waterfall", "log": "key2_hollowlog", "canopy": "key2_canopy"}.items():
    save(Image.open(os.path.join(B, f + "_v5.png")), (40, 20, 1640, 924), n)
save(Image.open(os.path.join(B, "layers", "envC_L6_fore_v2.png")), (20, 40, 1756, 800), "water")
# Q176: a card is one whole painting: the painted grounds of level 1 as well
for n, f in {"dawn": "dawn", "garden_l1": "garden", "grey": "grey", "meadow_dawn": "meadow_dawn", "dusk": "meadow_dusk", "night": "meadow_night", "pond": "pond",
             "pond_under": "pond_under", "trunk": "trunk", "cage": "cage_cave"}.items():
    save(Image.open(os.path.join(HERE, "..", "..", "art_in", "ch01", "env", "l1_%s_far.png" % f)), (20, 10, 1580, 790), n)
