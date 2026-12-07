#!/usr/bin/env python3
"""Q50 / TASK_27 row 6: the guard's light cone - a soft wedge: alpha 35% at the eye falling to 0 at the far end, edges feathered, no
outline. The picture is pure white; the level tints it (warm white by day, violet in the dark).  -> art/l1/n/lamp_cone.png"""
import os
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
W, H = 512, 440
yy, xx = np.mgrid[0:H, 0:W].astype(float)
t = xx / (W - 1)
half = 18.0 + t * (H * 0.5 - 18.0)
d = np.abs(yy - H * 0.5) / half                      # 0 on the axis, 1 on the edge
k = np.clip((1.0 - d) / 0.26, 0.0, 1.0)
edge = k * k * (3.0 - 2.0 * k)                       # feathered sides
q = np.clip((t - 0.3) / 0.7, 0.0, 1.0)
along = np.clip(t / 0.02, 0.0, 1.0) * (1.0 - q * q * (3.0 - 2.0 * q))      # full near the eye, melting away at the end
al = edge * along
al = al / al.max() * 0.35 * 255.0
out = np.full((H, W, 4), 255.0)
out[..., 3] = al
Image.fromarray(out.round().astype("uint8")).save(os.path.join(ROOT, "art", "l1", "n", "lamp_cone.png"))
print("cone max alpha %.0f%%" % (al.max() / 2.55))
