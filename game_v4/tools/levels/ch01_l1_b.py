#!/usr/bin/env python3
"""CH01_LV01_B «رد نور در جنگل خاموش» (TASK_08 item 3) -> game_v4/data/levels/ch01_l1_b.json
Source: docs/CHAPTER_01_ROUTE_DESIGN.md §1 (CH01_LV01_B) and docs/CHAPTER_01_MOMENT_TO_MOMENT.md (LV01_B).
Design space -> world: x% of the level length L (20000 px; the hero is 162 px tall here, 90 px in the 1280x720 design
frame -> x1.8), y% -> 960 + (y - 74) * 13 (main ground y=74 at 960).
  P0 5,78 start · P1 20,72 root bridge (deed A) · P2 30,70 J1 · P3 38,74 / P4 48,66 mushroom caps · P5 64,70 fallen log
  P6 72,72 M1 · P7 86,60 the cage and the violet knot · gate 95.
Routes: lower = drop into the dark root cave after J1 (cave floor, a dew pouch x5 at 58,90, ramp back up before M1);
main = ledge, two mushroom caps, the long ledge, the fallen log; upper = the bounce mushroom at J1 up to planks hung from
the roof, a vine, the high planks (cage 2 at 55,44), down to the log; hidden = behind the hanging moss in the cave at
52% (cage 3), Tikkit's light points there (DECISION_QUEUE Q18: the doc's lens is out of the game).
Environments: envA_new (the dead forest, open) -> envB (the root hall: dark, underground) -> envC (the valley where the
colour comes back, open and bright). Q20.
The time key lies in one of 3 places (seed), all on the part every route shares (before J1 / after M1). deeds.root_bridge=false -> two root stumps instead of the bridge (harder).
  python3 game_v4/tools/levels/ch01_l1_b.py [--no-deed]
"""
import json
import math
import os
import sys

L = 20000.0
G = 960.0


def X(p):
    return round(L * p / 100.0)


def Y(p):
    return round(G + (p - 74.0) * 13.0)


DEED = "--no-deed" not in sys.argv
FLOOR = 1420      # the root cave's floor (lower route)

ground = [
    # S1-S2: the dead forest, small hills, a springing root to learn the jump
    [[-400, 960], [1000, 960], [1600, 920], [2000, 930], [2600, 960], [3000, 900], [3400, 880], [3800, 900], [4000, 910]],
    # after the bridge (P1): a short bank, then a cracked root over a narrow gap
    [[4520, 910], [5000, 900], [5150, 930]],
    [[5400, 930], [5800, 960], [6150, 960]],
    # J1: a ledge of rock; the cave opens below it (lower route)
    {"pts": [[6150, 960], [6700, 960], [7050, 950]], "depth": 200},
    # after the mushroom caps: the long ledge over the cave (main route)
    {"pts": [[8250, 880], [8700, 870], [9200, 900], [9800, 920], [10600, 900], [11400, 930], [12000, 920], [12800, 930]], "depth": 200},
    # M1 onward: the valley, the cage, the gate
    [[13500, 920], [13900, 940], [14400, 960], [15000, 960], [16000, 940], [17000, 960], [18000, 940], [19500, 950], [20600, 950]],
    # a root stump halfway down into the cave (the drop is seen before it is taken: no blind fall)
    [[7110, 1120], [7200, 1110], [7290, 1125]],
    [[7320, 1280], [7420, 1270], [7540, 1285]],
    # the root cave floor (lower route) with the ramp back up
    [[6150, FLOOR], [7000, FLOOR + 10], [8000, FLOOR + 20], [9000, FLOOR], [10000, FLOOR + 20], [11000, FLOOR + 10],
     [11800, FLOOR + 20], [12500, FLOOR], [12900, FLOOR - 70], [13300, 1220], [13500, 1130]],
]
if not DEED:
    # no deed: no bridge; two root stumps stand in the gap (harder jumps, never a dead end)
    ground.insert(1, [[4150, 980], [4260, 960], [4330, 980]])
    ground.insert(2, [[4380, 940], [4440, 925], [4500, 940]])

props = []
if DEED:
    props.append({"type": "bridge", "x0": 4000, "x1": 4520, "y": 910})
