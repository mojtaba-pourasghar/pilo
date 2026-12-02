#!/usr/bin/env python3
"""TASK_03: Arsam's SIDE-VIEW rig manifest (facing right). Body from the v6 sheets (arsam_side_{legs,torso,scarf}_v6:
no wooden balls, knees, big boots, neck piece, long scarf, three-piece glide wing); head, face and hands from the
v5 sheets (arsam_side_{head,hands}_v5); bag and hourglass from arsam_side_body_v5.

    python3 game_v4/tools/build_rig_arsam.py

Each part may carry a `scale`
(the four sheets were painted at different sizes: head and hands are scaled down to the body's proportions;
the scale applies to the picture only, `at` coordinates stay in the parent's own pixels). Face parts, brows
and hands have VARIANTS (swappable pictures) chosen by the animation. Far-side limbs are tinted."""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_rig as B  # noqa: E402

BODY = "characters/arsam_side_body_v5"
HEAD = "characters/arsam_side_head_v5"
HANDS = "characters/arsam_side_hands_v5"
SCARF = "characters/arsam_side_scarf_v5"
FAR = [0.78, 0.74, 0.72, 1.0]
H = lambda sheet, idx, pivot="cuff", crop=None: (sheet, idx, crop, pivot)

def yellow_only(im):
    """The scarf knot picture carries a piece of neck: keep only the yellow wool."""
    import numpy as np
    a = np.asarray(im).copy()
    r_, g_, b_ = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    a[..., 3] = np.where((b_ < 110) & (g_ > 120), a[..., 3], 0)
    return Image.fromarray(a)


def hair_clean(im):
    """Hair pieces: drop skin-coloured pixels (ear, neck) and the white highlights the white-background removal left."""
    import numpy as np
    a = np.asarray(im).copy()
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    skin = (r > 175) & (g > 110) & (r - g < 120) & (b > 60) & (r - b > 40)
    white = (r > 215) & (g > 215) & (b > 200)
    a[..., 3] = np.where(skin | white, 0, a[..., 3])
    return Image.fromarray(a)


def face_piece_at(at):
    """Eyes and mouths are skin patches with a hard cut edge: drop the white outline, match the patch's skin to the
    head's skin under it, then erode and feather the edge so it melts into the head."""
    def fn(im):
        import numpy as np, cv2
        a = np.asarray(im).copy().astype(float)
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        a[..., 3] = np.where((r > 225) & (g > 215) & (b > 200), 0, a[..., 3])
        head = np.asarray(Image.open(os.path.join(B.pieces(HEAD, 4, 500), "00.png")).convert("RGBA")).astype(float)
        hh, hw = a.shape[:2]
        x0, y0 = at[0] - hw // 2, at[1] - hh // 2
        under = head[max(y0, 0):y0 + hh, max(x0, 0):x0 + hw]
        def skin(px):
            m = (px[..., 3] > 200) & (px[..., 0] > 150) & (px[..., 0] - px[..., 2] > 40) & (px[..., 1] > 90)
            return px[m][:, :3].mean(axis=0) if m.sum() > 50 else None
        s_patch, s_head = skin(a), skin(under)
        if s_patch is not None and s_head is not None:
            a[..., :3] = np.clip(a[..., :3] * (s_head / s_patch), 0, 255)
        al = (a[..., 3] > 40).astype(np.uint8) * 255
        al = cv2.erode(al, np.ones((9, 9), np.uint8))
        al = cv2.GaussianBlur(al, (0, 0), 6).astype(float)
        a[..., 3] = np.minimum(a[..., 3], al)
        return Image.fromarray(a.astype(np.uint8))
    return fn


def cut_peg(x0):
    return lambda im: im.crop((x0, 0, im.width, im.height))


from PIL import Image  # noqa: E402

def erase_back_sleeve(im):
    """The v6 tunic has the near sleeve painted on (hanging from the shoulder, rows ~140-245): the rig's own sleeve
    swings with the arm, so replace it with clean cloth copied from the middle of the tunic on the same rows,
    blended at the seam, and cut the outline back to the body's own back line (x 22 at row 128 -> x 45 at row 252)."""
    import numpy as np, cv2
    a = np.asarray(im).copy()
    h, w = a.shape[:2]
    y0, y1, xr, shift = 128, 252, 156, 72
    mask = np.zeros((h, w), np.float32)
    alpha = a[..., 3].copy()
    patch = a.copy()
    for y in range(y0, y1):
        edge = int(round(22 + 23 * (y - y0) / (y1 - y0)))
        alpha[y, :edge] = 0
        alpha[y, edge:xr] = 255
        xs = np.arange(edge, xr)
        patch[y, edge:xr, :3] = a[y, 150 + (xs - edge) % 62, :3]     # clean cloth: tunic columns 150-211
        mask[y, 0:xr] = 1.0                      # from x 0: the outline cut does the left edge, no fade there
    m = cv2.GaussianBlur(mask, (0, 0), 7)
    m[:, :xr - 14] = np.maximum(m[:, :xr - 14], mask[:, :xr - 14] * cv2.GaussianBlur(mask, (1, 0), 0, sigmaY=7)[:, :xr - 14]) if False else m[:, :xr - 14]
    for y in range(y0, y1):
        wy = min(1.0, min(y - y0, y1 - 1 - y) / 11.0)      # fade in/out over 11 rows: no hard seam
        m[y, :xr - 14] = np.maximum(m[y, :xr - 14], wy)
    m = m[..., None]
    a[..., :3] = (a[..., :3] * (1 - m) + patch[..., :3] * m).astype(np.uint8)
    a[..., 3] = alpha
    return Image.fromarray(a)


