#!/usr/bin/env python3
"""TASK_02: Arsam's SIDE-VIEW rig manifest (facing right) from the four v5 profile sheets:
arsam_side_{body,head,hands,scarf}_v5 (art_proc/ch01/characters). Replaces the front-on rig of TASK_01.

    python3 game_v4/tools/build_rig_arsam.py

Parts are mannequin-like (ball joints and pegs) so they overlap at the joints. Each part may carry a `scale`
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

def remove_balls(circles):
    """The mannequin's ball joints drawn on the torso and shorts: erase the skin-coloured pixels inside each circle
    (the sleeve / thigh drawn next to them shows through where the cloth was covered)."""
    def fn(im):
        import numpy as np, cv2
        a = np.asarray(im).copy()
        h, w = a.shape[:2]
        circ = np.zeros((h, w), np.uint8)
        for cx, cy, r in circles:
            cv2.circle(circ, (cx, cy), r, 255, -1)
        r_, g_, b_ = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
        skin = (r_ > 150) & (g_ > 80) & (b_ < 140) & (r_ - b_ > 35)
        m = (circ > 0) & skin
        m = cv2.dilate(m.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0
        a[..., 3] = np.where(m & (circ > 0), 0, a[..., 3])
        return Image.fromarray(a)
    return fn


def paint_over_ball(circles):
    """Shorts: replace each mannequin ball by cloth texture copied from the cloth beside it (left ball copies from
    the right, right ball from the left); outside the cloth silhouette (a line between the rows above and below) it
    becomes transparent."""
    def fn(im):
        import numpy as np
        a = np.asarray(im).copy()
        h, w = a.shape[:2]
        src = a.copy()
        for cx, cy, r in circles:
            left = cx < w // 2
            edges = []
            for yy in (cy - r - 10, cy + r + 10):
                xs = np.where(src[min(max(yy, 0), h - 1), :, 3] > 40)[0]
                if len(xs):
                    edges.append(xs.min() if left else xs.max())
            e0, e1 = (edges + edges)[:2] if edges else (cx, cx)
            for y in range(max(0, cy - r - 4), min(h, cy + r + 5)):
                t = (y - (cy - r - 10)) / (2 * r + 20)
                edge = e0 + (e1 - e0) * min(max(t, 0), 1)
                for x in range(max(0, cx - r - 6), min(w, cx + r + 7)):
                    inside_cloth = x >= edge if left else x <= edge
                    if (x - cx) ** 2 + (y - cy) ** 2 <= (r + 4) ** 2 or not inside_cloth and abs(x - cx) <= r + 6:
                        if inside_cloth:
                            sx = x + 2 * r + 6 if left else x - 2 * r - 6
                            sx = min(max(sx, 0), w - 1)
                            a[y, x] = src[y, sx]
                            a[y, x, 3] = 255
                        else:
                            a[y, x, 3] = 0
        return Image.fromarray(a)
    return fn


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


def face_piece(im):
    """Eyes and mouths are skin patches with a hard cut edge: drop the white outline, erode and feather it so they melt into the head."""
    import numpy as np, cv2
    a = np.asarray(im).copy()
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    a[..., 3] = np.where((r > 225) & (g > 215) & (b > 200), 0, a[..., 3])
    al = (a[..., 3] > 40).astype(np.uint8) * 255
    al = cv2.erode(al, np.ones((5, 5), np.uint8))
    al = cv2.GaussianBlur(al, (0, 0), 3.5)
    a[..., 3] = np.minimum(a[..., 3], al)
    return Image.fromarray(a)


def cut_peg(x0):
    return lambda im: im.crop((x0, 0, im.width, im.height))


from PIL import Image  # noqa: E402

ARSAM = {
    "sheet_dil": 4, "sheet_min": 500,
    "post": {"scarf_knot": yellow_only, "torso": remove_balls([(155, 95, 46), (8, 95, 18)]), "hips": paint_over_ball([(36, 100, 40), (184, 92, 22)]),
             "hair_back": hair_clean, "hair_front": hair_clean, "eye": face_piece, "mouth": face_piece},
    "tints": {"sleeve_f": FAR, "forearm_f": FAR, "thigh_f": FAR, "shin_f": FAR, "boot_f": FAR},
    "scales": {
        "head": 0.72, "hair_back": 0.72, "hair_front": 0.72, "eye": 0.72, "mouth": 0.72,
        "sleeve_n": [0.78, 0.6], "forearm_n": [0.74, 0.58], "sleeve_f": [0.78, 0.6], "forearm_f": [0.74, 0.58], "hand_n": 0.34, "hand_f": 0.34,
        "thigh_n": [1.08, 0.95], "thigh_f": [1.08, 0.95], "shin_n": [1.18, 0.85], "shin_f": [1.18, 0.85], "boot_n": 0.74, "boot_f": 0.74,
        "bag": 0.42, "hourglass": 0.32,
        "scarf_knot": 0.5, "scarf_1": 0.3, "scarf_2": 0.3, "scarf_3": 0.3, "scarf_4": 0.3,
    },
    "parts": {
        "hips": (BODY, 2, None, (95, 30), None, (0, -560), 20, 0.0),
        # far leg (behind) ... near leg
        "thigh_f": (BODY, 9, None, (35, 52), "hips", (85, 100), 6, 0.0),
        "shin_f": (BODY, 10, None, (47, 45), "thigh_f", (75, 250), 5, 0.0),
        "boot_f": (BODY, 15, None, (42, 30), "shin_f", (47, 308), 4, 0.0),
        "thigh_n": (BODY, 7, None, (35, 52), "hips", (95, 100), 12, 0.0),
        "shin_n": (BODY, 8, None, (47, 45), "thigh_n", (75, 250), 11, 0.0),
        "boot_n": (BODY, 14, None, (42, 30), "shin_n", (47, 308), 10, 0.0),
        "torso": (BODY, 1, None, (85, 262), "hips", (95, 30), 30, 0.0),
        # far arm (behind the torso) ... near arm (in front)
        "sleeve_f": (BODY, 5, (14, 0, 273, 117), (14, 58), "torso", (110, 95), 8, 1.5708),
        "forearm_f": (BODY, 6, (0, 0, 238, 102), (28, 51), "sleeve_f", (248, 56), 7, 0.0),
        "sleeve_n": (BODY, 3, (14, 0, 273, 117), (14, 58), "torso", (148, 95), 50, 1.5708),
        "forearm_n": (BODY, 4, (0, 0, 238, 102), (28, 51), "sleeve_n", (248, 56), 51, 0.0),
        "bag": (BODY, 11, None, (100, 14), "torso", (88, 205), 52, 0.0),
        "hourglass": (BODY, 13, None, (34, 6), "torso", (110, 60), 34, 0.0),
        "head": (HEAD, 0, None, (130, 322), "torso", (62, 10), 40, 0.0),
        "hair_back": (HEAD, 1, None, (150, 160), "head", (118, 130), 38, 0.0),
        "hair_front": (HEAD, 2, None, (150, 110), "head", (140, 60), 46, 0.0),
        "scarf_knot": (SCARF, 0, None, (170, 90), "torso", (70, 20), 36, 0.0),
        "scarf_1": (SCARF, 1, (0, 0, 330, 196), (6, 100), "torso", (50, 22), 16, 1.5708),
        "scarf_2": (SCARF, 1, (322, 0, 600, 196), (6, 100), "scarf_1", (322, 100), 16, 0.0),
        "scarf_3": (SCARF, 1, (592, 0, 890, 196), (6, 100), "scarf_2", (270, 100), 16, 0.0),
        "scarf_4": (SCARF, 1, (882, 0, 1263, 196), (6, 100), "scarf_3", (290, 100), 16, 0.0),
    },
    "variants": {
        "eye": {"variants": {"open": H(HEAD, 3, "center"), "half": H(HEAD, 4, "center"), "closed": H(HEAD, 5, "center"),
                             "wide": H(HEAD, 6, "center"), "happy": H(HEAD, 7, "center")},
                "parent": "head", "at": (213, 146), "z": 41},
        "mouth": {"variants": {"smile": H(HEAD, 9, "center"), "grin": H(HEAD, 10, "center"), "oh": H(HEAD, 11, "center"),
                               "shout": H(HEAD, 12, "center"), "firm": H(HEAD, 13, "center")},
                  "parent": "head", "at": (193, 284), "z": 41},
        "hand_n": {"variants": {"relaxed": H(HANDS, 1), "fist": H(HANDS, 2), "fist_tight": H(HANDS, 3), "point": H(HANDS, 4),
                                "palm": H(HANDS, 0), "vine": H(HANDS, 5), "bow": H(HANDS, 6), "string": H(HANDS, 7),
                                "spread": H(HANDS, 8), "ledge": H(HANDS, 9)},
                   "parent": "forearm_n", "at": (234, 50), "z": 53, "rest": 0.0},
        "hand_f": {"variants": {"relaxed": H(HANDS, 1), "fist": H(HANDS, 2), "fist_tight": H(HANDS, 3), "point": H(HANDS, 4),
                                "palm": H(HANDS, 0), "vine": H(HANDS, 5), "bow": H(HANDS, 6), "string": H(HANDS, 7),
                                "spread": H(HANDS, 8), "ledge": H(HANDS, 9)},
                   "parent": "forearm_f", "at": (234, 50), "z": 9, "rest": 0.0, "tint": FAR},
    },
}
# variant parts are listed in `parts` order-independent: merged here
for k, v in ARSAM["variants"].items():
    ARSAM["parts"][k] = v

if __name__ == "__main__":
    B.build("arsam", ARSAM)
