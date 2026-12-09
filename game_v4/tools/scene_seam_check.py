#!/usr/bin/env python3
"""TASK_33 / CLAUDE.md rule 16: scene_seam_check.
Data check (deterministic): for a level JSON reports
  - WALL: a ground segment steeper than 2:1 (|dy| > 1.6*dx) taller than 120 px (a vertical earth wall = a cut)
  - END : a ground run whose end is not covered by another run and is not a natural wall (a ground that stops in the middle)
  - ENV : environment zones closer than 900 px to each other (a colour change faster than the cross-fade)
Image check (optional, python3 tools/scene_seam_check.py LEVEL.json --shots DIR): long hard vertical edges in scroll_shots frames, reported as candidates for a manual look.
Exit code 1 when any data finding exists."""
import json, sys, glob, os


def runs_of(d):
    out = []
    for r in d["ground"]:
        pts = r["pts"] if isinstance(r, dict) else r
        out.append(pts)
    return out


def main():
    path = sys.argv[1]
    d = json.load(open(path))
    runs = runs_of(d)
    b = d["bounds"]
    bad = 0
    for ri, pts in enumerate(runs):
        for a, c in zip(pts, pts[1:]):
            dx = abs(c[0] - a[0]); dy = abs(c[1] - a[1])
            if dy > 120 and dy > 2.0 * max(dx, 1):
                print(f"WALL run {ri} x={a[0]}..{c[0]} y={a[1]}..{c[1]} (dx {dx}, dy {dy})"); bad += 1
    def covered(x, skip):
        for ri, pts in enumerate(runs):
            if ri == skip: continue
            if pts[0][0] - 1 <= x <= pts[-1][0] + 1: return True
        return False
    for ri, pts in enumerate(runs):
        if isinstance(d["ground"][ri], dict) and d["ground"][ri].get("float"): continue
        for end in (pts[0], pts[-1]):
            x = end[0]
            if x <= b[0] + 50 or x >= b[1] - 50: continue
            if not covered(x, ri):
                print(f"END run {ri} ends alone at x={x} y={end[1]}"); bad += 1
    zs = d.get("zones", [])
    xs = sorted(z[0] for z in zs if z[0] > -50000)
    for a, c in zip(xs, xs[1:]):
        if c - a < 900:
            print(f"ENV zones at {a} and {c} are {c-a}px apart (< 900)"); bad += 1
    if "--shots" in sys.argv:
        # TASK_34 row 3: a more sensitive look. Shots taken with NO_HUD=1 (no button mask needed). A cut is a STRAIGHT hard edge:
        # a vertical one >= VMIN px or a horizontal one >= HMIN px long, of colour change >= THR (sum of RGB). --mark DIR writes the
        # candidates with the edge drawn in red, for the manual look the rule asks for.
        from PIL import Image, ImageDraw
        import numpy as np
        sd = sys.argv[sys.argv.index("--shots") + 1]
        mark = sys.argv[sys.argv.index("--mark") + 1] if "--mark" in sys.argv else ""
        thr = float(sys.argv[sys.argv.index("--thr") + 1]) if "--thr" in sys.argv else 60.0
        n = 0

        def longest(mask_1d):
            best = cur = start = bs = 0; gap = 0
            for i, v in enumerate(mask_1d):
                if v:
                    if cur == 0: start = i
                    cur += 1 + gap; gap = 0
                    if cur > best: best, bs = cur, start
                elif cur and gap < 2:
                    gap += 1
                else:
                    cur = 0; gap = 0
            return best, bs

        for f in sorted(glob.glob(sd + "/0*.png")):
            rgb = np.asarray(Image.open(f).convert("RGB"), dtype=float)
            H, W, _ = rgb.shape
            k = 2
            dv = np.abs(rgb[:, 2 * k:] - rgb[:, :-2 * k]).sum(2) > thr          # vertical edges (change along x)
            dh = np.abs(rgb[2 * k:, :] - rgb[:-2 * k, :]).sum(2) > thr          # horizontal edges (change along y)
            found = []
            for x in range(0, dv.shape[1], 2):
                L, y0 = longest(dv[:, x])
                if L >= 150:
                    found.append(("V", x + k, y0, L))
            for y in range(0, dh.shape[0], 2):
                L, x0 = longest(dh[y, :])
                if L >= 420:
                    found.append(("H", x0, y + k, L))
            if found:
                n += 1
                fv = [e for e in found if e[0] == "V"][:3]; fh = [e for e in found if e[0] == "H"][:3]
                print("IMG candidate (look at it):", os.path.basename(f), " ".join("%s@%d,%d len%d" % e for e in fv + fh))
                if mark:
                    os.makedirs(mark, exist_ok=True)
                    im = Image.open(f).convert("RGB"); dr = ImageDraw.Draw(im)
                    for t, a1, b1, L in found:
                        if t == "V": dr.line([(a1, b1), (a1, b1 + L)], fill=(255, 0, 0), width=3)
                        else: dr.line([(a1, b1), (a1 + L, b1)], fill=(255, 0, 0), width=3)
                    im.save(os.path.join(mark, os.path.basename(f)))
        print("image candidates:", n)
    print("findings:", bad)
    sys.exit(1 if bad else 0)


main()
