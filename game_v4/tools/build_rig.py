#!/usr/bin/env python3
"""TASK_01 step 1: parts manifest. Cuts the painted parts sheets of art_proc/ch01 into named parts and writes
game_v4/data/rig_<who>.json + game_v4/art/rig/<who>/<part>.png + a labelled contact sheet.

    python3 game_v4/tools/build_rig.py arsam            # one rig (default: all)
    python3 game_v4/tools/build_rig.py --contact-only

Each part: sheet + piece index (slice_sheet.py order: rows top->bottom, left->right), an optional crop box,
and, in the CROPPED picture's pixels: pivot (the joint, where the part turns), parent + `at` (the point of the
parent's picture where this joint sits), z (draw order) and rest_rot (radians; the picture's own tilt).
A part without parent hangs from the rig root (feet on the ground, y up is negative). Facing right.
The raw sheets are never touched."""
import json, os, sys
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
import slice_sheet  # noqa: E402

SRC = os.path.join(ROOT, "art_proc", "ch01")
OUT_ART = os.path.join(ROOT, "game_v4", "art", "rig")
OUT_DATA = os.path.join(ROOT, "game_v4", "data")
CONTACT = os.path.join(ROOT, "docs", "screens", "task01")

# name: (sheet, idx, crop|None, pivot, parent, at, z, rest_rot)  - Arsam: see build_rig_arsam.py
# first pass (joints tuned when each rig is animated: steps 3-4). Indices follow slice_sheet.py at the sheet's dil.
GRANDFATHER = {
    "sheet_dil": 3, "sheet_min": 600,
    "parts": {
        "hips":     ("characters/grandfather_young_parts_v2", 5, None, (110, 40), None, (0, -640), 20, 0.0),
        "thigh_b":  ("characters/grandfather_young_parts_v2", 19, None, (67, 12), "hips", (80, 130), 8, 0.0),
        "boot_b":   ("characters/grandfather_young_parts_v2", 26, None, (58, 18), "thigh_b", (67, 168), 6, 0.0),
        "thigh_f":  ("characters/grandfather_young_parts_v2", 20, None, (55, 12), "hips", (140, 130), 12, 0.0),
        "boot_f":   ("characters/grandfather_young_parts_v2", 27, None, (55, 18), "thigh_f", (55, 170), 10, 0.0),
        "cape_b":   ("characters/grandfather_young_parts_v2", 6, None, (96, 8), "torso", (80, 40), 10, 0.0),
        "cape_f":   ("characters/grandfather_young_parts_v2", 7, None, (95, 8), "torso", (225, 40), 11, 0.0),
        "torso":    ("characters/grandfather_young_parts_v2", 4, None, (152, 235), "hips", (110, 40), 30, 0.0),
        "head":     ("characters/grandfather_young_parts_v2", 0, None, (66, 150), "torso", (152, 45), 40, 0.0),
        "hair":     ("characters/grandfather_young_parts_v2", 1, None, (95, 100), "head", (62, 50), 45, 0.0),
        "goggles":  ("characters/grandfather_young_parts_v2", 2, None, (64, 18), "head", (66, 36), 46, 0.0),
        "upper_b":  ("characters/grandfather_young_parts_v2", 10, (0, 0, 120, 175), (60, 22), "torso", (32, 95), 18, 0.0),
        "fore_b":   ("characters/grandfather_young_parts_v2", 12, None, (62, 12), "upper_b", (60, 160), 19, 0.0),
        "upper_f":  ("characters/grandfather_young_parts_v2", 8, (0, 0, 117, 175), (55, 22), "torso", (272, 95), 50, 0.0),
        "fore_f":   ("characters/grandfather_young_parts_v2", 11, None, (50, 12), "upper_f", (58, 160), 53, 0.0),
        "belt":     ("characters/grandfather_young_parts_v2", 30, None, (120, 30), "hips", (110, 40), 33, 0.0),
    },
}

