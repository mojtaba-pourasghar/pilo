#!/usr/bin/env python3
"""TASK_27: builds the V3 part-based rig manifests (data/rig_<who>.json) from art/v3 pieces (cut by cut_parts_sheet.py).
Bone names/variants stay those of PartRig/GrandfatherRig/ArsamRig so the existing motion code drives the new art.
  python tools/build_rig_v3.py grandfather"""
import json, os, sys
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
V3 = os.path.join(ROOT, "art", "v3")


def piece(sheet, i):
    return os.path.join(V3, sheet, "%02d.png" % i)


def out_dir(who):
    d = os.path.join(ROOT, "art", "rig3", who)
    os.makedirs(d, exist_ok=True)
    return d


def res(who, name):
    return "res://art/rig3/%s/%s.png" % (who, name)


def save_copy(src, who, name, tint=None, fn=None):
    im = Image.open(src).convert("RGBA")
    if fn:
        im = fn(im)
    im.save(os.path.join(out_dir(who), name + ".png"))
    return im.size


def no_sleeve(im):
    """the torso picture has one arm baked in: erase it (the animated arms replace it)."""
    a = np.array(im)
    h, w = a.shape[:2]
    r, g, b, al = [a[..., k].astype(int) for k in range(4)]
    yy, xx = np.mgrid[0:h, 0:w]
    green = (g > r + 18) & (g >= b - 25)
    strap = (r > g + 25) & (yy < 135)
    sleeve = (xx < 128) & (yy > 62) & ~green & ~strap & (al > 0)
    a[sleeve, 3] = 0
    # drop islands: keep the biggest connected blob
    from scipy import ndimage as ndi
    lab, n = ndi.label(a[..., 3] > 16)
    if n > 1:
        sizes = ndi.sum(np.ones_like(lab), lab, range(1, n + 1))
        keep = 1 + int(np.argmax(sizes))
        a[lab != keep, 3] = 0
    return Image.fromarray(a)


