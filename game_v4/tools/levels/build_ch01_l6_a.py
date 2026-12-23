#!/usr/bin/env python3
"""TASK_49 part A: writes data/levels/ch01_l6_a.json (V6 format, replacing the pre-V6 file of tools/gen_l6.py) from the
contract docs/narrative/CH01_L6_PUZZLES_AND_SURVIVAL.md (L6-A «بذر و قارچ», grandfather + elder Pilo / elder Verdlin (✦) +
Tamrel + Fenwyl). Run after any change:  python3 tools/levels/build_ch01_l6_a.py

  S1 x -300..1200   the dusk valley: the seed pouch (role gate), the first platform from a wet mound in the dip (only a
                    platform crosses it), ✦
  S2 x 1200..3400   the planting garden: the bridge of six mushrooms (layouts seeded), three ways; the meadow floor under it
                    with sporks is the long way round; the drawn stone of W6
  S3 x 3400..4600   the damp cave: a glow mound makes a roof that lights it; Pilo SMALL through the crack; P6; the one heart
  S4 x 4600..6000   the crowns: spring mushrooms up (dew, the W6 rings, clocket 2); falling spores and roofs below
  S5 x 5750         the root tunnel (the Burrling's treasure), clocket 3
  S6 x 6000..7400   the arena «چمنزار قارچ‌ها» (Elder Mushroom; Tamrel or Fenwyl)
  S7 x 7400..8800   the calm valley; elder Verdlin waters the mushrooms (the optional deed)
PLACEHOLDER level (no final art): docs/art_prompts/CH01_L6_ASSETS_NEEDED.md."""
import json, os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels", "ch01_l6_a.json")

Y = 1000        # the way
PIT1 = 1300     # S1's dip
PIT2 = 1350     # the meadow under the bridge
PIT5 = 1270     # the root tunnel under the way (the Burrling's)
CAP = 1000      # the platforms' height
A_Y = 640       # S4 the first crown step
TOP = 300       # S4 the crown
XS = [1740, 2000, 2260, 2520, 2780, 3040]
# the side of each column that is wet: three seeded layouts
LAYOUTS = ["LRLLRR", "RLRLLR", "LLRRLR"]


def ledge(x0, x1, y, **kw):
    return dict({"type": "walkway", "x0": x0, "x1": x1, "x": x0, "y": y}, **kw)


ground = [[[-500, Y], [650, Y], [664, PIT1], [1156, PIT1], [1170, Y], [1600, Y], [1614, PIT2], [3166, PIT2], [3180, Y], [5640, Y], [5654, PIT5], [6036, PIT5], [6050, Y], [9200, Y]]]
boards = [ledge(4780, 5200, A_Y, stalk=Y + 20), ledge(5140, 5920, TOP, stalk=Y + 20), ledge(5636, 6054, Y, rests=True)]

