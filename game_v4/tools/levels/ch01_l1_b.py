#!/usr/bin/env python3
"""CH01_LV01_B «پیلو را نجات بده» (TASK_24) -> game_v4/data/levels/ch01_l1_b.json. The NEW world: Arsam finds baby Pilo in a smoke cage and raises him.
Source: docs/LEVEL_CH01_L1_DESIGN_FOR_APPROVAL.md section 2 (6 scenes).
  B1 light trail (0-4300)     the grey forest; two arrows of light to the points of light; a still Murkling
  B2 smoke cage (4300-9800)   the cage cave: an escape puzzle - arrow to the rope (a plank), arrow to the log (a ramp), arrow to the lamp
                              mushroom (it clears the smoke gate); the spring mushroom + the high branch is the way around
  B3 food (9800-13000)        three glowing berries: on a branch (shoot it down), on a stone in the pond, behind a Barkshield
  B4 the house (13000-14800)  four pieces (sticks, roof, moss, leaves); with the old part's nest deed the house starts one piece ahead
  B5 night (14800-17500)      Pilo sleeps; the mushrooms around him light: he has light
  B6 training (17500-20500)   Arsam touches the lamp; Pilo tries three times (fail, fail, success); the dark ledge is lit; green returns
Environments: l1_grey (B1) -> l1_cage (B2) -> l1_dusk (B3-B4) -> l1_night (B5) -> l1_mdawn (B6).
  python3 game_v4/tools/levels/ch01_l1_b.py
"""
import json, os

ground = []


def GY(x, near):
    best = None
    for r in ground:
        pts = r["pts"] if isinstance(r, dict) else r
        for (a, b) in zip(pts, pts[1:]):
            if a[0] <= x <= b[0]:
                y = a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0] or 1)
                if best is None or abs(y - near) < abs(best - near):
                    best = y
    return round(best if best is not None else near)


F = 940
LEDGE = 560
WATER = 1010
ground += [
    # B1: two hills (17 deg), flat
    [[-2000, F], [800, F], [1500, 740], [2100, 740], [2900, F], [4400, F]],
    # B2: the cave floor; the ledge of the cage (a rock shelf, 380 up) and its way down on the right (16 deg)
    [[4400, F], [10000, F]],
    {"pts": [[7230, LEDGE + 110], [7270, LEDGE + 30], [7330, LEDGE], [8700, LEDGE], [9500, 760], [9900, F]], "depth": 360, "float": True},       # a floating rock shelf: round underside, no wall to the bottom
    # B3: flat, the pond's banks (the bed lies under the water), flat again
    [[10000, F], [11050, F]],
    [[11050, F], [11200, 1060], [11330, 1210], [11450, 1290]],            # TASK_33: sloped banks, not walls
    [[11450, 1290], [11950, 1290]],
    [[11950, 1290], [12070, 1210], [12200, 1060], [12350, F]],
    [[12350, F], [17500, F]],
]
props = []
cps = [[300, F], [4500, F], [8500, LEDGE], [10100, F], [12900, F], [14700, F]]

GREYTINT = [0.74, 0.78, 0.76]


def deco(art, x, h, flip=False, sway=0.0, z=-1, tint=None, y=None):
    p = {"type": "l1_deco", "art": art, "x": x, "y": y if y is not None else GY(x, F), "h": h, "flip": flip, "sway": sway, "z": z, "raw": y is not None}
    if tint:
        p["tint"] = tint
    props.append(p)


# ---- Pilo is only a sign before the end (TASK_30 row 9): a cry, a light trail, a shadow dragged by smoke
props += [{"type": "l1_sign", "kind": "cry", "x": 2700, "y": F}, {"type": "l1_sign", "kind": "shadow", "x": 14400, "y": F}]
# the grey forest gives way to colour: a veil of grey smoke across the border (no straight line)
for x, fl in [(4150, False), (4350, True)]:
    props.append({"type": "l1_deco", "art": "smoke_col_a", "x": x, "y": F, "h": 300, "z": 6, "raw": True, "sway": 1.0, "flip": fl, "shadow": False})
# ---- B1 the grey forest
for x, art, h, fl in [(600, "stump_b", 150, False), (1200, "stone_a", 150, True), (1750, "old_tree", 480, False), (2500, "stone_a", 120, False),
                      (3050, "stump_c", 130, True), (3800, "rock_c", 130, False)]:
    deco(art, x, h, fl, 0.3 if art == "old_tree" else 0.0, -2 if art == "old_tree" else -1, GREYTINT)
