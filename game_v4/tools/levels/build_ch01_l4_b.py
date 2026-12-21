#!/usr/bin/env python3
"""TASK_47 part B: writes data/levels/ch01_l4_b.json (with A's deed «آواز ریشه» root_song: the roots and the knots beat 20 %
slower) and ch01_l4_b_nodeed.json (without it) in the V6 format, replacing the pre-V6 files, from the contract
docs/narrative/CH01_L4_PUZZLES_AND_SURVIVAL.md (L4-B «چاه ریشه‌های ریتمی», Arsam + Pilo + Quorin). Run after any change:
    python3 tools/levels/build_ch01_l4_b.py

A CLIMB (side view, ~2900 px up):
  S1  x -300..1000, floor y 4000: the crystal hall; Q3 on the altar wakes the roots (without Q3: the window back to L3-B); the
      shaft's foot is shadowy without W4 (the roots sleep, the window back to L4-A S4); 8 dew; the crack behind the big crystal (heart)
  S2  the shaft x 1000..1640, y 4000..2800, three columns: left the vine (slow), middle four pulsing roots in W4's order (the main
      way; Quorin's sling holds the fourth root's knot 4 s), right staggered ledges (dew, arrows: the side way); a fall to the
      floor below costs half a heart (OB46)
  S3  y 2800..2000: the root wall; ✦ Pilo form 1 through the root hole frees the vine ladder; clocket 1; the Shardling treasure;
      the perch for Perin's golden path (glide over S4 onto the corridor's roof: double dew; her free trial here)
  S4  x 1640..3200, y 2000: the dark spore corridor: Pilo's spark lights it and burns the thick spores at its mouth; spore
      clouds slow (OB47; a spark clears one); the root beetle; the main-path heart; a small Murkmoth; loose ceiling stones (OB49)
  S5  x 3200..3900, y 2000..1400: the drum room: four knots struck in W4's order ON the beat - way 1 arrows, way 2 the pressure
      roots (Arsam on two raised roots, Pilo form 2 told «بمان» on the two heavy ones); a mistake darkens them; Q4 in one of
      three seeded spots; clocket 2; with the deed the beat is 20 % slower
  S6  x 3900..4500, y 1400: the arena «زیر ریشه‌ها» (Stiltmurk)
  S7  x 4500..5500: the sunlit surface; clocket 3 on a branch; the way out
PLACEHOLDER level (no final art): docs/art_prompts/CH01_L4_ASSETS_NEEDED.md (part B)."""
import json, os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "data", "levels")

F1 = 4000         # S1 the crystal hall, the shaft's floor
S3F = 2800        # the top of S2 = S3's floor (checkpoint)
TOP = 2000        # the top of S3 = the spore corridor = the drum room's floor
ROOF = 1500       # the corridor's roof (Perin's high ledge)
DOOR = 1400       # the arena door, the arena
SUN = 1150        # the surface
BPM = 90


def ledge(x0, x1, y):
    return {"type": "walkway", "x0": x0, "x1": x1, "x": x0, "y": y}