def hair_back_clean(im):
    """Back hair is drawn over the bald back of the head: clear its lower front so the ear and cheek show."""
    import numpy as np, cv2
    im = hair_clean(im)
    a = np.asarray(im).copy()
    h, w = a.shape[:2]
    m = np.zeros((h, w), np.float32)
    cv2.ellipse(m, (205, 250), (62, 105), 0, 0, 360, 1.0, -1)
    m = cv2.GaussianBlur(m, (0, 0), 7)
    a[..., 3] = (a[..., 3] * (1 - m)).astype(np.uint8)
    return Image.fromarray(a)


def knot_fill(im):
    """The thick knot: the inside of the loop is see-through; fill it with the wool's own shadow so no neck or sky shows."""
    import numpy as np
    from scipy import ndimage as ndi
    a = np.asarray(im).copy()
    solid = a[..., 3] > 60
    filled = ndi.binary_fill_holes(ndi.binary_closing(solid, iterations=6))
    hole = filled & ~solid
    wool = a[solid][:, :3].astype(float)
    shade = (np.median(wool, axis=0) * 0.72).astype(np.uint8)
    a[hole, :3] = shade
    a[hole, 3] = 255
    return Image.fromarray(a)


HEADFULL = "characters/arsam_side_headfull_v8"
EYE_BOX = (246, 203, 306, 262)       # the painted eye on the calm head (head picture px)


def headfull_clean(im):
    """headfull_v8: the white-background removal left white flecks on the hair rim: drop them and soften the edge."""
    import numpy as np, cv2
    a = np.asarray(im).copy()
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    white = (r > 190) & (g > 180) & (b > 165) & (r - b < 60)      # cream/white, not skin (skin has r - b > 60)
    outside = a[..., 3] < 30
    near = cv2.dilate(outside.astype(np.uint8), np.ones((23, 23), np.uint8)) > 0     # only flecks on the rim: the eye whites stay
    white = white | ((r > 165) & (g > 150) & (b > 135) & (r - b < 55))
    a[..., 3] = np.where(white & near, 0, a[..., 3])
    al = a[..., 3].copy()
    al = cv2.erode(al, np.ones((3, 3), np.uint8))
    a[..., 3] = cv2.GaussianBlur(al, (0, 0), 0.8)
    return Image.fromarray(a)


def _calm_head():
    return _head_img(0)


def _head_img(idx):
    return np.asarray(Image.open(os.path.join(B.pieces(HEADFULL, 4, 300), "%02d.png" % idx)).convert("RGBA")).copy()


## Per head picture: the painted eye (box), the painted brow (box + slope), the lash lines of the lids (picture px),
## the patch rectangle the lid pictures cover, and the nose tip (the mouths pivot on it).
FACE_CFG = {
    "calm": {"idx": 0, "pivot": (182, 379), "eye": (246, 203, 306, 262), "patch": (238, 190, 312, 268),
             "lash": {"closed": [(258, 226), (270, 233), (284, 235), (296, 229)], "half": [(258, 228), (270, 231), (284, 231), (296, 226)],
                      "wink": [(258, 236), (270, 224), (284, 221), (296, 229)]},
             "brow": (248, 170, 314, 206), "brow_c": (282, 188), "brow_slope": -0.3, "nose": (334, 268)},
    "up": {"idx": 2, "pivot": (216, 386), "eye": (258, 168, 322, 240), "patch": (250, 160, 330, 246),
           "lash": {"closed": [(264, 207), (276, 214), (292, 216), (310, 207)], "half": [(264, 209), (276, 212), (292, 212), (310, 206)],
                    "wink": [(264, 216), (276, 204), (292, 200), (310, 210)]},
           "brow": (244, 136, 304, 186), "brow_c": (272, 161), "brow_slope": -0.6, "nose": (352, 232)},
    "down": {"idx": 3, "pivot": (105, 336), "eye": (178, 236, 236, 284), "patch": (170, 228, 244, 290),
             "lash": {"closed": [(184, 247), (197, 257), (214, 261), (230, 256)], "half": [(184, 249), (197, 254), (214, 256), (230, 252)],
                      "wink": [(184, 258), (197, 247), (214, 243), (230, 252)]},
             "brow": (184, 204, 262, 238), "brow_c": (222, 222), "brow_slope": 0.2, "nose": (248, 310)},
}


