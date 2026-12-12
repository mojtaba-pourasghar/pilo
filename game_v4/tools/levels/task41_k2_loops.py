#!/usr/bin/env python3
"""GEP-41/42: key 2 on a REAL raised path (no teleport), written INTO data/levels/ch01_l1_b.json. Idempotent (added things carry "t41";
the later scenes are shifted once, marked by "t41_shift").
  python3 game_v4/tools/levels/task41_k2_loops.py
A ramp climbs from the main path at x 9450, three stretches of 1400 px (0 canopy 9800-11200, 1 hollow log -12600, 2 falls -14000) run along y 720
(each with its own painted world, faded in over 900 px), a ramp comes back down at 14000-14330, and everything after the old ramp (the cage cave
and on) was moved right by D. Each stretch starts with an arch bearing its symbol and ends with an alcove (the key in the right one)."""
import json, os

P = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels", "ch01_l1_b.json")
raw = open(P, encoding="utf-8", newline="").read()
crlf = "\r\n" in raw
d = json.loads(raw)
F = 940
H = 720
T = 11900          # everything from here on is moved right
D = 2450

def sh(v):
    return v + D if v >= T else v

def shp(pts):
    return [[sh(q[0])] + list(q[1:]) for q in pts]

# 1. take out what an earlier run added
d["props"] = [p for p in d["props"] if not (p.get("t40k2") or p.get("t41"))]
d["ground"] = [g for g in d["ground"] if not (isinstance(g, dict) and g.get("t41"))]
d["zones"] = [z for z in d["zones"] if not str(z[1]).startswith("l1_k2_")]
if "t41_shift" not in d:
    d["bounds"] = [b for b in d["bounds"] if b < 20000]
    d["ground"] = [g for g in d["ground"] if not (isinstance(g, list) and g and g[0][0] >= 20000)]
d["checkpoints"] = [c for c in d["checkpoints"] if c not in ([9420, 940], [12640, 720])]
# 2. move the later scenes once
if "t41_shift" not in d:
    for p in d["props"]:
        for k in ("x", "x0", "x1"):
            if k in p:
                p[k] = sh(p[k])
        if "pts" in p:
            p["pts"] = shp(p["pts"])
    gr = []
    for g in d["ground"]:
        pts = g["pts"] if isinstance(g, dict) else g
        if pts[0][0] >= T:                                  # (a run that starts left of T stays: the new run below continues it)
            if isinstance(g, dict):
                g = dict(g)
                g["pts"] = shp(pts)
            else:
                g = shp(pts)
        gr.append(g)
    d["ground"] = gr
    d["dew_paths"] = [[shp(dp[0])] + list(dp[1:]) for dp in d["dew_paths"]]
    d["enemies"] = [[e[0], sh(e[1])] + list(e[2:]) for e in d["enemies"]]
    d["checkpoints"] = shp(d["checkpoints"])
    d["exit"] = shp([d["exit"]])[0]
    d["bounds"] = [sh(b) for b in d["bounds"]]
    d["camera_look"] = [[sh(c[0]), sh(c[1])] + list(c[2:]) for c in d["camera_look"]]
    d["sections"] = [[sh(s[0])] + list(s[1:]) for s in d["sections"]]
    d["zones"] = [[sh(z[0]), z[1]] if z[0] > -50000 else z for z in d["zones"]]
    d["t41_shift"] = D
# 3. the raised path
END = 14000
S = [9800, 11200, 12600]
add = []
add.append({"type": "l1_carve", "x": 7850, "y": F})
add.append({"type": "l1_portal", "x": 9480, "y": F, "idx": -1, "entry": True})
for mx in (9660, 11700, 13400):      # (marked optional way: the scarcity rule counts what lies on it as a side path)
    add.append({"type": "l1_sidemark", "x": mx, "y": 800})
ARCH = [s + 80 for s in S]
ALC = [s + 1250 for s in S]
for i in range(3):
    add.append({"type": "l1_portal", "x": ARCH[i], "y": H, "idx": i})
    add.append({"type": "l1_alcove", "x": ALC[i], "y": H, "idx": i})
d["key_spots"] = [[ALC[i], H] for i in range(3)]
d["ground"].append({"pts": [[11900, F], [14350, F]], "depth": 0, "t41": True})          # the main path under the raised path runs on to the cage cave
d["ground"].append({"pts": [[9450, F], [9780, H], [END, H], [END + 330, F]], "depth": 50, "t41": True})
d["zones"] += [[S[0], "l1_k2_canopy"], [S[1], "l1_k2_hollow"], [S[2], "l1_k2_fall"]]
d["checkpoints"] += [[9420, F], [S[2] + 40, H]]
d["checkpoints"].sort(key=lambda c: c[0])
# the zone list is sorted by x; the cage cave zone follows the last stretch
d["zones"].sort(key=lambda z: z[0])
# 0 canopy: springs throw him up to high branches (an optional pack of arrows on one)
add += [{"type": "l1_spring", "x": 10400, "y": H + 10, "power": 1500, "raw": True},
        {"type": "l1_branch", "x": 10400, "y": 470, "w": 260, "art": "branch_long", "posts": [0]},
        {"type": "pickup", "kind": "arrows", "n": 3, "x": 10400, "y": 420},
        {"type": "l1_spring", "x": 10850, "y": H + 10, "power": 1500, "raw": True},
        {"type": "l1_branch", "x": 10850, "y": 470, "w": 260, "art": "branch_long", "posts": [0]}]
# 1 hollow log: sticky stretches, each with a low branch, drips
add += [{"type": "mud", "x0": 11650, "x1": 11980, "y": H, "kind": "mud"},
        {"type": "l1_branch", "x": 11815, "y": 610, "w": 360, "art": "branch_long", "posts": [-150, 150]},
        {"type": "drip_hazard", "x": 12100, "y": H, "period": 3.2},
        {"type": "mud", "x0": 12200, "x1": 12420, "y": H, "kind": "mud"},
        {"type": "drip_hazard", "x": 11450, "y": H, "period": 3.2}]
# 2 falls: two curtains pouring in turns
add += [{"type": "l1_fall", "x": 13100, "y": H, "w": 260, "h": 440, "on": 2.4, "off": 3.2, "phase": 0.0},
        {"type": "l1_fall", "x": 13560, "y": H, "w": 260, "h": 440, "on": 2.4, "off": 3.2, "phase": 2.0}]
for p in add:
    p["t41"] = True
d["props"] += add
out = json.dumps(d, ensure_ascii=False, indent=1)
if crlf:
    out = out.replace("\n", "\r\n")
open(P, "w", encoding="utf-8", newline="").write(out)
print("ok", len(add), "props; zones", d["zones"])
