#!/usr/bin/env python3
"""CH01_LV01_A «دزدیدن تخم» (TASK_24) -> game_v4/data/levels/ch01_l1_a.json. The OLD world: the young grandfather steals the time egg from the island
of the shining pond and builds it a safe nest. Source: docs/LEVEL_CH01_L1_DESIGN_FOR_APPROVAL.md section 1 (8 scenes).
  S1 dawn (0-3800)         a real hill (17 deg) up and down, the forest wakes; the light of the egg is seen far away
  S2 bushes (3800-7600)    flat with two patrolling smoke guards; hiding bushes; the cloak (skill button) works anywhere
  S3 canopy (7600-10500)   up: a climbing vine, a branch, the spring mushroom, a high branch; low: the ground under it past a guard
  S4 trunk slide (10500-12000) steep (29 deg) slide inside the hollow trunk; a fork: left into the pond, right the dry roots (coins)
  S5 swim (11900-16650)    the glowing pond: swimming, smoke fish, sticky weed, bubbles; the bed of the pond
  S6 the island (15200-16000) the nest with the golden egg, two guards, bushes, rock; stepping stones to the right bank
  S7 chase (15600-21300)   the wall of smoke follows once the egg is taken: run (hills), bridge or slide-and-climb, bushes + the cloak
  S8 garden (21300-24500)  the safe place: sticks, moss, the egg, leaves = the nest in four steps; three berries; the gate (a great tree)
Environments: l1_dawn (S1-S3, S7) -> l1_trunk (S4) -> l1_pond (S5-S6) -> l1_garden (S8).
  python3 game_v4/tools/levels/ch01_l1_a.py
"""
import json, math, os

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


F = 940          # the flat of the forest floor
W = 1400         # the water surface of the pond
ISL = 1250       # the island's top (150 above the water)
BANK = 1250      # the right bank

ground += [
    # S1 dawn: flat start, a 17-degree hill up, a plateau, down (15 deg), flat
    [[-2000, F], [700, F], [1500, 700], [2000, 700], [2900, 950], [3800, 950]],
    # S2: flat with two small bumps (<10 deg)
    [[3800, 950], [4600, 950], [4900, 905], [5600, 905], [5900, 950], [7600, 950]],
    # S3 low route: flat under the canopy, a ramp (15 deg) up to the trunk door
    [[7600, 950], [9800, 950], [10300, 860], [10900, 860]],
    # S4 the slide: 29 degrees down from the door to the pond (the left fork); the right fork is the dry-roots ledge
    [[10900, 860], [11000, 880], [11900, 1410]],
    [[11350, 1115], [12100, 1130], [12300, 1300], [12450, 1600], [12600, 1850], [12700, 1890]],        # the dry-roots ledge ends in a slope into the water (no cut)
    # S5 the bed of the pond: a ramp (38 deg) down, flat, up to the island's foot
    [[11900, 1410], [12500, 1890], [16420, 1890]],
    # S6 the island's plateau (with walls down to the bed) and the right bank
    [[14800, 1890], [14980, 1640], [15110, 1440], [15210, ISL], [15350, ISL], [15950, ISL], [16050, ISL], [16150, 1440], [16280, 1640], [16420, 1890]],     # the island is a mound, not a block with walls
    # S7 the brook in its hollow under the log bridge and the plateau to the garden. TASK_34 row 3: ONE run from the bank over the hollow
    # to the garden (three runs met at 19900 with a 40 px step and a straight vertical edge of dark earth = a cut)
    # Q83: the bank out of the pond is 1.5:1 at most (16420-16870)
    [[16420, 1890], [16560, 1680], [16700, 1470], [16840, 1260], [16870, BANK], [17400, BANK], [18200, 990], [19000, 990], [19350, 1280], [19650, 1280],
     [19900, 990], [21000, 990], [21400, 900]],
    # S8 the garden: flat
    [[21400, 900], [25900, 900]],
]

props = []
cps = [[300, F], [3700, 950], [7600, 950], [10850, 860], [15260, ISL], [16950, BANK], [19950, 990], [21500, 900]]


