#!/usr/bin/env python3
"""TASK_26 art pass: white-background sheets of art_in/ch01/items (+ hero_hurt, portrait, full-side enemies) -> transparent pieces.
  python3 tools/cut_art_pass.py [sheet ...]  ->  art/art_pass/<sheet>/pNN.png (reading order) + <sheet>.json + _index_<sheet>.png (numbered)"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import white_to_alpha

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.join(HERE, "..", "..")
OUT = os.path.join(HERE, "..", "art", "art_pass")
IT = "art_in/ch01/items/%s_v1.png"
SHEETS = {n: IT % n for n in ["water_props", "fox_ledge", "glyph_markers", "guardian_door", "pollen_mud", "moving_root", "sapling_bridge",
                                "petal_wind_hollow", "thorn_pit", "bell_mushroom_glyphs", "giant_mushroom_seed"]}
SHEETS["hero_hurt"] = "art_in/ch01/characters/hero_hurt_v1.png"
SHEETS["antlerion"] = "art_in/ch01/enemies/antlerion_full_side_v1.png"
SHEETS["verdlin"] = "art_in/ch01/characters/verdlin_full_side_v1.png"
SHEETS["murkmoth"] = "art_in/ch01/enemies/en05_murkmoth_full_side_v1.png"
SHEETS["fox_portrait"] = "art_in/ui_v4/companion_portrait_fox_v1.png"


def cut(name, rel, dil=6, minarea=400):
    if name == "hero_hurt": dil = 30
    tmp = os.path.join("/tmp", name + "_a.png")
    white_to_alpha.run(os.path.join(REPO, rel), tmp, 238, 100000)
    im = Image.open(tmp).convert("RGBA")
    a = np.asarray(im)[..., 3] > 24
    lab, _ = ndi.label(ndi.binary_dilation(a, iterations=dil))
    boxes = []
    for i, sl in enumerate(ndi.find_objects(lab)):
        if sl is None or (a[sl] & (lab[sl] == i + 1)).sum() < minarea:
            continue
        boxes.append([sl[1].start, sl[0].start, sl[1].stop, sl[0].stop])
    boxes = [b for b in boxes if not any(o is not b and o[0] <= b[0] and o[1] <= b[1] and o[2] >= b[2] and o[3] >= b[3] for o in boxes)]   # drop specks inside a bigger piece
    boxes.sort(key=lambda b: (b[1] + b[3]) / 2)
    rows, cur = [], []
    for b in boxes:
        cy = (b[1] + b[3]) / 2
        if cur and cy - np.mean([(c[1] + c[3]) / 2 for c in cur]) > max(25, 0.4 * np.mean([c[3] - c[1] for c in cur])):
            rows.append(cur); cur = []
        cur.append(b)
    if cur: rows.append(cur)
    d = os.path.join(OUT, name); os.makedirs(d, exist_ok=True)
    for f in os.listdir(d): os.remove(os.path.join(d, f))
    pieces = []
    arr = np.asarray(im)
    for row in rows:
        for b in sorted(row, key=lambda b: b[0]):
            x0, y0, x1, y1 = max(0, b[0] - 2), max(0, b[1] - 2), min(im.width, b[2] + 2), min(im.height, b[3] + 2)
            # keep only this component's pixels (neighbours in the box are cleared)
            m = np.zeros(a.shape, bool); m[y0:y1, x0:x1] = True
            sub = arr.copy(); sub[~m] = 0
            fn = "p%02d.png" % len(pieces)
            Image.fromarray(sub[y0:y1, x0:x1]).save(os.path.join(d, fn))
            pieces.append({"file": fn, "box": [x0, y0, x1, y1]})
    json.dump({"sheet": name, "src": rel, "pieces": pieces}, open(os.path.join(d, name + ".json"), "w"), indent=1)
    idx = Image.new("RGBA", im.size, (70, 80, 100, 255)); idx.alpha_composite(im)
    dr = ImageDraw.Draw(idx)
    for k, p in enumerate(pieces):
        b = p["box"]
        dr.rectangle(b, outline=(255, 220, 0), width=2)
        dr.rectangle([b[0], b[1], b[0] + 28, b[1] + 18], fill=(0, 0, 0)); dr.text((b[0] + 3, b[1] + 3), str(k), fill=(255, 255, 0))
    idx.convert("RGB").save(os.path.join(OUT, "_index_%s.png" % name))
    print(name, len(pieces), [len(r) for r in rows])


# semantic names (the pieces' reading-order numbers in each sheet) -> art/art_pass/<name>.png, loaded as Props.tex("art_pass/<name>")
NAMES = {
    "water_props": ["water_curtain", "water_splash", "wetrock", "water_current", "drip", "amber_drop"],
    "fox_ledge": {0: "ledge_dim", 1: "ledge_lit", 7: "ledge_light"},
    "glyph_markers": ["glyph_off_0", "glyph_off_1", "glyph_off_2", "glyph_lit_0", "glyph_lit_1", "glyph_lit_2", "glyph_bad_0", "glyph_bad_1", "glyph_bad_2"],
    "guardian_door": ["door_closed", "door_opening", "door_open"],
    "pollen_mud": {0: "pollen_cloud", 1: "pollen_swirl", 3: "mud_a", 4: "mud_b"},
    "moving_root": {2: "root_ok", 3: "root_lash", 0: "root_in"},
    "sapling_bridge": {0: "sap_0", 1: "sap_1", 2: "sap_2", 3: "sap_3", 4: "sap_branch", 8: "leaf_plat", 9: "leaf_shake", 10: "leaf_pile"},
    "petal_wind_hollow": {3: "petal_wind", 4: "hollow_trunk"},
    "thorn_pit": ["thorn_s", "thorn_sign", "thorn_m", "thorn_l"],
    "bell_mushroom_glyphs": ["bell_off", "bell_lit", "bell_bad", "mushmark_off", "mushmark_lit", "mushmark_bad"],
    "giant_mushroom_seed": ["cap_red", "cap_blue", "cap_purple", "nest", "soil", "seed", "sprout", "sapling_big"],
}


def export_names():
    import shutil
    d = os.path.join(OUT, "named")
    os.makedirs(d, exist_ok=True)
    for sheet, m in NAMES.items():
        items = m.items() if isinstance(m, dict) else enumerate(m)
        for i, nm in items:
            shutil.copy(os.path.join(OUT, sheet, "p%02d.png" % i), os.path.join(d, nm + ".png"))


def extras():
    """hero_hurt (4 frames by column), the three full-side creatures (named), the fox's round face (the companion button portrait)."""
    from PIL import ImageFilter
    d = os.path.join(OUT, "named")
    def alpha(rel, big):
        white_to_alpha.run(os.path.join(REPO, rel), "/tmp/_x.png", 238, big)
        return Image.open("/tmp/_x.png").convert("RGBA")
    im = alpha(SHEETS["hero_hurt"], 100000)
    cuts = [0, 300, 640, 945, 1264]
    for k in range(4):
        c = im.crop((cuts[k], 150, cuts[k + 1], 1000)); c.crop(c.getbbox()).save(os.path.join(d, "hurt_%d.png" % k))
    for n, big in (("antlerion", 3000), ("verdlin", 3000), ("murkmoth", 100000)):
        c = alpha(SHEETS[n], big); c.crop(c.getbbox()).save(os.path.join(d, n + ".png"))
    c = alpha(SHEETS["fox_portrait"], 100000); c = c.crop(c.getbbox())
    cx, cy, r = 610, 440, 400
    m = Image.new("L", c.size, 0); ImageDraw.Draw(m).ellipse((cx - r, cy - r, cx + r, cy + r), fill=255); m = m.filter(ImageFilter.GaussianBlur(3))
    out = c.crop((cx - r, cy - r, cx + r, cy + r)); bg = Image.new("RGBA", out.size, (60, 50, 40, 255)); bg.alpha_composite(out)
    bg.putalpha(m.crop((cx - r, cy - r, cx + r, cy + r))); bg.save(os.path.join(d, "fox_face.png"))


if __name__ == "__main__":
    for n in (sys.argv[1:] or SHEETS):
        cut(n, SHEETS[n])
    export_names()
    extras()
