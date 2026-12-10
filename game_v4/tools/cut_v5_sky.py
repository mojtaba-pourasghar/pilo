#!/usr/bin/env python3
"""TASK_38 row 3 / Q95 (V5-13): cuts art_in/ch01/backgrounds/sky_life_v5.png (a WHITE ground, not magenta) into art/world/sky_life/*.png.
The ground is taken out with 'colour to alpha' (the pigment over white is unmixed: alpha from how far the pixel is from white, the colour
recovered from the blend), NOT a flood fill, so soft cloud edges leave no white halo on a dark sky (rule 18). Pieces:
  cloud_0..5, streak_0..2, bird_0..3 (four wing positions), leaf_0..7, seed_0..4, fly_0..3 (butterflies), glint_0..3
  python tools/cut_v5_sky.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "..", "art_in", "ch01", "backgrounds", "sky_life_v5.png")
OUT = os.path.join(ROOT, "art", "world", "sky_life")
os.makedirs(OUT, exist_ok=True)

a = np.array(Image.open(SRC).convert("RGB")).astype(float)
mn = a.min(axis=2)
lin = np.clip((255.0 - mn) / 255.0, 0.0, 1.0)                      # how far from white (the least covered channel)
# the pale cream of the clouds would become nearly invisible with a pure unmix: lift the alpha, keep the unmixed pigment
SOFT = {"cloud": (0.015, 4.2, 0.10), "streak": (0.02, 3.5, 0.10), "seed": (0.03, 5.0, 0.08)}   # (floor, gain, bleed threshold)
OBJ = (0.04, 9.0, 0.35)
solid = lin > 0.05
lab, n = ndi.label(ndi.binary_dilation(solid, iterations=4))
bands = [260, 430, 580, 700, 840, 990, 1090, 1264]
names = ["cloud"] * 6 + ["streak"] * 3 + ["bird"] * 4 + ["leaf"] * 8 + ["seed"] * 5 + ["fly"] * 4 + ["glint"] * 4
blobs = []
for i, sl in enumerate(ndi.find_objects(lab)):
    if sl is None:
        continue
    m = (lab[sl] == i + 1) & solid[sl]
    if m.sum() < 25:
        continue
    cy = (sl[0].start + sl[0].stop) / 2.0
    band = next(k for k, e in enumerate(bands) if cy < e)
    blobs.append((band, sl[1].start, i + 1, sl))
blobs.sort(key=lambda b: (b[0], b[1]))
print(len(blobs), "pieces; expected", len(names))
assert len(blobs) == len(names)
count = {}
for (band, x0, idx, sl), kind in zip(blobs, names):
    if kind == "glint":
        continue                                            # (the glints are soft dots made in code: a ring on white would become a hole)
    k = count.get(kind, 0)
    count[kind] = k + 1
    fl, gain, thr = SOFT.get(kind, OBJ)
    m = ndi.binary_dilation(lab == idx, iterations=2)
    # alpha: from how far the pixel is from white; colour: the picture's own colour, but the soft rim takes the colour of the nearest
    # solid pixel (never the whitish blend) so a dark sky shows no white fringe (rule 18)
    al = np.clip((lin - fl) * gain, 0.0, 1.0) * m
    core = (lin > thr) & m
    idxs = ndi.distance_transform_edt(~core, return_distances=False, return_indices=True)
    rgb = np.where(core[..., None], a, a[idxs[0], idxs[1]])
    piece = np.dstack([rgb, al * 255.0])
    pad = 4
    ys = slice(max(sl[0].start - pad, 0), sl[0].stop + pad)
    xs = slice(max(sl[1].start - pad, 0), sl[1].stop + pad)
    im = Image.fromarray(np.clip(piece[ys, xs], 0, 255).astype(np.uint8), "RGBA")
    im.save(os.path.join(OUT, "%s_%d.png" % [kind, k] if False else "%s_%d.png" % (kind, k)))
    print(kind, k, im.size)
