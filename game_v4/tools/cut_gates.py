#!/usr/bin/env python3
"""TASK_20: cut art_in/ch01/env/transition_gates_v1.png (4 gates on white: left pillar, lintel, right pillar each)
into game_v4/art/env_gates/<gate>_{left,lintel,right}.png with a soft alpha (white removed, only the 3 biggest parts per gate).
Gates: tree (top-left), rock (top-right), stone (bottom-left), roots (bottom-right)."""
import numpy as np
from PIL import Image
from scipy import ndimage as ndi


def clean(p):
    """TASK_30: no pale paper rim round the pieces and no holes inside them (the cut from white also ate the light spots)"""
    p = np.pad(p, ((2, 2), (2, 2), (0, 0)))
    al = p[..., 3]
    rgb = p[..., :3].astype(np.float32)
    solid = al > 140
    holes = ndi.binary_fill_holes(solid) & ~solid
    lab, n = ndi.label(holes)
    if n:
        sizes = ndi.sum(holes, lab, range(1, n + 1))
        light = ndi.mean(rgb.min(axis=2), lab, range(1, n + 1))        # a white hole is paper (TASK_28): it stays open
        small = np.isin(lab, 1 + np.flatnonzero((sizes < 900) & (light < 225)))  # the openings between hanging roots stay open
        al = np.where(ndi.binary_dilation(small, iterations=1), 255, al)
        solid = al > 140
    inner = ndi.binary_erosion(al > 200, iterations=4)
    near = ndi.distance_transform_edt(~inner, return_distances=False, return_indices=True)
    paint = rgb[near[0], near[1]]
    lum = rgb.mean(axis=2)
    pale = ~inner & (lum > paint.mean(axis=2) + 18)
    rgb = np.where(pale[..., None], paint, rgb)
    al = ndi.grey_erosion(al, size=3)
    return np.dstack([rgb, al]).astype(np.uint8)[2:-2, 2:-2]


im = Image.open("art_in/ch01/env/transition_gates_v1.png").convert("RGB")
W, H = im.size
names = {(0, 0): "tree", (1, 0): "rock", (0, 1): "stone", (1, 1): "roots"}
for (qx, qy), name in names.items():
    x0, y0, x1, y1 = qx * W // 2, qy * H // 2, (qx + 1) * W // 2, (qy + 1) * H // 2
    a = np.asarray(im.crop((x0, y0, x1, y1))).astype(np.float32)
    dist = (255 - a).max(axis=2)                       # how far from white
    alpha = np.clip((dist - 10) / 40.0, 0, 1)          # soft edge
    mask = alpha > 0.5
    mask = ndi.binary_closing(mask, iterations=2)
    lab, n = ndi.label(mask)
    sizes = ndi.sum(mask, lab, range(1, n + 1))
    keep = np.argsort(sizes)[::-1][:3] + 1
    parts = []
    for k in keep:
        ys, xs = np.where(lab == k)
        parts.append((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1, k))
    parts.sort(key=lambda p: p[0])                     # left, lintel, right by x
    # the lintel is the one that is wide and short
    lin = min(parts, key=lambda p: (p[3] - p[1]))
    pill = [p for p in parts if p is not lin]
    pill.sort(key=lambda p: p[0])
    for tag, p in (("left", pill[0]), ("lintel", lin), ("right", pill[1])):
        bx0, by0, bx1, by1, k = p
        m = (ndi.binary_dilation(lab == k, iterations=3)).astype(np.float32)
        al = alpha * m
        rgba = np.dstack([a, al * 255]).astype(np.uint8)[by0:by1, bx0:bx1]
        rgba = clean(rgba)
        Image.fromarray(rgba, "RGBA").save(f"game_v4/art/env_gates/{name}_{tag}.png")
        print(name, tag, bx1 - bx0, by1 - by0)
