#!/usr/bin/env python3
"""CH01_LV02_B «پل حافظه» (TASK_13 / 13b) -> game_v4/data/levels/ch01_l2_b.json (and _nodeed). The NEW world: Arsam +
Tikkit cross the unsteady memory bridge. Source: docs/CHAPTER_01_ROUTE_DESIGN.md §2 (CH01_LV02_B). It has its OWN map
(not the skeleton of CH01_LV01_B): L = 18000 px.
  P0 5 start (900) · P1 20 the root bridge's bank (3600) · cracked root (OB03, 4925) · P2 42 J1 (6000-6900: the
  ledge, the spring) · THE MEMORY BRIDGE 6900-8340 over the gorge · P3 the chest in the cave under the bridge (9000) ·
  the far ledge 8340-11300 · the rotten and the sound log 11300-11900 · P4 EN02 Barkshield on the far bank (13700)
  · P5 92 the clock piece (16500) · gate 95 (17100).
Ways (4): lower = through the bridge (drop) into the gorge cave: the dew pouch/chest, a cave creature, the ramp up to the
far bank; main = the ledge, the bridge, the far ledge, the logs, the valley; upper = the spring at J1 throws him onto
three runs of hanging planks over the bridge (gaps of 240 px: jump and glide), a cage on the third, down onto the far
ledge; hidden = behind the hanging moss in the cave (9400): Tikkit's light points there (DECISION_QUEUE Q18, no lens).
The deed bridge_wedges (old part): with it the wedges keep the bridge whole (one rope bridge); without it the bridge is
six shaky logs (OB03: each shakes 0.6 s, falls, grows back) - harder, never a dead end (cave and planks are open either way).
Environments: envA_new (the dead forest, open) -> envB (the gorge under the bridge: dark, underground, 5900-11300) ->
envD (the far bank, open). The time key lies in one of 3 places (seed), on the part all ways share.
  python3 game_v4/tools/levels/ch01_l2_b.py [--no-deed]
"""
import json
import math
import os
import sys

DEED = "--no-deed" not in sys.argv
FLOOR = 1430

ground = [
    # S1 the dead forest: a hill (13 deg), a flat, a dip, the climb out
    [[-400, 960], [900, 960], [1250, 880], [1700, 880], [2000, 960], [2500, 960], [2800, 1030], [3200, 1030], [3500, 950], [4100, 950], [4400, 880], [4800, 880]],
    # S2 after the cracked root (a shaky log in the gap 4800-5050): the climb down to the ledge of J1
    [[5050, 880], [5400, 880], [5700, 960], [6000, 960]],
    # J1 the ledge over the gorge (the cave opens below)
    {"pts": [[6000, 960], [6500, 960], [6900, 950]], "depth": 200},
    # the far ledge after the bridge: hills and dips (13-15 deg)
    {"pts": [[8340, 940], [8800, 940], [9100, 860], [9700, 860], [10000, 950], [10500, 950], [10800, 880], [11300, 880]], "depth": 200},
    # S5 the far bank (valley): a hill, a dip, a hill, a long climb
    [[11900, 950], [12300, 950], [12600, 880], [13100, 880], [13400, 960], [13900, 960], [14200, 1030], [14600, 1030], [14900, 950], [15600, 950],
     [15900, 870], [16400, 870], [16700, 950], [17300, 950], [17600, 880], [18400, 880]],
    # the gorge cave floor (lower way): waves under the ledges (the roof is 220+ px above it), the ramp up at the far bank
    [[6000, FLOOR], [6900, FLOOR + 10], [7500, FLOOR + 10], [7800, 1400], [8400, 1400], [8700, 1440], [9300, 1440], [9600, 1380], [10100, 1380],
     [10400, 1440], [10900, 1440], [11200, 1400], [11600, 1280], [11900, 1130]],
    # two root stumps halfway down into the gorge (the drop is seen before it is taken)
    [[6960, 1130], [7040, 1120], [7120, 1135]],
]


def GY(x, near):
    best = None
    for r in ground:
        pts = r["pts"] if isinstance(r, dict) else r
        for a, b in zip(pts, pts[1:]):
            if a[0] <= x <= b[0]:
                y = a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0] or 1)
                if best is None or abs(y - near) < abs(best - near):
                    best = y
    return round(best if best is not None else near)


def ROOF(x):
    return GY(x, 900) + 232


