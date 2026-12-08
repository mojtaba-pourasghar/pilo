"""TASK_30 row 3: picture quality of level 1. Run from game_v4 after pack_l1.py: python tools/fix_l1_quality.py

- old_tree / bush_b / bush_wide: the large pieces of the painted sheets again (2.5-4x the pixels of the kit copies that stood in
  for them), with their pale paper rests and stray neighbours removed;
- spring_idle / spring_hit: the jagged white ring painted round the bouncing mushroom is taken out.
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
L1 = os.path.join(ROOT, "art", "l1")
BIG = {"old_tree": "setp/00", "bush_b": "stealth/01", "bush_wide": "stealth/02"}


def load(name):
    return np.array(Image.open(os.path.join(L1, name + ".png")).convert("RGBA")).astype(float)


def save(a, name):
    im = Image.fromarray(a.clip(0, 255).astype("uint8"))
    im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox())
    im.save(os.path.join(L1, "n", name + ".png"))
    print(name, im.size)


def main_body(al, keep=0.02):
    """drop the islands much smaller than the picture itself"""
    lab, n = ndi.label(al > 40)
    if n < 2:
        return al
    sizes = ndi.sum(np.ones_like(al), lab, range(1, n + 1))
    good = np.isin(lab, 1 + np.flatnonzero(sizes >= sizes.max() * keep))
    return al * ndi.binary_dilation(good, iterations=2)


def big():
    for name, src in BIG.items():
        a = load(src)
        rgb, al = a[..., :3], a[..., 3]
        mn, mx = rgb.min(axis=2), rgb.max(axis=2)
        # paper left inside the crown: near-white without colour (the flowers are small and warmer: they stay)
        paper = (mn > 215) & (mx - mn < 18)
        lab, n = ndi.label(paper)
        if n:
            edge = ndi.binary_dilation(al < 40, iterations=3)
            touching = np.unique(lab[edge & paper])
            al = np.where(np.isin(lab, touching[touching > 0]), 0, al)
        if name == "old_tree":  # no flowers on the tree: every pale patch between its leaves is paper
            pale = (mn > 185) & (mx - mn < 40)
            lab, n = ndi.label(pale)
            if n:
                sizes = ndi.sum(pale, lab, range(1, n + 1))
                al = np.where(ndi.binary_dilation(np.isin(lab, 1 + np.flatnonzero(sizes > 25))), 0, al)
        a[..., 3] = main_body(al, 0.05)
        save(a, name)


def spring():
    for name, src in (("spring_idle", "climb/07"), ("spring_hit", "climb/08")):
        a = load(src)
        rgb, al = a[..., :3], a[..., 3]
        r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        # the ring is lavender-white (blue not below green); the cap's spots and the stem are cream (blue well below green)
        ring = (np.minimum(r, g) > 150) & (b >= g - 10) & (b > 170)
        lab, n = ndi.label(ndi.binary_dilation(ring) & (al > 0))
        bare = ndi.binary_dilation(al < 40, iterations=4)
        touching = np.unique(lab[bare & ring])
        gone = np.isin(lab, touching[touching > 0]) & (b >= g - 30)
        gone = ndi.binary_dilation(gone, iterations=1) & ((b >= g - 30) | (al < 220))
        al = np.where(gone, 0, al)
        a[..., 3] = main_body(al, 0.2)
        save(a, name)


def holes():
    """TASK_28 row 1: white paper shut inside the painting (between stems, woven branches, bridge planks). For the lit mushroom only
    the rows below its cap: the light itself is white."""
    names = ["mush_red_off", "mush_pink_off", "mush_pink_on", "tree_hollow", "rope_bridge"]
    names += sorted(f[:-4] for f in os.listdir(os.path.join(L1, "n")) if f.startswith("house_") and f.endswith(".png"))
    names += ["ar_moss_1", "ar_moss_2", "pulley_down", "pulley_up", "cage_b", "cage_open", "../../props/items/p09"]
    for name in names:
        path = os.path.normpath(os.path.join(L1, "n", name + ".png"))
        a = np.array(Image.open(path).convert("RGBA")).astype(float)
        rgb = a[..., :3]
        mn, mx = rgb.min(axis=2), rgb.max(axis=2)
        core = (a[..., 3] > 150) & (mn >= 240) & (mx - mn <= 14)
        if name == "mush_pink_on":
            core[: int(a.shape[0] * 0.38)] = False
        lab, n = ndi.label(core)
        if n == 0:
            continue
        size = ndi.sum(core, lab, np.arange(1, n + 1))
        hole = np.isin(lab, np.nonzero(size > 24)[0] + 1)
        if not hole.any():
            continue
        ring = ndi.binary_dilation(hole, iterations=2) & ~hole & (mn >= 200) & (mx - mn <= 30)
        al = a[..., 3]
        al[hole] = 0.0
        al[ring] *= 0.3
        Image.fromarray(a.clip(0, 255).astype("uint8")).save(path)      # the size stays: anchors do not move
        print(name, "holes", int(hole.sum()), "px")


if __name__ == "__main__":
    big()
    spring()
    holes()