TIKKIT = {
    "sheet_dil": 3, "sheet_min": 600,
    "parts": {
        "body":      ("characters/tikkit_parts_v2", 2, None, (170, 215), None, (0, -300), 20, 0.0),
        "tail":      ("characters/tikkit_parts_v2", 24, None, (20, 160), "body", (70, 350), 4, 0.0),
        "wing_l1":   ("characters/tikkit_parts_v2", 0, None, (212, 188), "body", (90, 170), 6, 0.0),
        "wing_l2":   ("characters/tikkit_parts_v2", 5, None, (212, 38), "body", (95, 215), 5, 0.0),
        "wing_l3":   ("characters/tikkit_parts_v2", 8, None, (165, 20), "body", (100, 255), 4, 0.0),
        "wing_r1":   ("characters/tikkit_parts_v2", 1, None, (20, 188), "body", (250, 170), 6, 0.0),
        "wing_r2":   ("characters/tikkit_parts_v2", 6, None, (14, 38), "body", (245, 215), 5, 0.0),
        "wing_r3":   ("characters/tikkit_parts_v2", 9, None, (12, 20), "body", (240, 255), 4, 0.0),
        "dial":      ("characters/tikkit_parts_v2", 3, None, (151, 153), "body", (170, 262), 10, 0.0),
        "hour_hand": ("characters/tikkit_parts_v2", 4, None, (30, 185), "dial", (151, 153), 12, -0.5),
        "minute_hand": ("characters/tikkit_parts_v2", 7, None, (30, 118), "dial", (151, 153), 13, 1.2),
        "eye_l":     ("characters/tikkit_parts_v2", 16, None, (73, 73), "body", (115, 145), 14, 0.0),
        "eye_r":     ("characters/tikkit_parts_v2", 17, None, (73, 73), "body", (240, 145), 14, 0.0),
        "brow_l":    ("characters/tikkit_parts_v2", 10, None, (32, 14), "body", (115, 62), 15, 0.0),
        "brow_r":    ("characters/tikkit_parts_v2", 11, None, (32, 14), "body", (240, 62), 15, 0.0),
        "paw_l":     ("characters/tikkit_parts_v2", 22, None, (78, 12), "body", (110, 405), 8, 0.0),
        "paw_r":     ("characters/tikkit_parts_v2", 23, None, (76, 12), "body", (235, 405), 8, 0.0),
    },
}

_cache = {}


def pieces(sheet, dil, minarea=900):
    key = (sheet, dil, minarea)
    if key not in _cache:
        tmp = os.path.join("/tmp", "rig_slice_%s_%d_%d" % (sheet.replace("/", "_"), dil, minarea))
        slice_sheet.run(os.path.join(SRC, sheet + ".png"), tmp, dil, minarea)
        _cache[key] = tmp
    return _cache[key]


