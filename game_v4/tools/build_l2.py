#!/usr/bin/env python3
"""TASK_45 rows 1, 3, 4, 5, 6: writes data/levels/ch01_l2_a.json, ch01_l2_b.json and ch01_l2_b_nodeed.json
(chapter 1 level 2 «پل کنده‌ها», built on the shared V6 systems; placeholders only). Positions are world px."""
import copy, json, os

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "levels")


def pond(x0, x1, y, floor):
    """the ground points of a basin from the bank at y down to floor, and its water prop"""
    pts = [[x0 - 60, y], [x0 + 130, floor], [x1 - 130, floor], [x1 + 60, y]]      # (sloped banks: no straight wall, rule 25)
    return pts, {"type": "l1_water", "x0": x0, "x1": x1, "y": y + 6, "floor": floor, "bed_tint": [0.56, 0.49, 0.44], "rim": True}


def task(x, y, who, flag, look="beam", hold=1.4, **kw):
    return dict({"type": "v6_task", "x": x, "y": y, "who": who, "flag": flag, "look": look, "hold": hold}, **kw)


def base(level, era, hero, companion, goal_key):
    return {"id": level.upper(), "chapter_id": 1, "level_id": 2, "era": era, "hero_id": hero, "companion_id": companion, "v6": True,
            "systems": ["camera", "scarcity", "painted_ground"], "objective": goal_key, "difficulty": 2 if era == "old" else 3,
            "duration_target": 90 if era == "old" else 110, "bottom": 1760, "stars": [30, 60, 90], "cages": [], "key_spots": [], "vines": [],
            "enemies": [], "sections": []}


