#!/usr/bin/env python3
"""Copies the painted chapter-1 world art into the game (TASK_08):
  skies   art_in/ch01/backgrounds/layers/env*_L0_sky_v2.png -> game_v4/art/world/<env>_L0.png
  layers  art_proc/ch01/backgrounds/layers/env*_{L1_far,L3_mid,L6_fore}_v2.png -> <env>_L1/_L3/_L6.png
The transparent margins are trimmed (so a layer's picture starts at its first painted row/column); the torn
bottom edge of the far and middle layers is kept (it sits behind the next layer / the ground).
  python3 game_v4/tools/build_world.py
"""
import glob
import os
import re

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.join(HERE, "..", "..")
OUT = os.path.join(HERE, "..", "art", "world")
ENVS = ["envA_new", "envA_old", "envB", "envC", "envD", "envE"]
MAX_W = 1680


def trim(im: Image.Image) -> Image.Image:
    a = np.asarray(im)[..., 3]
    ys, xs = np.where(a > 8)
    if len(xs) == 0:
        return im
    return im.crop((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))


def tileable(im: Image.Image, frac=0.2) -> Image.Image:
    """Seamless left-right repeat: the last `frac` of the picture is cross-faded over its start and cut off."""
    a = np.asarray(im).astype(np.float32)
    w = a.shape[1]
    ov = int(w * frac)
    out = a[:, : w - ov].copy()
    r = np.linspace(0.0, 1.0, ov)[None, :, None]
    r = r * r * (3 - 2 * r)
    out[:, :ov] = a[:, w - ov:] * (1.0 - r) + a[:, :ov] * r
    return Image.fromarray(out.clip(0, 255).astype(np.uint8), im.mode)


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    for env in ENVS:
        sky = os.path.join(REPO, "art_in/ch01/backgrounds/layers/%s_L0_sky_v2.png" % env)
        if os.path.exists(sky):
            im = Image.open(sky).convert("RGB")
            im.thumbnail((MAX_W, MAX_W))
            im = tileable(im, 0.25)
            im.save(os.path.join(OUT, env + "_L0.png"))
        for tag, short in (("L1_far", "L1"), ("L3_mid", "L3"), ("L6_fore", "L6")):
            src = os.path.join(REPO, "art_proc/ch01/backgrounds/layers/%s_%s_v2.png" % (env, tag))
            if not os.path.exists(src):
                print("MISSING", src)
                continue
            im = Image.open(src).convert("RGBA")
            if short != "L6":
                im = trim(im)
            if im.width > MAX_W:
                im = im.resize((MAX_W, round(im.height * MAX_W / im.width)), Image.LANCZOS)
            im = tileable(im, 0.22)
            im.save(os.path.join(OUT, "%s_%s.png" % (env, short)))
        print("ok", env)


if __name__ == "__main__":
    main()
