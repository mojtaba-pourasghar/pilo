#!/usr/bin/env python3
"""TASK_30 row 11 (owner decision Q71): the scarf is ONLY a collar round the neck + a springy tail behind the neck; nothing hangs in front of the chest.
Removes the three fringe stumps under the knot (they hung on the chest in profile) from art/rig3/arsam/scarf_knot.png.  Run once (idempotent)."""
import os
import numpy as np
from PIL import Image
P = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "rig3", "arsam", "scarf_knot.png")
im = Image.open(P).convert("RGBA")
a = np.array(im).astype(float)
cut, fade = 126, 9
ramp = np.ones(a.shape[0])
ramp[cut:cut + fade] = np.linspace(1.0, 0.0, fade)
ramp[cut + fade:] = 0.0
a[..., 3] *= ramp[:, None]
Image.fromarray(a.astype("uint8")).save(P)
print("trimmed", P)
