#!/usr/bin/env python3
"""TASK_21 group 2: copies the text-free designs pause_settings_v4, level_goal_card_v4, name_entry_v4 (art_in/ui_v4/) to
game_v4/art/ui/g2/<name>_bg.png. The game draws text, switches and star covers on top (the plates are blank in the designs)."""
import os
from PIL import Image
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "game_v4", "art", "ui", "g2")
os.makedirs(OUT, exist_ok=True)
for n in ("pause_settings", "level_goal_card", "name_entry"):
    Image.open(os.path.join(ROOT, "art_in", "ui_v4", n + "_v4.png")).convert("RGB").save(os.path.join(OUT, n + "_bg.png"))
