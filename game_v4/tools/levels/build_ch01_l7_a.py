#!/usr/bin/env python3
"""TASK_50 part A: writes data/levels/ch01_l7_a.json (V6 format, replacing the pre-V6 file) from the contract
docs/narrative/CH01_L7_PUZZLES_AND_SURVIVAL.md (L7-A «سه نقش مخفی», grandfather + elder Pilo / elder Verdlin (✦) +
Tamrel + Fenwyl; no boss). Run after any change:  python3 tools/levels/build_ch01_l7_a.py

  S1 lower, x 1500..2700   the garden gate at night: the lantern and bell (role gate), the vine wall (P6's stone opens it
                           at once; without it the old vine is cut by hand), the vine up into the hall
  S2 hub, x 1600..3600     the memory room: three empty role sockets, the ceiling painting (their order), the memory lantern (W7)
  S3 west, x 200..1600     the rhythm garden: platforms that are there only in light, over a hollow; the STRIKE role; zip back
  S4 top, y 560..1200      the growth arbor: a mushroom platform, night wind, elder Verdlin grows the GROW role; the balcony
                           (Capling's treasure); zip back
  S5 east, x 3600..5000    the flowing spring: the lever calms it, Pilo SMALL brings the role from the crack under water; zip back
  S6 hub                   three echo waves (4 / 6 / 8) with braziers
  S7 lower, x 2800..3900   the lit garden: the memory of the first heart, the memory bell (deed), the way out
PLACEHOLDER level (no final art): docs/art_prompts/CH01_L7_ASSETS_NEEDED.md."""
import json, os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels", "ch01_l7_a.json")

HY = 2000        # the hall
GY = 2900        # the gate garden / the lit garden under it
PIT = HY + 300   # the hollow under the rhythm garden
BED = HY + 320   # the spring's bed
WATER = HY + 30
AY1 = 1200       # the arbor
AY2 = 860
BAL = 560        # the balcony: higher than a jump, within a spring mushroom's throw
# the six orders of the three roles (the seed picks one; the ceiling painting shows it)
ORDERS = [["strike", "grow", "small"], ["grow", "small", "strike"], ["small", "strike", "grow"],
          ["strike", "small", "grow"], ["grow", "strike", "small"], ["small", "grow", "strike"]]


def ledge(x0, x1, y, **kw):
    return dict({"type": "walkway", "x0": x0, "x1": x1, "x": x0, "y": y}, **kw)


# the hall floats over the garden: thin slabs; the two hollows are their own floors under the gaps (a steep polyline would
# fold its own collision polygon)
ground = [
    {"pts": [[-400, HY], [700, HY]], "depth": 160},
    {"pts": [[660, PIT], [1440, PIT]], "depth": 140},
    {"pts": [[1400, HY], [2580, HY]], "depth": 160},
    {"pts": [[2700, HY], [3700, HY]], "depth": 160},
    {"pts": [[3660, BED], [4540, BED]], "depth": 140},
    {"pts": [[4500, HY], [5500, HY]], "depth": 160},
    [[900, GY], [4400, GY]],
]
boards = [
    ledge(2570, 2720, HY),                                                   # over the vine's mouth
    ledge(2140, 2840, AY1, stalk=HY - 420),
    ledge(2990, 3660, AY2, stalk=AY1 + 100),
    ledge(3130, 3400, BAL, stalk=AY2),
]

