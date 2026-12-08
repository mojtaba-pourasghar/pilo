#!/usr/bin/env python3
"""TASK_27 / Q48: Arsam's V3 PROFILE rig from arsam_body_profile_v4 + arsam_face_profile_v4 + arsam_hands_v3 + arsam_gear_v3.
Bone names stay those of ArsamRig (the motion code, the scarf springs, the glide wing and the bow drive the new art unchanged).
  python tools/build_rig_arsam_v3.py     -> data/rig_arsam.json, data/bow_arsam.json, art/rig3/arsam/"""
import json, os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

from build_rig_v3 import ROOT, piece, out_dir, res

W = "arsam"
BODY = "arsam_body_profile_v4"
FACE = "arsam_face_profile_v4"
GEAR = "arsam_gear_v3"
HANDS = "arsam_hands_v3"


def load(sheet, i):
    return Image.open(piece(sheet, i)).convert("RGBA")


SKIN_FROM = np.array([243.0, 154.0, 90.0])      # the skin of the sheets: strongly orange in the game's light
SKIN_TO = np.array([221.0, 156.0, 116.0])       # Q54: a natural peach-brown, the same for the head, the face, arms, hands and legs
SKIN_PARTS = ("head", "neck", "upper", "fore", "thigh", "shin", "hand_", "eye_", "mouth_")


def peach(im):
    a = np.array(im.convert("RGBA")).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    # how much a pixel is skin: orange hue, light enough (hair and leather are darker, cloth is paler, the scarf yellower)
    w = np.clip((r - 150.0) / 35.0, 0, 1) * np.clip((r - g - 38.0) / 20.0, 0, 1) * np.clip((g - b - 12.0) / 18.0, 0, 1)
    w *= np.clip((150.0 - (g - b) - 40.0) / 25.0, 0, 1) * np.clip((r - g - (g - b) * 0.9) / 14.0, 0, 1)
    a[..., :3] = a[..., :3] * (1.0 + (SKIN_TO / SKIN_FROM - 1.0) * w[..., None])
    return Image.fromarray(a.clip(0, 255).astype("uint8"))


def save(im, name):
    if name.startswith(SKIN_PARTS) and name != "head34":     # head34 is composed from pieces already changed
        im = peach(im)
    im.save(os.path.join(out_dir(W), name + ".png"))
    return im.size


def repaint(a, bad):
    """the pixels in `bad` take the colour of the nearest good opaque pixel (their alpha stays)."""
    good = (a[..., 3] > 200) & ~bad
    idx = ndi.distance_transform_edt(~good, return_distances=False, return_indices=True)
    a[bad, :3] = a[idx[0][bad], idx[1][bad], :3]
    return a


def despeck(im, edge=9):
    """pale flecks left on the outline of the hair (and the white gloss of the brows) -> the colour next to them."""
    a = np.array(im)
    rgb = a[..., :3].astype(int)
    near = ndi.distance_transform_edt(a[..., 3] > 200) <= edge
    pale = (rgb.min(-1) > 105) & (rgb.max(-1) - rgb.min(-1) < 75)
    return Image.fromarray(repaint(a, near & pale & (a[..., 3] > 0)))


def brow(im):
    a = np.array(im)
    rgb = a[..., :3].astype(int)
    pale = ndi.binary_dilation((rgb.min(-1) > 110) & (a[..., 3] > 0), iterations=2)
    good = (a[..., 3] > 200) & ~pale & (rgb[..., 0] < 130)          # the dark of the brow itself
    idx = ndi.distance_transform_edt(~good, return_distances=False, return_indices=True)
    a[pale, :3] = a[idx[0][pale], idx[1][pale], :3]
    return Image.fromarray(a)


