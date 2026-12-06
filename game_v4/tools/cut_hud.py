#!/usr/bin/env python3
"""Cuts the HUD elements of art_in/ui_v4/hud_v4.png (a 1680x944 design on a grey cloudy background) into transparent
pieces under game_v4/art/ui/hud/ (TASK_18): the grey background is removed by segmentation (the elements are saturated or
dark, the cloud is light and grey), holes are filled, the edge is feathered. Things the game changes at run time
(hearts, arrows, keys, the progress fill, the icon of the fire button) are painted OUT of their frame (cv2.inpaint) and cut
as separate sprites, so the frames stay empty and the game draws the numbers/icons itself.
  python3 game_v4/tools/cut_hud.py
"""
import os
import numpy as np, cv2
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
SRC = os.path.join(ROOT, "art_in", "ui_v4", "hud_v4.png")
OUT = os.path.join(ROOT, "game_v4", "art", "ui", "hud")
os.makedirs(OUT, exist_ok=True)
img = np.array(Image.open(SRC).convert("RGB"))
hsv = cv2.cvtColor(img, cv2.COLOR_RGB2HSV).astype(np.float32)

# bounding boxes in the design (x0, y0, x1, y1)
BOX = {
    "pause": (12, 8, 152, 146), "hearts_frame": (158, 28, 510, 126), "progress_frame": (578, 26, 1102, 76),
    "keys_pill": (708, 74, 970, 160), "coin_frame": (1190, 28, 1420, 122), "dew_frame": (1436, 28, 1664, 122),
    "companion_btn": (12, 690, 242, 914), "ammo_frame": (228, 770, 548, 884),
    "fire_btn": (1414, 668, 1672, 922), "jump_btn": (1252, 596, 1440, 782), "skill_btn": (1444, 466, 1638, 650),
}


def mask_of(box, pad=6):
    x0, y0, x1, y1 = box
    sub = hsv[y0:y1, x0:x1]
    sat, val = sub[..., 1] / 255.0, sub[..., 2] / 255.0
    m = ((sat > 0.28) | (val < 0.42)).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8))
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((9, 9), np.uint8))
    # fill holes, keep the biggest piece
    cnts, _ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    best = max(cnts, key=cv2.contourArea)
    full = np.zeros_like(m)
    cv2.drawContours(full, [best], -1, 1, -1)
    full = cv2.erode(full, np.ones((3, 3), np.uint8))
    return full


LAYOUT = {}


