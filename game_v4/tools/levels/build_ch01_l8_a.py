#!/usr/bin/env python3
"""TASK_51 part A: writes data/levels/ch01_l8_a.json (V6 format, replacing the pre-V6 file) from the contract
docs/narrative/CH01_L8_PUZZLES_AND_SURVIVAL.md (L8-A «رقص نور», grandfather + elder Pilo / elder Verdlin (✦) +
Tamrel + Fenwyl; the ritual is data/arenas/arena_l8_a.json). Run after any change:  python3 tools/levels/build_ch01_l8_a.py

  S1 x  -300..1650   the slope of the nest at dawn: three baby Antlets asleep (HIDE: slow, or the cloak; waking = back to the
                     start); a way round over the horn planks above them
  S2 x  1650..3480   the horn cave, going down: swaying horn bridges, splinters from the ceiling; below them the cave floor
                     (the other way through; its two vines climb out); the two side song stones (W8, 2 of 3 places); the dark
                     nook with Dustwing's treasure
  S3 x  3480..4400   the lair's mouth and the ritual: a fallen horn (Tamrel), the hollow note (Fenwyl), the small latch (elder
                     Pilo), the song stone made whole with P7 and struck with the song badge, then the three rounds
  S4 x  4400..5200   the horns light up, elder Pilo's third evolution, the song stone kept lit with lamp oil (deed), out
PLACEHOLDER level (no final art): docs/art_prompts/CH01_L8_ASSETS_NEEDED.md."""
import json, os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels", "ch01_l8_a.json")

SY = 1600          # the slope's far end
FY = 2640          # the cave floor under the bridges
LY = 2300          # the lair


def ledge(x0, x1, y, **kw):
    return dict({"type": "walkway", "x0": x0, "x1": x1, "x": x0, "y": y}, **kw)


ground = [
    {"pts": [[-400, 1520], [200, 1540], [700, 1500], [1150, 1580], [1650, SY]], "depth": 150},
    [[1350, FY], [3560, FY]],
    {"pts": [[3480, LY], [5500, LY]], "depth": 420},
]
boards = [
    # the way round above the sleepers (upper path): solid horn shelves, a vine up at the start
    ledge(300, 520, 1250, stalk=260), ledge(700, 900, 1220, stalk=330), ledge(1100, 1330, 1260, stalk=320),
    # the far ledges of the side bridges (the side song stones stand on them)
    ledge(2110, 2270, 1430, stalk=200), ledge(2500, 2680, 1650, stalk=170), ledge(3190, 3370, 1870, stalk=200),
]


def bridge(x0, x1, y):                            # OB71: a swaying horn bridge (it creaks, then gives way; rises again)
    return {"type": "v6_loose", "x": x0, "y": y, "x0": x0, "x1": x1, "warn": 0.8, "look": "horn", "oneway": True}


