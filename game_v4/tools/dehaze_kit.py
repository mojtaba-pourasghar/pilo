#!/usr/bin/env python3
"""Q49-3 / row 4: the foliage pieces of the env kits were painted on white and keep a pale grey-white fringe (hanging "icicles" under
the crowns, white gaps between leaves). Pale, colourless pixels become transparent. Run after cut_parts_sheet.py.
  python tools/dehaze_kit.py                 (dawn kit and the rocks/plants used in level 1 A)"""
import os, sys, glob
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SKIP = {"dawn_kit_v3": {2, 3, 4, 36}}          # clouds and the daisy are white by nature
PIECES = {"dawn_kit_v3": None, "pond_kit_v3": {24, 25}, "plants_v3": {11}}
# copies of kit pieces that the level draws as decorations
## (old_tree and the two bushes are the large sheet pieces again: tools/fix_l1_quality.py)
COPIES = {"stump_a": "dawn_kit_v3/26", "stump_b": "dawn_kit_v3/26", "stump_c": "dawn_kit_v3/27",
          "rock_a": "pond_kit_v3/25", "rock_b": "pond_kit_v3/25",
          "rock_c": "pond_kit_v3/24", "rock_s": "plants_v3/11"}


def dehaze(path):
    a = np.array(Image.open(path).convert("RGBA")).astype(float)
    rgb, al = a[..., :3], a[..., 3]
    mn, mx = rgb.min(axis=2), rgb.max(axis=2)
    # 0 = surely paint, 1 = surely leftover paper: light and with little colour
    pale = np.clip((mn - 125.0) / 45.0, 0.0, 1.0) * np.clip((85.0 - (mx - mn)) / 30.0, 0.0, 1.0)
    pale = ndi.uniform_filter(pale, 3)
    al = al * (1.0 - np.clip(pale * 1.35, 0.0, 1.0))
    al[al < 24] = 0
    a[..., 3] = al
    Image.fromarray(a.clip(0, 255).astype("uint8")).save(path)


for sheet, only in PIECES.items():
    for f in sorted(glob.glob(os.path.join(ROOT, "art", "v3", sheet, "[0-9]*.png"))):
        i = int(os.path.basename(f)[:-4])
        if (only is not None and i not in only) or i in SKIP.get(sheet, set()):
            continue
        dehaze(f)
for name, src in COPIES.items():
    Image.open(os.path.join(ROOT, "art", "v3", src + ".png")).save(os.path.join(ROOT, "art", "l1", "n", name + ".png"))
print("dehazed")
