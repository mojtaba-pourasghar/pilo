#!/usr/bin/env python3
"""TASK_46: writes data/levels/ch01_l3_a.json (V6 format, replacing the pre-V6 file: H7) from the contract
docs/narrative/CH01_L3_PUZZLES_AND_SURVIVAL.md (L3-A «چرخاندن آب», the grandfather). The geometry is written here so it can be
read and changed in one place; run it after any change:  python3 tools/levels/build_ch01_l3_a.py
Scenes: S1 0-1200 foot of the falls / S2 1200-2650 the climb (fountain, Tamrel's plank, zigzag ledges, boulders) / S3 2650-4100
the lever cave (three levers, pool with the floating log, flood) / S4 above S3 the optional root branch (Shardling treasure) /
S5 4100-5260 behind the curtain (water, air pocket, W3 hatch, the elder cub's latch) / S6 5260-6400 arena / S7 6400-7600 gate.
PLACEHOLDER level (no final art): CH01_L3_ASSETS_NEEDED.md."""
import json, os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels", "ch01_l3_a.json")

FLOOR1 = 2700      # S1
FLOOR3 = 1000      # S3 .. S7


def ledge(x0, x1, y):
    # a one-way root walkway hung from the cliff (Props.Plank "walkway": roots down to the ground under it). It is
    # jumped up through from below: the hero is 202 px tall, so a solid ledge 170 px over another would hit his head.
    return {"type": "walkway", "x0": x0, "x1": x1, "x": x0, "y": y}


ZIG = [(2480, 2640, 1960), (2260, 2420, 1790), (2480, 2640, 1620), (2260, 2420, 1450), (2480, 2640, 1280), (2260, 2420, 1110)]

ground = [
    [[-400, FLOOR1], [1200, FLOOR1], [1450, 2490], [1640, 2490], [1820, 2660], [1990, 2660]],
    [[1990, 2300], [2090, 2300], [2290, 2130], [2650, 2130]],
    # Q141 lower way: the pool's bed runs on down as river stones into a flooded tunnel to the bottom of S5 (an underwater way in)
    [[2650, FLOOR3], [3150, FLOOR3], [3450, 1300], [3750, 1300], [3800, 1310], [3880, 1480], [3990, 1500], [4420, 1500], [5000, 1500],
     [5120, FLOOR3], [7800, FLOOR3]],
    # the rock bank between the pool and the curtain, over the tunnel (a slab: the tunnel runs under it)
    {"pts": [[3960, 1050], [4050, FLOOR3], [4300, FLOOR3]], "depth": 100},
]

boards = [ledge(a, b, y) for a, b, y in ZIG] + [
    ledge(2660, 2740, 830),          # flood refuge A (S3), first step to S4
    ledge(2820, 2930, 690),          # step to S4
    ledge(2960, 3330, 560),          # S4: the old root on the lip of the falls (optional)
    ledge(3560, 3680, 810),          # the high lever L3: only from the floating log on risen water
    # Q141 upper way: the old root runs on along the lip of the falls, over the cave mouth and the curtain, down to the air hatch
    ledge(3800, 3900, 1170),         # a river stone: the step out of the dry pool onto the bank (and down to the tunnel)
    ledge(3060, 3160, 400),          # a step up from S4
    ledge(3240, 3480, 260),          # over the treasure wall
    ledge(3600, 3860, 300),
    ledge(3960, 4320, 340),          # over the cave mouth (the gate below holds until the levers) and over the curtain
    ledge(4420, 4640, 600),
    ledge(4700, 4880, 780),          # the air hatch: down into the water by the air pocket
]

