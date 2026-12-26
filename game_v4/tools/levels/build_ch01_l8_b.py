#!/usr/bin/env python3
"""TASK_51 part B: writes data/levels/ch01_l8_b.json (with A's deed song_stone: the lit song stone stands at the lair's mouth
and the arena's first bar is shorter) and ch01_l8_b_nodeed.json, replacing the pre-V6 files, from the contract
docs/narrative/CH01_L8_PUZZLES_AND_SURVIVAL.md (L8-B «Antlerion», Arsam + Pilo ✦ Verdlin + Quorin or Dravo; the arena is
data/arenas/arena_l8_b.json). Run after any change:  python3 tools/levels/build_ch01_l8_b.py

The same slope as L8-A, years later:
  S1 x  -300..1900  the smoky slope down: one dudak, one root beetle, one spork (the chapter's enemies once each); Nimbeak's
                    cloud nest; the note-writer (Q7) shows where the three notes will lie
  S2 x  1900..3600  the broken horn bridges: Verdlin grows the first one, Pilo (form 2) holds the shaking horn of the second;
                    under them a pit with a vine back (never stuck)
  S3 x  3600..4700  the arena gate: the trace of time if W8 is missing (never stuck inside the fight), the helper is picked
                    (H8/H9), then the lair «لانهٔ شاخ‌ها»
  S4 x  4700..5500  the cleansed lair in the morning light; the first heart; out
PLACEHOLDER level (no final art): docs/art_prompts/CH01_L8_ASSETS_NEEDED.md."""
import json, os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels")

LY = 1500          # the slope's foot, the bridges and the lair
PY = 1760
G1 = (2000, 2560)  # the first gap (Verdlin)
G2 = (2960, 3520)  # the second (the shaking horn)