def skin_fill(a, hole):
    """Fill `hole` with smooth skin colour made ONLY from skin pixels around it (normalised blur): no dark hair, lash
    or brow colour can bleed in (plain inpainting smudged them)."""
    import numpy as np, cv2
    rgb = a[..., :3].astype(np.float32)
    lum = rgb.mean(2)
    skin = (rgb[..., 0] > 165) & (rgb[..., 0] - rgb[..., 2] > 45) & (lum > 150) & (a[..., 3] > 200)
    skin &= cv2.dilate((hole > 0).astype(np.uint8), np.ones((5, 5), np.uint8)) == 0
    w = skin.astype(np.float32)
    out = rgb.copy()
    num = np.stack([cv2.GaussianBlur(rgb[..., c] * w, (0, 0), 9) for c in range(3)], 2)
    den = cv2.GaussianBlur(w, (0, 0), 9)[..., None]
    fill = num / np.maximum(den, 1e-3)
    far = den[..., 0] < 0.02          # nothing near: take a wider look
    if far.any():
        num2 = np.stack([cv2.GaussianBlur(rgb[..., c] * w, (0, 0), 24) for c in range(3)], 2)
        den2 = cv2.GaussianBlur(w, (0, 0), 24)[..., None]
        fill = np.where(far[..., None], num2 / np.maximum(den2, 1e-3), fill)
    m = (hole > 0)[..., None]
    return np.where(m, fill, out).astype(np.uint8)


def _eye_mask(a, box=EYE_BOX):
    """The painted eye (sclera, iris, lashes), not the brow above: dark or white-ish pixels inside the box."""
    import numpy as np, cv2
    x0, y0, x1, y1 = box
    sub = a[y0:y1, x0:x1].astype(float)
    lum = sub[..., :3].mean(2)
    sat = sub[..., :3].max(2) - sub[..., :3].min(2)
    m = ((lum < 125) | ((sat < 70) & (lum > 165))) & (sub[..., 3] > 200)
    full = np.zeros(a.shape[:2], np.uint8)
    full[y0:y1, x0:x1] = m.astype(np.uint8) * 255
    return cv2.dilate(full, np.ones((7, 7), np.uint8))


def lid_patch(kind, cfg_name="calm"):
    """Eyelid pictures made from the head itself: the painted eye is inpainted with the skin around it, then a lash
    line is drawn (closed, half, or a happy wink arc). Same skin, same light: no ring, no style mismatch."""
    def fn():
        import cv2
        cfg = FACE_CFG[cfg_name]
        a = _head_img(cfg["idx"])
        eye = _eye_mask(a, cfg["eye"])
        if kind == "half":
            eye = eye.copy(); eye[:int(cfg["lash"]["half"][1][1]) - 3, :] = 0       # only the lower part: the upper lid comes down
        rgb = skin_fill(a, eye)
        al = cv2.GaussianBlur(eye.astype(np.float32), (0, 0), 2.2)
        al = np.clip(al * 1.4 / 255.0, 0, 1)
        out = np.dstack([rgb, (al * 255).astype(np.uint8)])
        img = np.ascontiguousarray(out)
        cv2.polylines(img, [np.array(cfg["lash"][kind], np.int32).reshape(-1, 1, 2)], False, (46, 28, 20, 255), 3, cv2.LINE_AA)
        x0, y0, x1, y1 = cfg["patch"]
        return Image.fromarray(img[y0:y1, x0:x1])
    return fn


