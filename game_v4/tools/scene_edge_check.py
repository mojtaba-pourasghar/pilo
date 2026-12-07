#!/usr/bin/env python3
"""scene_edge_check (Q49-3): run on FINAL screenshots of a level, not on art pieces. A picture drawn with a box around it leaves a long,
perfectly straight vertical or horizontal step in brightness; painted things never do. Reports every straight step >= 48 px (vertical)
or >= 90 px (horizontal) outside the HUD areas.   python tools/scene_edge_check.py shot.png [shot2 ...]"""
import sys
import numpy as np
from PIL import Image


def runs(g, need):
    """g: 2D signed gradient; scan along axis 0. returns (line index, start, length) of steps with the same sign."""
    out = []
    for j in range(g.shape[1]):
        col = g[:, j]
        for sign in (1, -1):
            c = 0
            for i, v in enumerate(col * sign):
                if v > 14:
                    c += 1
                else:
                    if c >= need:
                        out.append((j, i - c, c))
                    c = 0
            if c >= need:
                out.append((j, len(col) - c, c))
    return out


def hud_mask(h, w):
    m = np.zeros((h, w), bool)
    # the HUD is anchored to the screen corners in pixels: top bar and banners, companion and ammo (bottom left), buttons (bottom right)
    m[:235, :] = True
    m[430:, :420] = True
    m[290:, w - 335:] = True
    return m


bad = 0
for f in sys.argv[1:]:
    a = np.array(Image.open(f).convert("L")).astype(float)
    h, w = a.shape
    m = hud_mask(h, w)
    gx = np.zeros_like(a)
    gx[:, 1:] = a[:, 1:] - a[:, :-1]
    gy = np.zeros_like(a)
    gy[1:] = a[1:] - a[:-1]
    gx[m] = 0
    gy[m] = 0
    found = [("vertical", x, y, n) for x, y, n in runs(gx, 48)] + [("horizontal", y, x, n) for y, x, n in runs(gy.T, 90)]
    for kind, line, start, n in found:
        print("EDGE %s %s at %s=%d from %d length %d" % (f, kind, "x" if kind == "vertical" else "y", line, start, n))
    bad += len(found)
print("scene_edge_check: %d shots, %d straight edges" % (len(sys.argv) - 1, bad))
sys.exit(1 if bad else 0)
