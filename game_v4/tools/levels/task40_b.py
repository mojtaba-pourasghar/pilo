#!/usr/bin/env python3
"""TASK_38 rows 9-10 / TASK_40 (Dec 12): the new parts of level B, written INTO data/levels/ch01_l1_b.json (the json is the source since
steps 40-59 edited it by hand; ch01_l1_b.py would undo those). Idempotent: every prop it adds carries "t40": true and is removed first.
  python3 game_v4/tools/levels/task40_b.py"""
import json, os

P = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels", "ch01_l1_b.json")
d = json.load(open(P, encoding="utf-8"))
F, LEDGE = 940, 560
d["props"] = [p for p in d["props"] if not p.get("t40")]
add = []

# ---- the cage cave (TASK_38 row 9-10, TASK_40 row 6): the keeper in front of the cage, three mirrors on the floor, the tablet
add += [
    {"type": "l1_keeper", "x": 15560, "y": LEDGE},
    {"type": "l1_tablet", "x": 13100, "y": F},
    {"type": "l1_mirror", "x": 14400, "y": F, "sym": 0, "src": [-190, -720]},
    {"type": "l1_mirror", "x": 14560, "y": F, "sym": 1, "src": [-120, -720]},
    {"type": "l1_mirror", "x": 14900, "y": F, "sym": 2, "src": [-160, -720]},
]
# the old big Murkling behind the cage is gone: the keeper is the cage's guard now
d["enemies"] = [e for e in d["enemies"] if not (e[0] == "murkling_big" and e[1] == 16100)]
# key 1 of the cage: on the pond bed (row 4 moves it into the octopus's lair)
add.append({"type": "l1_ckey", "x": 6150, "y": 1290, "slot": 1})
# key 2 (the seed, rule 3): three places on the ground (row 5 moves them into the three new spaces)
d["key_spots"] = [[2250, 660], [12600, 940], [8400, 940]]
secs = [s for s in d.get("sections", []) if s[1] != "b_line_keeper"]
secs.append([13900, "b_line_keeper"])
d["sections"] = sorted(secs, key=lambda s: s[0])
for p in add:
    p["t40"] = True
d["props"] += add
json.dump(d, open(P, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("wrote", P, len(add), "props")