def build(deed):
    ground = [
        {"pts": [[-400, 1300], [200, 1320], [700, 1380], [1150, 1440], [1650, LY], [G1[0], LY]], "depth": 720},
        {"pts": [[G1[1], LY], [G2[0], LY]], "depth": 720},
        {"pts": [[G2[1], LY], [5900, LY]], "depth": 720},
        [[G1[0] - 60, PY], [G1[1] + 60, PY]],
        [[G2[0] - 60, PY], [G2[1] + 60, PY]],
    ]
    props = [
        # ---------------------------------------------------------------- S1 the smoky slope
        {"type": "v6_at", "x": 170, "y": 1320, "flag": "at_start", "say": "l8b_say_start", "r": 130, "pan": [1500, 1250], "pan_secs": 2.4, "intro": True},
        {"type": "v6_treasure", "x": 60, "y": 1320, "aux": "nimbeak", "h": 220, "room": -110, "key": "ch01_l8_b_nimbeak",
         "reward": {"coins": 200, "skin": "skin_pilo_hornlight"}},
        {"type": "v6_beetle", "x": 960, "y": 1420, "x0": 760, "x1": 1100, "arrows": True, "bold": True},
        {"type": "v6_spork", "x": 1300, "y": 1460, "range": 140},
        {"type": "v6_secret", "x": 700, "y": 1180},                                                       # clocket 1
        {"type": "v6_trace", "x": 1520, "y": 1490, "need": ["Q7"]},
        {"type": "v6_noteshow", "x": 1650, "y": LY, "arena": "arena_l8_b", "flag": "notes_seen", "r": 110},
        {"type": "v6_gate", "x": 1820, "y": LY, "h": 620, "draw_h": 340, "w": 50, "look": "roots", "needs": ["notes_seen"], "why": "l8b_why_notes"},
        # ---------------------------------------------------------------- S2 the broken horn bridges
        {"type": "v6_say", "x": 1900, "y": LY, "key": "l8b_say_bridge", "r": 80},
        {"type": "v6_task", "x": 1950, "y": LY, "who": "pilo", "companion": "verdlin", "flag": "bridge_grown", "look": "lamp", "hold": 1.4,
         "power": "grow", "r": 90, "say": "l8b_say_grown", "tag": "l8b_tag_grow"},
        {"type": "v6_solid", "x": G1[0], "y": LY, "x0": G1[0], "x1": G1[1], "needs": ["bridge_grown"], "oneway": True},
        {"type": "l1_climb", "x": G1[0] + 30, "y": LY - 110, "y0": LY - 110, "y1": PY, "exit_dir": -1},
        {"type": "v6_say", "x": 2700, "y": LY, "key": "l8b_say_horn", "r": 90},
        {"type": "v6_task", "x": 2890, "y": LY, "who": "pilo", "companion": "pilo", "form": 2, "flag": "horn_held", "look": "beam",
         "hold": 1.2, "r": 80, "say": "l8b_say_held", "tag": "l8b_tag_hold"},
        {"type": "v6_solid", "x": G2[0], "y": LY, "x0": G2[0], "x1": G2[1], "needs": ["horn_held"], "oneway": True},
        {"type": "l1_climb", "x": G2[0] + 30, "y": LY - 110, "y0": LY - 110, "y1": PY, "exit_dir": -1},
        {"type": "v6_secret", "x": 2760, "y": LY - 170},                                                   # clocket 2
        # ---------------------------------------------------------------- S3 the arena gate
        {"type": "v6_say", "x": 3600, "y": LY, "key": "l8b_say_gate", "r": 90, "without": ["W8"]},
        {"type": "pickup", "kind": "heart", "x": 3660, "y": LY - 20},                                     # main path: the one heart
        {"type": "pickup", "kind": "arrows", "x": 3740, "y": LY},                                         # main path: the one pack
        {"type": "v6_trace", "x": 3840, "y": LY, "need": ["W8"]},
        {"type": "v6_arena_gate", "x": 3980, "y": LY, "helpers": ["quorin", "dravo"], "world": "new", "gap": 120},
        {"type": "v6_secret", "x": 4300, "y": LY - 150},                                                   # clocket 3
        {"type": "v6_arena", "x": 4700, "y": LY, "arena": "arena_l8_b", "flag": "boss_free", "needs": [], "rig": "antlerion_murk",
         "freed": "antlerion_freed", "scale": 0.66, "won_say": "arena_won_l8b", "after": "l8b_say_heart"},
        # ---------------------------------------------------------------- S4 the cleansed lair
        {"type": "v6_morning", "x": 5000, "y": LY, "needs": ["boss_free"]},
        {"type": "v6_bloom", "kind": "flowers", "x": 5050, "y": LY, "w": 420, "needs": ["boss_free"]},
        {"type": "v6_at", "x": 5250, "y": LY, "flag": "l8b_done", "needs": ["boss_free"], "say": "l8b_say_done"},
    ]
    dew = [[[[220, 1240], [900, 1300]], 90], [[[1100, 1370], [1450, 1400]], 60],
           [[[G1[0] + 60, LY - 60], [G1[1] - 60, LY - 60]], 90], [[[G2[0] + 60, LY - 60], [G2[1] - 60, LY - 60]], 90],
           [[[G1[0] + 80, PY - 60], [G1[1] - 80, PY - 60]], 100], [[[3600, LY - 60], [3800, LY - 60]], 60],
           [[[5000, LY - 60], [5350, LY - 60]], 80]]
    if deed:                       # (rule 2: A's deed is SEEN: the song stone he kept lit still shines at the lair's mouth)
        props += [{"type": "walkway", "x0": 3420, "x1": 3560, "x": 3420, "y": LY - 170, "stalk": LY},
                  {"type": "v6_bloom", "kind": "keepsake", "x": 3520 + 620, "y": LY},
                  {"type": "v6_say", "x": 4100, "y": LY, "key": "l8b_say_stone_lit", "r": 70}]
        dew += [[[[3430, LY - 220], [3550, LY - 220]], 40]]
    return {
        "id": "CH01_LV08_B", "chapter_id": 1, "level_id": 8, "era": "new", "hero_id": "arsam", "companion_id": "companion_fox",
        "companions": ["companion_fox", "verdlin"],
        "v6": True, "systems": ["camera", "scarcity", "painted_ground"], "cave_fill": False, "deeds": {"song_stone": True}, "hit_flash": "warm",
        "_note": "TASK_51 part B: built in the V6 format from CH01_L8_PUZZLES_AND_SURVIVAL (L8-B; replaces the pre-V6 file). Written by tools/levels/build_ch01_l8_b.py - change it there. "
                 + ("With the deed song_stone." if deed else "WITHOUT the deed: ch01_l8_b_nodeed."),
        "objective": "l8b_goal", "difficulty": 5.0, "duration_target": 300, "bottom": 2700, "stars": [35, 70, 105],
        "cages": [], "key_spots": [], "sections": [], "vines": [], "enemies": [["murkling", 560, 1360, 90]],
        "zones": [[-100000, "envE"], [1850, "envB"], [3550, "envD"]],
        "ground": ground,
        "party": {"hero": "arsam", "companion": "companion_fox", "helper": "quorin", "posts": []},
        "props": props,
        "goals": [
            {"key": "l8b_goal_down", "x": 1650, "y": LY, "until": "notes_seen"},
            {"key": "l8b_goal_bridge", "x": 1950, "y": LY, "until": "bridge_grown"},
            {"key": "l8b_goal_horn", "x": 2890, "y": LY, "until": "horn_held"},
            {"key": "l8b_goal_arena", "x": 4500, "y": LY, "until": "boss_free"},
            {"key": "l8b_goal_exit", "x": 5350, "y": LY, "until": "l8b_done"}],
        "resume_flags": [{"flag": "notes_seen", "x": 1880}, {"flag": "bridge_grown", "x": 2620}, {"flag": "horn_held", "x": 3600}],
        "checkpoints": [[170, 1300], [1880, LY - 20], [2620, LY - 20], [3640, LY - 20]],
        "exit": [5400, LY],
        "bounds": [-350, 5800],
        "dew_paths": dew,
        "cloak": False,
        "shots": [[x, y] for (a, b, y) in [(100, 1700, 1300), (1900, 5400, LY - 60)] for x in range(a, b + 1, 400)],
    }


for deed, name in ((True, "ch01_l8_b"), (False, "ch01_l8_b_nodeed")):
    d = build(deed)
    p = os.path.join(OUT, name + ".json")
    json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("wrote", p, len(d["props"]), "props")
