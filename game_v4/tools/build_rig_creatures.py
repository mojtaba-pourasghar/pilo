#!/usr/bin/env python3
"""TASK_27 rows 9 and 15: the V3 part rigs of the level 1 creatures (murkling, guard, smoke fish, Pilo) from art/v3.
  python tools/build_rig_creatures.py      -> data/rig_<who>.json + art/rig3/<who>/
Positions are in the PARENT picture's pixels; rig units = body picture pixels; the ground is y = 0, creatures face right."""
import json, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from build_rig_v3 import ROOT, piece, out_dir, res, save_copy


def manifest(who, parts):
    json.dump({"who": who, "facing": "right", "parts": parts}, open(os.path.join(ROOT, "data", "rig_%s.json" % who), "w"), indent=1)
    print("wrote data/rig_%s.json" % who, len(parts), "parts")


class Rig:
    def __init__(self, who):
        self.who = who
        self.parts = {}
        self.size = {}

    def take(self, name, sheet, i, fn=None):
        self.size[name] = save_copy(piece(sheet, i), self.who, name, fn=fn)
        return self.size[name]

    def P(self, name, parent, at, pivot, z, scale, pic=None, tint=None, variants=None, default=None, rest=0.0):
        """pic: the picture's name (defaults to the part's); variants: {variant: picture}; pivot None = the picture's centre."""
        def piv(p):
            if pivot is None:
                w, h = self.size[p]
                return [w * 0.5, h * 0.5]
            return list(pivot)
        d = {"parent": parent, "at": list(at), "z": z, "rest_rot": rest, "scale": scale}
        first = pic or (list(variants.values())[0] if variants else name)
        d["file"] = res(self.who, first)
        d["pivot"] = piv(first)
        d["size"] = list(self.size[first])
        if tint:
            d["tint"] = tint
        if variants:
            d["variants"] = {k: {"file": res(self.who, v), "pivot": piv(v)} for k, v in variants.items()}
            d["default"] = default
        self.parts[name] = d


def puff(who, sheet, body_i, eyes, feet, wisps, bp, eye_at, foot_at, eye_scale, foot_scale):
    """murkling and its big brother, the guard: a puff body with two eyes, two feet and smoke plumes behind it."""
    r = Rig(who)
    r.take("body", sheet, body_i)
    for k, (a, b) in eyes.items():
        r.take("eye_l_" + k, sheet, a)
        r.take("eye_r_" + k, sheet, b)
    r.take("foot_l", sheet, feet[0])
    r.take("foot_r", sheet, feet[1])
    for n, i in enumerate(wisps):
        r.take("wisp_%d" % n, sheet, i)
    w, h = r.size["body"]
    r.P("body", None, (0, -bp), (w * 0.52, h - 14), 3, 1.0)
    for side, at in zip(("l", "r"), eye_at):
        r.P("eye_" + side, "body", at, None, 4, eye_scale, variants={k: "eye_%s_%s" % (side, k) for k in eyes}, default="open")
    for side, at in zip(("l", "r"), foot_at):
        fw, fh = r.size["foot_" + side]
        r.P("foot_" + side, None, at, (fw * 0.5, fh * 0.2), 2 if side == "r" else 1, foot_scale)
    for n, (at, sc, al) in enumerate(wisps_at(w, h, len(wisps))):
        ww, wh = r.size["wisp_%d" % n]
        r.P("wisp_%d" % n, "body", at, (ww * 0.5, wh * 0.9), -1, sc, tint=[1.0, 1.0, 1.0, al])
    return r


def wisps_at(w, h, n):
    spots = [((w * 0.12, h * 0.86), 0.62, 0.62), ((w * 0.86, h * 0.84), 0.50, 0.50), ((w * 0.30, h * 0.40), 0.55, 0.45),
             ((w * 0.72, h * 0.42), 0.42, 0.40)]
    return spots[:n]


def freed(r, happy_l, happy_r, eye_at, eye_scale):
    """the freed little one: the same puff washed pale and warm (the smoke has left it) with the happy eyes."""
    body = Image.open(os.path.join(out_dir(r.who), "body.png")).convert("RGBA")
    a = np.array(body).astype(float)
    a[..., :3] = a[..., :3] * 0.30 + np.array([255.0, 238.0, 205.0]) * 0.70
    out = Image.fromarray(a.clip(0, 255).astype("uint8"))
    for name, at in zip((happy_l, happy_r), eye_at):
        e = Image.open(os.path.join(out_dir(r.who), name + ".png")).convert("RGBA")
        e = e.resize((max(1, int(e.width * eye_scale)), max(1, int(e.height * eye_scale))), Image.LANCZOS)
        out.alpha_composite(e, (int(at[0] - e.width * 0.5), int(at[1] - e.height * 0.5)))
    out.save(os.path.join(out_dir(r.who), "released.png"))
    r.size["released"] = out.size
    r.P("released", None, (0, 0), (out.width * 0.5, out.height - 14), 6, 0.8)


def murkling():
    eye_at = [(166, 200), (244, 196)]
    r = puff("murkling", "murkling_v3", 0, {"open": (5, 6), "half": (3, 4), "alert": (1, 2), "happy": (7, 8)}, (11, 12), (9, 10, 13),
             40, eye_at, [(-52, -62), (62, -58)], 0.68, 0.55)
    freed(r, "eye_l_happy", "eye_r_happy", eye_at, 0.68)
    manifest("murkling", r.parts)


