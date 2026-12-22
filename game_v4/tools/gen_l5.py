#!/usr/bin/env python3
"""TASK L5 «درخت هزارساله»: writes data/levels/ch01_l5_a.json, ch01_l5_b.json, ch01_l5_b_nodeed.json from docs/CHAPTER_01_ROUTE_DESIGN.md §5/§12/§13.
Pattern of gen_l3.py / gen_l4.py (the J1 junction skeleton lives in gen_common.py)."""
import json, os, math
from gen_common import *


# ------------------------------------------------------------------- A «نهال تشنه» (the grandfather, old)
def make_a():
    J = 5600
    L = Level()
    L.run([[-400, 880], [800, 880], [1200, 860], [2400, 860], [2800, 900], [3600, 900], [4300, 940], [J - 300, 960], [J, 960]])
    L.run(j1_right(J) + [[J + 3500, 950], [J + 4200, 950], [J + 4600, 880], [J + 6400, 880]], depth=200)
    j1_skeleton(L, J)
    P = L.props.append
    P({"type": "sapling", "x": 1800, "y": 860, "deed": "sapling_grown", "parts": 3})
    # the three sluices (deed sapling_grown): before the junction, after the ways meet again, and at the end
    for part, x in ((1, 3300), (2, J + 3350), (3, J + 4800)):
        P({"type": "work", "x": x, "y": round(L.gy(x)), "deed": "sapling_grown", "kind": "sluice", "part": part, "parts": 3, "hold": 1.5})
    # the hidden hollow trunk (the lower way): three light points in order, then the door of roots opens on the cage behind it
    for i, x in enumerate((J + 300, J + 600, J + 900)):
        P({"type": "glyph", "x": x, "y": 1300, "group": "a5", "order": i + 1, "total": 3, "deed": "", "show_order": True})
    P({"type": "secret_door", "x": J + 1050, "y": 1300, "h": 320, "group": "a5"})
    P({"type": "mud", "x0": 3900, "x1": 4300, "y": 940, "kind": "mud"})
    P({"type": "mud", "x0": J + 1250, "x1": J + 1650, "y": 1040, "kind": "mud"})
    P({"type": "deco", "art": "art_pass/named/hollow_trunk", "x": J + 650, "y": 1380, "h": 900, "z": -3, "shadow": False})      # the hollow trunk behind the lower way
    d = {
        "id": "CH01_LV05_A", "chapter_id": 1, "level_id": 5, "era": "old", "hero_id": "grandfather", "companion_id": "",
        "objective": "c1_l5a_goal", "duration_target": 90, "difficulty": 3, "j1": J,
        "deeds": {"sapling_grown": "three sluice gates: the water runs to the sapling and it grows"},
        "zones": [[-100000, "envA_old"], [3800, "envC"], [J + 3300, "envE"]],
        "vines": [], "ponds": [], "leaves": [],
        "enemies": [["murkling", 900, 880, 220], ["murkmoth", 2600, 700, 300], ["barkshield", J + 1700, 1040, 250],
                    ["murkling", J + 2500, 980, 200], ["spinroot", J + 4200, 950, 330]],
        "cages": [[J + 760, 553], [J + 1600, 1040], [J + 1600, 1340, "hidden"]],
        "checkpoints": [[300, 880], [2700, 860], [3700, 900], [J - 120, 960], [J + 300, 960], [J + 2200, 1040], [J + 4300, 950]],
        "exit": [J + 5900, 880], "bounds": [-300, J + 6600],
        "camera_look": [[J - 600, J + 600, 100]],
        "sections": [[1500, "c1_l5a_s1"], [3000, "c1_l5a_s2"], [3900, "c1_l5a_s3"], [J - 400, "c1_l5a_s4"], [J + 1500, "c1_l5a_s5"], [J + 3300, "c1_l5a_s6"]],
        "stars": [20, 35, 50],
        "story_events": [{"at": 600, "who": "grandfather", "line": "ch01.lv05.a.1"}, {"at": J + 3600, "who": "grandfather", "line": "ch01.lv05.a.2"}],
        "paths": {"main": ["P0", "P1", "sluice1", "J1", "sluice2", "sluice3", "P7"], "lower": ["J1", "hollow_trunk", "lights", "door", "cage", "ramp"],
                  "upper": ["J1", "spring", "branch", "nest_cage"], "hidden": ["hollow_trunk", "moss", "cage3"]},
    }
    key_x = [1100, 4200, J + 4500]
    d["key_spots"] = [[x, round(L.gy(x) - 6)] for x in key_x]
    L.dew_on(200, 4800)
    L.dew_on(J + 250, J + 6000)
    scatter(L, [(300, 3700)], A_OLD, 2, 700)
    scatter(L, [(3900, J - 300), (J + 300, J + 3100)], C_ENV, 2, 900)
    scatter(L, [(J + 3500, J + 6200)], A_OLD, 2, 650, True)
    life_open(L, [(300, 3700)], [1.0, 0.95, 0.82, 0.15], [1.0, 0.93, 0.7])
    life_open(L, [(3800, J + 3100)], [0.84, 0.92, 0.97, 0.22], [0.78, 0.88, 1.0])
    life_open(L, [(J + 3400, J + 6000)], [1.0, 0.92, 0.7, 0.18], [1.0, 0.9, 0.62])
    L.coins([400, 800, 1200, 1500, 2200, 3100, 3500, 4100, 4600, J + 400, J + 700, J + 1400, J + 2200, J + 2600, J + 3200, J + 3800, J + 4500, J + 5000])
    finish(L, d, "ch01_l5_a")