def save(name, rgb, mask, box):
    x0, y0, x1, y1 = box
    a = cv2.GaussianBlur(mask.astype(np.float32), (0, 0), 1.1)
    a = np.clip((a - 0.45) / 0.35, 0, 1)
    # the colour of the edge pixels is taken from inside (no grey fringe of the old background)
    core = cv2.erode((a > 0.97).astype(np.uint8), np.ones((3, 3), np.uint8))
    fix = ((core == 0) & (a > 0.0)).astype(np.uint8) * 255
    rgb = cv2.inpaint(np.ascontiguousarray(rgb), fix, 3, cv2.INPAINT_TELEA)
    rgba = np.dstack([rgb, (a * 255).astype(np.uint8)])
    ys, xs = np.where(a > 0.05)
    crop = rgba[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    Image.fromarray(crop).save(os.path.join(OUT, name + ".png"))
    LAYOUT[name] = [x0 + int(xs.min()), y0 + int(ys.min()), int(crop.shape[1]), int(crop.shape[0])]
    return crop.shape


def piece(name, box):
    m = mask_of(box)
    x0, y0, x1, y1 = box
    return save(name, img[y0:y1, x0:x1].copy(), m, box)


def erase(rgb, mask):
    """paint the masked pixels out with the frame around them"""
    m = cv2.dilate(mask.astype(np.uint8), np.ones((5, 5), np.uint8))
    return cv2.inpaint(rgb, m * 255, 6, cv2.INPAINT_TELEA)


shapes = {}
for n in ("pause", "coin_frame", "dew_frame", "companion_btn", "jump_btn", "skill_btn"):
    shapes[n] = piece(n, BOX[n])

# hearts: the frame without them + one heart
x0, y0, x1, y1 = BOX["hearts_frame"]
sub = img[y0:y1, x0:x1].copy()
red = ((sub[..., 0] > 190) & (sub[..., 1] < 140) & (sub[..., 2] < 150)) | ((sub[..., 0] > 230) & (sub[..., 1] < 190) & (sub[..., 2] < 190) & (sub[..., 0] - sub[..., 1] > 60))
shapes["hearts_frame"] = save("hearts_frame", erase(sub, red), mask_of(BOX["hearts_frame"]), BOX["hearts_frame"])
hx0, hx1 = 186 - x0, 243 - x0
heart = sub[8:90, hx0:hx1].copy()
hm = red[8:90, hx0:hx1].astype(np.uint8)
hm = cv2.morphologyEx(hm, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
save("heart", heart, hm, (0, 0, 0, 0))

# the progress bar: the fill and the marker painted out (the game draws a gold fill and the marker)
x0, y0, x1, y1 = BOX["progress_frame"]
sub = img[y0:y1, x0:x1].copy()
orig = sub.copy()
gold = (sub[..., 0] > 190) & (sub[..., 1] > 140) & (sub[..., 2] < 170)
gold[:, :14] = False
gold[:, 250:] = False
gold = cv2.morphologyEx(gold.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)) > 0
for r in range(10, sub.shape[0] - 8):
    cols = np.where(gold[r, :250])[0]
    if len(cols):
        ref = sub[r, 330:360].astype(np.float32).mean(axis=0)
        sub[r, cols.min() - 1:cols.max() + 3] = ref
sub = cv2.GaussianBlur(sub, (0, 0), 0.6)
shapes["progress_frame"] = save("progress_frame", sub, mask_of(BOX["progress_frame"]), BOX["progress_frame"])
mk = np.zeros(gold.shape, np.uint8)
mk[:, 160:230] = ((orig[:, 160:230, 0] > 215) & (orig[:, 160:230, 1] > 170) & (orig[:, 160:230, 2] < 200)).astype(np.uint8)
mk = cv2.morphologyEx(mk, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
save("progress_marker", orig, mk, (0, 0, 0, 0))

# the keys pill: empty + two keys
x0, y0, x1, y1 = BOX["keys_pill"]
sub = img[y0:y1, x0:x1].copy()
hs = cv2.cvtColor(sub, cv2.COLOR_RGB2HSV)
keym = ((hs[..., 1] > 120) & (hs[..., 2] > 150) & (((hs[..., 0] > 90) & (hs[..., 0] < 125)) | ((hs[..., 0] > 5) & (hs[..., 0] < 25))))
keym[:, :40] = False; keym[:, -40:] = False
shapes["keys_pill"] = save("keys_pill", erase(sub, keym), mask_of(BOX["keys_pill"]), BOX["keys_pill"])
for nm, (kx0, ky0, kx1, ky1) in {"key_blue": (56, 16, 112, 70), "key_orange": (150, 16, 206, 70)}.items():
    km = np.zeros(keym.shape, np.uint8)
    reg = cv2.cvtColor(sub[ky0:ky1, kx0:kx1], cv2.COLOR_RGB2HSV)
    km[ky0:ky1, kx0:kx1] = ((reg[..., 2] > 135) & (reg[..., 1] > 70)).astype(np.uint8)
    km = cv2.morphologyEx(km, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
    save(nm, sub, km, (0, 0, 0, 0))

# the ammo bar: empty + one arrow
x0, y0, x1, y1 = BOX["ammo_frame"]
sub = img[y0:y1, x0:x1].copy()
hs = cv2.cvtColor(sub, cv2.COLOR_RGB2HSV)
arrow = (hs[..., 2] > 140) & (hs[..., 1] > 60)
arrow[:, :26] = False; arrow[:, -26:] = False; arrow[:14] = False; arrow[-14:] = False
shapes["ammo_frame"] = save("ammo_frame", erase(sub, arrow), mask_of(BOX["ammo_frame"]), BOX["ammo_frame"])
am = np.zeros(arrow.shape, np.uint8)
reg = hs[16:96, 34:106]
am[16:96, 34:106] = ((reg[..., 2] > 140) & (reg[..., 1] > 60)).astype(np.uint8)
am = cv2.morphologyEx(am, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
save("arrow", sub, am, (0, 0, 0, 0))

# the fire button: the bow icon painted out (the game draws the bow or the hammer on it)
x0, y0, x1, y1 = BOX["fire_btn"]
sub = img[y0:y1, x0:x1].copy()
h, w = sub.shape[:2]
yy, xx = np.mgrid[0:h, 0:w]
cx, cy = w * 0.5, h * 0.5
r = np.hypot(xx - cx, yy - cy)
hs = cv2.cvtColor(sub, cv2.COLOR_RGB2HSV)
icon = (r < w * 0.34) & (hs[..., 1] < 150) & (hs[..., 2] > 170)
icon |= (r < w * 0.34) & (sub[..., 0] > 230) & (sub[..., 1] > 190)
shapes["fire_btn"] = save("fire_btn", erase(sub, icon), mask_of(BOX["fire_btn"]), BOX["fire_btn"])
m = icon.astype(np.uint8)
m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
save("fire_icon_bow", sub, m, (0, 0, 0, 0))
print(shapes)

import json
json.dump({"design": [1680, 944], "pieces": LAYOUT}, open(os.path.join(ROOT, "game_v4", "data", "ui_hud.json"), "w"), indent=1)


# ---- TASK_23C: clean interiors. The inpainted frames (hearts, ammo, keys, fire button) kept smudges; the interior of each
# is repainted from a clean navy / orange source: navy tiles from the empty right half of the coin frame, an orange radial for the
# fire button. Only the gold border (outer ~13 px) of the original is kept.
def _load(n):
    return np.array(Image.open(os.path.join(OUT, n + ".png")).convert("RGBA"))


def _save(n, a):
    Image.fromarray(a).save(os.path.join(OUT, n + ".png"))


for name, border in (("hearts_frame", 14), ("ammo_frame", 14), ("keys_pill", 15)):
    a = _load(name)
    h, w = a.shape[:2]
    hs_ = cv2.cvtColor(np.ascontiguousarray(a[..., :3]), cv2.COLOR_RGB2HSV)
    grey = (hs_[..., 1] < 55) & (hs_[..., 2] > 140) & ((a[..., 0].astype(int) - a[..., 2].astype(int)) < 30)              # leftovers of the old grey background
    a[..., 3] = np.where(grey, 0, a[..., 3])
    inner = cv2.erode((a[..., 3] > 200).astype(np.uint8), np.ones((border * 2 + 1, border * 2 + 1), np.uint8)) > 0
    yy = np.linspace(0, 1, h)[:, None]
    xx = np.linspace(0, 1, w)[None, :]
    top, bot = np.array([22, 52, 130], np.float32), np.array([10, 26, 82], np.float32)
    fill = top[None, None, :] * (1 - yy)[..., None] + bot[None, None, :] * yy[..., None]
    fill = fill + 5.0 * np.sin(xx * 38.0)[..., None] * np.sin(yy * 9.0)[..., None]
    m = cv2.GaussianBlur(inner.astype(np.float32), (0, 0), 2.0)[..., None]
    a[..., :3] = (a[..., :3] * (1 - m) + np.clip(fill, 0, 255) * m).astype(np.uint8)
    _save(name, a)
f = _load("fire_btn")
h, w = f.shape[:2]
yy, xx = np.mgrid[0:h, 0:w]
r = np.hypot(xx - w * 0.5, yy - h * 0.5)
disc = r < w * 0.36
core = np.array([232, 98, 20], np.float32)
edge = np.array([214, 70, 10], np.float32)
t = np.clip(r / (w * 0.36), 0, 1)[..., None]
col = core * (1 - t) + edge * t + 14.0 * np.clip(1 - np.hypot(xx - w * 0.42, yy - h * 0.36) / (w * 0.3), 0, 1)[..., None]
mm = cv2.GaussianBlur(disc.astype(np.float32), (0, 0), 3.0)[..., None]
f[..., :3] = (f[..., :3] * (1 - mm) + np.clip(col, 0, 255) * mm).astype(np.uint8)
_save("fire_btn", f)
