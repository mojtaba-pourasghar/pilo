#!/usr/bin/env python3
"""TASK_30 ردیف ۸: the scene-name banner as a 3-slice.  art/ui/v4/f_ribbon.png is an ARCHED ribbon; here its columns between the
medallion and the centre are shifted so the band becomes dead flat, then it is cut into  f_banner_l  (leaf end + medallion + tail),
f_banner_m (a flat, stretchable middle) and f_banner_r (the left end mirrored).  python3 tools/build_banner.py"""
import os
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "art", "ui", "v4", "f_ribbon.png")
OUT = os.path.join(HERE, "..", "art", "ui", "v4")

im = Image.open(SRC).convert("RGBA")
a = np.array(im)
H, W = a.shape[:2]
CENTRE = 224
HALF = CENTRE                       # the left half incl. the centre column
# rim top (first opaque row of the band's gold rim) per column from x=85 on
def rim_top(x):
    col = a[:, x, 3] > 128
    ys = np.where(col)[0]
    return int(ys[0]) if len(ys) else 0
xs = np.arange(85, CENTRE + 1)
tops = np.array([rim_top(int(x)) for x in xs], dtype=float)
# the arch measured at x>=95 (the leaves above the medallion hide it before): smooth it, extend linearly to 85
tops[0:10] = np.interp(xs[0:10], [95, 105], [tops[10], tops[20]]) if False else tops[0:10]
k = np.convolve(np.pad(tops, 6, mode="edge"), np.ones(13) / 13, mode="valid")
tops = np.maximum.accumulate(k[::-1])[::-1] if False else k
top_c = tops[-1]
PAD = 36
out = np.zeros((H + 2 * PAD, HALF + 1, 4), dtype=np.uint8)
for x in range(HALF + 1):
    if x < 85:
        s = 0
    else:
        w = min(1.0, (x - 85) / 45.0)              # eased in over 45 px so the medallion is not bent
        w = w * w * (3 - 2 * w)
        s = int(round((top_c - tops[x - 85]) * w))
    out[PAD + s:PAD + s + H, x] = a[:, x]
left = Image.fromarray(out)
bbox = left.getbbox()
y0, y1 = bbox[1], bbox[3]
left = left.crop((0, y0, left.width, y1))
CAP = 200
cap_l = left.crop((0, 0, CAP, left.height))
mid = left.crop((CAP, 0, CAP + 24, left.height))
cap_r = cap_l.transpose(Image.FLIP_LEFT_RIGHT)
cap_l.save(os.path.join(OUT, "f_banner_l.png"))
mid.save(os.path.join(OUT, "f_banner_m.png"))
cap_r.save(os.path.join(OUT, "f_banner_r.png"))
print("banner pieces", cap_l.size, mid.size, cap_r.size)
# preview: a short and a long banner built the same way the game does
for name, w in (("short", 2 * CAP + 40), ("long", 2 * CAP + 420)):
    p = Image.new("RGBA", (w, cap_l.height), (70, 70, 80, 255))
    p.alpha_composite(mid.resize((w - 2 * CAP + 8, mid.height)), (CAP - 4, 0))
    p.alpha_composite(cap_l, (0, 0))
    p.alpha_composite(cap_r, (w - CAP, 0))
    p.save("/tmp/banner_%s.png" % name)
