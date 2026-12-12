#!/usr/bin/env python3
"""TASK_40 / Q99 / Q100: cuts the underwater and key-2 art that arrived on Dec 12.
  parts/octopus_v5.png (magenta)              -> art/octo/*.png  (mantle, face, arms, eyes, beak x3, mist rings x3, ink clouds)
  items/underwater_items_v5.png (white)       -> art/l1/uw/*.png (shell x3, pearl, key, key icon, two-key lock plate, blade, blade icon)
  backgrounds/underwater_lair_v5.png (white)  -> art/l1/uw/*.png (cave arch, key niche, weeds, corals, stepping stones, air arch, ruin, sand)
                                                 the pink light-ray piece is NOT used (Q99): the rays are rebuilt gold / teal in code
  backgrounds/canopy_branch_v5.png (white)    -> art/l1/uw/canopy_branch.png
  backgrounds/key2_*_v5.png                   -> art/l1/k2/<name>_{far,mid,fg}.png (depth layers by hand-drawn soft masks)
  characters/grandfather_young_mouths_v8.png  -> art/rig3/grandfather/mouth_*.png (9 mouths, sized and coloured like the head; Q97d)
  ui_v4/loading_bg_v5.png                     -> art/ui/v4/loading_bg_v5.png
  fx/hammer_hit_v5.png (white)                -> art/fx/hammer_*.png (3 sparks, dot ring, 6 streaks) (colour to alpha; drawn additive)
  python tools/cut_v5_underwater.py"""
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as ndi
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from key_white import key_white, soft_white
from build_ui_v4 import key_magenta

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
IN = os.path.join(ROOT, "..", "art_in", "ch01")


