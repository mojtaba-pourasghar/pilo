#!/usr/bin/env python3
"""TASK_46 part B: writes data/levels/ch01_l3_b.json (with the deed of A, «مجرای جدید» new_channel) and ch01_l3_b_nodeed.json
(without it) in the V6 format, replacing the pre-V6 files, from docs/narrative/CH01_L3_PUZZLES_AND_SURVIVAL.md (L3-B «بستر خشک»,
Arsam + Pilo forms 1/2 + Quorin). Run after any change:  python3 tools/levels/build_ch01_l3_b.py
Scenes: S1 0-1330 the dry bed (slick mud, the dip) / S2 1330-3100 the gorge slides (gap, Quorin's log bridge over the chasm; lower
way on the gorge floor through the crack; upper way on the ledges past the bridge; the Nimbeak cloud nest) / S3 3100-4100 the cave
mouth (Q2 fish hatch, Pilo form 1 through the pipe, W3 inner door) / S4 4100-5700 the painted cave (Pilo's spark, three current
gates in A's order, the canal and the log boat, Pilo form 2 and the plate, Q3) / S5 5700-6700 the pool (deed: shallow; without:
deep, air pocket, shadow eel) / S6 6700-7700 the arena «بستر چهارتپه» / S7 7700-8500 the water elevator (the key, the water rises).
PLACEHOLDER level (no final art): docs/art_prompts/CH01_L3_ASSETS_NEEDED.md (part B)."""
import copy, json, os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "data", "levels")

F1 = 900          # S1 the dry bed
GORGE = 1540      # the gorge floor (lower way)
LAND = 1230       # the slide landing, the bridge, the cave mouth
F3 = 1400         # S3 / S4 cave floor
F5 = 1350         # S4 far bank .. S6
SHAFT = 2000      # S7 bottom


def ledge(x0, x1, y):
    return {"type": "walkway", "x0": x0, "x1": x1, "x": x0, "y": y}


