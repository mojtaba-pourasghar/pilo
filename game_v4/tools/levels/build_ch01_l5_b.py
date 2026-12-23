#!/usr/bin/env python3
"""TASK_48 part B: writes data/levels/ch01_l5_b.json (with A's deed root_fence: more bark handholds on the trunk) and
ch01_l5_b_nodeed.json (without it) in the V6 format, replacing the pre-V6 files of tools/gen_l5.py, from the contract
docs/narrative/CH01_L5_PUZZLES_AND_SURVIVAL.md (L5-B «تاج درخت», Arsam + Pilo + Quorin + Dravo). Run after any change:
    python3 tools/levels/build_ch01_l5_b.py

A CLIMB, 3600 px (y 4600 -> 1000):
  S1  x -300..1700, y 4600 -> 3400: the great trunk. Three ways up: the hollow's vine (inside: dark, slow, safe), the bark
      handholds (middle; with the deed they go all the way up), the right side's ledges and wall-jump shaft (more dew). 10 dew,
      a murkling, the Rootstomp knot (treasure)
  S2  x 1060..3200, y 3400: the bridge branches in the mist: petal gusts (petals 1 s before, 3 s gust that pushes 150 px, 2 s calm), loose bark
      (OB56), a bough under the gaps (a fall there costs half a heart), the bridge branch ONLY with W5 (else its shadow and the
      way back to L5-A), ⇄ Quorin's sling drops the heavy fruit that bends the thin branch (OB55: it flings him up), the bird
      nest (clocket 1, heart), a Murkmoth, the one arrow pack
  S3  x 3300..4260, y 2800: the leaf man's chamber: Q4 wakes him, ⇄ Dravo; the gear puzzle (forge, or Pilo form 2 + 3 arrows
      in 8 s); clocket 2; Perin's perch (the golden way over S4)
  S4  x 4260..5500, y 2800 -> 1600: the crown hollow, dark: Pilo's spark; pollen; ✦ Pilo form 2 holds a root platform 3 s;
      Murkmoth; the one heart; the Burrling's narrow tunnel (treasure)
  S5  x 5500..6500, y 1600: the arena «شاخهٔ پهن» (Spinroot; Quorin or Dravo, or an owned Perin)
  S6  x 6500..7600, y 1600 -> 1000: the crown above the clouds: clocket 3, Q5 the Verdlin egg, the way out
PLACEHOLDER level (no final art): docs/art_prompts/CH01_L5_ASSETS_NEEDED.md (part B)."""
import json, os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels")

F1 = 4600         # the foot of the tree
REST = 3800       # the resting bough in the trunk
S2F = 3400        # the bridge branches
LOW = 3680        # the bough under them
S3F = 2800        # the leaf man's chamber, the hollow's floor
MIDS = 2260       # S4's resting ledge
YARD = 1600       # the broad branch (arena)
TOP = 1000        # the crown


def ledge(x0, x1, y):
    return {"type": "walkway", "x0": x0, "x1": x1, "x": x0, "y": y}


