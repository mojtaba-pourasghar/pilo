#!/usr/bin/env python3
"""TASK_11: the young grandfather's SIDE-VIEW rig (facing right) from the four v6 profile sheets
(art_proc/ch01/characters/grandfather_side_{body,headfull,hands,cape}_v6.png). Replaces the single-figure cut of TASK_10.
  body     vest+shirt (torso, the painted near sleeve replaced by vest cloth), belt+hips, near arm (rolled sleeve + arm), far arm,
           forearms (cut at the wrist: the glove with its cuff and watch comes from the hands sheet), thighs, shins, boots
  head     ONE rigid picture with hair, headband and goggles (profile / 3/4 for the turn / up / down / goggles over the eyes);
           the baked ponytail is erased and replaced by the separate ponytail piece (it swings); 4 strands peek out behind
  hands    10 gloved hands with watch: relaxed, loose fist, tight fist, point, palm, hammer, vine, spread, ledge, brass tool
  cape     hood+collar (pinned at the neck) and the cape in 7 drape/wind pictures (hang .. strongly blown)
    python3 game_v4/tools/build_rig_grandfather.py
Units: rig units like Arsam's (~811 tall at BODY_SCALE 0.2); all pieces scaled by K so the figure has Arsam's size."""
import json, os, sys
import numpy as np, cv2
from PIL import Image
from scipy import ndimage as ndi
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import build_rig as B  # noqa: E402
BODY, HEAD, HANDS, CAPE = ["characters/grandfather_side_%s_v6" % n for n in ("body", "headfull", "hands", "cape")]
FAR = [0.62, 0.58, 0.55, 1.0]
K = 0.565                                  # body pieces -> rig units
HS = 0.41                                 # head picture scale
HDS = 0.41                                # hand picture scale
CS = 0.80                                 # cape scale


def P(sheet, idx, dil=4):
    return Image.open(os.path.join(B.pieces(sheet, dil, 300), "%02d.png" % idx)).convert("RGBA")


def edge(im, erode=3, feather=1.6):
    """Skin / cloth pieces have a cream fringe from the white-background removal: erode 2-4 px and feather."""
    a = np.asarray(im).copy()
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    outside = a[..., 3] < 30
    near = cv2.dilate(outside.astype(np.uint8), np.ones((17, 17), np.uint8)) > 0     # only a rim: cream cloth inside stays
    fr = (r > 242) & (g > 236) & (b > 222) & near
    a[..., 3] = np.where(fr, 0, a[..., 3])
    al = (a[..., 3] > 90).astype(np.uint8) * 255
    al = cv2.erode(al, np.ones((erode * 2 + 1, erode * 2 + 1), np.uint8))
    al = cv2.GaussianBlur(al, (0, 0), feather).astype(float)
    a[..., 3] = np.minimum(a[..., 3], np.clip((al - 30) * 1.25, 0, 255)).astype(np.uint8)
    return Image.fromarray(a)


def hair_edge(im):
    """Hair rim: drop the white flecks (only within a few px of the outside) and soften."""
    a = np.asarray(im).copy()
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    outside = a[..., 3] < 30
    near = cv2.dilate(outside.astype(np.uint8), np.ones((25, 25), np.uint8)) > 0
    white = ((r > 165) & (g > 150) & (b > 135) & (r - b < 60)) | ((r > 215) & (g > 205) & (b > 185))
    a[..., 3] = np.where(white & near, 0, a[..., 3])
    al = cv2.erode(a[..., 3], np.ones((3, 3), np.uint8))
    a[..., 3] = cv2.GaussianBlur(al, (0, 0), 0.8)
    return Image.fromarray(a)


