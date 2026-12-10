#!/usr/bin/env python3
"""TASK_39 row 4 / rule 25: the young grandfather's mouth and eye patches (art/rig3/grandfather/mouth_*.png, eye_*.png) are darker and duller than the
skin of the head picture under them (head skin ~ (240,168,119), patches ~ (215-229,130-145,90-102)) and end in a hard edge: the face looks pasted.
For every patch: where it lies on the head picture (manifest `at` / `pivot`, the patch has twice the head's pixel density), the colour of the head
under its rim is compared with the patch's own rim; the difference is smoothed over the patch (full at the rim, 60 % in the middle so the lips and the
iris keep their own colour) and added; the alpha edge is eroded 1 px and feathered so the patch melts into the face. The ponytail takes the colour of
the head's hair. The original pictures are kept as *_orig.png beside them the first time (outside the import: tools/_gf_orig/).
  python tools/fix_gf_face.py"""
import json
import os
import shutil
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
D = os.path.join(ROOT, "art", "rig3", "grandfather")
KEEP = os.path.join(os.path.dirname(os.path.abspath(__file__)), "_gf_orig")
man = json.load(open(os.path.join(ROOT, "data", "rig_grandfather.json"), encoding="utf-8"))["parts"]
os.makedirs(KEEP, exist_ok=True)


def load(name):
    src = os.path.join(KEEP, name + ".png")
    if not os.path.exists(src):
        shutil.copy(os.path.join(D, name + ".png"), src)
    return np.array(Image.open(src).convert("RGBA")).astype(float)


head = load("head")
hs = float(man["head"]["scale"])


def fix(part, names):
    p = man[part]
    ps = float(p["scale"])
    k = ps / hs                                  # patch px -> head px
    for n in names:
        v = [vv for vv in p["variants"].values() if vv["file"].endswith("/%s.png" % n)][0]
        a = load(n)
        h, w = a.shape[:2]
        tl = np.array([p["at"][0] - v["pivot"][0] * k, p["at"][1] - v["pivot"][1] * k])
        alpha = a[..., 3] / 255.0
        solid = alpha > 0.85
        rim = solid & ~ndi.binary_erosion(solid, iterations=7)
        ys, xs = np.nonzero(rim)
        hx = np.clip((tl[0] + xs * k).astype(int), 0, head.shape[1] - 1)
        hy = np.clip((tl[1] + ys * k).astype(int), 0, head.shape[0] - 1)
        hc = head[hy, hx]
        ok = (hc[:, 3] > 230) & (hc[:, 0] > 170) & (hc[:, 0] > hc[:, 1] + 20)          # only where the head really is skin
        if ok.sum() < 20:
            print(n, "no skin under the rim: left alone")
            continue
        delta = np.zeros((h, w, 3))
        wgt = np.zeros((h, w))
        delta[ys[ok], xs[ok]] = hc[ok][:, :3] - a[ys[ok], xs[ok]][:, :3]
        wgt[ys[ok], xs[ok]] = 1.0
        sg = max(h, w) * 0.16
        dn = np.dstack([ndi.gaussian_filter(delta[..., c], sg) for c in range(3)])
        wn = np.maximum(ndi.gaussian_filter(wgt, sg), 1e-6)[..., None]
        field = dn / wn
        dist = ndi.distance_transform_edt(solid)                                        # 0 at the rim .. large in the middle
        keep = np.clip(1.0 - 0.25 * np.clip(dist / 20.0, 0.0, 1.0), 0.75, 1.0)[..., None]
        out = a.copy()
        out[..., :3] = np.clip(a[..., :3] + field * keep, 0, 255)
        al = ndi.gaussian_filter(ndi.binary_erosion(alpha > 0.5, iterations=1).astype(float), 1.6)
        out[..., 3] = np.minimum(a[..., 3], al * 255.0)
        Image.fromarray(out.astype(np.uint8)).save(os.path.join(D, n + ".png"))
        print(n, "rim colour moved by", np.round(np.median(delta[ys[ok], xs[ok]], axis=0), 1))


fix("mouth", ["mouth_calm", "mouth_smile", "mouth_talk", "mouth_shout"])
fix("eye", ["eye_open", "eye_half", "eye_closed"])
# the ponytail: the head's hair colour
pony = load("pony")
hh = head[..., :3].sum(axis=2) < 330
ph = pony[..., :3].sum(axis=2) < 330
dh = head[(head[..., 3] > 200) & hh][:, :3].mean(axis=0)
dp = pony[(pony[..., 3] > 200) & ph][:, :3].mean(axis=0)
pony[..., :3] = np.clip(pony[..., :3] + (dh - dp), 0, 255)
Image.fromarray(pony.astype(np.uint8)).save(os.path.join(D, "pony.png"))
print("pony hair moved by", np.round(dh - dp, 1))
