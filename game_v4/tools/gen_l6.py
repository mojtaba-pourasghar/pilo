#!/usr/bin/env python3
"""TASK L6 «دره قارچ‌ها»: data/levels/ch01_l6_a.json, ch01_l6_b.json, ch01_l6_b_nodeed.json from docs/CHAPTER_01_ROUTE_DESIGN.md §6/§12/§13.
A = «بذر جهنده» (thorn pit with safe stones, the seed, Spinroot downhill, soft soil: plant it); B = «پرش تا تاج» (spore marks, the mushroom caps
across the gap: grown with the deed, fewer and wider without). Pattern of gen_l4.py / gen_l5.py (J1 skeleton in gen_common.py)."""
import json, os, math
from gen_common import *


def make_a():
    J = 5000
    L = Level()
    L.run([[-400, 880], [800, 880], [1300, 860], [1700, 860]])
    for a, b in ((1850, 2050), (2250, 2450), (2650, 2850)):            # the safe stones between the thorns
        L.run([[a, 860], [b, 860]], depth=150)
    L.run([[3000, 860], [3800, 860], [4300, 860], [4700, 950], [J - 300, 960], [J, 960]])
    L.run([[1700, 1080], [2400, 1080], [3000, 860]], depth=140, main=False)                  # under the thorns: the way back up
    L.run(j1_right(J) + [[J + 3500, 950], [J + 4200, 950], [J + 4600, 880], [J + 6400, 880]], depth=200)
    j1_skeleton(L, J, door="a6")
    P = L.props.append
    P({"type": "pit_hurt", "x0": 1700, "x1": 2400, "y": 1080})
    for i, x in enumerate((3300, 3900, J - 800)):
        P({"type": "glyph", "x": x, "y": L.gy(x), "group": "a6", "order": i + 1, "total": 3, "deed": "", "show_order": True, "kind": "spore"})
    P({"type": "work", "x": 3600, "y": 860, "deed": "seed_planted", "kind": "pod", "part": 1, "parts": 2, "hold": 1.0})            # the seed in its nest
    P({"type": "work", "x": J + 4300, "y": round(L.gy(J + 4300)), "deed": "seed_planted", "kind": "plant", "part": 2, "parts": 2, "hold": 1.5})   # the soft soil
    P({"type": "mud", "x0": J + 1250, "x1": J + 1650, "y": 1040, "kind": "mud"})
    P({"type": "mud", "x0": J + 4000, "x1": J + 4600, "y": 950, "kind": "mud"})
    d = {
        "id": "CH01_LV06_A", "chapter_id": 1, "level_id": 6, "era": "old", "hero_id": "grandfather", "companion_id": "",
        "objective": "c1_l6a_goal", "duration_target": 95, "difficulty": 3, "j1": J,
        "deeds": {"seed_planted": "take the seed from its nest and plant it in the soft soil (hold each)"},
        "zones": [[-100000, "envA_old"], [3000, "envB"], [J + 3300, "envE"]],
        "vines": [], "ponds": [], "leaves": [],
        "enemies": [["murkling", 900, 880, 220], ["spinroot", 4250, 860, 300], ["barkshield", J + 1700, 1040, 250],
                    ["murkling", J + 2500, 980, 200], ["spinroot", J + 4200, 950, 300]],
        "cages": [[J + 760, 553], [J + 1600, 1040], [J + 1600, 1340, "hidden"]],
        "checkpoints": [[300, 880], [1500, 860], [3100, 860], [J - 120, 960], [J + 300, 960], [J + 2200, 1040], [J + 4300, 950]],
        "exit": [J + 5900, 880], "bounds": [-300, J + 6600],
        "camera_look": [[J - 600, J + 600, 100]],
        "sections": [[1000, "c1_l6a_s1"], [3100, "c1_l6a_s2"], [3900, "c1_l6a_s3"], [J - 400, "c1_l6a_s4"], [J + 1500, "c1_l6a_s5"], [J + 3300, "c1_l6a_s6"]],
        "stars": [20, 35, 50],
        "story_events": [{"at": 600, "who": "grandfather", "line": "ch01.lv06.a.1"}, {"at": J + 3600, "who": "grandfather", "line": "ch01.lv06.a.2"}],
        "paths": {"main": ["P0", "P1_thorns", "P2_stones", "P3_seed", "J1", "P4_soil", "P6"], "lower": ["J1", "pit", "bed", "ramp"],
                  "upper": ["J1", "spring", "branch", "door", "cage"], "hidden": ["bed", "moss", "cage3", "bed"]},
    }
    key_x = [1100, 3500, J + 4270]
    d["key_spots"] = [[x, round(L.gy(x) - 6)] for x in key_x]
    L.dew_on(200, 1650)
    for a, b in ((1700, 1850), (2050, 2250), (2450, 2650), (2850, 3000)):
        L.dew_arc(a, b, 110)
    L.dew_on(3000, J - 100)
    L.dew_on(J + 250, J + 6000)
    scatter(L, [(300, 1600), (3000, 3500)], A_OLD, 2, 700)
    scatter(L, [(3600, J - 400), (J + 300, J + 3100)], B_ENV, 2, 650)
    scatter(L, [(J + 3500, J + 6200)], A_OLD, 2, 650, True)
    life_open(L, [(300, 2900)], [1.0, 0.95, 0.82, 0.15], [1.0, 0.93, 0.7])
    life_cave(L, 3100, J + 3100, lambda x: L.gy(x))
    life_open(L, [(J + 3400, J + 6000)], [1.0, 0.92, 0.7, 0.18], [1.0, 0.9, 0.62])
    L.coins([400, 800, 1200, 3200, 3500, 4000, 4400, J + 400, J + 700, J + 1400, J + 2200, J + 2600, J + 3300, J + 3800, J + 4500, J + 5000])
    L.pick += [{"type": "pickup", "kind": "coin", "x": x, "y": 770} for x in (1950, 2350, 2750)]
    pass  # TASK_49: ch01_l6_a.json is the V6 file of tools/levels/build_ch01_l6_a.py now; this pre-V6 writer must not overwrite it