props = [
    # ---------------------------------------------------------------- S1 foot of the falls
    {"type": "v6_say", "x": 200, "y": FLOOR1, "key": "l3a_say_start"},
    {"type": "v6_sound", "x": 900, "y": 2400, "sound": "waterfall_loop_near", "r": 1600, "db": -8},
    {"type": "v6_task", "x": 420, "y": FLOOR1, "who": "hero", "flag": "s1_gutter", "look": "lever", "hold": 1.0, "say": "l3a_say_gutter"},
    {"type": "v6_wet", "x0": 600, "x1": 1120, "x": 600, "y": FLOOR1, "dry": "s1_gutter"},
    # ---------------------------------------------------------------- S2 the climb
    {"type": "v6_say", "x": 1480, "y": 2490, "key": "l3a_say_fountain"},
    {"type": "v6_task", "x": 1600, "y": 2490, "who": "tamrel", "flag": "s2_plank", "look": "beam", "hold": 1.8, "say": "l3a_say_plank"},
    {"type": "v6_fountain", "x": 1900, "y": 2660, "h": 460, "on": 2.0, "off": 2.0, "dir": -1.0, "block": "s2_plank"},
    {"type": "v6_solid", "x0": 1640, "x1": 1990, "x": 1640, "y": 2490, "needs": ["s2_plank"]},
    {"type": "v6_secret", "x": 1960, "y": 2650},
    {"type": "v6_boulder", "x0": 2000, "x1": 2650, "x": 2000, "y": 2130, "every": 8.0, "shelters": [[2280, 2410]]},
    {"type": "l1_reed", "x": 2560, "y": 1620, "h": 120, "art": "res://art/l2/reed_ground.png"},
    {"type": "v6_say", "x": 2560, "y": 1620, "key": "l3a_say_reed", "r": 200},
    {"type": "v6_at", "x": 2720, "y": FLOOR3, "flag": "at_s3", "say": "l3a_say_cave", "r": 90, "pan": [3270, 860], "pan_secs": 2.0},
    # ---------------------------------------------------------------- S3 the lever cave
    {"type": "v6_levers", "x": 2650, "y": FLOOR3, "x0": 2650, "x1": 3150, "floor": FLOOR3, "mural": [3330, 700],
     "flags": ["lv1", "lv2", "lv3"], "set": "levers_ok", "pair": "ch01_l3_order", "wedge": "hatch_wedged"},
    # Q143: the grandfather's wedge (optional, from the bag): jammed in the flood hatch it holds back the water of one wrong pull
    {"type": "v6_task", "x": 2985, "y": FLOOR3, "who": "hero", "flag": "hatch_wedged", "look": "hatch", "hold": 1.0, "supply": "wedge", "r": 45,
     "tag": "l3a_tag_wedge", "say": "l3a_say_wedged"},
    {"type": "v6_say", "x": 2860, "y": FLOOR3, "key": "l3a_say_fish", "r": 140},
    {"type": "v6_task", "x": 2900, "y": FLOOR3, "who": "hero", "flag": "lv1", "look": "lever", "strike": 3, "say": "l3a_say_lv1", "tag": "l3a_tag_lv1"},
    {"type": "v6_task", "x": 3050, "y": FLOOR3, "who": "hero", "flag": "lv2_hook", "look": "hook", "hold": 1.2, "tool": "lever_hook", "say": "l3a_say_hook"},
    {"type": "v6_task", "x": 3105, "y": FLOOR3, "who": "tamrel", "flag": "lv2", "look": "lever", "hold": 1.6, "needs": ["lv2_hook"], "say": "l3a_say_pull"},
    {"type": "v6_task", "x": 2690, "y": FLOOR3, "who": "tamrel", "flag": "g1_open", "look": "wheel", "hold": 1.6, "say": "l3a_say_wheel"},
    {"type": "v6_pool", "x": 3150, "y": FLOOR3, "x0": 3150, "x1": 3820, "low": 1270, "high": 1000, "bed": 1300, "flag": "g1_open",
     "log_x": 3480, "log_w": 150, "speed": 90, "drain": "levers_ok"},
    {"type": "v6_task", "x": 3620, "y": 810, "who": "hero", "flag": "lv3", "look": "lever", "hold": 1.2, "say": "l3a_say_lv3"},
    {"type": "v6_piece", "id": "P3", "ring": True, "spots": [[2760, FLOOR3], [3640, 810], [3000, FLOOR3]]},
    {"type": "v6_gate", "x": 4110, "y": FLOOR3, "needs": ["levers_ok"], "why": "l3a_why_levers"},
    # ---------------------------------------------------------------- Q141 the lower way (after the levers the pool runs dry)
    {"type": "v6_gate", "x": 4010, "y": 1500, "h": 380, "needs": ["levers_ok"], "why": "l3a_why_tunnel"},
    {"type": "v6_say", "x": 3800, "y": 1340, "key": "l3a_say_lower", "r": 140, "needs": ["levers_ok"]},
    {"type": "l1_water", "x0": 3960, "x1": 4300, "y": 1165, "tight": True, "floor": 1500, "bed_tint": [0.4, 0.62, 0.66]},
    {"type": "pickup", "kind": "heart", "x": 4070, "y": 980},
    # ---------------------------------------------------------------- S4 the optional root branch (Shardling treasure)
    {"type": "l1_sidemark", "x": 2690, "y": 1005},
    {"type": "v6_secret", "x": 2990, "y": 550},
    {"type": "pickup", "kind": "heart", "x": 3060, "y": 540},
    {"type": "v6_treasure", "x": 3170, "y": 560, "aux": "shardling", "room": 120, "h": 240, "key": "ch01_l3_a_shardling",
     "reward": {"coins": 60, "materials": {"iron": 1}, "skin": "skin_gf_fisher_hat"}},
    {"type": "v6_wall", "x": 3330, "y": 560, "h": 260, "w": 40},
    {"type": "pickup", "kind": "wedge", "x": 3010, "y": 548},         # Q141: the grandfather's spare wedge and rope (side path)
    {"type": "pickup", "kind": "rope", "x": 3740, "y": 288},
    # Q143: the rope peg at the end of the old root (optional, from the bag): a rope slide over the cave mouth to the air hatch of S5
    {"type": "v6_task", "x": 3240, "y": 560, "who": "hero", "flag": "rope_tied", "look": "rope", "hold": 1.2, "supply": "rope", "r": 50,
     "needs": ["levers_ok"], "tag": "l3a_tag_rope", "say": "l3a_say_rope"},
    {"type": "v6_zip", "x": 3290, "y": 560, "x1": 4790, "y1": 780, "needs": ["rope_tied"]},
    {"type": "v6_say", "x": 4790, "y": 780, "key": "l3a_say_hatch", "r": 120},
    # ---------------------------------------------------------------- S5 behind the curtain
    {"type": "v6_at", "x": 4150, "y": FLOOR3, "flag": "at_s5", "r": 80},
    {"type": "v6_curtain", "x": 4190, "y": FLOOR3, "h": 560, "thick": 2.5, "thin": 1.5},
    {"type": "v6_say", "x": 4250, "y": FLOOR3, "key": "l3a_say_unfinished", "r": 160},
    {"type": "v6_task", "x": 4260, "y": FLOOR3, "who": "hero", "flag": "w3_hatch", "look": "hatch", "hold": 1.6, "pieces": ["P2"], "grant": "W3",
     "swim": True, "spots": [[4260, FLOOR3], [4470, 1500], [4880, 1500]], "say": "l3a_say_w3"},
    {"type": "l1_water", "x0": 4300, "x1": 5120, "y": 1006, "floor": 1500, "bed_tint": [0.4, 0.62, 0.66], "rim": True},
    {"type": "l1_fish", "x0": 4450, "x1": 4950, "y": 1320, "speed": 80, "guard": True, "cone_clip": True, "standoff": True, "size": 0.7},
    {"type": "l1_airpocket", "x": 4800, "y": 1500, "w": 220, "t40": True},
    {"type": "v6_secret", "x": 4800, "y": 1470},
    {"type": "v6_sound", "x": 4700, "y": 1200, "sound": "water_flow_loop"},
    {"type": "v6_say", "x": 5160, "y": FLOOR3, "key": "l3a_say_latch", "r": 120},
    {"type": "v6_task", "x": 5200, "y": FLOOR3, "who": "pilo", "flag": "s5_latch", "look": "latch", "hold": 1.4, "power": "small", "say": "l3a_say_latch_done"},
    {"type": "v6_gate", "x": 5270, "y": FLOOR3, "needs": ["s5_latch"], "why": "l3a_why_latch"},
    # ---------------------------------------------------------------- S6 the arena «حوضچهٔ نیلوفر»
    {"type": "v6_say", "x": 5420, "y": FLOOR3, "key": "l3a_say_guardian", "r": 140},
    {"type": "v6_arena", "x": 5760, "y": FLOOR3, "arena": "arena_l3_a", "flag": "boss_free", "needs": ["s5_latch"], "after": "l3a_say_after_guardian",
     "rig": "en03_murkangler_murk", "freed": "en03_murkangler_freed", "scale": 0.6},
    # ---------------------------------------------------------------- S7 the cave gate in the sun
    {"type": "v6_say", "x": 6500, "y": FLOOR3, "key": "l3a_say_sun", "r": 140, "needs": ["boss_free"]},
    {"type": "v6_task", "x": 6820, "y": FLOOR3, "who": "hero", "flag": "deed_hit", "look": "channel", "hold": 10.0, "say": "l3a_say_channel", "tag": "l3a_tag_deed"},
    {"type": "v6_at", "x": 7300, "y": FLOOR3, "flag": "gate_seen", "needs": ["boss_free"], "say": "l3a_say_done"},
]