props = [
    # ---------------------------------------------------------------- the dark and the lantern (OB67 night wind)
    {"type": "v6_night", "x": 0, "y": HY, "x0": -500, "x1": 5600, "y0": 0, "y1": 3500, "needs": ["lantern_on"], "until": "waves_done",
     "burn": 90,
     "winds": [{"x0": 2200, "x1": 2800, "y0": 900, "y1": AY1 + 10, "shelters": [[2340, 2430], [2560, 2650]]},
               {"x0": 1750, "x1": 3650, "y0": 1700, "y1": HY + 10, "needs": ["waves_done_2"], "shelters": [[1960, 2060], [3170, 3270]]}]},
    # ---------------------------------------------------------------- S1 the garden gate
    {"type": "v6_at", "x": 1520, "y": GY, "flag": "at_gate", "say": "l7a_say_start", "r": 160, "pan": [2600, 1800], "pan_secs": 2.5, "intro": True},
    {"type": "v6_task", "x": 1700, "y": GY, "who": "hero", "flag": "lantern_on", "look": "lamp", "hold": 0.8, "tool": "lantern_bell",
     "say": "l7a_say_lantern", "tag": "l7a_tag_lantern"},
    {"type": "v6_gate", "x": 1850, "y": GY, "h": 500, "needs": ["lantern_on"], "why": "l7a_why_lantern"},
    {"type": "v6_say", "x": 1960, "y": GY, "key": "l7a_say_oil", "r": 80},
    {"type": "v6_oil", "x": 2040, "y": GY},                                                       # main path oil 1 of 2
    {"type": "v6_task", "x": 2180, "y": GY, "who": "hero", "flag": "garden_open", "look": "crack", "hold": 1.0, "pieces": ["P6"], "r": 60,
     "say": "l7a_say_stone", "tag": "l7a_tag_stone"},
    {"type": "v6_task", "x": 2300, "y": GY, "who": "hero", "flag": "garden_open", "look": "lever", "strike": 6, "needs": ["lantern_on"], "r": 70,
     "say": "l7a_say_cut", "tag": "l7a_tag_cut"},
    {"type": "v6_gate", "x": 2380, "y": GY, "h": 600, "draw_h": 420, "w": 50, "look": "roots", "needs": ["garden_open"], "why": "l7a_why_door"},
    {"type": "l1_climb", "x": 2640, "y": HY - 170, "y0": HY - 170, "y1": GY, "exit_dir": 1},
    # ---------------------------------------------------------------- S2 the memory room (the hub)
    {"type": "v6_at", "x": 2760, "y": HY, "flag": "at_hall", "say": "l7a_say_hall", "r": 140, "pan": [2600, 1650], "pan_secs": 2.2},
    {"type": "v6_ember", "x": 2790, "y": HY, "r": 230, "wave_r": 165, "refill": True, "wave_refill": 0.0},                           # the old ember: always there
    {"type": "v6_painting", "x": 2620, "y": HY - 400, "read": "order_read"},
    {"type": "v6_emblems", "x": 2500, "y": HY, "set": "roles_placed", "orders": ORDERS, "sockets": [
        {"role": "strike", "x": 2250, "y": HY, "has": "has_strike"},
        {"role": "grow", "x": 2470, "y": HY, "has": "has_grow"},
        {"role": "small", "x": 2900, "y": HY, "has": "has_small"}]},
    {"type": "v6_task", "x": 3040, "y": HY, "who": "hero", "flag": "order_read", "look": "lamp", "hold": 3.0, "needs": ["at_hall"], "r": 60,
     "say": "l7a_say_read_hero", "tag": "l7a_tag_read"},
    {"type": "v6_task", "x": 2780, "y": HY, "who": "pilo", "companion": "verdlin_elder", "flag": "order_read", "look": "lamp", "hold": 1.2,
     "r": 60, "needs": ["at_hall"], "say": "l7a_say_read_verdlin", "tag": "l7a_tag_flower"},
    {"type": "v6_task", "x": 3300, "y": HY, "who": "fenwyl", "flag": "order_read", "look": "lamp", "hold": 1.0, "needs": ["at_hall"], "r": 70,
     "say": "l7a_say_read_fenwyl", "tag": "l7a_tag_fenwyl"},
    {"type": "v6_task", "spots": [[2120, HY], [2780, HY], [3160, HY]], "x": 2120, "y": HY, "who": "hero", "flag": "w7_lit", "look": "lamp",
     "hold": 1.4, "pieces": ["P6"], "grant": "W7", "needs": ["lantern_on"], "r": 50, "say": "l7a_say_w7", "tag": "l7a_tag_w7"},
    {"type": "v6_say", "x": 2300, "y": HY, "key": "l7a_say_later", "r": 80, "needs": ["at_hall"]},
    {"type": "v6_oil", "x": 2380, "y": HY},                                                       # main path oil 2 of 2
    # the braziers (the waves): Tamrel builds one, Fenwyl keeps the second lantern, the grandfather lights the third
    {"type": "v6_task", "x": 1900, "y": HY, "who": "tamrel", "flag": "brazier_t", "look": "beam", "hold": 1.4, "needs": ["roles_placed"], "r": 90,
     "say": "l7a_say_brazier", "tag": "l7a_tag_brazier"},
    {"type": "v6_ember", "x": 1820, "y": HY, "r": 240, "needs": ["brazier_t"], "refill": True},
    {"type": "v6_task", "x": 3380, "y": HY, "who": "fenwyl", "flag": "brazier_f", "look": "lamp", "hold": 1.4, "needs": ["roles_placed"], "r": 90,
     "say": "l7a_say_keeper", "tag": "l7a_tag_keeper"},
    {"type": "v6_ember", "x": 3440, "y": HY, "r": 240, "needs": ["brazier_f"], "refill": True},
    {"type": "v6_waves", "x": 2600, "y": HY, "x0": 1750, "x1": 3650, "start0": 1900, "start1": 3500, "flag": "waves_done",
     "needs": ["roles_placed"], "secs": 30, "rest": 10, "prep": 6,
     # Q157: wave 1 teaches; wave 2 from both sides; wave 3 at 160, one that goes round behind, and a lantern 1.3 times smaller
     "braziers": ["brazier_t", "brazier_f"], "dark_burn": 2.0,
     "waves": [{"n": 4, "sides": [-1], "speed": 90, "free": 1.6, "slow": 0.55, "drain": 0.012, "bell_lit": 0.8},
               {"n": 6, "sides": [-1, 1], "speed": 115, "free": 1.6, "slow": 0.55, "drain": 0.025, "bell_lit": 0.8},
               {"n": 8, "sides": [-1, 1, 0], "speed": 160, "free": 2.6, "slow": 0.7, "drain": 0.095, "flank": 1, "shrink": 1.3,
                "group": 2, "bell_cool": 4.0, "bell_lit": 1.8}]},
    # ---------------------------------------------------------------- S3 west: the rhythm garden (OB66)
    {"type": "v6_say", "x": 1560, "y": HY, "key": "l7a_say_west", "r": 100},
    {"type": "v6_beat", "x": 1200, "y": HY, "x0": 1200, "x1": 1340, "bpm": 66, "pattern": "1110", "drum": True, "lit_only": True},
    {"type": "v6_beat", "x": 980, "y": HY, "x0": 980, "x1": 1140, "bpm": 66, "pattern": "1011", "drum": True, "lit_only": True},
    {"type": "v6_beat", "x": 760, "y": HY, "x0": 760, "x1": 920, "bpm": 66, "pattern": "1101", "drum": True, "lit_only": True},
    {"type": "v6_ember", "x": 1270, "y": HY - 40, "r": 190, "blink": [3.0, 1.5], "phase": 0.0},
    {"type": "v6_ember", "x": 1060, "y": HY - 40, "r": 190, "blink": [3.0, 1.5], "phase": 1.5},
    {"type": "v6_ember", "x": 840, "y": HY - 40, "r": 190, "blink": [3.0, 1.5], "phase": 3.0},
    {"type": "l1_climb", "x": 1372, "y": HY + 20, "y0": HY + 20, "y1": PIT, "exit_dir": 1},       # out of the hollow: back east
    {"type": "v6_oil", "x": 620, "y": HY},
    {"type": "v6_secret", "x": 520, "y": HY - 120},                                               # clocket 1
    {"type": "v6_task", "x": 360, "y": HY, "who": "hero", "flag": "has_strike", "look": "crack", "strike": 4, "r": 90,
     "say": "l7a_say_got_strike", "tag": "l7a_tag_strike"},
    {"type": "v6_zip", "x": 240, "y": HY, "x1": 1600, "y1": HY},
    # ---------------------------------------------------------------- S4 top: the growth arbor
    {"type": "v6_say", "x": 2080, "y": HY, "key": "l7a_say_up", "r": 90},
    {"type": "l1_climb", "x": 2100, "y": AY1 - 170, "y0": AY1 - 170, "y1": HY, "exit_dir": 1},
    {"type": "v6_say", "x": 2260, "y": AY1, "key": "l7a_say_wind", "r": 90},
    {"type": "v6_soil", "id": "arbor", "x": 2800, "y": AY1, "soil": "wet", "cap_y": 1030, "cap_w": 220, "needs": ["lantern_on"],
     "r": 60, "on_ledge": True, "tool": "lantern_bell"},
    {"type": "v6_secret", "x": 2700, "y": AY1 - 130},                                             # clocket 2
    {"type": "v6_oil", "x": 3060, "y": AY2},
    {"type": "v6_task", "x": 3480, "y": AY2, "who": "pilo", "companion": "verdlin_elder", "flag": "has_grow", "look": "lamp", "hold": 1.4,
     "r": 80, "say": "l7a_say_got_grow", "tag": "l7a_tag_grow"},
    {"type": "v6_treasure", "x": 3170, "y": BAL, "aux": "capling", "wall": False, "room": 140, "key": "ch01_l7_a_balcony",
     "reward": {"coins": 150, "materials": {"clock_mote": 1}, "skin": "skin_gf_silver_lantern"}},
    {"type": "v6_zip", "x": 3610, "y": AY2, "x1": 2980, "y1": HY},
    # ---------------------------------------------------------------- S5 east: the flowing spring
    {"type": "v6_say", "x": 3500, "y": HY, "key": "l7a_say_east", "r": 80},
    {"type": "v6_task", "x": 3620, "y": HY, "who": "hero", "flag": "spring_calm", "look": "lever", "strike": 3, "r": 90,
     "say": "l7a_say_lever", "tag": "l7a_tag_lever"},
    {"type": "l1_water", "x0": 3700, "x1": 4500, "y": WATER, "floor": BED, "rim": True, "tight": True, "bed_tint": [0.25, 0.65, 0.7]},
    {"type": "l1_climb", "x": 3760, "y": HY + 10, "y0": HY + 10, "y1": BED, "exit_dir": -1},
    {"type": "l1_climb", "x": 4400, "y": HY + 10, "y0": HY + 10, "y1": BED, "exit_dir": 1},
    {"type": "v6_gate", "x": 4090, "y": BED, "h": 322, "draw_h": 300, "w": 34, "look": "roots", "needs": ["spring_calm"], "why": "l7a_why_grate"},
    {"type": "l1_fish", "x0": 4130, "x1": 4330, "y": WATER + 110, "speed": 60, "guard": True, "cone_clip": True, "standoff": True, "size": 0.55},
    {"type": "v6_task", "x": 4390, "y": BED, "who": "pilo", "companion": "pilo_elder", "form": 1, "flag": "has_small", "look": "latch",
     "hold": 1.0, "swim": True, "power": "small", "r": 100, "say": "l7a_say_got_small", "tag": "l7a_tag_small"},
    {"type": "v6_oil", "x": 4640, "y": HY},
    {"type": "pickup", "kind": "heart", "x": 3580, "y": HY - 20},                                 # main path: the one heart (the hub's east end, clear of the waves' ground)
    {"type": "v6_zip", "x": 4900, "y": HY, "x1": 3200, "y1": HY},
    # the piece of the song stone: in one of the three wings
    {"type": "v6_piece", "id": "P7", "spots": [[440, HY], [3300, AY2], [4760, HY]]},
    # ---------------------------------------------------------------- S7 the lit garden
    {"type": "v6_zip", "x": 1660, "y": HY, "x1": 2920, "y1": GY, "needs": ["waves_done"]},
    {"type": "v6_gate", "x": 2820, "y": GY, "h": 600, "draw_h": 380, "w": 50, "look": "roots", "needs": ["waves_done"], "why": "l7a_why_wall"},
    {"type": "v6_memory", "x": 3050, "y": GY, "flag": "memory_seen", "needs": ["waves_done"], "r": 200, "secs": 8},
    {"type": "v6_task", "x": 3260, "y": GY, "who": "hero", "flag": "deed_bell", "look": "lever", "strike": 3, "needs": ["memory_seen"], "r": 90,
     "say": "l7a_say_deed", "tag": "l7a_tag_deed"},
    {"type": "v6_dew_store", "x": 3360, "y": GY, "n": 5},
    {"type": "v6_gate", "x": 3460, "y": GY, "h": 500, "needs": ["memory_seen"], "why": "l7a_why_memory"},
    {"type": "v6_at", "x": 3510, "y": GY, "flag": "l7a_done", "needs": ["memory_seen"], "say": "l7a_say_done"},
]

