#!/usr/bin/env python3
"""TASK_48 part A: writes data/levels/ch01_l5_a.json (V6 format, replacing the pre-V6 file of tools/gen_l5.py: H7) from the
contract docs/narrative/CH01_L5_PUZZLES_AND_SURVIVAL.md (L5-A «آب تا نهال», the grandfather + the elder cub in form 2 - the
entry card's gift - + Tamrel + Fenwyl). Run it after any change:  python3 tools/levels/build_ch01_l5_a.py

THREE FLOORS (side view; the water runs from the spring at the top down to the sapling at the bottom, always seen, dripping
wherever it is cut):
  S1  x -300..1150, the spring's height (y 800): the camera shows the thirsty sapling far below; the gutter maker (the required
      purchase: without it the job sends to the shop); the lesson: set ONE gutter in its place and turn it with the hammer
  S2  x 1150..2440, the upper floor (y 1000): four gutter places on two rows (three seeded layouts, each >= 2 right ways);
      ⇄ Tamrel puts up the wooden posts first (rule 17); two smoke crows (OB50) knock a placed gutter off (it must be set again;
      the hammer or the elder cub scares them); ⇄ Fenwyl reads the hill (the light trail, 5 s) or trial and error (drips);
      OB53 a thorn root; clocket 1. The three ways down to the middle floor: the vine (hole 1), the rock jumps (hole 2) and the
      water chute (OB52: a slide only while the gutters carry water)
      under the floor: the hollow of the angry beehive (the treasure: only with Zago's honey smoke; his free trial here)
  S3  x 2000..4000, the middle floor (y 1700): the water wheel; ⇄ the elder cub in FORM 2 turns it (its axle lifts the rock in
      the way); three channels: the right one (seeded) fills the cave, a wrong one pours into the smoke pit (OB51) and a
      murkling climbs out; ⇄ Fenwyl's reading lights the right sluice; the main-path heart
  S5  (hidden, over S3, y 1300): the old flower's ledge up the vine by the bee trail; W5: with P4 set the water branch to the
      flower, its pollen is carried down to the sapling; clocket 3; the side heart
  S4  x 4040..5640, the root cave (underground water): swim; the root hatch under the rock is knocked open with the hammer from
      under water (a fish guards it, rule 26); P5 in one of three seeded spots; the air niche (wedge, rope; clocket 2; a blue
      murkling)
  S6  x 5660..6900, the yard «حیاط نهال» (y 2000): the arena helper gate (H8) and the arena of the healthy Burrling (fountain)
  S7  x 6900..8400: the water reaches the sapling; the pollen (W5); ⇄ Tamrel's root fence (the optional deed)
PLACEHOLDER level (no final art): docs/art_prompts/CH01_L5_ASSETS_NEEDED.md."""
import json, os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels", "ch01_l5_a.json")

SPR = 800       # S1 the spring's height
TOP = 1000      # S2 the upper floor (a slab over the beehive hollow from x 1990)
MID = 1700      # S3 the middle floor
LEDGE = 1300    # S5 the old flower's ledge
SURF = 2050     # S4 the cave water's surface
BED = 2550      # its bed
YARD = 2000     # S6 / S7

# the S2 network: 4 x 2 cells, 220 x 180; row 0 is set from the stepping boards, row 1 from the floor
G2X, G2Y, CW, CH = 1320, 750, 220, 180
# three seeded layouts (tools: every one has >= 2 different right ways and starts unsolved; checked again in gutter_check)
LAYOUTS = [
    {"rows": [["F", "S", "=", "A"], ["A", "=", "=", "T"]], "rots": [[1, 1, 0, 2], [3, 0, 0, 0]]},
    {"rows": [["S", "F", "=", "A"], ["#", "A", "=", "T"]], "rots": [[1, 1, 0, 3], [0, 3, 0, 0]]},
    {"rows": [["F", "=", "A", "#"], ["A", "=", "F", "="]], "rots": [[3, 0, 1, 0], [1, 0, 1, 0]]},
]


def ledge(x0, x1, y):
    return {"type": "walkway", "x0": x0, "x1": x1, "x": x0, "y": y}


