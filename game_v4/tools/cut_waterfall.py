#!/usr/bin/env python3
"""TASK L3: cuts the owner's waterfall setpiece sheet (art_in/ch01/items/setpiece_waterfall_side_v1.png) and the weather sheet
(art_in/ch01/fx/weather_hazards_v1.png) into game_v4/art/props/waterfall/*.png (white background keyed out, transparent trim).
Pieces (reading order of the sheet): lever_up, lever_down, trough, water_channel, sluice_closed, sluice_open, slope, platform;
weather: rain_1..3, wind_1..3, cloud."""
import os
import cv2
import numpy as np
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "game_v4", "art", "props", "waterfall")
os.makedirs(OUT, exist_ok=True)


def cut(src, names, min_area):
    im = cv2.imread(os.path.join(ROOT, "art_in", "ch01", src), cv2.IMREAD_COLOR)
    non_white = (im.min(axis=2) < 244).astype(np.uint8)
    mask = cv2.dilate(non_white, np.ones((15, 15), np.uint8))
    n, lab, st, _ = cv2.connectedComponentsWithStats(mask)
    boxes = [st[i] for i in range(1, n) if st[i][4] > min_area]
    # reading order: rows (by y band) then x
    boxes.sort(key=lambda b: (round((b[1] + b[3] / 2) / 300), b[0]))
    assert len(boxes) == len(names), (src, len(boxes), len(names))
    for b, name in zip(boxes, names):
        x, y, w, h = b[:4]
        crop = im[y:y + h, x:x + w]
        # alpha: distance from white, flooded from the border so inner whites stay
        diff = 255 - crop.min(axis=2).astype(np.float32)
        a = np.clip((diff - 6) / 40.0, 0, 1)
        out = np.dstack([crop, (a * 255).astype(np.uint8)])
        ys, xs = np.where(out[:, :, 3] > 20)
        out = out[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        cv2.imwrite(os.path.join(OUT, name + ".png"), out)


cut("items/setpiece_waterfall_side_v1.png", ["lever_up", "lever_down", "trough", "water_channel", "sluice_closed", "sluice_open", "slope", "platform"], 4000)
# the weather sheet's drops are loose strokes: fixed boxes (x0, y0, x1, y1 on the 1264 px sheet)
wim = cv2.imread(os.path.join(ROOT, "art_in", "ch01", "fx", "weather_hazards_v1.png"), cv2.IMREAD_COLOR)
for name, (x0, y0, x1, y1) in {"rain_1": (90, 80, 350, 420), "rain_2": (490, 70, 760, 420), "rain_3": (920, 70, 1190, 420),
                              "wind_2": (410, 550, 740, 740), "wind_3": (790, 530, 1240, 740)}.items():
    crop = wim[y0:y1, x0:x1]
    diff = 255 - crop.min(axis=2).astype(np.float32)
    a = np.clip((diff - 6) / 40.0, 0, 1)
    cv2.imwrite(os.path.join(OUT, name + ".png"), np.dstack([crop, (a * 255).astype(np.uint8)]))
print("ok", sorted(os.listdir(OUT)))