def deco(art, x, h, flip=False, sway=0.0, z=-1, y=None, shadow=True):
    props.append({"type": "l1_deco", "art": art, "x": x, "y": y if y is not None else GY(x, 950), "h": h, "flip": flip, "sway": sway, "z": z, "shadow": shadow, "raw": y is not None})


# ---- S1 dawn: trees, stumps, rocks, reeds (every piece on the ground line)
for x, art, h, fl in [(500, "stump_b", 150, False), (1150, "stone_a", 150, False), (1750, "old_tree", 520, False), (2350, "stone_a", 120, True),
                      (2750, "stump_c", 120, False), (3300, "rock_c", 130, False)]:
    deco(art, x, h, fl, 0.5 if art == "old_tree" else 0.0, -2 if art == "old_tree" else -1)
for x in (900, 2150, 3050):
    deco("bush_wide", x, 120, x % 2 == 0, 1.0, -1)
# ---- S2 bushes: hiding bushes (l1_bush), decorative reeds and rocks between them
for x, art in [(4300, "bush_a"), (5150, "bush_b"), (6300, "bush_a"), (7050, "bush_wide")]:
    props.append({"type": "l1_bush", "x": x, "y": GY(x, 950), "art": art, "h": 235 if art != "bush_wide" else 190})
for x, art, h in [(4650, "rock_s", 110), (5550, "stone_a", 120), (6650, "stump_a", 140)]:
    deco(art, x, h, x % 2 == 0)
props.append({"type": "l1_guard", "x": 4800, "y": GY(4800, 950), "x0": 4500, "x1": 5300, "speed": 80, "range": 440, "facing": 1})
props.append({"type": "l1_guard", "x": 6000, "y": GY(6000, 950), "x0": 5700, "x1": 6900, "speed": 85, "range": 440, "facing": -1})
# smoke columns far from the path (chimneys of Murk)
for x in (5400, 6600):
    deco("smoke_col_b", x, 260, False, 1.0, -3, shadow=False)
# ---- S3 canopy: the vine up, the branch, the spring, the high branch; the low way under (a guard and a bush)
props += [
    {"type": "l1_climb", "x": 7950, "y0": 550, "y1": 950, "art": "vine_a", "exit_dir": 1},
    {"type": "l1_branch", "x": 8600, "y": 560, "w": 1100, "art": "branch_long", "posts": [300]},
    {"type": "l1_spring", "x": 9050, "y": 560, "power": 1650},
    {"type": "l1_branch", "x": 9900, "y": 330, "w": 800, "art": "branch_long", "flip": True, "posts": [-260, 250]},
    {"type": "l1_climb", "x": 10330, "y0": 320, "y1": 700, "art": "vine_b", "exit_dir": -1},
    {"type": "l1_bush", "x": 8750, "y": 950, "art": "bush_b", "h": 235},
    {"type": "l1_guard", "x": 8900, "y": 950, "x0": 8350, "x1": 9500, "speed": 75, "range": 420, "facing": 1},
]
deco("old_tree", 8000, 560, False, 0.4, -3)
deco("old_tree", 9500, 600, True, 0.4, -3)
deco("stump_b", 7750, 140)
deco("rock_c", 9750, 130)
# ---- S4 the slide: the trunk door, the fork; coins on the dry roots (right fork)
deco("trunk_stub", 10640, 300, False, 0.0, -1)
deco("slide_fork", 11550, 420, False, 0.0, -2, y=GY(11550, 1190) + 20)
props.append({"type": "chest", "x": 11750, "y": 1123, "drops": 6})
# ---- S5 swim
props += [
    {"type": "l1_water", "x0": 11900, "x1": 15200, "y": W, "floor": 1890},
    # TASK_34 row 3 / Q83: the dip between the island and the right bank is a second basin of the same pond (the builder fills one basin
    # from its middle out: this one was dry earth seen from the stepping stones)
    {"type": "l1_water", "x0": 16100, "x1": 16760, "y": W, "floor": 1890},
    {"type": "l1_fish", "x0": 12900, "x1": 13700, "y": 1640, "speed": 95},
    {"type": "l1_fish", "x0": 14100, "x1": 14800, "y": 1560, "speed": 110},
    {"type": "l1_algae", "x": 13300, "y": 1890, "h": 260},
    {"type": "l1_algae", "x": 14450, "y": 1890, "h": 300},
]
for x in (12600, 13850, 15000):
    props.append({"type": "l1_deco", "art": "lily_bud", "x": x, "y": W + 14, "h": 60, "z": 8, "raw": True, "shadow": False})
