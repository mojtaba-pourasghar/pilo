"""TASK_30 row 2: the pieces of the climbing vine from the P17 sheet (art/v3/vines_v3).

art/l1/n/vine_core.png   a straight stem strip, unbent column by column out of the long wavy stem and mirrored so that it tiles
art/l1/n/vine_leaf_N.png the three leaf pairs; vine_curl_N.png the two curled shoots
Run from game_v4: python tools/build_vine.py
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "v3", "vines_v3")
OUT = os.path.join(ROOT, "art", "l1", "n")
HALF = 17  # half of the stem's thickness in the source picture


def runs(col):
    on = np.flatnonzero(col > 120)
    if on.size == 0:
        return []
    cut = np.flatnonzero(np.diff(on) > 1) + 1
    return [(s[0], s[-1]) for s in np.split(on, cut)]


def midline(a):
    """the middle of the stem and its thickness, from the columns where no leaf joins it (the others are bridged)"""
    h, w = a.shape[:2]
    xs, mids, thick = [], [], []
    last = None
    for x in range(14, w - 14):
        ok = [r for r in runs(a[:, x, 3]) if 12 <= r[1] - r[0] <= HALF * 2.2]
        if last is not None:
            ok = [r for r in ok if abs((r[0] + r[1]) / 2.0 - last[1]) <= 4 + (x - last[0]) * 0.8]
        if not ok:
            continue
        r = max(ok, key=lambda r: r[1] - r[0]) if last is None else min(ok, key=lambda r: abs((r[0] + r[1]) / 2.0 - last[1]))
        last = (x, (r[0] + r[1]) / 2.0)
        xs.append(x)
        mids.append(last[1])
        thick.append(r[1] - r[0])
    full = np.arange(xs[0], xs[-1] + 1)
    m = np.interp(full, xs, mids)
    m = np.convolve(np.pad(m, 6, mode="edge"), np.ones(13) / 13.0, mode="valid")
    return full, m, float(np.median(thick))


def core():
    a = np.array(Image.open(os.path.join(SRC, "02.png")).convert("RGBA")).astype(float)
    h = a.shape[0]
    xs, mids, thick = midline(a)
    half = int(thick / 2) - 1  # stay inside the stem: its own outline and the leaves are left out
    strip = np.zeros((half * 2 + 1, len(xs), 4))
    yy = np.arange(strip.shape[0]) - half
    for i, x in enumerate(xs):
        for c in range(4):
            strip[:, i, c] = np.interp(mids[i] + yy, np.arange(h), a[:, x, c])
    # a soft round edge, shaded toward the sides like the painted stem
    k = np.abs(yy) / (half + 0.5)
    strip[:, :, 3] = (np.clip((1.0 - k) * (half + 0.5) / 1.6, 0, 1) * 255)[:, None]
    strip[:, :, :3] *= (1.0 - 0.45 * k ** 3)[:, None, None]
    im = Image.fromarray(strip.clip(0, 255).astype(np.uint8))
    both = Image.new("RGBA", (im.width * 2, im.height))
    both.paste(im, (0, 0))
    both.paste(im.transpose(Image.FLIP_LEFT_RIGHT), (im.width, 0))
    both.save(os.path.join(OUT, "vine_core.png"))
    print("vine_core", both.size, "stem", thick)


def main():
    core()
    for i, n in enumerate(["06", "07", "08"]):
        Image.open(os.path.join(SRC, n + ".png")).save(os.path.join(OUT, "vine_leaf_%d.png" % i))
    for i, n in enumerate(["03", "05"]):
        Image.open(os.path.join(SRC, n + ".png")).save(os.path.join(OUT, "vine_curl_%d.png" % i))


if __name__ == "__main__":
    main()
