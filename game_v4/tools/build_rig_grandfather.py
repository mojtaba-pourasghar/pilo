#!/usr/bin/env python3
"""TASK_10: the young grandfather's SIDE-VIEW rig (facing right), cut from the profile figure of
art_proc/ch01/characters/grandfather_young_model_v2.png (the 3rd of five turn-around views) because the painted parts
sheet (grandfather_young_parts_v2) is drawn from the FRONT (the style the owner rejected for Arsam). Hand-drawn cut
polygons (figure pixels), holes left by the cut-out arm and legs are filled from the cloth around them:
    torso (root, with hood and the upper cloak)   head (hair, goggles)   arm_n / arm_f (sleeve, forearm, watch glove)
    cloak_tail (the long cloak behind the legs)   thigh_n / shin_n and the far pair thigh_f / shin_f (darker)
    hammer (the work tool, from the parts sheet)
    python3 game_v4/tools/build_rig_grandfather.py"""
import json, os, sys
import numpy as np, cv2
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import build_rig as B  # noqa: E402
SRC = os.path.join(HERE, "..", "..", "art_proc", "ch01", "characters")
OUT = os.path.join(HERE, "..", "art", "rig", "grandfather"); os.makedirs(OUT, exist_ok=True)
DATA = os.path.join(HERE, "..", "data")
BOX = (690, 30, 960, 900)         # the profile figure inside the model sheet
GROUND_Y = 826                    # figure y of the soles
CX = 165                          # figure x that stands on the rig's origin

fig = Image.open(os.path.join(SRC, "grandfather_young_model_v2.png")).convert("RGBA").crop(BOX)
A = np.asarray(fig).copy()
H, W = A.shape[:2]


def poly_mask(pts):
    m = np.zeros((H, W), np.uint8)
    cv2.fillPoly(m, [np.array(pts, np.int32)], 255)
    return m > 0


alpha = A[..., 3] > 40
# a thin cream fringe of the white-background removal on the outline: drop it
rgb = A[..., :3].astype(int)
fringe = (rgb[..., 0] > 225) & (rgb[..., 1] > 225) & (rgb[..., 2] > 215) & (A[..., 3] > 0)
alpha &= ~fringe

yy, xx = np.mgrid[0:H, 0:W]
M_head = alpha & (yy < 150) & (xx > 70)
M_arm = alpha & poly_mask([(124, 200), (196, 195), (204, 262), (200, 330), (196, 360), (215, 400), (230, 440), (228, 490), (190, 497), (166, 472),
                           (158, 412), (150, 346), (128, 300), (120, 245)])
M_thigh = alpha & poly_mask([(116, 440), (214, 440), (218, 520), (213, 600), (206, 640), (199, 664), (150, 670), (112, 662), (114, 600), (118, 520)]) & ~M_arm
M_shin = alpha & (yy >= 656) & (xx >= 92) & (xx <= 285)
M_torso = alpha & ~M_head & ~M_arm & ~M_thigh & ~M_shin & ((yy < 445) | ((xx < 118) & (yy < 485)))
M_cloak = alpha & ~M_head & ~M_arm & ~M_thigh & ~M_shin & (yy >= 432) & ~(M_torso & (yy < 432))


def fill_holes(img_rgba, mask_keep, hole):
    """Inside `hole` the picture shows what the cut-out piece covered: paint it from the cloth around (Telea)."""
    rgb = np.ascontiguousarray(img_rgba[..., :3])
    h8 = (hole & ~mask_keep).astype(np.uint8) * 255
    h8 = cv2.dilate(h8, np.ones((3, 3), np.uint8))
    return cv2.inpaint(rgb, h8, 7, cv2.INPAINT_TELEA)


def piece(mask, name, fill=None):
    """Crop `mask` out of the figure; returns (Image, (x0, y0))."""
    pic = A.copy()
    if fill is not None:
        pic[..., :3] = fill
    ys, xs = np.where(mask)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    a = (mask.astype(np.uint8) * 255)
    a = cv2.GaussianBlur(a, (0, 0), 0.6)
    pic[..., 3] = np.where(mask, np.maximum(A[..., 3], 200), a * 0)
    out = Image.fromarray(pic[y0:y1, x0:x1])
    out.save(os.path.join(OUT, name + ".png"))
    return out, (int(x0), int(y0))


