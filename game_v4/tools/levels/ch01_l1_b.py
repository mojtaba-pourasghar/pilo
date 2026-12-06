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


def _runs():
    return [(r["pts"] if isinstance(r, dict) else r) for r in ground]


def GY(x, near):
    """The ground height at x (linear between the run points; the game smooths them a little): of the runs that cover x
    the one whose height is closest to `near` (so the cave floor and the ledge above it are told apart)."""
    best = None
    for pts in _runs():
        for (a, b) in zip(pts, pts[1:]):
            if a[0] <= x <= b[0]:
                y = a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0] or 1)
                if best is None or abs(y - near) < abs(best - near):
                    best = y
    return round(best if best is not None else near)
FLOOR = 1420      # the root cave's floor (lower route)

ground = [
    # S1: the dead forest. A real hill (19 deg) up and down, a flat stretch (<800 px), a dip (13 deg) and the climb out of it
    [[-400, 960], [900, 960], [1300, 820], [1900, 830], [2300, 960], [2700, 960], [2950, 960], [3250, 1030], [3500, 1030], [3800, 910], [4000, 910]],
    # S2: after the bridge: a rock hill (20 deg) to a high cracked root, the way down (21 deg) to the ledge of J1
    [[4520, 910], [4760, 910], [5030, 810], [5150, 810]],
    [[5400, 815], [5650, 815], [5950, 930], [6150, 960]],
    # J1: a ledge of rock; the cave opens below it (lower route)
    {"pts": [[6150, 960], [6700, 960], [7050, 950]], "depth": 200},
    # S4: the long ledge over the cave (main route): three hills and dips (15 deg), nowhere more than ~800 px flat
    {"pts": [[8250, 880], [8650, 880], [8920, 955], [9500, 955], [9780, 880], [10300, 880], [10570, 955], [11100, 955], [11400, 880], [11900, 900], [12150, 925], [12800, 930]], "depth": 200},
    # S5-S6: the valley: a hill, a long dip, a second hill, then the gate
    [[13500, 920], [13800, 940], [14100, 960], [14400, 960], [14700, 960], [15050, 850], [15500, 850], [15850, 960], [16300, 960], [16700, 960],
     [17000, 1040], [17500, 1040], [17800, 950], [18400, 950], [18700, 860], [19200, 860], [19500, 950], [20600, 950]],
    # a root stump halfway down into the cave (the drop is seen before it is taken: no blind fall)
    [[7110, 1120], [7200, 1110], [7290, 1125]],
    [[7320, 1280], [7420, 1270], [7540, 1285]],
    # the root cave floor (lower route): it rises and falls under the ledge's hills and dips (the ceiling is 250+ px above it)
    [[6150, FLOOR], [7000, FLOOR + 10], [7700, FLOOR + 10], [8000, 1345], [8650, 1345], [8950, 1435], [9500, 1435], [9800, 1350], [10300, 1350],
     [10600, 1440], [11100, 1440], [11400, 1360], [11800, 1360], [12100, 1440], [12500, 1440], [12900, 1350], [13300, 1220], [13500, 1130]],
]
if not DEED:
    # no deed: no bridge; two root stumps stand in the gap (harder jumps, never a dead end)
    ground.insert(1, [[4150, 980], [4260, 960], [4330, 980]])
    ground.insert(2, [[4380, 940], [4440, 925], [4500, 940]])

props = []
if DEED:
    props.append({"type": "bridge", "x0": 4000, "x1": 4520, "y": 910})
