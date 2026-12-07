#!/usr/bin/env python3
"""Q49-2 / TASK_27 row 6: the guard's light cone. Its body colour is sampled from the cone of art/v3/fx_sheet_v3 (piece 13); the shape is
a soft gradient (the painted piece sits on a dark patch with a white rim and cannot be used as a picture). Apex at the left middle,
opening to the right, half height as the guard's view (40 -> 40 + 0.32*range), alpha never above 35%.  -> art/l1/n/lamp_cone.png"""
import os
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
a = np.array(Image.open(os.path.join(ROOT, "art", "v3", "fx_sheet_v3", "13.png")).convert("RGBA")).astype(float)
h, w = a.shape[:2]
core = a[int(h * 0.35):int(h * 0.75), int(w * 0.70):int(w * 0.80), :3].reshape(-1, 3).mean(axis=0)
body = np.array([255.0, 244.0, 205.0]) * 0.5 + core / core.max() * 255.0 * 0.5      # the fx cone's warm hue, made pale: reads as light
rim = np.array([176.0, 96.0, 235.0])                  # the danger colour: a soft band along the two sides shows where the view ends
W, H = 512, 440
yy, xx = np.mgrid[0:H, 0:W].astype(float)
t = xx / (W - 1)
half = 14.0 + t * (H * 0.5 - 14.0)
d = np.abs(yy - H * 0.5) / half                      # 0 on the axis, 1 on the edge
edge = np.clip((1.0 - d) / 0.18, 0.0, 1.0)           # soft outer edge
along = np.clip(t / 0.05, 0.0, 1.0) * np.clip((1.0 - t) / 0.3, 0.0, 1.0)
band = np.exp(-((d - 0.80) / 0.11) ** 2)             # the rim
al = edge * along * (0.80 + 0.20 * band)
al = al / al.max() * 0.35 * 255.0
out = np.zeros((H, W, 4))
out[..., :3] = body[None, None, :] * (1.0 - band[..., None]) + rim[None, None, :] * band[..., None]
out[..., 3] = al
Image.fromarray(out.round().astype("uint8")).save(os.path.join(ROOT, "art", "l1", "n", "lamp_cone.png"))
print("cone body", body.round(), "max alpha %.0f%%" % (al.max() / 2.55))