props = [
    # ---------------------------------------------------------------- S1 the valley
    {"type": "v6_at", "x": 100, "y": Y, "flag": "at_valley", "say": "l6a_say_start", "r": 160, "pan": [7600, 900], "pan_secs": 2.5, "intro": True},
    {"type": "v6_task", "x": 330, "y": Y, "who": "hero", "flag": "pouch_out", "look": "beam", "hold": 0.6, "tool": "seed_pouch",
     "say": "l6a_say_pouch", "tag": "l6a_tag_pouch"},
    {"type": "v6_gate", "x": 600, "y": Y, "needs": ["pouch_out"], "why": "l6a_why_pouch"},
    {"type": "v6_say", "x": 660, "y": Y, "key": "l6a_say_lesson", "r": 60, "needs": ["pouch_out"]},
    {"type": "l1_climb", "x": 700, "y": Y + 20, "y0": Y + 20, "y1": PIT1, "exit_dir": -1},          # out of the dip: only back
    {"type": "v6_soil", "id": "s1", "x": 910, "y": PIT1, "soil": "wet", "cap_y": CAP, "cap_w": 240, "needs": ["pouch_out"],
     "flag": "s1_grown", "r": 70},
    {"type": "v6_say", "x": 910, "y": PIT1, "key": "l6a_say_wet", "r": 120},
    {"type": "v6_say", "x": 1300, "y": Y, "key": "l6a_say_swap", "r": 120},
    # ---------------------------------------------------------------- S2 the planting garden
    {"type": "v6_say", "x": 1400, "y": Y, "key": "l6a_say_stone", "r": 80},
    {"type": "v6_say", "x": 1540, "y": Y, "key": "l6a_say_bridge", "r": 80},
    {"type": "v6_task", "x": 1360, "y": Y, "who": "fenwyl", "flag": "soil_read", "look": "lamp", "hold": 1.2, "needs": ["pouch_out"], "r": 70,
     "say": "l6a_say_read", "tag": "l6a_tag_read"},
    {"type": "v6_task", "x": 1500, "y": Y, "who": "tamrel", "flag": "bridge_beams", "look": "beam", "hold": 1.4, "needs": ["bridge_up"], "r": 90,
     "say": "l6a_say_beams", "tag": "l6a_tag_beams"},
    {"type": "v6_soil_bed", "id": "bridge", "x": 2390, "y": PIT2, "xs": XS, "floor": PIT2, "cap_y": CAP, "cap_w": 110, "gap": 76,
     "layouts": LAYOUTS, "far_x": 3190, "up": "bridge_up", "across": "bridge_across", "beam_flag": "bridge_beams",
     "solutions": [
         {"id": "hero", "role": "hero", "who": "hero", "difficulty": 3, "note": "six seeds in the wet mounds, then across before the first one folds"},
         {"id": "companion", "role": "grow", "who": "verdlin_elder", "difficulty": 2, "note": "elder Verdlin: grown at once and 8 s longer"},
         {"id": "helper", "role": "puzzle+build", "who": "fenwyl+tamrel", "difficulty": 1, "note": "Fenwyl marks the wet mounds, Tamrel's beams hold the bridge"}]},
    {"type": "v6_soil", "id": "s2p", "x": 1900, "y": PIT2, "soil": "dry", "needs": ["pouch_out"]},        # back up from the meadow by a spring
    {"type": "l1_climb", "x": 1650, "y": Y + 20, "y0": Y + 20, "y1": PIT2, "exit_dir": -1},
    {"type": "l1_climb", "x": 3130, "y": Y + 20, "y0": Y + 20, "y1": PIT2, "exit_dir": 1},
    {"type": "v6_spork", "x": 2130, "y": PIT2, "range": 200},
    {"type": "v6_spork", "x": 2650, "y": PIT2, "range": 200},
    {"type": "v6_secret", "x": 2260, "y": 800},                                                  # clocket 1 (over the bridge)
    {"type": "v6_dew_store", "x": 1500, "y": PIT2, "n": 5},                                      # Q151: Rootstomp only
    {"type": "v6_at", "x": 3260, "y": Y, "flag": "at_far", "r": 90, "say": "l6a_say_across"},
    # ---------------------------------------------------------------- S3 the damp cave
    {"type": "v6_say", "x": 3420, "y": Y, "key": "l6a_say_cave", "r": 80},
    {"type": "v6_dark", "x": 3500, "y": Y, "x0": 3500, "x1": 4520, "y0": 380, "y1": 1060, "feather": 220, "on": 1.5, "every": 6.0,
     "lit_by": "roof_s3g", "trail": [[3700, 940], [3900, 920], [4100, 950], [4300, 900]]},
    {"type": "v6_soil", "id": "s3g", "x": 3700, "y": Y, "soil": "glow", "needs": ["pouch_out"], "roof_h": 230},
    {"type": "v6_say", "x": 3640, "y": Y, "key": "l6a_say_glow", "r": 100},
    {"type": "v6_spork", "x": 3960, "y": Y, "range": 180},
    {"type": "v6_piece", "id": "P6", "spots": [[3840, Y], [4080, Y], [4200, Y]]},
    {"type": "v6_say", "x": 4260, "y": Y, "key": "l6a_say_crack", "r": 80},
    {"type": "v6_task", "x": 4330, "y": Y, "who": "pilo", "companion": "pilo_elder", "form": 1, "flag": "crack_open", "look": "latch",
     "hold": 1.0, "power": "small", "say": "l6a_say_crack_open", "tag": "l6a_tag_crack"},
    {"type": "v6_gate", "x": 4420, "y": Y, "h": 800, "draw_h": 420, "needs": ["crack_open"], "why": "l6a_why_crack"},
    {"type": "pickup", "kind": "heart", "x": 4520, "y": Y - 20},                                 # main path: the one heart
    # ---------------------------------------------------------------- S4 the crowns (and the spores below)
    {"type": "v6_say", "x": 4620, "y": Y, "key": "l6a_say_crowns", "r": 80},
    {"type": "v6_soil", "id": "s4a", "x": 4700, "y": Y, "soil": "dry", "needs": ["pouch_out"]},
    # Q155: the third change: a root net shuts the foot of the vine to the crown; elder Pilo SMALL slips through and lets
    # the vine down, then elder Verdlin grows a mushroom roof over it against the spore cloud (two changes in one job).
    {"type": "v6_say", "x": 4900, "y": A_Y, "key": "l6a_say_net", "r": 120},
    {"type": "v6_task", "x": 4960, "y": A_Y, "who": "pilo", "companion": "pilo_elder", "form": 1, "flag": "vine_down", "look": "latch",
     "hold": 1.0, "power": "small", "say": "l6a_say_vine", "tag": "l6a_tag_net"},
    {"type": "v6_soil", "id": "s4v", "x": 5010, "y": A_Y, "soil": "glow", "by": "verdlin", "on_ledge": True, "needs": ["vine_down"],
     "flag": "vine_roof", "roof_h": 260, "r": 80},
    {"type": "v6_gate", "x": 5070, "y": A_Y, "h": 330, "draw_h": 300, "w": 40, "look": "net", "net": "vine_down",
     "needs": ["vine_down", "vine_roof"], "why": "l6a_why_net", "why_r": 90},
    {"type": "v6_vine_drop", "x": 5120, "y": A_Y, "y0": TOP, "y1": A_Y, "needs": ["vine_down"], "exit_dir": 1},
    # the floor way past here is grown shut by roots: the way on is over the crown; they fall away behind him
    {"type": "v6_gate", "x": 5520, "y": Y, "h": Y - TOP - 40, "draw_h": Y - TOP - 40, "w": 60, "look": "roots",
     "needs": ["crown_across"], "why": "l6a_why_roots", "why_r": 300},
    {"type": "v6_at", "x": 5980, "y": Y, "flag": "crown_across", "r": 130},
    {"type": "v6_rings", "x": 5520, "y": TOP, "rings": [[5220, TOP], [5360, TOP], [5500, TOP], [5640, TOP], [5780, TOP]], "pick": 3, "grant": "W6"},
    {"type": "v6_secret", "x": 5880, "y": TOP - 10},                                             # clocket 2
    {"type": "v6_say", "x": 4900, "y": A_Y, "key": "l6a_say_up", "r": 120},
    {"type": "v6_sporefall", "x": 4600, "y": Y, "x0": 4600, "x1": 5950, "every": 5.0, "first": 2.0, "roofs": [[5250, 780, 240]]},
    {"type": "v6_say", "x": 4760, "y": Y, "key": "l6a_say_spores", "r": 90},
    {"type": "v6_soil", "id": "s4g", "x": 5300, "y": Y, "soil": "glow", "needs": ["pouch_out"], "roof_h": 220},
    {"type": "v6_dew_store", "x": 5300, "y": Y, "n": 5},                                         # Q151
    # ---------------------------------------------------------------- S5 the root tunnel (the Burrling's)
    {"type": "v6_say", "x": 5720, "y": Y, "key": "l6a_say_tunnel", "r": 90},
    {"type": "l1_climb", "x": 5690, "y": Y + 20, "y0": Y + 20, "y1": PIT5, "exit_dir": -1},
    {"type": "v6_treasure", "x": 5840, "y": PIT5, "aux": "burrling", "room": 60, "h": 200, "soft": True, "key": "ch01_l6_a_burrling",
     "reward": {"coins": 120, "materials": {"silver": 1}, "skin": "skin_gf_mushroom_cape"}},
    {"type": "v6_secret", "x": 5760, "y": PIT5 - 40},                                               # clocket 3
    # ---------------------------------------------------------------- S6 the arena
    {"type": "v6_say", "x": 6080, "y": Y, "key": "l6a_say_meadow", "r": 80},
    {"type": "v6_arena_gate", "x": 6220, "y": Y, "helpers": ["tamrel", "fenwyl"], "world": "old"},
    {"type": "v6_arena", "x": 6760, "y": Y, "arena": "arena_l6_a", "flag": "boss_free", "after": "l6a_say_after_guardian",
     "rig": "en06_spinroot_murk", "freed": "en06_spinroot_freed", "scale": 0.62, "cap": "#8a6a9a", "materials": {"silver": 1}},
    # ---------------------------------------------------------------- S7 the calm valley
    {"type": "v6_say", "x": 7450, "y": Y, "key": "l6a_say_valley", "r": 100, "needs": ["boss_free"]},
    {"type": "v6_soil", "id": "s7a", "x": 7700, "y": Y, "soil": "dry", "needs": ["pouch_out"]},
    {"type": "v6_task", "x": 7950, "y": Y, "who": "pilo", "companion": "verdlin_elder", "flag": "deed_water", "look": "lamp", "hold": 1.6,
     "r": 120, "needs": ["boss_free"], "say": "l6a_say_deed", "tag": "l6a_tag_deed"},
    {"type": "v6_dew_store", "x": 8150, "y": Y, "n": 5},                                         # Q151
    {"type": "v6_at", "x": 8450, "y": Y, "flag": "l6a_done", "needs": ["boss_free"], "say": "l6a_say_done"},
]