# ------------------------------------------------------------------------------------------------ A: the old world
def build_a():
    d = base("ch01_l2_a", "old", "grandfather", "pilo_elder", "c1_l2a_goal")
    water_pts, water = pond(3330, 3800, 1100, 1560)
    d["zones"] = [[-100000, "envA_old"], [3000, "envB"], [4500, "envD"]]
    d["ground"] = [
        [[-400, 960], [1450, 960], [1750, 860], [2000, 860]],                                       # S1 bank, the rise, the edge
        [[2620, 860], [2850, 860], [3150, 1100]] + water_pts + [[4300, 1100], [4600, 900], [5600, 900]],   # S3 under the bridge
        [[6220, 900], [8300, 900]],                                                                 # S5-S6
    ]
    d["party"] = {"hero": "grandfather", "companion": "pilo_elder", "helper": "tamrel", "posts": [
        {"id": "a1", "helper": "tamrel", "x": 880, "y": 940},
        {"id": "a2", "helper": "tamrel", "x": 1780, "y": 840},
        {"id": "a3", "helper": "tamrel", "x": 3960, "y": 1080},
        {"id": "a5", "helper": "tamrel", "x": 4700, "y": 880},
    ]}
    pr = d["props"] = []
    # S1: the bright bank, Tamrel, the first switch
    pr += [{"type": "v6_say", "x": 260, "y": 940, "key": "l2a_say_start"},
           {"type": "v6_say", "x": 720, "y": 940, "key": "l2a_say_tamrel"},
           task(1060, 960, "tamrel", "s1_beam", "beam", 1.6, say="l2a_say_beam"),
           {"type": "v6_gate", "x": 1320, "y": 960, "needs": ["s1_beam"], "why": "why_beam"}]
    # S2: the shaded ravine: the plank Tamrel builds, wedge 1 (three seeded places), stones
    pr += [task(1950, 860, "tamrel", "s2_platform", "beam", 2.0, say="l2a_say_platform"),
           {"type": "v6_solid", "x0": 2000, "x1": 2620, "x": 2000, "y": 860, "needs": ["s2_platform"]},
           {"type": "v6_item", "id": "wedge_sun", "kind": "wedge_sun", "spots": [[1620, 900], [2760, 860], [4230, 1100]], "say": "l2a_say_wedge"},
           {"type": "v6_item", "id": "stones1", "kind": "stone", "n": 2, "spots": [[1520, 930], [2700, 860], [2950, 940]], "say": "l2a_say_stone"},
           {"type": "v6_item", "id": "stones2", "kind": "stone", "n": 2, "spots": [[2900, 900], [4180, 1100], [4460, 990]]},
           {"type": "v6_item", "id": "stones3", "kind": "stone", "n": 1, "spots": [[3240, 1100], [5450, 900], [4780, 900]]}]
    # S3: under the bridge: the reed BEFORE the water, the pool, the lever handle (P2), the unfinished stone pier (W2)
    pr += [{"type": "l1_reed", "x": 3060, "y": 1028, "h": 120, "art": "res://art/l2/reed_ground.png"},
           water,
           {"type": "l1_fish", "x0": 3440, "x1": 3700, "y": 1400, "speed": 70, "guard": True, "cone_clip": True, "standoff": True, "size": 0.78},
           {"type": "l1_airpocket", "x": 3600, "y": 1560, "w": 220, "t40": True},
           {"type": "v6_piece", "id": "P2", "spots": [[3560, 1560], [3900, 1100], [4120, 1100]]},
           {"type": "v6_say", "x": 3900, "y": 1080, "key": "l2a_say_unfinished"},
           {"type": "v6_item", "id": "pierstone", "kind": "pierstone", "spots": [[3900, 1100], [3200, 1100], [4380, 1040]]},
           task(4080, 1100, "tamrel", "w2_stones", "beam", 2.0, carry="pierstone", say="l2a_say_pier"),
           task(4200, 1100, "hero", "w2_done", "pier", 2.0, needs=["w2_stones"], grant="W2", say="l2a_say_pier_done")]
    # S4: the optional upper branch (a side path with the only heart of this part)
    pr += [{"type": "v6_solid", "x0": 4520, "x1": 4680, "x": 4520, "y": 698, "needs": []},
           {"type": "v6_solid", "x0": 4730, "x1": 4900, "x": 4730, "y": 530, "needs": []},
           {"type": "l1_sidemark", "x": 4470, "y": 905},          # rule 23: the side way shows itself
           {"type": "pickup", "kind": "heart", "x": 4600, "y": 650},
           {"type": "pickup", "kind": "heart", "x": 4830, "y": 475}]
    # S5: the weight puzzle (sun 2 grooves, moon 3), the lowered bridge, the guardian
    pr += [task(4900, 900, "tamrel", "s5_pan", "beam", 2.0, say="l2a_say_pan"),
           {"type": "v6_say", "x": 4780, "y": 880, "key": "l2a_say_grooves"},
           {"type": "v6_basket", "x": 5130, "y": 900, "need": 2, "mark": "sun", "flag": "sun_ok", "lock": "weights_ok", "needs": ["s5_pan"]},
           {"type": "v6_basket", "x": 5420, "y": 900, "need": 3, "mark": "moon", "flag": "moon_ok", "lock": "weights_ok", "needs": ["s5_pan"]},
           {"type": "v6_solid", "x0": 5600, "x1": 6220, "x": 5600, "y": 900, "needs": ["weights_ok"]},
           {"type": "v6_say", "x": 6330, "y": 880, "key": "l2a_say_guardian"},
           {"type": "v6_arena", "x": 6620, "y": 900, "arena": "arena_l2_a", "flag": "boss_free", "needs": ["weights_ok"]},
           {"type": "v6_item", "id": "wedge_moon", "kind": "wedge_moon", "x": 6760, "y": 900, "needs": ["boss_free"]}]
    # S6: the two wedges into the two piers, the test of the bridge, the way out
    pr += [task(7050, 900, "hero", "wedge_a", "wedge", 1.4, mark="sun", carry="wedge_sun", tool="wedge_rope_kit"),
           task(7360, 900, "hero", "wedge_b", "wedge", 1.4, mark="moon", carry="wedge_moon", tool="wedge_rope_kit"),
           {"type": "v6_gate", "x": 7560, "y": 900, "needs": ["bridge_ok"], "why": "why_wedges"},
           {"type": "v6_at", "x": 7800, "y": 900, "flag": "bridge_tested", "needs": ["bridge_ok"], "say": "l2a_say_done"}]
    # the small ones (freed with one blow) and the bushes to hide in: under the bridge and before the way out
    d["enemies"] = [["murkling", 3200, 1090, 60], ["murkling", 7800, 890, 120]]
    pr += [{"type": "l1_bush", "x": 4240, "y": 1100, "art": "bush_a", "h": 235},
           {"type": "l1_bush", "x": 6330, "y": 900, "art": "bush_b", "h": 235}]
    d["rules"] = [{"all": ["sun_ok", "moon_ok"], "set": "weights_ok"},
                  {"all": ["wedge_a", "wedge_b"], "set": "bridge_ok", "deed": "bridge_wedges"}]
    d["goals"] = [{"key": "l2a_goal_tamrel", "x": 1060, "until": "s1_beam"},
                  {"key": "l2a_goal_platform", "x": 1950, "until": "s2_platform"},
                  {"key": "l2a_goal_pan", "x": 4900, "until": "s5_pan"},
                  {"key": "l2a_goal_stones", "x": 5270, "until": "weights_ok"},
                  {"key": "l2a_goal_guardian", "x": 6620, "until": "boss_free"},
                  {"key": "l2a_goal_wedges", "x": 7050, "until": "bridge_ok"},
                  {"key": "l2a_goal_exit", "x": 8000, "until": "never"}]
    # when the player comes back here only to finish the missing pier, the jobs before it count as done
    d["resume_flags"] = [{"flag": "s1_beam", "x": 1060}, {"flag": "s2_platform", "x": 1950}]
    d["checkpoints"] = [[120, 940], [1400, 940], [2680, 840], [4640, 880], [6300, 880]]
    d["exit"] = [8000, 900]
    d["bounds"] = [-300, 8200]
    d["camera_look"] = [[1900, 2700, 90], [3200, 3900, 200]]
    d["dew_paths"] = [[[[300, 880], [600, 860]], 90], [[[2150, 790], [2450, 790]], 100], [[[4540, 660], [4860, 500]], 80],
                      [[[5700, 830], [6100, 830]], 100], [[[7650, 830], [7900, 830]], 90]]
    return d


