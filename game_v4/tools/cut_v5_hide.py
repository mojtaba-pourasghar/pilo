#!/usr/bin/env python3
"""TASK_37 row 4 / Q92: cuts the V5 hiding art (art_in/ch01) on magenta.
  items/hide_bush_layers_v5.png -> art/l1/n/hide_bush_back.png (the back with the round hollow), hide_bush_front.png (short wavy front),
                                   hide_bush_full.png (the whole bush)
  ui_v4/icon_hidden_v5.png      -> art/ui/v4/i_hidden.png (eye shut, green: unseen), i_seen.png (eye open, amber)
  python tools/cut_v5_hide.py"""
import os
import sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_ui_v4 import key_magenta, cells

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
IN = os.path.join(ROOT, "..", "art_in", "ch01")

JOBS = [
    ("items/hide_bush_layers_v5.png", 3, 1, ["hide_bush_back", "hide_bush_front", "hide_bush_full"], os.path.join(ROOT, "art", "l1", "n")),
    ("ui_v4/icon_hidden_v5.png", 2, 1, ["i_hidden", "i_seen"], os.path.join(ROOT, "art", "ui", "v4")),
]

for src, cols, rows, names, out in JOBS:
    rgba = key_magenta(os.path.join(IN, src))
    for k, piece in cells(rgba, cols, rows):
        im = Image.fromarray(piece) if not isinstance(piece, Image.Image) else piece
        path = os.path.join(out, names[k] + ".png")
        im.save(path)
        print(names[k], im.size)