data = {
    "id": "CH01_L3_A", "chapter_id": 1, "level_id": 3, "era": "old", "hero_id": "grandfather", "companion_id": "pilo_elder",
    "v6": True, "systems": ["camera", "scarcity", "painted_ground"], "hit_flash": "warm",
    "_note": "TASK_46: rebuilt in the V6 format from CH01_L3_PUZZLES_AND_SURVIVAL (H7). Written by tools/levels/build_ch01_l3_a.py - change it there.",
    "objective": "l3a_goal", "difficulty": 3, "duration_target": 95, "bottom": 3100, "stars": [30, 60, 90],
    "cages": [], "key_spots": [], "sections": [], "vines": [],
    "enemies": [["murkling_blue", 2350, 2070, 60], ["murkling_blue", 3600, 1180, 140]],
    "zones": [[-100000, "envA_old"], [2600, "envB"], [4150, "envC"], [5300, "envD"], [6400, "envA_old"]],
    "ground": ground,
    "soft_steps": [{"x": 1990, "low": 2660, "high": 2300, "w": 320}],   # Q149: the wall face at x 1990 is never a ruled line
    "party": {"hero": "grandfather", "companion": "pilo_elder", "helper": "tamrel", "posts": [
        {"id": "t1", "helper": "tamrel", "x": 1540, "y": 2490, "line": "l3a_help_t1"},
        {"id": "t2", "helper": "tamrel", "x": 2790, "y": FLOOR3, "line": "l3a_help_t2"}]},
    "props": boards + props,
    "rules": [{"all": ["deed_hit"], "set": "channel_ok", "deed": "new_channel"}],
    "goals": [
        {"key": "l3a_goal_gutter", "x": 420, "until": "s1_gutter"},
        {"key": "l3a_goal_plank", "x": 1600, "until": "s2_plank"},
        {"key": "l3a_goal_climb", "x": 2720, "until": "at_s3"},
        {"key": "l3a_goal_levers", "x": 3330, "until": "levers_ok"},
        {"key": "l3a_goal_curtain", "x": 4150, "until": "at_s5"},
        {"key": "l3a_goal_latch", "x": 5200, "until": "s5_latch"},
        {"key": "l3a_goal_guardian", "x": 5760, "until": "boss_free"},
        {"key": "l3a_goal_exit", "x": 7400, "until": "gate_seen"}],
    "resume_flags": [{"flag": "s1_gutter", "x": 420}, {"flag": "s2_plank", "x": 1600}, {"flag": "at_s3", "x": 2760}, {"flag": "levers_ok", "x": 4100}, {"flag": "at_s5", "x": 4150}],
    "checkpoints": [[120, 2680], [2760, 980], [4150, 980], [5320, 980]],
    "exit": [7400, FLOOR3],
    "bounds": [-300, 7700],
    "camera_look": [[1450, 2000, 160], [2650, 4050, -60], [4300, 5120, 220]],
    "dew_paths": [[[[280, 2640], [560, 2640]], 70], [[[1250, 2620], [1440, 2450]], 70],
                  [[[2980, 500], [3140, 500]], 40], [[[2720, 800], [2900, 660]], 60],
                  [[[4320, 940], [5100, 940]], 110], [[[6500, 940], [7200, 940]], 100],
                  [[[3260, 200], [3460, 200]], 60], [[[3620, 240], [3840, 240]], 60], [[[3980, 280], [4300, 280]], 60],
                  [[[4440, 540], [4620, 540]], 60]],
    "cloak": True,
}

json.dump(data, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("wrote", OUT, len(boards + props), "props")
