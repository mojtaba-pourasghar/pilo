#!/usr/bin/env python3
"""PLACEHOLDER rigs (rule 27): every moving thing that has no painted art yet is a REAL part rig (joints and pivots) drawn
with flat shapes. Writes data/blank_rigs.json. Never final art (rule 10): art parts replace the shapes, joint for joint."""
import json, os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "blank_rigs.json")


def part(parent, at, kind, size, color, z=0, off=(0, 0)):
    """joint at `at` (px from the parent's joint; y up is negative); the shape's centre is `off` from the joint (the pivot)."""
    return {"parent": parent, "at": list(at), "shape": kind, "size": list(size), "color": color, "z": z, "off": list(off)}


def person(body, legs, hair, skin, tool, tool_color, tall=1.0, wide=1.0, extra=None):
    w, t = wide, tall
    p = {
        "hips": part(None, (0, -62 * t), "ellipse", (40 * w, 26), legs, 2),
        "torso": part("hips", (0, -6), "capsule", (46 * w, 62 * t), body, 3, (0, -28 * t)),
        "neck": part("torso", (2, -56 * t), "capsule", (14, 16), skin, 3, (0, -5)),
        "head": part("neck", (0, -10), "ellipse", (44, 46), skin, 5, (3, -18)),
        "hair": part("head", (0, -34), "ellipse", (48, 26), hair, 6, (-4, -2)),
        "eye": part("head", (16, -20), "ellipse", (7, 9), "#2a1d12", 7),
        "brow": part("head", (16, -28), "capsule", (13, 4), hair, 7),
        "mouth": part("head", (16, -6), "capsule", (11, 4), "#7a3a30", 7),
    }
    for s, z in (("n", 4), ("f", 1)):
        x = 6 if s == "n" else -6
        p["upperarm_" + s] = part("torso", (x, -46 * t), "capsule", (15 * w, 34), body, z + (2 if s == "n" else -1), (0, 14))
        p["forearm_" + s] = part("upperarm_" + s, (0, 30), "capsule", (13 * w, 32), body, z + (2 if s == "n" else -1), (0, 13))
        p["hand_" + s] = part("forearm_" + s, (0, 29), "ellipse", (15, 15), skin, z + (3 if s == "n" else -1), (0, 4))
        p["thigh_" + s] = part("hips", (x, 4), "capsule", (19 * w, 36 * t), legs, z - 1, (0, 14 * t))
        p["shin_" + s] = part("thigh_" + s, (0, 30 * t), "capsule", (15 * w, 34 * t), legs, z - 1, (0, 13 * t))
        p["foot_" + s] = part("shin_" + s, (0, 28 * t), "capsule", (30, 13), "#4a2f1c", z - 1, (8, 2))
    if tool == "axe":
        p["tool"] = part("hand_n", (0, 4), "capsule", (8, 58), "#6b4522", 8, (0, -10))
        p["tool_head"] = part("tool", (0, -32), "poly", (30, 26), tool_color, 9, (9, -4))
    elif tool == "staff":
        p["tool"] = part("hand_n", (0, 4), "capsule", (7, 92), "#6b4522", 8, (0, -14))
        p["tool_head"] = part("tool", (0, -58), "ellipse", (20, 20), tool_color, 9)
    elif tool == "sling":
        p["tool"] = part("hand_n", (0, 4), "capsule", (6, 40), "#8a6a3a", 8, (0, 16))
        p["tool_head"] = part("tool", (0, 36), "ellipse", (16, 12), tool_color, 9)
    else:
        p["tool"] = part("hand_n", (0, 4), "capsule", (8, 46), "#6b4522", 8, (0, -10))
        p["tool_head"] = part("tool", (0, -26), "poly", (34, 16), tool_color, 9, (0, 0))
    # secondary motion (rule 27): a scarf / braid chain of its own
    p["tail_a"] = part("torso", (-18, -48 * t), "capsule", (13, 30), extra or hair, 1, (-12, 4))
    p["tail_b"] = part("tail_a", (-24, 8), "capsule", (10, 26), extra or hair, 1, (-10, 3))
    return {"kind": "person", "height": int(172 * t), "parts": p}


