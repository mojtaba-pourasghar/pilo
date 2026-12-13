"""Rule 18: the old smoke / pollen pictures were cut with their white paper around them.
Turns that white into transparency (colour-to-alpha against white) outside the dense purple core,
so no white rim is left. Run once per picture: python tools/unwhite_fx.py <png> [...]"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

for path in sys.argv[1:]:
    im = np.asarray(Image.open(path).convert("RGBA")).astype(np.float32) / 255.0
    rgb, a = im[..., :3], im[..., 3]
    ink = np.clip((1.0 - rgb.min(axis=2)) * 1.25, 0.0, 1.0)      # how far from white
    core = ndimage.binary_opening((ink > 0.6) & (a > 0.5), iterations=1)
    core = ndimage.binary_fill_holes(ndimage.binary_closing(core, iterations=4))
    keep = ndimage.gaussian_filter(ndimage.binary_erosion(core, iterations=3).astype(np.float32), 3.0)
    safe = np.maximum(ink, 1e-3)[..., None]
    pure = np.clip((rgb - (1.0 - safe)) / safe, 0.0, 1.0)         # the colour without the white under it
    k = keep[..., None]
    out = np.dstack([pure * (1.0 - k) + rgb * k, a * (ink * (1.0 - keep) + keep)])
    Image.fromarray((out * 255.0 + 0.5).astype(np.uint8), "RGBA").save(path)
    print("ok", path)
