#!/usr/bin/env python3
"""Q54: the middle layer of the pond (islands, lily cluster, rocks) kept the white paper round its shapes and between the reeds.
Pale, colourless pixels near the outline, and the thin white slivers inside the reeds, become clear. Run after build_world.py.
  python tools/clean_pond_layer.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
path = os.path.join(ROOT, "art", "world", "l1_pond_L3.png")
a = np.array(Image.open(path).convert("RGBA")).astype(float)
rgb, al = a[..., :3], a[..., 3].copy()
mn, mx = rgb.min(-1), rgb.max(-1)
pale = (mn > 168) & (mx - mn < 80)
# peel: pale pixels that touch what is already clear, again and again (never deeper than 26 px: the water of the islands stays)
clear = al < 60
for _ in range(26):
    grow = ndi.binary_dilation(clear) & pale & ~clear
    if not grow.any():
        break
    clear |= grow
# white slivers of paper enclosed between the reeds: nearly pure white, taller than wide (petals are round)
lab, n = ndi.label((mn > 228) & (mx - mn < 22) & ~clear)
for i, sl in enumerate(ndi.find_objects(lab), 1):
    h, w = sl[0].stop - sl[0].start, sl[1].stop - sl[1].start
    if h >= 14 and h > 1.8 * w:
        clear[sl] |= lab[sl] == i
al[clear] = 0
soft = ndi.gaussian_filter(al, 0.9)
al = np.minimum(al, soft)
a[..., 3] = al
Image.fromarray(a.clip(0, 255).astype("uint8")).save(path)
print("cleaned", path, int(clear.sum()))
