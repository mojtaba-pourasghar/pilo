#!/usr/bin/env python3
"""TASK_21 group 1: prepares the art of result_v4, hearts_out_v4, parent_gate_v4 (art_in/ui_v4/) under game_v4/art/ui/g1/.
 - result_bg.png / parent_gate_bg.png: the whole design (it has NO text: blank plates), the game puts the numbers on it.
 - result_star_lit_a/b.png, result_star_grey.png: the stars cut by colour from the design (lit ones are yellow, the grey one is
   desaturated) so the game can show 0..3 earned stars (it covers a lit star with the grey piece).
 - hearts_out_panel.png: the panel cut from its white background (alpha), full 1680x944 canvas.
  python3 game_v4/tools/cut_ui_g1.py"""
import os, shutil
import numpy as np, cv2
from PIL import Image
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
SRC = os.path.join(ROOT, "art_in", "ui_v4")
OUT = os.path.join(ROOT, "game_v4", "art", "ui", "g1")
os.makedirs(OUT, exist_ok=True)

for n in ("result", "parent_gate"):
    Image.open(os.path.join(SRC, n + "_v4.png")).convert("RGB").save(os.path.join(OUT, n + "_bg.png"))

# ---- stars
img = np.array(Image.open(os.path.join(SRC, "result_v4.png")).convert("RGB"))
hsv = cv2.cvtColor(img, cv2.COLOR_RGB2HSV).astype(np.float32)
def star(name, box, lit):
    x0, y0, x1, y1 = box
    sub = hsv[y0:y1, x0:x1]
    h, s, v = sub[..., 0] * 2, sub[..., 1] / 255, sub[..., 2] / 255
    if lit:
        m = ((h > 25) & (h < 62) & (s > 0.45) & (v > 0.7))
    else:
        m = ((s < 0.28) & (v > 0.3) & (v < 0.9))
    m = m.astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((7, 7), np.uint8))
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((15, 15) if lit else (9, 9), np.uint8))
    n, lab, stats, cen = cv2.connectedComponentsWithStats(m)
    cx, cy = (x1 - x0) // 2, (y1 - y0) // 2
    k = lab[cy, cx]
    if k == 0:
        k = 1 + int(np.argmax(stats[1:, cv2.CC_STAT_AREA]))
    comp = (lab == k).astype(np.uint8)
    cnts, _ = cv2.findContours(comp, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    full = np.zeros_like(comp)
    cv2.drawContours(full, [max(cnts, key=cv2.contourArea)], -1, 1, -1)
    full = cv2.dilate(full, np.ones((5, 5), np.uint8))                      # take the dark outline of the star too
    a = cv2.GaussianBlur(full.astype(np.float32), (5, 5), 0)
    rgba = np.dstack([img[y0:y1, x0:x1], (a * 255).astype(np.uint8)])
    ys, xs = np.where(a > 0.02)
    crop = rgba[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    Image.fromarray(crop, "RGBA").save(os.path.join(OUT, name + ".png"))
    print(name, "at", x0 + xs.min(), y0 + ys.min(), crop.shape[1], crop.shape[0])


star("result_star_grey", (915, 80, 1060, 230), False)

# ---- hearts out panel on white
im = np.array(Image.open(os.path.join(SRC, "hearts_out_v4.png")).convert("RGB")).astype(np.float32)
dist = (255 - im).max(axis=2)
a = np.clip((dist - 12) / 40.0, 0, 1)
m = (a > 0.5).astype(np.uint8)
m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
n, lab, stats, _ = cv2.connectedComponentsWithStats(m)
keep = 1 + int(np.argmax(stats[1:, cv2.CC_STAT_AREA]))
big = (lab == keep).astype(np.uint8)
cnts, _ = cv2.findContours(big, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
full = np.zeros_like(big)
cv2.drawContours(full, [max(cnts, key=cv2.contourArea)], -1, 1, -1)
sm = cv2.dilate(full, np.ones((3, 3), np.uint8))
alpha = cv2.GaussianBlur(sm.astype(np.float32), (5, 5), 0)
alpha = np.maximum(alpha * 0 + alpha, 0)
rgba = np.dstack([im, alpha * 255]).astype(np.uint8)
Image.fromarray(rgba, "RGBA").save(os.path.join(OUT, "hearts_out_panel.png"))
print("hearts_out_panel", rgba.shape)

# ---- a clean lit star for the 3rd slot: the grey star's clean silhouette and facets recoloured with a gold ramp
g = np.array(Image.open(os.path.join(OUT, "result_star_grey.png")).convert("RGBA")).astype(np.float32)
lum = (g[..., 0] * 0.3 + g[..., 1] * 0.59 + g[..., 2] * 0.11) / 255.0
mask = g[..., 3] > 128
lo, hi = np.percentile(lum[mask], 5), np.percentile(lum[mask], 95)
t = np.clip((lum - lo) / max(hi - lo, 1e-3), 0, 1)[..., None]
dark, light = np.array([226.0, 128.0, 16.0]), np.array([255.0, 238.0, 120.0])
rgb = dark + (light - dark) * t
Image.fromarray(np.dstack([rgb, g[..., 3]]).astype(np.uint8), "RGBA").save(os.path.join(OUT, "result_star_lit_c.png"))
