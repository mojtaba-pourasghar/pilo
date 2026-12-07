#!/usr/bin/env python3
"""Draws the rest pose of a part rig from its manifest (the same maths as scripts/rig/part_rig.gd), to place the pieces without
starting the game.   python tools/rig_preview.py out.png murkling guardian ..."""
import json, math, os, sys
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


def draw(who, size=700):
    parts = json.load(open(os.path.join(ROOT, "data", "rig_%s.json" % who)))["parts"]
    pos = {}

    def at(n):
        if n not in pos:
            p = parts[n]
            if p["parent"] is None:
                pos[n] = (p["at"][0], p["at"][1])
            else:
                q = parts[p["parent"]]
                bx, by = at(p["parent"])
                s = q.get("scale", 1.0)
                pos[n] = (bx + (p["at"][0] - q["pivot"][0]) * s, by + (p["at"][1] - q["pivot"][1]) * s)
        return pos[n]

    can = Image.new("RGBA", (size, size), (110, 140, 110, 255))
    for n in sorted(parts, key=lambda k: parts[k]["z"]):
        if n == "released":
            continue
        p = parts[n]
        im = Image.open(os.path.join(ROOT, p["file"].replace("res://", ""))).convert("RGBA")
        s = p.get("scale", 1.0)
        im = im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), Image.LANCZOS)
        if p.get("tint"):
            t = p["tint"]
            ch = im.split()
            im = Image.merge("RGBA", [c.point(lambda v, k=k: int(v * k)) for c, k in zip(ch, t)])
        x, y = at(n)
        left, top = size // 2 + x - p["pivot"][0] * s, size - 60 + y - p["pivot"][1] * s
        layer = Image.new("RGBA", can.size)
        layer.paste(im, (int(left), int(top)))
        can = Image.alpha_composite(can, layer)
    return can


ims = [draw(w) for w in sys.argv[2:]]
out = Image.new("RGBA", (700 * len(ims), 700))
for i, im in enumerate(ims):
    out.paste(im, (700 * i, 0))
out.convert("RGB").save(sys.argv[1])
