#!/usr/bin/env python3
"""TASK_24: cuts the level-1 sheets of art_in/ch01 (white background) into pieces: art/l1/<name>/NN.png (rows top->bottom, left->right,
the white background made transparent with a soft edge) + art/l1/_index_<name>.jpg (numbered contact sheet to pick pieces by number).
  python3 game_v4/tools/cut_l1.py [name ...]"""
import os, sys, json
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.join(HERE, "..", "..")
OUT = os.path.join(HERE, "..", "art", "l1")
SHEETS = {
    "gf_stealth": "characters/grandfather_young_stealth_climb_v1.png",
    "gf_swim": "characters/grandfather_young_slide_swim_v1.png",
    "gf_egg": "characters/grandfather_young_egg_build_v1.png",
    "gf_cloak": "characters/grandfather_young_cloak_hide_v1.png",
    "arsam_care": "characters/arsam_care_teach_v1.png",
    "pilo": "characters/pilo_baby_poses_v1.png",
    "stealth": "items/l1_stealth_v1.png",
    "climb": "items/l1_climb_slide_v1.png",
    "pond": "items/l1_pond_v1.png",
    "smoke": "items/l1_smoke_chase_v1.png",
    "nest": "items/l1_safe_nest_v1.png",
    "cage": "items/l1_cage_puzzle_v1.png",
    "food": "items/l1_food_home_v1.png",
    "pickups": "items/l1_pickups_v1.png",
    "setp": "items/l1_set_pieces_v1.png",
    "bubble": "fx/rescue_bubble_v1.png",
    "cloakfx": "fx/l1_cloak_camouflage_v1.png",
    "pilofx": "fx/l1_pilo_power_v1.png",
    "kit": "kit/l1_ground_kit_v1.png",
    "fox_egg": "items/fox_egg_v1.png",
}


def to_alpha(im, thr=236):
    a = np.asarray(im.convert("RGBA")).copy()
    mn = a[..., :3].min(-1)
    white = mn >= thr
    lab, n = ndi.label(white)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    sizes = ndi.sum(white, lab, index=np.arange(1, n + 1))
    big = {i + 1 for i, v in enumerate(sizes) if v > 1500}      # large white holes inside a piece (rope bridge, ring, seaweed)
    bg = np.isin(lab, list(edge | big))
    near = ndi.binary_dilation(bg, iterations=3) & ~bg
    soft = np.clip((255 - mn) / (255 - thr + 1e-6), 0, 1)
    alpha = np.where(bg, 0.0, np.where(near, soft, 1.0))
    inner = ndi.binary_erosion(~bg, iterations=2)
    idx = ndi.distance_transform_edt(~inner, return_distances=False, return_indices=True)
    fill = a[..., :3][idx[0], idx[1]]
    rgb = np.where(near[..., None], fill, a[..., :3])
    return Image.fromarray(np.dstack([rgb, (alpha * 255).astype("uint8")]).astype("uint8"), "RGBA")


def cut(name, rel):
    src = os.path.join(REPO, "art_in", "ch01", rel)
    if not os.path.exists(src):
        print("MISSING", src)
        return
    im = Image.open(src).convert("RGBA")
    if np.asarray(im)[..., 3].min() > 250:
        im = to_alpha(im)
    a = np.asarray(im)[..., 3] > 30
    lab, _ = ndi.label(ndi.binary_dilation(a, iterations=int(os.environ.get("DIL","3"))))
    boxes = []
    for i, sl in enumerate(ndi.find_objects(lab)):
        if sl is None:
            continue
        if (a[sl] & (lab[sl] == i + 1)).sum() < 400:
            continue
        boxes.append([sl[1].start, sl[0].start, sl[1].stop, sl[0].stop])
    boxes.sort(key=lambda b: (b[1] + b[3]) / 2)
    rows, cur = [], []
    for b in boxes:
        cy = (b[1] + b[3]) / 2
        if cur and cy - np.mean([(c[1] + c[3]) / 2 for c in cur]) > max(30, 0.45 * np.mean([c[3] - c[1] for c in cur])):
            rows.append(cur)
            cur = []
        cur.append(b)
    if cur:
        rows.append(cur)
    d = os.path.join(OUT, name)
    os.makedirs(d, exist_ok=True)
    for f in os.listdir(d):
        os.remove(os.path.join(d, f))
    pieces = []
    for row in rows:
        for b in sorted(row, key=lambda b: b[0]):
            x0, y0, x1, y1 = max(0, b[0] - 3), max(0, b[1] - 3), min(im.width, b[2] + 3), min(im.height, b[3] + 3)
            c = im.crop((x0, y0, x1, y1))
            fn = "%02d.png" % len(pieces)
            c.save(os.path.join(d, fn))
            pieces.append({"file": fn, "box": [x0, y0, x1, y1]})
    json.dump({"sheet": name, "src": rel, "pieces": pieces}, open(os.path.join(d, "pieces.json"), "w"), indent=1)
    idx = Image.new("RGBA", im.size, (70, 80, 100, 255))
    idx.alpha_composite(im)
    dr = ImageDraw.Draw(idx)
    for k, p in enumerate(pieces):
        b = p["box"]
        dr.rectangle(b, outline=(255, 220, 0), width=2)
        dr.rectangle([b[0], b[1], b[0] + 34, b[1] + 22], fill=(0, 0, 0))
        dr.text((b[0] + 4, b[1] + 4), str(k), fill=(255, 255, 0))
    s = min(1.0, 1500 / max(idx.size))
    idx = idx.convert("RGB").resize((int(idx.width * s), int(idx.height * s)))
    idx.save(os.path.join(OUT, "_index_%s.jpg" % name), quality=88)
    print(name, len(pieces), [len(r) for r in rows])


if __name__ == "__main__":
    for n, r in SHEETS.items():
        if len(sys.argv) > 1 and n not in sys.argv[1:]:
            continue
        cut(n, r)
