#!/usr/bin/env python3
"""TASK_46: the jpgs of docs/screens/baseline/review_l3a from the PNGs of tests/l3a_walk_shots.gd (one every 400 px + places).
   python tools/l3a_review_sheets.py <png dir> [review_l3b]   (the folder name; default review_l3a)"""
import glob
import os
import sys
from PIL import Image, ImageDraw

SRC = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "docs", "screens", "baseline", sys.argv[2] if len(sys.argv) > 2 else "review_l3a")
os.makedirs(OUT, exist_ok=True)
for old in glob.glob(os.path.join(OUT, "*.jpg")):
    os.remove(old)
files = sorted(glob.glob(os.path.join(SRC, "*.png")))
for f in files:                                 # each photo at 960x540 (the walk every 400 px and the places)
    Image.open(f).convert("RGB").resize((960, 540), Image.LANCZOS).save(os.path.join(OUT, os.path.basename(f)[:-4] + ".jpg"), quality=82)
walk = [f for f in files if not os.path.basename(f).startswith("place_")]     # (L4-A: the bands s1_ / floor_ / deep_ / up_ / lane_)
w, h, cols = 400, 225, 4                        # one contact sheet of the whole walk
rows = (len(walk) + cols - 1) // cols
sheet = Image.new("RGB", (w * cols, (h + 20) * rows), (10, 10, 14))
d = ImageDraw.Draw(sheet)
for i, f in enumerate(walk):
    x, y = (i % cols) * w, (i // cols) * (h + 20)
    sheet.paste(Image.open(f).convert("RGB").resize((w, h), Image.LANCZOS), (x, y + 20))
    d.text((x + 6, y + 4), os.path.basename(f)[:-4], fill=(230, 230, 230))
sheet.save(os.path.join(OUT, "sheet_walk.jpg"), quality=80)
print(len(files), "photos ->", OUT)
