#!/usr/bin/env python3
"""TASK_49 part B: writes data/levels/ch01_l6_b.json (with A's deed mushroom_water: the springs throw 20 % higher) and
ch01_l6_b_nodeed.json (without it) in the V6 format, replacing the pre-V6 files of tools/gen_l6.py, from the contract
docs/narrative/CH01_L6_PUZZLES_AND_SURVIVAL.md (L6-B «قارچ‌های بزرگ», Arsam + Pilo ✦ Verdlin + Quorin + Dravo). Run after
any change:  python3 tools/levels/build_ch01_l6_b.py

The valley floor is y 2000; the spring caps stand 200 px over it, the crowns 1000 px over it.
  S1  x -300..1400  the giants' valley: the egg of Q5 hatches (Verdlin, free), GROW and ✦: Verdlin's platform
  S2  x 1400..3200  the spring chain: arcs from cap to cap (the third cap only with W6, else a shadow and the way back to
                    L6-A); the floor is the short safe arc with sporks; a fall from the arcs costs half a heart
  S3  x 3200..4600  under the caps: dark until Pilo's spark; spores; the dark pit (only Verdlin's root bridge crosses it);
                    the flooded cellar (Brinelet); the one heart; Tasho's golden hooks to the crowns
  S4  x 4600..6600  the crowns (vine up): crumbling caps; the mushroom key in one of three crowns (seeded); Pilo form 1
                    through the stem's hole opens the lock of the key
  S5  x 6600..7200  the cap door: three caps open at once (three ways)
  S6  x 7200..8300  the arena «قلمرو قارچ‌شاه»
  S7  x 8300..9200  the first note; the way out
PLACEHOLDER level (no final art): docs/art_prompts/CH01_L6_ASSETS_NEEDED.md (part B)."""
import json, os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "levels")

G = 2000          # the valley floor
CAP = 1800        # the spring caps of S2
END = 1660        # S2's last bough
CROWN = 1000      # S4
DIP = 2500        # the flooded cellar under S3 (Q155: real water, rules 17 / 26)
WATER = 2040      # its surface, under the boards of its mouth
PIT = 2340        # the dark pit


def ledge(x0, x1, y, **kw):
    return dict({"type": "walkway", "x0": x0, "x1": x1, "x": x0, "y": y}, **kw)


