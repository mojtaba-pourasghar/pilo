#!/usr/bin/env python3
"""Step 129 (Q174 rows 5 and 7): the human helpers that have no art yet, as PLACEHOLDER part rigs made from the heroes' own painted
parts (art/rig3/grandfather, art/rig3/arsam, from art_in/ch01/characters): other hair, clothes and colours, the same joints and the
same proportions, so they walk, breathe, jump and work with the heroes' own rig code (GrandfatherRig / ArsamRig). Never final art
(rule 10): the owner's own sheets replace the pictures, file for file.
Also "grandfather_v6": the young grandfather from level 2 on (raven hair, crimson cape), so he and Arsam are told apart at a glance.
Writes art/rig3/<id>/*.png and data/rig_<id>.json. Needs numpy and opencv."""
import json, os
import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
SHEETS = os.path.join(ROOT, "..", "art_in", "ch01", "characters")

# hair / vest / ... : a target colour; the shading of the painting stays (its value and part of its saturation)
WHO = {
    "grandfather_v6": {"base": "grandfather", "hair": "1d1a22", "hair_v": 0.8, "cape": "9c2a30", "neck": "b0302f", "trousers": "4a4446", "band": True, "pony": True},
    "tamrel": {"base": "grandfather", "hair": "b4531f", "hair_v": 2.0, "beard": True, "vest": "c98a2e", "trousers": "5d6b45", "sleeve": "e6d7b0"},
    "fenwyl": {"base": "grandfather", "hair": "d9d6cc", "hair_v": 2.7, "beard": True, "vest": "3f8f78", "cape": "3a7f6a", "hood": "357461", "trousers": "6d6a5a"},
    "kimar": {"base": "grandfather", "hair": "2c2622", "hair_v": 1.0, "skin": 0.72, "vest": "2f8d9c", "sleeve": "f0c070", "trousers": "3b5360", "pony": True},
    "zago": {"base": "grandfather", "hair": "d6a544", "hair_v": 2.3, "vest": "7a4a86", "cape": "e0a83a", "trousers": "6b4a35", "pony": True},
    "dravo": {"base": "grandfather", "hair": "2a2422", "hair_v": 1.0, "beard": True, "skin": 0.62, "vest": "a8432f", "sleeve": "8d8a86", "trousers": "3c3a40"},
    "quorin": {"base": "arsam", "hair": "d8b060", "hair_v": 2.0, "tunic": "4f7fb8", "trim": "e8e0c8", "trousers": "42506b", "scarf": "2f4a78"},
    "perin": {"base": "arsam", "hair": "2b2530", "hair_v": 0.75, "skin": 0.8, "tunic": "d8973a", "trim": "5b3f86", "trousers": "5a4a5e", "scarf": "7a56a8"},
    "tasho": {"base": "arsam", "hair": "8d2f1c", "hair_v": 1.25, "tunic": "c94f36", "trim": "2f3c34", "trousers": "3f4a3f", "scarf": "3f8f5a"},
}


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (4, 2, 0)], np.float32)      # BGR


def hsv(im):
    h = cv2.cvtColor(im[:, :, :3], cv2.COLOR_BGR2HSV).astype(np.float32)
    return h[:, :, 0] * 2.0, h[:, :, 1] / 255.0, h[:, :, 2] / 255.0


def soft(mask, k=3):
    return cv2.GaussianBlur(mask.astype(np.float32), (k, k), 0)


def dye(im, mask, colour, gain=None):
    """the masked cloth / hair takes `colour`; its light and dark strokes stay"""
    out = im.astype(np.float32).copy()
    grey = cv2.cvtColor(im[:, :, :3], cv2.COLOR_BGR2GRAY).astype(np.float32)
    on = mask & (im[:, :, 3] > 40)
    if not on.any():
        return im
    mean = max(12.0, float(np.median(grey[on])))
    k = (grey / mean) if gain is None else np.clip(grey * gain / max(1.0, float(rgb(colour).mean())), 0.0, 1.9)
    k = np.clip(k, 0.25, 1.75)[..., None]
    new = np.clip(rgb(colour)[None, None, :] * k, 0, 255)
    m = soft(mask)[..., None]
    out[:, :, :3] = out[:, :, :3] * (1 - m) + new * m
    return out.astype(np.uint8)