def grandfather():
    W = "grandfather"
    B = "grandfather_body_v3"
    sizes = {}
    for name, i in [("pelvis", 3), ("thigh", 7), ("shin", 8), ("boot", 9), ("upper", 5), ("fore", 6), ("head", 0), ("pony", 1)]:
        sizes[name] = save_copy(piece(B, i), W, name)
    sizes["torso"] = save_copy(piece(B, 2), W, "torso", fn=no_sleeve)
    Image.new("RGBA", (4, 4), (0, 0, 0, 0)).save(os.path.join(out_dir(W), "empty.png"))
    # hands: relaxed fist fist_tight point palm vine spread ledge hammer tool
    hands = {"relaxed": 0, "fist": 1, "fist_tight": 6, "point": 3, "palm": 7, "vine": 4, "spread": 2, "ledge": 5, "hammer": 6, "tool": 5}
    hand_sz = {}
    for k, i in hands.items():
        hand_sz[k] = save_copy(piece("grandfather_hands_v3", i), W, "hand_" + k)
    eyes = {"open": 0, "half": 1, "closed": 2}
    for k, i in eyes.items():
        save_copy(piece("grandfather_face_v3", i), W, "eye_" + k)
    mouth = {"calm": 16, "smile": 17, "talk": 18, "shout": 19}
    for k, i in mouth.items():
        save_copy(piece("grandfather_face_v3", i), W, "mouth_" + k)
    capes = {"hang": 3, "c2": 3, "c3": 4, "wind1": 4, "wind2": 4, "wind3": 4}
    for k, i in {"3": 3, "4": 4}.items():
        save_copy(piece("grandfather_gear_v3", i), W, "cape_" + k)
    S = 0.48
    SH = 0.55          # the head is a little bigger (cartoon proportions)
    SP = 0.275         # eye and mouth patches
    SC = 0.6           # cloak
    SHAND = 0.5

    def hv(prefix, mp, pivf):
        v = {}
        for k in mp:
            w, h = hand_sz[k] if prefix == "hand" else (0, 0)
            px, py = pivf(k, w, h)
            v[k] = {"file": res(W, "hand_" + k), "pivot": [px, py]}
        return v

    def hand_piv(k, w, h):
        return (60, h * 0.78) if k == "palm" else (92, h * 0.55)

    parts = {}

    def P(name, parent, at, pivot, z, scale, size, rest=0.0, tint=None, variants=None, default=None, file=None):
        d = {"parent": parent, "at": list(at), "pivot": list(pivot), "size": list(size), "z": z, "rest_rot": rest, "scale": scale}
        if file:
            d["file"] = file
        if tint:
            d["tint"] = tint
        if variants:
            d["variants"] = variants
            d["default"] = default
            d["file"] = list(variants.values())[0]["file"]
        parts[name] = d

    DARK = [0.8, 0.78, 0.76, 1.0]
    P("hips", None, (0, -520), (128, 30), 31, S, sizes["pelvis"], file=res(W, "pelvis"))
    for side, ax, z0, tint in [("f", 185, 3, DARK), ("n", 105, 11, None)]:
        P("thigh_" + side, "hips", (ax, 235), (85, 40), z0, S, sizes["thigh"], tint=tint, file=res(W, "thigh"))
        P("shin_" + side, "thigh_" + side, (85, 372), (75, 35), z0 + 1, S, sizes["shin"], tint=tint, file=res(W, "shin"))
        P("boot_" + side, "shin_" + side, (75, 372), (105, 70), z0 + 2, S, sizes["boot"], tint=tint, file=res(W, "boot"))
    P("torso", "hips", (128, 40), (120, 360), 30, S, sizes["torso"], file=res(W, "torso"))
    for side, ax, z0, tint in [("f", 140, 8, DARK), ("n", 90, 50, None)]:
        P("arm_" + side, "torso", (ax, 100), (85, 45), z0, S, sizes["upper"], tint=tint, file=res(W, "upper"))
        P("forearm_" + side, "arm_" + side, (82, 300), (80, 30), z0 - 1, S, sizes["fore"], tint=tint, file=res(W, "fore"))
        P("hand_" + side, "forearm_" + side, (82, 318), (92, 100), z0 + 2 if side == "n" else z0 - 2, SHAND, (300, 186), rest=1.5708, tint=tint,
          variants=hv("hand", hands, hand_piv), default="relaxed")
    P("head", "torso", (150, 45), (125, 230), 40, SH, sizes["head"],
      variants={k: {"file": res(W, "head"), "pivot": [125, 230]} for k in ["calm", "tq", "up", "down", "gog"]}, default="calm")
    P("pony", "head", (60, 125), (116, 125), 39, SH, sizes["pony"], file=res(W, "pony"))
    for k, at in [(1, (100, 60)), (2, (90, 90)), (3, (120, 50)), (4, (100, 120))]:
        P("strand_%d" % k, "head", at, (2, 2), 39, SH, (4, 4), file=res(W, "empty"))
    P("eye", "head", (160, 108), (72, 66), 44, SP, (145, 130),
      variants={k: {"file": res(W, "eye_" + k), "pivot": [72, 66]} for k in eyes}, default="open")
    P("mouth", "head", (166, 183), (68, 48), 44, SP, (135, 95),
      variants={k: {"file": res(W, "mouth_" + k), "pivot": [68, 48]} for k in mouth}, default="smile")
    cape_piv = {"3": (110, 14), "4": (118, 14)}
    P("cape", "torso", (60, 60), (110, 14), 2, SC, (220, 372),
      variants={k: {"file": res(W, "cape_" + ("3" if i == 3 else "4")), "pivot": list(cape_piv["3" if i == 3 else "4"])} for k, i in capes.items()}, default="hang")
    data = {"who": W, "facing": "right", "units": "rig px = V3 piece px * part scale; ground y=0, up is negative", "parts": parts}
    json.dump(data, open(os.path.join(ROOT, "data", "rig_%s.json" % W), "w"), indent=1)
    print("wrote data/rig_grandfather.json", len(parts), "parts")


if __name__ == "__main__":
    for w in sys.argv[1:] or ["grandfather"]:
        globals()[w]()
