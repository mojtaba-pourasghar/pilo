#!/usr/bin/env python3
"""CH01_LV02_A «بستن دو کرانه» (TASK_13) -> game_v4/data/levels/ch01_l2_a.json. The OLD world: the young grandfather (the
hammer, no companion) locks the two piers of a half-broken log bridge with wedges (deed bridge_wedges: both). Source:
docs/CHAPTER_01_ROUTE_DESIGN.md §2 (CH01_LV02_A). Design x% of L = 14000 px.
  P0 5 start (700) · P1 18 the left bank · P2 35 J1 (4900): the broken bridge begins · P3 wedge 1 on the J1 ledge (4480: the left pier, so that every way meets it)
  · P4 52 the optional branch with clock 1 (the high planks, 6100) · P5 ~69 wedge 2 at the end of the log (9650)
  · P6 the log with the carved sign (8800-9520) · P7 95 the exit.
Ways: lower = the cave under the bridge (dew, a hidden clock behind hanging moss, 6900), a ramp up to the end of the
log; middle = two shaky logs (OB03: they shake 0.6 s and fall, then grow back: never a dead end) over the first gap,
the ledge with its hills, two more shaky logs over the second gap; upper = the spring throws him onto the high planks.
Barkshield (EN02) walks the dip before the exit: the hammer frees it. A fall under the bridge is a walk in the cave.
Environments: envA_old (a bright meadow) -> envB (under the bridge: dark, underground) -> envD (the far bank).
  python3 game_v4/tools/levels/ch01_l2_a.py
"""
import json, math, os

