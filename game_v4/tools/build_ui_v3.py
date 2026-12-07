#!/usr/bin/env python3
"""TASK_27 rows 1 and 3: the pictures of the new menu and of the story reel -> art/ui/v3.
  * menu_bg: the clock-tree side of art_in/ch01/ui/menu_main_v1.png (the part without its standing figure)
  * figure_menu / figure_story_1..6: the painted figures of menu_key_art_v3 / story_0x_v3, their white paper removed
  * btn_*: the glossy buttons of the owner's earlier menu design (art/ui/g3/menu_main_bg.png), cut out one by one
  python tools/build_ui_v3.py"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as ndi

G = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
IN = os.path.join(G, "..", "art_in", "ch01", "ui")
OUT = os.path.join(G, "art", "ui", "v3")


def save(im, name, quality=None):
    if quality:
        im.convert("RGB").save(os.path.join(OUT, name + ".jpg"), quality=quality)
    else:
        im.save(os.path.join(OUT, name + ".png"))
    print(name, im.size)


def paper_off(path):
    """white paper joined to the border (and big white pockets) -> transparent, a soft clean edge; cropped to what is left."""
    a = np.array(Image.open(path).convert("RGB")).astype(float)
    white = a.min(-1) >= 247
    lab, n = ndi.label(white)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    size = ndi.sum(white, lab, np.arange(1, n + 1))
    bg = np.isin(lab, list(edge | set((np.nonzero(size > 600)[0] + 1).tolist())))
    ring = ndi.binary_dilation(bg, iterations=3) & ~bg
    soft = np.clip((252.0 - a.min(-1)) / 45.0, 0.0, 1.0)
    alpha = np.where(bg, 0.0, np.where(ring, soft, 1.0))
    inner = ndi.binary_erosion(~bg, iterations=4)
    idx = ndi.distance_transform_edt(~inner, return_distances=False, return_indices=True)
    rgb = np.where(ring[..., None], a[idx[0], idx[1]], a)
    for _ in range(3):                              # paper left between hair strands: pale pixels still on the outline
        solid = alpha > 0.06
        outline = solid & ~ndi.binary_erosion(solid, iterations=2)
        alpha = np.where(outline & (rgb.min(-1) >= 225), 0.0, alpha)
    im = Image.fromarray(np.dstack([rgb, alpha * 255]).clip(0, 255).astype("uint8"), "RGBA")
    return im.crop(Image.fromarray((alpha > 0.1).astype("uint8") * 255).getbbox())


def shaped(src, box, radius):
    """a button cut with a smooth rounded outline."""
    im = src.crop(box).convert("RGBA")
    k = 4
    m = Image.new("L", (im.width * k, im.height * k), 0)
    ImageDraw.Draw(m).rounded_rectangle([2 * k, 2 * k, (im.width - 2) * k, (im.height - 2) * k], radius=radius * k, fill=255)
    im.putalpha(m.resize(im.size, Image.LANCZOS))
    return im


def icon(src, box):
    """an icon standing on the navy panel: the navy joined to the crop's border goes."""
    a = np.array(src.crop(box).convert("RGB")).astype(float)
    navy = (a[..., 0] < 62) & (a[..., 1] < 78) & (a[..., 2] < 150) & (a[..., 2] > a[..., 0] + 22)
    lab, _ = ndi.label(navy)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    solid = ~np.isin(lab, list(edge))
    solid = ndi.binary_opening(solid, iterations=2)
    lab2, n = ndi.label(solid)
    big = 1 + int(np.argmax(ndi.sum(solid, lab2, np.arange(1, n + 1))))
    m = Image.fromarray((lab2 == big).astype("uint8") * 255).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
    im = Image.fromarray(a.astype("uint8")).convert("RGBA")
    im.putalpha(m)
    return im.crop(m.getbbox())


