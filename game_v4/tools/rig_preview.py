#!/usr/bin/env python3
"""Draws the rest pose of a part rig from its manifest (the same maths as scripts/rig/part_rig.gd, without joint rotations), to place
the pieces without starting the game.   python tools/rig_preview.py out.png murkling guardian ...
  SKIP=wing,head34 hides the parts whose names start with one of these."""
import json, os, sys
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SKIP = tuple(x for x in os.environ.get("SKIP", "released").split(",") if x)


def sc(p):
    s = p.get("scale", 1.0)
    return (s, s) if isinstance(s, (int, float)) else (s[0], s[1])


def draw(who, size=1200):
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
                s = sc(q)
                pos[n] = (bx + (p["at"][0] - q["pivot"][0]) * s[0], by + (p["at"][1] - q["pivot"][1]) * s[1])
        return pos[n]

    can = Image.new("RGBA", (size, size), (110, 140, 110, 255))
    for n in sorted(parts, key=lambda k: parts[k]["z"]):
        if n.startswith(SKIP):
            continue
        p = parts[n]
        v = p.get("variants", {}).get(p.get("default")) if p.get("variants") else None
        f, piv = (v["file"], v["pivot"]) if v else (p["file"], p["pivot"])
        im = Image.open(os.path.join(ROOT, f.replace("res://", ""))).convert("RGBA")
        s = sc(p)
        im = im.resize((max(1, int(im.width * s[0])), max(1, int(im.height * s[1]))), Image.LANCZOS)
        if p.get("tint"):
            ch = im.split()
            im = Image.merge("RGBA", [c.point(lambda x, k=k: int(x * k)) for c, k in zip(ch, p["tint"])])
        x, y = at(n)
        left, top = size // 2 + x - piv[0] * s[0], size - 80 + y - piv[1] * s[1]
        layer = Image.new("RGBA", can.size)
        layer.paste(im, (int(left), int(top)))
        can = Image.alpha_composite(can, layer)
    return can


ims = [draw(w) for w in sys.argv[2:]]
out = Image.new("RGBA", (1200 * len(ims), 1200))
for i, im in enumerate(ims):
    out.paste(im, (1200 * i, 0))
out.convert("RGB").save(sys.argv[1])