# the torso behind the arm: fill the arm's hole with vest / shirt cloth from around it
# the torso behind the arm: no picture of it exists. A flat vest / shirt colouring, softly blurred, with the belt line kept
torso_fill = np.ascontiguousarray(A[..., :3]).copy()
_hole = M_arm & (yy < 445)
_vest = np.array([44, 66, 60], float); _shirt = np.array([232, 214, 176], float)
_col = np.where((yy[..., None] < 250), _shirt, _vest) * np.ones((H, W, 3))
_soft = cv2.GaussianBlur(np.where(_hole[..., None], _col, torso_fill.astype(float)).astype(np.float32), (0, 0), 7)
torso_fill = np.where(_hole[..., None], _soft, torso_fill).astype(np.uint8)
cloak_hole = (yy >= 440) & (yy < 668) & (xx >= 112) & (xx <= 220)
cloak_fill = np.ascontiguousarray(A[..., :3]).copy()
cloak_fill[cloak_hole & ~alpha | (cloak_hole & M_thigh)] = (70, 40, 22)
cloak_fill = cv2.inpaint(cloak_fill, (cloak_hole & M_thigh).astype(np.uint8) * 255, 9, cv2.INPAINT_TELEA)
M_cloak_full = M_cloak | (M_thigh & (yy < 664))          # behind the legs: cloak cloth (never outside the figure)
M_torso_full = M_torso | (M_arm & ~alpha & False)
M_torso_full = M_torso | (M_arm & (yy < 445))                    # the arm's place on the torso is filled (see torso_fill)

parts = {}
specs = [
    # name, mask, fill, parent, joint (figure px), z, tint
    ("torso", M_torso_full, torso_fill, None, (CX, 445), 30, None),
    ("head", M_head, None, "torso", (150, 148), 40, None),
    ("arm_f", M_arm, None, "torso", (160, 212), 8, [0.62, 0.58, 0.55, 1.0]),
    ("arm_n", M_arm, None, "torso", (160, 212), 50, None),
    ("cloak_tail", M_cloak_full, cloak_fill, "torso", (115, 445), 4, None),
    ("thigh_f", M_thigh, None, "torso", (165, 448), 6, [0.62, 0.58, 0.55, 1.0]),
    ("shin_f", M_shin, None, "thigh_f", (158, 664), 5, [0.62, 0.58, 0.55, 1.0]),
    ("thigh_n", M_thigh, None, "torso", (165, 448), 12, None),
    ("shin_n", M_shin, None, "thigh_n", (158, 664), 11, None),
]
offs = {}
imgs = {}
for name, mask, fill, parent, joint, z, tint in specs:
    im, off = piece(mask, name, fill)
    offs[name] = off
    imgs[name] = im
# the hammer from the parts sheet (the work tool), upright, handle at the bottom
hammer_idx = None
d = B.pieces("characters/grandfather_young_parts_v2", 4, 300)
best = None
for i in range(60):
    p = os.path.join(d, "%02d.png" % i)
    if not os.path.exists(p):
        break
    im = Image.open(p).convert("RGBA")
    if 40 < im.width < 130 and 160 < im.height < 330:
        a = np.asarray(im)[..., :3].astype(int)
        gold = ((a[..., 0] > 150) & (a[..., 1] > 110) & (a[..., 2] < 90)).mean()
        if best is None or gold > best[0]:
            best = (gold, i, im)
print("hammer piece", best[1] if best else None, "gold %.2f" % best[0] if best else "")
if best:
    hm = B.drop_strays(best[2]); hm.save(os.path.join(OUT, "hammer.png")); imgs["hammer"] = hm

man = {"who": "grandfather", "facing": "right", "units": "figure px of the profile view; ground y = 0, up is negative", "parts": {}}
for name, mask, fill, parent, joint, z, tint in specs:
    ox, oy = offs[name]
    im = imgs[name]
    if parent is None:
        at = [joint[0] - CX, joint[1] - GROUND_Y]
        pivot = [joint[0] - ox, joint[1] - oy]
    else:
        pox, poy = offs[parent]
        at = [joint[0] - pox, joint[1] - poy]
        pivot = [joint[0] - ox, joint[1] - oy]
    man["parts"][name] = {"file": "res://art/rig/grandfather/%s.png" % name, "size": list(im.size), "pivot": pivot, "parent": parent, "at": at,
                          "z": z, "rest_rot": 0.0, "source": "grandfather_young_model_v2 (profile view)", "tint": tint}
if "hammer" in imgs:
    hm = imgs["hammer"]
    man["parts"]["hammer"] = {"file": "res://art/rig/grandfather/hammer.png", "size": list(hm.size), "pivot": [hm.width // 2, int(hm.height * 0.92)],
                              "parent": "arm_n", "at": [215 - offs["arm_n"][0], 470 - offs["arm_n"][1]], "z": 52, "rest_rot": 0.0, "scale": 0.8,
                              "source": "grandfather_young_parts_v2#%02d" % best[1], "tint": None}
with open(os.path.join(DATA, "rig_grandfather.json"), "w", encoding="utf-8") as f:
    json.dump(man, f, ensure_ascii=False, indent=1)
print("grandfather", len(man["parts"]), "parts")