props = [
    {"type": "crumble", "x": 4925, "y": 880, "w": 250},                                   # the cracked root (OB03)
    {"type": "spring", "x": 6400, "y": 960, "power": 1650},
    {"type": "walkway", "x0": 6600, "x1": 7460, "y": 570, "y1": 560},
    {"type": "walkway", "x0": 7700, "x1": 8860, "y": 590, "y1": 600},
    {"type": "walkway", "x0": 9100, "x1": 10900, "y": 640, "y1": 620},
]
if DEED:
    props.append({"type": "bridge", "x0": 6900, "x1": 8340, "y": 950, "y1": 940, "mark": True})
else:
    # six shaky logs, each 240 px: it shakes 0.6 s after a step, falls, grows back (never a dead end)
    for i in range(6):
        cx = 6900 + 120 + 240 * i
        props.append({"type": "crumble", "x": cx, "y": round(950 - 10 * (i + 0.5) / 6), "w": 240})
props += [
    {"type": "crumble", "x": 11380, "y": 880, "w": 250},                                  # the rotten log
    {"type": "log", "x0": 11500, "x1": 11900, "y": 880, "y1": 950, "glow": True},         # the sound log (Tikkit lights it)
    {"type": "hide_moss", "x": 9400, "y": 1180, "h": GY(9400, FLOOR) - 1180 + 40},
    {"type": "chest", "x": 9000, "y": GY(9000, FLOOR) + 14, "drops": 5},
]
deco = [
    ("props/envA_new/p12", 700, 960, 170, False), ("props/envA_new/p19", 1500, 880, 150, True), ("props/envA_new/p24", 2300, 960, 130, False),
    ("props/envA_new/p26", 2650, 960, 110, True), ("props/envA_new/p11", 3000, 1030, 260, False), ("props/envA_new/p18", 3800, 950, 90, False),
    ("props/envA_new/p17", 4300, 920, 120, False), ("props/envA_new/p20", 5500, 880, 120, True), ("props/envB/p18", 6150, 960, 170, False),
    ("props/envB/p19", 6700, FLOOR + 6, 180, False), ("props/envB/p21", 8900, FLOOR + 6, 300, False), ("props/envB/p11", 10200, 1380, 420, True),
    ("props/envB/p15", 7700, 1400, 230, False), ("props/envB/p18", 10600, 950, 150, True), ("props/envB/p19", 9500, 860, 120, True),
    ("props/envA_old/p18", 12100, 950, 200, False), ("props/envA_old/p24", 12800, 880, 150, False), ("props/envA_old/p30", 13200, 880, 130, False),
    ("props/envA_old/p12", 13700, 960, 120, True), ("props/envC/p05", 14400, 1030, 220, False), ("props/envA_old/p27", 15300, 950, 110, False),
    ("props/envA_old/p14", 16000, 870, 110, True), ("props/envA_old/p31", 16900, 950, 120, False), ("props/envA_old/p25", 17800, 880, 110, False),
]
for art, x, y, h, flip in deco:
    props.append({"type": "deco", "art": art, "x": x, "y": GY(x, y), "h": h, "flip": flip})
for x in (6200, 7000, 7900, 9200, 10500, 11000):
    props.append({"type": "hang_root", "x": x, "y": 640 + (x % 7) * 20, "h": 1100})
# living scenery (rule 14): >= 2 kinds in every environment
for x in (1500, 4300, 5500):
    props.append({"type": "life", "kind": "mist", "x": x, "y": GY(x, 930) - 10, "w": 1500, "thick": 110, "color": [0.84, 0.9, 0.97, 0.17]})
for x in (2400, 3700, 5000):
    props.append({"type": "life", "kind": "rays", "x": x, "y": 120, "h": 820, "w": 170, "color": [0.78, 0.88, 1.0]})
for x in (8450, 9250, 9950, 10700, 11200):
    props.append({"type": "life", "kind": "glow_flower", "x": x, "y": GY(x, 900), "color": [0.62, 0.45, 1.0] if x % 2 else [0.35, 0.9, 0.85]})
for x in (7500, 8900, 10300):
    props.append({"type": "life", "kind": "glow_flower", "x": x, "y": GY(x, FLOOR) + 4, "color": [0.9, 0.5, 0.95]})
for x in (8800, 9700, 10600):
    props.append({"type": "life", "kind": "drip", "x": x, "y": ROOF(x) - 4, "h": GY(x, FLOOR) - ROOF(x) + 4})