def load(who, name):
    return cv2.imread(os.path.join(ROOT, "art", "rig3", who, name + ".png"), cv2.IMREAD_UNCHANGED)


def is_skin(im):
    h, s, v = hsv(im)
    return ((h < 34) | (h > 345)) & (s > 0.24) & (s < 0.68) & (v > 0.62)


def darker_skin(im, k):
    m = soft(is_skin(im))[..., None]
    tint = np.array([0.80, 0.9, 1.0], np.float32) * k
    out = im.astype(np.float32)
    out[:, :, :3] = out[:, :, :3] * (1 - m) + out[:, :, :3] * tint * m
    return np.clip(out, 0, 255).astype(np.uint8)


def poly_mask(im, pts):
    m = np.zeros(im.shape[:2], np.uint8)
    cv2.fillPoly(m, [np.array(pts, np.int32)], 1)
    return m.astype(bool)


def clone_hair(im, mask, src_xy):
    """hair strokes of the same head, laid over `mask` (tiled from a patch at src_xy = x0, y0, x1, y1, mirrored so no seam shows)"""
    x0, y0, x1, y1 = src_xy
    p = im[y0:y1, x0:x1, :3]
    p = np.concatenate([p, p[:, ::-1]], 1)
    p = np.concatenate([p, p[::-1]], 0)
    H, W = im.shape[:2]
    t = np.tile(p, (H // p.shape[0] + 1, W // p.shape[1] + 1, 1))[:H, :W].astype(np.float32)
    m = soft(mask, 5)[..., None]
    out = im.astype(np.float32)
    out[:, :, :3] = out[:, :, :3] * (1 - m) + t * m
    return out.astype(np.uint8)


def gf_head(c):
    im = load("grandfather", "head")
    if not c.get("band"):
        im = clone_hair(im, poly_mask(im, [(24, 104), (96, 78), (148, 62), (160, 46), (190, 44), (200, 58), (200, 96), (186, 97), (170, 96), (146, 92), (100, 104), (28, 124)]), (70, 22, 150, 58))
        front = poly_mask(im, [(192, 20), (231, 20), (231, 125), (197, 125), (199, 88)])
        im = clone_hair(im, front & (im[:, :, 3] > 0), (70, 22, 150, 58))
        im[:, :, 3] = np.where(poly_mask(im, [(200, 0), (231, 0), (231, 125), (199, 125), (206, 86), (211, 62), (206, 40)]), 0, im[:, :, 3])
    h, s, v = hsv(im)
    skin = is_skin(im)
    gold = ((h > 28) & (h < 58) & (s > 0.45) & (v > 0.4)) if c.get("band") else np.zeros(h.shape, bool)
    band = poly_mask(im, [(24, 104), (96, 78), (148, 62), (160, 40), (231, 40), (231, 112), (186, 97), (146, 92), (100, 104), (28, 124)]) if c.get("band") else np.zeros(h.shape, bool)
    hair = (v < 0.52) & ~skin & ~gold & ~band
    hair &= ~poly_mask(im, [(66, 105), (100, 105), (100, 165), (66, 165)]) | (v < 0.3)      # (the shadows of the ear stay skin)
    if c.get("beard"):
        jaw = poly_mask(im, [(96, 126), (108, 128), (112, 150), (128, 168), (150, 176), (166, 174), (180, 188), (180, 219), (150, 219), (118, 208), (98, 178)])
        im = clone_hair(im, jaw & (im[:, :, 3] > 0), (18, 130, 66, 178))
        hair |= jaw
    im = dye(im, hair, c["hair"], c["hair_v"])
    return im


def cloth(im, lo, hi):
    h, s, v = hsv(im)
    return (h > lo) & (h < hi) & (s > 0.12)


def save(who, name, im):
    d = os.path.join(ROOT, "art", "rig3", who)
    os.makedirs(d, exist_ok=True)
    cv2.imwrite(os.path.join(d, name + ".png"), im)
    return "res://art/rig3/%s/%s.png" % (who, name)


def build(who, c):
    base = c["base"]
    rig = json.load(open(os.path.join(ROOT, "data", "rig_%s.json" % base)))
    made = {}

    def put(name, im):
        if "skin" in c:
            im = darker_skin(im, c["skin"])
        made["res://art/rig3/%s/%s.png" % (base, name)] = save(who, name, im)

    if base == "grandfather":
        put("head", gf_head(c))
        pony = load(base, "pony")
        if c.get("pony"):
            put("pony", dye(pony, np.ones(pony.shape[:2], bool), c["hair"], c["hair_v"]))
        else:
            rig["parts"]["pony"]["file"] = "res://art/rig3/grandfather/empty.png"
        if "vest" in c:
            for n in ("torso", "upper"):
                im = load(base, n)
                put(n, dye(im, cloth(im, 140, 230), c["vest"]))
        for n in ("upper", "fore") + (("torso",) if "sleeve" in c else ()):
            im = cv2.imread(os.path.join(ROOT, "art", "rig3", who, n + ".png"), cv2.IMREAD_UNCHANGED)
            if im is None or "vest" not in c:
                im = load(base, n)
            if "sleeve" in c:
                h, s, v = hsv(im)
                im = dye(im, (s < 0.42) & (v > 0.5) & (h < 60) & ~((h < 26) & (s > 0.3)), c["sleeve"])
            if "sleeve" in c or "skin" in c:
                put(n, im)
        for n in ("cape_3", "cape_4"):
            if "cape" in c:
                im = load(base, n)
                put(n, dye(im, cloth(im, 80, 230) | (hsv(im)[1] < 0.2), c["cape"]))
        if "cape" not in c:
            for v in rig["parts"]["cape"]["variants"].values():
                v["file"] = "res://art/rig3/grandfather/empty.png"
            rig["parts"]["cape"]["file"] = "res://art/rig3/grandfather/empty.png"
        for n in ("thigh", "shin", "pelvis"):
            im = load(base, n)
            h, s, v = hsv(im)
            m = (v < 0.62) & (s < 0.62) & ~((h > 30) & (s > 0.5)) if n == "pelvis" else np.ones(h.shape, bool)
            if n == "pelvis":
                m &= poly_mask(im, [(14, 96), (250, 96), (255, 302), (0, 302)]) | (cloth(im, 140, 230))
            put(n, dye(im, m, c["trousers"]))
        if "skin" in c:
            for p in ("hand_n", "eye", "mouth"):
                for v in rig["parts"][p]["variants"].values():
                    n = os.path.basename(v["file"])[:-4]
                    if n != "empty":
                        put(n, load(base, n))
    else:
        for n in ("head", "head34"):
            im = load(base, n)
            h, s, v = hsv(im)
            put(n, dye(im, (v < 0.55) & ~is_skin(im) & ~poly_mask(im, [(195, 150), (301, 150), (301, 322), (195, 322)]) , c["hair"], c["hair_v"]))
        for n in ("torso", "upper"):
            im = load(base, n)
            h, s, v = hsv(im)
            trim = (h > 60) & (h < 150) & (s > 0.15)
            cream = (s < 0.45) & (v > 0.55) & (h < 60) & ~((h < 24) & (s > 0.3))
            put(n, dye(dye(im, cream, c["tunic"]), trim, c["trim"]))
        for n in ("hips", "thigh"):
            im = load(base, n)
            h, s, v = hsv(im)
            put(n, dye(im, ~is_skin(im) & (v < 0.72), c["trousers"]))
        for n in ("scarf_knot", "scarf_1", "scarf_2", "scarf_3", "scarf_4"):
            im = load(base, n)
            put(n, dye(im, np.ones(im.shape[:2], bool), c["scarf"]))
        for n in ("brow_normal", "brow_up", "brow_down"):
            im = load(base, n)
            put(n, dye(im, np.ones(im.shape[:2], bool), c["hair"], c["hair_v"] * 0.8))
        if "skin" in c:
            for n in ("neck", "fore", "shin", "thigh", "upper"):
                im = cv2.imread(os.path.join(ROOT, "art", "rig3", who, n + ".png"), cv2.IMREAD_UNCHANGED)
                if im is None or n not in ("thigh", "upper"):
                    put(n, load(base, n))
            for v in rig["parts"]["hand_n"]["variants"].values():
                n = os.path.basename(v["file"])[:-4]
                if n != "empty":
                    put(n, load(base, n))
    if "hood" in c:
        sheet = cv2.imread(os.path.join(SHEETS, "grandfather_side_cape_v6.png"), cv2.IMREAD_UNCHANGED)
        k = sheet.shape[1] / 600.0
        im = sheet[int(10 * k):int(132 * k), int(6 * k):int(98 * k)]
        if im.shape[2] == 3:
            im = np.dstack([im, np.full(im.shape[:2], 255, np.uint8)])
        im = im.copy()
        paper = (im[:, :, :3].min(2) > 225).astype(np.uint8)                  # (the sheet has a white ground: only what touches the edge goes)
        work = np.pad(paper, 1, constant_values=1)
        n, lab = cv2.connectedComponents(work, connectivity=4)
        im[:, :, 3] = np.where(cv2.dilate((lab[1:-1, 1:-1] == lab[0, 0]).astype(np.uint8), np.ones((3, 3), np.uint8)) > 0, 0, im[:, :, 3])
        n, lab, st, _ = cv2.connectedComponentsWithStats((im[:, :, 3] > 30).astype(np.uint8))
        im[:, :, 3] = np.where(lab == 1 + int(np.argmax(st[1:, 4])), im[:, :, 3], 0)
        h = 400
        im = cv2.resize(im, (int(im.shape[1] * h / im.shape[0]), h), interpolation=cv2.INTER_AREA)
        inner = hsv(im)[1] > 0.75
        im = dye(dye(im, ~inner, c["hood"]), inner, "2c4a44")
        f = save(who, "hood", im)
        rig["parts"]["hood"] = {"parent": "head", "at": [96, 146], "pivot": [im.shape[1] * 0.47, 205], "size": [im.shape[1], h], "z": 38, "rest_rot": 0.0, "scale": 0.55, "file": f}

    if "neck" in c:                                            # a wound neck scarf (Arsam's knot, dyed)
        im = load("arsam", "scarf_knot")
        f = save(who, "neck_scarf", dye(im, np.ones(im.shape[:2], bool), c["neck"]))
        rig["parts"]["neck_scarf"] = {"parent": "torso", "at": [146, 44], "pivot": [92, 84], "size": [185, 150], "z": 45, "rest_rot": 0.0, "scale": 0.5, "file": f}

    def swap(o):
        if isinstance(o, dict):
            return {k: swap(v) for k, v in o.items()}
        if isinstance(o, list):
            return [swap(v) for v in o]
        return made.get(o, o) if isinstance(o, str) else o

    rig = swap(rig)
    rig["who"] = who
    rig["base"] = base
    rig["note"] = "PLACEHOLDER (rule 10), step 129: made by tools/build_helper_rigs.py from the parts of " + base
    json.dump(rig, open(os.path.join(ROOT, "data", "rig_%s.json" % who), "w"), ensure_ascii=False, indent=1)
    print(who, len(made), "pictures")


for w, c in WHO.items():
    build(w, c)