def fox_elder():
    fur, pale, mark = "#8a7a66", "#e6dcc4", "#c9932e"
    p = {
        "body": part(None, (0, -38), "ellipse", (72, 40), fur, 2),
        "belly": part("body", (0, 8), "ellipse", (48, 20), pale, 3),
        "neck": part("body", (26, -10), "capsule", (22, 28), fur, 3, (0, -10)),
        "head": part("neck", (4, -20), "ellipse", (40, 34), fur, 5, (8, -6)),
        "muzzle": part("head", (26, -2), "ellipse", (22, 15), pale, 6),
        "eye": part("head", (14, -10), "ellipse", (6, 8), "#2a1d12", 7),
        "ear_n": part("head", (4, -20), "poly", (16, 30), fur, 6, (0, -12)),
        "ear_f": part("head", (-10, -18), "poly", (14, 26), fur, 1, (0, -10)),
        "mark": part("head", (6, -20), "ellipse", (8, 8), mark, 7),
        "tail_a": part("body", (-30, -4), "capsule", (22, 40), fur, 1, (-14, -8)),
        "tail_b": part("tail_a", (-28, -16), "ellipse", (30, 22), pale, 1, (-6, -4)),
    }
    for n, x, z in (("leg_f_near", 22, 4), ("leg_b_near", -22, 4), ("leg_f_far", 14, 1), ("leg_b_far", -30, 1)):
        p[n] = part("body", (x, 10), "capsule", (13, 32), fur if z > 1 else "#6e604f", z, (0, 12))
    return {"kind": "beast", "height": 92, "parts": p}


def creature(kind, c1, c2, c3, h=70):
    """TASK_46 (H10): the aux companions and new creatures of L3 - beasts with body, head, tail and limbs (placeholder)."""
    p = {"body": part(None, (0, -h * 0.5), "ellipse", (h * 0.8, h * 0.6), c1, 2)}
    p["neck"] = part("body", (h * 0.25, -h * 0.1), "capsule", (h * 0.2, h * 0.2), c1, 3, (0, -4))
    p["head"] = part("neck", (4, -h * 0.15), "ellipse", (h * 0.5, h * 0.42), c1, 5, (6, -4))
    p["eye"] = part("head", (h * 0.16, -h * 0.08), "ellipse", (6, 8), "#2a1d12", 7)
    p["tail_a"] = part("body", (-h * 0.35, 0), "capsule", (h * 0.2, h * 0.36), c2, 1, (-8, -4))
    p["tail_b"] = part("tail_a", (-h * 0.3, -6), "ellipse", (h * 0.32, h * 0.22), c2, 1, (-6, -2))
    if kind == "bird":          # Nimbeak: a cloud chick, two wing joints and a beak
        p["beak"] = part("head", (h * 0.3, 0), "poly", (14, 10), c3, 6)
        p["ear_n"] = part("body", (0, -h * 0.2), "ellipse", (h * 0.5, h * 0.3), c2, 4, (-6, 0))
        p["ear_f"] = part("body", (-4, -h * 0.22), "ellipse", (h * 0.45, h * 0.26), c2, 1, (-6, 0))
        for n, x, z in (("leg_f_near", 6, 4), ("leg_b_near", -6, 4), ("leg_f_far", 10, 1), ("leg_b_far", -2, 1)):
            p[n] = part("body", (x, h * 0.28), "capsule", (7, 18), c3, z, (0, 7))
    elif kind == "stone":       # Shardling: a little rock with four stubby legs and a crystal on its back
        p["ear_n"] = part("body", (-4, -h * 0.3), "poly", (16, 22), c3, 6, (0, -8))
        p["ear_f"] = part("body", (-16, -h * 0.26), "poly", (12, 18), c3, 1, (0, -6))
        for n, x, z in (("leg_f_near", 14, 4), ("leg_b_near", -14, 4), ("leg_f_far", 8, 1), ("leg_b_far", -20, 1)):
            p[n] = part("body", (x, h * 0.24), "capsule", (12, 20), c2, z, (0, 7))
    elif kind == "fish":        # Brinelet: a lantern fish, fins as joints, the lantern on a stalk (never white: H6)
        p["ear_n"] = part("body", (0, h * 0.2), "poly", (18, 16), c2, 4, (0, 6))
        p["ear_f"] = part("body", (-6, -h * 0.3), "poly", (20, 16), c2, 1, (0, -6))
        p["stalk"] = part("head", (4, -h * 0.2), "capsule", (5, 28), c2, 6, (0, -12))
        p["lamp"] = part("stalk", (0, -24), "ellipse", (16, 16), c3, 7)
        for n, x, z in (("leg_f_near", 10, 4), ("leg_b_near", -14, 4)):   # the side and belly fins paddle as its "legs"
            p[n] = part("body", (x, h * 0.18), "poly", (14, 12), c2, z, (0, 5))
    return {"kind": "beast", "height": h, "parts": p}