props += [
    {"type": "root_pop", "x": 2400, "y": 945},
    {"type": "crumble", "x": 5275, "y": 935, "w": 250},
    {"type": "spring", "x": 6620, "y": 960, "power": 1650},
    {"type": "walkway", "x0": 6800, "x1": 7700, "y": 560, "y1": 540},
    {"type": "mush", "x": 7380, "y": 930, "w": 260, "stem": 470},
    {"type": "mush", "x": 7820, "y": 860, "w": 260, "stem": 540},
    {"type": "walkway", "x0": 8700, "x1": 10950, "y": 630, "y1": 610},
    {"type": "walkway", "x0": 11150, "x1": 12350, "y": 740, "y1": 760},
    {"type": "log", "x0": 12780, "x1": 13560, "y": 930, "y1": 918},
    {"type": "hide_moss", "x": 10400, "y": 1180, "h": 560},
    {"type": "chest", "x": X(58), "y": FLOOR + 14, "drops": 5},
]
# painted decoration, every piece standing on something (contact shadow; no floating)
deco = [
    ("props/envA_new/p12", 700, 960, 170, False), ("props/envA_new/p19", 1250, 950, 150, True),
    ("props/envA_new/p24", 2050, 930, 130, False), ("props/envA_new/p26", 2750, 950, 110, True),
    ("props/envA_new/p11", 3250, 885, 260, False), ("props/envA_new/p18", 3650, 885, 90, False),
    ("props/envA_new/p17", 4800, 905, 120, False), ("props/envA_new/p20", 5650, 950, 120, True),
    ("props/envB/p18", 6250, 960, 170, False), ("props/envB/p19", 6900, FLOOR + 6, 180, False),
    ("props/envB/p21", 10650, FLOOR + 6, 300, False), ("props/envB/p11", 12150, FLOOR + 10, 420, True),
    ("props/envB/p15", 9050, FLOOR + 6, 230, False), ("props/envB/p18", 11700, 935, 150, True),
    ("props/envB/p19", 9600, 915, 120, True),
    ("props/envA_old/p18", 14100, 955, 200, False), ("props/envA_old/p24", 14700, 960, 150, False),
    ("props/envA_old/p30", 15300, 960, 130, False), ("props/envA_old/p12", 15800, 945, 120, True),
    ("props/envC/p05", 16350, 945, 220, False), ("props/envA_old/p27", 17600, 958, 110, False),
    ("props/envA_old/p14", 18300, 940, 110, True), ("props/envA_old/p31", 18700, 945, 120, False),
    ("props/envA_old/p25", 19800, 950, 110, False),
]
for art, x, y, h, flip in deco:
    props.append({"type": "deco", "art": art, "x": x, "y": y, "h": h, "flip": flip})
# roots from the roof of the root hall (anchors and atmosphere)
for x in (6350, 7200, 8050, 9900, 11450, 12500):
    props.append({"type": "hang_root", "x": x, "y": 640 + (x % 7) * 20, "h": 1100})

dew_paths = [
    # main route: 30
    [[[1300, 880], [1700, 820], [2100, 850]], 80],
    [[[4100, 840], [4300, 800], [4500, 840]], 100],
    [[[7150, 870], [7380, 820], [7600, 800], [7820, 770], [8050, 800]], 120],
    [[[12900, 850], [13300, 830]], 100],
    [[[16000, 890], [16300, 860], [16600, 880]], 100],
    # upper (skill): 10
    [[[7000, 480], [7600, 460]], 120],
    [[[9500, 540], [10300, 530]], 160],
    # lower (cave): 12 (+5 in the pouch)
    [[[6600, FLOOR - 70], [8000, FLOOR - 60], [9000, FLOOR - 70]], 200],
]


def count(path, sp):
    n, acc = 0, sp
    for (a, b) in zip(path, path[1:]):
        seg = math.dist(a, b)
        while acc <= seg:
            n += 1
            acc += sp
        acc -= seg
    return n


data = {
    "id": "CH01_LV01_B", "chapter_id": 1, "level_id": 1, "era": "new", "hero_id": "arsam", "companion_id": "tikkit",
    "objective": "c1_l1b_goal", "duration_target": 90, "difficulty": 2,
    "deeds": {"root_bridge": DEED},
    "zones": [[-100000, "envA_new"], [6300, "envB"], [14600, "envC"]],
    "ground": ground,
    "props": props,
    "vines": [[8200, 80, 300, 0.35]],
    "dew_paths": dew_paths,
    "enemies": [["murkling", 15200, 960, 900], ["murkling", 9500, FLOOR, 500]],
    "cages": [[X(86), 960], [10800, 615], [10400, FLOOR + 10, "hidden"]],
    "checkpoints": [[X(5), 940], [X(20), 890], [X(30), 940], [X(72), 940], [X(85), 940]],
    "key_spots": [[4760, 905], [14250, 955], [16400, 945]],
    "exit": [X(95), 945],
    "bounds": [-300, 20450],
    # the camera looks down where the way drops into the root cave and while the hero is in it (no blind fall)
    "camera_look": [[6750, 7900, 230], [7900, 12700, 160]],
    "sections": [[X(5), "c1_l1b_s1"], [3800, "c1_l1b_s2"], [X(30), "c1_l1b_s3"], [12800, "c1_l1b_s4"], [16300, "c1_l1b_s5"], [18300, "c1_l1b_s6"]],
    "stars": [20, 35, 50],
    "story_events": [
        {"at": X(5), "who": "tikkit", "line": "c1_l1b_tikkit_1"},
        {"at": X(95), "who": "tikkit", "line": "c1_l1b_tikkit_2"},
    ],
    "paths": {
        "main": ["P0", "P1", "P2", "P3", "P4", "P5", "P6", "P7", "gate"],
        "lower": ["P2", "cave", "pouch", "ramp", "P6"],
        "upper": ["P2", "spring", "planks", "vine", "planks_high", "cage2", "log", "P6"],
        "hidden": ["cave", "moss", "cage3", "cave"],
    },
}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels",
                   "ch01_l1_b.json" if DEED else "ch01_l1_b_nodeed.json")
os.makedirs(os.path.dirname(out), exist_ok=True)
json.dump(data, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
m = sum(count(p, s) for p, s in dew_paths[:5])
u = sum(count(p, s) for p, s in dew_paths[5:7])
lo = count(*dew_paths[7])
print("wrote", out, "deed" if DEED else "no deed", "| dew main %d, upper %d, lower %d (+5 pouch)" % (m, u, lo))
