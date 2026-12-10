#!/usr/bin/env python3
"""TASK_38 row 4 / Q95 (V5-11): cuts art_in/ch01/fx/enemy_shot_v5.png (BLACK ground, for ADDITIVE blending) into art/enemy_fx/v5/*.png.
Black adds nothing when blended additively, so the pieces keep their colours and get alpha = the brightest channel (a soft rim, no hard edge).
  shot_bolt_0..2 (short / mid / long smoke bolt), shot_orb_0..2 (the charge before a shot, small / mid / big), shot_hit_0..3 (four stages of the
  burst), shot_trail (a tileable smoke trail), shot_spark_0..4
  python tools/cut_v5_shot.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "..", "art_in", "ch01", "fx", "enemy_shot_v5.png")
OUT = os.path.join(ROOT, "art", "enemy_fx", "v5")
os.makedirs(OUT, exist_ok=True)

a = np.array(Image.open(SRC).convert("RGB")).astype(float)
lum = a.max(axis=2) / 255.0
solid = lum > 0.06
lab, n = ndi.label(ndi.binary_dilation(solid, iterations=18))
bands = [270, 720, 1010, 1264]
names = ["shot_bolt"] * 3 + ["shot_orb"] * 3 + ["shot_hit"] * 4 + ["shot_trail"] + ["shot_spark"] * 5
blobs = []
for i, sl in enumerate(ndi.find_objects(lab)):
    if sl is None or (lab[sl] == i + 1).sum() < 40:
        continue
    cy = (sl[0].start + sl[0].stop) / 2.0
    band = next(k for k, e in enumerate(bands) if cy < e)
    blobs.append((band, sl[1].start, i + 1, sl))
blobs.sort(key=lambda b: (b[0], b[1]))
print(len(blobs), "pieces; expected", len(names))
assert len(blobs) == len(names)
count = {}
for (band, x0, idx, sl), kind in zip(blobs, names):
    k = count.get(kind, 0)
    count[kind] = k + 1
    m = ndi.binary_dilation(lab == idx, iterations=3)
    al = np.clip(lum * 1.6, 0.0, 1.0) * m
    piece = np.dstack([a, al * 255.0])
    pad = 4
    ys = slice(max(sl[0].start - pad, 0), sl[0].stop + pad)
    xs = slice(max(sl[1].start - pad, 0), sl[1].stop + pad)
    im = Image.fromarray(np.clip(piece[ys, xs], 0, 255).astype(np.uint8), "RGBA")
    nm = "%s_%d" % (kind, k) if kind != "shot_trail" else kind
    im.save(os.path.join(OUT, nm + ".png"))
    print(nm, im.size)
