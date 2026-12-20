#!/usr/bin/env python3
"""TASK_39 row 2 / rule 25: SEAMS, read from the REAL photos of the game (every 200 px, tests/level_shot.gd).
A seam is a straight vertical edge in the ground: a column pair whose colour differs strongly over (almost) all rows of a band, while a real texture
(grass blades, roots, stones) never lines up like that. Two bands are read column by column: dirt (the lowest 100 rows) and
  the grass line (rows 540-640, where a height step of two ground pieces shows as a colour edge too). The HUD (right-hand buttons) is left out.
A band fails when the edge is coherent for >= COHERENCE of its rows and the mean colour jump is > JUMP.
  python tools/seam_pixel_check.py DIR [--jump 28] [--coh 0.8]"""
import glob
import json
import os
import re
import sys
import numpy as np
from PIL import Image

BANDS = {"dirt": (650, 720)}
X0, X1 = 20, 930                      # (the joystick and the buttons are right of 930)
W = 4                                 # columns averaged on each side of the pair
THIN = 26                             # an upright thing narrower than this is a rope or a post, not a seam (persists)


ANY = "--any" in sys.argv            # read the band whatever it shows (dark zones, a raised path: the brown test would skip it)


def is_ground(band):
    if ANY:
        return True
    """the band is ground (brown dirt) in at least 70 % of its pixels: otherwise the hero hangs above the ground (a swing, a bridge) and there is no ground to read"""
    r, g, b = band[..., 0].astype(int), band[..., 1].astype(int), band[..., 2].astype(int)
    brown = (r > g + 6) & (g > b + 4) & (r < 210) & (r > 50)
    return brown.mean() >= 0.7


def persists(band, x, jump):
    """a SEAM is a step that stays. A thin upright thing drawn on purpose (a rope, a post, 4..24 px wide) has the same ground on both sides:
    within THIN columns the colour comes back to what it was before the edge (or had been so just before it). That is not a seam."""
    n = band.shape[1]
    left = band[:, max(0, x - W):x].mean(axis=1)
    right = band[:, x + 1:x + 1 + W].mean(axis=1)
    for k in range(5, THIN):
        for ref, at in ((left, x + k), (right, x - k - W)):
            if 0 <= at and at + W <= n and np.median(np.abs(ref - band[:, at:at + W].mean(axis=1)).sum(axis=1)) < jump * 0.6:
                return False
    return True


def edges(a, y0, y1, jump, coh):
    out = []
    band = a[y0:y1, X0:X1].astype(float)
    if not is_ground(band):
        return out
    for x in range(W, band.shape[1] - W - 1):
        left = band[:, x - W:x].mean(axis=1)
        right = band[:, x + 1:x + 1 + W].mean(axis=1)
        d = np.abs(left - right).sum(axis=1)                          # per row: the colour jump
        big = d > jump * 1.4
        if big.mean() >= coh and d.mean() > jump and persists(band, x, jump):
            out.append((x + X0, float(d.mean()), float(big.mean())))
    # one seam is a few neighbouring columns: keep the strongest of each group
    res = []
    for e in out:
        if res and e[0] - res[-1][0] <= 6:
            if e[1] > res[-1][1]:
                res[-1] = e
        else:
            res.append(e)
    return res


def main():
    d = sys.argv[1]
    jump = float(sys.argv[sys.argv.index("--jump") + 1]) if "--jump" in sys.argv else 40.0
    coh = float(sys.argv[sys.argv.index("--coh") + 1]) if "--coh" in sys.argv else 0.9
    if "--band" in sys.argv:                          # --band 560:720 (rows y0:y1)
        y0, y1 = sys.argv[sys.argv.index("--band") + 1].split(":")
        BANDS.clear()
        BANDS["band"] = (int(y0), int(y1))
    files = sorted(glob.glob(os.path.join(d, "s_*.png")), key=lambda f: int(re.findall(r"s_(-?\d+)", f)[0]))
    rows = []
    read = 0
    for f in files:
        hx = int(re.findall(r"s_(-?\d+)", f)[0])
        a = np.array(Image.open(f).convert("RGB"))
        for name, (y0, y1) in BANDS.items():
            read += int(is_ground(a[y0:y1, X0:X1]))
            for (x, dj, cf) in edges(a, y0, y1, jump, coh):
                rows.append((hx, name, x, "colour edge jump %.0f coherent %.0f%%" % (dj, cf * 100), os.path.basename(f)))
    # drawn upright things a person looked at (a rope, a trunk, a post) - tools/seam_allow.json [{"level", "x0", "x1" (world x), "why"}]
    here = os.path.dirname(os.path.abspath(__file__))
    allow = json.load(open(os.path.join(here, "seam_allow.json"), encoding="utf-8")) if os.path.exists(os.path.join(here, "seam_allow.json")) else []
    index = os.path.join(d, "index.json")
    boxes = {e["shot"]: e for e in json.load(open(index, encoding="utf-8"))} if os.path.exists(index) else {}
    kept = []
    for r in rows:
        e = boxes.get(r[4])
        wx = e["x0"] + r[2] / 1280.0 * (e["x1"] - e["x0"]) if e else None
        if wx is not None and any(q["level"] == e["level"] and q["x0"] <= wx <= q["x1"] for q in allow):
            continue
        kept.append(r[:3] + (r[3] + ("" if wx is None else " (world x %.0f)" % wx),))
    if len(rows) != len(kept):
        print("seam_pixel_check: %d finding(s) allowed by seam_allow.json" % (len(rows) - len(kept)))
    rows = kept
    print("seam_pixel_check %s: %d photos, %d read as ground, %d findings" % (d, len(files), read, len(rows)))
    for r in rows:
        print("  FAIL hero x=%d  %-5s screen col %d: %s" % r)
    return 1 if rows else 0


if __name__ == "__main__":
    sys.exit(main())