def build(deed):
    k = 1.095 if deed else 1.0
    ground = [[[-500, G], [3300, G], [3314, DIP], [3766, DIP], [3780, G], [3850, G], [3864, PIT], [4350, PIT], [4392, PIT - 110], [4414, G + 90], [4440, G], [9700, G]]]
    boards = [ledge(3296, 3796, G, rests=True),                                             # over the cellar's mouth
              ledge(1140, 1360, 1660, stalk=G + 20),                                        # S1 over the root wall
              ledge(3040, 3190, END, stalk=G + 20),                                         # S2's end
              ledge(4620, 4900, CROWN, stalk=G + 20), ledge(5420, 5700, CROWN, stalk=G + 20), ledge(6220, 6520, CROWN, stalk=G + 20)]

    def fling(x, y=CAP, d=1.0, **kw):
        return dict({"type": "v6_fling", "x": x, "y": y, "base": G, "dir": d, "vx": 430.0, "k": k}, **kw)

    props = [
        # ---------------------------------------------------------------- S1 the giants' valley
        {"type": "v6_at", "x": 60, "y": G, "flag": "at_start", "say": "l6b_say_start", "r": 180},
        {"type": "v6_trace", "x": 300, "y": G, "need": ["Q5"]},
        {"type": "v6_hatch", "x": 460, "y": G, "flag": "verdlin_out", "companion": "verdlin"},
        {"type": "v6_task", "x": 460, "y": G, "who": "hero", "flag": "verdlin_out", "look": "lamp", "hold": 1.2, "pieces": ["Q5"],
         "say": "l6b_say_hatch", "tag": "l6b_tag_egg"},
        {"type": "v6_say", "x": 600, "y": G, "key": "l6b_say_swap", "r": 90, "needs": ["verdlin_out"]},
        {"type": "v6_soil", "id": "g1", "x": 900, "y": G, "soil": "wet", "by": "verdlin", "cap_y": 1800, "cap_w": 200,
         "needs": ["verdlin_out"], "flag": "g1_grown", "r": 160},
        {"type": "v6_say", "x": 780, "y": G, "key": "l6b_say_grow", "r": 80, "needs": ["verdlin_out"]},
        {"type": "v6_gate", "x": 1110, "y": G, "h": 1200, "draw_h": 320, "needs": ["g1_grown"], "why": "l6b_why_grow"},
        # ---------------------------------------------------------------- S2 the spring chain
        {"type": "v6_say", "x": 1440, "y": G, "key": "l6b_say_springs", "r": 100},
        fling(1620), fling(2020),
        fling(2420, piece="W6"),
        fling(2820),
        {"type": "v6_trace", "x": 2420, "y": 1600, "need": ["W6"], "air": True},
        {"type": "v6_fallhurt", "x": 1500, "y": G, "x0": 1500, "x1": 3040, "drop": 520, "below": 1930, "halves": 1},
        {"type": "v6_spork", "x": 2220, "y": G, "range": 200},
        {"type": "v6_spork", "x": 2720, "y": G, "range": 200},
        {"type": "l1_climb", "x": 3020, "y": END + 20, "y0": END + 20, "y1": G, "exit_dir": 1},          # up from the floor way
        {"type": "pickup", "kind": "arrows", "x": 3110, "y": END},                                       # the one pack
        {"type": "v6_secret", "x": 3200, "y": END - 30},                                                 # clocket 1
        {"type": "v6_say", "x": 3280, "y": G, "key": "l6b_say_dark", "r": 80},
        # ---------------------------------------------------------------- S3 under the caps
        {"type": "v6_dark", "x": 3400, "y": G, "x0": 3320, "x1": 4640, "y0": 1400, "y1": 2420, "feather": 240, "on": 1.8, "every": 6.0,
         "lit_by": "s3_lit", "trail": [[3760, 1930], [4150, 1920], [4540, 1930]]},
        {"type": "v6_task", "x": 3240, "y": G, "who": "pilo", "companion": "pilo", "flag": "s3_lit", "look": "lamp", "hold": 1.0,
         "power": "spark", "say": "l6b_say_lit", "tag": "l6b_tag_spark"},
        {"type": "v6_gate", "x": 3285, "y": G, "h": 1200, "draw_h": 300, "needs": ["s3_lit"], "why": "l6b_why_dark"},
        {"type": "v6_say", "x": 3500, "y": G, "key": "l6b_say_cellar", "r": 90},
        {"type": "l1_climb", "x": 3340, "y": G + 20, "y0": G + 20, "y1": DIP, "exit_dir": -1},
        {"type": "l1_water", "x0": 3300, "x1": 3780, "y": WATER, "rim": True, "floor": DIP, "bed_tint": [0.34, 0.5, 0.6]},
        {"type": "l1_airpocket", "x": 3470, "y": DIP, "w": 230},
        {"type": "v6_treasure", "x": 3620, "y": DIP, "aux": "brinelet", "room": 90, "h": 210, "soft": True, "wall_h": DIP - G - 34,
         "key": "ch01_l6_b_brinelet", "reward": {"coins": 120, "materials": {"silver": 1}, "skin": "skin_pilo_mushroom"}},
        {"type": "v6_spores", "x": 3760, "y": G, "clouds": [[3760, 1900, 90, "s3_lit"]]},
        {"type": "v6_task", "x": 3790, "y": G, "who": "pilo", "companion": "verdlin", "flag": "root_bridge", "look": "rope", "hold": 1.0,
         "say": "l6b_say_bridge", "tag": "l6b_tag_root"},
        {"type": "v6_root", "x": 3846, "y": G, "x0": 3846, "x1": 4444, "flag": "root_bridge"},
        {"type": "l1_climb", "x": 3890, "y": G + 20, "y0": G + 20, "y1": PIT, "exit_dir": -1},         # out of the pit: only back
        {"type": "v6_spork", "x": 4540, "y": G, "range": 90},
        {"type": "pickup", "kind": "heart", "x": 4520, "y": G - 20},                                     # main path: the one heart
        # Tasho's golden path (H11: optional; his free trial here): golden hooks under the caps, straight up to the crowns
        {"type": "v6_say", "x": 4560, "y": G, "key": "l6b_say_hooks", "r": 70},
        {"type": "v6_helper_zone", "helper": "tasho", "x": 4520, "y": G, "x0": 4470, "x1": 5200, "mouth": 4540,
         "points": [[4600, 1700], [4640, 1400], [4680, 1110]], "reach": 330.0},
        # ---------------------------------------------------------------- S4 the crowns
        {"type": "l1_climb", "x": 4670, "y": CROWN + 20, "y0": CROWN + 20, "y1": G, "exit_dir": 1},
        {"type": "v6_say", "x": 4820, "y": CROWN, "key": "l6b_say_crowns", "r": 100},
        {"type": "v6_crumble", "x": 5090, "y": CROWN, "x0": 5090, "x1": 5230, "base": G},
        {"type": "v6_crumble", "x": 5890, "y": CROWN, "x0": 5890, "x1": 6030, "base": G},
        {"type": "l1_climb", "x": 5460, "y": CROWN + 20, "y0": CROWN + 20, "y1": G, "exit_dir": 1},
        {"type": "l1_climb", "x": 6260, "y": CROWN + 20, "y0": CROWN + 20, "y1": G, "exit_dir": 1},
        {"type": "v6_item", "id": "cap_key", "kind": "cap_key", "x": 4860, "y": CROWN, "spots": [[4860, CROWN], [5640, CROWN], [6350, CROWN]],
         "say": "l6b_say_key", "flag": "got_key"},
        {"type": "v6_secret", "x": 5560, "y": CROWN - 30},                                                # clocket 2
        {"type": "v6_task", "x": 6460, "y": CROWN, "who": "pilo", "companion": "pilo", "form": 1, "carry": "cap_key", "flag": "key_ok",
         "look": "latch", "hold": 1.0, "power": "small", "say": "l6b_say_unlocked", "tag": "l6b_tag_stem"},
        # ---------------------------------------------------------------- S5 the cap door
        {"type": "v6_say", "x": 6600, "y": G, "key": "l6b_say_capdoor", "r": 120},
        {"type": "v6_task", "x": 6720, "y": G, "who": "pilo", "companion": "verdlin", "flag": "two_held", "look": "rope", "hold": 1.0,
         "needs": ["key_ok"], "say": "l6b_say_two", "tag": "l6b_tag_two"},
        {"type": "v6_task", "x": 6640, "y": G, "who": "dravo", "flag": "lever3", "look": "beam", "hold": 1.6, "needs": ["key_ok"],
         "say": "l6b_say_lever", "tag": "l6b_tag_lever"},
        fling(6860, y=1850, d=0.0),
        {"type": "v6_capdoor", "x": 7100, "y": G, "caps": [[6960, 1860], [7010, 1720], [6980, 1460]], "needs": ["key_ok"],
         "two": "two_held", "lever": "lever3", "puzzle": True, "set": "door_open", "window": 3.0, "why": "l6b_why_door",
         "solutions": [
             {"id": "hero", "role": "ranged", "who": "hero", "difficulty": 3, "note": "three arrows in 3 s, the high cap from the air off the spring"},
             {"id": "companion", "role": "grow", "who": "verdlin", "flag": "two_held", "difficulty": 2, "note": "Verdlin's roots hold two caps, one arrow"},
             {"id": "helper", "role": "build", "who": "dravo", "flag": "lever3", "difficulty": 1, "note": "Dravo's three-pronged lever opens all"}]},
        # ---------------------------------------------------------------- S6 the arena
        {"type": "v6_say", "x": 7240, "y": G, "key": "l6b_say_king", "r": 90},
        {"type": "v6_arena_gate", "x": 7340, "y": G, "helpers": ["quorin", "dravo"], "world": "new"},
        {"type": "v6_arena", "x": 7900, "y": G, "arena": "arena_l6_b", "flag": "boss_free", "needs": ["door_open"], "after": "l6b_say_after_guardian",
         "rig": "en06_spinroot_murk", "freed": "en06_spinroot_freed", "scale": 0.74, "cap": "#8a3a5a", "materials": {"silver": 1}},
        # ---------------------------------------------------------------- S7 the first note
        {"type": "v6_say", "x": 8300, "y": G, "key": "l6b_say_note", "r": 120, "needs": ["boss_free"]},
        {"type": "v6_piece", "id": "Q6", "spots": [[8600, G]]},                                          # story: not seeded
        {"type": "v6_secret", "x": 8780, "y": G - 40},                                                    # clocket 3
        {"type": "v6_at", "x": 8950, "y": G, "flag": "l6b_done", "needs": ["boss_free", "piece_Q6"], "say": "l6b_say_done"},
    ]
    for p in props:                                                   # a spring that only stands with its piece (W6)
        if p.get("piece"):
            p["needs_piece"] = p.pop("piece")

    data = {
        "id": "CH01_LV06_B", "chapter_id": 1, "level_id": 6, "era": "new", "hero_id": "arsam", "companion_id": "companion_fox",
        "companions": ["companion_fox", "verdlin"], "hatch": "verdlin",
        "v6": True, "systems": ["camera", "scarcity", "painted_ground"], "cave_fill": False, "deeds": {"mushroom_water": True}, "hit_flash": "warm",
        "_note": "TASK_49 part B: built in the V6 format from CH01_L6_PUZZLES_AND_SURVIVAL (L6-B). Written by tools/levels/build_ch01_l6_b.py - change it there. "
                 + ("With the deed mushroom_water (the springs throw 20 % higher)." if deed else "WITHOUT the deed: ch01_l6_b_nodeed."),
        "objective": "l6b_goal", "difficulty": 4.0, "duration_target": 115, "bottom": 2900, "stars": [35, 70, 105],
        "cages": [], "key_spots": [], "sections": [], "vines": [], "enemies": [],
        "zones": [[-100000, "envA_new"], [1500, "envE"], [3300, "envD"], [4650, "envB"], [6700, "envA_new"]],
        "ground": ground,
        "party": {"hero": "arsam", "companion": "companion_fox", "helper": "quorin", "posts": [
            {"id": "d1", "helper": "dravo", "x": 6640, "y": G, "line": "l6b_help_d1"}]},
        "props": boards + props,
        "rules": [],
        "goals": [
            {"key": "l6b_goal_egg", "x": 460, "until": "verdlin_out"},
            {"key": "l6b_goal_grow", "x": 900, "until": "g1_grown"},
            {"key": "l6b_goal_springs", "x": 3150, "until": "at_s3"},
            {"key": "l6b_goal_light", "x": 3240, "until": "s3_lit"},
            {"key": "l6b_goal_bridge", "x": 3790, "until": "root_bridge"},
            {"key": "l6b_goal_key", "x": 5640, "until": "got_key"},
            {"key": "l6b_goal_lock", "x": 6460, "until": "key_ok"},
            {"key": "l6b_goal_door", "x": 6980, "until": "door_open"},
            {"key": "l6b_goal_king", "x": 7900, "until": "boss_free"},
            {"key": "l6b_goal_note", "x": 8600, "until": "piece_Q6"},
            {"key": "l6b_goal_exit", "x": 8950, "until": "l6b_done"}],
        "resume_flags": [{"flag": "verdlin_out", "x": 700}, {"flag": "g1_grown", "x": 1400}, {"flag": "at_s3", "x": 3230},
                         {"flag": "s3_lit", "x": 3600}, {"flag": "root_bridge", "x": 4500}, {"flag": "key_ok", "x": 6550},
                         {"flag": "door_open", "x": 7200}, {"flag": "boss_free", "x": 8150}],
        "checkpoints": [[100, G - 20], [1450, G - 20], [3150, END - 20], [4500, G - 20], [6600, G - 20], [7230, G - 20], [8200, G - 20]],
        "exit": [9100, G],
        "bounds": [-350, 9400],
        "camera_look": [[1500, 3000, -140], [3300, 3700, 200], [4650, 6600, -60], [6700, 7100, -200]],
        "dew_paths": [[[[100, 1940], [380, 1940]], 70],                                                 # S1
                      [[[1150, 1600], [1350, 1600]], 60],
                      [[[1750, 1360], [1900, 1360]], 60], [[[2150, 1360], [2300, 1360]], 60], [[[2550, 1360], [2700, 1360]], 60],   # the high arcs
                      [[[1800, 1940], [2600, 1940]], 200],                                              # the floor: little
                      [[[4060, 1940], [4380, 1940]], 100],                                              # S3 over the bridge
                      [[[5060, 920], [5260, 920]], 60], [[[5860, 920], [6060, 920]], 60],                # S4 over the crumbling caps
                      [[[8300, 1940], [8500, 1940]], 70]],
        "cloak": True,
        "shots": [[x, y] for (a, b, y) in [(-200, 1400, 1940), (1400, 3200, 1600), (3200, 4700, 1940), (4700, 6500, 940),
                                            (6600, 9100, 1940)]
                  for x in range(a, b + 1, 400)],
    }
    if deed:        # (rule 2: A's deed is SEEN: a mushroom he watered has grown here too, a bonus spring with dew over it)
        data["props"] += [fling(230, d=0.0, w=150)]
        data["dew_paths"] += [[[[170, 1480], [300, 1480]], 60]]
    data["props"] += [{"type": "v6_at", "x": 3120, "y": END, "flag": "at_s3", "r": 140},
                      {"type": "v6_at", "x": 3240, "y": G, "flag": "at_s3", "r": 140}]
    return data


for deed, name in ((True, "ch01_l6_b"), (False, "ch01_l6_b_nodeed")):
    d = build(deed)
    p = os.path.join(OUT, name + ".json")
    json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("wrote", p, len(d["props"]), "props")