def save(arr, rel):
    out = os.path.join(ROOT, "art", rel + ".png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    Image.fromarray(arr).save(out)
    print(rel, arr.shape[1], "x", arr.shape[0])


def blobs(rgba, grow=8, min_px=900, band=None):
    """connected pieces (pixels within `grow` px join), sorted by row band then x"""
    solid = rgba[..., 3] > 30
    lab, n = ndi.label(ndi.binary_dilation(solid, iterations=grow))
    out = []
    for i, sl in enumerate(ndi.find_objects(lab)):
        if sl is None:
            continue
        m = (lab[sl] == i + 1) & solid[sl]
        if m.sum() < min_px:
            continue
        cy = (sl[0].start + sl[0].stop) / 2
        row = int(cy // band) if band else 0
        out.append((row, sl[1].start, i + 1, sl))
    out.sort(key=lambda b: (b[0], b[1]))
    return lab, out


def piece(rgba, lab, idx, sl, pad=4):
    m = ndi.binary_dilation(lab == idx, iterations=2)
    p = rgba.copy()
    p[..., 3] = np.where(m, p[..., 3], 0)
    y0 = max(sl[0].start - pad, 0)
    x0 = max(sl[1].start - pad, 0)
    sub = p[y0:sl[0].stop + pad, x0:sl[1].stop + pad]
    ys, xs = np.where(sub[..., 3] > 8)
    return sub[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def cut_named(rgba, names, grow, band, min_px=900):
    lab, bl = blobs(rgba, grow=grow, band=band, min_px=min_px)
    print(len(bl), "pieces for", len(names), "names")
    assert len(bl) == len(names), [(b[0], b[1], b[3][0].start, b[3][0].stop) for b in bl]
    res = {}
    for (row, x, idx, sl), name in zip(bl, names):
        if name:
            res[name] = piece(rgba, lab, idx, sl)
    return res


# ---------------------------------------------------------------- octopus
octo = key_magenta(os.path.join(IN, "parts", "octopus_v5.png"))
names = ["mantle", "face", "arm_long", "arm_curl", "arm_grab", "arm_straight",
         "arm_tip_0", "arm_tip_1", "arm_tip_2", "arm_tip_3", "eye_open", "eye_wide", "eye_half", "eye_lid", "eye_closed", "eye_angry",
         "beak_closed", "beak_half", "beak_open", "ring_0", "ring_1", "ring_2", "ink_big", "ink_small"]
for k, v in cut_named(octo, names, grow=5, band=310).items():
    save(v, "octo/" + k)

def unwhite(p):
    """pale grey-white flecks left between weed blades (closed but tiny): colour to alpha, so no white shows on dark water (rule 18)"""
    a = p.astype(float)
    mn = a[..., :3].min(axis=2)
    sat = a[..., :3].max(axis=2) - mn
    pale = (mn > 200) & (sat < 40)
    al = np.where(pale, np.clip((255.0 - mn) / 55.0, 0.0, 1.0), 1.0)
    al = ndi.gaussian_filter(al, 0.7)
    aa = np.maximum(al, 1e-3)[..., None]
    col = np.where(pale[..., None], np.clip((a[..., :3] - 255.0 * (1.0 - aa)) / aa, 0, 255), a[..., :3])
    return np.dstack([col, a[..., 3] * al]).astype(np.uint8)


# ---------------------------------------------------------------- items (white)
# two passes: the shells and plates lose every closed white hole >= 120 px (white flecks in the grass at their foot);
# the pearl, the glowing shell, the key and the blade keep their designed glints (only the white joined to the sheet's border goes; Q99)
names = ["shell_closed", "shell_pearl", "shell_open", "pearl", "key", "key_icon", "lock_closed", "lock_lit", "blade", "blade_icon"]
GLINT = {"shell_pearl", "pearl", "key", "key_icon", "blade", "blade_icon"}
for hole in (120, 10 ** 8):
    items = key_white(os.path.join(IN, "items", "underwater_items_v5.png"), hole=hole, thr=232)
    for k, v in cut_named(items, names, grow=10, band=300).items():
        if (k in GLINT) == (hole > 400):
            save(v if k in GLINT else unwhite(v), "l1/uw/" + k)

# ---------------------------------------------------------------- lair (white)
lair = key_white(os.path.join(IN, "backgrounds", "underwater_lair_v5.png"), hole=40, thr=226)   # white gaps between blades of weed: holes of >= 40 px
solid_l = lair[..., 3] > 30
lab, nl = ndi.label(ndi.binary_dilation(solid_l, iterations=2))
cents = ndi.center_of_mass(solid_l, lab, index=np.arange(1, nl + 1))
cnt = ndi.sum(solid_l, lab, index=np.arange(1, nl + 1))


def pick(x0, y0, x1, y1):
    """every piece whose centre of mass lies in the box (the box holds one drawn object and its loose bits)"""
    keep = [i + 1 for i, (cy, cx) in enumerate(cents) if x0 <= cx <= x1 and y0 <= cy <= y1 and cnt[i] > 20]
    assert keep, (x0, y0, x1, y1)
    m = ndi.binary_dilation(np.isin(lab, keep), iterations=1)
    p = lair.copy()
    p[..., 3] = np.where(m, p[..., 3], 0)
    ys, xs = np.where(p[..., 3] > 8)
    return unwhite(p[ys.min():ys.max() + 1, xs.min():xs.max() + 1])


S = 1264 / 1100.0
LAIR = {"cave": (20, 20, 720, 350), "niche": (760, 30, 1090, 360), "weed_a": (20, 330, 200, 600), "weed_b": (205, 380, 370, 600),
        "weed_c": (375, 420, 530, 600), "coral_red": (545, 360, 790, 550), "coral_blue": (820, 370, 1060, 550),
        "step_0": (10, 620, 195, 710), "step_1": (190, 660, 330, 730), "step_2": (335, 685, 445, 745), "step_3": (460, 705, 550, 760),
        "air_arch": (600, 550, 1060, 770), "ruin": (20, 740, 520, 1000), "sand": (20, 1000, 1080, 1090)}
for k, (x0, y0, x1, y1) in LAIR.items():
    save(pick(x0 * S, y0 * S, x1 * S, y1 * S), "l1/uw/" + k)

# ---------------------------------------------------------------- canopy branch (white)
br = key_white(os.path.join(IN, "backgrounds", "canopy_branch_v5.png"), hole=400, thr=236)
ys, xs = np.where(br[..., 3] > 8)
save(br[ys.min():ys.max() + 1, xs.min():xs.max() + 1], "l1/uw/canopy_branch")

# ---------------------------------------------------------------- key-2 spaces: three depth layers each
# The pictures are full-screen paintings. Far = the whole picture (the sky / the deep tunnel / the falling water);
# mid and fg = soft-masked copies of the near frame (polygons in picture px, feathered 28 px) that scroll faster.
K2 = {
    "key2_canopy": {
        "fg": [[(0, 0), (260, 0), (210, 160), (120, 330), (140, 560), (90, 944), (0, 944)],          # left trunk and leaves
               [(1460, 0), (1680, 0), (1680, 944), (1520, 944), (1560, 700), (1500, 420), (1600, 160)],  # right trunk
               [(0, 820), (1680, 820), (1680, 944), (0, 944)]],                                       # the leaves along the bottom
        "mid": [[(0, 640), (1680, 640), (1680, 860), (0, 860)],                                       # the long walking branch
                [(0, 120), (900, 160), (900, 420), (0, 420)], [(980, 100), (1680, 140), (1680, 520), (980, 520)]],  # upper branches and lanterns
    },
    "key2_hollowlog": {
        "fg": [[(0, 0), (340, 0), (260, 300), (200, 640), (260, 944), (0, 944)],
               [(0, 760), (1680, 760), (1680, 944), (0, 944)],
               [(1500, 0), (1680, 0), (1680, 944), (1560, 944), (1600, 500)]],
        "mid": [[(0, 0), (1680, 0), (1680, 330), (1200, 380), (600, 400), (0, 420)],                 # the arched inside wall with the bell mushrooms
                [(0, 520), (1680, 560), (1680, 780), (0, 780)]],                                      # the dirt floor
    },
    "key2_waterfall": {
        "fg": [[(0, 0), (300, 0), (160, 360), (120, 760), (260, 944), (0, 944)],
               [(1380, 0), (1680, 0), (1680, 944), (1420, 944), (1500, 560)],
               [(0, 820), (1680, 820), (1680, 944), (0, 944)]],
        "mid": [[(0, 600), (1680, 600), (1680, 860), (0, 860)],                                       # the wet stone ledge
                [(60, 300), (560, 300), (560, 720), (60, 720)], [(940, 260), (1500, 260), (1500, 720), (940, 720)]],  # floating ledges, door
    },
}
for name, layers in K2.items():
    im = Image.open(os.path.join(IN, "backgrounds", name + "_v5.png")).convert("RGB")
    arr = np.array(im)
    far = os.path.join(ROOT, "art", "l1", "k2", "%s_far.jpg" % name)      # (the far layer is opaque: a jpg keeps the repository small)
    os.makedirs(os.path.dirname(far), exist_ok=True)
    im.save(far, quality=90)
    if os.path.exists(far[:-4] + ".png"):
        os.remove(far[:-4] + ".png")
    for lay, polys in layers.items():
        mk = Image.new("L", im.size, 0)
        d = ImageDraw.Draw(mk)
        for poly in polys:
            d.polygon(poly, fill=255)
        mk = mk.filter(ImageFilter.GaussianBlur(28))
        al = np.array(mk)
        save(np.dstack([np.where(al[..., None] > 1, arr, 0), al]).astype(np.uint8), "l1/k2/%s_%s" % (name, lay))   # (clear = black: small files)

# ---------------------------------------------------------------- grandfather mouths v8 (Q97d)
mo = key_magenta(os.path.join(IN, "characters", "grandfather_young_mouths_v8.png"))
names = ["calm", "smile", "talk", "open", "shout", "oh", "grit", "puff", "reed"]
cut = cut_named(mo, names, grow=6, band=310)
# the patch has twice the head's pixel density; "calm" (lips + chin) must span from under the nose (head y 168) to the chin (y ~216):
# 100 patch px high. Every variant is placed by its top-right corner (the root of the upper lip) at head px (191, 168).
ref = cut["calm"]
k = 100.0 / ref.shape[0]
import json
RIG = os.path.join(ROOT, "data", "rig_grandfather.json")
rig = json.load(open(RIG, encoding="utf-8"))
mp = rig["parts"]["mouth"]
AT = mp["at"]
head = np.array(Image.open(os.path.join(ROOT, "art", "rig3", "grandfather", "head.png")).convert("RGBA")).astype(float)
for n, a in cut.items():
    im = Image.fromarray(a)
    w, h = max(1, int(a.shape[1] * k)), max(1, int(a.shape[0] * k))
    im = im.resize((w, h), Image.LANCZOS)
    b = np.array(im).astype(float)
    # place first (by the alpha), then match the colour of the head picture right under the patch's rim (rule 25):
    # the difference along the rim is spread over the patch (full at the rim, half in the middle so the lips keep their colour)
    solid = b[..., 3] > 128
    top = int(np.where(solid.any(axis=1))[0].min())
    right = int(max(np.where(solid[y])[0].max() for y in range(top, top + 4)))
    if n == "reed":                       # the reed pokes out past the lips: use the lips, not the reed tip
        right = int(np.where(solid[top + 2])[0].max())
    piv = [right - 2 * (191 - AT[0]), top - 2 * (168 - AT[1])]
    tlx, tly = AT[0] - piv[0] * 0.5, AT[1] - piv[1] * 0.5
    yy, xx = np.mgrid[0:b.shape[0], 0:b.shape[1]]
    hx = np.clip((tlx + xx * 0.5).astype(int), 0, head.shape[1] - 1)
    hy = np.clip((tly + yy * 0.5).astype(int), 0, head.shape[0] - 1)
    under = head[hy, hx]
    hs = (under[..., 3] > 250) & (under[..., 0] > under[..., 2] + 30)
    rim = solid & ~ndi.binary_erosion(solid, iterations=10) & hs
    if rim.sum() > 20:
        dif = np.zeros(b.shape[:2] + (3,))
        wsum = np.zeros(b.shape[:2])
        dif[rim] = under[rim][:, :3] - b[rim][:, :3]
        wsum[rim] = 1.0
        sm = np.dstack([ndi.gaussian_filter(dif[..., i], 9) for i in range(3)]) / np.maximum(ndi.gaussian_filter(wsum, 9), 1e-3)[..., None]
        glob = np.median(dif[rim], axis=0)
        far = ndi.gaussian_filter(wsum, 9) < 0.02
        sm[far] = glob
        dist = ndi.distance_transform_edt(solid)
        wgt = np.clip(1.0 - dist / 40.0, 0.5, 1.0)[..., None]
        b[..., :3] = np.clip(b[..., :3] + sm * wgt, 0, 255)
    # a soft 2 px alpha edge so the patch melts into the face (rule 25)
    al = b[..., 3] / 255.0
    al = ndi.gaussian_filter(ndi.binary_erosion(al > 0.5, iterations=1).astype(float), 1.0) * al
    b[..., 3] = al * 255.0
    save(b.astype(np.uint8), "rig3/grandfather/mouth_%s" % n)
    mp["variants"][n] = {"file": "res://art/rig3/grandfather/mouth_%s.png" % n, "pivot": piv}
json.dump(rig, open(RIG, "w", encoding="utf-8"), ensure_ascii=False, indent=1)

# ---------------------------------------------------------------- loading background (Q100)
lb = Image.open(os.path.join(IN, "ui_v4", "loading_bg_v5.png")).convert("RGB")
save(np.array(lb), "ui/v4/loading_bg_v5")

# ---------------------------------------------------------------- hammer hit (white ground: colour to alpha, additive)
hh = soft_white(os.path.join(IN, "fx", "hammer_hit_v5.png"), gain=3.0, floor=0.03)
lab, bl = blobs(hh, grow=26, band=420, min_px=150)
names = ["hammer_spark_s", "hammer_spark_m", "hammer_spark_l", "hammer_ring"] + ["hammer_streak_%d" % i for i in range(6)]
print(len(bl), "hammer pieces")
assert len(bl) == 10, [(b[0], b[1]) for b in bl]
for (row, x, idx, sl), n in zip(bl, names):
    save(piece(hh, lab, idx, sl, pad=6), "fx/" + n)