ground = [
    # the spring's height, the step down to the upper floor, the hollow's west wall down to the middle floor, the middle
    # floor, the cave's west wall down to its bed, the bed, up out of the water onto the yard
    [[-500, SPR], [1100, SPR], [1250, TOP], [1990, TOP], [2000, 1050], [2005, MID], [3990, MID], [4004, 1722], [4016, BED],
     [5440, BED], [5600, 2100], [5660, YARD], [8700, YARD]],
    # the upper floor east of x 1990 is a rock slab over the beehive hollow, with two holes (the vine, the rock jumps)
    {"pts": [[1990, TOP], [2180, TOP]], "depth": 150},
    {"pts": [[2260, TOP], [2320, TOP]], "depth": 150},
    {"pts": [[2400, TOP], [2440, TOP]], "depth": 150},
    # OB52 the water chute from the slab's lip down to the middle floor
    {"pts": [[2440, TOP], [2470, 1012], [2860, 1420], [2900, 1436]], "depth": 40},
    # S5 the old flower's ledge over the channels
    {"pts": [[3300, LEDGE], [3800, LEDGE]], "depth": 100},
    # S4 the cave's roof and the rock the root hatch is under (down into the water)
    # (a mass of rock up to y 900: nothing walks over the cave to the yard)
    {"pts": [[4120, 900], [5200, 900]], "depth": 900},
    {"pts": [[5200, 900], [5420, 900]], "depth": 1300},
]

boards = [
    ledge(1150, 1230, 900),                                          # the step between S1 and S2
    *[ledge(G2X + c * CW - 80, G2X + c * CW + 80, 820) for c in range(4)],   # the stepping boards under the gutters' top row
    # the rock steps down hole 2 (320 + 180 + 200 px)
    ledge(2325, 2395, 1320), ledge(2445, 2525, 1500),               # hole 2: rock steps with head room under the slabs (1150)
    ledge(4300, 4440, 2010),                                         # S4 the air niche over the water
]

