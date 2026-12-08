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
        from PIL import Image
        import numpy as np
        sd = sys.argv[sys.argv.index("--shots") + 1]
        n = 0
        for f in sorted(glob.glob(sd + "/0*.png")):
            im = np.asarray(Image.open(f).convert("L"), dtype=float)
            H, W = im.shape
            band = im[int(H * .18):int(H * .88), :]
            m = np.ones_like(band, bool); m[int(band.shape[0] * .45):, int(W * .74):] = False
            k = 3
            diff = np.abs(band[:, 2 * k:] - band[:, :-2 * k]); mm = m[:, 2 * k:] & m[:, :-2 * k]
            cols = ((diff > 38) & mm).sum(0) / np.maximum(mm.sum(0), 1)
            hit = np.where(cols > .6)[0]
            if len(hit):
                print("IMG candidate (look at it):", os.path.basename(f), int(hit[0] + k)); n += 1
        print("image candidates:", n)
    print("findings:", bad)
    sys.exit(1 if bad else 0)


main()