# ------------------------------------------------------------------------------------------------ B: the new world
def build_b():
    d = base("ch01_l2_b", "new", "arsam", "companion_fox", "c1_l2b_goal")
    d["zones"] = [[-100000, "envA_new"], [4300, "envB"], [5900, "envA_new"]]
    water_pts, water = pond(4700, 5200, 1100, 1560)
    d["ground"] = [
        [[-400, 960], [1700, 960], [1950, 900]],                              # S1
        [[2450, 900], [2980, 900]],                                           # between span 1 and span 2
        [[3480, 900], [3980, 900]],                                           # between span 2 and span 3
        [[4420, 900], [4500, 900]] + [[4560, 1100]] + water_pts + [[5450, 1100], [5700, 920], [6950, 920]],   # S3-S5
        [[7750, 920], [8900, 920]],                                           # S6 far bank
    ]
    d["party"] = {"hero": "arsam", "companion": "companion_fox", "helper": "quorin", "posts": [
        {"id": "b1", "helper": "quorin", "x": 1100, "y": 940},
        {"id": "b3", "helper": "quorin", "x": 5300, "y": 1080},
        {"id": "b6", "helper": "quorin", "x": 6750, "y": 900},
    ]}
    pr = d["props"] = []
    # S1: stay / come, Quorin cuts the rope
    pr += [{"type": "v6_say", "x": 260, "y": 940, "key": "l2b_say_start"},
           {"type": "v6_say", "x": 800, "y": 940, "key": "l2b_say_quorin"},
           task(1420, 960, "quorin", "b_rope", "rope", 1.2, r=240, say="l2b_say_rope"),
           {"type": "v6_gate", "x": 1560, "y": 960, "needs": ["b_rope"], "why": "why_rope"},
           {"type": "v6_say", "x": 1700, "y": 940, "key": "l2b_say_plate"}]
    # S2: the three spans. 1: Pilo's weight. 2 (middle): the old world's pier (W2), firm with the wedges' deed. 3: spark first.
    pr += [{"type": "v6_span", "x0": 1950, "x1": 2450, "x": 1950, "y": 900, "plate": 1860},
           {"type": "v6_say", "x": 2600, "y": 880, "key": "l2b_say_pipe"},
           task(2720, 900, "pilo", "b_pipe", "lever", 1.6, say="l2b_say_pipe_done"),
           {"type": "v6_trace", "x": 2910, "y": 900, "need": ["W2"]},
           {"type": "v6_span", "x0": 2980, "x1": 3480, "x": 2980, "y": 900, "plate": 2870, "deed": "bridge_wedges", "needs_flag": "b_pipe"},
           task(3760, 900, "pilo", "b_knot", "rope", 1.2, say="l2b_say_knot"),
           {"type": "v6_gate", "x": 3880, "y": 900, "needs": ["b_knot"], "why": "why_knot"},
           {"type": "v6_span", "x0": 3980, "x1": 4420, "x": 3980, "y": 900, "plate": 3930}]
    # S3: under the bridge: the reed before the channel, the sharp fish, the fish hatch key (Q2)
    pr += [{"type": "l1_reed", "x": 4520, "y": 900, "h": 120, "art": "res://art/l2/reed_ground.png"},
           water,
           {"type": "l1_fish", "x0": 4800, "x1": 5100, "y": 1400, "speed": 100, "guard": True, "cone_clip": True, "standoff": True, "size": 0.78},
           {"type": "l1_airpocket", "x": 5000, "y": 1560, "w": 220, "t40": True},
           {"type": "v6_piece", "id": "Q2", "spots": [[4950, 1560], [5350, 1100], [4600, 1100]]},
           task(5420, 1100, "quorin", "b_light", "lamp", 1.4, r=220, say="l2b_say_light"),
           {"type": "v6_gate", "x": 5540, "y": 1060, "needs": ["b_light"], "why": "why_dark"}]
    # S4: the optional upper branch (the only arrows of this part)
    pr += [{"type": "v6_solid", "x0": 5760, "x1": 5920, "x": 5760, "y": 718, "needs": []},
           {"type": "v6_solid", "x0": 5990, "x1": 6150, "x": 5990, "y": 548, "needs": []},
           {"type": "l1_sidemark", "x": 5710, "y": 925},
           {"type": "pickup", "kind": "heart", "x": 5840, "y": 668},
           {"type": "pickup", "kind": "arrows", "x": 6040, "y": 505, "rest": False},
           {"type": "pickup", "kind": "heart", "x": 6120, "y": 493}]
    # S5: the polluted guardian
    pr += [{"type": "v6_say", "x": 6150, "y": 900, "key": "l2b_say_guardian"},
           {"type": "v6_arena", "x": 6520, "y": 920, "arena": "arena_l2_b", "flag": "boss_free", "needs": [], "rig": "en02_barkshield_murk", "scale": 0.66}]
    # S6: the clock piece; the bridge falls behind him
    pr += [task(6720, 920, "quorin", "b_sling", "rope", 1.0, r=200, needs=["boss_free"], say="l2b_say_sling"),
           {"type": "v6_gate", "x": 6800, "y": 920, "needs": ["b_sling"], "why": "why_sling"},
           {"type": "v6_item", "id": "clockpiece", "kind": "clockpiece", "x": 6850, "y": 920, "needs": ["boss_free"], "say": "l2b_say_collapse"}]
    x = 6950
    while x < 7750:
        pr.append({"type": "v6_span", "x0": x, "x1": x + 200, "x": x, "y": 920, "collapse": "got_piece", "warn": 0.55})
        x += 200
    pr += [task(7900, 920, "hero", "b_escaped", "lever", 0.5),
           {"type": "v6_gate", "x": 8150, "y": 920, "needs": ["b_escaped"], "why": "why_escape"}]
    d["rules"] = []
    d["enemies"] = [["murkling", 5950, 910, 150], ["murkling", 8400, 910, 120]]
    d["deeds"] = {"bridge_wedges": True}          # the old part's wedges: the middle span stands on its stone pier
    d["goals"] = [{"key": "l2b_goal_rope", "x": 1420, "until": "b_rope"},
                  {"key": "l2b_goal_pipe", "x": 2720, "until": "b_pipe"},
                  {"key": "l2b_goal_knot", "x": 3760, "until": "b_knot"},
                  {"key": "l2b_goal_light", "x": 5420, "until": "b_light"},
                  {"key": "l2b_goal_guardian", "x": 6520, "until": "boss_free"},
                  {"key": "l2b_goal_sling", "x": 6720, "until": "b_sling"},
                  {"key": "l2b_goal_piece", "x": 6850, "until": "got_piece"},
                  {"key": "l2b_goal_escape", "x": 7900, "until": "b_escaped"},
                  {"key": "l2b_goal_exit", "x": 8600, "until": "never"}]
    d["resume_flags"] = [{"flag": "b_rope", "x": 1420}, {"flag": "b_pipe", "x": 2720}]
    d["checkpoints"] = [[120, 940], [1620, 940], [3560, 880], [5640, 900], [6400, 900]]
    d["exit"] = [8600, 920]
    d["bounds"] = [-300, 8800]
    d["camera_look"] = [[4600, 5300, 200]]
    d["dew_paths"] = [[[[300, 880], [600, 860]], 90], [[[2050, 820], [2350, 820]], 100], [[[3080, 820], [3380, 820]], 100],
                      [[[5780, 670], [6100, 500]], 80], [[[7000, 850], [7700, 850]], 110]]
    return d


def write(name, d):
    with open(os.path.join(D, name + ".json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, ensure_ascii=False, indent=1)
    print(name, len(d["props"]), "props")


a = build_a()
b = build_b()
write("ch01_l2_a", a)
write("ch01_l2_b", b)
# without the old part's deed (wedges): the same way; the middle span is not firm by itself (Span reads Deeds), no stone under it
n = copy.deepcopy(b)
n["deeds"] = {"bridge_wedges": False}
write("ch01_l2_b_nodeed", n)
