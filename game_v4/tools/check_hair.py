#!/usr/bin/env python3
"""TASK_06: the hair curls must lie on the hair line: no curl tip may stand more than 6% of the head's height above
(outside) the head picture. Run after build_rig_arsam.py; exits 1 on a breach.   python3 game_v4/tools/check_hair.py"""
import json, math, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
d = json.load(open(os.path.join(R, "data/rig_arsam.json")))["parts"]
head = d["head"]
hs = head["scale"] if not isinstance(head["scale"], list) else head["scale"][0]
img = np.asarray(Image.open(os.path.join(R, head["variants"]["calm"]["file"].replace("res://", ""))).convert("RGBA"))
solid = img[..., 3] > 100
dist = ndi.distance_transform_edt(~solid)
limit = 0.06 * img.shape[0]
worst = 0.0
for n in ("curl_1", "curl_2", "curl_3", "curl_4"):
    c = d[n]
    pic = np.asarray(Image.open(os.path.join(R, c["file"].replace("res://", ""))).convert("RGBA"))[..., 3] > 100
    ys, xs = np.where(pic)
    px, py = c["pivot"]
    k = c["scale"] / hs
    far = max(zip(xs, ys), key=lambda p: (p[0] - px) ** 2 + (p[1] - py) ** 2)
    vx, vy = (far[0] - px) * k, (far[1] - py) * k
    r = c["rest_rot"]
    tx = c["at"][0] + vx * math.cos(r) - vy * math.sin(r)
    ty = c["at"][1] + vx * math.sin(r) + vy * math.cos(r)
    ix, iy = int(round(tx)), int(round(ty))
    out = 0.0 if not (0 <= iy < dist.shape[0] and 0 <= ix < dist.shape[1]) and False else (dist[iy, ix] if (0 <= iy < dist.shape[0] and 0 <= ix < dist.shape[1]) else abs(min(0, iy)) + 1)
    worst = max(worst, out)
    print("%s: tip at (%.0f, %.0f), %.1f px outside the head picture (limit %.1f)" % (n, tx, ty, out, limit))
sys.exit(1 if worst > limit else 0)
