#!/usr/bin/env python3
"""GEP-41: key 2 on a REAL raised path (no teleport), written INTO data/levels/ch01_l1_b.json. Idempotent (everything added carries "t41").
  python3 game_v4/tools/levels/task41_k2_loops.py
A ramp climbs from the main path at x 9450, three stretches (0 canopy, 1 hollow log, 2 falls) run along y 720, a ramp comes back down at 11880.
Each stretch starts with an arch bearing its symbol and ends with an alcove (the key in the right one, the seed decides)."""
import json, os

P = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels", "ch01_l1_b.json")
raw = open(P, encoding="utf-8", newline="").read()
crlf = "\r\n" in raw
d = json.loads(raw)
F = 940
H = 720
d["props"] = [p for p in d["props"] if not (p.get("t40k2") or p.get("t41"))]
d["ground"] = [g for g in d["ground"] if not (isinstance(g, dict) and g.get("t41")) and not (isinstance(g, list) and g and g[0][0] >= 20000)]
d["zones"] = [z for z in d["zones"] if not str(z[1]).startswith("l1_k2_")]
d["bounds"] = [b for b in d["bounds"] if b < 20000]
add = []
add.append({"type": "l1_carve", "x": 7850, "y": F})
add.append({"type": "l1_portal", "x": 9340, "y": F, "idx": -1, "entry": True})
add.append({"type": "l1_sidemark", "x": 9660, "y": 800})          # (a marked optional way: the scarcity rule counts what lies on it as a side path)
ARCH = [9850, 10620, 11230]
ALC = [10500, 11120, 11800]
for i in range(3):
    add.append({"type": "l1_portal", "x": ARCH[i], "y": H, "idx": i})
    add.append({"type": "l1_alcove", "x": ALC[i], "y": H, "idx": i})
d["key_spots"] = [[ALC[i], H] for i in range(3)]
# the raised path (two runs: a gap of the canopy between them)
d["ground"].append({"pts": [[9450, F], [9780, H], [11880, H], [12210, F]], "depth": 50, "t41": True})
# 0 canopy: a spring throws him up to a high branch with a pack of arrows (optional reward)
add += [{"type": "l1_spring", "x": 10200, "y": H + 10, "power": 1500, "raw": True},
        {"type": "l1_branch", "x": 10200, "y": 470, "w": 260, "art": "branch_long", "posts": [0]},
        {"type": "pickup", "kind": "arrows", "n": 3, "x": 10200, "y": 420}]
# 1 hollow log: a sticky stretch with a low branch to go round, a drip
add += [{"type": "mud", "x0": 10700, "x1": 11000, "y": H, "kind": "mud"},
        {"type": "l1_branch", "x": 10850, "y": 610, "w": 360, "art": "branch_long", "posts": [-150, 150]},
        {"type": "drip_hazard", "x": 11060, "y": H, "period": 3.2}]
# 2 falls: a curtain pouring in turns (a time to pass)
add += [{"type": "l1_fall", "x": 11520, "y": H, "w": 260, "h": 440, "on": 2.4, "off": 3.2, "phase": 0.0}]
for p in add:
    p["t41"] = True
d["props"] += add
out = json.dumps(d, ensure_ascii=False, indent=1)
if crlf:
    out = out.replace("\n", "\r\n")
open(P, "w", encoding="utf-8", newline="").write(out)
print("ok", len(add), "props")
