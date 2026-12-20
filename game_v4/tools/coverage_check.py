#!/usr/bin/env python3
"""TASK_39 row 2 / rule 25: COVERAGE. The photos are taken with the engine's clear colour set to MAGENTA (tests/level_shot.gd --clear): any pixel
of pure magenta is a place nothing paints over (a hole in the ground, a gap in the background, the edge of a layer). One such pixel run = FAIL.
  python tools/coverage_check.py DIR [--min 12]       DIR holds s_<x>.png photos (1280x720)"""
import glob
import os
import re
import sys
import numpy as np
from PIL import Image


def magenta(im):
    a = np.array(im.convert("RGB")).astype(int)
    return (abs(a[..., 0] - 254) <= 1) & (abs(a[..., 1] - 1) <= 1) & (abs(a[..., 2] - 253) <= 1)      # the exact clear colour (254, 1, 253): painted magenta (the cage smoke) is not it


def main():
    d = sys.argv[1]
    mn = int(sys.argv[sys.argv.index("--min") + 1]) if "--min" in sys.argv else 12
    files = sorted(glob.glob(os.path.join(d, "s_*.png")), key=lambda f: int(re.findall(r"s_(-?\d+)", f)[0]))
    bad = []
    for f in files:
        m = magenta(Image.open(f))
        n = int(m.sum())
        if n >= mn:
            ys, xs = np.nonzero(m)
            bad.append((int(re.findall(r"s_(-?\d+)", f)[0]), n, (int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max()))))
    print("coverage_check %s: %d photos, %d with uncovered (magenta) pixels" % (d, len(files), len(bad)))
    for x, n, box in bad:
        print("  FAIL hero x=%d: %d magenta px, box %s" % (x, n, box))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
