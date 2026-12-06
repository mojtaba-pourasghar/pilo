#!/usr/bin/env python3
"""TASK_22: slices every processed sheet (art_proc/ch01/...) in reading order and writes a numbered contact sheet
(docs/screens/task22/slices/<name>.jpg) so each piece can be named; the piece list (index, x, y, w, h) goes to
docs/screens/task22/slices/<name>.txt. Usage: python3 game_v4/tools/intake_sheets.py [name ...]"""
import os, sys, glob
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import slice_sheet
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "docs", "screens", "task22", "slices"); os.makedirs(OUT, exist_ok=True)
SHEETS = ["characters/fox_s1_parts_v2", "characters/fox_s1_eyes_charm_v1", "characters/fox_s2_parts_v1", "characters/fox_s2_eyes_charm_v1",
          "characters/fox_s3_parts_v1", "characters/fox_s2_head_v2", "characters/fox_s3_head_v2", "characters/fox_s3_eyes_tail_crown_v1", "fx/fox_fx_v1", "items/fox_egg_v1",
          "characters/verdlin_side_v2", "enemies/antlerion_side_v2", "enemies/en01_murkling_side_v2", "enemies/en02_barkshield_side_v2",
          "enemies/en03_murkangler_side_v2", "enemies/en04_stiltmurk_side_v3", "enemies/en05_murkmoth_side_v2", "enemies/en06_spinroot_side_v2",
          "enemies/en07_stumpguard_side_v2", "ui/pickups_v4", "items/setpiece_waterfall_v1", "items/setpiece_waterfall_side_v1",
          "items/setpiece_rootcave_v1", "items/setpiece_giant_tree_v1", "items/setpiece_mushroom_valley_v1", "items/setpiece_hidden_garden_v1",
          "items/setpiece_guardian_lair_side_v1", "fx/ambient_creatures_v1", "fx/weather_hazards_v1", "fx/weather_hazards_b_v1"]


DIL = {"enemies/en07_stumpguard_side_v2": 1, "enemies/en06_spinroot_side_v2": 1, "enemies/antlerion_side_v2": 1}


def run(sheet, dil=None, minarea=300):
    dil = dil or DIL.get(sheet, 4)
    name = sheet.replace("/", "_")
    tmp = os.path.join("/tmp", "intake_" + name)
    res = slice_sheet.run(os.path.join(ROOT, "art_proc", "ch01", sheet + ".png"), tmp, dil, minarea)
    with open(os.path.join(OUT, name + ".txt"), "w") as f:
        for r in res:
            f.write("%s x=%d y=%d size=%s\n" % r)
    src = Image.open(os.path.join(ROOT, "art_proc", "ch01", sheet + ".png")).convert("RGBA")
    bg = Image.new("RGBA", src.size, (96, 120, 140, 255)); bg.alpha_composite(src)
    d = ImageDraw.Draw(bg)
    for i, (fn, x, y, (w, h)) in enumerate(res):
        d.rectangle([x, y, x + w, y + h], outline=(255, 60, 60, 255), width=2)
        d.text((x + 3, y + 2), str(i), fill=(255, 255, 0, 255))
    bg.convert("RGB").save(os.path.join(OUT, name + ".jpg"), quality=82)
    return len(res)


if __name__ == "__main__":
    for s in (sys.argv[1:] or SHEETS):
        print(s, run(s))