def brow_patch(kind, cfg_name="calm"):
    """Brows: the painted brow is inpainted away and a new one is drawn (raised arch for 'up', lowered and slanted
    toward the nose for 'down'); the 'normal' brow is simply the painted one (a blank picture)."""
    def fn():
        import cv2
        from scipy import ndimage as ndi
        cfg = FACE_CFG[cfg_name]
        a = _head_img(cfg["idx"])
        x0, y0, x1, y1 = cfg["brow"]
        sub = a[y0:y1, x0:x1].astype(float)
        m = (sub[..., :3].mean(2) < 100) & (sub[..., 3] > 200)
        lab, n = ndi.label(m)
        if n:
            sz = ndi.sum(m, lab, range(1, n + 1)); m = lab == (int(np.argmax(sz)) + 1)
        full = np.zeros(a.shape[:2], np.uint8)
        full[y0:y1, x0:x1] = m.astype(np.uint8) * 255
        full = cv2.dilate(full, np.ones((9, 9), np.uint8))
        rgb = skin_fill(a, full)
        al = np.clip(cv2.GaussianBlur(full.astype(np.float32), (0, 0), 2.0) * 1.4 / 255.0, 0, 1)
        out = np.ascontiguousarray(np.dstack([rgb, (al * 255).astype(np.uint8)]))
        # the new brow, drawn 4x and shrunk (soft edge)
        k = 4
        cx, cy = cfg["brow_c"]
        ang = cfg["brow_slope"] + (0.0 if kind == "up" else 0.38)
        lift = -9.0 if kind == "up" else 7.0
        half = 27.0
        ts = np.linspace(-1, 1, 24)
        arch = (-7.0 if kind == "up" else -2.0)
        top, bot = [], []
        for t in ts:
            px = t * half
            py = arch * (1 - t * t)
            thick = 4.6 * (1 - abs(t) ** 2.0) + 1.0
            ca, sa = np.cos(ang), np.sin(ang)
            X = cx + px * ca - (py - thick) * sa
            Y = cy + lift + px * sa + (py - thick) * ca
            X2 = cx + px * ca - (py + thick) * sa
            Y2 = cy + lift + px * sa + (py + thick) * ca
            top.append((X, Y)); bot.append((X2, Y2))
        poly = np.array(top + bot[::-1]) * k
        W = (x1 - x0 + 20) * k; Hh = (y1 - y0 + 20) * k
        layer = np.zeros((Hh, W), np.uint8)
        cv2.fillPoly(layer, [np.round(poly - np.array([(x0 - 10) * k, (y0 - 10) * k])).astype(np.int32)], 255, cv2.LINE_AA)
        layer = cv2.resize(layer, (x1 - x0 + 20, y1 - y0 + 20), interpolation=cv2.INTER_AREA)
        crop = out[y0 - 10:y1 + 10, x0 - 10:x1 + 10].copy()
        brow_col = np.array([78, 50, 36], float)
        la = layer.astype(float) / 255.0
        crop[..., :3] = (crop[..., :3] * (1 - la[..., None]) + brow_col * la[..., None]).astype(np.uint8)
        crop[..., 3] = np.maximum(crop[..., 3], layer)
        return Image.fromarray(crop)
    return fn


def blank_patch():
    return Image.new("RGBA", (6, 6), (0, 0, 0, 0))


def eye7(im):
    """v7 eye patch: paint out its own brow (the brows are separate swappable pieces), then clean the edge."""
    import numpy as np, cv2
    from scipy import ndimage as ndi
    a = np.asarray(im).copy()
    lum = a[..., :3].astype(float).mean(2)
    m = (lum < 120) & (a[..., 3] > 120)
    m[int(a.shape[0] * 0.45):] = False
    lab, n = ndi.label(m)
    if n:
        sz = ndi.sum(m, lab, range(1, n + 1))
        m = lab == (int(np.argmax(sz)) + 1)
        m = cv2.dilate(m.astype(np.uint8) * 255, np.ones((9, 9), np.uint8))
        a[..., :3] = cv2.inpaint(np.ascontiguousarray(a[..., :3]), m, 9, cv2.INPAINT_TELEA)
    return face7(Image.fromarray(a))


def face7(im):
    """v7 face patches have a fuzzy cream rim (the white-background removal): drop near-white pixels, erode 3 px,
    feather, and tint the skin to the bald head's skin so no light ring stays."""
    import numpy as np, cv2
    a = np.asarray(im).copy().astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    a[..., 3] = np.where((r > 215) & (g > 195) & (b > 165), 0, a[..., 3])
    head = _calm_head().astype(float)
    def skin(px):
        m = (px[..., 3] > 220) & (px[..., 0] > 170) & (px[..., 0] - px[..., 2] > 50) & (px[..., 1] > 110) & (px[..., 0] < 250)
        return np.median(px[m][:, :3], axis=0) if m.sum() > 50 else None
    sp, sh = skin(a), skin(head)
    if sp is not None and sh is not None:
        a[..., :3] = np.clip(a[..., :3] * (sh / sp), 0, 255)
    al = (a[..., 3] > 100).astype(np.uint8) * 255
    al = cv2.erode(al, np.ones((7, 7), np.uint8))           # 3 px each side
    al = cv2.GaussianBlur(al, (0, 0), 5).astype(float)
    al = np.clip((al - 40) * 1.2, 0, 255)                    # the fade stays inside the old rim
    a[..., 3] = np.minimum(a[..., 3], al)
    return Image.fromarray(a.astype(np.uint8))


