#!/usr/bin/env python3
"""TASK_50 part B: writes data/levels/ch01_l7_b.json (with A's deed memory_bell: one echo wave fewer, the bell of memory
hangs in the room) and ch01_l7_b_nodeed.json, replacing the pre-V6 files of tools/gen_l7.py, from the contract
docs/narrative/CH01_L7_PUZZLES_AND_SURVIVAL.md (L7-B «لالایی», Arsam + Pilo ✦ Verdlin + Quorin + Dravo; no boss).
Run after any change:  python3 tools/levels/build_ch01_l7_b.py

The same place as L7-A, one age later («بابابزرگ اینجا بوده»):
  S1 lower, x 1500..2700   the silent garden: the first note (Q6) brings its colours back and opens the way up
  S2 hub, x 1600..3600     the memory room: with W7 the grandfather's lantern shows the order of the three notes
  S3 west, x 200..1600     the crystal cave: Pilo's spark wakes the singing crystals; platforms in their light; note SPARK
  S4 top, y 860..1200      the upper garden: Verdlin grows a platform, spore haze; he blooms the big flower; note GROW
  S5 east, x 3600..5000    the bell tower over the channel: the lever, Q7 under water, the far bell for an arrow; note ARROW
  S6 hub                   the lullaby while three echo waves come (two with the deed)
  S7 lower, x 2800..3900   the lit garden: the silver memory, the way out
PLACEHOLDER level (no final art): docs/art_prompts/CH01_L7_ASSETS_NEEDED.md."""
import json, os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels")

HY = 2000        # the hall
GY = 2900        # the silent garden / the lit garden under it
PIT = HY + 300   # the hollow of the crystal cave
BED = HY + 320   # the channel's bed
WATER = HY + 30
AY1 = 1200       # the upper garden
AY2 = 860
BAL = 1640       # the bell balcony (only the folding golden hooks reach it)


def ledge(x0, x1, y, **kw):
    return dict({"type": "walkway", "x0": x0, "x1": x1, "x": x0, "y": y}, **kw)