props += [
    {"type": "root_pop", "x": 2400, "y": GY(2400, 950)},
    {"type": "crumble", "x": 5275, "y": 812, "w": 250},
    {"type": "spring", "x": 6620, "y": 960, "power": 1650},
    {"type": "walkway", "x0": 6800, "x1": 7700, "y": 560, "y1": 540},
    {"type": "mush", "x": 7380, "y": 930, "w": 260, "stem": 470},
    {"type": "mush", "x": 7820, "y": 860, "w": 260, "stem": 540},
    {"type": "walkway", "x0": 8700, "x1": 10950, "y": 630, "y1": 610},
    {"type": "walkway", "x0": 11150, "x1": 12350, "y": 740, "y1": 760},
    {"type": "log", "x0": 12780, "x1": 13560, "y": 930, "y1": 918},
    {"type": "hide_moss", "x": 10400, "y": 1180, "h": GY(10400, 1350) - 1180 + 40},
    {"type": "chest", "x": X(58), "y": GY(X(58), FLOOR) + 14, "drops": 5},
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
    y = GY(x, y)
    props.append({"type": "deco", "art": art, "x": x, "y": y, "h": h, "flip": flip})
# roots from the roof of the root hall (anchors and atmosphere)
for x in (6350, 7200, 8050, 9900, 11450, 12500):
    props.append({"type": "hang_root", "x": x, "y": 640 + (x % 7) * 20, "h": 1100})

def along(x0, x1, step, near, lift=90):
    """A dew trail that follows the ground (so it is right on the hills and in the dips)."""
    pts, x = [], x0
    while x <= x1:
        pts.append([x, GY(x, near) - lift])
        x += step
    return pts


# the roof of the cave over a ledge point: the ledge's underside (its top + depth + the drawn hanging edge)
def ROOF(x):
    return GY(x, 900) + 232


# living scenery (rule 14): >= 2 kinds in every environment
for x in (1500, 4300, 5900):
    props.append({"type": "life", "kind": "mist", "x": x, "y": GY(x, 930) - 10, "w": 1500, "thick": 110, "color": [0.84, 0.9, 0.97, 0.17]})
for x in (2500, 3700, 5300):
    props.append({"type": "life", "kind": "rays", "x": x, "y": 120, "h": 820, "w": 170, "color": [0.78, 0.88, 1.0]})
for x in (8450, 9250, 9950, 10700, 11450, 12050):
    props.append({"type": "life", "kind": "glow_flower", "x": x, "y": GY(x, 900), "color": [0.62, 0.45, 1.0] if x % 2 else [0.35, 0.9, 0.85]})
for x in (7500, 9100, 10950):
    props.append({"type": "life", "kind": "glow_flower", "x": x, "y": GY(x, 1420) + 4, "color": [0.9, 0.5, 0.95]})
for x in (9150, 10000, 11000, 11900):
    props.append({"type": "life", "kind": "drip", "x": x, "y": ROOF(x) - 4, "h": GY(x, 1420) - ROOF(x) + 4})
for x, floor_y in ((8650, 1345), (9650, 1435), (11650, 1360)):
    props.append({"type": "column", "x": x, "y": ROOF(x) - 20, "y1": GY(x, floor_y) + 10, "w": 150})
for x in (15500, 18100):
    props.append({"type": "life", "kind": "butterflies", "x": x, "y": GY(x, 900), "r": 240, "n": 4, "color": [1.0, 0.85, 0.5]})
for x in (16500, 19000):
    props.append({"type": "life", "kind": "rays", "x": x, "y": 80, "h": 900, "w": 200, "color": [1.0, 0.92, 0.65]})
props.append({"type": "life", "kind": "mist", "x": 17400, "y": GY(17400, 1040) - 10, "w": 1800, "thick": 100, "color": [0.92, 0.97, 1.0, 0.13]})

dew_paths = [
    # main route: ~30; they follow the ground
    [along(1100, 2300, 150, 900), 80],
    [[[4100, 840], [4300, 800], [4500, 840]], 100],
    [[[7150, 870], [7380, 820], [7600, 800], [7820, 770], [8050, 800]], 120],
    [along(12300, 13400, 150, 925), 100],
    [along(14800, 16200, 170, 900), 100],
    # upper (skill): 10
    [[[7000, 480], [7600, 460]], 120],
    [[[9500, 540], [10300, 530]], 160],
    # lower (cave): 12 (+5 in the pouch)
    [along(6600, 9200, 260, 1400, 70), 200],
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
    "id": "CH01_LV01_B", "chapter_id": 1, "level_id": 1, "era": "new", "hero_id": "arsam", "companion_id": "companion_fox",
    "objective": "c1_l1b_goal", "duration_target": 90, "difficulty": 2,
    "deeds": {"root_bridge": DEED},
    "zones": [[-100000, "envA_new"], [6300, "envB"], [14600, "envC"]],
    "ground": ground,
    "props": props,
    "vines": [[8200, 80, 300, 0.35]],
    "dew_paths": dew_paths,
    "enemies": [["murkling", 3350, GY(3350, 1030), 140], ["murkling", 15200, GY(15200, 850), 700], ["murkling", 9500, GY(9500, 1435), 500], ["stumpguard", 13200, GY(13200, 1252), 0]],
    "cages": [[X(86), GY(X(86), 1040)], [10800, 615], [10400, GY(10400, 1350) + 10, "hidden"]],
    "checkpoints": [[X(5), GY(X(5), 960) - 20], [X(20), 890], [X(30), GY(X(30), 930) - 10], [X(72), GY(X(72), 960) - 20], [X(85), GY(X(85), 1040) - 20]],
    "key_spots": [[4760, 905], [14250, GY(14250, 960) - 5], [16400, GY(16400, 960) - 15]],
    "exit": [X(95), GY(X(95), 860) - 10],
    "bounds": [-300, 20450],
    # the camera looks down where the way drops into the root cave and while the hero is in it (no blind fall)
    "camera_look": [[2150, 2900, 70], [6750, 7900, 230], [7900, 12700, 160]],
    "sections": [[X(5), "c1_l1b_s1"], [3800, "c1_l1b_s2"], [X(30), "c1_l1b_s3"], [12800, "c1_l1b_s4"], [16300, "c1_l1b_s5"], [18300, "c1_l1b_s6"]],
    "stars": [20, 35, 50],
    "story_events": [{"at": 400, "who": "hero", "line": "ch01.lv01.b.1"}, 
        {"at": 6500, "who": "fox", "line": "ch01.lv01.b.2"},
        {"at": X(95), "who": "hero", "line": "ch01.lv01.b.3"},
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
