#!/usr/bin/env python3
"""TASK L4 «تونل ریشه‌ها»: writes data/levels/ch01_l4_a.json, ch01_l4_b.json, ch01_l4_b_nodeed.json from docs/CHAPTER_01_ROUTE_DESIGN.md §4/§12/§13.
Pattern of gen_l3.py (the J1 junction skeleton lives in gen_common.py). Run it after changing the numbers here."""
import json, os, math
from gen_common import *

# ------------------------------------------------------------------- A «سه نشان» (the grandfather, old)
def make_a():
    J = 5400
    L = Level()
    L.run([[-400, 880], [800, 880], [1300, 840], [2600, 840], [3000, 900], [3600, 900], [4000, 880], [4400, 900], [4900, 940], [J - 300, 960], [J, 960]])
    L.run(j1_right(J) + [[J + 3500, 940], [J + 4200, 940], [J + 4600, 880], [J + 6400, 880]], depth=200)
    j1_skeleton(L, J, door="a4")
    P = L.props.append
    # three marks, left to right (the glyph order = the walk's order): the third one is the last before the junction
    for i, x in enumerate((3000, 3800, J - 800)):
        P({"type": "glyph", "x": x, "y": L.gy(x), "group": "a4", "order": i + 1, "total": 3, "deed": "glyph_order", "show_order": True})
    # S3 pollen over the tunnel floor, soft mud, drips from the roof, a rain-free dry tunnel
    P({"type": "mud", "x0": J + 800, "x1": J + 1150, "y": 960, "kind": "pollen"})
    P({"type": "mud", "x0": J + 2350, "x1": J + 2750, "y": 980, "kind": "mud"})
    P({"type": "drip_hazard", "x": J + 1500, "y": 1040, "period": 2.6})
    P({"type": "drip_hazard", "x": J + 1800, "y": 1040, "period": 2.2})
    d = {
        "id": "CH01_LV04_A", "chapter_id": 1, "level_id": 4, "era": "old", "hero_id": "grandfather", "companion_id": "",
        "objective": "c1_l4a_goal", "duration_target": 90, "difficulty": 3, "j1": J,
        "deeds": {"glyph_order": "the three marks lit in order (left to right): the roots remember the order"},
        "zones": [[-100000, "envA_old"], [4000, "envB"], [J + 3300, "envE"]],
        "vines": [], "ponds": [], "leaves": [],
        "enemies": [["murkling", 900, 880, 220], ["stumpguard", 3400, 900, 200], ["stiltmurk", J + 700, 960, 300],
                    ["murkling", J + 1500, 1040, 200], ["stiltmurk", J + 2700, 980, 300], ["stiltmurk", J + 4000, 940, 300]],
        "cages": [[J + 760, 553], [J + 1600, 1040], [J + 1600, 1340, "hidden"]],
        "checkpoints": [[300, 880], [2700, 840], [4300, 896], [J - 120, 960], [J + 300, 960], [J + 2200, 1040], [J + 4300, 940]],
        "exit": [J + 5900, 880], "bounds": [-300, J + 6600],
        "camera_look": [[J - 600, J + 600, 100]],
        "sections": [[1500, "c1_l4a_s1"], [3000, "c1_l4a_s2"], [4100, "c1_l4a_s3"], [J - 400, "c1_l4a_s4"], [J + 1500, "c1_l4a_s5"], [J + 3300, "c1_l4a_s6"]],
        "stars": [20, 35, 50],
        "story_events": [{"at": 600, "who": "grandfather", "line": "ch01.lv04.a.1"}, {"at": J + 3600, "who": "grandfather", "line": "ch01.lv04.a.2"}],
        "paths": {"main": ["P0", "P1", "P2", "J1", "pollen", "P4", "room", "P5"], "lower": ["J1", "pit", "bed", "ramp"],
                  "upper": ["J1", "spring", "walk", "door", "cage"], "hidden": ["bed", "moss", "cage3", "bed"]},
    }
    key_x = [1100, 4500, J + 4500]
    d["key_spots"] = [[x, round(L.gy(x) - 6)] for x in key_x]
    L.dew_on(200, 4800)
    L.dew_on(J + 250, J + 6000)
    scatter(L, [(300, 3900)], A_OLD, 2, 700)
    scatter(L, [(4200, J - 400), (J + 300, J + 3100)], B_ENV, 2, 650)
    scatter(L, [(J + 3500, J + 6200)], A_OLD, 2, 650, True)
    life_open(L, [(300, 3900)], [1.0, 0.95, 0.82, 0.15], [1.0, 0.93, 0.7])
    life_cave(L, 4100, J + 3100, lambda x: L.gy(x))
    life_open(L, [(J + 3400, J + 6000)], [1.0, 0.92, 0.7, 0.18], [1.0, 0.9, 0.62])
    L.coins([400, 800, 1200, 1700, 2200, 3300, 3700, 4200, 4700, J + 400, J + 700, J + 1400, J + 2200, J + 2600, J + 3300, J + 3800, J + 4500, J + 5000])
    finish(L, d, "ch01_l4_a")