data = {
    "id": "CH01_LV07_A", "chapter_id": 1, "level_id": 7, "era": "old", "hero_id": "grandfather", "companion_id": "pilo_elder",
    "companions": ["pilo_elder", "verdlin_elder"],
    "v6": True, "systems": ["camera", "scarcity", "painted_ground"], "cave_fill": False, "hit_flash": "warm",
    "_note": "TASK_50: built in the V6 format from CH01_L7_PUZZLES_AND_SURVIVAL (L7-A; replaces the pre-V6 file). Written by tools/levels/build_ch01_l7_a.py - change it there.",
    "objective": "l7a_goal", "difficulty": 4.0, "duration_target": 215, "bottom": 3600, "stars": [35, 70, 105],
    "cages": [], "key_spots": [], "sections": [], "vines": [], "enemies": [],
    "zones": [[-100000, "envE"], [1700, "envD"], [3700, "envB"]],
    "ground": ground,
    "party": {"hero": "grandfather", "companion": "pilo_elder", "helper": "tamrel", "posts": [
        {"id": "f1", "helper": "fenwyl", "x": 3240, "y": HY, "line": "l7a_help_f1"},
        {"id": "t1", "helper": "tamrel", "x": 1940, "y": HY, "line": "l7a_help_t1"}]},
    "props": boards + props,
    "rules": [{"all": ["deed_bell"], "set": "bell_deed_ok", "deed": "memory_bell"}],
    "hubmap": {"hall": [1600, 3700], "door_flag": "roles_placed", "spokes": [
        {"flag": "has_strike", "dir": "left", "area": [-400, 0, 1600, 2400]},
        {"flag": "has_grow", "dir": "up", "area": [1900, 300, 3700, 1300]},
        {"flag": "has_small", "dir": "right", "area": [3700, 1400, 5600, 2500]}]},
    "goals": [
        {"key": "l7a_goal_lantern", "x": 1700, "y": GY, "until": "lantern_on"},
        {"key": "l7a_goal_door", "x": 2300, "y": GY, "until": "garden_open"},
        {"key": "l7a_goal_hall", "x": 2760, "y": HY, "until": "at_hall"},
        {"key": "l7a_goal_strike", "x": 360, "y": HY, "until": "has_strike"},
        {"key": "l7a_goal_grow", "x": 3480, "y": AY2, "until": "has_grow"},
        {"key": "l7a_goal_small", "x": 4390, "y": BED, "until": "has_small"},
        {"key": "l7a_goal_place", "x": 2500, "y": HY, "until": "roles_placed"},
        {"key": "l7a_goal_waves", "x": 2790, "y": HY, "until": "waves_done"},
        {"key": "l7a_goal_memory", "x": 3050, "y": GY, "until": "memory_seen"},
        {"key": "l7a_goal_exit", "x": 3620, "y": GY, "until": "l7a_done"}],
    "resume_flags": [{"flag": "lantern_on", "x": 1900}, {"flag": "garden_open", "x": 2600}, {"flag": "at_hall", "x": 2760}],
    "checkpoints": [[1520, GY - 20], [2500, GY - 20], [2760, HY - 20]],
    "exit": [3620, GY],
    "bounds": [-350, 5300],
    "dew_paths": [[[[1540, GY - 60], [2240, GY - 60]], 100],                        # S1: 8 dew
                  [[[2440, HY - 60], [3100, HY - 60]], 110],
                  [[[480, HY - 80], [640, HY - 80]], 40], [[[780, HY - 70], [1320, HY - 70]], 110],
                  [[[2200, AY1 - 60], [2600, AY1 - 60]], 90], [[[3040, AY2 - 60], [3400, AY2 - 60]], 70],
                  [[[3800, WATER + 90], [4300, WATER + 90]], 100],
                  [[[2900, GY - 60], [3560, GY - 60]], 90]],
    "cloak": True,
    "shots": [[x, y] for (a, b, y) in [(1500, 3620, GY - 60), (200, 5000, HY - 60), (2200, 2900, AY1 - 60), (3000, 3700, AY2 - 60),
                                        (3800, 4400, WATER + 100)]
              for x in range(a, b + 1, 400)],
}

json.dump(data, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("wrote", OUT, len(data["props"]), "props")