def mouth7(im):
    """Mouth patch: only the lips area is needed (the bald head has its own nose, cheek and jaw); a soft ellipse
    around the lips keeps the patch's own jaw line and cheek edge out (no double chin)."""
    import numpy as np, cv2
    im = face7(im)
    a = np.asarray(im).copy()
    h, w = a.shape[:2]
    m = np.zeros((h, w), np.float32)
    cv2.ellipse(m, (int(w * 0.66), int(h * 0.60)), (int(w * 0.34), int(h * 0.30)), -12, 0, 360, 1.0, -1)
    m = cv2.GaussianBlur(m, (0, 0), 9)
    a[..., 3] = (a[..., 3] * np.clip(m * 1.15, 0, 1)).astype(np.uint8)
    return Image.fromarray(a)


def hair7_back(im):
    """v7 back hair is a back view with both ears: drop the skin (ears, nape) and clear the part over the face."""
    import numpy as np, cv2
    im = hair_clean(im)
    a = np.asarray(im).copy()
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    skin = (r > 150) & (r - b > 45) & (g > 85)
    a[..., 3] = np.where(skin, 0, a[..., 3])
    h, w = a.shape[:2]
    m = np.zeros((h, w), np.float32)
    cv2.ellipse(m, (int(w * 0.72), int(h * 0.88)), (int(w * 0.22), int(h * 0.27)), 0, 0, 360, 1.0, -1)
    m = cv2.GaussianBlur(m, (0, 0), 9)
    a[..., 3] = (a[..., 3] * (1 - m)).astype(np.uint8)
    return Image.fromarray(a)


def pendant_side(im):
    """The hourglass hangs on a chain loop drawn from the front: in profile keep one strand (the near one)."""
    import numpy as np
    a = np.asarray(im).copy()
    a[:250, :70, 3] = 0
    return Image.fromarray(a)


def cut_top(y):
    """Boots carry a skin stub (a peg) above the bandage: cut it off."""
    return lambda im: im.crop((0, y, im.width, im.height))


def feather_bottom(y, soft=18):
    """The hip shorts: keep the waist (the thighs carry the legs of the shorts) and fade the cut edge."""
    def fn(im):
        import numpy as np
        a = np.asarray(im.crop((0, 0, im.width, y + soft))).copy()
        for k in range(soft):
            a[y + k, :, 3] = (a[y + k, :, 3] * (1.0 - k / soft)).astype(np.uint8)
        return Image.fromarray(a)
    return fn


def head_no_peg(im):
    """The head picture ends in a wooden peg under the neck: cut it (the v6 neck piece covers the neck)."""
    return im.crop((0, 0, im.width, 300))


HEAD7 = "characters/arsam_side_head_v7"
TORSO7 = "characters/arsam_side_torso_v7"
HS8 = 0.36                   # headfull_v8 scale
HS7 = 0.4                    # v7 head scale (the face is younger and a little smaller than the v5 head)
FACE = 0.577                 # the v7 eye/mouth patches are painted ~1.73x the bald head's own features
F7 = lambda idx, pivot: (HEAD7, idx, None, pivot)
LEGS = "characters/arsam_side_legs_v6"
TORSO = "characters/arsam_side_torso_v6"
ARMS7 = "characters/arsam_side_arms_v7"
ELBOWS7 = "characters/arsam_side_elbow_v7"
# the v7 arms in the sheet: piece boxes (sheet px), the elbow row / wrist row inside a piece, joint and wrist columns
ARM_BOX = {"a": (54, 157, 217), "b": (365, 158, 213)}
ELBOW_Y, ELBOW_PAD, WRIST_Y, ARM_END = 455, 100, 838, 852
ARM_JX = {"a": 109, "b": 119}
ARM_WX = {"a": 135, "b": 138}
ARM_PIV = {"a": 117, "b": 109}
ARM_UP = {k: (v[0], v[1], v[0] + v[2], v[1] + ELBOW_Y + ELBOW_PAD) for k, v in ARM_BOX.items()}
ARM_LO = {k: (v[0], v[1] + ELBOW_Y - ELBOW_PAD, v[0] + v[2], v[1] + ARM_END) for k, v in ARM_BOX.items()}
ARM_S = [0.272, 0.272]


def widen_rows(offset, gain=0.09, y0=470, y1=530, y2=700, y3=770):
    """The forearm (elbow row .. wristband) 9 % wider, ramped in/out so nothing else changes: `offset` is the row of the
    piece's top inside the v7 arm picture. The cloth sleeve above and the wristband (rows ~780..850) stay as drawn."""
    import cv2
    def fn(im):
        a = np.array(im.convert("RGBA"))
        h, w = a.shape[:2]
        ys = np.arange(h, dtype=np.float32) + offset
        ramp = np.clip((ys - y0) / (y1 - y0), 0, 1) * np.clip((y3 - ys) / (y3 - y2), 0, 1)
        f = (1.0 + gain * ramp).astype(np.float32)
        al = a[..., 3] > 128
        cx = np.array([(np.where(r)[0].min() + np.where(r)[0].max()) / 2.0 if r.any() else w / 2.0 for r in al], np.float32)
        xs = np.arange(w, dtype=np.float32)[None, :].repeat(h, 0)
        mapx = cx[:, None] + (xs - cx[:, None]) / f[:, None]
        mapy = np.arange(h, dtype=np.float32)[:, None].repeat(w, 1)
        out = cv2.remap(a, mapx, mapy, cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_CONSTANT, borderValue=(0, 0, 0, 0))
        return Image.fromarray(out)
    return fn


