#!/usr/bin/env python3
"""Painted ground for the curved path (TASK_08 item 2) from the chapter-1 kit (art_proc/ch01/kit/kit_old_new_v2.png):
  - the kit is cut into pieces (top row = old era, bottom row = new era) -> art/kit/<era>_NN.png (+ _index.png)
  - <era>_lip.png  : the mossy top edge (grass lip with its drips), seamless left-right, built by blending many slices
                     of the flat and step pieces (no repeat shows, no vertical seam)
  - <era>_rock.png : the stone body, seamless in both directions, made by splatting soft patches of the stone areas
                     (no horizontal lines, no grid)
The new era's lip loses the pale violet smoke flames on top of the moss (violet is the danger colour; the path is never
violet, docs/CHAPTER_01_ART_ANIMATION_VFX §1.1).
  python3 game_v4/tools/build_ground.py
"""
import json
import os

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "..", "art_proc", "ch01", "kit", "kit_old_new_v2.png")
KIT = os.path.join(HERE, "..", "art", "kit")
OUT = os.path.join(HERE, "..", "art", "ground")
rng = np.random.default_rng(7)


def pieces(im: Image.Image):
    a = np.asarray(im)[..., 3] > 30
    lab, n = ndi.label(ndi.binary_dilation(a, iterations=3))
    out = []
    for i, sl in enumerate(ndi.find_objects(lab)):
        ys, xs = sl
        if (a[sl] & (lab[sl] == i + 1)).sum() < 1500:
            continue
        out.append([xs.start, ys.start, xs.stop, ys.stop])
    h = im.height
    rows = {"old": sorted([b for b in out if (b[1] + b[3]) / 2 < h / 2], key=lambda b: b[0]),
            "new": sorted([b for b in out if (b[1] + b[3]) / 2 >= h / 2], key=lambda b: b[0])}
    return rows


def no_smoke(p: np.ndarray) -> np.ndarray:
    """Removes the pale violet smoke flames (light, bluish-violet, low green) of the new-era pieces."""
    r, g, b = p[..., 0].astype(int), p[..., 1].astype(int), p[..., 2].astype(int)
    smoke = (b > 150) & (r > 140) & (g < b - 8) & ((r + g + b) > 430)
    smoke |= (b > g + 25) & (r > g + 10) & ((r + g + b) > 330)
    smoke = ndi.binary_dilation(smoke, iterations=2)
    q = p.copy()
    q[..., 3] = np.where(smoke, 0, q[..., 3])
    # drop the specks left floating above the moss
    a = q[..., 3] > 30
    lab, n = ndi.label(a)
    if n > 1:
        sizes = ndi.sum(a, lab, range(1, n + 1))
        keep = np.isin(lab, np.nonzero(sizes > sizes.max() * 0.05)[0] + 1)
        q[..., 3] = np.where(keep, q[..., 3], 0)
    return q


def lip_band(p: np.ndarray, frac: float):
    """Top `frac` of a flat piece, between its first and last fully covered column."""
    a = p[..., 3] > 200
    cols = np.where(a.mean(axis=0) > 0.3)[0]
    x0, x1 = cols.min() + 10, cols.max() - 10
    top = np.where(a[:, x0:x1].any(axis=1))[0].min()
    h = int((np.where(a[:, x0:x1].mean(axis=1) > 0.9)[0].max() - top) * frac)
    return p[max(0, top - 6): top + h, x0:x1]


def make_lip(bands, width=1024, height=None):
    height = height or max(b.shape[0] for b in bands)
    acc = np.zeros((height, width, 4), np.float32)
    wsum = np.zeros((height, width, 1), np.float32)
    x = 0
    while x < width + 200:
        b = bands[rng.integers(len(bands))].astype(np.float32)
        bh, bw = b.shape[:2]
        sw = int(min(bw, rng.integers(70, 140)))
        sx = int(rng.integers(0, bw - sw + 1))
        sl = b[:, sx:sx + sw]
        if rng.random() < 0.5:
            sl = sl[:, ::-1]
        ramp = np.minimum(np.linspace(0, 1, sw) * 4, np.linspace(1, 0, sw) * 4).clip(0.02, 1)[None, :, None]
        y0 = height - bh
        for k in range(sw):
            xx = (x + k) % width
            acc[y0:, xx] += sl[:, k] * ramp[0, k]
            wsum[y0:, xx] += ramp[0, k]
        x += int(sw * 0.55)
    out = acc / np.maximum(wsum, 1e-3)
    return Image.fromarray(out.clip(0, 255).astype(np.uint8), "RGBA")