for x, floor_y in ((8700, 1440), (9600, 1380), (10900, 1440)):
    props.append({"type": "column", "x": x, "y": ROOF(x) - 20, "y1": GY(x, floor_y) + 10, "w": 150})
for x in (13000, 16300):
    props.append({"type": "life", "kind": "butterflies", "x": x, "y": GY(x, 900), "r": 240, "n": 4, "color": [1.0, 0.85, 0.5]})
for x in (12400, 14800, 17000):
    props.append({"type": "life", "kind": "rays", "x": x, "y": 80, "h": 900, "w": 200, "color": [1.0, 0.92, 0.65]})
props.append({"type": "life", "kind": "mist", "x": 14400, "y": GY(14400, 1030) - 10, "w": 1800, "thick": 100, "color": [0.92, 0.97, 1.0, 0.13]})


def along(x0, x1, step, near, lift=90):
    pts, x = [], x0
    while x <= x1:
        pts.append([x, GY(x, near) - lift])
        x += step
    return pts


def count(path, sp):
    n, acc = 0, sp
    for a, b in zip(path, path[1:]):
        seg = math.dist(a, b)
        while acc <= seg:
            n += 1
            acc += sp
        acc -= seg
    return n


dew_paths = [
    [along(1000, 2300, 150, 900), 80],
    [along(3400, 4700, 160, 900), 90],
    [[[6950, 860], [7300, 810], [7650, 790], [8000, 810], [8350, 850]], 130],          # the arc over the bridge
    [along(8450, 11200, 220, 900), 130],
    [along(12000, 13300, 160, 900), 90],
    [along(14800, 16300, 170, 900), 100],
    [[[6800, 500], [7400, 490]], 120],                                                # upper (skill): the planks
    [[[9150, 560], [10800, 550]], 160],
    [along(7000, 11000, 300, 1400, 70), 200],                                         # lower: the gorge
]
data = {
    "id": "CH01_LV02_B", "chapter_id": 1, "level_id": 2, "era": "new", "hero_id": "arsam", "companion_id": "companion_fox",
    "objective": "c1_l2b_goal", "duration_target": 90, "difficulty": 3,
    "deeds": {"bridge_wedges": DEED},
    "zones": [[-100000, "envA_new"], [5900, "envB"], [11150, "envD"]],
    "ground": ground, "props": props,
    "vines": [], "dew_paths": dew_paths,
    "enemies": [["murkling", 3000, GY(3000, 1030), 140], ["murkling", 10500, GY(10500, 1440), 420], ["barkshield", 13650, GY(13650, 960), 220], ["stiltmurk", 7400, GY(7400, 1440), 300]],
    "cages": [[16500, GY(16500, 870)], [9800, 631], [9400, GY(9400, FLOOR) + 10, "hidden"]],
    "checkpoints": [[900, GY(900, 960) - 20], [3600, GY(3600, 950) - 20], [6000, GY(6000, 960) - 10], [11950, GY(11950, 950) - 20], [14000, GY(14000, 960) - 20]],
    "key_spots": [[2200, GY(2200, 960) - 5], [5300, GY(5300, 880) - 5], [12500, GY(12500, 940) - 5]],
    "exit": [17100, GY(17100, 950) - 10],
    "bounds": [-300, 18450],
    # the camera looks down where the way drops into the gorge and while the hero is in it (no blind fall)
    "camera_look": [[2150, 2900, 70], [6600, 8400, 470], [8400, 11300, 160]],
    "sections": [[900, "c1_l2b_s1"], [5000, "c1_l2b_s2"], [6000, "c1_l2b_s3"], [12900, "c1_l2b_s4"], [16300, "c1_l2b_s5"]],
    "stars": [20, 35, 50],
    "story_events": [{"at": 900, "who": "tikkit", "line": "c1_l2b_tikkit_1"}, {"at": 17100, "who": "tikkit", "line": "c1_l2b_tikkit_2"}],
    "paths": {
        "main": ["P0", "P1", "P2", "bridge", "far_ledge", "logs", "P4", "P5", "gate"],
        "lower": ["P2", "gorge", "chest", "ramp", "P4"],
        "upper": ["P2", "spring", "planks1", "planks2", "planks3", "cage2", "far_ledge"],
        "hidden": ["gorge", "moss", "cage3", "gorge"],
    },
}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels", "ch01_l2_b.json" if DEED else "ch01_l2_b_nodeed.json")
json.dump(data, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("wrote", out, "deed" if DEED else "no deed", "| dew", sum(count(p, s) for p, s in dew_paths))
