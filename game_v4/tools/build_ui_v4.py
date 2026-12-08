#!/usr/bin/env python3
"""TASK_29: cuts the owner's «Clockwork Forest» interface art (art_in/ch01/ui_v4) into art/ui/v4.
  magenta sheets (menu_layers, buttons, icons, frames, level_card): keyed, edge spill removed, one file per grid cell;
  menu_fx (on black): kept as is, drawn ADDITIVE by the game;
  guide_v4 (on white): white joined to the border, and the white inside the highlight ring and the speech bubble, removed;
  full paintings (menu_sky, map_bg, hero_bg, story_0x): jpg at the design size 1680x944.
  python tools/build_ui_v4.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
IN = os.path.join(ROOT, "..", "art_in", "ch01", "ui_v4")
OUT = os.path.join(ROOT, "art", "ui", "v4")

SHEETS = {
    "menu_layers_v4": (4, 4, ["cloud_a", "cloud_b", "cloud_c", "isle_a", "isle_b", "isle_c", "fall_a", "fall_b",
                              "tree", "clock", "hand_h", "hand_m", "grass", "fern", "mush", "ivy"]),
    "buttons_v4": (4, 3, ["b_pill_xl", "b_pill_l", "b_pill_m", "b_pill_s", "b_green", "b_blue", "b_purple", "b_teal",
                          "b_orange", "b_red", "plate_s", "plate_wide"]),
    "icons_v4": (5, 4, ["i_play", "i_crown", "i_chest", "i_chest_open", "i_scroll", "i_hero", "i_paw", "i_friends", "i_trophy",
                        "i_gear", "i_coin", "i_gem", "i_heart", "i_star", "i_lock", "i_key", "i_dew", "i_egg", "i_hammer", "i_bow"]),
    "frames_v4": (3, 3, ["f_wide", "f_arch", "f_square", "f_ribbon", "f_bar", "f_bar_fill", "f_close", "f_tabs", "f_hex"]),
    "level_card_v4": (3, 3, ["c_scroll", "medal_old", "medal_new", "c_stars", "c_star", "c_chip", "goal_egg", "goal_pilo", "goal_run"]),
}
GUIDE = ["g_hand_right", "g_hand_tap", "g_hand_up", "g_arrow_right", "g_arrow_up", "g_ring", "g_bubble", "g_stick_base",
         "g_stick_knob", "g_swipe", "g_hold", "g_check"]
## frames whose empty middle gets a filling: (r, g, b, a)
FILL = {"f_wide": (18, 30, 56, 228), "f_arch": (18, 30, 56, 228), "f_square": (18, 30, 56, 228), "f_hex": (18, 30, 56, 228),
        "f_ribbon": (46, 92, 32, 255), "f_bar": (20, 24, 40, 220), "c_scroll": (247, 232, 190, 255), "c_chip": (18, 30, 56, 228)}


def save(im, name, quality=None):
    path = os.path.join(OUT, name + (".jpg" if quality else ".png"))
    if quality:
        im.convert("RGB").save(path, quality=quality)
    else:
        im.save(path)
    print(name, im.size)


def key_magenta(path):
    a = np.array(Image.open(path).convert("RGB")).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = np.minimum(r, b) - g                                    # how magenta
    bg = (m > 150) & (r > 170) & (b > 170)
    near = ndi.binary_dilation(bg, iterations=3)
    alpha = np.where(bg, 0.0, 1.0)
    edge = near & ~bg
    alpha = np.where(edge, np.clip(1.0 - (m - 40.0) / 150.0, 0.0, 1.0), alpha)
    spill = np.where(edge, np.clip(m, 0, None), 0.0)           # take the magenta out of the soft rim
    r2 = r - spill * 0.85
    b2 = b - spill * 0.95
    out = np.dstack([r2, g, b2, alpha * 255.0])
    return np.clip(out, 0, 255).astype(np.uint8)


def cells(rgba, cols, rows):
    """pieces by grid cell: every connected blob goes to the cell its centre lies in"""
    h, w = rgba.shape[:2]
    solid = rgba[..., 3] > 24
    lab, n = ndi.label(ndi.binary_dilation(solid, iterations=2))
    lab = lab * solid
    boxes = {}
    objs = ndi.find_objects(lab)
    for i, sl in enumerate(objs):
        if sl is None or (lab[sl] == i + 1).sum() < 12:
            continue
        cy = (sl[0].start + sl[0].stop) / 2.0
        cx = (sl[1].start + sl[1].stop) / 2.0
        k = min(int(cy / h * rows), rows - 1) * cols + min(int(cx / w * cols), cols - 1)
        boxes.setdefault(k, []).append(i + 1)
    for k in range(cols * rows):
        ids = boxes.get(k, [])
        keep = np.isin(lab, ids)
        keep = ndi.binary_dilation(keep, iterations=2) & (rgba[..., 3] > 0)
        ys, xs = np.nonzero(keep)
        piece = rgba.copy()
        piece[..., 3] = np.where(keep, rgba[..., 3], 0)
        yield k, Image.fromarray(piece[ys.min():ys.max() + 1, xs.min():xs.max() + 1])


def fill_hole(im, colour):
    """the empty middle of a frame (transparent, not joined to the outside) gets a filling under the painted rim"""
    a = np.array(im)
    clear = a[..., 3] < 128
    lab, n = ndi.label(clear)
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]])))
    hole = np.zeros(clear.shape, bool)
    for i in range(1, n + 1):
        if i not in border and (lab == i).sum() > 800:
            hole |= lab == i
    if not hole.any():
        return im
    under = ndi.binary_dilation(hole, iterations=3)
    base = np.zeros_like(a)
    base[under] = colour
    if colour[3] >= 200:                                      # a little light from above
        ys = np.nonzero(under)[0]
        k = np.clip((np.arange(a.shape[0]) - ys.min()) / max(1, ys.max() - ys.min()), 0, 1)[:, None]
        base[..., :3] = np.clip(base[..., :3] * (1.12 - 0.24 * k[..., None]), 0, 255) * under[..., None]
    out = Image.alpha_composite(Image.fromarray(base.astype(np.uint8)), im)
    return out


def guide():
    a = np.array(Image.open(os.path.join(IN, "guide_v4.png")).convert("RGB")).astype(float)
    h, w = a.shape[:2]
    white = a.min(-1) >= 236
    lab, n = ndi.label(white)
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bg = np.isin(lab, list(border))
    # the white inside the highlight ring (cell 6) and the speech bubble (cell 7): big enclosed areas of those cells
    for i in range(1, n + 1):
        if i in border:
            continue
        m = lab == i
        if m.sum() < 6000:
            continue
        ys, xs = np.nonzero(m)
        cell = int(ys.mean() / h * 3) * 4 + int(xs.mean() / w * 4)
        if cell in (5, 6):
            bg |= m
    near = ndi.binary_dilation(bg, iterations=2) & ~bg
    soft = np.clip((250.0 - a.min(-1)) / 60.0, 0.0, 1.0)      # the rim: the whiter, the thinner
    alpha = np.where(bg, 0.0, np.where(near, soft, 1.0))
    # un-mix the white from the rim
    k = np.clip(alpha, 0.25, 1.0)[..., None]
    rgb = np.where(near[..., None], np.clip((a - 255.0 * (1 - k)) / k, 0, 255), a)
    rgba = np.dstack([rgb, alpha * 255.0]).astype(np.uint8)
    for k_, piece in cells(rgba, 4, 3):
        if GUIDE[k_] == "g_swipe":                              # the pale speed lines beside the arrows read as white scraps
            piece = piece.crop((int(piece.width * 0.14), 0, int(piece.width * 0.68), piece.height))
        if GUIDE[k_] == "g_bubble":                             # words need a ground: the empty middle gets parchment
            piece = fill_hole(piece, (247, 232, 190, 255))
        save(piece, GUIDE[k_])


## GAP (docs/art_gaps.md): the kit has no speaker / music / vibration / again / flag / home pictures. Until it does, the inner disc
## of those buttons is lifted from the earlier settings design (only the glyph's disc, none of its frame or background).
GLYPHS = {"gl_sound": (554, 285, 36), "gl_music": (554, 401, 36), "gl_vibe": (554, 518, 36),
          "gl_restart": (743, 693, 53), "gl_goal": (934, 693, 53), "gl_home": (1127, 693, 53)}


def glyphs():
    d = Image.open(os.path.join(ROOT, "art", "ui", "g2", "pause_settings_bg.png")).convert("RGB")
    k = d.width / 1680.0
    for name, (x, y, r) in GLYPHS.items():
        c = d.crop((int((x - r) * k), int((y - r) * k), int((x + r) * k), int((y + r) * k)))
        yy, xx = np.mgrid[0:c.height, 0:c.width]
        dist = np.hypot(xx - (c.width - 1) / 2.0, yy - (c.height - 1) / 2.0)
        alpha = np.clip((min(c.size) / 2.0 - dist) / 3.0, 0, 1) * 255
        c = c.convert("RGBA")
        c.putalpha(Image.fromarray(alpha.astype(np.uint8)))
        save(c, name)


def main():
    os.makedirs(OUT, exist_ok=True)
    for sheet, (cols, rows, names) in SHEETS.items():
        for k, piece in cells(key_magenta(os.path.join(IN, sheet + ".png")), cols, rows):
            name = names[k]
            if name in FILL:
                piece = fill_hole(piece, FILL[name])
            if name in ("goal_egg", "i_chest_open"):           # a painted glow had mixed with the magenta behind it
                a = np.array(piece).astype(float)
                m = np.clip(np.minimum(a[..., 0], a[..., 2] + 60.0) - a[..., 1] - 55.0, 0, None) * (a[..., 2] > a[..., 1] + 10)
                a[..., 0] -= m * 0.7
                a[..., 2] -= m
                piece = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
            save(piece, name)
    fx = Image.open(os.path.join(IN, "menu_fx_v4.png")).convert("RGB")
    s = fx.width / 1264.0
    boxes = {"ray_a": (30, 30, 345, 385), "ray_b": (352, 40, 622, 390), "ray_c": (628, 40, 908, 390), "ray_d": (895, 30, 1240, 390),
             "fly_a": (50, 410, 225, 570), "fly_b": (305, 440, 405, 560), "fly_c": (485, 470, 595, 550), "fly_d": (680, 430, 790, 555),
             "dust_a": (65, 645, 170, 740), "dust_b": (290, 645, 380, 735), "dust_c": (680, 640, 780, 745),
             "leaf_a": (110, 790, 300, 940), "leaf_b": (425, 810, 530, 950), "leaf_c": (700, 825, 865, 925), "leaf_d": (1000, 815, 1125, 955),
             "orb": (65, 975, 300, 1215), "spark_a": (385, 1015, 535, 1180), "spark_b": (800, 1015, 975, 1190)}
    for n, bx in boxes.items():
        c = np.array(fx.crop(tuple(int(v * s) for v in bx))).astype(float)
        c = np.clip((c - 6.0) * 1.03, 0, 255)                  # true black = nothing added
        im = Image.fromarray(c.astype(np.uint8))
        save(im, n)
    guide()
    glyphs()
    for src, dst in [("menu_sky_v4", "menu_sky"), ("map_bg_v4", "map_bg"), ("hero_bg_v4", "hero_bg")] \
            + [("story_0%d_v4" % i, "story_%d" % i) for i in range(1, 7)]:
        save(Image.open(os.path.join(IN, src + ".png")).convert("RGB").resize((1680, 944), Image.LANCZOS), dst, quality=90)


if __name__ == "__main__":
    main()