def result_screen():
    """row 19: the panel, stars and buttons of the approved result design (art/ui/g1/result_bg.png) on the painted clearing of
    result_bg_v3 instead of the palace; every part stays at its own place."""
    d = Image.open(os.path.join(G, "art", "ui", "g1", "result_bg.png")).convert("RGB")
    bg = Image.open(os.path.join(IN, "result_bg_v3.png")).convert("RGB").resize(d.size, Image.LANCZOS)
    k = 3
    m = Image.new("L", (d.width * k, d.height * k), 0)
    q = ImageDraw.Draw(m)
    def rr(box, r):
        q.rounded_rectangle([v * k for v in box], radius=r * k, fill=255)
    def poly(pts):
        q.polygon([(x * k, y * k) for x, y in pts], fill=255)
    rr((466, 196, 1210, 766), 46)
    poly([(556, 215), (566, 168), (590, 140), (640, 108), (684, 82), (742, 78), (800, 48), (822, 22), (840, 10), (858, 22), (880, 48),
          (936, 76), (990, 80), (1036, 100), (1082, 136), (1110, 170), (1120, 215)])
    for cx, cy, r in [(688, 166, 70), (837, 120, 80), (985, 162, 70)]:
        q.ellipse([(cx - r) * k, (cy - r) * k, (cx + r) * k, (cy + r) * k], fill=255)
    for x0, x1 in [(533, 818), (858, 1142)]:
        rr((x0 + 24, 783, x1 - 22, 909), 62)
        rr((x0, 826, x1, 868), 18)
    m = m.resize(d.size, Image.LANCZOS)
    # slivers of the old palace sky caught inside the arch outline (violet/pink, unlike gold and navy) are cut away
    a = np.array(d).astype(int)
    sky = (a[..., 2] > 105) & (a[..., 0] > 75) & (a[..., 2] > a[..., 1] + 25) & (a[..., 0] > a[..., 1] + 8)
    sky[240:] = False
    sky = ndi.binary_dilation(sky, iterations=1)
    m = Image.fromarray(np.where(sky, 0, np.array(m)).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7))
    shadow = Image.new("L", d.size, 0)
    shadow.paste(m, (0, 12))
    shadow = shadow.filter(ImageFilter.GaussianBlur(16)).point(lambda v: int(v * 0.5))
    out = Image.composite(Image.new("RGB", d.size, (20, 12, 4)), bg, shadow)
    save(Image.composite(d, out, m), "result_bg", quality=93)
    # the middle star NOT earned: the painted star itself with a grey face inside its gold rim (like the third one)
    box = (760, 40, 920, 180)
    inner = [(839, 48.4), (860, 89), (905, 97.6), (880, 132), (880, 174), (840, 158), (797, 175), (799.6, 132), (773, 99), (819, 89)]
    m2 = Image.new("L", ((box[2] - box[0]) * 4, (box[3] - box[1]) * 4), 0)
    ImageDraw.Draw(m2).polygon([((x - box[0]) * 4, (y - box[1]) * 4) for x, y in inner], fill=255)
    m2 = m2.resize((box[2] - box[0], box[3] - box[1]), Image.LANCZOS)
    lum = d.crop(box).convert("L")
    face = Image.merge("RGB", [lum.point(lambda v, k=k: max(0, min(255, int((v - 200) * 1.2 * k + 140 * k)))) for k in (0.97, 0.97, 1.07)])
    face.putalpha(m2)
    save(face, "result_star_mid_off")


def main():
    os.makedirs(OUT, exist_ok=True)
    key = Image.open(os.path.join(IN, "menu_main_v1.png")).convert("RGB")
    save(key.crop((580, 190, 1680, 808)).resize((1680, 944), Image.LANCZOS), "menu_bg", quality=92)
    save(paper_off(os.path.join(IN, "menu_key_art_v3.png")), "figure_menu")
    for i in range(1, 7):
        save(paper_off(os.path.join(IN, "story_0%d_v3.png" % i)), "figure_story_%d" % i)
    d = Image.open(os.path.join(G, "art", "ui", "g3", "menu_main_bg.png"))
    save(shaped(d, (635, 258, 1049, 424), 82), "btn_play")
    save(shaped(d, (635, 456, 1049, 622), 82), "btn_crown")
    save(shaped(d, (436, 27, 1212, 140), 56), "bar")
    for n, x in [("friends", 593), ("trophy", 838), ("gear", 1083)]:
        save(shaped(d, (x - 81, 748 - 81, x + 81, 748 + 81), 79), "btn_" + n)
    for n, box in [("chest", (400, 262, 602, 434)), ("scroll", (400, 454, 602, 622)), ("castle", (1072, 226, 1282, 434)),
                   ("fountain", (1072, 450, 1282, 634))]:
        save(icon(d, box), "btn_" + n)
    result_screen()


if __name__ == "__main__":
    main()
