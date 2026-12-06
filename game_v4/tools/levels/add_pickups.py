#!/usr/bin/env python3
"""TASK_17-ت: puts coins and hearts on the ways of the four levels (main way, branches, hidden places): writes `pickup` props
into data/levels/*.json AFTER the generators ran (run it last). Heights follow the ground (run points) and the planks.
  python3 game_v4/tools/levels/add_pickups.py"""
import json, os, glob
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels")


def ground_y(d, x, near):
    best = None
    for r in d["ground"]:
        pts = r["pts"] if isinstance(r, dict) else r
        for a, b in zip(pts, pts[1:]):
            if a[0] <= x <= b[0]:
                y = a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0] or 1)
                if best is None or abs(y - near) < abs(best - near):
                    best = y
    return best


# (x, near ground y, lift, kind)  - lift: how far above the ground (a coin line on the way, a heart in a hard / hidden spot)
SETS = {
 "ch01_l1_a": [(1000, 960, 150, "coin"), (1200, 850, 150, "coin"), (2200, 960, 150, "coin"), (3300, 1120, 150, "coin"), (5500, 880, 150, "coin"),
               (5900, 560, 120, "coin"), (6200, 560, 120, "coin"), (6300, 560, 120, "heart"), (5200, 1345, 120, "coin"), (6100, 1345, 120, "coin"), (7600, 1360, 120, "coin"),
               (8900, 1400, 120, "heart"), (7000, 880, 150, "coin"), (10200, 870, 150, "coin"), (11000, 960, 150, "coin"), (12400, 1040, 150, "coin")],
 "ch01_l1_b": [(1000, 960, 150, "coin"), (1500, 820, 150, "coin"), (2200, 960, 150, "coin"), (3400, 1030, 150, "coin"), (5300, 815, 150, "coin"), (6900, 560, 120, "coin"),
               (7500, 540, 120, "heart"), (8500, 1345, 120, "coin"), (9400, 1435, 120, "coin"), (10300, 1350, 120, "coin"), (10400, 1350, 150, "heart"), (9300, 955, 150, "coin"),
               (11300, 880, 150, "coin"), (14300, 960, 150, "coin"), (15300, 850, 150, "coin"), (17200, 1040, 150, "coin")],
 "ch01_l2_a": [(1000, 960, 150, "coin"), (1200, 850, 150, "coin"), (2200, 960, 150, "coin"), (3300, 1120, 150, "coin"), (5500, 880, 150, "coin"),
               (5900, 560, 120, "coin"), (6200, 560, 120, "coin"), (6300, 560, 120, "heart"), (5200, 1345, 120, "coin"), (6100, 1345, 120, "coin"), (7600, 1360, 120, "coin"),
               (8900, 1400, 120, "heart"), (9900, 870, 150, "coin"), (11000, 960, 150, "coin"), (12400, 1040, 150, "coin")],
 "ch01_l2_b": [(1000, 960, 150, "coin"), (1500, 880, 150, "coin"), (2400, 960, 150, "coin"), (3300, 1030, 150, "coin"), (4400, 880, 150, "coin"), (6700, 560, 120, "coin"),
               (7300, 560, 120, "heart"), (7800, 590, 120, "coin"), (9400, 1380, 120, "coin"), (9400, 1380, 260, "heart"), (8800, 1440, 120, "coin"), (10000, 860, 150, "coin"),
               (12300, 950, 150, "coin"), (13500, 880, 150, "coin"), (15300, 950, 150, "coin"), (16800, 950, 150, "coin")],
}
for f in glob.glob(os.path.join(D, "ch01_l*.json")):
    name = os.path.basename(f)[:-5]
    key = name.replace("_nodeed", "")
    d = json.load(open(f, encoding="utf-8"))
    d["props"] = [p for p in d["props"] if p.get("type") != "pickup"]
    n = 0
    for x, near, lift, kind in SETS.get(key, []):
        gy = ground_y(d, x, near)
        if gy is None:
            continue
        y = gy - lift
        if near <= 600:                 # on planks (their y is the data y): keep the given height
            y = near - lift + 40
        d["props"].append({"type": "pickup", "kind": kind, "x": x, "y": round(y)})
        n += 1
    json.dump(d, open(f, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(name, n, "pickups")