def build(deed):
    ground = [
        [[-400, F1], [7900, F1]],                                                       # the foot (nothing ever falls out)
        {"pts": [[3300, S3F], [5500, S3F]], "depth": 150},                              # S3 / S4's floor
        {"pts": [[5300, YARD], [7700, YARD]], "depth": 150},                            # the broad branch
        {"pts": [[6900, TOP], [7700, TOP]], "depth": 90},                               # the crown
    ]
    boards = [
        # S1 right way: three ledges, the resting bough, then the wall-jump shaft
        ledge(1480, 1620, 4420), ledge(1480, 1620, 4240), ledge(1480, 1620, 4060),
        ledge(1180, 1480, REST),
        # S1 middle way: the bark handholds
        ledge(1200, 1320, 4400), ledge(1180, 1300, 4200), ledge(1220, 1340, 4000),
        # S2
        ledge(1060, 1700, S2F), ledge(1840, 2140, S2F), ledge(2780, 3120, S2F),
        # the bough under the gaps, and its steps back up
        ledge(1700, 2300, LOW), ledge(2300, 2900, LOW), ledge(1900, 1980, 3540), ledge(2860, 2940, 3540),
        ledge(2640, 2760, 3540),                          # the bird nest, behind the third branch
        # S3: steps to Perin's perch (the chamber's west end)
        ledge(4120, 4240, 2640), ledge(4120, 4240, 2480),
        # S4: up the crown hollow
        ledge(4420, 4560, 2620), ledge(4620, 4760, 2440), ledge(4800, 5020, MIDS),
        ledge(5250, 5460, 1980), ledge(5080, 5270, 1790),
        # S6: up to the crown
        ledge(6640, 6760, 1420), ledge(6780, 6900, 1240), ledge(6640, 6760, 1100),
    ]
    if deed:   # A's root fence: the sapling grew strong, and the old trunk has more bark handholds (all the way up)
        boards += [ledge(1300, 1420, 4500), ledge(1280, 1400, 4300), ledge(1300, 1420, 4100), ledge(1300, 1420, 3900),
                   ledge(1200, 1320, 3660), ledge(1180, 1300, 3530)]

    props = [
        # ---------------------------------------------------------------- S1 the great trunk
        {"type": "v6_say", "x": 0, "y": F1, "key": "l5b_say_start", "r": 200},
        {"type": "v6_dew_store", "x": 350, "y": F1, "n": 5},   # Q151: Rootstomp only
    {"type": "v6_dew_store", "x": 2480, "y": LOW, "n": 5},   # Q151: Rootstomp only
    {"type": "v6_dew_store", "x": 4940, "y": MIDS, "n": 5},   # Q151: Rootstomp only
    {"type": "v6_say", "x": 620, "y": F1, "key": "l5b_say_deed" if deed else "l5b_say_nodeed", "r": 140},
        {"type": "v6_say", "x": 950, "y": F1, "key": "l5b_say_ways", "r": 120},
        {"type": "l1_climb", "x": 1060, "y": S2F + 20, "y0": S2F + 20, "y1": F1, "exit_dir": 1},          # inside: the vine
        *[{"type": "hang_root", "x": 990, "y": yy, "h": 640} for yy in (3240, 3840, 4060)],
        *[{"type": "hang_root", "x": xx, "y": 4060, "h": 400} for xx in (-200, 200, 640)],
        {"type": "v6_wall", "x": 1460, "y": REST, "w": 40, "h": 320},
        # the trunk's west side and the wall-jump shaft's east bark (walls of their own: a slab of ground this deep was a flat dark block)
        {"type": "v6_wall", "x": 960, "y": 4060, "w": 80, "h": 1460},
        {"type": "v6_wall", "x": 1675, "y": 4060, "w": 50, "h": 600},
        # the hollow's east bark: the floor ends there (nothing to walk off into)
        {"type": "v6_wall", "x": 5520, "y": S3F, "w": 60, "h": 1060},
        {"type": "l1_sidemark", "x": 1560, "y": F1 + 5},
        {"type": "v6_treasure", "x": -250, "y": F1, "aux": "rootstomp", "room": 60, "h": 220, "key": "ch01_l5_b_rootstomp",
         "reward": {"coins": 100, "materials": {"silver": 1}, "skin": "skin_arsam_leafbow"}},
        {"type": "v6_say", "x": 1300, "y": REST, "key": "l5b_say_rest", "r": 140},
        # ---------------------------------------------------------------- S2 the bridge branches
        {"type": "v6_say", "x": 1200, "y": S2F, "key": "l5b_say_wind", "r": 140},
        {"type": "v6_petals", "x": 1760, "y": S2F, "x0": 1760, "x1": 2780, "h": 320, "dir": -1.0, "push": 50, "floor_k": 1.0,
         "warn": 1.0, "gust": 3.0, "calm": 2.0},
        {"type": "v6_fallhurt", "x": 1700, "y": LOW, "x0": 1700, "x1": 2900, "drop": 260, "halves": 1},
        {"type": "v6_loose", "x": 1700, "y": S2F, "x0": 1700, "x1": 1840, "warn": 1.0},                     # OB56 loose bark
        {"type": "pickup", "kind": "arrows", "x": 1980, "y": S2F},                                          # the one pack
        {"type": "v6_trace", "x": 2120, "y": S2F, "need": ["W5"]},
        {"type": "v6_branch", "x": 2300, "y": S2F, "x0": 2300, "x1": 2660, "pieces": ["W5"]},
        {"type": "v6_secret", "x": 2700, "y": 3525},                                                        # clocket 1 (the nest)
        {"type": "pickup", "kind": "heart", "x": 2660, "y": 3520},
        {"type": "l1_sidemark", "x": 2780, "y": S2F + 5},
        {"type": "v6_say", "x": 2860, "y": S2F, "key": "l5b_say_fruit", "r": 120},
        {"type": "v6_task", "x": 2900, "y": S2F, "who": "quorin", "flag": "fruit_down", "look": "rope", "hold": 0.8, "r": 190,
         "say": "l5b_say_fruit_down", "tag": "l5b_tag_fruit"},
        {"type": "v6_bend", "x": 3160, "y": 3200, "x0": 3160, "x1": 3290, "needs": ["fruit_down"], "delay": 2.0, "power": 1750,
         "rise": 240},
        # ---------------------------------------------------------------- S3 the leaf man
        {"type": "v6_say", "x": 3380, "y": S3F, "key": "l5b_say_chamber", "r": 120},
        {"type": "v6_trace", "x": 3590, "y": S3F, "need": ["Q4"]},
        {"type": "v6_leafman", "x": 3540, "y": S3F, "flag": "leaf_awake"},
        {"type": "v6_task", "x": 3590, "y": S3F, "who": "hero", "flag": "leaf_awake", "look": "lamp", "hold": 1.4, "pieces": ["Q4"],
         "say": "l5b_say_awake", "tag": "l5b_tag_leaf"},
        {"type": "v6_say", "x": 3660, "y": S3F, "key": "l5b_say_dravo", "r": 90, "needs": ["leaf_awake"]},
        {"type": "v6_task", "x": 3720, "y": S3F, "who": "dravo", "flag": "gear_forged", "look": "beam", "hold": 1.6,
         "needs": ["leaf_awake"], "say": "l5b_say_forged", "tag": "l5b_tag_forge"},
        {"type": "v6_gears", "x": 3860, "y": S3F, "stands": [3800, 3920, 4040], "axle": 4150, "boards": [3750, 2420],
         "forged": "gear_forged", "needs": ["leaf_awake"], "set": "gears_ok", "window": 8.0, "lock": 3.0,
         "solutions": [
             {"id": "forge", "role": "build", "who": "dravo+hero", "difficulty": 1, "note": "Dravo forges the broken gear; Arsam sets the three in the water's order"},
             {"id": "axle", "role": "heavy+ranged", "who": "pilo+hero", "difficulty": 2, "note": "Pilo form 2 holds the axle; three arrows in the order within 8 s"}]},
        {"type": "v6_secret", "x": 4150, "y": 2470},                                                        # clocket 2
        {"type": "v6_gate", "x": 4270, "y": S3F, "h": 1300, "draw_h": 420, "needs": ["gears_ok"], "why": "l5b_why_gears", "why_r": 200},
        # Perin's golden path (H11: optional; her free trial): from the perch on the crown's wind over the hollow, double dew
        {"type": "v6_say", "x": 4180, "y": 2480, "key": "l5b_say_perin", "r": 100},
        {"type": "v6_helper_zone", "helper": "perin", "x": 4180, "y": 2480, "x0": 4180, "x1": 5600, "mouth": 4180,
         "glide": 4.0, "fall": -250.0, "speed": 320.0, "dir": 1.0},
        # ---------------------------------------------------------------- S4 the crown hollow
        {"type": "v6_dark", "x": 4280, "y": S3F, "x0": 4280, "x1": 5480, "y0": 2000, "y1": 2860, "feather": 220, "on": 2.0, "every": 6.0,
         "lit_by": "s4_lit", "trail": [[4490, 2600], [4690, 2420], [4900, 2240], [5140, 2120], [5370, 1960]]},
        {"type": "v6_say", "x": 4340, "y": S3F, "key": "l5b_say_dark", "r": 100},
        {"type": "v6_task", "x": 4380, "y": S3F, "who": "pilo", "flag": "s4_lit", "look": "lamp", "hold": 1.0, "power": "spark",
         "say": "l5b_say_lit", "tag": "l5b_tag_spark"},
        {"type": "v6_gate", "x": 4600, "y": S3F, "h": 180, "draw_h": 180, "needs": ["s4_lit"], "why": "l5b_why_dark"},
        {"type": "pickup", "kind": "heart", "x": 4840, "y": MIDS - 20},                                     # main path: the one heart
        {"type": "v6_say", "x": 4880, "y": MIDS, "key": "l5b_say_hold", "r": 80},
        {"type": "v6_hold", "x": 5060, "y": 2140, "x0": 5060, "x1": 5200, "knot": [4960, MIDS], "secs": 3.0},
        {"type": "v6_spores", "x": 5000, "y": S3F, "clouds": [[5300, 1900, 100, "sp1"]]},
        {"type": "v6_treasure", "x": 5390, "y": S3F, "aux": "burrling", "room": 60, "h": 200, "key": "ch01_l5_b_burrling",
         "reward": {"coins": 80, "materials": {"iron": 1}}},
        # ---------------------------------------------------------------- S5 the broad branch
        {"type": "v6_say", "x": 5560, "y": YARD, "key": "l5b_say_guardian", "r": 140},
        {"type": "v6_arena_gate", "x": 5700, "y": YARD, "helpers": ["quorin", "dravo"], "world": "new"},
        {"type": "v6_arena", "x": 6280, "y": YARD, "arena": "arena_l5_b", "flag": "boss_free", "needs": ["gears_ok"],
         "after": "l5b_say_after_guardian", "rig": "en06_spinroot_murk", "freed": "en06_spinroot_freed", "scale": 0.6,
         "materials": {"iron": 1}},
        # ---------------------------------------------------------------- S6 the crown
        {"type": "v6_say", "x": 6600, "y": YARD, "key": "l5b_say_crown", "r": 120, "needs": ["boss_free"]},
        {"type": "v6_secret", "x": 6700, "y": 1090},                                                        # clocket 3
        {"type": "v6_piece", "id": "Q5", "spots": [[7100, TOP]]},                                           # story: not seeded
        {"type": "v6_at", "x": 7300, "y": TOP, "flag": "l5b_done", "needs": ["boss_free", "piece_Q5"], "say": "l5b_say_done"},
    ]

    enemies = [["murkling", 700, F1 - 10, 140], ["murkmoth", 2450, 3220, 180], ["murkmoth", 4700, 2320, 140]]

    data = {
        "id": "CH01_LV05_B", "chapter_id": 1, "level_id": 5, "era": "new", "hero_id": "arsam", "companion_id": "companion_fox",
        "v6": True, "systems": ["camera", "scarcity", "painted_ground"], "cave_fill": False, "deeds": {"root_fence": True}, "hit_flash": "warm",
        "_note": "TASK_48 part B: rebuilt in the V6 format from CH01_L5_PUZZLES_AND_SURVIVAL (L5-B). Written by tools/levels/build_ch01_l5_b.py - change it there. "
                 + ("With the deed root_fence (more bark handholds)." if deed else "WITHOUT the deed (the trunk's handholds stop at the resting bough): ch01_l5_b_nodeed."),
        "objective": "l5b_goal", "difficulty": 4.0, "duration_target": 110, "bottom": 4900, "stars": [35, 70, 105],
        "cages": [], "key_spots": [], "sections": [], "vines": [],
        "enemies": enemies,
        "zones": [[-100000, "envB"], [1700, "envA_new"], [3300, "envB"], [4280, "envD"], [5500, "envA_new"]],
        "ground": ground,
        "party": {"hero": "arsam", "companion": "companion_fox", "helper": "quorin", "posts": [
            {"id": "q1", "helper": "quorin", "x": 2850, "y": S2F, "line": "l5b_help_q1"},
            {"id": "d1", "helper": "dravo", "x": 3680, "y": S3F, "line": "l5b_help_d1"}]},
        "props": boards + props,
        "rules": [],
        "goals": [
            {"key": "l5b_goal_trunk", "x": 1300, "until": "at_s2"},
            {"key": "l5b_goal_fruit", "x": 2940, "until": "fruit_down"},
            {"key": "l5b_goal_chamber", "x": 3300, "until": "at_s3"},
            {"key": "l5b_goal_leaf", "x": 3590, "until": "leaf_awake"},
            {"key": "l5b_goal_gears", "x": 3920, "until": "gears_ok"},
            {"key": "l5b_goal_light", "x": 4380, "until": "s4_lit"},
            {"key": "l5b_goal_guardian", "x": 6280, "until": "boss_free"},
            {"key": "l5b_goal_crown", "x": 7100, "until": "piece_Q5"},
            {"key": "l5b_goal_exit", "x": 7300, "until": "l5b_done"}],
        "resume_flags": [{"flag": "at_s2", "x": 1300}, {"flag": "fruit_down", "x": 2860}, {"flag": "at_s3", "x": 3400},
                         {"flag": "gears_ok", "x": 4300}, {"flag": "boss_free", "x": 6450}],
        "checkpoints": [[100, F1 - 20], [1300, S2F - 20], [3420, S3F - 20], [4300, S3F - 20], [5560, YARD - 20], [6500, YARD - 20]],
        "exit": [7500, TOP],
        "bounds": [-350, 7700],
        "camera_look": [[1000, 1700, 260], [3300, 3450, 140], [4300, 5500, 220], [6600, 6900, 200]],
        "dew_paths": [[[[-100, 4540], [500, 4540]], 70],                                                    # S1
                      [[[1570, 3940], [1570, 3500]], 55],                                                    # the shaft: a string up it
                      [[[1900, 3340], [2080, 3340]], 60], [[[2380, 3340], [2600, 3340]], 55],                # S2
                      [[[4450, 2560], [4730, 2380]], 80], [[[5140, 2080], [5400, 1920]], 80],
                      [[[4400, 2200], [5200, 1600]], 90],                                                    # the golden glide: double
                      [[[6000, 1540], [6100, 1540]], 50], [[[6980, 940], [7400, 940]], 80]],
        "cloak": True,
        "shots": [[x, y] for (a, b, y) in [(-200, 1600, 4540), (1000, 1600, 4000), (1000, 1600, 3600), (1060, 3000, 3340),
                                            (3300, 4200, 2740), (4300, 5500, 2400), (5100, 5500, 1900), (5600, 6800, 1540),
                                            (6700, 7500, 940)]
                  for x in range(a, b + 1, 400)],
    }
    data["props"] += [{"type": "v6_at", "x": 1300, "y": S2F, "flag": "at_s2", "r": 260},
                      {"type": "v6_at", "x": 3400, "y": S3F, "flag": "at_s3", "r": 120}]
    return data


for deed, name in ((True, "ch01_l5_b"), (False, "ch01_l5_b_nodeed")):
    d = build(deed)
    p = os.path.join(OUT, name + ".json")
    json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("wrote", p, len(d["props"]), "props")