FLOOR = 1420
ground = [
    # S1: the meadow: a 19 deg hill, a flat stretch, down again; the springing root learns the jump
    [[-400, 960], [800, 960], [1150, 840], [1700, 845], [2050, 960], [2450, 960], [2800, 965],
     # S2: a pit with sloped sides (walk out of it: a fall is never the end), the log lies across it
     [3050, 1120], [3400, 1120], [3650, 965], [3900, 930], [4200, 950], [4300, 950]],
    # J1 ledge: the cave opens below it
    {"pts": [[4300, 950], [4650, 950]], "depth": 200},
    # the main ledge after the mushroom cap: hills and dips
    {"pts": [[5250, 880], [5600, 880], [5900, 960], [6400, 960], [6700, 880], [6900, 880]], "depth": 200},
    {"pts": [[7300, 880], [7500, 960], [8000, 960], [8300, 900], [8800, 925]], "depth": 200},
    # the golden nest: a hill, a dip, a hill, the nest (P8) and the gate
    [[9500, 950], [9800, 950], [10000, 870], [10500, 870], [10800, 960], [11300, 960], [11600, 1040], [12000, 1040], [12300, 950], [12800, 950], [13100, 880], [13600, 880], [14200, 950]],
    # the root cave floor (lower route): waves under the ledge, a ramp up to the nest
    [[4300, FLOOR], [5000, FLOOR], [5400, 1345], [6000, 1345], [6300, 1440], [7000, 1440], [7300, 1360], [7800, 1360], [8100, 1440], [8500, 1440],
     [8800, 1400], [9100, 1260], [9300, 1170], [9500, 1130]],
    # two root stumps halfway down into the cave at the gap
    [[4660, 1120], [4750, 1110], [4840, 1125]],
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


props = [
    {"type": "log", "x0": 2800, "x1": 3650, "y": 962, "y1": 962},
    # the first gap: two shaky logs (OB03)
    {"type": "crumble", "x": 4800, "y": 944, "w": 240},
    {"type": "crumble", "x": 5090, "y": 912, "w": 240},
    # the second gap in the ledge: two more
    {"type": "crumble", "x": 7000, "y": 880, "w": 240},
    {"type": "crumble", "x": 7250, "y": 880, "w": 240},
    {"type": "work", "x": 4480, "y": GY(4480, 950), "deed": "bridge_wedges", "kind": "wedge", "part": 1, "parts": 2, "hold": 1.2},
    {"type": "work", "x": 9680, "y": GY(9680, 950), "deed": "bridge_wedges", "kind": "wedge", "part": 2, "parts": 2, "hold": 1.2},
    {"type": "spring", "x": 5560, "y": GY(5560, 880), "power": 1650},
    {"type": "walkway", "x0": 5650, "x1": 6500, "y": 560, "y1": 545},
    {"type": "hide_moss", "x": 6900, "y": 1180, "h": GY(6900, 1440) - 1180 + 40},
    {"type": "log", "x0": 8800, "x1": 9520, "y": 930, "y1": 948, "mark": True},
    {"type": "chest", "x": 8400, "y": GY(8400, 1440) + 14, "drops": 4},
]
deco = [
    ("props/envA_old/p18", 600, 960, 200, False), ("props/envA_old/p24", 1500, 845, 150, False), ("props/envA_old/p30", 2250, 960, 130, False),
    ("props/envA_old/p12", 2500, 960, 120, True), ("props/envA_old/p27", 3800, 930, 110, False), ("props/envA_old/p14", 4100, 950, 110, True),
    ("props/envB/p18", 4450, 950, 170, False), ("props/envB/p19", 5600, FLOOR + 6, 180, False), ("props/envB/p21", 7500, FLOOR + 6, 300, False),
    ("props/envB/p15", 6200, FLOOR + 6, 230, False), ("props/envB/p11", 8000, FLOOR + 10, 420, True), ("props/envB/p18", 7000, 960, 150, True),
    ("props/envA_old/p25", 9800, 950, 110, False), ("props/envA_old/p31", 10300, 870, 120, False), ("props/envA_old/p12", 11000, 960, 120, True),
    ("props/envC/p05", 11800, 1040, 220, False), ("props/envA_old/p24", 12100, 1040, 150, False), ("props/envA_old/p14", 13200, 880, 110, True),
    ("props/envA_old/p27", 13700, 880, 110, False),
]
for art, x, y, h, flip in deco:
    props.append({"type": "deco", "art": art, "x": x, "y": GY(x, y), "h": h, "flip": flip})
for x in (5000, 6000, 6800, 7600, 8300):
    props.append({"type": "hang_root", "x": x, "y": 640 + (x % 7) * 20, "h": 1100})


def ROOF(x):
    return GY(x, 900) + 232


# living scenery: mist and rays in the meadow, glow flowers and drips under the roots, butterflies in the nest
for x in (1200, 3300):
    props.append({"type": "life", "kind": "mist", "x": x, "y": GY(x, 960) - 10, "w": 1500, "thick": 100, "color": [1.0, 0.95, 0.82, 0.15]})
for x in (900, 2200):
    props.append({"type": "life", "kind": "rays", "x": x, "y": 100, "h": 800, "w": 180, "color": [1.0, 0.93, 0.7]})
for x in (5700, 6500, 7300, 8100, 8700):
    props.append({"type": "life", "kind": "glow_flower", "x": x, "y": GY(x, 900), "color": [0.62, 0.45, 1.0] if x % 2 else [0.35, 0.9, 0.85]})
for x in (5400, 6400, 7700, 8600):
    props.append({"type": "life", "kind": "glow_flower", "x": x, "y": GY(x, 1420) + 4, "color": [0.9, 0.5, 0.95]})
for x in (5700, 6700, 7600, 8500):
    props.append({"type": "life", "kind": "drip", "x": x, "y": ROOF(x) - 4, "h": GY(x, 1420) - ROOF(x) + 4})
for x, fy in ((5600, 1345), (7000, 1440), (8300, 1440)):
    props.append({"type": "column", "x": x, "y": ROOF(x) - 20, "y1": GY(x, fy) + 10, "w": 150})
for x in (10400, 12900):
    props.append({"type": "life", "kind": "butterflies", "x": x, "y": GY(x, 900), "r": 240, "n": 4, "color": [1.0, 0.85, 0.5]})
for x in (11300, 13400):
    props.append({"type": "life", "kind": "rays", "x": x, "y": 80, "h": 900, "w": 200, "color": [1.0, 0.9, 0.55]})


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
    [along(900, 2200, 150, 900), 80],                                   # main: ~
    [along(3700, 4300, 150, 940), 100],
    [[[4700, 860], [4850, 800], [5000, 790], [5150, 800], [5250, 820]], 100],   # the arc over the gap (the mushroom cap)
    [along(5700, 6850, 190, 900, 90), 120],
    [[[6900, 840], [7100, 790], [7300, 840]], 100],                       # the arc over the second gap
    [along(7350, 9200, 190, 900, 90), 120],
    [along(9800, 11200, 190, 900, 90), 120],
    [along(11700, 13700, 220, 950, 90), 130],
    [[[5700, 480], [6400, 470]], 120],                                  # upper: the branch
    [along(4400, 9000, 330, 1400, 70), 220],                            # lower: the cave
]
data = {
    "id": "CH01_LV02_A", "chapter_id": 1, "level_id": 2, "era": "old", "hero_id": "grandfather", "companion_id": "",
    "objective": "c1_l2a_goal", "duration_target": 90, "difficulty": 2,
    "deeds": {"bridge_wedges": "two work spots: the wedge at each pier (hold 1.2 s each)"},
    "zones": [[-100000, "envA_old"], [4000, "envB"], [9400, "envD"]],
    "ground": ground, "props": props,
    "vines": [], "dew_paths": dew_paths,
    "enemies": [["barkshield", 10300, GY(10300, 870), 330]],
    "cages": [[11500, GY(11500, 1000)], [6100, 560], [6900, GY(6900, 1440) + 10, "hidden"]],
    "checkpoints": [[700, GY(700, 960) - 20], [3650, GY(3650, 960) - 10], [4300, GY(4300, 950) - 20], [9600, GY(9600, 950) - 20]],
    "key_spots": [[1700, GY(1700, 845) - 5], [3600, GY(3600, 960) - 5], [11200, GY(11200, 960) - 5]],
    "exit": [13500, GY(13500, 880) - 10],
    "bounds": [-300, 14300],
    "camera_look": [[4500, 5200, 230], [5200, 9000, 160]],
    "sections": [[700, "c1_l2a_s1"], [2300, "c1_l2a_s2"], [4200, "c1_l2a_s3"], [5700, "c1_l2a_s4"], [9700, "c1_l2a_s5"]],
    "stars": [20, 35, 50],
    "story_events": [{"at": 700, "who": "grandfather", "line": "ch01.lv02.a.1"}, {"at": 13500, "who": "grandfather", "line": "ch01.lv02.a.2"}],
    "paths": {"main": ["P0", "P1", "P2", "J1", "logs", "P3", "logs2", "P6", "P5", "P7", "gate"], "lower": ["J1", "cave", "ramp", "P6"],
              "upper": ["J1", "logs", "spring", "branch", "clock1", "ledge", "P6"], "hidden": ["cave", "moss", "clock2", "cave"]},
}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels", "ch01_l2_a.json")
json.dump(data, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("wrote", out, "| dew", sum(count(p, s) for p, s in dew_paths))