props = [
    # ---------------------------------------------------------------- S1 the slope of the nest
    {"type": "v6_at", "x": 160, "y": 1540, "flag": "at_slope", "say": "l8a_say_start", "r": 120, "pan": [1150, 1350], "pan_secs": 2.4, "intro": True},
    {"type": "v6_antlet", "x": 560, "y": 1510, "r": 180, "back": [150, 1535]},
    {"type": "v6_antlet", "x": 990, "y": 1540, "r": 180, "back": [150, 1535]},
    {"type": "v6_antlet", "x": 1420, "y": 1600, "r": 180, "back": [150, 1535]},
    {"type": "l1_climb", "x": 250, "y": 1250 - 170, "y0": 1250 - 170, "y1": 1540, "exit_dir": 1},
    {"type": "v6_secret", "x": 1220, "y": 1140},                                                    # clocket 1
    # ---------------------------------------------------------------- S2 the horn cave
    {"type": "v6_say", "x": 1600, "y": SY, "key": "l8a_say_cave", "r": 90},
    bridge(1730, 1990, 1700), bridge(2090, 2350, 1830), bridge(2450, 2710, 1970), bridge(2810, 3070, 2100), bridge(3170, 3400, 2220),
    bridge(1930, 2090, 1560), bridge(2330, 2450, 1740), bridge(3040, 3180, 1990),                   # the side bridges
    {"type": "v6_splinter", "x": 2000, "y": 1800, "x0": 1760, "x1": 3400, "y0": 1350, "y1": 2660, "every": 3.6, "first": 1.6,
     "safe": [[2190, 1430], [2590, 1650], [3280, 1870]]},
    {"type": "v6_sidestones", "x": 2190, "y": 1430, "spots": [[2190, 1430], [2590, 1650], [3280, 1870]], "flag": "w8_lit", "grant": "W8"},
    {"type": "l1_climb", "x": 1700, "y": SY - 120, "y0": SY - 120, "y1": FY, "exit_dir": -1},          # back up to the slope
    {"type": "l1_climb", "x": 3440, "y": LY - 150, "y0": LY - 150, "y1": FY, "exit_dir": 1},           # up into the lair
    {"type": "v6_task", "x": 2300, "y": FY, "who": "hero", "flag": "has_oil_pot", "look": "lamp", "hold": 1.0, "r": 60,
     "give": {"oil": 1}, "say": "l8a_say_oil_pot", "tag": "l8a_tag_oil_pot"},                         # for the deed (free)
    {"type": "v6_treasure", "x": 1560, "y": FY, "aux": "dustwing", "h": 320, "room": -110, "key": "ch01_l8_a_horns",
     "reward": {"coins": 200, "materials": {"guardian_part": 1}, "skin": "skin_gf_clockmaker_coat"}},
    {"type": "v6_secret", "x": 2900, "y": FY - 120},                                                # clocket 2
    # ---------------------------------------------------------------- S3 the lair's mouth and the ritual
    {"type": "v6_say", "x": 3560, "y": LY, "key": "l8a_say_lair", "r": 90},
    {"type": "v6_task", "x": 3600, "y": LY, "who": "tamrel", "flag": "horn_propped", "look": "beam", "hold": 1.4, "r": 90,
     "say": "l8a_say_horn", "tag": "l8a_tag_horn"},
    {"type": "v6_gate", "x": 3780, "y": LY, "h": 520, "draw_h": 300, "w": 60, "look": "roots", "needs": ["horn_propped"], "why": "l8a_why_horn"},
    {"type": "v6_trace", "x": 3840, "y": LY, "need": ["P7"]},
    {"type": "v6_task", "x": 3910, "y": LY, "who": "pilo", "companion": "pilo_elder", "form": 1, "flag": "latch_open", "look": "latch",
     "hold": 1.0, "power": "small", "r": 110, "say": "l8a_say_latch", "tag": "l8a_tag_latch"},
    {"type": "v6_task", "x": 3990, "y": LY, "who": "fenwyl", "flag": "note_heard", "look": "lamp", "hold": 1.4, "needs": ["latch_open"],
     "r": 90, "say": "l8a_say_note", "tag": "l8a_tag_note"},
    {"type": "v6_task", "x": 4090, "y": LY, "who": "hero", "flag": "stone_whole", "look": "lamp", "hold": 1.2, "needs": ["note_heard"],
     "pieces": ["P7"], "tool": "song_mark", "r": 70, "say": "l8a_say_whole", "tag": "l8a_tag_whole"},
    {"type": "v6_gate", "x": 4150, "y": LY, "h": 520, "draw_h": 260, "w": 50, "look": "roots", "needs": ["stone_whole"], "why": "l8a_why_stone"},
    {"type": "v6_arena", "x": 4520, "y": LY, "arena": "arena_l8_a", "flag": "ritual_done", "needs": ["stone_whole"],
     "rig": "antlerion_calm", "freed": "antlerion_freed", "scale": 0.62, "stay": True, "won_say": "ritual_won"},
    # ---------------------------------------------------------------- S4 the horns light up
    {"type": "v6_lairshow", "x": 4720, "y": LY, "flag": "horns_lit", "needs": ["ritual_done"], "secs": 6.0, "half": 330},
    {"type": "v6_task", "x": 4840, "y": LY, "who": "hero", "flag": "stone_oil", "look": "lamp", "hold": 1.2, "needs": ["horns_lit"],
     "carry": "oil", "r": 70, "say": "l8a_say_deed", "tag": "l8a_tag_deed"},
    {"type": "v6_gate", "x": 4980, "y": LY, "h": 520, "draw_h": 260, "w": 50, "look": "roots", "needs": ["horns_lit"], "why": "l8a_why_horns"},
    {"type": "v6_at", "x": 5070, "y": LY, "flag": "l8a_done", "needs": ["horns_lit"], "say": "l8a_say_done"},
    {"type": "pickup", "kind": "heart", "x": 3520, "y": LY - 20},                                   # main path: the one heart
]