for x in (900, 2250, 3400):
    deco("bush_wide", x, 120, x % 2 == 0, 0.8, -1, GREYTINT)
# Q83: six points of light spread over the scenes up to the cage (2 in the grey forest, 2 by the food, 1 in the night, 1 in the cage cave);
# the x here is before the scene order shift (off(x) below)
props += [
    {"type": "l1_light", "x": 1150, "y": F},
    {"type": "l1_light", "x": 2450, "y": GY(2450, 740)},
    {"type": "l1_light", "x": 10400, "y": F},
    {"type": "l1_light", "x": 13300, "y": F},
    {"type": "l1_light", "x": 16300, "y": F},
    {"type": "l1_light", "x": 4600, "y": F},
]
# ---- B2 the cage cave
for x, art, h, fl in [(4750, "stump_a", 140, False), (5350, "rock_c", 140, True), (9100, "stone_a", 150, False), (9700, "stump_b", 140, False)]:
    deco(art, x, h, fl, 0.0, -1, [0.8, 0.82, 0.9])
props += [
    {"type": "l1_spring", "x": 5950, "y": F, "power": 1650},
    {"type": "l1_branch", "x": 6850, "y": 470, "w": 1300, "art": "branch_long", "posts": [-500]},
    {"type": "l1_log", "x": 6150, "y": F, "x1": 6850, "y1": 750},
    {"type": "l1_rope", "x": 7180, "y": F, "top": LEDGE},
    {"type": "l1_lamp", "x": 7650, "y": F},
    {"type": "l1_gate", "x": 7800, "y": LEDGE, "h": 330},
    {"type": "hang_root", "x": 8200, "y": 190, "h": 1100},
    {"type": "l1_cage", "x": 8200, "y": 190, "h": 330},
]
# ---- B3 food
props += [
    {"type": "l1_deco", "art": "berry_branch", "x": 10650, "y": F, "h": 420, "z": -1, "sway": 0.3, "tint": [0.9, 0.92, 0.95]},
    {"type": "l1_berry", "kind": "blue", "x": 10650 + 120, "y": 700, "h": 64, "hang": True, "ground_y": F, "raw": True},
    {"type": "l1_water", "x0": 11100, "x1": 12300, "y": WATER, "floor": 1290},
    {"type": "l1_branch", "x": 11625, "y": 960, "w": 240, "art": "step_stone_a"},
    {"type": "l1_berry", "kind": "pink", "x": 11625, "y": 960, "h": 64, "raw": True},
    {"type": "l1_deco", "art": "berry_bush", "x": 12900, "y": F, "h": 170, "z": -1, "sway": 0.5},
    {"type": "l1_berry", "kind": "green", "x": 12900, "y": F, "h": 64},
]
for x in (11400, 11880):
    props.append({"type": "l1_deco", "art": "lily_bud", "x": x, "y": WATER + 12, "h": 56, "z": 8, "raw": True, "shadow": False})
deco("reeds", 11260, 170, False, 1.0)
deco("reeds", 11990, 170, True, 1.0)
for x, art, h in [(10300, "stone_a", 120), (12350, "stump_c", 130)]:
    deco(art, x, h, x % 2 == 0)
# ---- B4 the house
props += [
    # TASK_32: no four-piece building: a two-action rope puzzle (an arrow cuts a knot: the roof beam falls onto the frame, then the leaf curtain)
    {"type": "l1_hknot", "kind": "roof", "x": 14400, "y": 640, "px": 0, "py": 150},
    {"type": "l1_hknot", "kind": "curtain", "x": 14900, "y": 640, "px": 0, "py": 0, "gust": -330},
    {"type": "l1_house", "x": 14650, "y": F},
    {"type": "l1_night", "x": 14950},
]
for x, art, h in [(13050, "rock_c", 120), (13550, "stump_a", 130), (14450, "stone_a", 110)]:
    deco(art, x, h, x % 2 == 0)
# ---- B5 the night: mushrooms that glow when Pilo is near
for x, c in [(15250, "blue"), (15650, "pink"), (16100, "red"), (16550, "blue"), (16950, "pink"), (17300, "red")]:
    props.append({"type": "l1_mush", "x": x, "y": GY(x, F), "color": c, "h": 150 + (x % 3) * 20})
