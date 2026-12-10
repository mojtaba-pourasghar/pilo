#!/usr/bin/env python3
"""TASK_38 row 1 / Q95 (V5-9): cuts art_in/ch01/ui_v4/hearts_hud_v5.png (magenta) into the health HUD pieces in art/ui/v4:
  hud_frame (brass pill, green glass, 3 round slots, gear and leaves), hud_heart_full / _half / _empty, hud_spark_gain, hud_spark_crack
  python tools/cut_v5_hearts.py"""
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_ui_v4 import key_magenta

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "..", "art_in", "ch01", "ui_v4", "hearts_hud_v5.png")
OUT = os.path.join(ROOT, "art", "ui", "v4")

rgba = key_magenta(SRC)
solid = rgba[..., 3] > 24
lab, n = ndi.label(ndi.binary_dilation(solid, iterations=3))
blobs = []
for i, sl in enumerate(ndi.find_objects(lab)):
    if sl is not None and (lab[sl] == i + 1).sum() > 200:
        blobs.append((sl[0].start, sl[1].start, i + 1, sl))
# rows: the frame (top), three hearts (middle), two sparks (bottom); within a row left to right
blobs.sort(key=lambda b: (b[0] // 300, b[1]))
names = ["hud_frame", "hud_heart_full", "hud_heart_half", "hud_heart_empty", "hud_spark_gain", "hud_spark_crack"]
assert len(blobs) == len(names), len(blobs)
for (y0, x0, idx, sl), name in zip(blobs, names):
    m = ndi.binary_dilation(lab == idx, iterations=3)
    piece = rgba.copy()
    piece[..., 3] = np.where(m, piece[..., 3], 0)
    pad = 6
    ys = slice(max(sl[0].start - pad, 0), sl[0].stop + pad)
    xs = slice(max(sl[1].start - pad, 0), sl[1].stop + pad)
    im = Image.fromarray(piece[ys, xs])
    im.save(os.path.join(OUT, name + ".png"))
    print(name, im.size)
