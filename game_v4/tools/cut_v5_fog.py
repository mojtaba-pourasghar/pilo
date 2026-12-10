#!/usr/bin/env python3
"""TASK_39 row 1 / Q96 (V5-6b): cuts art_in/ch01/parts/fog_chaser_v5b.png (magenta) into the pieces of the smoke beast rig, art/l1/n/:
  fogv5_body (faceless smoke body with the dark crown ball), fogv5_arm_a / _arm_b (clawed arms), fogv5_tail, fogv5_eye_0..7 (frowning amber eyes: angry,
  narrow, wide, side, half shut, shut, wince, sleepy), fogv5_mouth_0..3 (snarl, roar, fangs, clenched), fogv5_puff_0..4, fogv5_crown (spikes)
  python tools/cut_v5_fog.py"""
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_ui_v4 import key_magenta

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "..", "art_in", "ch01", "parts", "fog_chaser_v5b.png")
OUT = os.path.join(ROOT, "art", "l1", "n")
rgba = key_magenta(SRC)
solid = rgba[..., 3] > 30
lab, n = ndi.label(ndi.binary_dilation(solid, iterations=4))
blobs = []
for i, sl in enumerate(ndi.find_objects(lab)):
    if sl is None or ((lab[sl] == i + 1) & solid[sl]).sum() < 150:
        continue
    cy = (sl[0].start + sl[0].stop) / 2.0
    cx = (sl[1].start + sl[1].stop) / 2.0
    blobs.append((cy, cx, i + 1, sl))
bands = [[], [], [], []]
for b in blobs:
    k = 0 if b[0] < 450 else 1 if b[0] < 600 else 2 if b[0] < 760 else 3
    bands[k].append(b)
top = sorted(bands[0], key=lambda b: b[1])
# top row: body (left), then the two arms (upper one first), the tail (right)
body = top[0]
tail = top[-1]
arms = sorted(top[1:-1], key=lambda b: b[0])
ordered = [("fogv5_body", body), ("fogv5_arm_a", arms[0]), ("fogv5_arm_b", arms[1]), ("fogv5_tail", tail)]
ordered += [("fogv5_eye_%d" % i, b) for i, b in enumerate(sorted(bands[1], key=lambda b: b[1]))]
ordered += [("fogv5_mouth_%d" % i, b) for i, b in enumerate(sorted(bands[2], key=lambda b: b[1]))]
last = sorted(bands[3], key=lambda b: b[1])
ordered += [("fogv5_puff_%d" % i, b) for i, b in enumerate(last[:-1])] + [("fogv5_crown", last[-1])]
print(len(ordered), "pieces (expected 4+8+4+6=22)")
assert len(ordered) == 22, [len(b) for b in bands]
for name, (_, _, idx, sl) in ordered:
    m = ndi.binary_dilation(lab == idx, iterations=4)
    p = rgba.copy()
    p[..., 3] = np.where(m, p[..., 3], 0)
    Image.fromarray(p[sl]).save(os.path.join(OUT, name + ".png"))
    print(name, p[sl].shape[1], p[sl].shape[0])
