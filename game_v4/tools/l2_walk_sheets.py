"""The every-400px pictures of the level-2 parts (tests/l2_walk_shots.gd) as contact sheets in
docs/screens/baseline/review_l2/walk_<part>_<n>.jpg.   python tools/l2_walk_sheets.py <dir of the pngs>"""
import glob
import os
import sys

from PIL import Image, ImageDraw

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "docs", "screens", "baseline", "review_l2")
for part in ("a", "b"):
    shots = sorted(glob.glob(os.path.join(sys.argv[1], part + "_*.png")))
    for n in range(0, len(shots), 8):
        sheet = Image.new("RGB", (1280, ((len(shots[n:n + 8]) + 1) // 2) * 382), (12, 12, 16))
        for i, p in enumerate(shots[n:n + 8]):
            x, y = (i % 2) * 640, (i // 2) * 382
            sheet.paste(Image.open(p).convert("RGB").resize((640, 360)), (x, y + 22))
            ImageDraw.Draw(sheet).text((x + 8, y + 5), "l2_%s x=%d" % (part, int(os.path.basename(p)[2:7])), fill=(255, 220, 140))
        sheet.save(os.path.join(OUT, "walk_%s_%d.jpg" % (part, n // 8 + 1)), quality=82)
    print(part, len(shots))