def guardian():
    eye_at = [(190, 228), (276, 224)]
    r = puff("guardian", "guardian_v3", 0, {"open": (1, 2), "half": (3, 4), "alert": (1, 2), "happy": (5, 6)}, (9, 10), (7, 8, 11, 12),
             44, eye_at, [(-60, -68), (72, -64)], 0.80, 0.6)
    manifest("guardian", r.parts)


def smoke_fish():
    r = Rig("smoke_fish")
    S = "smoke_fish_v3"
    r.take("body", S, 5)
    for k, i in {"open": 6, "alert": 7, "happy": 8}.items():
        r.take("eye_" + k, S, i)
    for n, i in [("tail", 9), ("dorsal", 10), ("fin", 11), ("belly", 12)]:
        r.take(n, S, i)
    r.P("body", None, (0, -177), (207, 177), 3, 1.0)
    r.P("tail", "body", (128, 182), (292, 184), 1, 0.72)
    r.P("dorsal", "body", (245, 88), (246, 222), 2, 0.58)
    r.P("belly", "body", (200, 272), (66, 14), 2, 0.6)
    r.P("fin", "body", (236, 232), (180, 96), 5, 0.55)
    r.P("eye", "body", (322, 160), None, 4, 0.56, variants={k: "eye_" + k for k in ("open", "alert", "happy")}, default="open")
    manifest("smoke_fish", r.parts)


def pilo_torso(im):
    """the torso picture has the legs painted on it: keep the back, chest and belly; the animated legs hang over the cut."""
    w, h = im.size
    m = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(m)
    d.polygon([(0, 0), (w, 0), (w, 150), (330, 205), (290, 232), (230, 236), (150, 222), (95, 245), (45, 232), (0, 190)], fill=255)
    m = m.filter(ImageFilter.GaussianBlur(5))
    a = np.array(im).astype(float)
    a[..., 3] *= np.array(m).astype(float) / 255.0
    return Image.fromarray(a.clip(0, 255).astype("uint8"))


def pilo():
    r = Rig("pilo")
    B = "pilo_body_v3"
    F = "pilo_face_v3"
    r.take("torso", B, 3, fn=pilo_torso)
    r.take("head", B, 0)
    r.take("ear_n", B, 1)
    r.take("ear_f", B, 2)
    r.take("fore_up", B, 4)
    r.take("fore_low", B, 5)
    r.take("hind_up", B, 6)
    r.take("hind_low", B, 7)
    r.take("tail_1", B, 9)
    r.take("tail_2", B, 8)
    r.take("tail_3", B, 10, fn=lambda im: im.transpose(Image.FLIP_LEFT_RIGHT))
    eyes = {"open": 0, "half": 1, "closed": 2, "wide": 3, "happy": 4, "sad": 5, "scared": 6, "focus": 7}
    for k, i in eyes.items():
        r.take("eye_" + k, F, i)
    mouths = {"closed": 8, "open": 9, "eat": 10, "tongue": 11, "whimper": 12, "grin": 15}
    for k, i in mouths.items():
        r.take("mouth_" + k, F, i)
    FAR = [0.78, 0.66, 0.6, 1.0]
    # the torso is the root; its pivot is the middle of the belly, 167 rig px above the ground
    r.P("torso", None, (0, -167), (190, 160), 10, 1.0)
    for name, at, up, low, upl, lowp, su, sl in [
            ("fore", (252, 170), "fore_up", "fore_low", (112, 40), (50, 45), 0.40, 0.40),
            ("hind", (92, 165), "hind_up", "hind_low", (118, 60), (68, 42), 0.46, 0.38)]:
        for side, dx, z, tint in [("n", 0, 12, None), ("f", 46, 4, FAR)]:
            a = (at[0] + dx, at[1] - (8 if side == "f" else 0))
            r.P("%s_%s" % (name, side), "torso", a, upl, z, su, pic=up, tint=tint)
            knee = (88, 205) if name == "fore" else (80, 228)
            r.P("%s_low_%s" % (name, side), "%s_%s" % (name, side), knee, lowp, z + 1 if side == "n" else z - 1, sl, pic=low, tint=tint)
    # each segment lies UNDER the one before it, so the cut end of a segment never shows; the rest angles curl the tail up
    r.P("tail_1", "torso", (52, 108), (270, 98), 8, 0.46, rest=0.55)
    r.P("tail_2", "tail_1", (120, 96), (270, 98), 7, 0.48, rest=0.35)
    r.P("tail_3", "tail_2", (120, 98), (270, 105), 6, 0.50, rest=0.30)
    r.P("head", "torso", (300, 52), (130, 262), 16, 0.86)
    r.P("ear_f", "head", (236, 62), (80, 180), 15, 0.44, pic="ear_f")
    r.P("ear_n", "head", (98, 128), (96, 176), 17, 0.60, pic="ear_n")
    r.P("eye", "head", (212, 156), (112, 122), 18, 0.62, variants={k: "eye_" + k for k in eyes}, default="open")
    r.P("mouth", "head", (252, 232), (110, 66), 19, 0.64, variants={k: "mouth_" + k for k in mouths}, default="closed")
    manifest("pilo", r.parts)


if __name__ == "__main__":
    murkling()
    guardian()
    smoke_fish()
    pilo()