def torso():
    """the shirt without the baked yellow collar (the sprung scarf is its own part) and without the baked sleeve stub (the animated
    arm replaces it); the hanging hourglass stays."""
    a = np.array(load(BODY, 2))
    h, w = a.shape[:2]
    r, g, b = [a[..., k].astype(int) for k in range(3)]
    yy, xx = np.mgrid[0:h, 0:w]
    yellow = (yy < 100) & (r > 150) & (g > 100) & (b < 110) & (r - b > 90)
    yellow = ndi.binary_dilation(ndi.binary_opening(yellow), iterations=3) & (yy < 104)
    a[yellow & (yy < 52), 3] = 0                                   # above the shoulders: gone
    a = repaint_cloth(a, yellow & (yy >= 52))
    # the stub of the sleeve: the green cuff becomes shirt, what sticks out behind the back is cut away
    yy2 = yy.astype(float)
    back = 36.0 - (yy2 - 80.0) * 0.10                              # the line of the back
    a[(yy > 90) & (yy < 232) & (xx < back), 3] = 0
    cuff = (yy > 140) & (yy < 232) & (xx < 118) & (g >= r - 12) & (a[..., 3] > 0)
    a = repaint_cloth(a, ndi.binary_dilation(cuff, iterations=3) & (a[..., 3] > 0))
    lab, n = ndi.label(a[..., 3] > 16)
    if n > 1:
        sizes = ndi.sum(np.ones_like(lab), lab, range(1, n + 1))
        a[lab != 1 + int(np.argmax(sizes)), 3] = 0
    return Image.fromarray(a)


def repaint_cloth(a, bad):
    """fill with the cream of the shirt (not the nearest dark outline or green), softly textured by the row below."""
    r, g, b = [a[..., k].astype(int) for k in range(3)]
    cream = (a[..., 3] > 220) & ~bad & (r > 190) & (g > 170) & (b > 120) & (r - b < 100)
    cream = ndi.binary_erosion(cream, iterations=2)
    idx = ndi.distance_transform_edt(~cream, return_distances=False, return_indices=True)
    a[bad, :3] = a[idx[0][bad], idx[1][bad], :3]
    blur = np.dstack([ndi.gaussian_filter(a[..., k].astype(float), 4) for k in range(3)])
    soft = ndi.gaussian_filter(bad.astype(float), 2)[..., None]
    a[..., :3] = (a[..., :3] * (1 - soft) + blur * soft).clip(0, 255).astype("uint8")
    return a


def cut_rows(im, bottom, round_px=36):
    """keep the rows above `bottom`, with a round end (it lies over the next piece of the limb)."""
    a = np.array(im.crop((0, 0, im.width, bottom)))
    xs = np.where(a[bottom - round_px, :, 3] > 128)[0]
    cx, rx = (xs[0] + xs[-1]) / 2.0, (xs[-1] - xs[0]) / 2.0 + 1.0
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    cy = bottom - round_px
    out = (yy > cy) & (((xx - cx) / rx) ** 2 + ((yy - cy) / float(round_px - 1)) ** 2 > 1.0)
    a[out, 3] = 0
    return Image.fromarray(a)


def band(im, top, bottom, feather=14):
    """a cross piece of a hanging cloth with soft ends, for the scarf chain."""
    a = np.array(im.crop((0, top, im.width, bottom))).astype(float)
    ramp = np.ones(a.shape[0])
    ramp[:feather] = np.linspace(0.0, 1.0, feather)
    ramp[-feather:] = np.linspace(1.0, 0.0, feather)
    a[..., 3] *= ramp[:, None]
    return Image.fromarray(a.astype("uint8"))


S_WING = 0.9


def wing_part(k, left=0, right=0, top=0):
    """Q55: a piece of the painted glide wing (art/v3/arsam_scarf_glide_v4); the round green heads of a joint are cut off and the cut
    edge feathered, so the neighbour laid over it makes one cloth."""
    im = Image.open(os.path.join(ROOT, "art", "v3", "arsam_scarf_glide_v4", "%02d.png" % k)).convert("RGBA")
    im = im.crop((left, top, im.width - right, im.height))
    a = np.array(im).astype(float)
    if left:
        a[:, :10, 3] *= np.linspace(0.0, 1.0, 10)[None, :]
    if right:
        a[:, -10:, 3] *= np.linspace(1.0, 0.0, 10)[None, :]
    return Image.fromarray(a.clip(0, 255).astype("uint8"))


def skin_match(im, want):
    """pull the skin of a face patch toward the skin of the head (Q48)."""
    a = np.array(im).astype(float)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    skin = (al > 40) & (r > 150) & (r - g > 30) & (g - b > 5) & (g > 80) & (g < 200)
    if skin.sum() < 50:
        return im
    gain = want / np.median(a[skin][:, :3], axis=0)
    gain = 1.0 + (gain - 1.0) * 0.85
    a[skin, :3] = a[skin, :3] * gain
    return Image.fromarray(a.clip(0, 255).astype("uint8"))