def cap_fix(im):
    """The elbow cap: colour matched to the v7 arm's bare skin, edge eroded and feathered so it melts into the arm."""
    import cv2
    from PIL import Image as _I
    ref = np.array(_I.open(os.path.join(B.SRC, ARMS7 + ".png")).convert("RGBA").crop((54, 157 + 500, 54 + 217, 157 + 770)))
    m = (ref[..., 3] > 200) & (ref[..., 0] > 150) & (ref[..., 0] - ref[..., 2] > 60)
    a = np.array(im.convert("RGBA")).astype(np.float32)
    cm = (a[..., 3] > 200) & (a[..., 0] > 150)
    if m.sum() > 100 and cm.sum() > 100:
        gain = np.clip(np.median(ref[m][:, :3], axis=0) / np.maximum(np.median(a[cm][:, :3], axis=0), 1), 0.6, 1.3)
        a[..., :3] = np.clip(a[..., :3] * gain, 0, 255)
    al = cv2.erode((a[..., 3] > 128).astype(np.uint8) * 255, np.ones((15, 15), np.uint8))
    a[..., 3] = cv2.GaussianBlur(al.astype(np.float32), (0, 0), 9.0)
    return _I.fromarray(a.astype(np.uint8))
SCARF6 = "characters/arsam_side_scarf_v6"
TS, LS, HS = 0.55, 0.41, 0.47         # tunic / legs / head sheet scales: one body (~190 px tall at BODY_SCALE)

def AT(cfg_name, pt):
    """A point of a head picture -> the same point expressed for the calm head's pivot (the children of the head bone)."""
    c = FACE_CFG[cfg_name]
    return (pt[0] - c["pivot"][0] + FACE_CFG["calm"]["pivot"][0], pt[1] - c["pivot"][1] + FACE_CFG["calm"]["pivot"][1])


def _face_parts():
    """Over the painted face of each head picture: eyelids (made from the head's own skin), brows (the painted brow is
    inpainted away and a new one drawn) and the v7 mouths (on the nose tip). calm / up / down heads each have a set."""
    out = {}
    blank = (blank_patch, 0, None, (3, 3))
    for hn, suffix in (("calm", ""), ("up", "_up"), ("down", "_dn")):
        c = FACE_CFG[hn]
        px = c["patch"]
        pc = AT(hn, ((px[0] + px[2]) / 2, (px[1] + px[3]) / 2))
        out["eye" + suffix] = {"variants": {"open": blank, "wide": blank, "half": (lid_patch("half", hn), 0, None, "center"),
                                            "closed": (lid_patch("closed", hn), 0, None, "center"), "wink": (lid_patch("wink", hn), 0, None, "center")},
                               "parent": "head", "at": pc, "z": 44}
        bx = c["brow"]
        bc = AT(hn, ((bx[0] + bx[2]) / 2, (bx[1] + bx[3]) / 2))
        out["brow" + suffix] = {"variants": {"normal": blank, "up": (brow_patch("up", hn), 0, None, "center"), "down": (brow_patch("down", hn), 0, None, "center")},
                                "parent": "head", "at": bc, "z": 43}
        if hn != "down":
            out["mouth" + suffix] = {"variants": {"smile": blank, "grin": F7(9, (170, 90)), "oh": F7(10, (171, 52)),
                                                  "shout": F7(11, (178, 47)), "firm": F7(12, (179, 46))},
                                     "parent": "head", "at": AT(hn, c["nose"]), "z": 44}
    return out


FACE_PARTS = _face_parts()