# ------------------------------------------------------------------- B «شاخه‌ای به‌جای پل» (Arsam + the fox, new)
def make_b(deed: bool):
    J = 5000
    X1 = J + 3500
    L = Level()
    L.run([[-400, 880], [700, 880], [1100, 840], [1600, 800], [2800, 800], [3200, 880], [J - 300, 960], [J, 960]])
    L.run(j1_right(J) + [[X1, 980]], depth=200)
    # the cliff gap: a pit (the fall lands on its floor, a ramp leads out); the grown branch spans it only with the deed
    L.run([[X1, 1230], [X1 + 350, 1230], [X1 + 900, 980]], depth=140, main=False)
    L.run([[X1 + 900, 980], [X1 + 1400, 980], [X1 + 1800, 900], [X1 + 2400, 900], [X1 + 2900, 880], [X1 + 4200, 880]], depth=200)
    j1_skeleton(L, J)
    P = L.props.append
    if deed:
        P({"type": "walkway", "x0": X1 - 40, "x1": X1 + 940, "y": 975, "y1": 975, "art": "sap_branch"})        # the branch: grown, joined to the rock
    else:
        for x in (X1 + 150, X1 + 450, X1 + 750):                                           # only the falling leaves (OB16)
            P({"type": "crumble", "x": x, "y": 960, "w": 200})
    P({"type": "current", "x0": X1 + 1100, "x1": X1 + 1900, "y": 920, "push": -170, "petals": True})
    P({"type": "deco", "art": "art_pass/named/hollow_trunk", "x": J + 650, "y": 1380, "h": 900, "z": -3, "shadow": False})      # the hollow trunk behind the lower way      # the petal wind of the crown
    for x in (X1 + 1500, X1 + 2100):
        P({"type": "crumble", "x": x, "y": 760, "w": 180})                                  # optional leaves for dew above the way
    P({"type": "pit_hurt", "x0": X1, "x1": X1 + 400, "y": 1230})                      # the pit floor under the roots / leaves: thorn roots (a heart)
    P({"type": "mud", "x0": J + 1250, "x1": J + 1650, "y": 1040, "kind": "mud"})
    P({"type": "drip_hazard", "x": J + 1900, "y": 1040, "period": 2.4})
    d = {
        "id": "CH01_LV05_B", "chapter_id": 1, "level_id": 5, "era": "new", "hero_id": "arsam", "companion_id": "companion_fox",
        "objective": "c1_l5b_goal", "duration_target": 90, "difficulty": 3, "j1": J, "x1": X1, "deeds": {"sapling_grown": deed},
        "zones": [[-100000, "envA_new"], [3400, "envB"], [X1 + 1000, "envC"]],
        "vines": [], "ponds": [], "leaves": [],
        "enemies": [["murkling", 1900, 800, 200], ["murkmoth", J + 1800, 800, 300], ["spinroot", J + 2400, 1040, 300],
                    ["stumpguard", X1 + 1700, 900, 200]],
        "cages": [[J + 760, 553], [J + 1600, 1040], [J + 1600, 1340, "hidden"]],
        "checkpoints": [[300, 876], [3300, 880], [J - 120, 960], [J + 300, 960], [J + 2200, 976], [X1 - 100, 980], [X1 + 1000, 980]],
        "exit": [X1 + 3900, 880], "bounds": [-300, X1 + 4400],
        "camera_look": [[J - 600, J + 600, 100]],
        "sections": [[1500, "c1_l5b_s1"], [3400, "c1_l5b_s2"], [J - 400, "c1_l5b_s3"], [J + 1500, "c1_l5b_s4"], [X1 - 600, "c1_l5b_s5"], [X1 + 1500, "c1_l5b_s6"]],
        "stars": [20, 35, 50],
        "story_events": [{"at": 900, "who": "fox", "line": "ch01.lv05.b.1"}, {"at": X1 - 300, "who": "fox", "line": "ch01.lv05.b.2"}],
        "paths": {"main": ["P0", "P1", "J1", "P3", "branch_bridge", "P5", "gate"], "lower": ["J1", "hollow_trunk", "bed", "ramp"],
                  "upper": ["J1", "spring", "leaf_walk", "cage"], "hidden": ["bed", "moss", "cage3"]},
    }
    key_x = [700, J + 1400, X1 + 2000]
    d["key_spots"] = [[x, round(L.gy(x) - 6)] for x in key_x]
    L.dew_on(200, J - 100)
    L.dew_on(J + 250, X1 - 100, step=100)
    L.dew_on(X1 + 900, X1 + 4000)
    scatter(L, [(300, 3300)], A_NEW, 2, 650)
    scatter(L, [(3500, J - 400), (J + 300, X1 - 300)], B_ENV, 2, 650)
    scatter(L, [(X1 + 900, X1 + 4100)], A_NEW, 2, 700, True)
    life_open(L, [(300, 3300)], [0.84, 0.9, 0.97, 0.17], [0.78, 0.88, 1.0])
    life_cave(L, 3500, X1 + 1000, lambda x: L.gy(x))
    life_open(L, [(X1 + 1200, X1 + 4100)], [0.9, 0.86, 0.95, 0.18], [0.95, 0.85, 1.0])
    L.coins([400, 800, 1300, 1800, 2400, 3000, 3600, 4200, J + 400, J + 700, J + 1400, J + 2200, J + 2600, X1 - 400, X1 + 1000, X1 + 1500, X1 + 2000, X1 + 2600, X1 + 3300])
    L.pick += [{"type": "pickup", "kind": "coin", "x": x, "y": 700} for x in (X1 + 1500, X1 + 2100)]
    L.pick += [{"type": "pickup", "kind": "heart", "x": X1 + 1500, "y": 640}]
    finish(L, d, "ch01_l5_b" if deed else "ch01_l5_b_nodeed")


# (steps 114/115) both parts of L5 are V6 levels now: tools/levels/build_ch01_l5_a.py and build_ch01_l5_b.py write their json.
# The old makers below are kept for reference only and are not called (they would overwrite the V6 files).
