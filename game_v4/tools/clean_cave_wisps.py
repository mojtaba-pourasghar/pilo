"""TASK_35 rows 3-4 (rules 18): the cave layers l1_cage_L3 / L6 carry painted white smoke curls above the mushrooms and white
paper patches. Near-white, unsaturated pixels (min channel >= 185, chroma <= 45) are made transparent (a 1 px feather), then
stray specks (< 12 px) are dropped.   python game_v4/tools/clean_cave_wisps.py   (from the repo root)"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

for n in sys.argv[1:] or ['L3', 'L6']:
    f = 'game_v4/art/world/l1_cage_%s.png' % n
    im = Image.open(f).convert('RGBA')
    a = np.array(im)
    rgb = a[..., :3].astype(int)
    pale = (a[..., 3] > 8) & (rgb.min(-1) >= 185) & (rgb.max(-1) - rgb.min(-1) <= 45)
    pale = ndi.binary_dilation(pale, iterations=1) & (rgb.min(-1) >= 150)
    out = a.copy()
    out[pale, 3] = 0
    # specks left behind
    solid = out[..., 3] > 8
    lab, k = ndi.label(solid)
    sizes = ndi.sum(solid, lab, range(1, k + 1))
    small = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s < 12])
    out[small, 3] = 0
    print(n, 'removed', int(pale.sum()), 'px, specks', int(small.sum()))
    Image.fromarray(out).save(f)