# ------------------------------------------------------------------- B «پاسخ ریشه‌ها» (Arsam + the fox, new)
def make_b(deed: bool):
    J = 5200
    X1 = J + 3500
    L = Level()
    L.run([[-400, 880], [700, 880], [1100, 920], [1500, 1000], [2800, 1000], [3200, 960], [J, 960]])
    L.run(j1_right(J) + [[X1, 980]], depth=200)
    # the moving roots over a pit: a fall lands on the pit's floor (no harm) and a ramp leads out on the far side
    L.run([[X1, 1230], [X1 + 350, 1230], [X1 + 900, 980]], depth=140, main=False)
    L.run([[X1 + 900, 980], [X1 + 1400, 980], [X1 + 1800, 900], [X1 + 2400, 900], [X1 + 2900, 880], [X1 + 4200, 880]], depth=200)
    j1_skeleton(L, J, door="b4")
    P = L.props.append
    # the glyph room: three marks, the order is 2 - 1 - 3 along the way (with the deed the order is carved above each)
    for x, order in ((3700, 2), (4150, 1), (4600, 3)):
        P({"type": "glyph", "x": x, "y": L.gy(x), "group": "b4", "order": order, "total": 3, "deed": "", "show_order": deed})
    for i, x in enumerate((X1 + 170, X1 + 450, X1 + 730)):
        P({"type": "pulse_root", "x": x, "y": 940, "w": 200, "period": 3.0, "phase": i * 1.0})
    P({"type": "pit_hurt", "x0": X1, "x1": X1 + 400, "y": 1230})                      # the pit floor under the roots / leaves: thorn roots (a heart)
    P({"type": "wetrock", "x0": J + 1250, "x1": J + 1650, "y": 1040})
    P({"type": "drip_hazard", "x": J + 1500, "y": 1040, "period": 2.6})
    P({"type": "mud", "x0": X1 + 1500, "x1": X1 + 1850, "y": 940, "kind": "mud"})
    d = {
        "id": "CH01_LV04_B", "chapter_id": 1, "level_id": 4, "era": "new", "hero_id": "arsam", "companion_id": "companion_fox",
        "objective": "c1_l4b_goal", "duration_target": 90, "difficulty": 3, "j1": J, "x1": X1, "deeds": {"glyph_order": deed},
        "zones": [[-100000, "envA_new"], [3400, "envB"], [X1 + 1200, "envD"]],
        "vines": [], "ponds": [], "leaves": [],
        "enemies": [["murkling", 1900, 1000, 200], ["stiltmurk", J + 700, 960, 300], ["barkshield", J + 2100, 1040, 250],
                    ["stiltmurk", X1 - 400, 980, 250], ["stumpguard", X1 + 1700, 900, 200]],
        "cages": [[J + 760, 553], [J + 1600, 1040], [J + 1600, 1340, "hidden"]],
        "checkpoints": [[300, 876], [3500, 960], [J - 120, 960], [J + 300, 960], [J + 2200, 976], [X1 - 100, 980], [X1 + 1000, 980]],
        "exit": [X1 + 3900, 880], "bounds": [-300, X1 + 4400],
        "camera_look": [[J - 600, J + 600, 100]],
        "sections": [[1500, "c1_l4b_s1"], [3500, "c1_l4b_s2"], [J - 400, "c1_l4b_s3"], [J + 1500, "c1_l4b_s4"], [X1 - 600, "c1_l4b_s5"], [X1 + 1500, "c1_l4b_s6"]],
        "stars": [20, 35, 50],
        "story_events": [{"at": 900, "who": "hero", "line": "ch01.lv04.b.1"}, {"at": 6200, "who": "fox", "line": "ch01.lv04.b.2"}],
        "paths": {"main": ["P0", "P1", "glyph_room", "J1", "P3", "roots", "P5", "gate"], "lower": ["J1", "pit", "bed", "ramp"],
                  "upper": ["J1", "spring", "walk", "door", "cage"], "hidden": ["bed", "moss", "cage3", "bed"]},
    }
    key_x = [700, J + 1400, X1 + 2000]
    d["key_spots"] = [[x, round(L.gy(x) - 6)] for x in key_x]
    L.dew_on(200, 3300)
    L.dew_on(3300, J - 100)
    L.dew_on(J + 250, X1 - 100, step=100)
    L.dew_on(X1 + 900, X1 + 4000)
    for x in (X1 + 170, X1 + 450, X1 + 730):
        L.dew.append([[[x - 60, 860], [x, 840], [x + 60, 860]], 60])
    scatter(L, [(300, 3300)], A_NEW, 2, 650)
    scatter(L, [(3500, J - 400), (J + 300, X1 - 300)], B_ENV, 2, 650)
    scatter(L, [(X1 + 900, X1 + 4100)], A_NEW, 2, 700, True)
    life_open(L, [(300, 3300)], [0.84, 0.9, 0.97, 0.17], [0.78, 0.88, 1.0])
    life_cave(L, 3500, X1 + 1000, lambda x: L.gy(x))
    life_open(L, [(X1 + 1200, X1 + 4100)], [0.9, 0.86, 0.95, 0.18], [0.95, 0.85, 1.0])
    L.coins([400, 800, 1300, 1800, 2400, 3000, 3800, 4300, J + 400, J + 700, J + 1400, J + 2200, J + 2600, X1 - 400, X1 + 1000, X1 + 1500, X1 + 2000, X1 + 2600, X1 + 3300])
    L.pick += [{"type": "pickup", "kind": "coin", "x": x, "y": 860} for x in (X1 + 170, X1 + 450, X1 + 730)]
    finish(L, d, "ch01_l4_b" if deed else "ch01_l4_b_nodeed")


# (step 114) L4-A and L4-B are V6 levels (tools/levels/build_ch01_l4_*.py), finished and locked: this old maker would overwrite them
import sys
sys.exit("gen_l4.py is retired: use tools/levels/build_ch01_l4_a.py / build_ch01_l4_b.py")
