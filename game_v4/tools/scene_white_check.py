#!/usr/bin/env python3
"""scene_white_check (TASK_28 A3): no white blotches in the FINAL pictures of the level (the clean shots of tests/contact_check.gd
--shots). Fails on every cluster of near-white pixels (all channels >= 245) larger than 30 px outside the HUD, unless it is listed
with a reason in tools/scene_white_allow.json ({"level", "x0","y0","x1","y1" world box, "why"}: sun, painted light, ...).
A crop sheet of the failures is written beside the shots (white_findings.jpg) - LOOK at it.
  python tools/scene_white_check.py <shots dir>"""
import os, sys, json
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

ROOT = os.path.dirname(os.path.abspath(__file__))
shots = sys.argv[1]
index = json.load(open(os.path.join(shots, "index.json"), encoding="utf-8"))
allow_file = os.path.join(ROOT, "scene_white_allow.json")
allow = json.load(open(allow_file, encoding="utf-8")) if os.path.exists(allow_file) else []


def hud_mask(h, w):
    m = np.zeros((h, w), bool)
    m[:200, 300:w - 300] = True          # progress bar, goal chip, banners
    m[:140, :110] = True                 # pause
    m[:140, w - 330:] = True             # coins, dew, counters
    m[h - 145:, :420] = True             # companion and ammo
    m[h - 80:, 380:900] = True           # the hint line
    m[430:, w - 320:] = True             # jump and hammer / bow buttons
    m[300:, w - 190:] = True             # skill button
    return m


found = []
for e in index:
    a = np.array(Image.open(os.path.join(shots, e["shot"])).convert("RGB"))
    white = a.min(-1) >= 245
    if not e.get("nohud"):
        white &= ~hud_mask(*a.shape[:2])
    lab, n = ndi.label(white)
    for i, sl in enumerate(ndi.find_objects(lab)):
        area = int((lab[sl] == i + 1).sum())
        if area <= 30:
            continue
        cx, cy = (sl[1].start + sl[1].stop) / 2, (sl[0].start + sl[0].stop) / 2
        wx = e["x0"] + cx / a.shape[1] * (e["x1"] - e["x0"])
        wy = e["y0"] + cy / a.shape[0] * (e["y1"] - e["y0"])
        if any(q["level"] == e["level"] and q["x0"] <= wx <= q["x1"] and q["y0"] <= wy <= q["y1"] for q in allow):
            continue
        if any(f["level"] == e["level"] and abs(f["wx"] - wx) < 40 and abs(f["wy"] - wy) < 40 for f in found):
            continue                     # the same blotch seen from the next shot
        found.append({"level": e["level"], "wx": wx, "wy": wy, "area": area, "shot": e["shot"], "c": (cx, cy)})

found.sort(key=lambda f: -f["area"])
for f in found:
    print("WHITE %s world (%5d, %5d) %5d px  in %s" % (f["level"], f["wx"], f["wy"], f["area"], f["shot"]))
if found:
    part = found[:48]
    sheet = Image.new("RGB", (6 * 260, ((len(part) + 5) // 6) * 260))
    for i, f in enumerate(part):
        im = Image.open(os.path.join(shots, f["shot"])).convert("RGB")
        x, y = int(f["c"][0]), int(f["c"][1])
        c = im.crop((x - 65, y - 65, x + 65, y + 65)).resize((260, 260), Image.NEAREST)
        ImageDraw.Draw(c).text((4, 4), "%s %d,%d %dpx" % (f["level"][-1], f["wx"], f["wy"], f["area"]), fill=(255, 0, 0))
        sheet.paste(c, ((i % 6) * 260, (i // 6) * 260))
    sheet.save(os.path.join(shots, "white_findings.jpg"), quality=88)
print("scene_white_check: %d shots, %d white blotches" % (len(index), len(found)))
sys.exit(1 if found or not index else 0)
