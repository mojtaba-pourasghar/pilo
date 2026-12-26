#!/usr/bin/env python3
"""TASK L8 «لانهٔ Antlerion»: data/levels/ch01_l8_a.json, ch01_l8_b.json, ch01_l8_b_nodeed.json from docs/CHAPTER_01_ROUTE_DESIGN.md §8/§12/§13.
A = «نگهبان مهربان» (the old part: carry the song stone to Antlerion's altar, a practice wave) and B = «آزادسازی Antlerion» (the three-phase keeper
fight in the arena after the J1 junction: three activations of the song stone free him). Pattern of gen_l5.py (J1 skeleton in gen_common.py)."""
import json, os, math
from gen_common import *


def make_a():
    J = 5000
    L = Level()
    L.run([[-400, 880], [800, 880], [1300, 900], [3000, 900], [3600, 940], [J - 300, 960], [J, 960]])
    L.run(j1_right(J) + [[J + 3500, 960], [J + 4200, 960], [J + 4500, 900], [J + 6300, 900]], depth=200)
    j1_skeleton(L, J)
    P = L.props.append
    P({"type": "npc", "x": 1500, "y": 890, "art": "verdlin", "h": 190, "line": "ch01.lv08.a.2"})
    P({"type": "work", "x": 2300, "y": 900, "deed": "song_stone", "kind": "stone", "part": 1, "parts": 2, "hold": 1.2})              # take the song stone
    P({"type": "work", "x": J + 5100, "y": round(L.gy(J + 5100)), "deed": "song_stone", "kind": "stone", "part": 2, "parts": 2, "hold": 1.5})   # the altar
    for x in (3300, 3750):                                           # S2 the columns: hurdles
        P({"type": "pillar", "x": x, "y": round(L.gy(x)), "h": 150, "art": "stone_c"})
    P({"type": "pillar", "x": J + 3700, "y": round(L.gy(J + 3700)), "h": 190, "art": "stone_a"})        # S4: the column the practice wave stops at
    P({"type": "antlerion", "x": J + 4300, "y": round(L.gy(J + 4300)), "mode": "ally", "dir": -1.0, "floor": round(L.gy(J + 4300)), "every": 5.5,
       "arena": [J + 3200, J + 5800], "columns": [J + 3700], "h": 340})
    P({"type": "mud", "x0": J + 1250, "x1": J + 1650, "y": 1040, "kind": "mud"})
    d = {
        "id": "CH01_LV08_A", "chapter_id": 1, "level_id": 8, "era": "old", "hero_id": "grandfather", "companion_id": "",
        "objective": "c1_l8a_goal", "duration_target": 100, "difficulty": 3, "j1": J,
        "deeds": {"song_stone": "carry the song stone (two stops) to Antlerion's altar: the lullaby is recorded"},
        "zones": [[-100000, "envA_old"], [3000, "envB"], [J + 3300, "envE"]],
        "vines": [], "ponds": [], "leaves": [],
        "enemies": [["murkling", 900, 880, 220], ["murkmoth", 2900, 700, 300], ["barkshield", J + 1700, 1040, 250], ["murkling", J + 2500, 980, 200]],
        "cages": [[J + 760, 553], [J + 1600, 1040], [J + 1600, 1340, "hidden"]],
        "checkpoints": [[300, 880], [2700, 900], [J - 120, 960], [J + 300, 960], [J + 2200, 1040], [J + 3300, 980], [J + 4900, 900]],
        "exit": [J + 5900, 900], "bounds": [-300, J + 6600],
        "camera_look": [[J - 600, J + 600, 100]],
        "sections": [[1200, "c1_l8a_s1"], [3000, "c1_l8a_s2"], [J - 400, "c1_l8a_s3"], [J + 1500, "c1_l8a_s4"], [J + 3300, "c1_l8a_s5"], [J + 4900, "c1_l8a_s6"]],
        "stars": [20, 35, 50],
        "story_events": [{"at": 600, "who": "grandfather", "line": "ch01.lv08.a.1"}, {"at": J + 5300, "who": "grandfather", "line": "ch01.lv08.a.3", "cue": "ch01.lv08.a.c1"}],
        "paths": {"main": ["P0", "P1_columns", "P3_stone", "J1", "P4_wave", "P5_altar"], "lower": ["J1", "pit", "bed", "ramp"],
                  "upper": ["J1", "spring", "walk", "cage"], "hidden": ["bed", "moss", "cage3"]},
    }
    key_x = [1100, 3900, J + 4000]
    d["key_spots"] = [[x, round(L.gy(x) - 6)] for x in key_x]
    L.dew_on(200, 4800)
    L.dew_on(J + 250, J + 6000)
    scatter(L, [(300, 3700)], A_OLD, 2, 700)
    scatter(L, [(4100, J - 300), (J + 300, J + 3100)], B_ENV, 2, 650)
    scatter(L, [(J + 3500, J + 6200)], A_OLD, 2, 650, True)
    life_open(L, [(300, 3000)], [1.0, 0.95, 0.82, 0.15], [1.0, 0.93, 0.7])
    life_cave(L, 3100, J + 3100, lambda x: L.gy(x))
    life_open(L, [(J + 3400, J + 6000)], [1.0, 0.92, 0.7, 0.18], [1.0, 0.9, 0.62])
    L.coins([400, 800, 1200, 1700, 2200, 2800, 3500, 4000, 4500, J + 400, J + 700, J + 1400, J + 2200, J + 2600, J + 3300, J + 4500, J + 5000, J + 5500])
    return                          # TASK_51: L8-A is now built by tools/levels/build_ch01_l8_a.py (V6)


