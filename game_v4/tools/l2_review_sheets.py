#!/usr/bin/env python3
"""Q129: the jpgs of docs/screens/baseline/review_l2 from the PNGs of tests/l2_review_shots.gd.
   python tools/l2_review_sheets.py <png dir>"""
import os
import sys
import glob
from PIL import Image, ImageDraw

SRC = sys.argv[1]
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "docs", "screens", "baseline", "review_l2")
os.makedirs(OUT, exist_ok=True)
for old in glob.glob(os.path.join(OUT, "*.jpg")):
    os.remove(old)

# row 2: full-size frames
for f in sorted(glob.glob(os.path.join(SRC, "row02_*.png"))):
    Image.open(f).convert("RGB").save(os.path.join(OUT, os.path.basename(f)[:-4] + ".jpg"), quality=88)


def sheet(name, pattern, per_sheet=8):
    files = sorted(glob.glob(os.path.join(SRC, pattern)))
    for s in range(0, len(files), per_sheet):
        part = files[s:s + per_sheet]
        w, h = 640, 360
        im = Image.new("RGB", (w * 2, (h + 22) * ((len(part) + 1) // 2)), (10, 10, 14))
        d = ImageDraw.Draw(im)
        for i, f in enumerate(part):
            x, y = (i % 2) * w, (i // 2) * (h + 22)
            im.paste(Image.open(f).convert("RGB").resize((w, h), Image.LANCZOS), (x, y + 22))
            d.text((x + 8, y + 5), os.path.basename(f)[:-4], fill=(255, 230, 130))
        more = "" if len(files) <= per_sheet else "_%d" % (s // per_sheet + 1)
        im.save(os.path.join(OUT, name + more + ".jpg"), quality=86)


for p in "ab":
    sheet("row15_hints_l2" + p, "row15_%s_*.png" % p)
    sheet("row17_interface_l2" + p, "row17_%s_*.png" % p)
sheet("row18_loading_and_preparation", "row18_[ab]_*.png")
sheet("row18_story_cards", "row18_cards_*.png")
print("\n".join(sorted(os.listdir(OUT))))
