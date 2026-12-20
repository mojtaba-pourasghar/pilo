#!/usr/bin/env python3
"""TASK_47 part A: writes data/levels/ch01_l4_a.json (V6 format, replacing the pre-V6 file: H7) from the contract
docs/narrative/CH01_L4_PUZZLES_AND_SURVIVAL.md (L4-A «تونل ریشه‌ها», the grandfather + the elder cub + Tamrel + Fenwyl).
Run it after any change:  python3 tools/levels/build_ch01_l4_a.py

A HUB in side view (the hall in the middle, a loop out of each of its three mouths; each loop ends in a one-way shortcut back):
  S1  x -700..1000 on a shelf (y 1000): the green tunnel, Fenwyl sings, the rhythm-platform lesson over a shallow dip (no harm)
  S2  x 1250..2990 (y 1700): the central hall - four carved trunks, the heart-root door (east), the three mouths
  S3  west, same level (x -700..1300 under S1): pulsing roots on two beats over the lower root (fall = half a heart), Tamrel's
      plank on the beatless root, rhythm 1 at the end; shortcut: the hanging-root slide back east to the hall
  S4  deep, under the hall (y 2500): the dark and the light worms, the root beetle, the elder cub SMALL through the root hole,
      the main-root room (W4 with P3), rhythm 2; shortcut: up the root steps through the hall floor (west end)
  S5  up, over the hall (y 800): the vine chimney, falling seed pods, the sleeping stump guard (cloak / bush / under it), P4,
      rhythm 3 at the west end; shortcut: drop back into the hall
  S6  behind the heart door (x 3000..4300): the arena «میدان ریشه» (Rootstomp)
  S7  x 4300..5400: the exit grove; the fifth trunk (the optional deed)
  secret: the flooded tunnel under the deep tunnel (dive hole at its east end): Q145, ~1150 px against a current with no air: only
      Kimar's dive (bought or the free trial here; his paddle also breaks the current) or Brinelet's air reaches the chest; the air
      pocket half way lies under a root grate that opens only for Kimar or Brinelet; the rescue bubble stays
PLACEHOLDER level (no final art): docs/art_prompts/CH01_L4_ASSETS_NEEDED.md."""
import json, os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels", "ch01_l4_a.json")

S1Y = 1000      # the green tunnel's shelf
HALL = 1700     # the hall, the west tunnel, the arena and the grove
DEEP = 2500     # the deep tunnel's floor
UP = 800        # the upper tunnel's shelf
LANE = 3050     # the flooded tunnel's bed
CURRENT = -40   # Q145: a slow flow east (px/s) out of the tunnel ...
DRAG = 0.6      # ... that takes 60 % of each stroke west toward the chest (Kimar's paddle breaks it)


def ledge(x0, x1, y):
    return {"type": "walkway", "x0": x0, "x1": x1, "x": x0, "y": y}


ground = [
    # the bed of the flooded tunnel, then the wall up to the arena and the grove
    # (Q145: closed west of x 1240 - the bed meets the west tunnel's underside; a hollow at 2160..2340 holds the air pocket)
    [[-1500, 2460], [1200, 2460], [1240, 2650], [1500, 2650], [1640, LANE], [2070, LANE], [2170, 3230], [2330, 3230], [2430, LANE],
     [2900, LANE], [2935, 2900], [2955, 1760], [2990, HALL], [5700, HALL]],
    # the west tunnel's floor (its underside is the flooded tunnel's roof); the pit of the lower root in it
    {"pts": [[-1500, HALL], [300, HALL], [330, 1880], [350, 1900], [740, 1900], [760, 1880], [790, HALL], [1300, HALL]], "depth": 750},
    # S1: the green tunnel's shelf with its shallow dip (the lesson: falling here does no harm)
    {"pts": [[-1500, S1Y], [300, S1Y], [340, 1140], [720, 1140], [760, S1Y], [1000, S1Y]], "depth": 120},
    # the hall floor, with the deep tunnel's two holes (the drop in at 2310..2430, the root steps out at 1450..1560)
    {"pts": [[1250, HALL], [1450, HALL]], "depth": 100},
    {"pts": [[1560, HALL], [2310, HALL]], "depth": 100},
    {"pts": [[2430, HALL], [2990, HALL]], "depth": 100},
    # the deep tunnel's floor with its shallow pit, and the dive hole (2760..2900) into the flooded tunnel
    {"pts": [[1250, DEEP], [2000, DEEP], [2030, 2590], [2170, 2590], [2200, DEEP], [2740, DEEP]], "depth": 140},
    {"pts": [[2910, DEEP], [2990, DEEP]], "depth": 140},
    # the upper tunnel's shelf over the hall, with the vine chimney's gap (2560..2660); its west end is open (the drop back)
    {"pts": [[1420, UP], [2560, UP]], "depth": 120},
    {"pts": [[2660, UP], [2990, UP]], "depth": 120},
]