ARSAM = {
    "sheet_dil": 4, "sheet_min": 500,
    "post": {"scarf_knot": knot_fill, "hips": feather_bottom(150), "hourglass": pendant_side,
             "head": headfull_clean, "head34": headfull_clean, "curl_1": headfull_clean, "curl_2": headfull_clean, "curl_3": headfull_clean, "curl_4": headfull_clean,
             "boot_n": cut_top(36), "boot_f": cut_top(36),
             "mouth": mouth7, "mouth_up": mouth7, "elbow_cap_n": cap_fix, "elbow_cap_f": cap_fix, "sleeve_n": widen_rows(0), "sleeve_f": widen_rows(0), "forearm_n": widen_rows(ELBOW_Y - ELBOW_PAD), "forearm_f": widen_rows(ELBOW_Y - ELBOW_PAD), "shirt_n": lambda im: Image.new("RGBA", (4, 4), (0, 0, 0, 0)), "shirt_f": lambda im: Image.new("RGBA", (4, 4), (0, 0, 0, 0))},
    "tints": {"elbow_cap_f": FAR, "sleeve_f": FAR, "shirt_f": FAR, "forearm_f": FAR, "thigh_f": FAR, "shin_f": FAR, "boot_f": FAR},
    "scales": {
        "head": HS8, "head34": HS8, "eye": HS8, "brow": HS8, "eye_up": HS8, "brow_up": HS8, "eye_dn": HS8, "brow_dn": HS8, "mouth": HS8 * 0.62, "mouth_up": HS8 * 0.62, "curl_1": HS8 * 0.27, "curl_2": HS8 * 0.27, "curl_3": HS8 * 0.25, "curl_4": HS8 * 0.2,
        "neck": 0.42, "torso34": [0.62, 0.64], "strap": 0.47,
        "torso": [0.65, 0.64], "hips": [0.5, 0.45],
        "sleeve_n": ARM_S, "forearm_n": ARM_S, "sleeve_f": ARM_S, "forearm_f": ARM_S,
        "shirt_n": 0.36, "shirt_f": 0.36, "elbow_cap_n": 0.113, "elbow_cap_f": 0.113, "hand_n": 0.25, "hand_f": 0.25,
        "thigh_n": [0.45, 0.37], "thigh_f": [0.45, 0.37], "shin_n": [0.44, 0.34], "shin_f": [0.44, 0.34], "boot_n": 0.47, "boot_f": 0.47,
        "bag": 0.27, "hourglass": 0.3,
        "scarf_knot": 0.36, "scarf_1": 0.34, "scarf_2": 0.34, "scarf_3": 0.34, "scarf_4": 0.34,
        "wing_c": 0.62, "wing_l": 0.72, "wing_r": 0.72,
    },
    "parts": {
        "hips": (TORSO7, 2, None, (108, 20), None, (0, -560), 20, 0.0),
        # far leg (behind) ... near leg; the boot's bandage covers the ankle, so the boot sits above its shin
        "thigh_f": (LEGS, 1, None, (112, 50), "hips", (96, 92), 3, 0.0),
        "shin_f": (LEGS, 3, None, (102, 45), "thigh_f", (96, 405), 5, 0.0),
        "boot_f": (LEGS, 7, None, (92, 60), "shin_f", (74, 425), 7, 0.0),
        "thigh_n": (LEGS, 0, None, (110, 50), "hips", (118, 92), 11, 0.0),
        "shin_n": (LEGS, 2, None, (106, 45), "thigh_n", (84, 405), 12, 0.0),
        "boot_n": (LEGS, 6, None, (95, 60), "shin_n", (79, 425), 14, 0.0),
        "torso": (TORSO7, 0, None, (118, 368), "hips", (108, 52), 30, 0.0),
        "torso34": (TORSO7, 1, None, (128, 368), "hips", (108, 52), 31, 0.0),
        "neck": (TORSO, 8, None, (100, 150), "torso", (112, 26), 35, 0.0),
        # far arm (behind the torso) ... near arm (in front); sleeve_* is the upper arm, shirt_* its cloth sleeve
        # TASK_14: the arms are the v7 straight arms (cloth sleeve, arm, wristband in ONE picture), cut at the elbow row with
        # an overlap, so the two bones of the mesh bend a continuous picture (the old cloth sleeve parts are blank)
        "sleeve_f": (ARMS7, None, ARM_UP["b"], (ARM_PIV["b"], 70), "torso", (128, 92), 10, 0.0),
        "shirt_f": (TORSO7, 4, None, (96, 18), "sleeve_f", (100, 26), 9, 0.0),
        "forearm_f": (ARMS7, None, ARM_LO["b"], (ARM_JX["b"], ELBOW_PAD), "sleeve_f", (ARM_JX["b"], ELBOW_Y), 10, 0.0),
        "sleeve_n": (ARMS7, None, ARM_UP["a"], (ARM_PIV["a"], 70), "torso", (148, 92), 53, 0.0),
        "shirt_n": (TORSO7, 3, None, (96, 18), "sleeve_n", (88, 26), 52, 0.0),
        "forearm_n": (ARMS7, None, ARM_LO["a"], (ARM_JX["a"], ELBOW_PAD), "sleeve_n", (ARM_JX["a"], ELBOW_Y), 53, 0.0),
        # the elbow caps (children of the upper bone): shown only in deep bends (> 60 deg, cross-fade to 80)
        "elbow_cap_n": (ELBOWS7, None, (38, 302, 38 + 172, 302 + 223), (86, 111), "sleeve_n", (ARM_JX["a"] - 18, ELBOW_Y + 12), 54, 0.0),
        "elbow_cap_f": (ELBOWS7, None, (284, 303, 284 + 172, 303 + 223), (86, 111), "sleeve_f", (ARM_JX["b"] - 18, ELBOW_Y + 12), 11, 0.0),
        "strap": (TORSO7, 6, None, (16, 14), "torso", (165, 70), 33, 0.93),
        "bag": (TORSO7, 5, None, (186, 40), "strap", (232, 326), 47, -0.93),
        "hourglass": (TORSO7, 7, None, (75, 30), "torso", (196, 34), 54, 0.0),
        # the whole head with its hair is ONE picture (hair is rigid with the skull); 3/4 head for the turn
        "head34": (HEADFULL, 1, None, (182, 392), "neck", (100, 62), 48, 0.0),
        "curl_1": (HEADFULL, 6, None, (8, 118), "head", (118, 58), 41, 0.25),
        "curl_2": (HEADFULL, 7, None, (8, 124), "head", (168, 50), 41, 0.2),
        "curl_3": (HEADFULL, 9, None, (8, 124), "head", (262, 58), 41, 0.55),
        "curl_4": (HEADFULL, 8, None, (14, 34), "head", (48, 100), 37, -0.1),
        "scarf_knot": (SCARF6, 0, (0, 0, 269, 205), (135, 105), "neck", (98, 100), 45, 0.0),
        # the scarf tail: four chained pieces (diagonal cuts mate), each rest angle continues its parent's direction
        "scarf_1": (SCARF6, 1, None, (19, 60), "scarf_knot", (42, 134), 3, 1.48),
        "scarf_2": (SCARF6, 2, None, (19, 61), "scarf_1", (380, 220), 3, 0.32),
        "scarf_3": (SCARF6, 3, None, (15, 122), "scarf_2", (282, 87), 3, 0.08),
        "scarf_4": (SCARF6, 4, None, (19, 113), "scarf_3", (287, 128), 3, -0.04),
        # glide: the scarf opens as a three-piece wing over the back (shown only in a glide)
        "wing_c": (SCARF6, 6, None, (137, 330), "torso", (70, 100), 2, 0.0),
        "wing_l": (SCARF6, 5, None, (610, 30), "wing_c", (40, 40), 1, 0.0),
        "wing_r": (SCARF6, 7, None, (45, 30), "wing_c", (235, 40), 1, 0.0),
    },
    "variants": {
        # the painted face of the head is the base ("open" eye, "smile" mouth = nothing drawn on top). Over it: eyelids
        # made from the head's own skin (closed / half / wink) and the v7 mouths (aligned on the nose tip).
        **FACE_PARTS,
        "head": {"variants": {"calm": (HEADFULL, 0, None, (182, 379)), "up": (HEADFULL, 2, None, (216, 386)),
                              "down": (HEADFULL, 3, None, (105, 336))},
                 "parent": "neck", "at": (100, 62), "z": 40},
        "hand_n": {"variants": {"relaxed": H(HANDS, 1), "fist": H(HANDS, 2), "fist_tight": H(HANDS, 3), "point": H(HANDS, 4),
                                "palm": H(HANDS, 0), "vine": H(HANDS, 5), "bow": H(HANDS, 6), "string": H(HANDS, 7),
                                "spread": H(HANDS, 8), "ledge": H(HANDS, 9)},
                   "parent": "forearm_n", "at": (ARM_WX["a"], WRIST_Y - ELBOW_Y + ELBOW_PAD), "z": 52, "rest": 1.5708},
        "hand_f": {"variants": {"relaxed": H(HANDS, 1), "fist": H(HANDS, 2), "fist_tight": H(HANDS, 3), "point": H(HANDS, 4),
                                "palm": H(HANDS, 0), "vine": H(HANDS, 5), "bow": H(HANDS, 6), "string": H(HANDS, 7),
                                "spread": H(HANDS, 8), "ledge": H(HANDS, 9)},
                   "parent": "forearm_f", "at": (ARM_WX["b"], WRIST_Y - ELBOW_Y + ELBOW_PAD), "z": 9, "rest": 1.5708, "tint": FAR},
    },
}
ARSAM["skins"] = [("leg_n", "thigh_n", "shin_n"), ("leg_f", "thigh_f", "shin_f"), ("arm_n", "sleeve_n", "forearm_n"), ("arm_f", "sleeve_f", "forearm_f")]
# variant parts are listed in `parts` order-independent: merged here
for k, v in ARSAM["variants"].items():
    ARSAM["parts"][k] = v

if __name__ == "__main__":
    B.build("arsam", ARSAM)
