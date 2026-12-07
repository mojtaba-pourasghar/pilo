#!/usr/bin/env python3
"""ground_contact_check (TASK_27 row 10): every standing prop of a level sits ON the ground surface (<= 4 px), or is explicitly
free (raw / hang / floating kinds). Reads data/levels/ch01_l1_a.json and ch01_l1_b.json."""
import os, sys, json

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
FREE = {"l1_light", "hang_root", "l1_cage", "l1_night", "l1_water", "l1_branch", "l1_ledge", "l1_gate", "l1_train", "l1_mush"}
bad = n = warn = 0


def gy(ground, x, near):
    best = None
    for r in ground:
        pts = r["pts"] if isinstance(r, dict) else r
        for a, b in zip(pts, pts[1:]):
            if a[0] <= x <= b[0]:
                y = a[1] + (b[1] - a[1]) * (x - a[0]) / ((b[0] - a[0]) or 1)
                best = y if best is None or abs(y - near) < abs(best - near) else best
    return best


for lid in ["ch01_l1_a", "ch01_l1_b"]:
    d = json.load(open(os.path.join(ROOT, "data", "levels", lid + ".json"), encoding="utf-8"))
    for p in d["props"]:
        t = p.get("type")
        if t in FREE or p.get("raw") or p.get("hang") or "x" not in p or "y" not in p:
            if p.get("raw") and not p.get("hang") and t == "l1_deco":
                warn += 1
            continue
        surf = [q for q in d["props"] if q.get("type") == "l1_branch" and abs(q["y"] - p["y"]) <= 4 and (q["x"] - 40 <= p["x"] <= q["x"] + q.get("w", 300) + 40 or abs(q["x"] - p["x"]) <= q.get("w", 300) / 2 + 40)]
        if surf:
            n += 1
            continue
        g = gy(d["ground"], p["x"], p["y"])
        if g is None:
            continue
        n += 1
        if abs(g - p["y"]) > 4.0:
            bad += 1
            print("FLOAT %s %s x=%d y=%d ground=%.0f (%.0f px)" % (lid, t, p["x"], p["y"], g, p["y"] - g))
print("ground_contact_check: %d props checked, %d off the ground (>4 px), %d raw decorations not checked" % (n, bad, warn))
sys.exit(1 if bad else 0)