boards = [
    ledge(690, 770, 1800),            # S3: the step out of the lower root's pit
    # S4 -> hall: the root steps up through the hall floor (one way in practice: from the hall they are only a floor)
    ledge(1440, 1570, 2300), ledge(1440, 1570, 2100), ledge(1440, 1570, 1900), ledge(1450, 1560, HALL),
    # S5: two side ledges off the vine chimney (the spare wedge and rope)
    ledge(2690, 2790, 1260), ledge(2690, 2790, 1010),
]

BPM = 90
props = [
    # ---------------------------------------------------------------- S1 the green tunnel
    {"type": "v6_say", "x": -500, "y": S1Y, "key": "l4a_say_start", "r": 200},
    {"type": "v6_sound", "x": 1000, "y": 2800, "sound": "underwater_amb_loop", "r": 1200, "db": -12},
    {"type": "v6_say", "x": 200, "y": S1Y, "key": "l4a_say_beat", "r": 160},
    {"type": "v6_beat", "x": 340, "y": S1Y, "x0": 340, "x1": 520, "bpm": BPM, "pattern": "10", "drum": True},
    {"type": "v6_beat", "x": 540, "y": S1Y, "x0": 540, "x1": 720, "bpm": BPM, "pattern": "01", "drum": True},
    # ---------------------------------------------------------------- S2 the central hall
    {"type": "v6_at", "x": 1380, "y": HALL, "flag": "at_hall", "say": "l4a_say_hall", "r": 100, "pan": [2000, 1400], "pan_secs": 2.0},
    {"type": "v6_task", "x": 1660, "y": HALL, "who": "hero", "flag": "hammer_out", "look": "hook", "hold": 0.6, "tool": "rhythm_hammer",
     "say": "l4a_say_hammer", "tag": "l4a_tag_hammer"},
    {"type": "v6_drums", "x": 1750, "y": HALL, "trunks": [1760, 1910, 2060, 2210], "tool": "rhythm_hammer", "puzzle": True,
     # the three rhythms, three seeded sets each (الف / ب / ج); notes 0 low, 1 mid, 2 high, 3 dry
     "sets": [[[0, 1, 2], [2, 0, 1, 3], [1, 3, 0]],
              [[3, 1, 0, 2], [0, 2, 2, 1], [2, 3, 1, 0]],
              [[1, 0, 3, 2, 0], [0, 3, 1, 2, 3], [2, 1, 0, 3, 1]]],
     "seen": ["rh1", "rh2", "rh3"], "set": "rhythms_ok", "read": "drums_read", "echo": "drums_echo", "beetle": [1600, HALL],
     "solutions": [
         {"id": "fenwyl", "role": "read", "who": "fenwyl", "flag": "drums_read", "difficulty": 1, "note": "Fenwyl reads the carvings: the next trunk glows"},
         {"id": "echo", "role": "listen", "who": "hero", "flag": "drums_echo", "difficulty": 2, "note": "without Fenwyl: the grandfather listens; the next trunk answers for 0.7 s every 2.4 s"}]},
    {"type": "v6_task", "x": 1690, "y": HALL, "who": "fenwyl", "flag": "drums_read", "look": "lamp", "hold": 1.5, "r": 120,
     "say": "l4a_say_read", "tag": "l4a_tag_read"},
    {"type": "v6_task", "x": 2120, "y": HALL, "who": "hero", "flag": "drums_echo", "look": "lamp", "hold": 2.0, "r": 60,
     "say": "l4a_say_listen", "tag": "l4a_tag_listen"},
    {"type": "pickup", "kind": "heart", "x": 2520, "y": HALL - 20},
    {"type": "v6_gate", "x": 2940, "y": HALL, "needs": ["rhythms_ok"], "why": "l4a_why_door"},
    # ---------------------------------------------------------------- S3 west: the pulsing roots
    {"type": "v6_say", "x": 1150, "y": HALL, "key": "l4a_say_west", "r": 120},
    {"type": "v6_beat", "x": 630, "y": HALL, "x0": 630, "x1": 800, "bpm": BPM, "pattern": "1100", "drum": True, "wedge": "s3_wedged"},
    {"type": "v6_beat", "x": 450, "y": HALL, "x0": 450, "x1": 620, "bpm": BPM, "pattern": "0110", "drum": True},
    {"type": "v6_solid", "x0": 290, "x1": 450, "x": 290, "y": HALL, "needs": ["s3_plank"]},
    {"type": "v6_task", "x": 860, "y": HALL, "who": "tamrel", "flag": "s3_plank", "look": "beam", "hold": 1.6, "say": "l4a_say_plank", "tag": "l4a_tag_plank"},
    {"type": "v6_task", "x": 810, "y": HALL, "who": "hero", "flag": "s3_wedged", "look": "wedge", "hold": 1.0, "supply": "wedge", "r": 40,
     "tag": "l4a_tag_wedge", "say": "l4a_say_wedged"},
    {"type": "pit_hurt", "x0": 360, "x1": 680, "y": 1900, "halves": 1, "bed": "#24191a", "tint": "#b8a8a4"},
    {"type": "v6_say", "x": 900, "y": HALL, "key": "l4a_say_pit", "r": 100},
    {"type": "v6_carving", "x": -150, "y": HALL, "flag": "rh1", "set_i": 0, "say": "l4a_say_carving_1"},
    {"type": "v6_secret", "x": -40, "y": HALL - 10},
    {"type": "v6_zip", "x": -60, "y": HALL, "x1": 1240, "y1": HALL},
    # ---------------------------------------------------------------- S4 deep: the light worms
    {"type": "v6_dark", "x": 1300, "y": 1800, "x0": 1300, "x1": 2940, "y0": 1800, "y1": 2620, "on": 2.0, "every": 6.0,
     "trail": [[2380, 2470], [2250, 2470], [2130, 2560], [2060, 2560], [1960, 2470], [1840, 2470], [1700, 2470], [1560, 2470], [1420, 2470]]},
    {"type": "v6_say", "x": 2400, "y": DEEP, "key": "l4a_say_dark", "r": 120},
    {"type": "v6_beetle", "x": 2150, "y": DEEP, "x0": 1960, "x1": 2700},
    {"type": "v6_gate", "x": 1900, "y": DEEP, "h": 300, "draw_h": 320, "needs": ["s4_hole"], "why": "l4a_why_hole"},
    {"type": "v6_task", "x": 1960, "y": DEEP, "who": "pilo", "flag": "s4_hole", "look": "latch", "hold": 1.4, "power": "small", "say": "l4a_say_hole"},
    {"type": "v6_task", "x": 1620, "y": DEEP, "who": "hero", "flag": "w4_marks", "look": "crack", "strike": 3, "pieces": ["P3"], "grant": "W4",
     "tool": "rhythm_hammer", "spots": [[1520, DEEP], [1640, DEEP], [1760, DEEP]], "say": "l4a_say_w4_done", "tag": "l4a_say_w4"},
    {"type": "v6_carving", "x": 1360, "y": DEEP, "flag": "rh2", "set_i": 1, "say": "l4a_say_carving_2"},
    {"type": "v6_secret", "x": 1700, "y": DEEP - 10},
    {"type": "pickup", "kind": "heart", "x": 2950, "y": DEEP - 30},             # side: over the dive hole, at the far wall
    {"type": "l1_sidemark", "x": 2740, "y": DEEP + 5},
    # ---------------------------------------------------------------- the secret: the flooded tunnel (Kimar / Brinelet)
    {"type": "v6_say", "x": 2830, "y": DEEP, "key": "l4a_say_flooded", "r": 120},
    {"type": "l1_water", "x0": 1450, "x1": 2930, "y": 2635, "tight": True, "floor": 3235, "bed_tint": [0.3, 0.45, 0.4]},
    {"type": "v6_helper_zone", "helper": "kimar", "x": 1450, "y": 2635, "x0": 1450, "x1": 2930, "mouth": 2830, "dive": 12.0, "current": CURRENT, "drag": DRAG, "rescue_empty": True},
    # the air pocket half way, in the hollow under a root grate that opens only for Kimar or Brinelet (Q145)
    {"type": "l1_airpocket", "x": 2250, "y": 3400, "w": 170},
    {"type": "v6_grate", "x": 2080, "y": 3046, "x0": 2080, "x1": 2420, "h": 26, "opens": ["kimar", "brinelet"]},
    # rule 26: the chest under water has a living guard (a small fish that patrols the last stretch; dodge it under its turn)
    {"type": "l1_fish", "x0": 1680, "x1": 2060, "y": 2880, "speed": 70, "guard": True, "cone_clip": True, "standoff": True, "size": 0.6},
    {"type": "v6_treasure", "x": 1720, "y": LANE, "aux": "brinelet", "wall": False, "room": 160, "key": "ch01_l4_a_flooded",
     "reward": {"coins": 80, "materials": {"iron": 2}, "skin": "skin_gf_carved_hammer"}},
    # ---------------------------------------------------------------- S5 up: the vine chimney
    {"type": "v6_say", "x": 2610, "y": HALL, "key": "l4a_say_chimney", "r": 120},
    {"type": "l1_climb", "x": 2610, "y": 820, "y0": 820, "y1": HALL, "exit_dir": -1},
    {"type": "pickup", "kind": "wedge", "x": 2750, "y": 1250},
    {"type": "pickup", "kind": "rope", "x": 2750, "y": 1000},
    {"type": "v6_pods", "x": 2100, "y": UP, "top": 470, "pods": [2460, 2330, 2200, 2070], "every": 4.0, "shake": 0.8,
     "shelters": [[2380, 2440], [2250, 2310], [2120, 2180]]},
    {"type": "v6_say", "x": 2500, "y": UP, "key": "l4a_say_pods", "r": 100},
    {"type": "v6_say", "x": 2000, "y": UP, "key": "l4a_say_guard", "r": 140},
    {"type": "l1_bush", "x": 2120, "y": UP, "art": "bush_a", "h": 230},
    {"type": "v6_stump", "x": 1780, "y": UP, "range": 520, "turn": 3.0, "back": [2560, HALL]},
    {"type": "v6_piece", "id": "P4", "spots": [[1600, UP], [1950, UP], [2480, UP]]},
    {"type": "v6_carving", "x": 1470, "y": UP, "flag": "rh3", "set_i": 2, "say": "l4a_say_carving_3"},
    {"type": "v6_secret", "x": 2740, "y": 1000},
    # ---------------------------------------------------------------- S6 the arena «میدان ریشه»
    {"type": "v6_say", "x": 3100, "y": HALL, "key": "l4a_say_guardian", "r": 140, "needs": ["rhythms_ok"]},
    {"type": "v6_arena", "x": 3650, "y": HALL, "arena": "arena_l4_a", "flag": "boss_free", "needs": ["rhythms_ok"], "after": "l4a_say_after_guardian",
     "rig": "en06_spinroot_murk", "freed": "en06_spinroot_freed", "scale": 0.6},
    # ---------------------------------------------------------------- S7 the exit grove
    {"type": "v6_task", "x": 4700, "y": HALL, "who": "hero", "flag": "deed_rhythm", "look": "lever", "strike": 12, "tool": "rhythm_hammer",
     "say": "l4a_say_deed", "tag": "l4a_tag_deed"},
    {"type": "v6_at", "x": 5200, "y": HALL, "flag": "gate_seen", "needs": ["boss_free"], "say": "l4a_say_done"},
]

