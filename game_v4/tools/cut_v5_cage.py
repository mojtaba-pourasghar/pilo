#!/usr/bin/env python3
"""TASK_39 row 1 / Q96 (V5-1 v2): cuts art_in/ch01/items/cage_states_v5.png (WHITE ground) into art/l1/n/:
  cagev5_closed (smoke inside, door tied), cagev5_half (door ajar), cagev5_open (door swung wide), cagev5_door, cagev5_knot_closed, cagev5_knot_open
The three cages share one canvas and one anchor (the middle of the rope loop at the top), so they can replace each other without a jump.
The space between the bars and every closed hole is transparent (tools/key_white.py); the violet smoke stays half transparent.
  python tools/cut_v5_cage.py"""
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from key_white import key_white

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "..", "art_in", "ch01", "items", "cage_states_v5.png")
OUT = os.path.join(ROOT, "art", "l1", "n")
rgba = key_white(SRC, hole=60, thr=228)
solid = rgba[..., 3] > 40
lab, n = ndi.label(ndi.binary_dilation(solid, iterations=6))
blobs = []
for i, sl in enumerate(ndi.find_objects(lab)):
    if sl is not None and ((lab[sl] == i + 1) & solid[sl]).sum() > 300:
        blobs.append((sl[0].start // 400, sl[1].start, i + 1, sl))
blobs.sort(key=lambda b: (b[0], b[1]))
names = ["cagev5_closed", "cagev5_half", "cagev5_open", "cagev5_door", "cagev5_knot_closed", "cagev5_knot_open"]
print(len(blobs), "pieces")
assert len(blobs) == 6, len(blobs)
pieces = []
for (_, _, idx, sl), name in zip(blobs, names):
    m = ndi.binary_dilation(lab == idx, iterations=6)
    p = rgba.copy()
    p[..., 3] = np.where(m, p[..., 3], 0)
    ys, xs = sl
    sub = p[ys, xs]
    top = sub[:25, :, 3] > 40
    cx = int(np.mean(np.nonzero(top)[1])) if top.any() else sub.shape[1] // 2
    pieces.append((name, sub, cx))
# the three cages: one canvas
L = max(c for _, _, c in pieces[:3]) + 8
R = max(s.shape[1] - c for _, s, c in pieces[:3]) + 8
Hh = max(s.shape[0] for _, s, _ in pieces[:3])
for k, (name, sub, cx) in enumerate(pieces):
    if k < 3:
        canvas = np.zeros((Hh, L + R, 4), np.uint8)
        canvas[: sub.shape[0], L - cx: L - cx + sub.shape[1]] = sub
        out = canvas
    else:
        out = sub
    Image.fromarray(out).save(os.path.join(OUT, name + ".png"))
    print(name, out.shape[1], out.shape[0], "anchor x", L if k < 3 else "-")
