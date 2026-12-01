#!/usr/bin/env python3
"""TASK_07: part rigs of the chapter-1 enemies from art_proc/ch01/enemies/*_parts_v2.png.
Each enemy has an ASSEMBLED picture on its sheet; every part is template-matched into it so the parts sit exactly
where the painter put them (flat hierarchy: all parts are children of `root`, whose origin is the feet / ground
point). Output: data/rig_<id>.json (same format as the hero's, read by PartRig) + art/rig/<id>/<part>.png.
    python3 game_v4/tools/build_rig_enemies.py"""
import json, os, sys
import numpy as np, cv2
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import build_rig as B  # noqa: E402
OUT_ART = os.path.join(HERE, "..", "art", "rig"); OUT_DATA = os.path.join(HERE, "..", "data")


def sheet_piece(sheet, i):
    return Image.open(os.path.join(B.pieces("enemies/" + sheet, 4, 300), "%02d.png" % i)).convert("RGBA")


def locate(assembled, part, scales=(1.0,)):
    """Best (location, scale, error) of `part` inside `assembled` over a range of scales."""
    best = (None, 1.0, 1e9)
    a = np.asarray(assembled).astype(np.float32)
    for sc in scales:
        q = part.resize((max(8, int(part.width * sc)), max(8, int(part.height * sc))), Image.LANCZOS)
        p = np.asarray(q).astype(np.float32)
        if p.shape[0] >= a.shape[0] or p.shape[1] >= a.shape[1]:
            continue
        m = (p[..., 3] > 200).astype(np.uint8); m = cv2.erode(m, np.ones((5, 5), np.uint8))
        if m.sum() < 30:
            continue
        res = cv2.matchTemplate(a[..., :3], p[..., :3], cv2.TM_SQDIFF, mask=np.dstack([m] * 3).astype(np.float32))
        mn, _, loc, _ = cv2.minMaxLoc(res)
        if mn / m.sum() < best[2]:
            best = (loc, sc, mn / m.sum())
    return best


ENEMIES = {
    # name -> sheet, assembled piece, ground y (fraction of the assembled picture where the feet touch), parts
    "murkling": {"sheet": "en01_murkling_parts_v2", "asm": 24, "feet": 0.97, "extra": {"released": 26},
                 "parts": [("wisp_l", 7, (0.5, 0.9), 3), ("wisp_r", 8, (0.5, 0.9), 3), ("foot_l", 13, (0.5, 0.2), 4), ("foot_r", 14, (0.5, 0.2), 4),
                           ("wing_l", 0, (0.85, 0.3), 6), ("wing_r", 1, (0.15, 0.3), 6), ("body", 9, (0.5, 0.9), 5),
                           ("eye_l", 2, (0.5, 0.5), 8), ("eye_r", 3, (0.5, 0.5), 8)]},
    # hand-laid (the painted parts of these two are not the pieces of their assembled picture):
    # name -> (piece, pivot fraction, z, x, y (up is negative), scale)
    "barkshield": {"sheet": "en02_barkshield_parts_v2", "asm": 24, "feet": 0.93, "extra": {"released": 26}, "manual": True,
                   "parts": [("leg_bl", 14, (0.5, 0.08), 3, -95, -62, 0.5), ("leg_br", 16, (0.5, 0.08), 3, -45, -62, 0.5),
                             ("belly", 19, (0.5, 0.5), 4, -5, -62, 0.6), ("leg_fl", 13, (0.5, 0.08), 6, 50, -62, 0.5), ("leg_fr", 15, (0.5, 0.08), 6, 98, -62, 0.5),
                             ("shell", 4, (0.5, 0.9), 7, -10, -88, 0.66), ("head", 5, (0.15, 0.8), 8, 62, -92, 0.58), ("shield", 23, (0.5, 0.5), 6, 215, -100, 0.55)]},
    "murkmoth": {"sheet": "en05_murkmoth_parts_v2", "asm": 37, "feet": 0.98, "extra": {"released": 40}, "manual": True,
                 "parts": [("wing_l", 4, (0.93, 0.3), 2, -38, -300, 1.0), ("wing_r", 5, (0.07, 0.3), 2, 38, -300, 1.0),
                           ("body", 7, (0.5, 0.5), 5, 0, -250, 0.9), ("eye_l", 2, (0.5, 0.5), 8, -25, -372, 0.42), ("eye_r", 3, (0.5, 0.5), 8, 25, -372, 0.42)]},
    "spinroot": {"sheet": "en06_spinroot_parts_v2", "asm": 28, "feet": 0.97, "extra": {"released": 30, "curl": 6},
                 "parts": [("body", 28, (0.5, 0.5), 5)]},
}

for eid, E in ENEMIES.items():
    out = os.path.join(OUT_ART, eid); os.makedirs(out, exist_ok=True)
    asm = sheet_piece(E["sheet"], E["asm"]); W, H = asm.size
    ground = H * E["feet"]
    man = {"who": eid, "facing": "right", "units": "assembled-picture px; ground y = 0", "parts": {}}
    report = []
    for tup in E["parts"]:
        name, idx, (fx, fy), z = tup[:4]
        p = sheet_piece(E["sheet"], idx); p = B.drop_strays(p)
        if E.get("manual"):
            sc = tup[6]; pv = (int(p.width * fx), int(p.height * fy))
            p.save(os.path.join(out, name + ".png"))
            man["parts"][name] = {"file": "res://art/rig/%s/%s.png" % (eid, name), "size": list(p.size), "pivot": list(pv), "parent": None,
                                  "at": [tup[4], tup[5]], "z": z, "rest_rot": 0.0, "scale": sc}
            continue
        if idx == E["asm"]:
            loc, sc, err = (0, 0), 1.0, 0.0
        else:
            loc, sc, err = locate(asm, p, E.get("scales", (1.0,)))
        if loc is None or err > 2500:
            report.append("%s: poor match (%.0f)" % (name, err)); loc = loc or (W // 2 - int(p.width * sc) // 2, H // 2 - int(p.height * sc) // 2)
        pv = (int(p.width * fx), int(p.height * fy))
        p.save(os.path.join(out, name + ".png"))
        man["parts"][name] = {"file": "res://art/rig/%s/%s.png" % (eid, name), "size": list(p.size), "pivot": list(pv), "parent": None,
                              "at": [loc[0] + pv[0] * sc - W / 2.0, loc[1] + pv[1] * sc - ground], "z": z, "rest_rot": 0.0, "scale": round(sc, 3)}
    for name, idx in E["extra"].items():
        p = B.drop_strays(sheet_piece(E["sheet"], idx)); p.save(os.path.join(out, name + ".png"))
        man["parts"][name] = {"file": "res://art/rig/%s/%s.png" % (eid, name), "size": list(p.size), "pivot": [p.width // 2, int(p.height * 0.97)],
                              "parent": None, "at": [0, 0], "z": 20, "rest_rot": 0.0, "extra": True}
    if eid == "murkling":      # the side pads sit behind the body at its sides
        b = man["parts"]["body"]["at"]
        for side, k in (("wing_l", -1), ("wing_r", 1)):
            man["parts"][side]["at"] = [b[0] + k * 108, b[1] - 120]; man["parts"][side]["z"] = 4
    man["size"] = [W, H]; man["ground"] = ground
    with open(os.path.join(OUT_DATA, "rig_%s.json" % eid), "w") as f:
        json.dump(man, f, indent=1)
    print(eid, len(man["parts"]), "parts", report)