deco("fallen_trunk", 15900, 220, False, 0.0, -1)
dew_paths = [
    [[[600, 880], [1000, 800], [1400, 740]], 70],
    [[[2300, 660], [2600, 720]], 70],
    [[[5000, 880], [5400, 880]], 80],
    [[[6500, 410], [7100, 410]], 90],
    [[[8300, 500], [8600, 500]], 80],
    [[[10200, 880], [10500, 880]], 80],
    [[[13100, 880], [13500, 880]], 80],
    [[[16000, 880], [16500, 880]], 80],
]

# ---- order (TASK_30 row 9): the cage block [4400,10000) goes LAST (+7500); food/house/night [10000,17500) come second (-5600).
def off(x):
    return 0 if x < 4400 else (7500 if x < 10000 else -5600)


for i, seg in enumerate(ground):
    pts = seg["pts"] if isinstance(seg, dict) else seg
    o = off((pts[0][0] + pts[-1][0]) / 2.0)
    moved = [[a + o, b] for (a, b) in pts]
    ground[i] = dict(seg, pts=moved) if isinstance(seg, dict) else moved
ground.append([[17500, F], [20000, F]])             # the way on to the gate
XKEYS = ("x", "x1", "x0")
for pr in props:
    o = off(pr["x"] if "x" in pr else pr["x0"])
    for k in XKEYS:
        if k in pr:
            pr[k] += o
for dp in dew_paths:
    o = off(dp[0][0][0])
    dp[0] = [[a + o, b] for (a, b) in dp[0]]
cps[:] = [[x + off(x), y] for (x, y) in cps]
cps[:] = sorted(cps, key=lambda c: c[0])
# ---- TASK_33 row 4: the ends of the world are a visible cliff, never an invisible wall (rule 16)
deco("cliff_a", -790, 700, False, 0.0, -1)
deco("cliff_b", -570, 520, True, 0.0, -2)
CAVETINT = [0.42, 0.45, 0.72]      # Q83: the end cliff stands in the cage cave: its stone takes the cave's cool dark blue, not daylight beige
deco("cliff_b", 19390, 700, True, 0.0, -1, CAVETINT)
deco("cliff_a", 19170, 520, False, 0.0, -2, [0.36, 0.38, 0.64])


# ---- TASK_33 row 5: the trail of light, scene to scene, to the cage (a dot every 130 px on the ground he walks)
_trail = []
for _x in range(500, 15560, 130):          # (Q83: on past the cave's gate, to the foot of the cage's ledge)
    _trail.append([_x, GY(_x, F)])
props.append({"type": "l1_trail", "x": 0, "y": 0, "pts": _trail})

data = {
    "id": "CH01_LV01_B", "chapter_id": 1, "level_id": 1, "era": "new", "l1": True, "hero_id": "arsam", "companion_id": "",
    "objective": "c1_l1b_goal", "goal_start": "b_goal_light", "duration_target": 150, "difficulty": 2,
    "deeds": {"nest_built": True},
    "bottom": 2200,
    "zones": [[-100000, "l1_grey"], [4300, "l1_dusk"], [9200, "l1_night"], [11900, "l1_cage"]],
    "ground": ground, "props": props, "vines": [], "dew_paths": dew_paths,
    "enemies": [["murkling", 3300, F, 120], ["murkling", 5400 + 7500, F, 300], ["barkshield", 8600 + 7500, LEDGE, 160], ["barkshield", 12450 - 5600, F, 250]],
    "cages": [],
    "checkpoints": cps,
    "key_spots": [[2250, 660], [12600, 880], [8400, 560]],
    "exit": [18600, F], "no_gate": True, "bounds": [-300, 18900],
    "camera_look": [[300, 4000, 150], [11900, 14700, 120]],
    "sections": [[11950, "b_line_cage"], [4400, "b_line_berry"]],
    "stars": [20, 35, 50],
    "story_events": [],
    "paths": {"main": ["B1", "B3", "B4", "B5", "B2", "gate"], "upper": ["spring", "branch"], "lower": ["floor"], "hidden": []},
}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels", "ch01_l1_b.json")
json.dump(data, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("wrote", out, len(props), "props")
