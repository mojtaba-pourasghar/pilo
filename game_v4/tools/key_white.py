#!/usr/bin/env python3
"""TASK_39 row 1 (Q96): takes a WHITE ground out of a picture (rule 18 / 25).
Not a plain flood fill: (1) every white area that touches the border OR is a closed hole of >= HOLE px (the space between cage bars, the rim
of a frame) becomes transparent; small bright glints inside the object stay; (2) the soft rim next to a removed area is 'colour to alpha'
(the pigment is unmixed from the white) so no white fringe is left on a dark ground.
  key_white(path, hole=400) -> RGBA uint8 array;  soft_white(path) -> RGBA with colour-to-alpha everywhere (glows, sparks, smoke)"""
import numpy as np
from PIL import Image
from scipy import ndimage as ndi


def key_white(path, hole=400, thr=236, rim=3):
    a = np.array(Image.open(path).convert("RGB")).astype(float)
    mn = a.min(axis=2)
    white = mn >= thr
    lab, n = ndi.label(white)
    sizes = ndi.sum(white, lab, index=np.arange(1, n + 1))
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]])).tolist()) - {0}
    clear = np.zeros_like(white)
    for i, s in enumerate(sizes, start=1):
        if i in border or s >= hole:
            clear |= lab == i
    near = ndi.binary_dilation(clear, iterations=rim) & ~clear
    lin = np.clip((255.0 - mn) / (255.0 - 170.0), 0.0, 1.0)
    alpha = np.where(near, np.where(mn > 170, lin, 1.0), 1.0)
    alpha = np.where(clear, 0.0, alpha)
    aa = np.maximum(alpha, 1e-3)[..., None]
    col = np.clip((a - 255.0 * (1.0 - aa)) / aa, 0, 255)
    col = np.where(near[..., None], col, a)
    return np.dstack([col, alpha * 255.0]).astype(np.uint8)


def soft_white(path, gain=4.0, floor=0.02):
    a = np.array(Image.open(path).convert("RGB")).astype(float)
    lin = np.clip((255.0 - a.min(axis=2)) / 255.0, 0.0, 1.0)
    alpha = np.clip((lin - floor) * gain, 0.0, 1.0)
    aa = np.maximum(alpha, 1e-3)[..., None]
    col = np.clip((a - 255.0 * (1.0 - aa)) / aa, 0, 255)
    # a pale core (the white heart of a star) would be unmixed to nothing: whatever the glow closes in stays solid
    solid = alpha > 0.25
    inner = ndi.binary_fill_holes(solid) & ~solid
    alpha = np.where(inner, 1.0, alpha)
    col = np.where(inner[..., None], np.minimum(a + 0.0, 255.0), col)
    return np.dstack([col, alpha * 255.0]).astype(np.uint8)
