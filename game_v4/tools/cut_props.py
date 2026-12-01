#!/usr/bin/env python3
"""Cuts the transparent chapter-1 prop sheets (art_proc/ch01/backgrounds/env*_elements_v2, items/*) into pieces:
art/props/<sheet>/pNN.png in reading order (rows top->bottom, left->right) + <sheet>.json + a numbered _index.png.
  python3 game_v4/tools/cut_props.py"""
import json
import os

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.join(HERE, "..", "..")
OUT = os.path.join(HERE, "..", "art", "props")
SHEETS = {
    "envA_new": "art_proc/ch01/backgrounds/envA_elements_new_v2.png",
    "envA_old": "art_proc/ch01/backgrounds/envA_elements_old_v2.png",
    "envB": "art_proc/ch01/backgrounds/envB_elements_v2.png",
    "envC": "art_proc/ch01/backgrounds/envC_elements_v2.png",
    "items": "art_proc/ch01/items/items_obstacles_v2.png",
    "setpieces": "art_proc/ch01/items/setpieces_ch01_v2.png",
}


def cut(name: str, rel: str) -> None:
    im = Image.open(os.path.join(REPO, rel)).convert("RGBA")
    a = np.asarray(im)[..., 3] > 24
    lab, _ = ndi.label(ndi.binary_dilation(a, iterations=4))
    boxes = []
    for i, sl in enumerate(ndi.find_objects(lab)):
        if sl is None:
            continue
        ys, xs = sl
        if (a[sl] & (lab[sl] == i + 1)).sum() < 250:
            continue
        boxes.append([xs.start, ys.start, xs.stop, ys.stop])
    boxes.sort(key=lambda b: (b[1] + b[3]) / 2)
    rows, cur = [], []
    for b in boxes:
        cy = (b[1] + b[3]) / 2
        if cur and cy - np.mean([(c[1] + c[3]) / 2 for c in cur]) > max(25, 0.4 * np.mean([c[3] - c[1] for c in cur])):
            rows.append(cur)
            cur = []
        cur.append(b)
    if cur:
        rows.append(cur)
    d = os.path.join(OUT, name)
    os.makedirs(d, exist_ok=True)
    for f in os.listdir(d):
        os.remove(os.path.join(d, f))
    pieces = []
    for row in rows:
        for b in sorted(row, key=lambda b: b[0]):
            x0, y0, x1, y1 = max(0, b[0] - 2), max(0, b[1] - 2), min(im.width, b[2] + 2), min(im.height, b[3] + 2)
            fn = "p%02d.png" % len(pieces)
            im.crop((x0, y0, x1, y1)).save(os.path.join(d, fn))
            pieces.append({"file": fn, "box": [x0, y0, x1, y1]})
    json.dump({"sheet": name, "pieces": pieces}, open(os.path.join(d, name + ".json"), "w"), indent=1)
    idx = Image.new("RGBA", im.size, (60, 70, 90, 255))
    idx.alpha_composite(im)
    dr = ImageDraw.Draw(idx)
    for k, p in enumerate(pieces):
        b = p["box"]
        dr.rectangle(b, outline=(255, 220, 0), width=2)
        dr.rectangle([b[0], b[1], b[0] + 26, b[1] + 16], fill=(0, 0, 0))
        dr.text((b[0] + 3, b[1] + 2), str(k), fill=(255, 255, 0))
    idx.convert("RGB").save(os.path.join(OUT, "_index_%s.png" % name))
    print(name, len(pieces), [len(r) for r in rows])


if __name__ == "__main__":
    for n, r in SHEETS.items():
        cut(n, r)