def build(deed):
    slow = {"slow_by": "root_song"} if deed else {}
    ground = [
        # the crystal hall floor and the shaft's floor; the shaft's east wall up to the corridor; the drum room's east wall up to
        # the arena door; the arena floor; up the sunlit slope to the surface
        [[-400, F1], [1620, F1], [1640, F1 - 60], [1650, TOP + 40], [1660, TOP], [3880, TOP], [3895, TOP - 40], [3905, DOOR + 30],
         [3920, DOOR], [4500, DOOR], [4700, 1330], [4900, 1220], [5000, SUN], [5700, SUN]],
        # the rock over the crystal hall: its roof, and its east face is the shaft's west wall (too high to climb onto: y 1400)
        {"pts": [[-400, 1400], [960, 1400], [1000, 1440]], "depth": 2060},
        # the corridor's roof (a slab): the corridor runs under it (280 px high); its top is Perin's high ledge
        {"pts": [[2250, ROOF], [3180, ROOF]], "depth": 220},
    ]
    # the right column (side): three ledges, then a real wall-jump shaft (Q147: "دیوارپرش با شبنم زیاد") between a rock pillar (by the middle column's roots) and the
    # shaft's east wall, 165 px apart (the pillar is a standing rock column, v6_wall, on the end of the rest root at 3200; the ledge at 3460 stays open to the west), from the ledge at 3460 up through S3's floor (a thin board: jumped through from below)
    right = [(1480, 1620, 3820), (1480, 1620, 3640), (1480, 1620, 3460)]
    boards = [ledge(a, b, y) for a, b, y in right] + [
        ledge(1180, 1480, 3200),          # the middle column's rest root (the arrow pack, Quorin's post); the shaft's pillar stands on its end
        ledge(1060, 1620, S3F),           # S3's floor (the top of S2)
        ledge(1060, 1200, TOP),           # S3: the perch steps (west side, off the ladder's third rung) up to Perin's take-off
        ledge(1060, 1200, 1840),
        ledge(1060, 1200, 1680),          # Perin's take-off (the golden path)
        ledge(4720, 4860, 1020),          # S7: the branch with clocket 3
    ]

    props = [
        # ---------------------------------------------------------------- S1 the crystal hall
        {"type": "v6_say", "x": 0, "y": F1, "key": "l4b_say_start", "r": 200},
        {"type": "v6_say", "x": -120, "y": F1, "key": "l4b_say_crystal", "r": 120},
        {"type": "pickup", "kind": "heart", "x": -250, "y": F1 - 20},          # side: the crack behind the big crystal
        {"type": "l1_sidemark", "x": -130, "y": F1 + 5},
        {"type": "v6_trace", "x": 420, "y": F1, "need": ["Q3"], "lock": True},
        {"type": "v6_say", "x": 480, "y": F1, "key": "l4b_say_altar", "r": 140},
        {"type": "v6_task", "x": 560, "y": F1, "who": "hero", "flag": "roots_awake", "look": "lamp", "hold": 1.4, "pieces": ["Q3"],
         "say": "l4b_say_awake", "tag": "l4b_tag_altar"},
        {"type": "v6_say", "x": 820, "y": F1, "key": "l4b_say_sleep", "r": 160, "without": ["W4"]},
        {"type": "v6_trace", "x": 960, "y": F1, "need": ["W4"]},
        {"type": "v6_sound", "x": 1300, "y": 3400, "sound": "underwater_amb_loop", "r": 900, "db": -18},
        # ---------------------------------------------------------------- S2 the shaft: three columns
        {"type": "v6_say", "x": 1100, "y": F1, "key": "l4b_say_shaft", "r": 140, "needs": ["roots_awake"]},
        {"type": "v6_fallhurt", "x": 1000, "y": F1, "x0": 1000, "x1": 1640, "drop": 260, "halves": 1},
        # left: the vine (slow)
        # (step 113 photo review: the rock slab's east face and the east shaft wall read as straight vertical cuts -> roots hang over them)
        *[{"type": "hang_root", "x": 990, "y": yy, "h": 720} for yy in (2160, 2820, 3480, 3990)],
        *[{"type": "hang_root", "x": 1650, "y": yy, "h": 720} for yy in (2160, 2820, 3480, 3990)],
        # (the corridor roof's ledge paints a cave under it: its two ends are straight cuts -> roots hang over them)
        *[{"type": "hang_root", "x": xx, "y": 1990, "h": 560} for xx in (2240, 2290, 3150, 3200)],
        {"type": "l1_climb", "x": 1060, "y": S3F + 20, "y0": S3F + 20, "y1": F1, "exit_dir": 1},
        # middle: the four pulsing roots, out three beats of four, each in on its own beat in W4's order (the seed shared with A)
        dict({"type": "v6_beat", "x": 1180, "y": 3800, "x0": 1180, "x1": 1340, "bpm": BPM, "pattern": "1110", "drum": True,
              "w4_slot": 0, "needs": ["roots_awake"]}, **slow),
        dict({"type": "v6_beat", "x": 1280, "y": 3600, "x0": 1280, "x1": 1440, "bpm": BPM, "pattern": "1110", "drum": True,
              "w4_slot": 1, "needs": ["roots_awake"]}, **slow),
        dict({"type": "v6_beat", "x": 1180, "y": 3400, "x0": 1180, "x1": 1340, "bpm": BPM, "pattern": "1110", "drum": True,
              "w4_slot": 2, "needs": ["roots_awake"]}, **slow),
        # the fourth root over the rest root is out one beat of four: Quorin's sling holds its knot out 4 s (⇄ at his post)
        dict({"type": "v6_beat", "x": 1180, "y": 3000, "x0": 1180, "x1": 1440, "bpm": BPM, "pattern": "1000", "drum": True,
              "w4_slot": 3, "needs": ["roots_awake"], "hold": {"flag": "s2_hold", "secs": 4.0}}, **slow),
        {"type": "pickup", "kind": "arrows", "x": 1410, "y": 3200},            # main path: the one pack of S2 ("on the edge")
        {"type": "v6_task", "x": 1300, "y": 3200, "who": "quorin", "flag": "s2_hold", "look": "rope", "hold": 0.8, "r": 160,
         "say": "l4b_say_hold", "tag": "l4b_tag_hold"},
        {"type": "v6_say", "x": 1300, "y": 3200, "key": "l4b_say_rest", "r": 120},
        # right: the side ledges (dew, a second arrow pack)
        {"type": "v6_wall", "x": 1460, "y": 3200, "w": 40, "h": 320},          # the wall-jump shaft's west wall (top under S3's floor)
        {"type": "pickup", "kind": "arrows", "x": 1572, "y": 3120},                  # (in the wall-jump shaft)
        {"type": "l1_sidemark", "x": 1560, "y": 3825},
        # ---------------------------------------------------------------- S3 the root wall
        {"type": "v6_say", "x": 1300, "y": S3F, "key": "l4b_say_wall", "r": 160},
        {"type": "v6_task", "x": 1120, "y": S3F, "who": "pilo", "flag": "s3_ladder", "look": "pipe", "hold": 1.6, "form": 1,
         "power": "small", "say": "l4b_say_ladder", "tag": "l4b_tag_form1"},
        {"type": "v6_solid", "x0": 1250, "x1": 1400, "x": 1250, "y": 2600, "needs": ["s3_ladder"], "oneway": True},
        {"type": "v6_solid", "x0": 1400, "x1": 1550, "x": 1400, "y": 2400, "needs": ["s3_ladder"], "oneway": True},
        {"type": "v6_solid", "x0": 1250, "x1": 1400, "x": 1250, "y": 2200, "needs": ["s3_ladder"], "oneway": True},
        {"type": "v6_solid", "x0": 1420, "x1": 1660, "x": 1420, "y": TOP, "needs": ["s3_ladder"], "oneway": True},
        {"type": "v6_secret", "x": 1560, "y": 2400},                           # clocket 1 (on the ladder)
        {"type": "v6_treasure", "x": 1590, "y": S3F, "aux": "shardling", "room": 60, "h": 220, "key": "ch01_l4_b_shardling",
         "reward": {"coins": 80, "materials": {"iron": 2}, "skin": "skin_pilo_tailshell"}},
        # Perin's golden path: from the perch a glide over the corridor onto its roof (H11: optional; her free trial here)
        {"type": "v6_say", "x": 1130, "y": 1680, "key": "l4b_say_perin", "r": 120},
        {"type": "v6_helper_zone", "helper": "perin", "x": 1130, "y": 1680, "x0": 1130, "x1": 2300, "mouth": 1130,
         "glide": 4.0, "fall": 60.0, "speed": 460.0, "dir": 1.0},
        # ---------------------------------------------------------------- S4 the dark spore corridor
        {"type": "v6_dark", "x": 1640, "y": 1720, "x0": 1660, "x1": 3200, "y0": 1720, "y1": 2060, "feather": 220, "on": 2.0, "every": 6.0,
         "lit_by": "s4_lit", "trail": [[1800, 1980], [2050, 1980], [2400, 1980], [2700, 1980], [3000, 1980]]},
        {"type": "v6_say", "x": 1720, "y": TOP, "key": "l4b_say_dark", "r": 120},
        {"type": "v6_task", "x": 1760, "y": TOP, "who": "pilo", "flag": "s4_lit", "look": "lamp", "hold": 1.0, "power": "spark",
         "say": "l4b_say_lit", "tag": "l4b_tag_spark"},
        {"type": "v6_gate", "x": 1880, "y": TOP, "h": 280, "draw_h": 280, "needs": ["s4_lit"], "why": "l4b_why_spores"},
        {"type": "v6_spores", "x": 2100, "y": TOP, "clouds": [[2150, 1940, 110, "sp1"], [2700, 1940, 110, "sp2"]]},
        {"type": "v6_task", "x": 2020, "y": TOP, "who": "pilo", "flag": "sp1", "look": "lamp", "hold": 0.8, "power": "spark"},
        {"type": "v6_task", "x": 2570, "y": TOP, "who": "pilo", "flag": "sp2", "look": "lamp", "hold": 0.8, "power": "spark"},
        {"type": "v6_beetle", "x": 2350, "y": TOP, "x0": 2250, "x1": 2900, "arrows": True},
        {"type": "pickup", "kind": "heart", "x": 2480, "y": TOP - 20},          # main path: the one heart
        {"type": "v6_pods", "x": 2400, "y": TOP, "top": 1730, "pods": [2420, 2880], "every": 4.0, "shake": 1.0, "shelters": []},
        {"type": "v6_say", "x": 2300, "y": TOP, "key": "l4b_say_stones", "r": 100},
        # Perin's roof: double dew (below in dew_paths)
        # ---------------------------------------------------------------- S5 the drum room
        {"type": "v6_say", "x": 3260, "y": TOP, "key": "l4b_say_drums", "r": 160},
        dict({"type": "v6_knots", "x": 3260, "y": TOP, "puzzle": True, "bpm": 60, "glow": 0.45,
              "knots": [[3320, 1620], [3470, 1580], [3620, 1580], [3770, 1620]],
              "pads": [[3320, 1890, "hero"], [3470, TOP, "heavy"], [3620, 1890, "hero"], [3770, TOP, "heavy"]],
              "set": "knots_ok", "say_done": "l4b_say_knots_done", "say_wrong": "l4b_say_knots_wrong", "carving": [3260, 1760],
              "solutions": [
                  {"id": "arrows", "role": "ranged", "who": "hero", "difficulty": 1, "note": "the middle way: an arrow at each knot on its beat"},
                  {"id": "pads", "role": "heavy", "who": "hero+pilo", "difficulty": 2, "note": "no arrow: Arsam on the two raised roots, Pilo form 2 told «بمان» on the two heavy ones, each on its beat"}]},
             **slow),
        {"type": "v6_piece", "id": "Q4", "spots": [[3250, TOP], [3540, TOP], [3850, TOP]]},
        {"type": "v6_secret", "x": 3860, "y": TOP - 10},                       # clocket 2
        {"type": "v6_solid", "x0": 3560, "x1": 3720, "x": 3560, "y": 1800, "needs": ["knots_ok"], "oneway": True},
        {"type": "v6_solid", "x0": 3720, "x1": 3880, "x": 3720, "y": 1600, "needs": ["knots_ok"], "oneway": True},
        # ---------------------------------------------------------------- S6 the arena «زیر ریشه‌ها»
        {"type": "v6_say", "x": 3960, "y": DOOR, "key": "l4b_say_guardian", "r": 140, "needs": ["knots_ok"]},
        {"type": "v6_arena", "x": 4250, "y": DOOR, "arena": "arena_l4_b", "flag": "boss_free", "needs": ["knots_ok"],
         "after": "l4b_say_after_guardian", "rig": "en04_stiltmurk_murk", "freed": "en04_stiltmurk_freed", "scale": 0.6},
        # ---------------------------------------------------------------- S7 the surface
        {"type": "v6_say", "x": 4600, "y": DOOR, "key": "l4b_say_sun", "r": 160, "needs": ["boss_free"]},
        {"type": "v6_secret", "x": 4800, "y": 1010},                           # clocket 3 on a branch
        {"type": "v6_at", "x": 5300, "y": SUN, "flag": "at_top", "needs": ["boss_free"], "say": "l4b_say_done"},
    ]

    enemies = [["murkmoth", 2780, 1880, 160]]
    if not deed:   # without the root song a root murkling still prowls the shaft's foot (the deed calmed it: rule 2, seen)
        enemies.append(["murkling", 700, F1 - 10, 140])

    data = {
        "id": "CH01_L4_B", "chapter_id": 1, "level_id": 4, "era": "new", "hero_id": "arsam", "companion_id": "companion_fox",
        "v6": True, "systems": ["camera", "scarcity", "painted_ground"], "hit_flash": "warm",
        "_note": "TASK_47 part B: rebuilt in the V6 format from CH01_L4_PUZZLES_AND_SURVIVAL (L4-B). Written by tools/levels/build_ch01_l4_b.py - change it there. "
                 + ("With the deed root_song (the roots and the knots beat 20 % slower; the shaft's murkling is calmed)." if deed else "WITHOUT the deed (the full beat; a root murkling at the shaft's foot): ch01_l4_b_nodeed."),
        "objective": "l4b_goal", "difficulty": 3.5, "duration_target": 105, "bottom": 4300, "stars": [35, 70, 105],
        "cages": [], "key_spots": [], "sections": [], "vines": [],
        "enemies": enemies,
        "zones": [[-100000, "envB"], [1640, "envD"], [3200, "envB"], [4500, "envA_new"]],
        "ground": ground,
        "party": {"hero": "arsam", "companion": "companion_fox", "helper": "quorin", "posts": [
            {"id": "q1", "helper": "quorin", "x": 1260, "y": 3200, "line": "l4b_help_q1"}]},
        "props": boards + props,
        "rules": [],
        "deeds": {"root_song": True},
        "goals": [
            {"key": "l4b_goal_altar", "x": 560, "until": "roots_awake"},
            {"key": "l4b_goal_shaft", "x": 1300, "until": "at_s3"},
            {"key": "l4b_goal_ladder", "x": 1120, "until": "s3_ladder"},
            {"key": "l4b_goal_light", "x": 1760, "until": "s4_lit"},
            {"key": "l4b_goal_knots", "x": 3540, "until": "knots_ok"},
            {"key": "l4b_goal_guardian", "x": 4250, "until": "boss_free"},
            {"key": "l4b_goal_exit", "x": 5300, "until": "at_top"}],
        "resume_flags": [{"flag": "at_s3", "x": 1300}, {"flag": "s4_lit", "x": 1900}, {"flag": "knots_ok", "x": 3600}],
        "checkpoints": [[200, F1 - 20], [1300, S3F - 20], [3150, TOP - 20], [3960, DOOR - 20]],
        "exit": [5400, SUN],
        "bounds": [-300, 5600],
        # the camera keeps the hero in the lower third while he climbs the shaft (V7 L4-B)
        "camera_look": [[1000, 1660, 260], [3200, 3900, 160]],
        "dew_paths": [[[[-100, 3940], [400, 3940]], 70], [[[600, 3940], [900, 3940]], 50],                # S1: 8 dew
                      [[[1500, 3760], [1600, 3760]], 40], [[[1500, 3580], [1600, 3580]], 40],   # the right column's ledges
                      [[[1570, 3340], [1570, 2900]], 55],                                       # the wall-jump shaft: a string of dew up it
                      [[[1700, 1940], [2000, 1940]], 80], [[[2900, 1940], [3150, 1940]], 80],
                      [[[2300, 1440], [3150, 1440]], 50],                                               # Perin's roof: double
                      [[[4000, 1340], [4400, 1340]], 90], [[[5000, 1090], [5300, 1090]], 90]],
        "cloak": True,
        # baseline_check's photos (rule 16): every 400 px along each band of the climb
        "shots": [[x, y] for (a, b, y) in [(-200, 1600, 3940), (1000, 1600, 3500), (1000, 1600, 3000), (1000, 1600, 2500),
                                            (1000, 1600, 2050), (1600, 3600, 1940), (2200, 3200, 1440), (3200, 4000, 1700),
                                            (3900, 5500, 1340)]
                  for x in range(a, b + 1, 400)],
    }
    # S3's floor reached (the checkpoint "top of S2"): a flag for the goals and the resume
    data["props"].append({"type": "v6_at", "x": 1300, "y": S3F, "flag": "at_s3", "r": 260})
    return data


for deed, name in ((True, "ch01_l4_b"), (False, "ch01_l4_b_nodeed")):
    d = build(deed)
    p = os.path.join(OUT, name + ".json")
    json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("wrote", p, len(d["props"]), "props")