data = {
    "id": "CH01_L4_A", "chapter_id": 1, "level_id": 4, "era": "old", "hero_id": "grandfather", "companion_id": "pilo_elder",
    "v6": True, "systems": ["camera", "scarcity", "painted_ground"], "hit_flash": "warm",
    "_note": "TASK_47: rebuilt in the V6 format from CH01_L4_PUZZLES_AND_SURVIVAL (H7). Written by tools/levels/build_ch01_l4_a.py - change it there.",
    "objective": "l4a_goal", "difficulty": 3.5, "duration_target": 100, "bottom": 3300, "stars": [35, 70, 100],
    "cages": [], "key_spots": [], "sections": [], "vines": [],
    "enemies": [["murkling_blue", 1000, 1690, 140], ["murkling_blue", 2300, 790, 90]],
    "zones": [[-100000, "envA_old"], [1100, "envB"], [3000, "envD"], [4300, "envA_old"]],
    "ground": ground,
    "party": {"hero": "grandfather", "companion": "pilo_elder", "helper": "tamrel", "posts": [
        {"id": "f1", "helper": "fenwyl", "x": -260, "y": S1Y, "line": "l4a_help_f1"},
        {"id": "t1", "helper": "tamrel", "x": 940, "y": HALL, "line": "l4a_help_t1"},
        {"id": "f2", "helper": "fenwyl", "x": 1640, "y": HALL, "line": "l4a_help_f2"}]},
    "props": boards + props,
    "rules": [{"all": ["deed_rhythm"], "set": "rhythm_deed_ok", "deed": "root_song"}],
    "hubmap": {"hall": [1250, 2990], "door_flag": "rhythms_ok", "spokes": [
        {"flag": "rh1", "dir": "left", "area": [-800, 1130, 1300, 2000]},
        {"flag": "rh2", "dir": "down", "area": [1300, 1810, 2990, 3300]},
        {"flag": "rh3", "dir": "up", "area": [1300, 0, 2990, 1000]}]},
    "goals": [
        {"key": "l4a_goal_west", "x": -150, "until": "rh1"},
        {"key": "l4a_goal_deep", "x": 2375, "until": "rh2"},
        {"key": "l4a_goal_up", "x": 2610, "until": "rh3"},
        {"key": "l4a_goal_drums", "x": 1980, "until": "rhythms_ok"},
        {"key": "l4a_goal_guardian", "x": 3650, "until": "boss_free"},
        {"key": "l4a_goal_exit", "x": 5300, "until": "gate_seen"}],
    "resume_flags": [{"flag": "at_hall", "x": 1400}, {"flag": "rhythms_ok", "x": 3000}],
    "checkpoints": [[-500, 980], [1400, 1680], [3050, 1680]],
    "exit": [5300, HALL],
    "bounds": [-700, 5500],
    "camera_look": [[-700, 1000, 120]],
    "dew_paths": [[[[-450, 940], [-150, 940]], 70], [[[360, 930], [700, 930]], 70],
                  [[[1400, 1640], [1650, 1640]], 60], [[[-500, 1640], [-250, 1640]], 60],
                  [[[2300, 2440], [2600, 2440]], 60], [[[1700, 740], [2000, 740]], 60], [[[3200, 1640], [3500, 1640]], 80],
                  [[[4400, 1640], [4600, 1640]], 80]],
    "cloak": True,
    # baseline_check's photos (rule 16): every 400 px along each band of the hub, not only one line (same bands as l4a_walk_shots)
    "shots": [[x, y] for (a, b, y) in [(-600, 1000, 940), (-600, 5200, 1640), (1300, 2900, 2440), (1400, 2900, 740), (1500, 2900, 2900)]
              for x in range(a, b + 1, 400)],
}

json.dump(data, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("wrote", OUT, len(boards + props), "props")
