#!/usr/bin/env python3
"""Q127 b: some foreground layers (art/world/env*_L6.png) still held a whole painted scene behind their leaf frame (envA_old, envE) or
white holes in the leaves. Drawn in the top and bottom bands of the screen it made straight horizontal edges and light strips (rules 18, 25).
Keeps only the dark foliage that is connected to the frame; removes white. Re-run safe.  python tools/clean_fore_layers.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

G = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
for env, lum_top, lum_bot in [("envA_old", 118, 100)]:
    path = os.path.join(G, "art", "world", env + "_L6.png")
    a = np.array(Image.open(path).convert("RGBA"))
    h, w = a.shape[:2]
    rgb = a[..., :3].astype(float)
    lum = rgb @ np.array([0.299, 0.587, 0.114])
    op = a[..., 3] > 40
    limit = np.where(np.arange(h) < h // 2, lum_top, lum_bot)[:, None]
    dark = op & (lum < limit)
    dark = ndi.binary_opening(dark, iterations=2)
    lab, n = ndi.label(dark)
    size = np.bincount(lab.ravel())
    keep = np.zeros(n + 1, bool)
    for i, sl in enumerate(ndi.find_objects(lab)):
        y0, y1 = sl[0].start, sl[0].stop
        # a leaf clump of the frame: big enough and hanging from the top or standing on the bottom of the picture
        keep[i + 1] = size[i + 1] > 1200 and (y0 < h * 0.12 or y1 > h * 0.86)
    mask = keep[lab]
    mask = ndi.binary_closing(np.pad(mask, 8), iterations=4)[8:-8, 8:-8] & op & (a[..., :3].min(-1) < 200)
    soft = np.clip(ndi.gaussian_filter(mask.astype(float), 1.2) * 1.25, 0, 1)
    a[..., 3] = np.minimum(a[..., 3], (soft * 255).astype(np.uint8))
    Image.fromarray(a).save(path)
    print(env, "kept", int(mask.sum()), "of", int(op.sum()), "px")


# the frames whose bottom edge stopped short of the picture's end: it showed as a flat line above the screen's bottom. Push the lower half down.
for env in ["envA_old", "envA_new", "envD"]:
    path = os.path.join(G, "art", "world", env + "_L6.png")
    a = np.array(Image.open(path).convert("RGBA"))
    h = a.shape[0]
    rows = np.where((a[..., 3] > 100).mean(1) > 0.25)[0]
    delta = h - 1 - int(rows.max())
    if delta > 2:
        cut = int(h * 0.55)
        low = a[cut:h - delta].copy()
        a[cut:cut + delta][..., 3] = 0
        a[cut + delta:] = low
        Image.fromarray(a).save(path)
    print(env, "bottom moved down", delta, "rows")

# white specks and holes in the leaf frames (rule 18): made see-through
for env in ["envA_old", "envA_new", "envB", "envD"]:
    path = os.path.join(G, "art", "world", env + "_L6.png")
    a = np.array(Image.open(path).convert("RGBA"))
    white = (a[..., :3].min(-1) >= 225) & (a[..., 3] > 0)
    white = ndi.binary_dilation(white, iterations=1) & (a[..., :3].min(-1) >= 170)
    a[..., 3][white] = 0
    Image.fromarray(a).save(path)
    print(env, "white removed", int(white.sum()), "px")

# these layers were never made seamless left-right (tools/build_world.py does that for the far ones only): the tile border showed as a
# straight vertical cut in the bottom band. Fade both ends instead.
EDGE = 70
for env in ["envA_old", "envA_new", "envB", "envD"]:
    path = os.path.join(G, "art", "world", env + "_L6.png")
    a = np.array(Image.open(path).convert("RGBA"))
    w = a.shape[1]
    x = np.arange(w, dtype=float)
    t = np.clip(np.minimum(x, w - 1 - x) / EDGE, 0, 1)
    ramp = (t * t * (3 - 2 * t) * 255).round().astype(np.uint8)
    a[..., 3] = np.minimum(a[..., 3], ramp[None, :])
    Image.fromarray(a).save(path)
    print(env, "ends faded")