def torso_fix(im):
    """The vest picture has the near sleeve painted on it: cover it with vest cloth copied from the vest and cut the
    outline back to the vest's own back line, so the separate arm turns without a ghost sleeve."""
    a = np.asarray(im).copy()
    H, W = a.shape[:2]
    src = a.copy()
    m = np.zeros((H, W), np.uint8)
    cv2.fillPoly(m, [np.array([(66, 62), (118, 66), (138, 130), (140, 262), (62, 272), (52, 200), (50, 110)], np.int32)], 255)
    blue = np.asarray(Image.fromarray(src).crop((150, 150, 210, 260)))[..., :3]
    ys, xs = np.where(m > 0)
    for y, x in zip(ys, xs):
        a[y, x, :3] = blue[(y - 150) % blue.shape[0], (x * 3 // 2) % blue.shape[1]]
        a[y, x, 3] = 255
    # anything of the sleeve left outside the back line goes
    cream = (src[..., 0] > 205) & (src[..., 1] > 180) & (src[..., 2] > 130) & (src[..., 2] < 215)
    cream[:60] = False
    a[..., 3] = np.where(cream & (m == 0) & (np.arange(W)[None, :] < 150), 0, a[..., 3])
    soft = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 3)[..., None] / 255.0
    a[..., :3] = (src[..., :3] * (1 - soft) + a[..., :3] * soft).astype(np.uint8)
    return edge(Image.fromarray(a), 2, 1.2)


def forearm_cut(im):
    """The bare forearm stops under the cuff of the glove picture: keep its top 55 %, fade the cut."""
    a = np.asarray(edge(im, 2, 1.4)).copy()
    h = a.shape[0]
    cut = int(h * 0.56)
    a = a[:cut + 14].copy()
    for k in range(14):
        a[cut + k, :, 3] = (a[cut + k, :, 3] * (1 - k / 14.0)).astype(np.uint8)
    return Image.fromarray(a)


def cuff_pivot(im):
    """Where the hand picture turns: the wrist of the cuff (its left, cream part)."""
    a = np.asarray(im).astype(int)
    cream = (a[..., 0] > 215) & (a[..., 1] > 200) & (a[..., 2] > 150) & (a[..., 3] > 150)
    cream[:, 130:] = False
    ys, xs = np.where(cream)
    if len(xs) < 20:
        return (40, im.height // 2)
    return (int(xs.mean() * 0.45), int(ys.mean()))


# ---- head pictures: profile 0, 3/4 1, up 2, down 3, goggles over the eyes 4. The baked ponytail is erased; its tie ring
# stays on the head. tie = where the ponytail's band sits on the picture.
TIE = {0: (76, 240), 1: (76, 238), 2: (72, 293), 3: (86, 182), 4: (82, 226)}


def head_pic(idx, erase_pony=True):
    def fn():
        im = hair_edge(P(HEAD, idx))
        a = np.asarray(im).copy()
        if erase_pony and idx != 1:
            tx, ty = TIE[idx]
            m = np.zeros(a.shape[:2], np.uint8)
            cv2.fillPoly(m, [np.array([(0, ty - 22), (tx - 6, ty - 22), (tx - 6, ty + 150), (0, ty + 150)], np.int32)], 255)
            a[..., 3] = np.where(m > 0, 0, a[..., 3])
        return Image.fromarray(a)
    return fn


def neck_pivot(idx):
    im = head_pic(idx)()
    a = np.asarray(im)[..., 3] > 100
    ys = np.where(a.any(1))[0]
    y1 = int(ys.max())
    xs = np.where(a[y1 - 12])[0]
    return (int((xs.min() + xs.max()) / 2), y1 - 14)


def ponytail(im):
    return hair_edge(im)


def strand(im):
    return hair_edge(im)


HAND_NAMES = ["relaxed", "fist", "fist_tight", "point", "palm", "hammer", "vine", "spread", "ledge", "tool"]


def hand_variants(parent, at, z, tint=None):
    v = {}
    for i, n in enumerate(HAND_NAMES):
        im = edge(P(HANDS, i), 2, 1.2)
        v[n] = ((lambda im=im: im), 0, None, cuff_pivot(im))
    return {"variants": v, "parent": parent, "at": at, "z": z, "rest": 1.5708, "tint": tint}


def largest_piece(im):
    """keep only the biggest connected piece (the crops carry slivers of the neighbouring capes)"""
    from scipy import ndimage
    a = np.array(im.convert('RGBA'))
    lab, n = ndimage.label(a[:, :, 3] > 20, structure=np.ones((3, 3)))
    if n > 1:
        sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
        keep = 1 + int(np.argmax(sizes))
        a[lab != keep, 3] = 0
    return Image.fromarray(a)


ANKLE_Y = 200                              # the boot hangs from here (its pivot) on the shin picture
def shin_cut(im):
    """The trouser leg ends 30 px below the ankle joint, inside the boot mouth (the boot is drawn over it): nothing of
    the trouser leg can show outside the boot whatever the boot's angle."""
    im = edge(im, 2, 1.2)
    a = np.array(im); a[ANKLE_Y + 30:, :, 3] = 0
    return Image.fromarray(a)


def cape_pic(src):
    kind, idx, crop = src
    def fn():
        im = P(CAPE, idx, 1)
        if crop:
            im = im.crop(crop)
        # the cape pictures are drawn streaming to the right: for a figure facing right the cape trails LEFT: mirror
        im = largest_piece(im)
        if idx == 1:   # the stiff collar flap that sticks out backwards at the top of the hanging cape
            a = np.array(im); a[:150, :88, 3] = 0; im = Image.fromarray(a); im = largest_piece(im)
        im = edge(im, 4 if idx == 4 else 2, 2.5 if idx == 4 else 1.2)
        return im.transpose(Image.FLIP_LEFT_RIGHT)
    return fn


CAPES = {"hang": ("c", 2, None), "c2": ("c", 3, None), "c3": ("c", 4, None),
         "wind1": ("c", 5, None), "wind2": ("c", 6, None), "wind3": ("c", 7, None)}

EYE_POLY = np.array([(302, 193), (308, 185), (316, 179), (326, 175), (335, 172), (341, 171), (339, 178), (335, 192), (332, 203), (324, 203), (313, 200), (305, 197)], np.int32)
EYE_PATCH = (294, 166, 350, 208)           # the rectangle the lid pictures cover (calm head picture px)


def eye_patch(kind):
    """Eyelids made from the head's own skin (TASK_12-4): the painted eye is inpainted away with the skin around it
    (soft edge), then a lash line is drawn: closed, or half (only the upper half of the eye is covered)."""
    def fn():
        a = np.array(head_pic(0)())
        hole = np.zeros(a.shape[:2], np.uint8)
        cv2.fillPoly(hole, [EYE_POLY], 255)
        if kind == "half":
            hole[190:, :] = 0
        hole = cv2.dilate(hole, np.ones((3, 3), np.uint8))
        rgb3 = np.ascontiguousarray(a[..., :3])
        inp = cv2.GaussianBlur(cv2.inpaint(rgb3, hole, 6, cv2.INPAINT_TELEA), (0, 0), 1.0)
        rgb = np.where((hole > 0)[..., None], inp, rgb3)
        al = np.clip(cv2.GaussianBlur(hole.astype(np.float32), (0, 0), 1.6) * 1.5 / 255.0, 0, 1)
        img = np.ascontiguousarray(np.dstack([rgb, (al * 255).astype(np.uint8)]))
        col = (46, 28, 20, 255)
        if kind == "closed":
            cv2.polylines(img, [np.array([(304, 193), (312, 198), (322, 200), (332, 199)], np.int32).reshape(-1, 1, 2)], False, col, 2, cv2.LINE_AA)
            cv2.polylines(img, [np.array([(332, 199), (337, 197), (341, 194)], np.int32).reshape(-1, 1, 2)], False, col, 1, cv2.LINE_AA)
        else:
            cv2.polylines(img, [np.array([(304, 191), (314, 191), (326, 188), (337, 184), (342, 180)], np.int32).reshape(-1, 1, 2)], False, col, 2, cv2.LINE_AA)
        x0, y0, x1, y1 = EYE_PATCH
        return Image.fromarray(img[y0:y1, x0:x1])
    return fn


def blank_eye():
    return Image.new("RGBA", (4, 4), (0, 0, 0, 0))


NECK = {i: neck_pivot(i) for i in range(5)}
GROUND_AT = (0, -560)
SPEC = {
    "sheet_dil": 4, "sheet_min": 300,
    "post": {"torso": torso_fix, "hips": lambda im: edge(im, 2, 1.2), "arm_n": lambda im: edge(im, 2, 1.2), "arm_f": lambda im: edge(im, 2, 1.2),
             "forearm_n": forearm_cut, "forearm_f": forearm_cut, "thigh_n": lambda im: edge(im, 2, 1.2), "thigh_f": lambda im: edge(im, 2, 1.2),
             "shin_n": shin_cut, "shin_f": shin_cut, "boot_n": lambda im: edge(im, 2, 1.2),
             "boot_f": lambda im: edge(im, 2, 1.2), "pony": ponytail, "strand_1": strand, "strand_2": strand, "strand_3": strand, "strand_4": strand},
    "tints": {"arm_f": FAR, "forearm_f": FAR, "thigh_f": FAR, "shin_f": FAR, "boot_f": FAR},
    "scales": {"hips": K, "torso": K, "arm_n": K, "arm_f": K, "forearm_n": K, "forearm_f": K, "thigh_n": K, "thigh_f": K, "shin_n": K, "shin_f": K,
               "boot_n": K, "boot_f": K, "head": HS, "hand_n": HDS, "hand_f": HDS, "pony": HS * 0.95, "strand_1": HS * 0.8, "strand_2": HS * 0.8,
               "strand_3": HS * 0.8, "strand_4": HS * 0.8, "hood": CS, "cape": CS, "eye": HS},
    "parts": {
        # root: the hips (belt, pouch); the far leg behind, the near leg in front
        "hips": (BODY, 2, None, (100, 40), None, GROUND_AT, 20, 0.0),
        "thigh_f": (BODY, 9, None, (92, 48), "hips", (92, 168), 3, 0.0),
        "shin_f": (BODY, 10, None, (66, 36), "thigh_f", (86, 300), 4, 0.0),
        "boot_f": (BODY, 12, None, (64, 38), "shin_f", (62, ANKLE_Y), 5, 0.0),
        "thigh_n": (BODY, 7, None, (92, 48), "hips", (108, 168), 11, 0.0),
        "shin_n": (BODY, 8, None, (72, 36), "thigh_n", (94, 300), 12, 0.0),
        "boot_n": (BODY, 11, None, (64, 36), "shin_n", (62, ANKLE_Y), 14, 0.0),
        "torso": (BODY, 1, None, (118, 336), "hips", (100, 62), 30, 0.0),
        # arms: upper arm (sleeve), forearm cut at the wrist, the glove from the hands sheet
        "arm_f": (BODY, 5, None, (60, 34), "torso", (112, 100), 8, 0.0),
        "forearm_f": (BODY, 6, None, (54, 18), "arm_f", (82, 298), 7, 0.0),
        "arm_n": (BODY, 3, None, (76, 36), "torso", (80, 100), 50, 0.0),
        "forearm_n": (BODY, 6, None, (54, 18), "arm_n", (108, 298), 49, 0.0),
        # the head: rigid picture; the ponytail and the strands are the only hair that moves
        "pony": (HEAD, 9, None, (130, 22), "head", TIE[0], 41, 0.0),
        "strand_1": (HEAD, 5, None, (33, 6), "head", (96, 120), 39, 0.0),
        "strand_2": (HEAD, 6, None, (29, 6), "head", (86, 150), 39, 0.0),
        "strand_3": (HEAD, 7, None, (30, 6), "head", (112, 90), 39, 0.0),
        "strand_4": (HEAD, 8, None, (23, 6), "head", (100, 190), 39, 0.0),
        # the cape, pinned at the neck: the hood+collar behind the head, the cape behind the body
        "hood": (CAPE, 0, None, (170, 100), "torso", (92, 40), 3, 0.0),
    },
    "variants": {},
}
_base_post = dict(SPEC["post"])
def _rounded(name, cx, cy, rx, ry, keep):
    f0 = _base_post.get(name, lambda im: im)
    SPEC["post"][name] = lambda im: B.round_end(f0(im), cx, cy, rx, ry, keep)
for _s, _x in (("n", 95), ("f", 86.5)):
    _rounded("thigh_" + _s, _x, 300, 42, 5, "below")
for _s, _x in (("n", 72), ("f", 67)):
    _rounded("shin_" + _s, _x, 36, 61, 61, "above")
_rounded("arm_n", 108, 298, 24, 5, "below")
_rounded("arm_f", 82, 298, 26, 5, "below")
for _s in ("n", "f"):
    _rounded("forearm_" + _s, 55, 18, 25, 25, "above")
SPEC["variants"]["head"] = {"variants": {n: (head_pic(i), 0, None, NECK[i]) for n, i in (("calm", 0), ("tq", 1), ("up", 2), ("down", 3), ("gog", 4))},
                            "parent": "torso", "at": (112, 24), "z": 40}
SPEC["variants"]["eye"] = {"variants": {"open": (blank_eye, 0, None, (2, 2)), "half": (eye_patch("half"), 0, None, "center"), "closed": (eye_patch("closed"), 0, None, "center")},
                          "parent": "head", "at": ((EYE_PATCH[0] + EYE_PATCH[2]) // 2, (EYE_PATCH[1] + EYE_PATCH[3]) // 2), "z": 44}
SPEC["variants"]["cape"] = {"variants": {n: (cape_pic(s), 0, None, (cape_pic(s)().width - 34, 24)) for n, s in CAPES.items()}, "parent": "torso", "at": (96, 56), "z": 2}
SPEC["variants"]["hand_n"] = hand_variants("forearm_n", (54, 176), 53)
SPEC["variants"]["hand_f"] = hand_variants("forearm_f", (54, 176), 9, FAR)
for k, v in SPEC["variants"].items():
    SPEC["parts"][k] = v

if __name__ == "__main__":
    # the old single-figure cut's pictures are replaced
    out = os.path.join(HERE, "..", "art", "rig", "grandfather")
    for f in os.listdir(out):
        os.remove(os.path.join(out, f))
    B.build("grandfather", SPEC)
    # where the ponytail and strands sit for each head picture, relative to the profile head (the rig moves them with the variant)
    names = ["calm", "tq", "up", "down", "gog"]
    off = {n: {"x": (TIE[i][0] - TIE[0][0]) - (NECK[i][0] - NECK[0][0]), "y": (TIE[i][1] - TIE[0][1]) - (NECK[i][1] - NECK[0][1])} for i, n in enumerate(names)}
    json.dump(off, open(os.path.join(HERE, "..", "data", "rig_grandfather_head_offsets.json"), "w"))