props = [
    # ---------------------------------------------------------------- S1 the spring
    {"type": "v6_at", "x": 100, "y": SPR, "flag": "at_spring", "say": "l5a_say_start", "r": 160, "pan": [7600, 1900], "pan_secs": 2.5, "intro": True},
    {"type": "v6_sound", "x": 400, "y": SPR, "sound": "water_flow_loop", "r": 700, "db": -16},
    {"type": "v6_task", "x": 380, "y": SPR, "who": "hero", "flag": "kit_out", "look": "beam", "hold": 0.6, "tool": "gutter_kit",
     "say": "l5a_say_kit", "tag": "l5a_tag_kit"},
    {"type": "v6_gate", "x": 470, "y": SPR, "needs": ["kit_out"], "why": "l5a_why_kit"},
    {"type": "v6_dew_store", "x": -180, "y": SPR, "n": 5},   # Q151: Rootstomp only
    {"type": "v6_dew_store", "x": 2750, "y": MID, "n": 5},   # Q151: Rootstomp only
    {"type": "v6_dew_store", "x": 7950, "y": YARD, "n": 5},   # Q151: Rootstomp only
    {"type": "v6_say", "x": 620, "y": SPR, "key": "l5a_say_lesson", "r": 140, "needs": ["kit_out"]},
    {"type": "v6_gutters", "id": "g1", "x": 600, "y": 720, "w": 220, "h": 180, "spring": True, "place": True, "tool": "gutter_kit",
     "needs": ["kit_out"], "flag": "w1", "say": "l5a_say_w1", "src": [0, 0, "L"], "dst": [2, 0, "R"],
     "layouts": [{"rows": [["=", "S", "="]], "rots": [[0, 1, 0]]}], "pour": [[1150, 720], [1210, 750]]},
    {"type": "v6_gate", "x": 1090, "y": SPR, "needs": ["w1"], "why": "l5a_why_lesson"},
    # ---------------------------------------------------------------- S2 the upper floor
    {"type": "v6_say", "x": 1300, "y": TOP, "key": "l5a_say_hill", "r": 140},
    {"type": "v6_task", "x": 1430, "y": TOP, "who": "tamrel", "flag": "s2_posts", "look": "beam", "hold": 1.6, "needs": ["w1"],
     "say": "l5a_say_posts", "tag": "l5a_tag_posts"},
    {"type": "v6_task", "x": 1650, "y": TOP, "who": "fenwyl", "flag": "g2_read", "look": "lamp", "hold": 1.2, "needs": ["w1"], "r": 110,
     "say": "l5a_say_read", "tag": "l5a_tag_read"},
    {"type": "v6_gutters", "id": "g2", "x": G2X, "y": G2Y, "w": CW, "h": CH, "place": True, "tool": "gutter_kit", "needs": ["w1"],
     "support": "s2_posts", "read": "g2_read", "flag": "w2", "say": "l5a_say_w2", "src": [0, 0, "L"], "dst": [3, 1, "R"],
     "layouts": LAYOUTS, "pour": [[G2X + 3 * CW + 110, G2Y + CH], [2440, G2Y + CH], [2460, TOP - 4]]},
    # OB50 the two smoke crows on low branches of two dead trees between the boards (each goes for a placed gutter of the top
    # row; a hammer blow from the board beside it scares it off for 9 s)
    {"type": "v6_crow", "x": 1650, "y": 650, "net": "g2", "slot": [[1, 0], [0, 0], [2, 0]], "every": 8.0, "first": 6.0, "trunk": True, "root_dx": 0},
    {"type": "v6_crow", "x": 1870, "y": 660, "net": "g2", "slot": [[3, 0], [2, 0], [0, 0]], "every": 9.0, "first": 10.0, "trunk": True, "root_dx": 0},
    {"type": "v6_say", "x": 1700, "y": TOP, "key": "l5a_say_crows", "r": 200, "needs": ["s2_posts"]},
    {"type": "v6_secret", "x": 1980, "y": 810},                         # clocket 1 (on the last stepping board)
    # OB53 a thorn root in a dip of the slab's west end (a red line over it; half a heart)
    {"type": "pit_hurt", "x0": 2040, "x1": 2140, "y": TOP, "halves": 1, "warn": True, "bed": "#24191a", "tint": "#b8a8a4"},   # (Q145: the L1 thorn art has white in its rings: dark bed and tint, as in L4-A)
    # the three ways down
    {"type": "v6_say", "x": 2150, "y": TOP, "key": "l5a_say_down", "r": 160},
    {"type": "l1_climb", "x": 2220, "y": TOP + 20, "y0": TOP + 20, "y1": MID, "exit_dir": -1},
    {"type": "v6_gate", "x": 2452, "y": TOP, "h": 200, "draw_h": 200, "needs": ["w2"], "why": "l5a_why_chute"},
    {"type": "v6_slide", "x": 2440, "y": TOP, "x0": 2440, "x1": 2900, "dir": 1.0, "speed": 680, "needs": ["w2"], "gaps": [], "top_only": True},
    # the beehive hollow under the slab (the treasure: Zago's honey smoke; his free trial at its mouth)
    {"type": "v6_say", "x": 2180, "y": MID, "key": "l5a_say_hive", "r": 140},
    {"type": "v6_helper_zone", "helper": "zago", "x": 2010, "y": MID, "x0": 2010, "x1": 2190, "mouth": 2240, "chest": 2060,
     "calm": 6.0, "sting": 1.2, "key": "ch01_l5_a_hive",
     "reward": {"coins": 100, "materials": {"silver": 1}, "skin": "skin_gf_hive_hat"}},
    # ---------------------------------------------------------------- S3 the middle floor
    {"type": "v6_say", "x": 2700, "y": MID, "key": "l5a_say_wheel", "r": 200},
    {"type": "v6_wheel", "x": 3150, "y": MID, "r": 150, "water": "w2", "flag": "wheel_on"},
    {"type": "v6_task", "x": 3020, "y": MID, "who": "pilo", "flag": "wheel_on", "look": "lever", "hold": 2.0, "form": 2, "power": "heavy",
     "needs": ["w2"], "say": "l5a_say_wheel_on", "tag": "l5a_tag_wheel"},
    {"type": "pickup", "kind": "heart", "x": 3280, "y": MID - 20},     # main path: the one heart
    {"type": "v6_gate", "x": 3400, "y": MID, "h": 300, "draw_h": 300, "needs": ["wheel_on"], "why": "l5a_why_rock"},      # (under the flower ledge)
    {"type": "v6_task", "x": 3460, "y": MID, "who": "fenwyl", "flag": "ch_read", "look": "lamp", "hold": 1.2, "needs": ["wheel_on"], "r": 110,
     "say": "l5a_say_ch_read", "tag": "l5a_tag_read"},
    {"type": "v6_channels", "id": "ch", "x": 3540, "y": MID, "xs": [0, 150, 300], "needs": ["wheel_on"], "flag": "w3", "read": "ch_read",
     "pit": [3930, MID], "say": "l5a_say_w3", "pour": 300},
    {"type": "v6_gate", "x": 3985, "y": MID, "needs": ["w3"], "why": "l5a_why_flap"},
    # ---------------------------------------------------------------- S5 the old flower's ledge (hidden)
    {"type": "l1_sidemark", "x": 3770, "y": MID + 5},
    {"type": "v6_say", "x": 3760, "y": MID, "key": "l5a_say_bees", "r": 90, "needs": ["wheel_on"]},
    {"type": "l1_climb", "x": 3835, "y": LEDGE + 20, "y0": LEDGE + 20, "y1": MID, "exit_dir": -1},
    {"type": "v6_say", "x": 3600, "y": LEDGE, "key": "l5a_say_flower", "r": 160},
    {"type": "v6_flower", "x": 3420, "y": LEDGE, "water": "flower_wet"},
    {"type": "v6_trace", "x": 3700, "y": LEDGE, "need": ["P4"]},
    {"type": "v6_task", "x": 3520, "y": LEDGE, "who": "hero", "flag": "flower_wet", "look": "beam", "hold": 1.4, "pieces": ["P4"],
     "needs": ["wheel_on"], "say": "l5a_say_flower_wet", "tag": "l5a_tag_flower"},
    {"type": "v6_item", "x": 3380, "y": LEDGE, "kind": "pollen", "needs": ["flower_wet"], "say": "l5a_say_pollen"},
    {"type": "v6_secret", "x": 3330, "y": LEDGE - 10},                # clocket 3
    {"type": "pickup", "kind": "heart", "x": 3650, "y": LEDGE - 20},  # side: the flower ledge's heart
    # ---------------------------------------------------------------- S4 the root cave
    {"type": "v6_say", "x": 3990, "y": MID, "key": "l5a_say_cave", "r": 140, "needs": ["w3"]},
    *[{"type": "hang_root", "x": 4120, "y": yy, "h": 520} for yy in (1300, 1800)],
    *[{"type": "hang_root", "x": 5420, "y": yy, "h": 520} for yy in (1500, 2000)],
    {"type": "l1_climb", "x": 4045, "y": MID + 20, "y0": MID + 20, "y1": SURF + 10, "exit_dir": -1},
    {"type": "v6_sound", "x": 4800, "y": 2300, "sound": "underwater_amb_loop", "r": 900, "db": -14},
    {"type": "l1_water", "x0": 4016, "x1": 5615, "y": SURF, "tight": True, "rim": True, "floor": BED + 5, "bed_tint": [0.28, 0.4, 0.38]},
    {"type": "v6_piece", "id": "P5", "spots": [[4450, BED], [4820, BED], [4380, 2010]]},
    {"type": "l1_fish", "x0": 4600, "x1": 5150, "y": 2380, "speed": 70, "guard": True, "cone_clip": True, "standoff": True, "size": 0.6},
    {"type": "pickup", "kind": "wedge", "x": 4330, "y": 1990},        # side: the air niche (wedge, rope, clocket 2)
    {"type": "pickup", "kind": "rope", "x": 4420, "y": 1990},
    {"type": "v6_secret", "x": 4400, "y": 2000},
    {"type": "v6_say", "x": 5150, "y": SURF, "key": "l5a_say_hatch", "r": 160},
    {"type": "v6_task", "x": 5260, "y": BED, "who": "hero", "flag": "hatch_open", "look": "latch", "strike": 3, "r": 120,
     "say": "l5a_say_hatch_open", "tag": "l5a_tag_hatch"},
    {"type": "v6_gate", "x": 5310, "y": BED, "h": 350, "draw_h": 350, "needs": ["hatch_open"], "why": "l5a_why_hatch"},
    # ---------------------------------------------------------------- S6 the yard «حیاط نهال»
    {"type": "v6_say", "x": 5760, "y": YARD, "key": "l5a_say_yard", "r": 140},
    {"type": "v6_arena_gate", "x": 5900, "y": YARD, "helpers": ["tamrel", "fenwyl"], "world": "old"},
    {"type": "v6_arena", "x": 6350, "y": YARD, "arena": "arena_l5_a", "flag": "boss_free", "needs": ["hatch_open"],
     "after": "l5a_say_after_guardian", "rig": "en06_spinroot_murk", "freed": "en06_spinroot_freed", "scale": 0.55,
     "materials": {"iron": 1}},
    # ---------------------------------------------------------------- S7 the watered sapling
    {"type": "v6_sapling", "x": 7600, "y": YARD, "water": "sap_wet", "fence": "deed_fence", "pollen": "pollen_in", "from_x": 6900},
    {"type": "v6_say", "x": 7300, "y": YARD, "key": "l5a_say_sapling", "r": 200, "needs": ["boss_free"]},
    {"type": "v6_task", "x": 7660, "y": YARD, "who": "hero", "flag": "pollen_in", "look": "beam", "hold": 1.0, "carry": "pollen",
     "needs": ["sap_wet"], "grant": "W5", "say": "l5a_say_w5", "tag": "l5a_tag_pollen"},
    {"type": "v6_task", "x": 7430, "y": YARD, "who": "tamrel", "flag": "deed_fence", "look": "beam", "hold": 1.8, "r": 120, "needs": ["sap_wet"],
     "say": "l5a_say_deed", "tag": "l5a_tag_deed"},
    {"type": "v6_at", "x": 8150, "y": YARD, "flag": "l5a_done", "needs": ["boss_free", "sap_wet"], "say": "l5a_say_done"},
]