# ---- S6 the island: the nest with the egg, rocks, bushes, two guards, the stepping stones to the right bank
props += [
    {"type": "l1_egg", "x": 15600, "y": 1250, "h": 300},
    {"type": "l1_bush", "x": 15320, "y": ISL, "art": "bush_a", "h": 200, "raw": True},
    {"type": "l1_bush", "x": 15930, "y": ISL, "art": "bush_a", "h": 200, "raw": True},
    {"type": "l1_guard", "x": 15400, "y": ISL, "x0": 15360, "x1": 15470, "speed": 60, "range": 300, "facing": 1, "raw": True},
    {"type": "l1_branch", "x": 16250, "y": 1340, "w": 230, "art": "step_stone_a"},
    {"type": "l1_branch", "x": 16500, "y": 1330, "w": 200, "art": "step_stone_a"},
]
deco("stone_a", 16050, 100, False, 0.0, 2, y=ISL)
deco("reeds", 16700, 160, False, 1.0, -1)
deco("smoke_col_a", 16900, 300, False, 1.0, -3, shadow=False)
# ---- S7 the chase: the wall of smoke (starts when the egg is taken), bushes to hide, a guard, a bridge over the ravine
props += [
    {"type": "l1_smoke", "x0": 15000, "x1": 21200, "y": 1100, "speed": 235},
    {"type": "l1_bush", "x": 17100, "y": BANK, "art": "bush_b", "h": 235},
    {"type": "l1_bush", "x": 18700, "y": 990, "art": "bush_a", "h": 235},
    {"type": "l1_bridge", "x0": 19000, "x1": 19900, "y": 990, "over_water": True},
    # TASK_34 row 3: the hollow under the log bridge is a brook, filled with water well above its bed (no dry V of earth)
    {"type": "l1_water", "x0": 19050, "x1": 19850, "y": 1050, "floor": 1280},
    {"type": "l1_bush", "x": 20300, "y": 990, "art": "bush_wide", "h": 190},
    {"type": "l1_guard", "x": 20500, "y": 990, "x0": 20250, "x1": 20850, "speed": 90, "range": 400, "facing": -1},
]
for x, art, h in [(17700, "stone_a", 150), (18050, "stump_b", 140), (20750, "rock_c", 130)]:
    deco(art, x, h, x % 2 == 0)
deco("cliff_a", 19200, 420, False, 0.0, -2, y=1300)
# ---- S8 the garden: items for the nest, three berries on their bush, the basket, the sign
# TASK_32: no four-piece building. The egg is carried (in the arms: slower, a shorter jump) through the garden under pressure: a bush to hide
# in, a guard patrolling before the spring mushroom, the spring up to the first branch, a gap to the second branch, and ONE grand placing in the nest.
GN = 900
props += [
    {"type": "l1_deco", "art": "berry_bush", "x": 21560, "y": GN, "h": 150, "z": -1, "sway": 0.5},
    {"type": "l1_berry", "kind": "blue", "x": 21460, "y": GN, "h": 60},
    {"type": "l1_berry", "kind": "pink", "x": 21570, "y": GN, "h": 60},
    {"type": "l1_berry", "kind": "green", "x": 21680, "y": GN, "h": 60},
    {"type": "l1_bush", "x": 21900, "y": GN, "art": "bush_b", "h": 235},
    {"type": "l1_lshroom", "x": 21780, "y": GN, "h": 150},
    {"type": "l1_lshroom", "x": 22500, "y": GN, "h": 150},
    {"type": "l1_chaser", "x": 21330, "y": GN, "lead": 520, "raw": True},
    {"type": "l1_guard", "x": 22300, "y": GN, "x0": 22050, "x1": 22600, "speed": 80, "range": 420, "facing": -1},
    {"type": "l1_spring", "x": 22780, "y": GN, "power": 1650},
    {"type": "l1_branch", "x": 23100, "y": 520, "w": 760, "art": "branch_long", "posts": [-290, 290]},
    {"type": "l1_branch", "x": 24000, "y": 500, "w": 760, "art": "branch_long"},
    {"type": "l1_deco", "art": "tree_hollow", "x": 24150, "y": 500, "h": 460, "z": -2, "sway": 0.2, "raw": True},
    {"type": "l1_nest", "x": 24150, "y": 500, "raw": True},
    {"type": "l1_deco", "art": "berry_basket", "x": 24000, "y": GN, "h": 120, "z": 1},
]
for x, art, h in [(21700, "stone_a", 110), (23400, "stump_c", 120), (24400, "rock_c", 120)]:
    deco(art, x, h, x % 2 == 0)

