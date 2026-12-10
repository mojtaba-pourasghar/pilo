#!/usr/bin/env python3
"""TASK_38 row 5 / Q95 (V5-10 breathing reed + air gauge, V5-12 fierce pond fish): cuts two magenta sheets by region.
  items/reed_air_v5.png  -> art/l1/n/reed_ground.png (the glowing reed lying on the shore), reed_mouth.png (the reed in his mouth),
                            art/ui/v4/air_full|air_low|air_empty.png (the brass porthole gauge), air_bubble_0..4.png, air_pop.png (bubble burst)
  parts/pond_fish_fierce_v5.png -> art/fish/body, dorsal, tail, pect_a, pect_b, jaw_top, jaw_bottom, eye_open|half|closed|angry
  python tools/cut_v5_water.py"""
import os
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_ui_v4 import key_magenta
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
IN = os.path.join(ROOT, "..", "art_in", "ch01")

REED = {
    "l1/n/reed_ground": (40, 90, 450, 430), "l1/n/reed_mouth": (480, 190, 820, 290),
    "ui/v4/air_full": (860, 70, 1200, 430), "ui/v4/air_low": (1270, 70, 1610, 430), "ui/v4/air_empty": (230, 490, 570, 850),
    "ui/v4/air_bubble_0": (700, 530, 870, 700), "ui/v4/air_bubble_1": (880, 560, 985, 665), "ui/v4/air_bubble_2": (845, 670, 970, 795),
    "ui/v4/air_bubble_3": (715, 710, 810, 805), "ui/v4/air_bubble_4": (800, 770, 880, 845),
    "ui/v4/air_pop": (1120, 530, 1420, 820),
}
FISH = {
    "fish/body": (40, 90, 945, 440), "fish/dorsal": (960, 55, 1290, 335), "fish/tail": (1300, 50, 1650, 575),
    "fish/pect_a": (480, 410, 840, 580), "fish/pect_b": (920, 410, 1275, 580),
    "fish/jaw_top": (40, 530, 490, 700), "fish/jaw_bottom": (60, 705, 460, 870),
    "fish/eye_open": (535, 680, 755, 845), "fish/eye_half": (762, 685, 970, 840), "fish/eye_closed": (970, 690, 1170, 835), "fish/eye_angry": (1170, 685, 1375, 840),
}
for src, regions in (("items/reed_air_v5.png", REED), ("parts/pond_fish_fierce_v5.png", FISH)):
    rgba = key_magenta(os.path.join(IN, src))
    for name, (x0, y0, x1, y1) in regions.items():
        piece = rgba[y0:y1, x0:x1].copy()
        if name != "ui/v4/air_pop":                     # (a region may catch an edge scrap of its neighbour: keep only the biggest piece)
            lab, n = ndi.label(ndi.binary_dilation(piece[..., 3] > 24, iterations=4))
            if n > 1:
                sizes = ndi.sum(piece[..., 3] > 24, lab, index=np.arange(1, n + 1))
                piece[..., 3] = np.where(lab == (int(np.argmax(sizes)) + 1), piece[..., 3], 0)
        ys, xs = np.where(piece[..., 3] > 10)
        piece = piece[max(ys.min() - 3, 0):ys.max() + 4, max(xs.min() - 3, 0):xs.max() + 4]
        out = os.path.join(ROOT, "art", name + ".png")
        os.makedirs(os.path.dirname(out), exist_ok=True)
        Image.fromarray(piece).save(out)
        print(name, piece.shape[1], "x", piece.shape[0])
