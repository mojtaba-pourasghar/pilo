#!/usr/bin/env python3
"""TASK_40 row 5: the three spaces of key 2 and their arches, written INTO data/levels/ch01_l1_b.json. Idempotent (everything added carries "t40k2").
  python3 game_v4/tools/levels/task40_k2.py
Space idx 0 = canopy (leaf) x0 21000, 1 = hollow log (gear) x0 26000, 2 = falls (drop) x0 31000. Each: ground runs, its obstacles, an alcove (key or reward),
a return arch at its start and at its end. The arches on the main path stand beside the carved stone at x ~ 7850-8650."""
import json, os

P = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels", "ch01_l1_b.json")
raw = open(P, encoding="utf-8", newline="").read()
crlf = "\r\n" in raw
d = json.loads(raw)
F = 940
X0 = [21000, 26000, 31000]
ENV = ["l1_k2_canopy", "l1_k2_hollow", "l1_k2_fall"]
ARCH_X = [8150, 8400, 8650]
d["props"] = [p for p in d["props"] if not p.get("t40k2")]
d["ground"] = [g for g in d["ground"] if not (isinstance(g, list) and g and g[0][0] >= 20000)]
d["zones"] = [z for z in d["zones"] if not str(z[1]).startswith("l1_k2_")]
d["bounds"] = [b for b in d["bounds"] if b < 20000]
add = []
ground = []
add.append({"type": "l1_carve", "x": 7850, "y": F})
for i in range(3):
    x0 = X0[i]
    add.append({"type": "l1_portal", "x": ARCH_X[i], "y": F, "idx": i, "to": [x0 + 120, F]})
    add.append({"type": "l1_portal", "x": x0 - 330, "y": F, "idx": i, "to": [ARCH_X[i] - 190, F], "back": True})
    add.append({"type": "l1_portal", "x": x0 + 3400, "y": F, "idx": i, "to": [ARCH_X[i] - 190, F], "back": True})
    add.append({"type": "l1_alcove", "x": x0 + 3150, "y": F, "idx": i})
    d["zones"].append([x0 - 600, ENV[i]])
    d["bounds"] += [x0 - 650, x0 + 3650]
d["key_spots"] = [[X0[i] + 3150, F] for i in range(3)]
# --- 0 canopy: two pits (260 deep, 380 wide) in the floor, each crossed by a branch on a post (or one jump), a spring on each pit floor throws him back up,
#     a wind against him over the second pit
x0 = X0[0]
PIT = 1200
ground += [[[x0 - 600, F], [x0 + 600, F], [x0 + 640, PIT], [x0 + 940, PIT], [x0 + 980, F], [x0 + 1700, F], [x0 + 1740, PIT], [x0 + 2040, PIT], [x0 + 2080, F], [x0 + 3700, F]]]
add += [{"type": "l1_spring", "x": x0 + 790, "y": PIT + 10, "power": 1800, "raw": True},
        {"type": "l1_spring", "x": x0 + 1890, "y": PIT + 10, "power": 1800, "raw": True},
        {"type": "l1_branch", "x": x0 + 790, "y": 860, "w": 220, "art": "branch_long", "posts": [0]},
        {"type": "l1_branch", "x": x0 + 1890, "y": 850, "w": 220, "art": "branch_long", "posts": [0]},
        {"type": "current", "x0": x0 + 1600, "x1": x0 + 2200, "y": F, "push": -170}]
# --- 1 hollow log: one dark floor; two sticky stretches, each with a low branch over it to go round
x0 = X0[1]
ground += [[[x0 - 600, F], [x0 + 3700, F]]]
add += [{"type": "mud", "x0": x0 + 800, "x1": x0 + 1250, "y": F, "kind": "mud"},
        {"type": "l1_branch", "x": x0 + 1025, "y": 840, "w": 520, "art": "branch_long", "posts": [-210, 210]},
        {"type": "mud", "x0": x0 + 1950, "x1": x0 + 2400, "y": F, "kind": "mud"},
        {"type": "l1_branch", "x": x0 + 2175, "y": 840, "w": 520, "art": "branch_long", "posts": [-210, 210]},
        {"type": "drip_hazard", "x": x0 + 1500, "y": F, "period": 3.2}]
# --- 2 falls: a floor with two curtains that pour in turns
x0 = X0[2]
ground += [[[x0 - 600, F], [x0 + 3700, F]]]
add += [{"type": "l1_fall", "x": x0 + 1000, "y": F, "w": 280, "h": 560, "on": 2.4, "off": 3.2, "phase": 0.0},
        {"type": "l1_fall", "x": x0 + 1900, "y": F, "w": 280, "h": 560, "on": 2.4, "off": 3.2, "phase": 2.0}]
for p in add:
    p["t40k2"] = True
d["props"] += add
for g in ground:
    d["ground"].append(g)
d["zones"] = sorted(d["zones"], key=lambda z: z[0])
out = json.dumps(d, ensure_ascii=False, indent=1)
if crlf:
    out = out.replace("\n", "\r\n")
open(P, "w", encoding="utf-8", newline="").write(out)
print("wrote", len(add), "props;", len(d["ground"]), "ground runs")