def make_rock(stones, size=512, n=900):
    acc = np.zeros((size * 3, size * 3, 3), np.float32)
    wsum = np.zeros((size * 3, size * 3, 1), np.float32)
    placed = 0
    for _ in range(20000):
        if placed >= n:
            break
        st = stones[rng.integers(len(stones))]
        h, w = st.shape[:2]
        ps = int(rng.integers(36, max(37, min(110, h, w))))
        if ps > h or ps > w:
            continue
        y, x = int(rng.integers(0, h - ps + 1)), int(rng.integers(0, w - ps + 1))
        patch = st[y:y + ps, x:x + ps, :3].astype(np.float32)
        if (st[y:y + ps, x:x + ps, 3] > 240).mean() < 0.97:
            continue
        placed += 1
        if rng.random() < 0.5:
            patch = patch[:, ::-1]
        yy, xx = np.mgrid[:ps, :ps]
        m = (1 - np.clip(np.hypot(xx - ps / 2, yy - ps / 2) / (ps / 2), 0, 1)) ** 1.5
        cx, cy = int(rng.integers(0, size)), int(rng.integers(0, size))
        for oy in (0, size, 2 * size):
            for ox in (0, size, 2 * size):
                ty, tx = cy + oy - ps // 2, cx + ox - ps // 2
                if ty < 0 or tx < 0 or ty + ps > 3 * size or tx + ps > 3 * size:
                    continue
                acc[ty:ty + ps, tx:tx + ps] += patch * m[..., None]
                wsum[ty:ty + ps, tx:tx + ps] += m[..., None]
    out = (acc / np.maximum(wsum, 1e-3))[size:2 * size, size:2 * size]
    placed = n
    cover = wsum[size:2 * size, size:2 * size, 0]
    print("   rock coverage: min weight %.3f, %.1f%% under 0.05, %d patches placed" % (cover.min(), (cover < 0.05).mean() * 100, placed))
    holes = cover < 0.25
    if holes.any():
        # thin spots: a soft blend of the neighbourhood (no stretched pixels, no streaks)
        a3 = acc[size:2 * size, size:2 * size]
        w3 = wsum[size:2 * size, size:2 * size]
        ba = np.dstack([ndi.gaussian_filter(np.pad(a3[..., k], 40, mode="wrap"), 14)[40:-40, 40:-40] for k in range(3)])
        bw = ndi.gaussian_filter(np.pad(w3[..., 0], 40, mode="wrap"), 14)[40:-40, 40:-40][..., None]
        soft = ba / np.maximum(bw, 1e-4)
        k = np.clip(cover / 0.25, 0, 1)[..., None]
        out = out * k + soft * (1 - k)
    return Image.fromarray(out.clip(0, 255).astype(np.uint8), "RGB")


def main():
    im = Image.open(SRC).convert("RGBA")
    os.makedirs(KIT, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)
    rows = pieces(im)
    arr = np.asarray(im)
    meta = {}
    for era, boxes in rows.items():
        meta[era] = []
        for i, b in enumerate(boxes):
            p = arr[b[1]:b[3], b[0]:b[2]].copy()
            if era == "new":
                p = no_smoke(p)
            Image.fromarray(p, "RGBA").save(os.path.join(KIT, "%s_%02d.png" % (era, i)))
            meta[era].append({"file": "%s_%02d.png" % (era, i), "box": b})
        pcs = [np.asarray(Image.open(os.path.join(KIT, "%s_%02d.png" % (era, i)))) for i in range(len(boxes))]
        # flat piece (0), the low step (3): their mossy tops; the stone areas of 0,1,2,3,4
        bands = [lip_band(pcs[0], 0.62), lip_band(pcs[3], 0.62)]
        lip = make_lip(bands)
        lip.save(os.path.join(OUT, era + "_lip.png"))
        stones = []
        for k in (0, 3, 4):
            p = pcs[k]
            h = p.shape[0]
            stones.append(p[int(h * 0.5):, :])
        make_rock(stones).save(os.path.join(OUT, era + "_rock.png"))
        print(era, len(boxes), "pieces; lip", lip.size)
    json.dump(meta, open(os.path.join(KIT, "kit.json"), "w"), indent=1)
    idx = Image.new("RGBA", im.size, (60, 70, 90, 255))
    idx.alpha_composite(im)
    d = ImageDraw.Draw(idx)
    for era, boxes in rows.items():
        for i, b in enumerate(boxes):
            d.rectangle(b, outline=(255, 220, 0), width=2)
            d.text((b[0] + 3, b[1] + 3), "%s%d" % (era[0], i), fill=(255, 255, 0))
    idx.convert("RGB").save(os.path.join(KIT, "_index.png"))


if __name__ == "__main__":
    main()