RIGS = {
    "tamrel": person("#7a5230", "#4c5a34", "#b4622c", "#e2b48c", "axe", "#a8b2b8", 0.96, 1.22, "#b4622c"),
    "fenwyl": person("#4f7a66", "#2f4a44", "#d8d2c0", "#d9a87e", "staff", "#8fe6c8", 1.04, 0.92, "#86b59a"),
    "quorin": person("#3f5a7a", "#35384a", "#2e2622", "#c99470", "sling", "#c8a15a", 1.0, 0.96, "#c0553a"),
    "dravo": person("#8a3f34", "#4a3a30", "#6e6a66", "#d6a47e", "hammer", "#8d949c", 1.1, 1.18, "#c9932e"),
    "pilo_elder": fox_elder(),
    # TASK_46: the optional helpers (V7 catalog) and the aux companions (H10) - placeholders, NEEDS_OWNER_APPROVAL
    "kimar": person("#2f6a7a", "#3a4a3a", "#3a2a1e", "#c99470", "staff", "#c8a15a", 0.94, 1.0, "#3f9aa8"),
    "perin": person("#b5763a", "#4a3a5a", "#5a3a2a", "#e0b08a", "sling", "#e8d27a", 0.96, 0.94, "#c9a03a"),
    "nimbeak": creature("bird", "#a9c4d8", "#8aa8c0", "#e8a23a", 56),
    "shardling": creature("stone", "#7d8a8c", "#5f6b6d", "#8fc6c9", 54),
    "brinelet": creature("fish", "#3fa7b5", "#2f7f8a", "#ffb84a", 62),
    # TASK_48 (L5): Zago the old beekeeper (honey smoke; optional, old world), Tasho the rope walker (optional, new world, card
    # after L5-B), the smoke crow (OB50) and the healthy Burrling (L5-A's arena; its card) - placeholders, NEEDS_OWNER_APPROVAL
    "zago": person("#b8862e", "#5a4a32", "#8a8478", "#c9a07a", "staff", "#f3c24d", 0.9, 1.02, "#e0a83a"),
    "tasho": person("#3a6ea8", "#2e3a4a", "#2a2018", "#d2a07c", "sling", "#c8a15a", 0.92, 0.9, "#d0553a"),
    "smoke_crow": creature("bird", "#3a3442", "#2a2532", "#8a6a3a", 52),
    "rootstomp": creature("stone", "#6b5a3a", "#55482f", "#9be37a", 66),
    "leaf_man": person("#5f7a3a", "#4a5a30", "#8dbf5a", "#b09a70", "staff", "#8dbf5a", 0.95, 0.9),
    "burrling": creature("stone", "#8a6a3c", "#6a5230", "#9fc46a", 60),
    # TASK_49 (L6): elder Verdlin, the second companion (a leaf-and-root creature) and Capling - placeholders
    "verdlin_elder": creature("stone", "#5f7a3a", "#4a5a30", "#d9643a", 84),
    "capling": creature("stone", "#d9643a", "#e8dcc0", "#8fe0d0", 56),
    # TASK_50 (L7): the Murk echo (OB68: a faceless shadow with two violet eyes, a smoky tail) and Dustwing - placeholders
    "dustwing": creature("bird", "#e8d27a", "#b9a7e0", "#8fe0d0", 44),
}

# TASK_51 (L8): the baby Antlet (amber hide, two little horns on its back) - placeholder
RIGS["antlet"] = creature("stone", "#b98e58", "#8a6a44", "#f2c46b", 58)