def main():
    sizes = {}
    head_im = despeck(load(BODY, 0))
    sizes["head"] = save(head_im, "head")
    torso_im = torso()
    sizes["torso"] = save(torso_im, "torso")
    sizes["hips"] = save(cut_rows(load(BODY, 3), 190, 30), "hips")          # short: the thighs carry the legs of the shorts
    sizes["neck"] = save(load(BODY, 4), "neck")
    sizes["upper"] = save(cut_rows(load(BODY, 5), 262), "upper")          # Q48: half of the long bare arm
    sizes["fore"] = save(load(BODY, 6), "fore")
    sizes["thigh"] = save(cut_rows(load(BODY, 7), 246), "thigh")
    sizes["shin"] = save(load(BODY, 8), "shin")
    boot = load(BODY, 9)
    sizes["boot"] = save(boot.crop((0, boot.height - 283, boot.width, boot.height)), "boot")   # sole at row 280 (ArsamRig.SOLE_Y)
    save(Image.new("RGBA", (4, 4), (0, 0, 0, 0)), "empty")

    want = np.median(np.array(head_im)[196:236, 205:232, :3].reshape(-1, 3).astype(float), axis=0)
    eyes = {"open": 4, "wide": 9, "half": 5, "closed": 6, "wink": 8}
    brows = {"normal": 0, "up": 1, "down": 3}
    mouths = {"smile": 13, "grin": 19, "oh": 18, "shout": 15, "firm": 12}
    face = {}
    for kind, table in (("eye", eyes), ("brow", brows), ("mouth", mouths)):
        for k, i in table.items():
            im = load(FACE, i)
            im = brow(im) if kind == "brow" else skin_match(im, want)
            face[(kind, k)] = save(im, "%s_%s" % (kind, k))

    hands = {"relaxed": 0, "fist": 1, "spread": 2, "point": 3, "palm": 7, "ledge": 4, "string": 5, "fist_tight": 6, "vine": 6, "bow": 6}
    hand_piv = {}
    for k, i in hands.items():
        im = load(HANDS, i)
        sizes["hand_" + k] = save(im, "hand_" + k)
        ys = np.where(np.array(im)[:, 12:44, 3] > 128)[0]
        hand_piv[k] = [34, float(ys.mean())]

    # the scarf: the knot, three middle pieces of one tail and the fringed end; each hangs DOWN from its pivot
    knot = load(GEAR, 0).crop((0, 0, load(GEAR, 0).width, 150))
    sizes["knot"] = save(band(knot, 0, 150, 2), "scarf_knot")
    tail = load(GEAR, 1)
    for k, (t, b) in enumerate([(30, 150), (130, 250), (160, 280)]):
        sizes["scarf_%d" % (k + 1)] = save(band(tail, t, b), "scarf_%d" % (k + 1))
    end = load(GEAR, 3)
    sizes["scarf_4"] = save(end.crop((0, 40, end.width, end.height)), "scarf_4")
    # the glide wing (Q55): left, middle and right pieces end to end, a pointed tail streaming from the rear end (the hands hold the front one)
    sizes["wing_c"] = save(wing_part(1, left=36, right=36), "wing_c")
    sizes["wing_l"] = save(wing_part(0, right=34), "wing_l")
    sizes["wing_r"] = save(wing_part(2, left=34, right=32), "wing_r")
    sizes["wing_tail"] = save(wing_part(5, top=24), "wing_tail")

    # bow and arrow (the bulge toward the target, the arrow pointing right)
    bow = load(GEAR, 5).transpose(Image.FLIP_LEFT_RIGHT)
    save(bow, "bow")
    arrow = load(GEAR, 7).transpose(Image.ROTATE_270)
    save(arrow, "arrow")

    S_HEAD, S_TORSO, S_HIPS, S_LEG, S_BOOT, S_UP, S_FORE, S_HAND = 0.50, 0.72, 0.55, 0.68, 0.55, 0.52, 0.42, 0.27
    S_EYE, S_BROW, S_MOUTH, S_KNOT, S_SCARF = 0.145, 0.15, 0.17, 0.47, 0.55
    FAR = [0.80, 0.76, 0.74, 1.0]
    parts = {}

    def P(name, parent, at, pivot, z, scale, pic="empty", size=(4, 4), rest=0.0, tint=None, variants=None, default=None):
        d = {"parent": parent, "at": list(at), "pivot": list(pivot), "size": list(size), "z": z, "rest_rot": rest, "scale": scale,
             "file": res(W, pic)}
        if tint:
            d["tint"] = tint
        if variants:
            d["variants"] = variants
            d["default"] = default
            d["file"] = variants[default]["file"]
        parts[name] = d

    P("hips", None, (0, -520), (92, 24), 20, S_HIPS, "hips", sizes["hips"])
    for side, ax, z0, tint in [("f", 108, 3, FAR), ("n", 80, 11, None)]:
        P("thigh_" + side, "hips", (ax, 104), (80, 40), z0 + 1, S_LEG, "thigh", sizes["thigh"], tint=tint)
        P("shin_" + side, "thigh_" + side, (62, 206), (64, 40), z0, S_LEG, "shin", sizes["shin"], tint=tint)
        P("boot_" + side, "shin_" + side, (66, 308), (74, 172), z0 + 3, S_BOOT, "boot", sizes["boot"], tint=tint)
    P("torso", "hips", (92, 46), (96, 352), 30, S_TORSO, "torso", sizes["torso"])
    P("torso34", "hips", (92, 46), (96, 352), 31, S_TORSO, "torso", sizes["torso"])
    P("neck", "torso", (92, 66), (58, 118), 29, S_HEAD, "neck", sizes["neck"])

    def head_part(name, z):
        P(name, "neck", (62, 86), (158, 300), z, S_HEAD, "head", sizes["head"],
          variants={k: {"file": res(W, "head"), "pivot": [158, 300]} for k in ("calm", "up", "down")} if name == "head" else None, default="calm")
    head_part("head", 40)

    # the face patches, in head picture px
    EYE_AT, BROW_AT, MOUTH_AT = (226, 202), (232, 172), (240, 249)

    def face_variants(kind, table):
        return {k: {"file": res(W, "%s_%s" % (kind, k)), "pivot": [face[(kind, k)][0] * 0.5, face[(kind, k)][1] * 0.5]} for k in table}
    for sfx in ("", "_up", "_dn"):
        for kind, table, at, z, sc, dflt in [("eye", eyes, EYE_AT, 44, S_EYE, "open"), ("brow", brows, BROW_AT, 43, S_BROW, "normal"),
                                             ("mouth", mouths, MOUTH_AT, 44, S_MOUTH, "smile")]:
            v = face_variants(kind, table)
            P(kind + sfx, "head", at, v[dflt]["pivot"], z, sc, variants=v, default=dflt, size=face[(kind, dflt)])

    # the head of the soft turn: the same profile with its face painted on (the face parts hide with the head)
    comp = Image.open(os.path.join(out_dir(W), "head.png")).convert("RGBA")
    for kind, key, at, sc in [("brow", "normal", BROW_AT, S_BROW), ("eye", "open", EYE_AT, S_EYE), ("mouth", "smile", MOUTH_AT, S_MOUTH)]:
        im = Image.open(os.path.join(out_dir(W), "%s_%s.png" % (kind, key)))
        k = sc / S_HEAD
        im = im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS)
        comp.alpha_composite(im, (int(at[0] - im.width / 2), int(at[1] - im.height / 2)))
    save(comp, "head34")
    P("head34", "neck", (62, 86), (158, 300), 41, S_HEAD, "head34", sizes["head"])

    for k in range(1, 5):                                             # the hair is part of the head picture: no loose curls
        P("curl_%d" % k, "head", (60 + 50 * k, 70), (2, 2), 39, 0.1)

    for side, ax, z0, tint in [("f", 108, 8, FAR), ("n", 84, 51, None)]:
        P("sleeve_" + side, "torso", (ax, 118), (78, 52), z0 + 2, S_UP, "upper", sizes["upper"], tint=tint)
        P("shirt_" + side, "sleeve_" + side, (78, 30), (2, 2), z0 + 1, 0.3, tint=tint)
        P("forearm_" + side, "sleeve_" + side, (80, 226), (48, 34), z0, S_FORE, "fore", sizes["fore"], tint=tint)
        P("elbow_cap_" + side, "sleeve_" + side, (80, 226), (2, 2), z0 + 3, 0.1, tint=tint)
        P("hand_" + side, "forearm_" + side, (48, 276), hand_piv["relaxed"], z0 + 1, S_HAND, size=sizes["hand_relaxed"], rest=1.5708, tint=tint,
          variants={k: {"file": res(W, "hand_" + k), "pivot": hand_piv[k]} for k in hands}, default="relaxed")

    P("strap", "torso", (100, 80), (2, 2), 33, 0.4)
    P("bag", "strap", (2, 2), (2, 2), 47, 0.3)                        # the pouch is painted on the hips
    P("hourglass", "torso", (160, 150), (2, 2), 54, 0.3)               # the hourglass is painted on the shirt

    kw, kh = sizes["knot"]
    P("scarf_knot", "neck", (60, 122), (kw * 0.50, 84), 45, S_KNOT, "scarf_knot", sizes["knot"])
    prev = ("scarf_knot", (kw * 0.30, 96))
    for k, rest in zip(range(1, 5), (0.33, 0.0, 0.0, 0.0)):
        sw, sh = sizes["scarf_%d" % k]
        P("scarf_%d" % k, prev[0], prev[1], (sw * 0.5, 14), 2, S_SCARF * (0.9 if k < 4 else 0.8), "scarf_%d" % k, (sw, sh), rest=rest)
        prev = ("scarf_%d" % k, (sw * 0.5, sh - 22))

    cw, ch = sizes["wing_c"]
    lw, lh = sizes["wing_l"]
    tw, th = sizes["wing_tail"]
    P("wing_c", "torso", (66, 96), (cw * 0.5, 52), 3, S_WING, "wing_c", sizes["wing_c"])
    P("wing_l", "wing_c", (12, 52), (lw - 10, 132), 2, S_WING, "wing_l", sizes["wing_l"])
    P("wing_r", "wing_c", (cw - 12, 52), (10, 132), 2, S_WING, "wing_r", sizes["wing_r"])
    P("wing_tl", "wing_l", (24, 48), (tw * 0.5, 10), 4, S_WING * 0.62, "wing_tail", sizes["wing_tail"], rest=1.15)

    data = {"who": W, "facing": "right", "units": "rig px = V3 piece px * part scale; ground y=0, up is negative", "parts": parts}
    json.dump(data, open(os.path.join(ROOT, "data", "rig_arsam.json"), "w"), indent=1)
    print("wrote data/rig_arsam.json", len(parts), "parts")

    bj = os.path.join(ROOT, "data", "bow_arsam.json")
    d = json.load(open(bj))
    al = np.array(bow)[..., 3] > 128
    ys = np.where(al.any(1))[0]
    top = [float(np.where(al[ys[0] + 6])[0].mean()), float(ys[0] + 6)]
    bot = [float(np.where(al[ys[-1] - 6])[0].mean()), float(ys[-1] - 6)]
    mid = bow.height // 2
    grip = [float(np.where(al[mid])[0].mean()), float(mid)]
    for k in ("rest", "pull", "release"):
        d["bows"][k] = {"file": res(W, "bow"), "size": list(bow.size), "top": top, "bottom": bot, "grip": grip}
    d["arrow"] = {"file": res(W, "arrow"), "size": list(arrow.size)}
    # the light of the flying arrow and of its arrival: the old pictures kept a hard white cut-out round the glow. Only the golden
    # light stays (how much blue is missing), softly.
    for k in ("flight", "flight2", "hit", "fade"):
        g = np.array(Image.open(os.path.join(ROOT, "art", "bow", k + ".png")).convert("RGBA")).astype(float)
        warm = np.clip((250.0 - g[..., 2]) / 130.0, 0.0, 1.0)
        g[..., 3] = ndi.gaussian_filter(g[..., 3] * warm, 2.0)
        save(Image.fromarray(g.clip(0, 255).astype("uint8")), "arrow_" + k)
        d[k]["file"] = res(W, "arrow_" + k)
    json.dump(d, open(bj, "w"), indent=1)
    print("wrote data/bow_arsam.json", bow.size, arrow.size)


if __name__ == "__main__":
    main()