def build(deed):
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
        ledge(2570, 2720, HY),
        ledge(2140, 2840, AY1, stalk=HY - 420),
        ledge(2990, 3660, AY2, stalk=AY1 + 100),
        ledge(4610, 4900, BAL, stalk=HY),
    ]
    waves = [{"n": 4, "sides": [-1], "speed": 90, "free": 1.4, "slow": 0.55, "drain": 0.012},
             {"n": 6, "sides": [-1, 1], "speed": 110, "free": 1.4, "slow": 0.55, "drain": 0.02},
             {"n": 6, "sides": [-1, 1, 0], "speed": 135, "free": 1.6, "slow": 0.6, "drain": 0.03, "flank": 1, "shrink": 1.15}]
    if deed:                       # A's memory bell: one wave fewer
        waves = [waves[0], waves[2]]

    props = [
        {"type": "v6_night", "x": 0, "y": HY, "x0": -500, "x1": 5600, "y0": 0, "y1": 2600, "needs": ["at_hall"], "until": "waves_done",
         "burn": 90, "pour": False, "gauge": "#9ad3e6"},
        # ---------------------------------------------------------------- S1 the silent garden
        {"type": "v6_at", "x": 1520, "y": GY, "flag": "at_start", "say": "l7b_say_start", "r": 160, "pan": [2400, 2700], "pan_secs": 2.5, "intro": True},
        {"type": "v6_bloom", "kind": "flowers", "x": 1900, "y": GY, "w": 520, "needs": ["notes_awake"]},
        {"type": "v6_bloom", "kind": "flowers", "x": 2560, "y": GY, "w": 300, "needs": ["notes_awake"]},
        {"type": "v6_task", "x": 2160, "y": GY, "who": "hero", "flag": "notes_awake", "look": "lamp", "hold": 1.2, "pieces": ["Q6"],
         "say": "l7b_say_first_note", "tag": "l7b_tag_note"},
        {"type": "v6_trace", "x": 2300, "y": GY, "need": ["Q6"]},
        {"type": "v6_gate", "x": 2380, "y": GY, "h": 600, "draw_h": 420, "w": 50, "look": "roots", "needs": ["notes_awake"], "why": "l7b_why_silent"},
        {"type": "l1_climb", "x": 2640, "y": HY - 170, "y0": HY - 170, "y1": GY, "exit_dir": 1},
        # ---------------------------------------------------------------- S2 the memory room (the hub)
        {"type": "v6_at", "x": 2760, "y": HY, "flag": "at_hall", "say": "l7b_say_hall", "r": 140, "pan": [2600, 1650], "pan_secs": 2.2},
        {"type": "v6_ember", "x": 2790, "y": HY, "r": 230, "wave_r": 165, "refill": True, "wave_refill": 0.0},
        {"type": "v6_lullaby", "x": 2760, "y": HY, "stones": {"spark": 2260, "grow": 2500, "arrow": 3080}, "tablet": 2900,
         "needs": ["notes_all"], "set": "lullaby_done", "box": "music_box", "box_note": "spark", "window": 14.0, "memory_secs": 9.0,
         **({"encore": {"needs": ["bell_rung"], "set": "encore_done", "verses": 3}} if deed else {})},
        {"type": "v6_task", "x": 2900, "y": HY, "who": "hero", "flag": "order_read", "look": "lamp", "hold": 3.0, "needs": ["at_hall"], "r": 60,
         "say": "l7b_say_read", "tag": "l7b_tag_read"},
        {"type": "v6_oil", "x": 2380, "y": HY, "spark": True},                                          # main path light 1
        {"type": "pickup", "kind": "heart", "x": 2980, "y": HY - 20},                                    # main path: the one heart
        {"type": "pickup", "kind": "arrows", "x": 3180, "y": HY},                                        # main path: the one pack
        # the lights of the waves: Quorin winks, Dravo builds a tower of light; Dravo's music box (the helper way of the song)
        {"type": "v6_task", "x": 1900, "y": HY, "who": "quorin", "flag": "blink", "look": "lamp", "hold": 1.0, "needs": ["notes_all"], "r": 140,
         "say": "l7b_say_blink", "tag": "l7b_tag_blink"},
        {"type": "v6_ember", "x": 1900, "y": HY, "r": 250, "needs": ["blink"], "blink": [4.0, 1.0]},
        {"type": "v6_task", "x": 3400, "y": HY, "who": "dravo", "flag": "tower", "look": "beam", "hold": 1.4, "needs": ["notes_all"], "r": 120,
         "say": "l7b_say_tower", "tag": "l7b_tag_tower"},
        {"type": "v6_ember", "x": 3440, "y": HY, "r": 240, "needs": ["tower"], "refill": True},
        {"type": "v6_task", "x": 3160, "y": HY, "who": "dravo", "flag": "music_box", "look": "beam", "hold": 1.4, "needs": ["notes_all"], "r": 70,
         "say": "l7b_say_box", "tag": "l7b_tag_box"},
        {"type": "v6_waves", "x": 2600, "y": HY, "x0": 1750, "x1": 3650, "start0": 1900, "start1": 3500, "flag": "waves_done",
         "needs": ["notes_all"], "secs": 30, "rest": 10, "prep": 8, "braziers": ["blink", "tower"], "dark_burn": 1.0,
         "say_start": "l7b_say_waves", "say_missing": "l7b_say_no_light", "waves": waves},
        # ---------------------------------------------------------------- S3 west: the crystal cave
        {"type": "v6_say", "x": 1640, "y": HY, "key": "l7b_say_west", "r": 100},
        {"type": "v6_task", "x": 1520, "y": HY, "who": "pilo", "companion": "pilo", "flag": "crystal_lit", "look": "lamp", "hold": 1.0,
         "power": "spark", "r": 80, "say": "l7b_say_crystals", "tag": "l7b_tag_spark"},
        *[{"type": "v6_bloom", "kind": "crystal", "x": x, "y": y, "needs": ["crystal_lit"]}
          for x, y in ((1460, HY), (1150, PIT), (880, PIT))],
        *[{"type": "v6_bloom", "kind": "crystal", "x": x, "y": HY, "needs": ["crystal_deep"]} for x in (560, 300)],
        {"type": "v6_beat", "x": 1200, "y": HY, "x0": 1200, "x1": 1340, "bpm": 66, "pattern": "1110", "drum": True, "lit_only": True, "needs": ["crystal_lit"]},
        {"type": "v6_beat", "x": 980, "y": HY, "x0": 980, "x1": 1140, "bpm": 66, "pattern": "1011", "drum": True, "lit_only": True, "needs": ["crystal_lit"]},
        {"type": "v6_beat", "x": 760, "y": HY, "x0": 760, "x1": 920, "bpm": 66, "pattern": "1101", "drum": True, "lit_only": True, "needs": ["crystal_lit"]},
        {"type": "v6_ember", "x": 1270, "y": HY - 40, "r": 190, "blink": [3.0, 1.5], "phase": 0.0, "needs": ["crystal_lit"]},
        {"type": "v6_ember", "x": 1060, "y": HY - 40, "r": 190, "blink": [3.0, 1.5], "phase": 1.5, "needs": ["crystal_lit"]},
        {"type": "v6_ember", "x": 840, "y": HY - 40, "r": 190, "blink": [3.0, 1.5], "phase": 3.0, "needs": ["crystal_lit"]},
        {"type": "l1_climb", "x": 1372, "y": HY + 20, "y0": HY + 20, "y1": PIT, "exit_dir": 1},
        {"type": "v6_oil", "x": 620, "y": HY, "spark": True},
        {"type": "v6_secret", "x": 520, "y": HY - 120},                                                  # clocket 1
        {"type": "v6_say", "x": 640, "y": HY, "key": "l7b_say_deep", "r": 60, "needs": ["crystal_lit"]},
        {"type": "v6_task", "x": 560, "y": HY, "who": "pilo", "companion": "pilo", "flag": "crystal_deep", "look": "lamp", "hold": 1.2,
         "power": "spark", "needs": ["crystal_lit"], "r": 60, "say": "l7b_say_deep_lit", "tag": "l7b_tag_spark"},
        {"type": "v6_task", "x": 380, "y": HY, "who": "pilo", "companion": "pilo", "flag": "note_spark", "look": "lamp", "hold": 1.2,
         "power": "spark", "needs": ["crystal_deep"], "r": 90, "say": "l7b_say_got_spark", "tag": "l7b_tag_crystal"},
        {"type": "v6_zip", "x": 240, "y": HY, "x1": 1600, "y1": HY},
        # ---------------------------------------------------------------- S4 top: the upper garden (growth + a spring + spores)
        {"type": "v6_say", "x": 2080, "y": HY, "key": "l7b_say_up", "r": 90},
        {"type": "l1_climb", "x": 2100, "y": AY1 - 170, "y0": AY1 - 170, "y1": HY, "exit_dir": 1},
        {"type": "v6_say", "x": 2260, "y": AY1, "key": "l7b_say_spores", "r": 90},
        {"type": "v6_spores", "x": 2500, "y": AY1, "clouds": [[2400, AY1 - 70, 130], [2660, AY1 - 70, 110]]},
        {"type": "v6_soil", "id": "arbor", "x": 2800, "y": AY1, "soil": "wet", "cap_y": 1030, "cap_w": 220, "by": "verdlin", "r": 90,
         "on_ledge": True},
        {"type": "v6_secret", "x": 2700, "y": AY1 - 130},                                                # clocket 2
        {"type": "v6_oil", "x": 3060, "y": AY2, "spark": True},
        {"type": "v6_bloom", "kind": "big_flower", "x": 3520, "y": AY2, "needs": ["note_grow"]},
        {"type": "v6_task", "x": 3460, "y": AY2, "who": "pilo", "companion": "verdlin", "flag": "note_grow", "look": "lamp", "hold": 1.4,
         "r": 80, "say": "l7b_say_got_grow", "tag": "l7b_tag_flower"},
        {"type": "v6_zip", "x": 3610, "y": AY2, "x1": 2980, "y1": HY},
        # ---------------------------------------------------------------- S5 east: the bell tower over the channel
        {"type": "v6_say", "x": 3500, "y": HY, "key": "l7b_say_east", "r": 80},
        {"type": "v6_task", "x": 3620, "y": HY, "who": "hero", "flag": "channel_open", "look": "lever", "hold": 1.2, "r": 80,
         "say": "l7b_say_lever", "tag": "l7b_tag_lever"},
        {"type": "l1_water", "x0": 3700, "x1": 4500, "y": WATER, "floor": BED, "rim": True, "tight": True, "bed_tint": [0.3, 0.55, 0.62]},
        {"type": "l1_climb", "x": 3760, "y": HY + 10, "y0": HY + 10, "y1": BED, "exit_dir": -1},
        {"type": "l1_climb", "x": 4400, "y": HY + 10, "y0": HY + 10, "y1": BED, "exit_dir": 1},
        {"type": "v6_gate", "x": 4090, "y": BED, "h": 322, "draw_h": 300, "w": 34, "look": "roots", "needs": ["channel_open"], "why": "l7b_why_channel"},
        {"type": "l1_fish", "x0": 4130, "x1": 4330, "y": WATER + 110, "speed": 60, "guard": True, "cone_clip": True, "standoff": True, "size": 0.55},
        {"type": "v6_piece", "id": "Q7", "spots": [[4360, BED]]},                                         # the horn note-writer
        {"type": "v6_bloom", "kind": "bells", "x": 5080, "y": HY, "w": 240, "needs": ["note_ranged"]},
        {"type": "v6_target", "x": 5080, "y": HY - 190, "flag": "note_ranged", "say": "l7b_say_got_arrow"},
        {"type": "v6_oil", "x": 4660, "y": HY, "spark": True},
        {"type": "v6_secret", "x": 4800, "y": HY - 110},                                                  # clocket 3
        {"type": "v6_zip", "x": 5200, "y": HY, "x1": 3200, "y1": HY},
        # ---------------------------------------------------------------- optional golden ways (never needed)
        {"type": "v6_helper_zone", "helper": "perin", "x": 2150, "y": AY1, "x0": 900, "x1": 2140, "mouth": 2150,
         "glide": 4.0, "fall": 90.0, "speed": 460.0, "dir": -1.0},
        {"type": "v6_helper_zone", "helper": "perin", "x": 2830, "y": AY1, "x0": 2850, "x1": 4800, "mouth": 2830,
         "glide": 4.0, "fall": 90.0, "speed": 460.0, "dir": 1.0},
        {"type": "v6_helper_zone", "helper": "tasho", "x": 4560, "y": HY, "x0": 4480, "x1": 4960, "mouth": 4560,
         "points": [[4570, 1780], [4590, 1550]], "reach": 330.0},
        {"type": "v6_treasure", "x": 4700, "y": BAL, "aux": "capling", "wall": False, "room": 130, "key": "ch01_l7_b_balcony",
         "reward": {"coins": 150, "materials": {"clock_mote": 1}, "skin": "skin_arsam_silverbow"}},
        # ---------------------------------------------------------------- S7 the lit garden
        {"type": "v6_zip", "x": 1660, "y": HY, "x1": 2920, "y1": GY, "needs": ["song_over"]},
        {"type": "v6_gate", "x": 2820, "y": GY, "h": 600, "draw_h": 380, "w": 50, "look": "roots", "needs": ["song_over"], "why": "l7b_why_wall"},
        {"type": "v6_memory", "x": 3050, "y": GY, "flag": "silver_seen", "needs": ["song_over"], "r": 200, "secs": 8, "scene": "silver"},
        {"type": "v6_dew_store", "x": 3360, "y": GY, "n": 5},
        {"type": "v6_gate", "x": 3460, "y": GY, "h": 500, "needs": ["silver_seen"], "why": "l7b_why_memory"},
        {"type": "v6_at", "x": 3510, "y": GY, "flag": "l7b_done", "needs": ["silver_seen"], "say": "l7b_say_done"},
    ]
    if deed:            # (rule 2: A's deed is SEEN: the bell of memory hangs in the room, with a low board and dew under it)
        boards = boards + [ledge(2020, 2180, HY - 170, stalk=HY)]
        props += [{"type": "v6_bloom", "kind": "keepsake", "x": 2100, "y": HY},
                  # (Q158) after the waves he rings it himself and it gives back the further verses: the removed wave's place
                  {"type": "v6_task", "x": 2100, "y": HY, "who": "hero", "flag": "bell_rung", "look": "lamp", "hold": 1.5,
                   "needs": ["waves_done"], "r": 80, "say": "l7b_say_bell", "tag": "l7b_tag_bell"}]

    dew = [[[[1560, GY - 60], [2100, GY - 60]], 80],                                   # S1: 8 dew
           [[[2440, HY - 60], [3100, HY - 60]], 110],
           [[[480, HY - 80], [640, HY - 80]], 40], [[[780, HY - 70], [1320, HY - 70]], 110],
           [[[2200, AY1 - 60], [2600, AY1 - 60]], 90], [[[3040, AY2 - 60], [3400, AY2 - 60]], 70],
           [[[3800, WATER + 90], [4300, WATER + 90]], 100],
           [[[2900, GY - 60], [3560, GY - 60]], 90]]
    if deed:
        dew += [[[[2040, HY - 220], [2160, HY - 220]], 40]]

    return {
        "id": "CH01_LV07_B", "chapter_id": 1, "level_id": 7, "era": "new", "hero_id": "arsam", "companion_id": "companion_fox",
        "companions": ["companion_fox", "verdlin"],
        "v6": True, "systems": ["camera", "scarcity", "painted_ground"], "cave_fill": False, "deeds": {"memory_bell": True}, "hit_flash": "warm",
        "_note": "TASK_50 part B: built in the V6 format from CH01_L7_PUZZLES_AND_SURVIVAL (L7-B). Written by tools/levels/build_ch01_l7_b.py - change it there. "
                 + ("With the deed memory_bell (one wave fewer)." if deed else "WITHOUT the deed: ch01_l7_b_nodeed."),
        "objective": "l7b_goal", "difficulty": 4.0, "duration_target": 220, "bottom": 3600, "stars": [35, 70, 105],
        "cages": [], "key_spots": [], "sections": [], "vines": [], "enemies": [],
        "zones": [[-100000, "envE"], [1700, "envD"], [3700, "envB"]],
        "ground": ground,
        "party": {"hero": "arsam", "companion": "companion_fox", "helper": "quorin", "posts": [
            {"id": "q1", "helper": "quorin", "x": 1960, "y": HY, "line": "l7b_help_q1"},
            {"id": "d1", "helper": "dravo", "x": 3310, "y": HY, "line": "l7b_help_d1"}]},
        "props": boards + props,
        "rules": [{"all": ["note_spark", "note_grow", "note_ranged"], "set": "notes_all"},
                  {"all": ["waves_done", "lullaby_done"] + (["encore_done"] if deed else []), "set": "song_over"}],
        "hubmap": {"hall": [1600, 3700], "door_flag": "notes_all", "spokes": [
            {"flag": "note_spark", "dir": "left", "area": [-400, 0, 1600, 2400]},
            {"flag": "note_grow", "dir": "up", "area": [1900, 300, 3700, 1300]},
            {"flag": "note_ranged", "dir": "right", "area": [3700, 1400, 5600, 2500]}]},
        "goals": [
            {"key": "l7b_goal_note", "x": 2160, "y": GY, "until": "notes_awake"},
            {"key": "l7b_goal_hall", "x": 2760, "y": HY, "until": "at_hall"},
            {"key": "l7b_goal_spark", "x": 380, "y": HY, "until": "note_spark"},
            {"key": "l7b_goal_grow", "x": 3460, "y": AY2, "until": "note_grow"},
            {"key": "l7b_goal_arrow", "x": 5080, "y": HY, "until": "note_ranged"},
            {"key": "l7b_goal_song", "x": 2500, "y": HY, "until": "lullaby_done"},
            {"key": "l7b_goal_waves", "x": 2790, "y": HY, "until": "waves_done"},
            *([{"key": "l7b_goal_bell", "x": 2100, "y": HY, "until": "bell_rung"},
              {"key": "l7b_goal_encore", "x": 2500, "y": HY, "until": "encore_done"}] if deed else []),
            {"key": "l7b_goal_memory", "x": 3050, "y": GY, "until": "silver_seen"},
            {"key": "l7b_goal_exit", "x": 3620, "y": GY, "until": "l7b_done"}],
        "resume_flags": [{"flag": "notes_awake", "x": 2600}, {"flag": "at_hall", "x": 2760}],
        "checkpoints": [[1520, GY - 20], [2500, GY - 20], [2760, HY - 20]],
        "exit": [3620, GY],
        "bounds": [-350, 5400],
        "dew_paths": dew,
        "cloak": True,
        "shots": [[x, y] for (a, b, y) in [(1500, 3620, GY - 60), (200, 5200, HY - 60), (2200, 2900, AY1 - 60), (3000, 3700, AY2 - 60),
                                            (3800, 4400, WATER + 100)]
                  for x in range(a, b + 1, 400)],
    }


for deed, name in ((True, "ch01_l7_b"), (False, "ch01_l7_b_nodeed")):
    d = build(deed)
    p = os.path.join(OUT, name + ".json")
    json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("wrote", p, len(d["props"]), "props")
