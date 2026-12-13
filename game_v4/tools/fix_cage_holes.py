"""Rule 18: l1_cage_L3 was cut from a painting on white. Between the mushroom stems pale paper stayed opaque (white patches in the game),
and the spots of the caps were cut away as holes. Clears the paper (lower part only: the stalactites above are pale on purpose) and
fills the cap holes with a lighter shade of the cap. Run once: python tools/fix_cage_holes.py"""
import numpy as np
from PIL import Image
from scipy import ndimage

P = "art/world/l1_cage_L3.png"
im = np.asarray(Image.open(P).convert("RGBA")).copy()
rgb = im[..., :3].astype(np.int32)
a = im[..., 3]
low = np.zeros(a.shape, bool)
low[int(a.shape[0] * 0.55):] = True

# 1) the spots: small holes whose rim is a bright cap
lab, n = ndimage.label((a < 128) & low)
filled = 0
for i, sl in enumerate(ndimage.find_objects(lab)):
    ys, xs = sl
    sl = (slice(max(ys.start - 3, 0), ys.stop + 3), slice(max(xs.start - 3, 0), xs.stop + 3))
    hole = lab[sl] == i + 1
    if hole.sum() > 160:
        continue
    ring = ndimage.binary_dilation(hole, iterations=2) & ~hole
    c = rgb[sl][ring & (a[sl] > 200)]
    if len(c) < 0.85 * ring.sum():
        continue
    m = np.median(c, axis=0)
    if m[1] < 140 or m[0] > m[1] - 30:            # not a teal cap
        continue
    grown = ndimage.binary_dilation(hole, iterations=1)
    im[sl][grown] = [*np.clip(m * 1.1, 0, 255).astype(np.uint8), 255]
    filled += 1

# 2) the paper that stayed
rgb = im[..., :3].astype(np.int32)
pale = low & (im[..., 3] > 0) & (rgb.min(axis=2) > 175) & (rgb.max(axis=2) - rgb.min(axis=2) < 95)
lab, n = ndimage.label(pale)
big = np.isin(lab, 1 + np.nonzero(ndimage.sum(pale, lab, range(1, n + 1)) >= 6)[0])
soft = (rgb[..., 0] > 92) & (rgb.min(axis=2) > 130) & low          # grey-mint rest of the paper (stems are darker in red)
caps = ndimage.binary_opening((im[..., 3] > 200) & (rgb[..., 0] < 215), structure=np.ones((9, 9)))  # wide bodies stay
fringe = ndimage.binary_dilation(big, iterations=5, mask=soft | big) & ~caps
im[..., 3] = np.where(big | fringe, 0, im[..., 3])
# 3) narrow near-white slivers that touch a see-through place (highlights inside a cap do not)
pale2 = low & (im[..., 3] > 0) & (rgb[..., 0] > 140) & (rgb[..., 1] > 225) & (rgb[..., 2] > 225)
lab, n = ndimage.label(pale2)
near = ndimage.binary_dilation(big | fringe, iterations=1)       # only beside what was paper
for i, sl in enumerate(ndimage.find_objects(lab)):
    part = lab[sl] == i + 1
    if part.sum() < 500 and (part & near[sl]).any():
        im[..., 3][sl][part] = 0
Image.fromarray(im, "RGBA").save(P)
print("spots filled %d, paper cleared %d px" % (filled, int((big | fringe).sum())))