def make_b(deed: bool):
    J = 5200
    X1 = J + 3500
    L = Level()
    L.run([[-400, 880], [700, 880], [1100, 920], [1500, 1000], [2800, 1000], [3200, 960], [J, 960]])
    L.run(j1_right(J) + [[X1, 980]], depth=200)
    L.run([[X1, 1230], [X1 + 350, 1230], [X1 + 900, 980]], depth=140, main=False)
    L.run([[X1 + 900, 980], [X1 + 1400, 980], [X1 + 1800, 900], [X1 + 2400, 900], [X1 + 2900, 880], [X1 + 4200, 880]], depth=200)
    j1_skeleton(L, J, door="b6")
    P = L.props.append
    for x, order in ((3700, 3), (4150, 1), (4600, 2)):
        P({"type": "glyph", "x": x, "y": L.gy(x), "group": "b6", "order": order, "total": 3, "deed": "", "show_order": deed, "kind": "spore"})
    caps = (X1 + 150, X1 + 450, X1 + 750) if deed else (X1 + 250, X1 + 650)      # the grown mushrooms make a full row; without the deed two wide-spaced caps
    for x in caps:
        P({"type": "mush", "x": x, "y": 935, "w": 220 if deed else 200})
    P({"type": "pit_hurt", "x0": X1, "x1": X1 + 400, "y": 1230})
    P({"type": "mud", "x0": J + 1250, "x1": J + 1650, "y": 1040, "kind": "mud"})
    d = {
        "id": "CH01_LV06_B", "chapter_id": 1, "level_id": 6, "era": "new", "hero_id": "arsam", "companion_id": "companion_fox",
        "objective": "c1_l6b_goal", "duration_target": 95, "difficulty": 3, "j1": J, "x1": X1, "deeds": {"seed_planted": deed},
        "zones": [[-100000, "envA_new"], [3400, "envB"], [X1 + 1200, "envC"]],
        "vines": [], "ponds": [], "leaves": [],
        "enemies": [["murkling", 1900, 1000, 200], ["spinroot", J + 900, 960, 300], ["spinroot", X1 - 500, 980, 250],
                    ["stumpguard", X1 + 1700, 900, 200]],
        "cages": [[J + 760, 553], [J + 1600, 1040], [J + 1600, 1340, "hidden"]],
        "checkpoints": [[300, 876], [3500, 960], [J - 120, 960], [J + 300, 960], [J + 2200, 976], [X1 - 100, 980], [X1 + 1000, 980]],
        "exit": [X1 + 3900, 880], "bounds": [-300, X1 + 4400],
        "camera_look": [[J - 600, J + 600, 100]],
        "sections": [[1500, "c1_l6b_s1"], [3500, "c1_l6b_s2"], [J - 400, "c1_l6b_s3"], [J + 1500, "c1_l6b_s4"], [X1 - 600, "c1_l6b_s5"], [X1 + 1500, "c1_l6b_s6"]],
        "stars": [20, 35, 50],
        "story_events": [{"at": 900, "who": "fox", "line": "ch01.lv06.b.1"}, {"at": 6200, "who": "fox", "line": "ch01.lv06.b.2"}],
        "paths": {"main": ["P0", "P1_spring", "spores", "J1", "P3", "caps", "P5", "gate"], "lower": ["J1", "pit", "bed", "ramp"],
                  "upper": ["J1", "spring", "walk", "door", "cage"], "hidden": ["bed", "moss", "cage3", "bed"]},
    }
    key_x = [700, J + 1400, X1 + 2000]
    d["key_spots"] = [[x, round(L.gy(x) - 6)] for x in key_x]
    L.dew_on(200, 3300)
    L.dew_on(3300, J - 100)
    L.dew_on(J + 250, X1 - 100, step=100)
    L.dew_on(X1 + 900, X1 + 4000)
    for x in caps:
        L.dew.append([[[x - 70, 860], [x, 830], [x + 70, 860]], 70])
    scatter(L, [(300, 3300)], A_NEW, 2, 650)
    scatter(L, [(3500, J - 400), (J + 300, X1 - 300)], B_ENV, 2, 650)
    scatter(L, [(X1 + 900, X1 + 4100)], A_NEW, 2, 700, True)
    life_open(L, [(300, 3300)], [0.84, 0.9, 0.97, 0.17], [0.78, 0.88, 1.0])
    life_cave(L, 3500, X1 + 1000, lambda x: L.gy(x))
    life_open(L, [(X1 + 1200, X1 + 4100)], [0.9, 0.86, 0.95, 0.18], [0.95, 0.85, 1.0])
    L.coins([400, 800, 1300, 1800, 2400, 3000, 3800, 4300, J + 400, J + 700, J + 1400, J + 2200, J + 2600, X1 - 400, X1 + 1000, X1 + 1500, X1 + 2000, X1 + 2600, X1 + 3300])
    L.pick += [{"type": "pickup", "kind": "coin", "x": x, "y": 840} for x in caps]
    finish(L, d, "ch01_l6_b" if deed else "ch01_l6_b_nodeed")


make_a()
# make_b(True)    # TASK_49: L6-B is V6 now (tools/levels/build_ch01_l6_b.py)
# make_b(False)
print("ok")
