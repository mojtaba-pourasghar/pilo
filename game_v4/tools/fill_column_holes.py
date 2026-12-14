#!/usr/bin/env python3
"""Q127 b: the kit's cliff-end columns (art/kit/<era>_04.png, drawn at both sides of every gap) had see-through holes cut into the
stone and a few near-white scratches on the grass (they read as a patched-up column). Fills the holes from the nearest stone and recolours
the white. Re-run safe.  python tools/fill_column_holes.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

G = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
for name in ["new_04", "old_04"]:
    path = os.path.join(G, "art", "kit", name + ".png")
    a = np.array(Image.open(path).convert("RGBA"))
    solid = a[..., 3] > 200
    white = solid & (a[..., :3].min(-1) > 200)
    solid &= ~white
    pad = 14
    closed = ndi.binary_closing(np.pad(a[..., 3] > 200, pad), iterations=7)
    inside = ndi.binary_fill_holes(closed)[pad:-pad, pad:-pad]
    hole = (inside & (a[..., 3] <= 200)) | white
    idx = ndi.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    fill = a[..., :3][idx[0], idx[1]].astype(float)
    soft = np.dstack([ndi.gaussian_filter(fill[..., c], 1.6) for c in range(3)])
    a[..., :3][hole] = np.clip(soft[hole], 0, 255).astype(np.uint8)
    a[..., 3][hole] = 255
    Image.fromarray(a).save(path)
    print(name, "filled", int(hole.sum()), "px (white %d)" % int(white.sum()))

# the column's inner side (the left of the picture; the left cap is mirrored, so it is its inner side too) was a straight vertical cut where it
# lies over the soil: feathered.
for name in ["new_04", "old_04"]:
    path = os.path.join(G, "art", "kit", name + ".png")
    a = np.array(Image.open(path).convert("RGBA"))
    op = a[..., 3] > 100
    left = np.where(op.any(1), op.argmax(1), 0)                  # first solid pixel of every row
    x = np.arange(a.shape[1])[None, :] - left[:, None]
    t = np.clip(x / 30.0, 0, 1)
    ramp = (t * t * (3 - 2 * t) * 255).round().astype(np.uint8)
    a[..., 3] = np.minimum(a[..., 3], ramp)
    Image.fromarray(a).save(path)
    print(name, "inner side feathered")

# ... and its outer side was nearly a ruled line against the sky of a gap: a wavy rock edge.
for name in ["new_04", "old_04"]:
    path = os.path.join(G, "art", "kit", name + ".png")
    a = np.array(Image.open(path).convert("RGBA"))
    h, w = a.shape[:2]
    op = a[..., 3] > 100
    right = np.where(op.any(1), w - 1 - op[:, ::-1].argmax(1), w - 1)
    y = np.arange(h)
    bite = 7.0 + 5.0 * np.sin(y * 0.11) + 4.0 * np.sin(y * 0.047 + 1.3) + 2.0 * np.sin(y * 0.37)
    edge = (right - np.clip(bite, 0, None))[:, None]
    t = np.clip((edge - np.arange(w)[None, :]) / 2.0 + 0.5, 0, 1)
    a[..., 3] = np.minimum(a[..., 3], (t * 255).astype(np.uint8))
    Image.fromarray(a).save(path)
    print(name, "outer side roughened")