def build(deed):
    ground = [
        # S1: the dry bed, the slick slope into the dip (OB37), up again to the crack at 1250
        [[-400, F1], [480, F1], [760, 940], [860, 1010], [960, 1010], [1060, 940], [1250, F1]],
        # the gorge floor (the lower way): down through the crack, under the slides, up the rock step east of the landing (1420);
        # it runs on under the chasm: a fall from the landing or the bridge lands here (OB38 «سقوط به سکوی پایین»), never in a void
        [[1250, GORGE], [1300, GORGE], [1500, GORGE], [2300, GORGE], [2540, GORGE], [2565, GORGE - 15], [2585, 1470], [2600, 1430], [2615, 1420], [2660, 1420], [2690, 1435], [2715, GORGE - 15], [2740, GORGE], [3070, GORGE]],
        # S2 slide 1 (a stone chute: a slab, the gorge runs under it)
        {"pts": [[1330, 945], [1760, 1080]], "depth": 100},
        # slide 2 and the landing
        {"pts": [[1900, 1100], [2300, LAND], [2500, LAND]], "depth": 80},
        # S3 from the far side of the chasm .. S4 the canal .. S5 .. S6 (the shaft's west wall at 7700)
        [[3070, GORGE], [3085, GORGE - 20], [3094, 1300], [3100, LAND], [3140, LAND], [3250, LAND], [3420, F3], [4880, F3], [4900, 1650], [5380, 1650], [5400, F5], [5760, F5]]
        + ([[5860, 1470], [6540, 1470]] if deed else [[5900, 1900], [6500, 1900]])
        + [[6640, F5], [7700, F5]],
        # S7 the shaft, the top bank
        [[7700, SHAFT], [7740, SHAFT], [8060, SHAFT], [8100, SHAFT - 10], [8112, 1500], [8120, 1110], [8160, 1100], [8700, 1100]],
    ]

    boards = [
        ledge(2280, 2390, 1060),          # the Nimbeak cloud nest over the landing (optional)
        # the upper way: the rock ledges over the gorge past the bridge (arrows, dew, clocket 1), down to the cave mouth
        ledge(3140, 3260, 1080),
        ledge(3320, 3540, 940),
        ledge(4905, 4975, 1525),          # a stone step in the canal: out of the dry bed (never a trap)
        ledge(6380, 6520, 1290),          # S5 the air niche (side heart, clocket 2)
    ]

    props = [
        # ---------------------------------------------------------------- S1 the dry bed
        {"type": "v6_say", "x": 160, "y": F1, "key": "l3b_say_start"},
        {"type": "v6_say", "x": 420, "y": F1, "key": "l3b_say_slick", "r": 160},
        {"type": "v6_mud", "x": 480, "y": F1, "x0": 480, "x1": 900, "kind": "slick", "down": 1.0, "pit": [760, 1060, 1010]},
        # ---------------------------------------------------------------- S2 the gorge slides
        {"type": "v6_say", "x": 1200, "y": F1, "key": "l3b_say_slide", "r": 140},
        {"type": "v6_slide", "x": 1330, "y": 945, "x0": 1330, "x1": 1760, "dir": 1.0, "speed": 620, "gaps": [[1760, 1900, 1080]]},
        {"type": "v6_slide", "x": 1900, "y": 1100, "x0": 1900, "x1": 2300, "dir": 1.0, "speed": 600, "gaps": []},
        {"type": "v6_mud", "x": 1500, "y": GORGE, "x0": 1500, "x1": 1900, "kind": "soft", "sink": 3.0},
        {"type": "v6_say", "x": 1420, "y": GORGE, "key": "l3b_say_gorge", "r": 160},
        {"type": "v6_secret", "x": 2200, "y": GORGE},                        # the animal's den under slide 2
        {"type": "pickup", "kind": "arrows", "x": 2340, "y": LAND},           # main path: the one pack of S2
        {"type": "v6_say", "x": 2340, "y": LAND, "key": "l3b_say_chasm", "r": 120},
        {"type": "v6_task", "x": 2450, "y": LAND, "who": "quorin", "flag": "b_log", "look": "rope", "hold": 1.4, "r": 240, "say": "l3b_say_log"},
        {"type": "v6_solid", "x0": 2500, "x1": 3100, "x": 2500, "y": LAND, "needs": ["b_log"]},
        {"type": "v6_treasure", "x": 2290, "y": 1060, "aux": "nimbeak", "room": 80, "h": 200, "key": "ch01_l3_b_nimbeak",
         "reward": {"coins": 60, "materials": {"iron": 1}, "skin": "skin_bow_shell"}},
        {"type": "l1_sidemark", "x": 3150, "y": LAND + 5},
        {"type": "pickup", "kind": "arrows", "x": 3430, "y": 930},            # side: the second pack on the upper ledges
        {"type": "v6_secret", "x": 3500, "y": 930},                          # clocket 1
        # ---------------------------------------------------------------- S3 the cave mouth
        {"type": "v6_say", "x": 3480, "y": F3, "key": "l3b_say_hatch", "r": 140},
        {"type": "v6_trace", "x": 3600, "y": F3, "need": ["Q2"], "lock": True},
        {"type": "v6_task", "x": 3700, "y": F3, "who": "pilo", "flag": "s3_inside", "look": "pipe", "hold": 1.6, "form": 1, "pieces": ["Q2"],
         "power": "small", "say": "l3b_say_pipe", "tag": "l3b_tag_form1"},
        {"type": "v6_gate", "x": 3870, "y": F3, "needs": ["s3_inside"], "why": "l3b_why_hatch"},
        {"type": "v6_trace", "x": 4000, "y": F3, "need": ["W3"]},
        {"type": "v6_sound", "x": 4300, "y": 1200, "sound": "water_flow_loop", "r": 1200, "db": -14},
        # ---------------------------------------------------------------- S4 the painted cave
        {"type": "v6_say", "x": 4150, "y": F3, "key": "l3b_say_dark", "r": 140},
        {"type": "v6_task", "x": 4240, "y": F3, "who": "pilo", "flag": "s4_lit", "look": "lamp", "hold": 1.0, "power": "spark", "say": "l3b_say_lit"},
        {"type": "v6_levers", "x": 4350, "y": F3, "x0": 4350, "x1": 4850, "floor": F3, "mural": [4580, 1130], "mural_needs": "s4_lit",
         "mode": "current", "flags": ["cg1", "cg2", "cg3"], "set": "gates_ok", "pair": "ch01_l3_order"},
        {"type": "v6_say", "x": 4400, "y": F3, "key": "l3b_say_quorin", "r": 140, "needs": ["s4_lit"]},
        {"type": "v6_task", "x": 4450, "y": F3, "who": "hero", "flag": "cg1", "look": "lever", "hold": 1.0, "needs": ["s4_lit"]},
        {"type": "v6_task", "x": 4580, "y": F3, "who": "hero", "flag": "cg2", "look": "lever", "hold": 1.0, "needs": ["s4_lit"]},
        {"type": "v6_task", "x": 4710, "y": F3, "who": "hero", "flag": "cg3", "look": "lever", "hold": 1.0, "needs": ["s4_lit"]},
        {"type": "v6_pool", "x": 4880, "y": F3, "x0": 4880, "x1": 5390, "low": 1640, "high": 1420, "bed": 1650, "flag": "gates_ok",
         "log_x": 5010, "log_w": 150, "speed": 90, "ferry": 5300, "ferry_speed": 130, "surge_by": "v6_levers"},
        {"type": "v6_piece", "id": "Q3", "spots": [[4300, F3], [5470, F5], [4790, F3]]},
        {"type": "v6_say", "x": 5440, "y": F5, "key": "l3b_say_plate", "r": 120},
        {"type": "v6_task", "x": 5520, "y": F5, "who": "pilo", "flag": "s4_plate", "look": "plate", "hold": 1.6, "form": 2, "power": "heavy",
         "say": "l3b_say_plate_done", "tag": "l3b_tag_form2"},
        {"type": "v6_gate", "x": 5600, "y": F5, "needs": ["s4_plate"], "why": "l3b_why_plate"},
        {"type": "pickup", "kind": "heart", "x": 5660, "y": F5},             # main path: the one heart
        # ---------------------------------------------------------------- S5 the pool
        {"type": "v6_say", "x": 5740, "y": F5, "key": "l3b_say_pool" if deed else "l3b_say_pool_deep", "r": 140},
        {"type": "l1_water", "x0": 5760, "x1": 6640, "y": 1390 if deed else 1366, "tight": True, "floor": 1470 if deed else 1900,
         "bed_tint": [0.31, 0.64, 0.66], "rim": True},
        {"type": "pickup", "kind": "heart", "x": 6450, "y": 1290},            # side: the air niche
        {"type": "v6_secret", "x": 6500, "y": 1290},                         # clocket 2
        {"type": "v6_sound", "x": 6200, "y": 1300, "sound": "water_flow_loop", "r": 900, "db": -16},
        # ---------------------------------------------------------------- S6 the arena «بستر چهارتپه»
        {"type": "v6_say", "x": 6900, "y": F5, "key": "l3b_say_guardian", "r": 140},
        {"type": "v6_arena", "x": 7150, "y": F5, "arena": "arena_l3_b" if deed else "arena_l3_b_nodeed", "flag": "boss_free", "needs": [],
         "after": "l3b_say_after_guardian", "rig": "en03_murkangler_murk", "freed": "en03_murkangler_freed", "scale": 0.62},
        # ---------------------------------------------------------------- S7 the water elevator
        {"type": "v6_say", "x": 7560, "y": F5, "key": "l3b_say_shaft", "r": 140, "needs": ["boss_free"]},
        {"type": "v6_item", "id": "fishkey", "kind": "fishkey", "x": 7900, "y": SHAFT, "needs": ["boss_free"], "flag": "got_key", "say": "l3b_say_key"},
        {"type": "v6_pool", "x": 7700, "y": SHAFT, "x0": 7700, "x1": 8110, "low": 1990, "high": 1120, "bed": SHAFT + 10, "flag": "got_key",
         "log_x": 8030, "log_w": 110, "speed": 170},
        {"type": "v6_secret", "x": 7900, "y": 1600},                         # clocket 3, passed on the way up
        {"type": "v6_sound", "x": 7900, "y": 1600, "sound": "water_flow_loop", "r": 700, "db": -14},
        {"type": "v6_at", "x": 8300, "y": 1100, "flag": "at_top", "needs": ["got_key"], "say": "l3b_say_top"},
    ]
    if not deed:   # OB41: the shadow eel in the deep pool (it is not freed: one only gets away), the air pocket on the bed
        props += [
            {"type": "l1_fish", "x0": 5950, "x1": 6450, "y": 1700, "speed": 90, "standoff": True, "eel": True, "tele": 0.7, "size": 0.8},
            {"type": "l1_airpocket", "x": 6200, "y": 1900, "w": 220, "t40": True},
        ]

    data = {
        "id": "CH01_L3_B", "chapter_id": 1, "level_id": 3, "era": "new", "hero_id": "arsam", "companion_id": "companion_fox",
        "v6": True, "systems": ["camera", "scarcity", "painted_ground"], "hit_flash": "warm",
        "_note": "TASK_46 part B: rebuilt in the V6 format from CH01_L3_PUZZLES_AND_SURVIVAL (L3-B). Written by tools/levels/build_ch01_l3_b.py - change it there. "
                 + ("With the deed new_channel (the shallow pool, the small wave ring)." if deed else "WITHOUT the deed (the deep pool, the shadow eel, the wide wave ring): ch01_l3_b_nodeed."),
        "objective": "l3b_goal", "difficulty": 3, "duration_target": 105, "bottom": 2600, "stars": [30, 60, 90],
        "cages": [], "key_spots": [], "sections": [], "vines": [],
        "enemies": [["murkling", 1080, F1 - 20, 90], ["murkling", 1700, GORGE - 20, 140], ["murkling", 2150, GORGE - 20, 120]],
        "zones": [[-100000, "envA_new"], [1300, "envD"], [3300, "envB"], [5700, "envC"], [6800, "envD"], [7700, "envB"]],
        "ground": ground,
        "party": {"hero": "arsam", "companion": "companion_fox", "helper": "quorin", "posts": [
            {"id": "q1", "helper": "quorin", "x": 2410, "y": LAND, "line": "l3b_help_q1"}]},
        "props": boards + props,
        "rules": [],
        "deeds": {"new_channel": True},
        "goals": [
            {"key": "l3b_goal_log", "x": 2470, "until": "b_log"},
            {"key": "l3b_goal_hatch", "x": 3700, "until": "s3_inside"},
            {"key": "l3b_goal_light", "x": 4240, "until": "s4_lit"},
            {"key": "l3b_goal_gates", "x": 4580, "until": "gates_ok"},
            {"key": "l3b_goal_plate", "x": 5520, "until": "s4_plate"},
            {"key": "l3b_goal_guardian", "x": 7150, "until": "boss_free"},
            {"key": "l3b_goal_key", "x": 7900, "until": "got_key"},
            {"key": "l3b_goal_exit", "x": 8300, "until": "at_top"}],
        "resume_flags": [{"flag": "b_log", "x": 3150}, {"flag": "s3_inside", "x": 3850}, {"flag": "gates_ok", "x": 4300}, {"flag": "s4_plate", "x": 5700}],
        "checkpoints": [[120, F1 - 20], [3150, LAND - 20], [5700, F5 - 20], [6900, F5 - 20]],
        "exit": [8450, 1100],
        "bounds": [-300, 8650],
        "camera_look": [[1330, 2300, 120], [7700, 8110, 200]],
        "dew_paths": [[[[150, 860], [460, 860]], 90], [[[1080, 880], [1240, 860]], 70],
                      [[[1620, 1490], [1880, 1490]], 80], [[[3160, 1030], [3260, 1030]], 50], [[[3340, 890], [3520, 890]], 60],
                      [[[4100, 1350], [4300, 1350]], 70], [[[5420, 1300], [5560, 1300]], 60], [[[6700, 1300], [7000, 1300]], 90],
                      [[[8150, 1050], [8400, 1050]], 80]],
        "cloak": True,
    }
    return data


for deed, name in ((True, "ch01_l3_b"), (False, "ch01_l3_b_nodeed")):
    d = build(deed)
    p = os.path.join(OUT, name + ".json")
    json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("wrote", p, len(d["props"]), "props")
