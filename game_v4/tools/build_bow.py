#!/usr/bin/env python3
"""TASK_06: the light bow, arrow and shot effects for Arsam (facing right), from arsam_bow_parts_v4 and projectiles_a_v4.
The painted bow has its string baked in (a cream glow): the string is drawn by code in the game, so here the string
is erased from the bow pictures (cream, low-saturation pixels), the bow is mirrored so its belly points forward (right),
and the two tips and the grip are measured. Writes art/bow/*.png and data/bow_arsam.json.
    python3 game_v4/tools/build_bow.py"""
import json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import build_rig as B  # noqa: E402
OUT = os.path.join(HERE, "..", "art", "bow"); os.makedirs(OUT, exist_ok=True)
BOW = "characters/arsam_bow_parts_v4"; PROJ = "fx/projectiles_a_v4"


def piece(sheet, i):
    return Image.open(os.path.join(B.pieces(sheet, 4, 300), "%02d.png" % i)).convert("RGBA")


def strip_string(im):
    a = np.asarray(im).copy()
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    cream = (r > 200) & (g > 190) & (b > 120) & (r - b < 110) & (g > r - 40)
    wood = (r < 200) | (g < 150)
    kill = cream & ~((r > 150) & (g < 140))
    a[..., 3] = np.where(kill, 0, a[..., 3])
    al = a[..., 3] > 60
    lab, n = ndi.label(ndi.binary_dilation(al, iterations=2))
    if n > 1:
        sz = ndi.sum(np.ones_like(lab), lab, range(1, n + 1))
        keep = lab == (int(np.argmax(sz)) + 1)
        a[..., 3] = np.where(keep, a[..., 3], 0)
    return Image.fromarray(a)


meta = {"bows": {}}
for name, idx in (("rest", 8), ("pull", 9), ("release", 10)):
    im = strip_string(piece(BOW, idx))
    im = im.transpose(Image.FLIP_LEFT_RIGHT)                 # belly forward (right), string side to the left
    bb = im.getbbox(); im = im.crop(bb)
    a = np.asarray(im)[..., 3] > 60
    ys, xs = np.where(a)
    top = (int(xs[ys.argmin()]), int(ys.min())); bot = (int(xs[ys.argmax()]), int(ys.max()))
    # grip: the middle of the bow, on the belly side (the rightmost wood at mid height)
    mid = (top[1] + bot[1]) // 2
    row = np.where(a[mid])[0]
    grip = (int(row.max()) - 8, mid)
    im.save(os.path.join(OUT, "bow_%s.png" % name))
    meta["bows"][name] = {"file": "res://art/bow/bow_%s.png" % name, "size": list(im.size), "top": top, "bottom": bot, "grip": grip}
    print(name, im.size, top, bot, grip)
for name, sheet, idx in (("arrow", BOW, 21), ("flight", PROJ, 5), ("flight2", PROJ, 6), ("hit", PROJ, 7), ("fade", PROJ, 9)):
    im = piece(sheet, idx); im.save(os.path.join(OUT, name + ".png"))
    meta[name] = {"file": "res://art/bow/%s.png" % name, "size": list(im.size)}
with open(os.path.join(HERE, "..", "data", "bow_arsam.json"), "w") as f:
    json.dump(meta, f, indent=1)
