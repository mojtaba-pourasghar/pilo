#!/usr/bin/env python3
"""TASK L7 «باغ پنهان»: data/levels/ch01_l7_a.json, ch01_l7_b.json, ch01_l7_b_nodeed.json from docs/CHAPTER_01_ROUTE_DESIGN.md §7/§12/§13.
A = «لالایی در باد» (three wooden bells rung in order = the lullaby, falling leaves 1-2-3, the wind, the small cave); B = «خاطره زیر برگ‌ها»
(notes carved on the trunks only with the deed, the dry pond, the memory guardian Murkling). Pattern of gen_l4.py (J1 skeleton in gen_common.py)."""
import json, os, math
from gen_common import *


def make_a():
    J = 5400
    X1 = J + 3500
    L = Level()
    L.run([[-400, 880], [800, 880], [1300, 840], [2600, 840], [3000, 900], [3600, 900], [4000, 880], [4400, 900], [4900, 940], [J - 300, 960], [J, 960]])
    L.run(j1_right(J) + [[X1, 980]], depth=200)
    L.run([[X1, 1230], [X1 + 350, 1230], [X1 + 900, 980]], depth=140, main=False)
    L.run([[X1 + 900, 980], [X1 + 1400, 980], [X1 + 1800, 900], [X1 + 2400, 900], [X1 + 2900, 880], [X1 + 4200, 880]], depth=200)
    j1_skeleton(L, J, door="a7")
    P = L.props.append
    for i, x in enumerate((2600, 3800, J - 800)):
        P({"type": "glyph", "x": x, "y": L.gy(x), "group": "a7", "order": i + 1, "total": 3, "deed": "lullaby_notes", "show_order": True, "kind": "bell"})
    for x in (X1 + 150, X1 + 450, X1 + 750):                                        # the leaves 1-2-3 over the dry gap
        P({"type": "crumble", "x": x, "y": 960, "w": 200})
    P({"type": "pit_hurt", "x0": X1, "x1": X1 + 400, "y": 1230})
    P({"type": "current", "x0": X1 + 1100, "x1": X1 + 1900, "y": 920, "push": -170, "petals": True})      # the wind in the garden (OB19)
    P({"type": "drip_hazard", "x": J + 1500, "y": 1040, "period": 2.6})
    d = {
        "id": "CH01_LV07_A", "chapter_id": 1, "level_id": 7, "era": "old", "hero_id": "grandfather", "companion_id": "",
        "objective": "c1_l7a_goal", "duration_target": 100, "difficulty": 3, "j1": J, "x1": X1,
        "deeds": {"lullaby_notes": "the three bells rung in order: the notes stay carved on the trunks"},
        "zones": [[-100000, "envA_old"], [4000, "envB"], [X1 + 1200, "envE"]],
        "vines": [], "ponds": [], "leaves": [],
        "enemies": [["murkling", 900, 880, 220], ["stumpguard", 3400, 900, 200], ["murkling", J + 1500, 1040, 200], ["spinroot", J + 2700, 980, 300]],
        "cages": [[J + 760, 553], [J + 1600, 1040], [J + 1600, 1340, "hidden"]],
        "checkpoints": [[300, 880], [2700, 840], [4300, 896], [J - 120, 960], [J + 300, 960], [J + 2200, 1040], [X1 - 100, 980], [X1 + 1000, 980]],
        "exit": [X1 + 3900, 880], "bounds": [-300, X1 + 4400],
        "camera_look": [[J - 600, J + 600, 100]],
        "sections": [[1500, "c1_l7a_s1"], [3000, "c1_l7a_s2"], [4100, "c1_l7a_s3"], [J - 400, "c1_l7a_s4"], [J + 1500, "c1_l7a_s5"], [X1 + 1300, "c1_l7a_s6"]],
        "stars": [20, 35, 50],
        "story_events": [{"at": 600, "who": "grandfather", "line": "ch01.lv07.a.1"}, {"at": X1 + 1600, "who": "grandfather", "line": "ch01.lv07.a.2"}],
        "paths": {"main": ["P0", "bell1", "bell2", "J1", "bell3", "leaves", "P5"], "lower": ["J1", "small_cave", "ramp"],
                  "upper": ["J1", "spring", "branch", "door", "cage"], "hidden": ["small_cave", "moss", "cage3"]},
    }
    key_x = [1100, 4500, J + 4500]
    d["key_spots"] = [[x, round(L.gy(x) - 6)] for x in key_x]
    L.dew_on(200, 4800)
    L.dew_on(J + 250, X1 - 100, step=100)
    L.dew_on(X1 + 900, X1 + 4000)
    for x in (X1 + 150, X1 + 450, X1 + 750):
        L.dew.append([[[x - 60, 880], [x, 860], [x + 60, 880]], 60])
    scatter(L, [(300, 3900)], A_OLD, 2, 700)
    scatter(L, [(4200, J - 400), (J + 300, J + 3100)], B_ENV, 2, 650)
    scatter(L, [(X1 + 900, X1 + 4100)], A_OLD, 2, 650, True)
    life_open(L, [(300, 3900)], [1.0, 0.95, 0.82, 0.15], [1.0, 0.93, 0.7])
    life_cave(L, 4100, J + 3100, lambda x: L.gy(x))
    life_open(L, [(X1 + 1200, X1 + 4000)], [1.0, 0.92, 0.7, 0.18], [1.0, 0.9, 0.62])
    L.coins([400, 800, 1200, 1700, 2200, 3300, 3700, 4200, 4700, J + 400, J + 700, J + 1400, J + 2200, J + 2600, X1 - 400, X1 + 1000, X1 + 1500, X1 + 2000, X1 + 2600, X1 + 3300])
    L.pick += [{"type": "pickup", "kind": "coin", "x": x, "y": 860} for x in (X1 + 150, X1 + 450, X1 + 750)]
    finish(L, d, "ch01_l7_a")


