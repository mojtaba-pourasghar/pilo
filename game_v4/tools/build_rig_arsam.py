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
    head = np.asarray(Image.open(os.path.join(B.pieces(HEAD7, 4, 300), "00.png")).convert("RGBA")).astype(float)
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
HS7 = 0.4                    # v7 head scale (the face is younger and a little smaller than the v5 head)
FACE = 0.577                 # the v7 eye/mouth patches are painted ~1.73x the bald head's own features
F7 = lambda idx, pivot: (HEAD7, idx, None, pivot)
LEGS = "characters/arsam_side_legs_v6"
TORSO = "characters/arsam_side_torso_v6"
SCARF6 = "characters/arsam_side_scarf_v6"
TS, LS, HS = 0.55, 0.41, 0.47         # tunic / legs / head sheet scales: one body (~190 px tall at BODY_SCALE)

ARSAM = {
    "sheet_dil": 4, "sheet_min": 500,
    "post": {"scarf_knot": knot_fill, "hips": feather_bottom(150), "hourglass": pendant_side,
             "boot_n": cut_top(36), "boot_f": cut_top(36),
             "hair_back": hair7_back, "hair_front": hair_clean, "eye": eye7, "mouth": mouth7},
    "tints": {"sleeve_f": FAR, "shirt_f": FAR, "forearm_f": FAR, "thigh_f": FAR, "shin_f": FAR, "boot_f": FAR},
    "scales": {
        "head": HS7, "hair_back": HS7, "hair_front": HS7, "eye": HS7 * FACE, "mouth": HS7 * FACE, "brow": HS7 * 0.344,
        "head34": HS7 * 0.97, "hair_back": HS7 * 0.9, "neck": 0.42, "torso34": [0.62, 0.64], "strap": 0.47,
        "torso": [0.65, 0.64], "hips": [0.5, 0.45],
        "sleeve_n": [0.33, 0.31], "forearm_n": [0.32, 0.28], "sleeve_f": [0.33, 0.31], "forearm_f": [0.32, 0.28],
        "shirt_n": 0.36, "shirt_f": 0.36, "hand_n": 0.25, "hand_f": 0.25,
        "thigh_n": [0.45, 0.37], "thigh_f": [0.45, 0.37], "shin_n": [0.44, 0.34], "shin_f": [0.44, 0.34], "boot_n": 0.47, "boot_f": 0.47,
        "bag": 0.27, "hourglass": 0.3,
        "scarf_knot": 0.36, "scarf_1": 0.34, "scarf_2": 0.34, "scarf_3": 0.34, "scarf_4": 0.34,
        "wing_c": 0.62, "wing_l": 0.72, "wing_r": 0.72,
    },
    "parts": {
        "hips": (TORSO7, 2, None, (108, 20), None, (0, -560), 20, 0.0),
        # far leg (behind) ... near leg; the boot's bandage covers the ankle, so the boot sits above its shin
        "thigh_f": (LEGS, 1, None, (112, 50), "hips", (96, 92), 6, 0.0),
        "shin_f": (LEGS, 3, None, (102, 45), "thigh_f", (96, 405), 5, 0.0),
        "boot_f": (LEGS, 7, None, (92, 60), "shin_f", (74, 425), 7, 0.0),
        "thigh_n": (LEGS, 0, None, (110, 50), "hips", (118, 92), 13, 0.0),
        "shin_n": (LEGS, 2, None, (106, 45), "thigh_n", (84, 405), 12, 0.0),
        "boot_n": (LEGS, 6, None, (95, 60), "shin_n", (79, 425), 14, 0.0),
        "torso": (TORSO7, 0, None, (118, 368), "hips", (108, 52), 30, 0.0),
        "torso34": (TORSO7, 1, None, (128, 368), "hips", (108, 52), 31, 0.0),
        "neck": (TORSO, 8, None, (100, 150), "torso", (112, 26), 35, 0.0),
        # far arm (behind the torso) ... near arm (in front); sleeve_* is the upper arm, shirt_* its cloth sleeve
        "sleeve_f": (TORSO, 6, None, (100, 40), "torso", (128, 92), 8, 0.0),
        "shirt_f": (TORSO7, 4, None, (96, 18), "sleeve_f", (100, 26), 10, 0.0),
        "forearm_f": (TORSO, 7, None, (65, 30), "sleeve_f", (105, 378), 7, 0.0),
        "sleeve_n": (TORSO, 4, None, (88, 40), "torso", (148, 92), 50, 0.0),
        "shirt_n": (TORSO7, 3, None, (96, 18), "sleeve_n", (88, 26), 52, 0.0),
        "forearm_n": (TORSO, 5, None, (63, 30), "sleeve_n", (101, 378), 49, 0.0),
        "strap": (TORSO7, 6, None, (16, 14), "torso", (165, 70), 33, 0.93),
        "bag": (TORSO7, 5, None, (186, 40), "strap", (232, 326), 47, -0.93),
        "hourglass": (TORSO7, 7, None, (75, 30), "torso", (196, 34), 54, 0.0),
        "head": (HEAD7, 0, None, (156, 362), "neck", (100, 62), 40, 0.0),
        "head34": (TORSO7, 8, None, (175, 380), "neck", (100, 62), 48, 0.0),
        "hair_back": (HEAD7, 1, None, (192, 200), "head", (112, 122), 42, 0.0),
        "hair_front": (HEAD7, 2, None, (190, 140), "head", (168, 92), 46, 0.0),
        "scarf_knot": (SCARF6, 0, (0, 0, 269, 205), (135, 105), "neck", (98, 100), 45, 0.0),
        # the scarf tail: four chained pieces (diagonal cuts mate), each rest angle continues its parent's direction
        "scarf_1": (SCARF6, 1, None, (19, 60), "torso", (112, 34), 3, 1.5708 - 0.42),
        "scarf_2": (SCARF6, 2, None, (19, 61), "scarf_1", (380, 220), 3, 0.32),
        "scarf_3": (SCARF6, 3, None, (15, 122), "scarf_2", (282, 87), 3, 0.08),
        "scarf_4": (SCARF6, 4, None, (19, 113), "scarf_3", (287, 128), 3, -0.04),
        # glide: the scarf opens as a three-piece wing over the back (shown only in a glide)
        "wing_c": (SCARF6, 6, None, (137, 330), "torso", (70, 100), 2, 0.0),
        "wing_l": (SCARF6, 5, None, (610, 30), "wing_c", (40, 40), 1, 0.0),
        "wing_r": (SCARF6, 7, None, (45, 30), "wing_c", (235, 40), 1, 0.0),
    },
    "variants": {
        # the eyes all pivot on the iris (the closed one on where its iris would be), the mouths on the nose tip
        "eye": {"variants": {"open": F7(3, (125, 133)), "half": F7(4, (118, 136)), "closed": F7(5, (121, 125)),
                             "wide": F7(6, (123, 144)), "wink": F7(7, (113, 133))},
                "parent": "head", "at": (258, 182), "z": 41},
        "brow": {"variants": {"up": F7(13, (104, 36)), "down": F7(14, (94, 36))},
                 "parent": "head", "at": (253, 136), "z": 43},
        "mouth": {"variants": {"smile": F7(8, (180, 58)), "grin": F7(9, (170, 90)), "oh": F7(10, (171, 52)),
                               "shout": F7(11, (178, 47)), "firm": F7(12, (179, 46))},
                  "parent": "head", "at": (315, 229), "z": 41},
        "hand_n": {"variants": {"relaxed": H(HANDS, 1), "fist": H(HANDS, 2), "fist_tight": H(HANDS, 3), "point": H(HANDS, 4),
                                "palm": H(HANDS, 0), "vine": H(HANDS, 5), "bow": H(HANDS, 6), "string": H(HANDS, 7),
                                "spread": H(HANDS, 8), "ledge": H(HANDS, 9)},
                   "parent": "forearm_n", "at": (67, 398), "z": 53, "rest": 1.5708},
        "hand_f": {"variants": {"relaxed": H(HANDS, 1), "fist": H(HANDS, 2), "fist_tight": H(HANDS, 3), "point": H(HANDS, 4),
                                "palm": H(HANDS, 0), "vine": H(HANDS, 5), "bow": H(HANDS, 6), "string": H(HANDS, 7),
                                "spread": H(HANDS, 8), "ledge": H(HANDS, 9)},
                   "parent": "forearm_f", "at": (69, 412), "z": 9, "rest": 1.5708, "tint": FAR},
    },
}
# variant parts are listed in `parts` order-independent: merged here
for k, v in ARSAM["variants"].items():
    ARSAM["parts"][k] = v

if __name__ == "__main__":
    B.build("arsam", ARSAM)