# a few coins / dew along the way (the game draws them as dew drops: art/ch01_items)
dew_paths = [
    [[[600, 880], [1000, 820], [1400, 740]], 70],
    [[[2200, 640], [2600, 700], [3000, 900]], 70],
    [[[4200, 880], [4700, 840], [5200, 840], [5700, 840]], 80],
    [[[8250, 480], [8700, 480], [9000, 480]], 80],
    [[[9700, 260], [10100, 260]], 80],
    [[[11100, 1050], [11300, 1070], [11500, 1090]], 70],
    [[[12900, 1560], [13400, 1600], [13900, 1560]], 90],
    [[[16900, 1160], [17300, 1160], [17800, 1090]], 80],
    [[[19300, 870], [19600, 870]], 80],
    [[[21600, 800], [22000, 800], [22400, 800]], 80],
]

# ---- TASK_33 row 4: the ends of the world are a visible cliff, never an invisible wall (rule 16)
deco("cliff_a", -790, 700, False, 0.0, -1)
deco("cliff_b", -570, 520, True, 0.0, -2)
deco("cliff_b", 25290, 700, True, 0.0, -1)
deco("cliff_a", 25070, 520, False, 0.0, -2)


data = {
    "id": "CH01_LV01_A", "chapter_id": 1, "level_id": 1, "era": "old", "l1": True, "cloak": True, "hero_id": "grandfather", "companion_id": "",
    "objective": "c1_l1a_goal", "goal_start": "a_goal_approach", "duration_target": 120, "difficulty": 1,
    "deeds": {"nest_built": "the egg is carried up to the nest in the tree (TASK_32)", "berries_stored": "two berries kept next to it"},
    "bottom": 2600,
    "zones": [[-100000, "l1_dawn"], [10500, "l1_trunk"], [11900, "l1_pond"], [17300, "l1_dawn"], [21200, "l1_garden"]],
    "ground": ground, "props": props, "vines": [], "dew_paths": dew_paths,
    "enemies": [["murkmoth", 9250, 430, 280]],
    "cages": [],
    "checkpoints": cps,
    "key_spots": [[1700, 640], [7250, 860], [22700, 820]],
    "exit": [24500, 900], "bounds": [-300, 24800],
    "camera_look": [[300, 3700, 140], [11900, 15000, 40], [16700, 21200, 190]],
    "sections": [[3850, "a_line_hide"], [4500, "a_line_cloak"], [7700, "a_line_climb"], [10900, "a_line_slide"], [11950, "a_line_swim"], [14900, "a_line_island"]],
    "stars": [20, 35, 50],
    "story_events": [],
    "paths": {"main": ["S1", "S2", "S3", "S4", "S5", "S6", "S7", "S8", "gate"], "upper": ["S3canopy"], "lower": ["S3ground"], "hidden": ["dry_roots"]},
}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels", "ch01_l1_a.json")
json.dump(data, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("wrote", out, len(props), "props")
