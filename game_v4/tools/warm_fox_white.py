"""TASK_35 row 3 (rule 18): Pilo's inherent white (tail tip, chest) becomes warm cream, so no white spot or halo remains.
Only connected near-white areas of >= 8 px are changed (the 2-5 px eye glints are drawn highlights and stay).
   python game_v4/tools/warm_fox_white.py   (from the repo root)"""
import glob
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

CREAM = np.array([246.0, 222.0, 176.0])
tot = 0
for f in sorted(glob.glob('game_v4/art/l1/n/pilo_*.png')):
    im = Image.open(f).convert('RGBA')
    a = np.array(im)
    rgb = a[..., :3].astype(float)
    near = (a[..., 3] > 20) & (rgb.min(-1) >= 205) & (rgb.max(-1) - rgb.min(-1) <= 40)
    lab, k = ndi.label(ndi.binary_dilation(near, iterations=1))
    sizes = ndi.sum(near, lab, range(1, k + 1))
    keep = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s >= 8])
    # soft weight: 0 at min channel 190, 1 at 235; also feather one pixel around
    w = np.clip((rgb.min(-1) - 190.0) / 45.0, 0, 1) * keep
    w = np.maximum(w, ndi.gaussian_filter(w, 0.8) * keep)
    lum = rgb.mean(-1, keepdims=True) / 255.0
    target = CREAM * np.clip(lum, 0.0, 1.0) ** 1.0
    out = rgb * (1 - w[..., None]) + target * w[..., None]
    n = int((w > 0.5).sum())
    if n:
        a[..., :3] = np.clip(out, 0, 255).astype(np.uint8)
        Image.fromarray(a).save(f)
        tot += n
        print(f.split('/')[-1], n)
print('changed px', tot)
