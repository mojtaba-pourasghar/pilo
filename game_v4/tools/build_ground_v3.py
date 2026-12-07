#!/usr/bin/env python3
"""TASK_27 row 7: the level ground from art/v3/ground_tiles_v3 (#0 grass strip, #3 dirt): seamless dirt body and seamless grass lip.
  art/ground/l1c_rock.png / l1c_lip.png (colour), l1g_* (the same, desaturated and cooled: the grey forest)."""
import os
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
V3 = os.path.join(ROOT, "art", "v3", "ground_tiles_v3")
OUT = os.path.join(ROOT, "art", "ground")


def seamless(a, bx, by):
    """a: HxWx4 float. blend with the half-rolled copy so both edges match (bx/by = blend band width in px, 0 = off)."""
    h, w = a.shape[:2]
    out = a
    if bx:
        m = np.ones(w)
        ramp = np.linspace(0, 1, bx)
        m[:bx] = ramp
        m[-bx:] = ramp[::-1]
        m = m[None, :, None]
        out = out * m + np.roll(out, w // 2, axis=1) * (1 - m)
    if by:
        m = np.ones(h)
        ramp = np.linspace(0, 1, by)
        m[:by] = ramp
        m[-by:] = ramp[::-1]
        m = m[:, None, None]
        out = out * m + np.roll(out, h // 2, axis=0) * (1 - m)
    return out


def grey(im):
    a = np.array(im).astype(float)
    g = a[..., :3].mean(axis=2, keepdims=True)
    a[..., :3] = (a[..., :3] * 0.35 + g * 0.65) * np.array([0.82, 0.9, 0.9])
    return Image.fromarray(a.clip(0, 255).astype("uint8"))


def main():
    dirt = np.array(Image.open(os.path.join(V3, "03.png")).convert("RGBA")).astype(float)
    dirt = dirt[24:-14, 14:-14]
    dirt[..., 3] = 255
    t = seamless(dirt, 60, 50)
    h, w = t.shape[:2]
    big = Image.fromarray(t.clip(0, 255).astype("uint8")).resize((512, 512), Image.LANCZOS)
    big.save(os.path.join(OUT, "l1c_rock.png"))
    grey(big).save(os.path.join(OUT, "l1g_rock.png"))
    g = np.array(Image.open(os.path.join(V3, "00.png")).convert("RGBA")).astype(float)
    g = g[:, 16:-16]
    # keep the grass and the first rows of soil as the lip
    ys = np.nonzero(g[..., 3].max(axis=1) > 20)[0]
    g = g[ys[0]: ys[0] + 96]
    # premultiplied blend so transparent pixels do not bleed colour
    pm = g.copy()
    pm[..., :3] *= pm[..., 3:4] / 255.0
    pm = seamless(pm, 70, 0)
    al = pm[..., 3:4]
    rgb = np.where(al > 1, pm[..., :3] / np.maximum(al, 1) * 255.0, 0)
    # the bottom of the strip melts into the dirt body (no straight cut), and the first rows stay empty: the Line2D
    # repeats the texture, so an opaque last row would bleed into row 0 as a hairline above the grass
    fade = np.ones(al.shape[0])
    fade[-30:] = np.linspace(1, 0, 30)
    fade[:2] = 0
    al = al * fade[:, None, None]
    lip = Image.fromarray(np.concatenate([rgb, al], axis=2).clip(0, 255).astype("uint8"))
    lip.save(os.path.join(OUT, "l1c_lip.png"))
    grey(lip).save(os.path.join(OUT, "l1g_lip.png"))
    # the same strips shifted by half a tile: drawn under the lip, so a hairline at the lip's wrap shows grass, not earth
    for n in ("l1c", "l1g"):
        a = np.array(Image.open(os.path.join(OUT, n + "_lip.png")))
        Image.fromarray(np.roll(a, a.shape[1] // 2, axis=1)).save(os.path.join(OUT, n + "_lip_b.png"))
    print("ground v3 written", lip.size, big.size)


main()