data = {
    "id": "CH01_LV05_A", "chapter_id": 1, "level_id": 5, "era": "old", "hero_id": "grandfather", "companion_id": "pilo_elder",
    "v6": True, "systems": ["camera", "scarcity", "painted_ground"], "hit_flash": "warm",
    "_note": "TASK_48: rebuilt in the V6 format from CH01_L5_PUZZLES_AND_SURVIVAL (L5-A; H7: replaces the pre-V6 file of tools/gen_l5.py). Written by tools/levels/build_ch01_l5_a.py - change it there.",
    "objective": "l5a_goal", "difficulty": 4.0, "duration_target": 105, "bottom": 2900, "stars": [35, 70, 105],
    "gift": {"companion": "pilo_elder", "stage": 2, "say": "l5a_say_gift"},
    "cages": [], "key_spots": [], "sections": [], "vines": [],
    "enemies": [["murkling_blue", 4370, 2000, 50]],
    "zones": [[-100000, "envA_old"], [2000, "envB"], [4000, "envD"], [5660, "envA_old"]],
    "ground": ground,
    "party": {"hero": "grandfather", "companion": "pilo_elder", "helper": "tamrel", "posts": [
        {"id": "f1", "helper": "fenwyl", "x": 1650, "y": TOP, "line": "l5a_help_f1"},
        {"id": "t1", "helper": "tamrel", "x": 1430, "y": TOP, "line": "l5a_help_t1"},
        {"id": "f2", "helper": "fenwyl", "x": 3450, "y": MID, "line": "l5a_help_f2"},
        {"id": "t2", "helper": "tamrel", "x": 7450, "y": YARD, "line": "l5a_help_t2"}]},
    "props": boards + props,
    "rules": [{"all": ["w3", "hatch_open"], "set": "sap_wet"},
              {"all": ["deed_fence"], "set": "fence_deed_ok", "deed": "root_fence"}],
    "goals": [
        {"key": "l5a_goal_kit", "x": 380, "until": "kit_out"},
        {"key": "l5a_goal_first", "x": 980, "until": "w1"},
        {"key": "l5a_goal_posts", "x": 1430, "until": "s2_posts"},
        {"key": "l5a_goal_gutters", "x": 1650, "until": "w2"},
        {"key": "l5a_goal_wheel", "x": 3020, "until": "wheel_on"},
        {"key": "l5a_goal_channel", "x": 3690, "until": "w3"},
        {"key": "l5a_goal_hatch", "x": 5260, "until": "hatch_open"},
        {"key": "l5a_goal_guardian", "x": 6350, "until": "boss_free"},
        {"key": "l5a_goal_sapling", "x": 7600, "until": "l5a_done"}],
    "resume_flags": [{"flag": "kit_out", "x": 500}, {"flag": "w1", "x": 1200}, {"flag": "s2_posts", "x": 1300},
                     {"flag": "w2", "x": 2500}, {"flag": "wheel_on", "x": 3300}, {"flag": "w3", "x": 4000},
                     {"flag": "hatch_open", "x": 5400}],
    "checkpoints": [[100, SPR - 20], [1300, TOP - 20], [2600, MID - 20], [3500, MID - 20], [5720, YARD - 20], [6950, YARD - 20]],
    "exit": [8250, YARD],
    "bounds": [-300, 8400],
    "camera_look": [[1200, 2450, 120], [4040, 5640, 160]],
    "dew_paths": [[[[-200, 740], [300, 740]], 70], [[[560, 740], [900, 740]], 60],                # S1: 8 dew
                  [[[1250, 940], [1400, 940]], 70], [[[2560, 1640], [2900, 1640]], 70],
                  [[[3550, 1240], [3780, 1240]], 60],                                           # the flower ledge
                  [[[4450, 2100], [5000, 2100]], 90], [[[5800, 1940], [5900, 1940]], 80],
                  [[[6950, 1940], [7400, 1940]], 80], [[[7800, 1940], [8100, 1940]], 80]],
    "cloak": True,
    # baseline_check's photos (rule 16): every 400 px along each floor (and the cave and the ledge)
    "shots": [[x, y] for (a, b, y) in [(-200, 1000, 740), (1200, 2400, 940), (2000, 4000, 1640), (3300, 3800, 1240),
                                        (4000, 5600, 2200), (5600, 8300, 1940)]
              for x in range(a, b + 1, 400)],
}

json.dump(data, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("wrote", OUT, len(boards + props), "props")
