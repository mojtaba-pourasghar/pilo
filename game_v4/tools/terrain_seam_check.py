#!/usr/bin/env python3
"""terrain_seam_check (TASK_27 row 7): the tiled ground pictures must have no visible seam where they repeat.
For every art/ground/l1*_rock.png: the wrap-around step (last column -> first column, last row -> first row) must not exceed
2x the median step between neighbouring columns/rows. For every l1*_lip.png: the same for columns (alpha-premultiplied)."""
import os, sys, glob
import numpy as np
from PIL import Image

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "ground")
bad = n = 0


def step(a, b):
    return float(np.abs(a - b).mean())


def check(name, a, axis):
    global bad, n
    n += 1
    a = a.astype(float)
    if axis == 1:
        steps = [step(a[:, i], a[:, i + 1]) for i in range(0, a.shape[1] - 1, 3)]
        wrap = step(a[:, -1], a[:, 0])
    else:
        steps = [step(a[i], a[i + 1]) for i in range(0, a.shape[0] - 1, 3)]
        wrap = step(a[-1], a[0])
    med = float(np.median(steps))
    lim = max(2.0 * med, 6.0)
    ok = wrap <= lim
    if not ok:
        bad += 1
    print("%s %-28s axis=%s wrap=%.1f limit=%.1f" % ("ok  " if ok else "SEAM", name, "x" if axis == 1 else "y", wrap, lim))


for f in sorted(glob.glob(os.path.join(D, "l1*_rock.png"))):
    a = np.array(Image.open(f).convert("RGBA"))
    check(os.path.basename(f), a[..., :3], 1)
    check(os.path.basename(f), a[..., :3], 0)
for f in sorted(glob.glob(os.path.join(D, "l1*_lip.png"))):
    a = np.array(Image.open(f).convert("RGBA")).astype(float)
    a[..., :3] *= a[..., 3:4] / 255.0
    check(os.path.basename(f), a, 1)
print("terrain_seam_check: %d checks, %d seams" % (n, bad))
sys.exit(1 if bad else 0)
