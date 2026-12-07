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
k = np.clip((1.0 - d) / 0.16, 0.0, 1.0)
edge = k * k * (3.0 - 2.0 * k)                       # a short soft side: the wedge reads, but there is no line
q = np.clip((t - 0.55) / 0.45, 0.0, 1.0)
along = np.clip(t / 0.02, 0.0, 1.0) * (1.0 - q * q * (3.0 - 2.0 * q))      # full near the eye, melting away at the end
sd = (yy - H * 0.5) / half                           # signed: -1 .. 1 across the wedge
rays = 0.82 + 0.18 * (0.5 + 0.5 * np.cos(sd * np.pi * 5.0))                # soft light shafts fanning from the eye
al = edge * along * rays
al = al / al.max() * 0.35 * 255.0
out = np.full((H, W, 4), 255.0)
out[..., 3] = al
Image.fromarray(out.round().astype("uint8")).save(os.path.join(ROOT, "art", "l1", "n", "lamp_cone.png"))
print("cone max alpha %.0f%%" % (al.max() / 2.55))