def make_b(deed: bool):
    J = 5200
    X1 = J + 3500
    L = Level()
    L.run([[-400, 880], [700, 880], [1100, 840], [1600, 800], [2800, 800], [3200, 880], [J - 300, 960], [J, 960]])
    L.run(j1_right(J) + [[X1, 980]], depth=200)
    L.run([[X1, 1230], [X1 + 350, 1230], [X1 + 900, 980]], depth=140, main=False)
    L.run([[X1 + 900, 980], [X1 + 1400, 980], [X1 + 1800, 900], [X1 + 2400, 900], [X1 + 2900, 880], [X1 + 4200, 880]], depth=200)
    j1_skeleton(L, J, door="b7")
    P = L.props.append
    for x, order in ((3700, 2), (4150, 1), (4600, 3)):                              # the notes on the trunks: with the deed the order is carved
        P({"type": "glyph", "x": x, "y": L.gy(x), "group": "b7", "order": order, "total": 3, "deed": "", "show_order": deed, "kind": "bell"})
    for x in (X1 + 150, X1 + 450, X1 + 750):
        P({"type": "crumble", "x": x, "y": 960, "w": 200})
    P({"type": "pit_hurt", "x0": X1, "x1": X1 + 400, "y": 1230})
    P({"type": "mud", "x0": J + 1250, "x1": J + 1650, "y": 1040, "kind": "mud"})
    P({"type": "current", "x0": X1 + 1100, "x1": X1 + 1900, "y": 920, "push": -150, "petals": True})
    d = {
        "id": "CH01_LV07_B", "chapter_id": 1, "level_id": 7, "era": "new", "hero_id": "arsam", "companion_id": "companion_fox",
        "objective": "c1_l7b_goal", "duration_target": 100, "difficulty": 3, "j1": J, "x1": X1, "deeds": {"lullaby_notes": deed},
        "zones": [[-100000, "envA_new"], [3400, "envB"], [X1 + 1200, "envD"]],
        "vines": [], "ponds": [], "leaves": [],
        "enemies": [["murkling", 1900, 800, 200], ["murkling", J + 1500, 1040, 220], ["murkling", X1 + 1700, 900, 200]],
        "cages": [[J + 760, 553], [J + 1600, 1040], [J + 1600, 1340, "hidden"]],
        "checkpoints": [[300, 876], [3300, 880], [J - 120, 960], [J + 300, 960], [J + 2200, 976], [X1 - 100, 980], [X1 + 1000, 980]],
        "exit": [X1 + 3900, 880], "bounds": [-300, X1 + 4400],
        "camera_look": [[J - 600, J + 600, 100]],
        "sections": [[1500, "c1_l7b_s1"], [3500, "c1_l7b_s2"], [J - 400, "c1_l7b_s3"], [J + 1500, "c1_l7b_s4"], [X1 - 600, "c1_l7b_s5"], [X1 + 1500, "c1_l7b_s6"]],
        "stars": [20, 35, 50],
        "story_events": [{"at": 900, "who": "fox", "line": "ch01.lv07.b.1"}, {"at": 6200, "who": "fox", "line": "ch01.lv07.b.2"}],
        "paths": {"main": ["P0", "trunks", "J1", "dry_pond", "leaves", "memory_tree"], "lower": ["J1", "dry_pond_bed", "ramp"],
                  "upper": ["J1", "spring", "branch", "door", "cage"], "hidden": ["bed", "moss", "cage3"]},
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
    L.pick += [{"type": "pickup", "kind": "coin", "x": x, "y": 880} for x in (X1 + 150, X1 + 450, X1 + 750)]
    finish(L, d, "ch01_l7_b" if deed else "ch01_l7_b_nodeed")


# make_a()  # TASK_50: L7-A is the V6 level of tools/levels/build_ch01_l7_a.py
# make_b(True)   # L7-B is V6 now: tools/levels/build_ch01_l7_b.py
# make_b(False)
print("ok")
