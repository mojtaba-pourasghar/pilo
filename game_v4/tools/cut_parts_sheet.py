#!/usr/bin/env python3
"""TASK_27: cuts the V3 sheets of art_in/ch01 (parts, env_kit, items *_v3, fx *_v3) into transparent pieces.
Background removal = FLOOD FILL FROM THE IMAGE EDGE only (white >= 238 or magenta #FF00FF-ish connected to the border), so white INSIDE an
object (eyes, teeth) stays; the cut edge is defringed (colour taken from the inside, soft alpha ramp). Pieces: art/v3/<sheet>/NN.png in reading
order (rows top->bottom, left->right) + art/v3/<sheet>/pieces.json {file, box} + art/v3/_index_<sheet>.jpg (numbered contact sheet).
A piece with < MIN_PIX pixels or touching the sheet border is reported (INCOMPLETE), not guessed.
  python3 game_v4/tools/cut_parts_sheet.py [sheet ...]"""
import os, sys, json
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "..", "art_in", "ch01")
OUT = os.path.join(HERE, "..", "art", "v3")
MIN_PIX = 350
SHEETS = {}
for d in ("parts", "env_kit"):
    for f in sorted(os.listdir(os.path.join(SRC, d))):
        if f.endswith("_v3.png") or f.endswith("_v4.png"):
            SHEETS[f[:-4]] = d + "/" + f
for f in ("items/l1_cage_v3.png", "items/l1_climb_slide_v3.png", "items/l1_food_home_v3.png", "items/l1_pickups_v3.png", "items/l1_pond_v3.png",
          "items/l1_safe_nest_v3.png", "items/l1_set_pieces_v3.png", "items/l1_stealth_v3.png", "fx/fx_sheet_v3.png", "fx/atmosphere_v3.png"):
    SHEETS[os.path.basename(f)[:-4]] = f
MAGENTA_FILL = {"arsam_body_v3"}       # stray magenta specks inside the art (hair) -> the nearest real colour
BLACK_BG = {"murkling_fx_v3"}            # glow sheets on black: kept as is (additive blend), cut by luminance


def background(a):
    rgb = a[..., :3].astype(np.int16)
    mn = rgb.min(-1)
    white = mn >= 238
    mag = (rgb[..., 0] > 190) & (rgb[..., 2] > 190) & (rgb[..., 1] < 90)
    lab, n = ndi.label(white | mag)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    # white only counts as background when it is connected to the border (white inside an object stays); magenta is never a real colour:
    # every magenta pixel (also in holes: bag mouth, quiver, fringe gaps) is removed
    return np.isin(lab, list(edge)) | ndi.binary_dilation(mag, iterations=1), mag


def to_alpha(im):
    a = np.asarray(im.convert("RGBA")).copy()
    bg, mag = background(a)
    # a ring of pixels next to the background that still look white / magenta-tinted is defringed
    ring = ndi.binary_dilation(bg, iterations=3) & ~bg
    rgb = a[..., :3].astype(np.float32)
    mn = rgb.min(-1)
    soft = np.clip((250.0 - mn) / 40.0, 0.0, 1.0)
    magt = np.clip((rgb[..., 0] + rgb[..., 2]) * 0.5 - rgb[..., 1] - 60.0, 0, 120) / 120.0     # magenta spill
    alpha = np.where(bg, 0.0, np.where(ring, np.minimum(np.maximum(soft, 0.35), 1.0 - 0.6 * magt), 1.0))
    inner = ndi.binary_erosion(~bg, iterations=3)
    idx = ndi.distance_transform_edt(~inner, return_distances=False, return_indices=True)
    fill = rgb[idx[0], idx[1]]
    out_rgb = np.where(ring[..., None], fill, rgb)
    return np.dstack([out_rgb, alpha * 255.0]).clip(0, 255).astype("uint8")


def fill_magenta(im):
    from scipy import ndimage as ndi
    a = np.array(im.convert("RGBA")).astype(int)
    r, g, b, al = [a[..., k] for k in range(4)]
    m = (al > 40) & (b - g > 12) & (r - g > 25)
    if m.sum() == 0:
        return im
    m = ndi.binary_dilation(m, iterations=2)
    src = (al > 40) & ~m
    idx = ndi.distance_transform_edt(~src, return_distances=False, return_indices=True)
    fill = a[idx[0], idx[1]]
    a[m, :3] = fill[m, :3]
    return Image.fromarray(a.astype("uint8"))


def cut(name, rel):
    src = os.path.join(SRC, rel)
    im = Image.open(src)
    if name in BLACK_BG:
        arr = np.asarray(im.convert("RGB")).astype(np.float32)
        lum = arr.max(-1) / 255.0
        rgba = np.dstack([arr, lum * 255.0]).clip(0, 255).astype("uint8")
    else:
        rgba = to_alpha(im)
    a = rgba[..., 3] > 25
    lab, _ = ndi.label(ndi.binary_dilation(a, iterations=int(os.environ.get("DIL", "5"))))
    boxes = []
    for i, sl in enumerate(ndi.find_objects(lab)):
        if sl is None:
            continue
        cnt = int((a[sl] & (lab[sl] == i + 1)).sum())
        if cnt < MIN_PIX:
            continue
        boxes.append([sl[1].start, sl[0].start, sl[1].stop, sl[0].stop, cnt])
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
    full = Image.fromarray(rgba, "RGBA")
    H, W = rgba.shape[:2]
    pieces, bad = [], []
    for row in rows:
        for b in sorted(row, key=lambda b: b[0]):
            x0, y0, x1, y1 = max(0, b[0] - 3), max(0, b[1] - 3), min(W, b[2] + 3), min(H, b[3] + 3)
            fn = "%02d.png" % len(pieces)
            piece = full.crop((x0, y0, x1, y1))
            if name in MAGENTA_FILL:
                piece = fill_magenta(piece)
            piece.save(os.path.join(d, fn))
            touch = b[0] <= 2 or b[1] <= 2 or b[2] >= W - 2 or b[3] >= H - 2
            if touch:
                bad.append(len(pieces))
            pieces.append({"file": fn, "box": [x0, y0, x1, y1], "pix": b[4], "touches_border": touch})
    json.dump({"sheet": name, "src": rel, "size": [W, H], "pieces": pieces}, open(os.path.join(d, "pieces.json"), "w"), indent=1)
    idx = Image.new("RGBA", (W, H), (70, 80, 100, 255))
    idx.alpha_composite(full)
    dr = ImageDraw.Draw(idx)
    for k, p in enumerate(pieces):
        bx = p["box"]
        dr.rectangle(bx, outline=(255, 220, 0), width=2)
        dr.rectangle([bx[0], bx[1], bx[0] + 30, bx[1] + 17], fill=(0, 0, 0))
        dr.text((bx[0] + 3, bx[1] + 3), str(k), fill=(255, 255, 0))
    idx.convert("RGB").save(os.path.join(OUT, "_index_%s.jpg" % name), quality=85)
    print("%-28s %3d pieces, rows %s%s" % (name, len(pieces), [len(r) for r in rows], ("  INCOMPLETE (touches border): %s" % bad) if bad else ""))


if __name__ == "__main__":
    names = sys.argv[1:] or list(SHEETS)
    os.makedirs(OUT, exist_ok=True)
    for n in names:
        cut(n, SHEETS[n])
