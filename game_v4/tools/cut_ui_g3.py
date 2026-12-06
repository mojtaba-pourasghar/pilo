#!/usr/bin/env python3
"""TASK_21 group 3: menu_main_v4, shop_hub_v4, daily_reward_v4 (art_in/ui_v4/) -> game_v4/art/ui/g3/.
 - menu_main_bg / shop_bg: the whole text-free design (blank plates; the game writes on them).
 - daily: the panel is on a white sheet -> the white is keyed out (flood fill from the corners); the painted green checks and the painted
   glow of day 6 are inpainted away so the game can draw them where the player really is; daily_check.png (one check) and
 - shop icons (coins, diamond, heart, turban, star) cut from the left tabs for the cards."""
import os
import cv2
import numpy as np
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "game_v4", "art", "ui", "g3")
SRC = os.path.join(ROOT, "art_in", "ui_v4")
os.makedirs(OUT, exist_ok=True)


def rd(n):
    return cv2.imread(os.path.join(SRC, n + ".png"), cv2.IMREAD_COLOR)


def save(name, img):
    cv2.imwrite(os.path.join(OUT, name + ".png"), img)


save("menu_main_bg", rd("menu_main_v4"))
save("shop_bg", rd("shop_hub_v4"))

# ---- shop icons from the five left tabs (x 245-382, y 207-917)
shop = rd("shop_hub_v4")
for name, (x0, y0, x1, y1) in {"coins": (258, 218, 370, 328), "diamond": (258, 362, 370, 472), "heart": (258, 506, 370, 616),
                               "turban": (258, 652, 370, 762), "star": (258, 796, 370, 906)}.items():
    crop = shop[y0:y1, x0:x1]
    h, w = crop.shape[:2]
    # alpha = how far a pixel is from the tab's dark brown plate colour, feathered
    ref = np.median(np.concatenate([crop[:6].reshape(-1, 3), crop[-6:].reshape(-1, 3)]), axis=0)
    d = np.linalg.norm(crop.astype(float) - ref, axis=2)
    a = np.clip((d - 38) / 40.0, 0, 1)
    a = cv2.GaussianBlur(a, (0, 0), 1.2)
    # keep only the biggest blob (the icon), drop the plate's edge
    m = (a > 0.5).astype(np.uint8)
    n, l, st, _ = cv2.connectedComponentsWithStats(m)
    if n > 1:
        big = 1 + int(np.argmax(st[1:, 4]))
        keep = cv2.dilate((l == big).astype(np.uint8), np.ones((9, 9), np.uint8))
        a *= keep
    save("shop_icon_" + name, np.dstack([crop, (a * 255).astype(np.uint8)]))

# ---- daily reward
im = rd("daily_reward_v4")
H, W = im.shape[:2]
white = (im.min(axis=2) > 238).astype(np.uint8)
# the outside = white connected to the corners
n, lab = cv2.connectedComponents(white)
outside = np.zeros_like(white)
for c in [(0, 0), (0, W - 1), (H - 1, 0), (H - 1, W - 1)]:
    if white[c]:
        outside |= (lab == lab[c]).astype(np.uint8)
alpha = (1 - outside).astype(np.float32)
alpha = cv2.GaussianBlur(cv2.erode(alpha, np.ones((3, 3), np.uint8)), (0, 0), 1.0)

b, g, r = [im[:, :, i].astype(int) for i in range(3)]
green = ((g > 140) & (r < 110) & (b < 120)).astype(np.uint8)
green[480:] = 0
CHECKS = [(371, 422), (522, 384), (674, 357), (828, 350), (978, 357)]
mask = np.zeros((H, W), np.uint8)
for (cx, cy) in CHECKS:
    cv2.circle(mask, (cx, cy), 26, 255, -1)
clean = im.copy()      # the checks are NOT inpainted (it smears the card borders): the game covers them with a badge or its own check
# day 6 glow: bright warm pixels around the card, outside its core
core = np.zeros((H, W), np.uint8)
cv2.rectangle(core, (1072, 256), (1210, 392), 255, -1)
warm = ((r > 70) & (r - b > 12)).astype(np.uint8)
ell = np.zeros((H, W), np.uint8)
cv2.ellipse(ell, (1140, 322), (108, 122), 0, 0, 360, 255, -1)      # only around card 6 (not card 5's or card 7's borders)
warm[ell == 0] = 0
gm = cv2.dilate(warm, np.ones((9, 9), np.uint8))
gm[core > 0] = 0
gm = cv2.bitwise_or(gm, np.zeros_like(gm))
clean2 = cv2.inpaint(clean, gm, 7, cv2.INPAINT_TELEA)
glow = np.clip(clean.astype(int) - clean2.astype(int), 0, 255).astype(np.uint8)   # not used: glow = orig - clean2 below
glow = np.clip(im.astype(int) - clean2.astype(int), 0, 255).astype(np.uint8)
gx0, gy0, gx1, gy1 = 1000, 190, 1270, 450
glow = glow[gy0:gy1, gx0:gx1]
glow[core[gy0:gy1, gx0:gx1] > 0] = 0
save("daily_bg", np.dstack([clean2, (alpha * 255).astype(np.uint8)]))
# one painted check (a green disc with its white tick), from day 5
cx, cy = CHECKS[4]
chk = im[cy - 26:cy + 26, cx - 26:cx + 26]
yy, xx = np.mgrid[-26:26, -26:26]
ca = np.clip((26 - np.hypot(xx + .5, yy + .5)) / 2.0, 0, 1)
save("daily_check", np.dstack([chk, (ca * 255).astype(np.uint8)]))
print("ok")
