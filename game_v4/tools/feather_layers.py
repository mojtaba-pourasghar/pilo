#!/usr/bin/env python3
"""Q127 b: the far and middle painted layers ended in a ~20 px (almost hard) top/bottom edge; when the camera moves up or down it showed
as a straight horizontal line across the screen (rule 25). Feathers both edges of art/world/env*_L1/L3.png. Re-run safe (only ever lowers
alpha to the ramp).  python tools/feather_layers.py"""
import glob, os
import numpy as np
from PIL import Image

G = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
TOP, BOTTOM = 110, 70
for path in sorted(glob.glob(os.path.join(G, "art", "world", "env*_L[13].png"))):
    a = np.array(Image.open(path).convert("RGBA"))
    h = a.shape[0]
    y = np.arange(h, dtype=float)
    smooth = lambda t: np.clip(t, 0, 1) ** 2 * (3 - 2 * np.clip(t, 0, 1))
    ramp = (np.minimum(smooth(y / TOP), smooth((h - 1 - y) / BOTTOM)) * 255).round().astype(np.uint8)
    new = np.minimum(a[..., 3], ramp[:, None])
    changed = int((new != a[..., 3]).sum())
    a[..., 3] = new
    Image.fromarray(a).save(path)
    print(os.path.basename(path), "feathered", changed, "px")
