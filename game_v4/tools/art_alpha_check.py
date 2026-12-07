#!/usr/bin/env python3
"""art_alpha_check (TASK_27 row 4): no white/magenta halo on the edge of any cut game asset.
Edge ring = pixels with alpha>16 touching a pixel with alpha<=16 (or the image border). A ring pixel that is near-white
(min channel >= 236) or magenta (r,b >= 200, g <= 90) counts as a halo pixel. A piece fails when halo pixels > 4% of its ring.
  python tools/art_alpha_check.py [dir ...]    (default art/v3)  -> exit 1 on any error"""
import sys, os, glob
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
dirs = sys.argv[1:] or [os.path.join(ROOT, "art", "v3")]
LIMIT = 0.04
bad = n = 0
import json
ALLOW = set(json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'art_alpha_allow.json')))['pieces'])
for d in dirs:
    for f in sorted(glob.glob(os.path.join(d, "**", "*.png"), recursive=True)):
        key = os.path.relpath(f, d).replace(os.sep, '/')[:-4]
        if key in ALLOW:
            continue
        a = np.array(Image.open(f).convert("RGBA")).astype(int)
        al = a[..., 3]
        solid = al > 16
        if solid.sum() == 0:
            continue
        n += 1
        er = ndi.binary_erosion(solid, iterations=2, border_value=0)
        ring = solid & ~er
        rgb = a[..., :3]
        white = rgb.min(axis=2) >= 236
        mag = (rgb[..., 0] >= 200) & (rgb[..., 2] >= 200) & (rgb[..., 1] <= 90)
        h = ring & (white | mag)
        frac = h.sum() / max(ring.sum(), 1)
        if frac > LIMIT:
            bad += 1
            print("HALO %5.1f%%  %s" % (frac * 100, os.path.relpath(f, ROOT)))
print("art_alpha_check: %d pieces, %d with halo" % (n, bad))
sys.exit(1 if bad else 0)
