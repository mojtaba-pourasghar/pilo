#!/usr/bin/env python3
"""TASK_21 group 4: loadout_v4 and ghost_race_v4 (art_in/ui_v4/) -> game_v4/art/ui/g4/ (the whole text-free designs; the game puts the hero, the
names, the numbers and the buttons' meaning on them)."""
import os, shutil
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "game_v4", "art", "ui", "g4")
os.makedirs(OUT, exist_ok=True)
shutil.copy(os.path.join(ROOT, "art_in", "ui_v4", "loadout_v4.png"), os.path.join(OUT, "loadout_bg.png"))
shutil.copy(os.path.join(ROOT, "art_in", "ui_v4", "ghost_race_v4.png"), os.path.join(OUT, "ghost_bg.png"))