def make_b(deed: bool):
    J = 5200
    X0 = J + 3400                      # the arena begins here (flat floor, 3100 px)
    F = 980
    L = Level()
    L.run([[-400, 880], [700, 880], [1100, 840], [1600, 800], [2800, 800], [3200, 880], [J - 300, 960], [J, 960]])
    L.run(j1_right(J) + [[X0, F], [X0 + 800, F], [X0 + 1600, F], [X0 + 2400, F], [X0 + 3100, F]], depth=200)
    j1_skeleton(L, J)
    P = L.props.append
    P({"type": "mud", "x0": J + 1250, "x1": J + 1650, "y": 1040, "kind": "mud"})
    P({"type": "drip_hazard", "x": J + 1900, "y": 1040, "period": 2.4})
    # the arena: two side platforms of runes (170 px up: out of reach of every attack), two shelter columns, the song stone, the keeper
    for x in (X0 + 500, X0 + 2600):
        P({"type": "rune_platform", "x": x, "y": F - 170, "w": 420})
    P({"type": "pillar", "x": X0 + 1150, "y": F, "h": 190, "art": "stone_a"})
    P({"type": "pillar", "x": X0 + 1950, "y": F, "h": 190, "art": "stone_d"})
    P({"type": "song_stone", "x": X0 + 800, "y": F})
    P({"type": "antlerion", "x": X0 + 1550, "y": F, "mode": "boss", "floor": F, "tele": 1.3 if deed else 0.9,
       "arena": [X0, X0 + 3100], "columns": [X0 + 1150, X0 + 1950], "h": 360})
    P({"type": "npc", "x": X0 + 2850, "y": F, "art": "verdlin", "h": 190, "line": "ch01.lv08.b.3"})
    d = {
        "id": "CH01_LV08_B", "chapter_id": 1, "level_id": 8, "era": "new", "hero_id": "arsam", "companion_id": "companion_fox",
        "objective": "c1_l8b_goal", "duration_target": 110, "difficulty": 4, "j1": J, "x1": X0, "deeds": {"song_stone": deed},
        "zones": [[-100000, "envA_new"], [3400, "envB"], [X0 - 300, "envC"]],
        "vines": [], "ponds": [], "leaves": [],
        "enemies": [["murkling", 1900, 800, 200], ["murkmoth", J + 1800, 800, 300], ["spinroot", J + 2400, 1040, 300], ["murkmoth", X0 - 700, 760, 260]],
        "cages": [[J + 760, 553], [J + 1600, 1040], [J + 1600, 1340, "hidden"]],
        "boss": {"x": X0 + 1550, "arena": [X0, X0 + 3100]},
        "checkpoints": [[300, 876], [3300, 880], [J - 120, 960], [J + 300, 960], [J + 2200, 976], [X0 - 100, F], [X0 + 300, F]],
        "exit": [X0 + 3000, F], "bounds": [-300, X0 + 3250],
        "camera_look": [[J - 600, J + 600, 100]],
        "sections": [[1500, "c1_l8b_s1"], [3400, "c1_l8b_s2"], [J - 400, "c1_l8b_s3"], [J + 1500, "c1_l8b_s4"], [X0 - 900, "c1_l8b_s5"], [X0 + 100, "c1_l8b_s6"]],
        "stars": [20, 35, 50],
        "story_events": [{"at": 900, "who": "hero", "line": "ch01.lv08.b.1"}, {"at": X0 - 200, "who": "fox", "line": "ch01.lv08.b.2"}],
        "paths": {"main": ["P0", "P1", "J1", "P3", "arena"], "lower": ["J1", "pit", "bed", "ramp"],
                  "upper": ["J1", "spring", "walk", "cage"], "hidden": ["bed", "moss", "cage3"]},
    }
    key_x = [700, J + 1400, X0 + 2200]
    d["key_spots"] = [[x, round(L.gy(x) - 6)] for x in key_x]
    L.dew_on(200, J - 100)
    L.dew_on(J + 250, X0 - 100, step=100)
    L.dew_on(X0 + 100, X0 + 3000, step=120)
    scatter(L, [(300, 3300)], A_NEW, 2, 650)
    scatter(L, [(3500, J - 400), (J + 300, X0 - 300)], B_ENV, 2, 650)
    scatter(L, [(X0 + 100, X0 + 3000)], A_NEW, 2, 700, True)
    life_open(L, [(300, 3300)], [0.84, 0.9, 0.97, 0.17], [0.78, 0.88, 1.0])
    life_cave(L, 3500, X0 - 200, lambda x: L.gy(x))
    life_open(L, [(X0 - 100, X0 + 3100)], [0.95, 0.86, 0.8, 0.2], [1.0, 0.85, 0.6])
    L.coins([400, 800, 1300, 1800, 2400, 3000, 3600, 4200, J + 400, J + 700, J + 1400, J + 2200, J + 2600, X0 - 300, X0 + 300, X0 + 800, X0 + 2200, X0 + 2700])
    L.pick += [{"type": "pickup", "kind": "coin", "x": x, "y": F - 250} for x in (X0 + 440, X0 + 560, X0 + 2540, X0 + 2660)]
    finish(L, d, "ch01_l8_b" if deed else "ch01_l8_b_nodeed")


make_a()
# TASK_51: L8-B is built by tools/levels/build_ch01_l8_b.py (V6); make_b() is the old pre-V6 layout and is not written any more
print("ok")