data = {
    "id": "CH01_LV08_A", "chapter_id": 1, "level_id": 8, "era": "old", "hero_id": "grandfather", "companion_id": "pilo_elder",
    "companions": ["pilo_elder", "verdlin_elder"],
    "v6": True, "systems": ["camera", "scarcity", "painted_ground"], "cave_fill": False, "hit_flash": "warm",
    "_note": "TASK_51 part A: built in the V6 format from CH01_L8_PUZZLES_AND_SURVIVAL (L8-A; replaces the pre-V6 file). Written by tools/levels/build_ch01_l8_a.py - change it there.",
    "objective": "l8a_goal", "difficulty": 4.5, "duration_target": 145, "bottom": 3300, "stars": [35, 70, 105],
    "cages": [], "key_spots": [], "sections": [], "vines": [], "enemies": [],
    "zones": [[-100000, "envE"], [1650, "envB"], [3480, "envD"]],
    "ground": ground,
    "party": {"hero": "grandfather", "companion": "pilo_elder", "helper": "tamrel", "posts": [
        {"id": "f1", "helper": "fenwyl", "x": 3990, "y": LY, "line": "l8a_help_f1"},
        {"id": "t1", "helper": "tamrel", "x": 3560, "y": LY, "line": "l8a_help_t1"}]},
    "props": boards + props,
    "rules": [{"all": ["stone_oil"], "set": "song_deed_ok", "deed": "song_stone"}],
    "goals": [
        {"key": "l8a_goal_slope", "x": 1650, "y": SY, "until": "l8a_past_slope"},
        {"key": "l8a_goal_side", "x": 2590, "y": 1650, "until": "w8_lit"},
        {"key": "l8a_goal_horn", "x": 3600, "y": LY, "until": "horn_propped"},
        {"key": "l8a_goal_latch", "x": 3910, "y": LY, "until": "latch_open"},
        {"key": "l8a_goal_note", "x": 3990, "y": LY, "until": "note_heard"},
        {"key": "l8a_goal_stone", "x": 4090, "y": LY, "until": "stone_whole"},
        {"key": "l8a_goal_ritual", "x": 4340, "y": LY, "until": "ritual_done"},
        {"key": "l8a_goal_show", "x": 4720, "y": LY, "until": "horns_lit"},
        {"key": "l8a_goal_exit", "x": 5180, "y": LY, "until": "l8a_done"}],
    "resume_flags": [{"flag": "w8_lit", "x": 3500}, {"flag": "horn_propped", "x": 3800}, {"flag": "stone_whole", "x": 4200}],
    "checkpoints": [[150, 1520], [1600, SY - 20], [3520, LY - 20], [4200, LY - 20]],
    "exit": [5180, LY],
    "bounds": [-350, 5380],
    "dew_paths": [[[[300, 1180], [1300, 1180]], 110],                              # S1: over the sleepers (the upper path)
                  [[[1760, 1640], [2320, 1780]], 100], [[[2480, 1910], [3040, 2050]], 100],
                  [[[2000, FY - 60], [3200, FY - 60]], 150],
                  [[[4230, LY - 60], [4400, LY - 60]], 60], [[[4800, LY - 60], [5140, LY - 60]], 70]],
    "cloak": True,
    "shots": [[x, y] for (a, b, y) in [(100, 1600, 1480), (1800, 3300, 1900), (1800, 3300, FY - 60), (3600, 5000, LY - 60)]
              for x in range(a, b + 1, 400)],
}
data["props"].append({"type": "v6_at", "x": 1620, "y": SY, "flag": "l8a_past_slope", "r": 120})

json.dump(data, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("wrote", OUT, len(data["props"]), "props")
