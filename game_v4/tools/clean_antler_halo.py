#!/usr/bin/env python3
"""Q161 (rule 18): the pale glow left round the leaves of Antlerion's antlers (cut from the sheet with its backing). It is
removed by a flood from outside through pale pixels only: a bud's own light stays, its darker outline stops the flood.
Reads the originals from a folder given as argument (so a second run cannot eat further in) and writes art/rig/antlerion_*.
  python3 tools/clean_antler_halo.py <originals: <dir>/{murk,calm,freed}/<part>.png>"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

RIG = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "rig")
PARTS = ["antler_far", "antler_near", "x_antler_a", "x_antler_b", "head"]



def aligned(mask, a):
    """the calm part's clean silhouette laid over another state's cut of the same drawing: the size and shift that best
    cover its dark, painted wood (the sheets' cuts differ by a few px)"""
    lum = a[..., :3].astype(int) @ np.array([3, 6, 1]) / 10
    wood = (a[..., 3] > 60) & (lum < 120 if (lum[a[..., 3] > 60] < 120).sum() > 500 else lum < 170)
    h, w = wood.shape
    best, out = -1.0, None
    for sc in np.linspace(0.94, 1.08, 29):
        m = np.array(Image.fromarray(mask.astype("uint8") * 255).resize((max(1, int(mask.shape[1] * sc)), max(1, int(mask.shape[0] * sc))))) > 127
        big = np.zeros((h + 80, w + 80), bool)
        mh, mw = min(m.shape[0], h + 40), min(m.shape[1], w + 40)
        big[40:40 + mh, 40:40 + mw] = m[:mh, :mw]
        for dy in range(-20, 21):
            for dx in range(-20, 21):
                c = big[40 + dy:40 + dy + h, 40 + dx:40 + dx + w]
                score = (c & wood).sum() / max(1, wood.sum()) - 0.35 * (c & ~(a[..., 3] > 60)).sum() / max(1, c.sum())
                if score > best:
                    best, out = score, c
    return out, best


calm = {}
for state in ("calm", "murk", "freed"):
    for part in PARTS:
        a = np.array(Image.open(os.path.join(sys.argv[1], state, part + ".png")).convert("RGBA"))
        r, g, b = (a[..., i].astype(int) for i in range(3))
        hi = np.maximum(np.maximum(r, g), b)
        lo = np.minimum(np.minimum(r, g), b)
        sat = (hi - lo) / np.maximum(hi, 1)
        lum = (3 * r + 6 * g + b) / 10
        clear = a[..., 3] < 60
        if state == "calm":                       # mint and white, flooded from outside: a bud's darker rim stops it
            pale = (lum > 150) & (((sat < 0.42) & (g >= r - 12)) | (lo > 205))
            lab, _ = ndi.label(clear | pale)
            outside = np.unique(lab[clear])
            halo = np.isin(lab, outside[outside > 0]) & ~clear
            holes = (lo > 225) & (sat < 0.12) & ~clear        # white backing shut in between the tines
            if part == "head":                    # (only the head has backing shut in; in a bud white is its light)
                holes[int(a.shape[0] * 0.55):] = False
                halo[int(a.shape[0] * 0.55):] = False
                lab, n = ndi.label(holes)
                if n:
                    size = ndi.sum(holes, lab, np.arange(1, n + 1))
                    halo |= np.isin(lab, np.nonzero(size > 90)[0] + 1)
        else:
            # murk and freed: their buds are as pale as their glow; keep what the calm state (the same drawing) keeps
            keep, score = aligned(calm[part], a)
            keep = ndi.binary_dilation(keep, iterations=2)
            halo = ~keep & ~clear
            if state == "murk":
                halo &= lum > 85                 # (its own dark smoke tips stay)
            print("   fit %.3f" % score)
        alpha = a[..., 3].astype(float)
        alpha[halo] = 0.0
        for _ in range(3):                        # the pale rim the cut leaves along every edge
            gone = alpha < 40
            rim = ndi.binary_dilation(gone) & ~gone & (lum > 195) & (sat < 0.55) & (b > 110)
            alpha[rim] = 0.0
            halo |= rim
        solid = alpha > 60
        lab, n = ndi.label(solid)
        if n:                                     # crumbs left floating
            size = ndi.sum(solid, lab, np.arange(1, n + 1))
            alpha[np.isin(lab, np.nonzero(size < 40)[0] + 1)] = 0.0
        edge = ndi.binary_dilation(alpha < 1, iterations=1) & (alpha > 0) & ndi.binary_dilation(halo, iterations=2)
        alpha[edge] *= 0.55
        a[..., 3] = alpha.astype("uint8")
        if state == "calm":
            calm[part] = a[..., 3] > 60
        Image.fromarray(a).save(os.path.join(RIG, "antlerion_" + state, part + ".png"))
        print(state, part, int(halo.sum()))
