"""Rule 18: the level-1 grass lips had whitish blades along their top edge. Pulls every top pixel that is much lighter than the grass body
back to the grass colour (shape and alpha unchanged). Run once per picture: python tools/unwhite_lip.py <png> [...]"""
import sys
import numpy as np
from PIL import Image

LUM = np.array([0.299, 0.587, 0.114], np.float32)
for path in sys.argv[1:]:
    im = np.asarray(Image.open(path).convert("RGBA")).astype(np.float32)
    h = im.shape[0]
    body = im[int(h * 0.30):int(h * 0.50)]
    mean = body[..., :3][body[..., 3] > 200].mean(axis=0)
    ml = float(mean @ LUM)
    lum = im[..., :3] @ LUM
    over = np.maximum(lum - ml * 0.92, 0.0)
    soft = ml * 0.92 + over * 0.38                                   # the leaf drawing stays, at lower contrast
    colour = np.clip(mean[None, None, :] * (soft / max(ml, 1.0))[..., None], 0, 255)
    ramp = np.clip((0.56 - np.arange(h) / h) / 0.26, 0.0, 1.0)       # full at the tips, fading out: no line
    w = (np.clip(over / (ml * 0.14), 0.0, 1.0) * ramp[:, None])[..., None]
    im[..., :3] = im[..., :3] * (1.0 - w) + colour * w
    Image.fromarray((im + 0.5).clip(0, 255).astype(np.uint8), "RGBA").save(path)
    print("ok", path, mean.astype(int))