# the root beetle of L4-A (TASK_47) was written into the json by hand: kept as it is
RIGS["root_beetle"] = json.loads('{"kind": "beast", "height": 50, "parts": {"body": {"parent": null, "at": [0, -27.0], "shape": "ellipse", "size": [43.2, 32.4], "color": "#4a3522", "z": 2, "off": [0, 0]}, "neck": {"parent": "body", "at": [13.5, -5.4], "shape": "capsule", "size": [10.8, 10.8], "color": "#4a3522", "z": 3, "off": [0, -4]}, "head": {"parent": "neck", "at": [4, -8.1], "shape": "ellipse", "size": [27.0, 22.68], "color": "#4a3522", "z": 5, "off": [6, -4]}, "eye": {"parent": "head", "at": [8.64, -4.32], "shape": "ellipse", "size": [6, 8], "color": "#d8f0a0", "z": 7, "off": [0, 0]}, "tail_a": {"parent": "body", "at": [-18.9, 0], "shape": "capsule", "size": [10.8, 19.439999999999998], "color": "#33251a", "z": 1, "off": [-8, -4]}, "tail_b": {"parent": "tail_a", "at": [-16.2, -6], "shape": "ellipse", "size": [17.28, 11.88], "color": "#33251a", "z": 1, "off": [-6, -2]}, "ear_n": {"parent": "body", "at": [-4, -16.2], "shape": "poly", "size": [16, 22], "color": "#9be37a", "z": 6, "off": [0, -8]}, "ear_f": {"parent": "body", "at": [-16, -14.040000000000001], "shape": "poly", "size": [12, 18], "color": "#9be37a", "z": 1, "off": [0, -6]}, "leg_f_near": {"parent": "body", "at": [14, 12.959999999999999], "shape": "capsule", "size": [12, 20], "color": "#33251a", "z": 4, "off": [0, 7]}, "leg_b_near": {"parent": "body", "at": [-14, 12.959999999999999], "shape": "capsule", "size": [12, 20], "color": "#33251a", "z": 4, "off": [0, 7]}, "leg_f_far": {"parent": "body", "at": [8, 12.959999999999999], "shape": "capsule", "size": [12, 20], "color": "#33251a", "z": 1, "off": [0, 7]}, "leg_b_far": {"parent": "body", "at": [-20, 12.959999999999999], "shape": "capsule", "size": [12, 20], "color": "#33251a", "z": 1, "off": [0, 7]}}, "_note": "L4-A root beetle: PLACEHOLDER blank rig (rule 10/27); CH01_L4_ASSETS_NEEDED"}')

# TASK_50 OB68: the Murk echo - a faceless shadow with two purple eyes and a smoky tail (no beak, no mouth)
def _p(parent, at, shape, size, color, z, off=(0, 0)):
    return {"parent": parent, "at": list(at), "shape": shape, "size": list(size), "color": color, "z": z, "off": list(off)}


RIGS["echo"] = {"kind": "beast", "height": 70, "_note": "PLACEHOLDER blank rig (rule 10/27); CH01_L7_ASSETS_NEEDED", "parts": {
    "body": _p(None, (0, -35), "ellipse", (46, 50), "#3b2a55", 2),
    "neck": _p("body", (5, -18), "capsule", (22, 16), "#3b2a55", 3, (0, -4)),
    "head": _p("neck", (2, -12), "ellipse", (38, 34), "#3b2a55", 5, (0, -4)),
    "eye": _p("head", (13, -3), "ellipse", (8, 6), "#a77be0", 7),
    "ear_n": _p("head", (-1, -4), "ellipse", (8, 6), "#a77be0", 7),
    "ear_f": _p("body", (-8, -12), "ellipse", (34, 30), "#2c2042", 1, (-6, 0)),
    "tail_a": _p("body", (-20, 8), "ellipse", (32, 24), "#2c2042", 1, (-8, 0)),
    "tail_b": _p("tail_a", (-22, 2), "ellipse", (22, 14), "#2c2042", 1, (-6, 0)),
    "leg_f_near": _p("body", (8, 20), "ellipse", (16, 22), "#3b2a55", 4, (0, 7)),
    "leg_b_near": _p("body", (-10, 20), "ellipse", (14, 18), "#2c2042", 4, (0, 6)),
    "leg_f_far": _p("body", (14, 18), "ellipse", (12, 16), "#2c2042", 1, (0, 5)),
    "leg_b_far": _p("body", (-18, 16), "ellipse", (10, 14), "#2c2042", 1, (0, 4))}}

json.dump(RIGS, open(OUT, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print("wrote", len(RIGS), "rigs:", ", ".join(RIGS))