def cuff_pivot(im):
    """The wrist of a hand picture: the centre of its green cuff (left end)."""
    import numpy as np
    a = np.asarray(im).astype(int)
    green = (a[..., 3] > 100) & (a[..., 1] > a[..., 0] + 8) & (a[..., 1] > a[..., 2] + 20)
    green[:, 140:] = False
    ys, xs = np.where(green)
    if len(xs) == 0:
        return (30, im.height // 2)
    return (int(xs.mean()), int(ys.mean()))


def build_variant_part(name, e, out_dir, manifest, spec):
    """A part with swappable pictures (eyes, mouths, brows, hands): e = {variants: {vname: (sheet, idx, crop, pivot)}, parent, at, z, rest, scale}."""
    variants = {}
    for vname, (sheet, idx, crop, pivot) in e["variants"].items():
        if callable(sheet):          # a picture made by code from other pieces (eyelids, blanks)
            im = sheet().convert("RGBA")
            sheet, idx = "generated", 0
        else:
            im = Image.open(os.path.join(pieces(sheet, spec.get("sheet_dil", 10), spec.get("sheet_min", 900)), "%02d.png" % idx)).convert("RGBA")
        if crop:
            im = im.crop(crop)
        im = spec.get("post", {}).get(name, lambda x: x)(im)
        im = drop_strays(im)
        if pivot == "cuff":
            pivot = cuff_pivot(im)
        elif pivot == "center":
            pivot = (im.width // 2, im.height // 2)
        im.save(os.path.join(out_dir, "%s_%s.png" % (name, vname)))
        variants[vname] = {"file": "res://art/rig/%s/%s_%s.png" % (manifest["who"], name, vname), "size": list(im.size),
                           "pivot": list(pivot), "source": "%s#%02d" % (sheet, idx)}
    first = next(iter(variants.values()))
    manifest["parts"][name] = {"file": first["file"], "size": first["size"], "pivot": first["pivot"], "parent": e["parent"],
                               "at": list(e["at"]), "z": e["z"], "rest_rot": e.get("rest", 0.0), "variants": variants,
                               "default": next(iter(variants)), "tint": e.get("tint")}


def drop_strays(im, keep=0.08):
    """Neighbouring pieces' fragments that the slicer's box caught: drop alpha islands smaller than `keep` of the biggest."""
    import numpy as np
    from scipy import ndimage as ndi
    a = np.asarray(im).copy()
    lab, n = ndi.label(ndi.binary_dilation(a[..., 3] > 25, iterations=2))
    if n < 2:
        return im
    sizes = ndi.sum(np.ones_like(lab), lab, range(1, n + 1))
    for i, sz in enumerate(sizes, 1):
        if sz < keep * sizes.max():
            a[..., 3] = np.where(lab == i, 0, a[..., 3])
    return Image.fromarray(a)


def build(who, spec):
    out_dir = os.path.join(OUT_ART, who); os.makedirs(out_dir, exist_ok=True)
    manifest = {"who": who, "facing": "right", "units": "source px of art_proc/ch01 sheets; ground y=0, up is negative", "parts": {}}
    for name, entry in spec["parts"].items():
        if isinstance(entry, dict):
            build_variant_part(name, entry, out_dir, manifest, spec)
            continue
        sheet, idx, crop, pivot, parent, at, z, rest = entry
        if idx is None:      # a hand-set box in the sheet's own pixels (pieces the slicer merges)
            im = Image.open(os.path.join(SRC, sheet + ".png")).convert("RGBA").crop(crop)
        else:
            im = Image.open(os.path.join(pieces(sheet, spec.get("sheet_dil", 10), spec.get("sheet_min", 900)), "%02d.png" % idx)).convert("RGBA")
            if crop:
                im = im.crop(crop)
        im = spec.get("post", {}).get(name, lambda x: x)(im)
        im = drop_strays(im)
        im.save(os.path.join(out_dir, name + ".png"))
        manifest["parts"][name] = {"file": "res://art/rig/%s/%s.png" % (who, name), "size": list(im.size), "pivot": list(pivot),
                                   "parent": parent, "at": list(at), "z": z, "rest_rot": rest, "source": "%s#%s" % (sheet, "box" if idx is None else "%02d" % idx)}
        if name in spec.get("tints", {}):
            manifest["parts"][name]["tint"] = spec["tints"][name]
    for n, sc in spec.get("scales", {}).items():
        manifest["parts"][n]["scale"] = sc
    with open(os.path.join(OUT_DATA, "rig_%s.json" % who), "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=1)
    contact(who, manifest)
    print(who, len(manifest["parts"]), "parts")


def contact(who, manifest):
    names = list(manifest["parts"])
    cols = 6; cell = 250
    sheet = Image.new("RGBA", (cols * cell, ((len(names) + cols - 1) // cols) * (cell + 22)), (96, 124, 148, 255))
    d = ImageDraw.Draw(sheet)
    for i, n in enumerate(names):
        p = manifest["parts"][n]
        if "variants" in p:
            vn = p["default"]
            im = Image.open(os.path.join(OUT_ART, who, "%s_%s.png" % (n, vn))); p = dict(p, pivot=p["variants"][vn]["pivot"])
        else:
            im = Image.open(os.path.join(OUT_ART, who, n + ".png"))
        k = min(1.0, (cell - 20) / max(im.size))
        small = im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))))
        x = (i % cols) * cell + 10; y = (i // cols) * (cell + 22) + 18
        sheet.alpha_composite(small, (x, y))
        px, py = x + p["pivot"][0] * k, y + p["pivot"][1] * k
        d.ellipse((px - 5, py - 5, px + 5, py + 5), outline=(255, 40, 40, 255), width=3)
        d.text((x, y - 14), "%s  z%d  <-%s" % (n, p["z"], p["parent"] or "root"), fill=(255, 255, 0, 255))
    sheet.convert("RGB").save(os.path.join(CONTACT, "rig_%s_parts_contact.png" % who))


if __name__ == "__main__":
    for who, spec in (("grandfather", GRANDFATHER), ("tikkit", TIKKIT)):
        if len(sys.argv) < 2 or who in sys.argv[1:]:
            build(who, spec)


def round_end(im, cx, cy, rx, ry, keep):
    """A ball-joint end (fix_joints): beyond the joint row `cy` only the pixels inside the ellipse (cx, cy, rx, ry) stay
    (keep='below': the lower end of a limb piece, 'above': the upper end), with a soft 1.5 px edge. Two such ends that
    share the joint point never open a gap, whatever the bend, and no square corner can stick out."""
    import numpy as np, cv2
    a = np.array(im.convert("RGBA"))
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    inside = (((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2) <= 1.0
    beyond = (yy > cy) if keep == "below" else (yy < cy)
    m = np.where(beyond & ~inside, 0.0, 1.0).astype(np.float32)
    m = cv2.GaussianBlur(m, (0, 0), 1.2)
    m = np.where(beyond, m, 1.0)
    a[..., 3] = (a[..., 3].astype(np.float32) * m).astype(np.uint8)
    return Image.fromarray(a)
