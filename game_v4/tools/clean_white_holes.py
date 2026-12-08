#!/usr/bin/env python3
"""Q54 (white rims): the middle and near layers of level 1 were cut from white paper, and the paper shut INSIDE the painting (between
leaves, grass blades, hanging moss) stayed white. Removes those holes. The layers with real white daisies are left alone.
  python tools/clean_white_holes.py      (run again after tools/pack_l1.py rebuilds art/world)"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

W = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "world")
LAYERS = ["l1_grey_L3", "l1_grey_L6", "l1_dawn_L3", "l1_dawn_L6", "l1_cage_L3", "l1_cage_L6", "l1_pond_L6", "l1_under_L6",
          "l1_garden_L3", "l1_garden_L6", "l1_trunk_L3", "l1_trunk_L6"]

for n in LAYERS:
    p = os.path.join(W, n + ".png")
    a = np.array(Image.open(p).convert("RGBA"))
    rgb = a[..., :3].astype(int)
    pale = (rgb.max(-1) - rgb.min(-1)) <= 18
    core = (a[..., 3] > 60) & (rgb.min(-1) >= 238) & pale
    lab, k = ndi.label(core)
    if k == 0:
        continue
    size = ndi.sum(core, lab, np.arange(1, k + 1))
    hole = np.isin(lab, np.nonzero(size > 24)[0] + 1)
    # the soft pale ring around a hole goes with it
    ring = ndi.binary_dilation(hole, iterations=2) & ~hole & (rgb.min(-1) >= 205) & pale
    alpha = a[..., 3].astype(float)
    alpha[hole] = 0.0
    alpha[ring] *= 0.3
    a[..., 3] = alpha.astype("uint8")
    Image.fromarray(a).save(p)
    print(n, int(hole.sum()), "px")

# TASK_28 row 1: the evening / night / dawn layers have real white daisies, so only two places are cleaned: the fork of the tree
# and the pale rests along the ground line (box = x0, y0, x1, y1 of the 1280x800 strip)
for n in ["l1_dusk_L3", "l1_night_L3", "l1_mdawn_L3"]:
    p = os.path.join(W, n + ".png")
    a = np.array(Image.open(p).convert("RGBA"))
    rgb = a[..., :3].astype(int)
    inbox = np.zeros(a.shape[:2], bool)
    for x0, y0, x1, y1 in [(835, 462, 895, 510), (0, 622, 1280, 650)]:
        inbox[y0:y1, x0:x1] = True
    hole = inbox & (a[..., 3] > 40) & (rgb.min(-1) >= 225) & ((rgb.max(-1) - rgb.min(-1)) <= 28)
    ring = ndi.binary_dilation(hole, iterations=2) & ~hole & (rgb.min(-1) >= 195) & inbox
    alpha = a[..., 3].astype(float)
    alpha[hole] = 0.0
    alpha[ring] *= 0.3
    a[..., 3] = alpha.astype("uint8")
    Image.fromarray(a).save(p)
    print(n, "fork and ground line", int(hole.sum()), "px")