data = {
    "id": "CH01_LV06_A", "chapter_id": 1, "level_id": 6, "era": "old", "hero_id": "grandfather", "companion_id": "pilo_elder",
    "companions": ["pilo_elder", "verdlin_elder"],
    "v6": True, "systems": ["camera", "scarcity", "painted_ground"], "hit_flash": "warm",
    "_note": "TASK_49: built in the V6 format from CH01_L6_PUZZLES_AND_SURVIVAL (L6-A; H7: replaces the pre-V6 file of tools/gen_l6.py). Written by tools/levels/build_ch01_l6_a.py - change it there.",
    "objective": "l6a_goal", "difficulty": 4.0, "duration_target": 110, "bottom": 1900, "stars": [35, 70, 105],
    "cages": [], "key_spots": [], "sections": [], "vines": [], "enemies": [],
    "zones": [[-100000, "envA_old"], [1600, "envB"], [3450, "envD"], [4600, "envE"], [6050, "envA_old"]],
    "ground": ground,
    "soft_steps": [{"x": 6050, "low": PIT5, "high": Y, "w": 260}],          # (the tunnel's east rim: a ragged rock face, no ruled line)
    "party": {"hero": "grandfather", "companion": "pilo_elder", "helper": "tamrel", "posts": [
        {"id": "f1", "helper": "fenwyl", "x": 1360, "y": Y, "line": "l6a_help_f1"},
        {"id": "t1", "helper": "tamrel", "x": 1500, "y": Y, "line": "l6a_help_t1"}]},
    "props": boards + props,
    "rules": [{"all": ["deed_water"], "set": "water_deed_ok", "deed": "mushroom_water"}],
    "goals": [
        {"key": "l6a_goal_pouch", "x": 330, "until": "pouch_out"},
        {"key": "l6a_goal_first", "x": 910, "until": "s1_grown"},
        {"key": "l6a_goal_bridge", "x": 3260, "until": "at_far"},
        {"key": "l6a_goal_crack", "x": 4330, "until": "crack_open"},
        {"key": "l6a_goal_crown", "x": 4960, "until": "crown_across"},
        {"key": "l6a_goal_guardian", "x": 6760, "until": "boss_free"},
        {"key": "l6a_goal_exit", "x": 8450, "until": "l6a_done"}],
    "resume_flags": [{"flag": "pouch_out", "x": 1200}, {"flag": "at_far", "x": 3260}, {"flag": "crack_open", "x": 4500},
                     {"flag": "crown_across", "x": 6050},
                     {"flag": "boss_free", "x": 7000}],
    "checkpoints": [[100, Y - 20], [1300, Y - 20], [3300, Y - 20], [4500, Y - 20], [6050, Y - 20], [7300, Y - 20]],
    "exit": [8600, Y],
    "bounds": [-350, 8900],
    "camera_look": [[1700, 3100, 170], [4700, 5900, -140]],
    "dew_paths": [[[[100, 940], [500, 940]], 70],
                  [[[760, 900], [1060, 900]], 75],                                              # S1 over the first cap
                  [[[1800, 940], [3100, 940]], 130],                                            # S2 over the bridge
                  [[[2000, 1290], [2900, 1290]], 180],                                          # the meadow below: little
                  [[[3600, 940], [4200, 940]], 120],                                            # S3
                  [[[4820, 580], [5040, 580]], 55], [[[5180, 240], [5860, 240]], 55],           # S4 the crowns: much
                  [[[4750, 940], [5500, 940]], 150],
                  [[[7100, 940], [7500, 940]], 80], [[[8000, 940], [8400, 940]], 80]],
    "cloak": True,
    "shots": [[x, y] for (a, b, y) in [(-200, 3000, 940), (1900, 2700, 1290), (3400, 6000, 940), (4800, 5100, 580),
                                        (5200, 5900, 240), (6200, 8600, 940)]
              for x in range(a, b + 1, 400)],
}

json.dump(data, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("wrote", OUT, len(data["props"]), "props")
