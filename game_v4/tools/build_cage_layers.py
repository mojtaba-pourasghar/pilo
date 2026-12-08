#!/usr/bin/env python3
"""TASK_30 row 9: splits art/l1/n/cage_a.png into cage_front (bars, rings, rope, leaves: opaque) and cage_back (the purple smoke),
with the cub baked into the picture painted out of the smoke, so the real Pilo rig can sit BETWEEN them (inside, behind the bars).
  python3 tools/build_cage_layers.py"""
import os, colorsys
import numpy as np
from PIL import Image, ImageFilter
N = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "l1", "n")
im = Image.open(os.path.join(N, "cage_a.png")).convert("RGBA")
a = np.asarray(im).astype(np.float32)
H, W = a.shape[:2]
rgb = a[..., :3] / 255.0
mx = rgb.max(-1); mn = rgb.min(-1); d = mx - mn + 1e-6
r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
hue = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60.0
sat = d / (mx + 1e-6)
purple = (hue > 235) & (hue < 320) & (sat > 0.18)
alpha = a[..., 3]
# the baked cub: its box (orig px) minus the two bars that cross it
fox = np.zeros((H, W), bool)
fox[240:392, 92:156] = True
smoke_col = np.array([108, 70, 150], np.float32)
sm = purple & (alpha > 20)
mean = a[..., :3][sm & ~fox].mean(0) if (sm & ~fox).any() else smoke_col
back = np.zeros((H, W, 4), np.float32)
back[..., :3] = a[..., :3]
back[..., 3] = np.where(sm, alpha, 0)
noise = np.asarray(Image.fromarray((np.random.default_rng(3).random((H, W)) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9))).astype(np.float32)
noise = (noise - noise.mean()) / (noise.std() + 1e-6) * 0.12 + 0.5
# inside the cub's box: a soft, feathered cloud of the smoke colour (Pilo sits in it, the bars stay in front)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
cy, cx = 316.0, 124.0
ell = np.clip(1.0 - (((yy - cy) / 82.0) ** 2 + ((xx - cx) / 42.0) ** 2), 0, 1) ** 0.7
box = ell > 0
for c in range(3):
    back[..., c] = np.where(box, smoke_col[c] * (0.85 + 0.3 * noise), back[..., c])
back[..., 3] = np.where(box, np.maximum(back[..., 3] * (1 - ell), 170 * ell), back[..., 3])
# the baked cub itself must be gone from the back too (its box outside the cloud gets the cloud colour at low alpha)
out = fox & ~box
for c in range(3):
    back[..., c] = np.where(out, smoke_col[c] * (0.8 + 0.4 * noise), back[..., c])
back[..., 3] = np.where(out, 175, back[..., 3])
front = a.copy()
bar = (~sm) & (alpha > 20)
# the cub's own pixels are not bars: in its box keep only the two bar columns (brown rope, x of the bars)
bars_x = np.zeros((H, W), bool)
bars_x[:, 80:96] = True; bars_x[:, 152:176] = True
front[..., 3] = np.where(bar & ~(fox & ~bars_x), alpha, 0)
Image.fromarray(front.clip(0, 255).astype(np.uint8)).save(os.path.join(N, "cage_front.png"))
Image.fromarray(back.clip(0, 255).astype(np.uint8)).save(os.path.join(N, "cage_back.png"))
bg = Image.new("RGBA", (W, H), (60, 90, 60, 255)); bg.alpha_composite(Image.open(os.path.join(N, "cage_back.png"))); bg.alpha_composite(Image.open(os.path.join(N, "cage_front.png")))
bg.resize((W * 2, H * 2)).save("/tmp/cage_layers.png")
