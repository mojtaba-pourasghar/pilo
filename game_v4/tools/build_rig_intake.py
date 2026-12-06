#!/usr/bin/env python3
"""TASK_22: rig manifests of the new art batch (fox x3 stages, Verdlin, Antlerion x3 states, the 7 enemies x Murk/freed).
Reads art_proc/ch01/... (white_to_alpha + slice_sheet in reading order, see docs/ART_ASSET_INDEX_CH01.md) and writes
game_v4/data/rig_<id>.json + game_v4/art/rig/<id>/*.png + a contact sheet docs/screens/task22/rigs/<id>.jpg
(the rest pose, the parts and the not-placed list).
Placement: `match` = template matching of the part into the assembled picture of the same sheet (exact where the painter
put it); `attach` = the child's pivot is put on a point of the parent (fractions of the parent's picture) = a FIRST-PASS
layout by anatomy for sheets that have no assembled picture (Antlerion, Murkmoth, fox, Verdlin): joints are NOT tuned.
Part dict keys: n name, i piece, z, pv pivot fraction (x, y), p parent, at attach fraction on the parent, flip, var = variants.
    python3 game_v4/tools/build_rig_intake.py [id ...]"""
import json, os, sys
import numpy as np, cv2
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import slice_sheet
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT_ART = os.path.join(ROOT, "game_v4", "art", "rig"); OUT_DATA = os.path.join(ROOT, "game_v4", "data")
SHEET_DIR = os.path.join(ROOT, "docs", "screens", "task22", "rigs"); os.makedirs(SHEET_DIR, exist_ok=True)
_cache = {}


def piece(sheet, i, dil=4):
    key = (sheet, dil)
    if key not in _cache:
        tmp = os.path.join("/tmp", "intake_rig_%s_%d" % (sheet.replace("/", "_"), dil))
        slice_sheet.run(os.path.join(ROOT, "art_proc", "ch01", sheet + ".png"), tmp, dil, 300)
        _cache[key] = tmp
    return Image.open(os.path.join(_cache[key], "%02d.png" % i)).convert("RGBA")


def _largest(im):
    from scipy import ndimage as ndi
    a = np.array(im.convert("RGBA"))
    lab, n = ndi.label(a[..., 3] > 20, structure=np.ones((3, 3)))
    if n > 1:
        sz = ndi.sum(np.ones_like(lab), lab, range(1, n + 1))
        keep = ndi.binary_dilation(lab == 1 + int(np.argmax(sz)), iterations=2)
        a[~keep, 3] = 0
    return Image.fromarray(a)


def _flat(im):
    """RGB of a picture composited on mid grey (transparent pixels hold garbage colours that would spoil the match)"""
    bg = Image.new("RGBA", im.size, (128, 128, 128, 255)); bg.alpha_composite(im.convert("RGBA"))
    return np.asarray(bg.convert("RGB")).astype(np.float32)


FB = {"wing_far": (0.40, 0.40), "wing_near": (0.48, 0.45), "foot_far": (0.62, 0.97), "foot_near": (0.40, 0.97), "tail": (0.10, 0.62), "leg_b_far": (0.30, 0.90),
      "leg_f_far": (0.72, 0.90), "leg_b_near": (0.25, 0.90), "leg_f_near": (0.75, 0.90), "fin_far": (0.35, 0.55), "fin_near": (0.50, 0.62), "crest": (0.45, 0.30),
      "beak": (0.88, 0.55), "snout": (0.88, 0.50), "stilt_far": (0.5, 0.75), "head": (0.6, 0.25), "antlers": (0.55, 0.12), "eye": (0.7, 0.4), "jaw_low": (0.7, 0.62),
      "jaw_up": (0.72, 0.55), "lure": (0.55, 0.2), "tuft": (0.5, 0.1), "shell": (0.45, 0.5), "body": (0.5, 0.6)}


def locate(asm, part, scales=tuple(np.arange(0.5, 2.0, 0.04))):
    best = (None, 1.0, 1e9)
    a = _flat(asm)
    for sc in scales:
        q = part.resize((max(8, int(part.width * sc)), max(8, int(part.height * sc))), Image.LANCZOS)
        p = _flat(q)
        q_alpha = np.asarray(q)[..., 3]
        if p.shape[0] >= a.shape[0] or p.shape[1] >= a.shape[1]:
            continue
        m = (q_alpha > 200).astype(np.uint8); m = cv2.erode(m, np.ones((5, 5), np.uint8))
        if m.sum() < 30:
            continue
        res = cv2.matchTemplate(a[..., :3], p[..., :3], cv2.TM_SQDIFF, mask=np.dstack([m] * 3).astype(np.float32))
        mn, _, loc, _ = cv2.minMaxLoc(res)
        if mn / m.sum() < best[2]:
            best = (loc, sc, mn / m.sum())
    return best


def build(rid, spec):
    sheet, dil = spec["sheet"], spec.get("dil", 4)
    out = os.path.join(OUT_ART, rid); os.makedirs(out, exist_ok=True)
    asm = piece(sheet, spec["asm"], dil) if spec.get("asm") is not None else None
    parts, tl, imgs, unplaced = {}, {}, {}, []
    for P in spec["parts"]:
        im = piece(P.get("psheet", sheet), P["i"], P.get("dil", dil))
        if P.get("flip"):
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
            P["pv"] = (1.0 - P["pv"][0], P["pv"][1])
        if not P.get("keep_all"):
            im = _largest(im)                      # the slicer's boxes carry slivers of the neighbouring pieces
        imgs[P["n"]] = im
    # the pictures of an assembled sheet are drawn at another scale than its parts: the best-matching part gives it to the rest
    kscale, kerr = 1.0, 1e9
    if asm is not None:
        for P in spec["parts"]:
            if P.get("match") and P["i"] != spec["asm"]:
                loc, sc, err = locate(asm, imgs[P["n"]])
                if loc is not None and err < kerr:
                    kscale, kerr = sc, err
        if kerr > 2500:
            kscale = spec.get("kscale", 1.0)
    order, left = [], list(spec["parts"])
    while left:                                   # parents first
        for P in list(left):
            par = P.get("fit_in") or P.get("p")
            if par is None or any(Q["n"] == par for Q in order):
                order.append(P); left.remove(P)
    for P in order:
        n, im = P["n"], imgs[P["n"]]
        pv = (P["pv"][0] * im.width, P["pv"][1] * im.height)
        if P.get("eye_c"):                               # an eye overlay put on the head by measurement / by eye (template matching fails: another style)
            host = imgs[P["fit_in"]]; hsc = parts[P["fit_in"]]["scale"]; sc = P["escale"] * (hsc if P.get("rel") else 1.0)
            cxh, cyh = P["eye_c"][0] * host.width * hsc, P["eye_c"][1] * host.height * hsc
            tl[n] = (tl[P["fit_in"]][0] + cxh - pv[0] * sc, tl[P["fit_in"]][1] + cyh - pv[1] * sc); parts[n] = dict(P, scale=sc)
            unplaced.append("%s: overlay put at (%.2f, %.2f) of the head, scale %.2f (%s); NOT pixel-matched: the eye pictures are painted at another scale/style than the head" % (n, P["eye_c"][0], P["eye_c"][1], sc, P.get("how", "by eye")))
            continue
        if P.get("fit_in"):                              # overlay fitted onto a picture (the eye onto the head) by template matching
            host = imgs[P["fit_in"]]
            loc, sc, err = locate(host, im, tuple(np.arange(0.86, 1.15, 0.02)))
            rep = "%s: fitted onto %s at scale %.2f, match error %.0f (%s)" % (n, P["fit_in"], sc, err, "good" if err < 1500 else "POOR: the eye does not sit well on this head")
            unplaced.append(rep)
            tl[n] = (tl[P["fit_in"]][0] + loc[0], tl[P["fit_in"]][1] + loc[1]); parts[n] = dict(P, scale=round(sc, 3), err=round(err, 1)); continue
        if P.get("match") and asm is not None:
            loc, sc, err = ((0, 0), 1.0, 0.0) if P["i"] == spec["asm"] else locate(asm, im)
            if loc is None or err > 2500:
                unplaced.append("%s: no good match in the assembled picture (err %.0f) - put by anatomy" % (n, err if loc else -1))
                fb = FB.get(n, (0.5, 0.5))
                tl[n] = (fb[0] * asm.width - pv[0] * kscale, fb[1] * asm.height - pv[1] * kscale); parts[n] = dict(P, scale=round(kscale, 3), err=round(err, 1)); continue
            if loc is not None and (err <= 2500 if loc else False):
                tl[n] = (loc[0] / 1.0, loc[1] / 1.0); parts[n] = dict(P, scale=round(sc, 3), err=round(err, 1)); continue
        if P.get("p") is None and "at" not in P:
            tl[n] = (0.0, 0.0)
        elif P.get("p") is None:
            tl[n] = (0.0, 0.0)
        else:
            par = P["p"]; pim = imgs[par]
            ps = parts[par]["scale"]
            ax, ay = P["at"][0] * pim.width * ps, P["at"][1] * pim.height * ps
            sc = P.get("sc", 1.0)
            tl[n] = (tl[par][0] + ax - pv[0] * sc, tl[par][1] + ay - pv[1] * sc)
            parts[n] = dict(P, scale=sc); continue
        parts[n] = dict(P, scale=1.0)
    # bounding box of the rest pose -> the ground is the bottom, the middle of the x range is the origin
    x0 = min(tl[n][0] for n in tl); x1 = max(tl[n][0] + imgs[n].width for n in tl if not parts[n].get("fx"))
    y1 = max(tl[n][1] + imgs[n].height for n in tl if not parts[n].get("fx"))
    cx = (x0 + x1) / 2.0
    man = {"who": rid, "facing": "right", "units": "source px of art_proc/ch01 sheets; ground y=0, up is negative",
           "source": sheet, "note": spec.get("note", ""), "parts": {}}
    for P in spec["parts"]:
        n, im = P["n"], imgs[P["n"]]
        pv = [int(P["pv"][0] * im.width), int(P["pv"][1] * im.height)]
        im.save(os.path.join(out, n + ".png"))
        gp = (tl[n][0] + pv[0] * parts[n]["scale"], tl[n][1] + pv[1] * parts[n]["scale"])
        if P.get("p") is None:
            at = [round(gp[0] - cx, 1), round(gp[1] - y1, 1)]
        else:
            at = [round((gp[0] - tl[P["p"]][0]) / parts[P["p"]]["scale"], 1), round((gp[1] - tl[P["p"]][1]) / parts[P["p"]]["scale"], 1)]
        e = {"file": "res://art/rig/%s/%s.png" % (rid, n), "size": list(im.size), "pivot": pv, "parent": P.get("p"), "at": at, "z": P["z"],
             "rest_rot": 0.0, "source": "%s#%02d" % (sheet, P["i"])}
        if parts[n]["scale"] != 1.0:
            e["scale"] = parts[n]["scale"]
        man["parts"][n] = e
    for vn, vl in spec.get("variants", {}).items():     # swappable pictures of a part (eyes, mouths, faces)
        base = man["parts"][vn]
        vs = {}
        for name, (vsheet, vi, vdil) in vl.items():
            vim = piece(vsheet or sheet, vi, vdil or dil)
            if base.get("flipv"):
                vim = vim.transpose(Image.FLIP_LEFT_RIGHT)
            vim.save(os.path.join(out, "%s_%s.png" % (vn, name)))
            cxy = (base["pivot"][0] / max(base["size"][0], 1), base["pivot"][1] / max(base["size"][1], 1))
            vs[name] = {"file": "res://art/rig/%s/%s_%s.png" % (rid, vn, name), "size": list(vim.size),
                        "pivot": [int(vim.width * cxy[0]), int(vim.height * cxy[1])], "source": "%s#%02d" % (vsheet or sheet, vi)}
        base["variants"] = vs
        base["default"] = list(vl)[0]
    for ex_name, (esheet, ei, edil) in spec.get("extras", {}).items():     # pictures that are not parts (fx, sparkles, charm)
        eim = piece(esheet or sheet, ei, edil or dil); eim.save(os.path.join(out, "x_%s.png" % ex_name))
        man.setdefault("extras", {})[ex_name] = {"file": "res://art/rig/%s/x_%s.png" % (rid, ex_name), "size": list(eim.size), "source": "%s#%02d" % (esheet or sheet, ei)}
    man["unplaced"] = unplaced + spec.get("report", [])
    json.dump(man, open(os.path.join(OUT_DATA, "rig_%s.json" % rid), "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    contact(rid, man, tl, parts, imgs, cx, y1)
    return man


def contact(rid, man, tl, parts, imgs, cx, y1):
    """The rest pose (composited by z) on the left, the list of parts on the right."""
    xs = [tl[n][0] for n in tl]; ys = [tl[n][1] for n in tl]
    x0, y0 = min(xs) - 20, min(ys) - 20
    x1 = max(tl[n][0] + imgs[n].width * parts[n]["scale"] for n in tl) + 20
    y1b = max(tl[n][1] + imgs[n].height * parts[n]["scale"] for n in tl) + 20
    W, H = int(x1 - x0), int(y1b - y0)
    pose = Image.new("RGBA", (W, H), (96, 120, 140, 255))
    for n in sorted(tl, key=lambda k: man["parts"][k]["z"]):
        im = imgs[n]
        sc = parts[n]["scale"]
        if sc != 1.0:
            im = im.resize((int(im.width * sc), int(im.height * sc)), Image.LANCZOS)
        pose.alpha_composite(im, (int(tl[n][0] - x0), int(tl[n][1] - y0)))
    k = min(1.0, 900.0 / max(W, H))
    pose = pose.resize((int(W * k), int(H * k)), Image.LANCZOS)
    d = ImageDraw.Draw(pose)
    for n in tl:                                             # the pivots
        im = imgs[n]; gx = (tl[n][0] + man["parts"][n]["pivot"][0] * parts[n]["scale"] - x0) * k; gy = (tl[n][1] + man["parts"][n]["pivot"][1] * parts[n]["scale"] - y0) * k
        d.ellipse([gx - 4, gy - 4, gx + 4, gy + 4], outline=(255, 0, 80, 255), width=2)
    # the parts strip (+ variants)
    items = [(n, imgs[n]) for n in man["parts"]]
    for n, p in man["parts"].items():
        for vn, v in p.get("variants", {}).items():
            items.append(("%s:%s" % (n, vn), Image.open(os.path.join(OUT_ART, rid, "%s_%s.png" % (n, vn))).convert("RGBA")))
    for en, e in man.get("extras", {}).items():
        items.append(("x:" + en, Image.open(os.path.join(OUT_ART, rid, "x_%s.png" % en)).convert("RGBA")))
    cell = 120
    cols = max(4, int(pose.width / (cell + 8)))
    rows = (len(items) + cols - 1) // cols
    strip = Image.new("RGBA", (max(pose.width, cols * (cell + 8)), rows * (cell + 22)), (60, 74, 88, 255))
    sd = ImageDraw.Draw(strip)
    for i, (n, im) in enumerate(items):
        t = im.copy(); t.thumbnail((cell, cell))
        x, y = (i % cols) * (cell + 8), (i // cols) * (cell + 22)
        strip.alpha_composite(t, (x + (cell - t.width) // 2, y + (cell - t.height) // 2))
        sd.text((x + 2, y + cell + 4), n[:20], fill=(255, 255, 200, 255))
    sheet = Image.new("RGB", (max(pose.width, strip.width), pose.height + strip.height + 40), (30, 36, 44))
    sheet.paste(pose.convert("RGB"), (0, 0)); sheet.paste(strip.convert("RGB"), (0, pose.height + 10))
    sd = ImageDraw.Draw(sheet)
    sd.text((6, pose.height + strip.height + 18), "%s | %d parts | not placed: %s" % (rid, len(man["parts"]), "; ".join(man["unplaced"])[:300] or "-"), fill=(255, 230, 150))
    sheet.save(os.path.join(SHEET_DIR, rid + ".jpg"), quality=85)


# ------------------------------------------------------------------------------------------------ specs
def fox(stage, sheet, eyes_sheet, parts, vars_, extras, note, report):
    return {"sheet": sheet, "parts": parts, "variants": vars_, "extras": extras, "note": note, "report": report}


SPECS = {}
# ---- fox (flip = the tail pictures point to the right with the cut at the left; the tail trails to the left)
SPECS["fox_s1"] = {"sheet": "characters/fox_s1_parts_v2", "note": "fox stage 1 (cub with a hollow face: the eye socket and the ear hollow are filled by the eye sheet). First-pass layout.",
    "parts": [
        {"n": "body", "i": 4, "z": 20, "pv": (0.5, 0.5), "p": None},
        {"n": "leg_f_far", "i": 6, "z": 10, "pv": (0.5, 0.06), "p": "body", "at": (0.80, 0.58)},
        {"n": "leg_b_far", "i": 8, "z": 11, "pv": (0.55, 0.06), "p": "body", "at": (0.19, 0.62)},
        {"n": "tail_1", "i": 9, "z": 8, "pv": (0.06, 0.5), "p": "body", "at": (0.03, 0.45), "flip": True},
        {"n": "tail_2", "i": 10, "z": 7, "pv": (0.06, 0.5), "p": "tail_1", "at": (0.1, 0.5), "flip": True},
        {"n": "tail_3", "i": 11, "z": 6, "pv": (0.05, 0.5), "p": "tail_2", "at": (0.1, 0.5), "flip": True},
        {"n": "leg_f_near", "i": 5, "z": 30, "pv": (0.5, 0.06), "p": "body", "at": (0.86, 0.58)},
        {"n": "leg_b_near", "i": 7, "z": 31, "pv": (0.55, 0.06), "p": "body", "at": (0.22, 0.62)},
        {"n": "head", "i": 0, "z": 40, "pv": (0.52, 0.93), "p": "body", "at": (0.9, 0.2)},
        {"n": "ear_far", "i": 1, "z": 39, "pv": (0.5, 0.75), "p": "head", "at": (0.36, 0.24), "sc": 0.42},
        {"n": "ear_near", "i": 2, "z": 41, "pv": (0.5, 0.75), "p": "head", "at": (0.41, 0.24), "sc": 0.42},
        {"n": "jaw", "i": 3, "z": 42, "pv": (0.2, 0.3), "p": "head", "at": (0.82, 0.60)},
    ],
    "extras": {"charm": ("characters/fox_s1_eyes_charm_v1", 0, 4), "empty_socket_a": ("characters/fox_s1_eyes_charm_v1", 10, 4), "empty_socket_b": ("characters/fox_s1_eyes_charm_v1", 11, 4)},
    "report": ["eye: the pictures of fox_s1_eyes_charm are fitted onto the hollow head by template matching (see variants.eye.*.fit); the head has a hollow EAR too (white window in the ear): the ear pictures cover it",
               "the jaw (#03) is the muzzle with the nose, not a lower jaw: it is laid over the face"]}
SPECS["fox_s2"] = {"sheet": "characters/fox_s2_parts_v1", "note": "fox stage 2 (adolescent, wings). First-pass layout.",
    "parts": [
        {"n": "wing_far", "i": 9, "z": 5, "pv": (0.12, 0.85), "p": None},
        {"n": "body", "i": 3, "z": 20, "pv": (0.5, 0.5), "p": None},
        {"n": "wing_near", "i": 8, "z": 6, "pv": (0.88, 0.85), "p": "body", "at": (0.58, 0.12)},
        {"n": "tail_1", "i": 10, "z": 8, "pv": (0.06, 0.5), "p": "body", "at": (0.04, 0.4), "flip": True},
        {"n": "tail_2", "i": 11, "z": 7, "pv": (0.06, 0.5), "p": "tail_1", "at": (0.1, 0.5), "flip": True},
        {"n": "tail_3", "i": 12, "z": 6, "pv": (0.05, 0.5), "p": "tail_2", "at": (0.1, 0.5), "flip": True},
        {"n": "leg_f_far", "i": 5, "z": 10, "pv": (0.5, 0.06), "p": "body", "at": (0.80, 0.62)},
        {"n": "leg_b_far", "i": 7, "z": 11, "pv": (0.55, 0.06), "p": "body", "at": (0.19, 0.60)},
        {"n": "leg_f_near", "i": 4, "z": 30, "pv": (0.5, 0.06), "p": "body", "at": (0.86, 0.62)},
        {"n": "leg_b_near", "i": 6, "z": 31, "pv": (0.55, 0.06), "p": "body", "at": (0.22, 0.60)},
        {"n": "head", "i": 0, "z": 40, "pv": (0.55, 0.95), "p": "body", "at": (0.92, 0.18)},
        {"n": "ear", "i": 1, "z": 41, "pv": (0.5, 0.95), "p": "head", "at": (0.36, 0.20)},
        {"n": "muzzle", "i": 2, "z": 42, "pv": (0.2, 0.3), "p": "head", "at": (0.82, 0.58)},
    ],
    "extras": {"charm": ("characters/fox_s2_eyes_charm_v1", 0, 4), "tail_spare_1": (None, 13, 4), "tail_spare_2": (None, 14, 4), "tail_spare_3": (None, 15, 4)},
    "report": ["the second set of tail pictures (#13-15) is a duplicate of #10-12: kept as extras, not used",
               "the head has its eye painted; the eye pictures of fox_s2_eyes_charm are overlays: see variants.eye.*.fit"]}
SPECS["fox_s3"] = {"sheet": "characters/fox_s3_parts_v1", "note": "fox stage 3 (crowned, four-leaf wings). First-pass layout.",
    "parts": [
        {"n": "wing_far", "i": 8, "z": 5, "pv": (0.12, 0.5), "p": None},
        {"n": "body", "i": 2, "z": 20, "pv": (0.5, 0.5), "p": None},
        {"n": "wing_near", "i": 7, "z": 6, "pv": (0.88, 0.5), "p": "body", "at": (0.56, 0.12)},
        {"n": "tail_1", "i": 9, "z": 8, "pv": (0.05, 0.5), "p": "body", "at": (0.04, 0.4), "flip": True},
        {"n": "tail_2", "i": 10, "z": 7, "pv": (0.06, 0.5), "p": "tail_1", "at": (0.1, 0.5), "flip": True},
        {"n": "tail_3", "i": 11, "z": 6, "pv": (0.05, 0.5), "p": "tail_2", "at": (0.1, 0.5), "flip": True},
        {"n": "leg_f_far", "i": 4, "z": 10, "pv": (0.5, 0.06), "p": "body", "at": (0.80, 0.62)},
        {"n": "leg_b_far", "i": 6, "z": 11, "pv": (0.55, 0.06), "p": "body", "at": (0.19, 0.60)},
        {"n": "leg_f_near", "i": 3, "z": 30, "pv": (0.5, 0.06), "p": "body", "at": (0.86, 0.62)},
        {"n": "leg_b_near", "i": 5, "z": 31, "pv": (0.55, 0.06), "p": "body", "at": (0.22, 0.60)},
        {"n": "head", "i": 0, "z": 40, "pv": (0.55, 0.97), "p": "body", "at": (0.9, 0.15)},
        {"n": "ear", "i": 1, "z": 41, "pv": (0.5, 0.95), "p": "head", "at": (0.34, 0.22)},
    ],
    "extras": {"tail_big": ("characters/fox_s3_eyes_tail_crown_v1", 5, 4), "crown_loose": ("characters/fox_s3_eyes_tail_crown_v1", 6, 4),
               "tail_spare_1": (None, 12, 4), "tail_spare_2": (None, 13, 4), "tail_spare_3": (None, 14, 4)},
    "report": ["CROWN: the head picture (#00) already has the crown painted on it AND fox_s3_eyes_tail_crown has a loose crown (#06): the PAINTED one is used, the loose one is only an extra (x_crown_loose)",
               "a separate big tail (#05 of the eyes/tail sheet) and a second tail chain (#12-14) exist: extras, not used",
               "the head is cut at the neck without a neck stump: it is laid on the body's shoulder"]}

for st, esheet, base_eye in (("fox_s1", "characters/fox_s1_eyes_charm_v1", 1), ("fox_s2", "characters/fox_s2_eyes_charm_v1", 1), ("fox_s3", "characters/fox_s3_eyes_tail_crown_v1", 0)):
    ec = {"fox_s1": ((231 / 349, 152 / 378), 0.42, "the empty eye socket of the head measured: centre (231,152), 66x49 px"), "fox_s2": ((0.69, 0.45), 0.40, "by eye"), "fox_s3": ((0.72, 0.49), 0.40, "by eye")}[st]
    SPECS[st]["parts"].append({"n": "eye", "i": base_eye, "z": 44, "pv": (0.51, 0.66), "p": "head", "fit_in": "head", "psheet": esheet, "eye_c": ec[0], "escale": ec[1], "how": ec[2]})
    names = ["open", "wink", "wide", "narrow", "sleepy"]
    first = {"fox_s1": 1, "fox_s2": 1, "fox_s3": 0}[st]
    SPECS[st]["variants"] = {"eye": {nm: (esheet, first + k, 4) for k, nm in enumerate(names)}}

# ---- Verdlin
SPECS["verdlin"] = {"sheet": "characters/verdlin_side_v2", "note": "Verdlin (moss golem): first-pass layout; the bloom stages are props, not parts.",
    "parts": [
        {"n": "vine_tail", "i": 6, "z": 5, "pv": (0.45, 0.95), "p": None},
        {"n": "torso", "i": 1, "z": 20, "pv": (0.5, 0.5), "p": None},
        {"n": "arm_far", "i": 3, "z": 10, "pv": (0.5, 0.07), "p": "torso", "at": (0.72, 0.16)},
        {"n": "foot_far", "i": 5, "z": 12, "pv": (0.5, 0.06), "p": "torso", "at": (0.72, 0.93)},
        {"n": "foot_near", "i": 4, "z": 31, "pv": (0.5, 0.06), "p": "torso", "at": (0.34, 0.95)},
        {"n": "head", "i": 0, "z": 40, "pv": (0.5, 0.88), "p": "torso", "at": (0.5, 0.03)},
        {"n": "arm_near", "i": 2, "z": 41, "pv": (0.5, 0.07), "p": "torso", "at": (0.42, 0.16)},
    ],
    "variants": {},
    "extras": {"bud": (None, 7, 4), "bloom_half": (None, 8, 4), "bloom_open": (None, 9, 4), "roots_a": (None, 15, 4), "roots_b": (None, 16, 4), "roots_c": (None, 17, 4),
               "sprout_1": (None, 18, 4), "sprout_2": (None, 19, 4), "sprout_3": (None, 20, 4), "sprout_4": (None, 21, 4)},
    "report": ["the head has its eye painted; the eye pictures #10-14 (open, angry, wide, closed, sleepy) are variants matched onto it (see eye)",
               "the vine #06 is used as the tail (the sheet does not say what it is)"]}
SPECS["verdlin"]["parts"].append({"n": "eye", "i": 10, "z": 44, "pv": (0.5, 0.55), "p": "head", "fit_in": "head", "eye_c": (0.85, 0.66), "escale": 0.5, "how": "by eye"})
SPECS["verdlin"]["variants"] = {"eye": {"open": (None, 10, 4), "angry": (None, 11, 4), "wide": (None, 12, 4), "closed": (None, 13, 4), "sleepy": (None, 14, 4)}}

# ---- Antlerion: three states in rows (calm = golden, murk = grey with violet vines, freed = glowing); dil 1 separates the pieces
def antl(state, idx):
    h, jaw, aA, aB, neck, chest, body, l1, l2, l3, l4, tail, heart = idx
    return {"sheet": "enemies/antlerion_side_v2", "dil": 1, "note": "Antlerion %s: first-pass layout by anatomy (the sheet has no assembled picture)." % state,
        "parts": [
            {"n": "tail", "i": tail, "z": 5, "pv": (0.85, 0.1), "p": None},
            {"n": "body", "i": body, "z": 20, "pv": (0.5, 0.5), "p": None},
            {"n": "leg_b_far", "i": l3, "z": 10, "pv": (0.5, 0.05), "p": "body", "at": (0.18, 0.78)},
            {"n": "leg_f_far", "i": l1 + 0 if False else l2, "z": 11, "pv": (0.5, 0.05), "p": "body", "at": (0.80, 0.78)},
            {"n": "leg_b_near", "i": l4, "z": 30, "pv": (0.5, 0.05), "p": "body", "at": (0.22, 0.78)},
            {"n": "leg_f_near", "i": l1, "z": 31, "pv": (0.5, 0.05), "p": "body", "at": (0.86, 0.78)},
            {"n": "neck", "i": neck, "z": 25, "pv": (0.5, 0.06), "p": "body", "at": (0.86, 0.22)},
            {"n": "chest", "i": chest, "z": 28, "pv": (0.5, 0.3), "p": "body", "at": (0.92, 0.5)},
            {"n": "head", "i": h, "z": 40, "pv": (0.42, 0.93), "p": "neck", "at": (0.5, 0.06)},
            {"n": "jaw", "i": jaw, "z": 39, "pv": (0.1, 0.3), "p": "head", "at": (0.66, 0.78)},
            {"n": "heart", "i": heart, "z": 45, "pv": (0.5, 0.5), "p": "chest", "at": (0.5, 0.55)},
        ], "extras": {"antler_a": (None, aA, 1), "antler_b": (None, aB, 1)},
        "report": ["the head picture already has its antlers painted on it: the two loose antler pictures are extras (x_antler_a/b), not parts",
                   "leg order: pieces %d,%d,%d,%d are the four legs in reading order; which is near/far is a guess" % (l1, l2, l3, l4)]}
SPECS["antlerion_calm"] = antl("calm", (0, 12, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11))
SPECS["antlerion_murk"] = antl("murk", (13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25))
SPECS["antlerion_freed"] = antl("freed", (26, 31, 28, 29, 30, 32, 33, 34, 35, 37, 38, 39, 40))
SPECS["antlerion_freed"]["report"].append("freed row: glow flecks (#27, #36, #41...) are separate tiny pieces left out; some glow of the neck/antler pieces overlaps its neighbours")

# ---- Murkmoth (no assembled picture): body (sphere) + head + wings + feet + tail + eyes
def moth(state, idx, name):
    body, head, wing_a, wing_b, foot_a, foot_b, tail, eye_a, eye_b, wisps = idx
    return {"sheet": "enemies/en05_murkmoth_side_v2", "dil": 4, "note": "Murkmoth %s: first-pass layout by anatomy." % name,
        "parts": [
            {"n": "wing_far", "i": wing_b, "z": 4, "pv": (0.1, 0.12), "p": None},
            {"n": "tail", "i": tail, "z": 5, "pv": (0.9, 0.5), "p": None},
            {"n": "body", "i": body, "z": 20, "pv": (0.5, 0.5), "p": None},
            {"n": "foot_far", "i": foot_b, "z": 10, "pv": (0.5, 0.1), "p": "body", "at": (0.58, 0.93)},
            {"n": "foot_near", "i": foot_a, "z": 30, "pv": (0.5, 0.1), "p": "body", "at": (0.42, 0.95)},
            {"n": "head", "i": head, "z": 40, "pv": (0.4, 0.55), "p": "body", "at": (0.9, 0.42)},
            {"n": "wing_near", "i": wing_a, "z": 41, "pv": (0.1, 0.12), "p": "body", "at": (0.45, 0.2)},
            {"n": "eye", "i": eye_a, "z": 44, "pv": (0.5, 0.5), "p": "head", "fit_in": "head", "eye_c": (0.74, 0.46), "escale": 0.6, "how": "by eye"},
        ], "variants": {"eye": {"open": (None, eye_a, 4), "alt": (None, eye_b, 4)}},
        "extras": {"wisp_%d" % k: (None, w, 4) for k, w in enumerate(wisps)}, "report": []}
SPECS["en05_murkmoth_murk"] = moth("murk", (2, 3, 4, 9, 10, 11, 5, 6, 7, [0, 8, 12]), "murk")
SPECS["en05_murkmoth_freed"] = moth("freed", (15, 16, 17, 23, 24, 25, 18, 19, 19, [13, 22, 27]), "freed")
SPECS["en05_murkmoth_freed"]["report"].append("freed: only one eye picture (#19)")
SPECS["en05_murkmoth_murk"]["report"].append("the sheet has no assembled picture: layout by anatomy; the far wing is a different picture than the near wing")

# ---- the seven enemies: murk (top row) and freed (bottom row). The painted parts of these sheets are NOT cut out of the
# assembled picture (template matching fails: see docs/screens/task22/ART_INTAKE_REPORT.md), so each is laid by anatomy
# (`attach`) around its body piece, which is the root; the assembled picture is kept as an extra for comparison.
def en(rid, sheet, parts, variants=None, extras=None, dil=4, report=None, asm=None):
    ex = dict(extras or {})
    if asm is not None:
        ex["assembled"] = (None, asm, dil)
    SPECS[rid] = {"sheet": sheet, "dil": dil, "note": "first-pass layout by anatomy around the body piece (joints not tuned)", "parts": parts,
                  "variants": variants or {}, "extras": ex, "report": report or []}


def A(n, i, z, pv, p, at, **kw):
    return dict({"n": n, "i": i, "z": z, "pv": pv, "p": p, "at": at}, **kw)


def R(n, i, z, pv=(0.5, 0.5)):
    return {"n": n, "i": i, "z": z, "pv": pv, "p": None}


S1, S2, S3, S4, S6, S7 = ("enemies/en01_murkling_side_v2", "enemies/en02_barkshield_side_v2", "enemies/en03_murkangler_side_v2",
                          "enemies/en04_stiltmurk_side_v3", "enemies/en06_spinroot_side_v2", "enemies/en07_stumpguard_side_v2")


def murkling(rid, o, murk):
    wf, fo, bo, we, be, ey, ey2, tuft = o
    return en(rid, S1, [A("wing_far", wf[0], 3, (0.9, 0.3), "body", (0.30, 0.45)), A("foot_far", fo[1], 4, (0.5, 0.15), "body", (0.62, 0.97)), A("foot_near", fo[0], 4, (0.5, 0.15), "body", (0.40, 0.97)),
        R("body", bo, 5, (0.5, 0.9)), A("wing_near", we, 6, (0.85, 0.3), "body", (0.30, 0.55)), A("beak", be, 7, (0.15, 0.5), "body", (0.90, 0.42)),
        A("eye", ey, 8, (0.5, 0.5), "body", (0.84, 0.36))], {"eye": {"open": (None, ey, None), "alt": (None, ey2, None)}},
        {"tuft": (None, tuft, None)} if tuft else {})


murkling("en01_murkling_murk", ((0, 0), (7, 6), 1, 3, 2, 8, 9, None), True) if False else None
en("en01_murkling_murk", S1, [A("wing_far", 0, 3, (0.9, 0.3), "body", (0.30, 0.45)), A("foot_far", 7, 4, (0.5, 0.15), "body", (0.62, 0.97)), A("foot_near", 6, 4, (0.5, 0.15), "body", (0.40, 0.97)),
    R("body", 1, 5, (0.5, 0.9)), A("wing_near", 3, 6, (0.85, 0.3), "body", (0.30, 0.55)), A("beak", 2, 7, (0.15, 0.5), "body", (0.90, 0.42)),
    A("eye", 8, 8, (0.5, 0.5), "body", (0.80, 0.37))], {"eye": {"open": (None, 8, None), "blink": (None, 9, None)}},
   {"wisp_a": (None, 4, None), "wisp_b": (None, 10, None), "wisp_c": (None, 11, None), "wisp_d": (None, 12, None)}, asm=5,
   report=["the body picture (#01) carries the tuft; the loose wisps #04,#10-12 are extras"])
en("en01_murkling_freed", S1, [A("wing_far", 13, 3, (0.9, 0.3), "body", (0.30, 0.45)), A("foot_far", 20, 4, (0.5, 0.15), "body", (0.62, 0.97)), A("foot_near", 19, 4, (0.5, 0.15), "body", (0.40, 0.97)),
    R("body", 16, 5, (0.5, 0.9)), A("wing_near", 14, 6, (0.85, 0.3), "body", (0.30, 0.55)), A("beak", 17, 7, (0.15, 0.5), "body", (0.90, 0.42)),
    A("eye", 21, 8, (0.5, 0.5), "body", (0.80, 0.37)), A("tuft", 15, 2, (0.5, 0.9), "body", (0.45, 0.05))], {"eye": {"open": (None, 21, None), "closed": (None, 22, None)}},
   {"sparkle_a": (None, 23, None), "sparkle_b": (None, 24, None), "sparkle_c": (None, 25, None)}, asm=18,
   report=["the body #16 already has its tuft: the loose tuft #15 sits behind it (may double)"])
for rid, o in (("en02_barkshield_murk", (11, 9, 10, 7, 8, 2, 0, 4, 3, 6, 5, 1)), ("en02_barkshield_freed", (28, 26, 27, 24, 25, 20, 14, 21, 15, 22, 23, 19))):
    tail, lbf, lff, lbn, lfn, shell, head, head2, snout, crest, crest2, asm_i = o
    en(rid, S2, [A("tail", tail, 2, (0.9, 0.3), "shell", (0.05, 0.62)), A("leg_b_far", lbf, 3, (0.5, 0.08), "shell", (0.28, 0.88)), A("leg_f_far", lff, 3, (0.5, 0.08), "shell", (0.78, 0.88)),
        R("shell", shell, 7, (0.5, 0.5)), A("leg_b_near", lbn, 6, (0.5, 0.08), "shell", (0.22, 0.90)), A("leg_f_near", lfn, 6, (0.5, 0.08), "shell", (0.72, 0.90)),
        A("head", head, 8, (0.30, 0.75), "shell", (0.86, 0.62))], {"head": {"open": (None, head, None), "alt": (None, head2, None)}},
       {"snout": (None, snout, None), "crest": (None, crest, None), "crest_big": (None, crest2, None)}, asm=asm_i,
       report=["the snout (#03/#15) is a separate muzzle laid over the head's mouth (a lower jaw for the bite?); the crest sits on the shell"])
for rid, o in (("en03_murkangler_murk", (2, 4, 6, 7, 8, 9, 10, 5, 3, 11, 12)), ("en03_murkangler_freed", (20, 21, 23, 24, 25, 26, 27, 22, None, 28, 29))):
    body, tail, tail2, f1, f2, f3, f4, jaw, jaw2, eye, eye2 = o
    parts = [A("tail", tail, 2, (0.92, 0.5), "body", (0.03, 0.5)), A("fin_far", f1, 3, (0.9, 0.1), "body", (0.50, 0.45)), R("body", body, 5, (0.5, 0.5)),
             A("fin_near", f2, 6, (0.9, 0.1), "body", (0.52, 0.5)), A("jaw_low", jaw, 4, (0.1, 0.3), "body", (0.74, 0.74))]
    en(rid, S3, parts, {}, {"tail_b": (None, tail2, None), "fin_c": (None, f3, None), "fin_d": (None, f4, None), "eye_a": (None, eye, None), "eye_lid": (None, eye2, None)}, asm=None,
       report=["the picture #%02d is the whole fish (head, eye, lure and fin painted in): the parts are extra pictures for animation (tail, fins, jaw), they overlap the painted ones; the eye (#%02d/#%02d) is NOT fitted" % (body, eye, eye2)])
en("en04_stiltmurk_murk", S4, [A("stilt_far", 6, 3, (0.5, 0.1), "body", (0.50, 0.78)), R("body", 1, 20, (0.5, 0.5)), A("stilt_near", 5, 10, (0.5, 0.1), "body", (0.50, 0.78)),
    A("arm_far", 4, 10, (0.2, 0.1), "body", (0.62, 0.40)), A("arm_near", 3, 45, (0.2, 0.1), "body", (0.38, 0.40))],
   {}, {"head_loose": (None, 2, None), "antlers_loose": (None, 0, None), "wisp_a": (None, 7, None), "wisp_b": (None, 8, None), "wisp_c": (None, 9, None), "wisp_d": (None, 10, None)}, asm=None,
   report=["v3 sheet (v2 was front-facing). #01 is the body with its head; the stilts #05/#06 each have a belly bulb that duplicates it: the stilts are put under the body, overlapping",
           "the head #02 and antlers #00 are extras: they have a WHITE window (the ear/antler root is painted white, not transparent)"])
en("en04_stiltmurk_freed", S4, [A("stilt_far", 18, 3, (0.5, 0.1), "body", (0.50, 0.78)), R("body", 13, 20, (0.5, 0.5)), A("stilt_near", 17, 10, (0.5, 0.1), "body", (0.50, 0.78)),
    A("arm_far", 15, 10, (0.2, 0.1), "body", (0.62, 0.40)), A("arm_near", 14, 45, (0.2, 0.1), "body", (0.38, 0.40))],
   {}, {"head_loose": (None, 11, None), "antlers_loose": (None, 12, None), "wisp_a": (None, 16, None), "wisp_b": (None, 19, None), "wisp_c": (None, 20, None), "wisp_d": (None, 21, None)}, asm=None,
   report=["freed: #13 has a leaf wing on the back (painted into the body)"])
en("en06_spinroot_murk", S6, [R("body", 0, 20, (0.5, 0.95)), A("foot_far", 8, 10, (0.5, 0.2), "body", (0.62, 0.95)), A("foot_near", 7, 30, (0.5, 0.2), "body", (0.42, 0.95)),
    A("eye", 2, 44, (0.5, 0.5), "body", (0.80, 0.50)), A("mouth", 5, 44, (0.5, 0.5), "body", (0.93, 0.62))],
   {"eye": {"open": (None, 2, None), "angry": (None, 3, None)}, "mouth": {"shut": (None, 5, None), "open": (None, 6, None)}},
   {"roll_1": (None, 10, 1), "roll_2": (None, 11, 1), "roll_3": (None, 12, 1), "roll_4": (None, 13, 1), "spike_1": (None, 11, 4), "spike_2": (None, 12, 4), "spike_3": (None, 13, 4),
    "spike_4": (None, 14, 4), "spike_5": (None, 15, 4), "spike_6": (None, 16, 4), "wisp_a": (None, 4, 4), "wisp_b": (None, 17, 4)}, asm=1,
   report=["'body' (#00) is the whole ball with the face already painted: the eye/mouth pictures are overlays (position by anatomy, not fitted). Rolling frames: slice dil 1 #10-13 (dil 4 merges them in #09)"])
en("en06_spinroot_freed", S6, [R("body", 21, 20, (0.5, 0.95)), A("foot_far", 29, 10, (0.5, 0.2), "body", (0.62, 0.95)), A("foot_near", 28, 30, (0.5, 0.2), "body", (0.42, 0.95)),
    A("eye", 23, 44, (0.5, 0.5), "body", (0.80, 0.50)), A("mouth", 26, 44, (0.5, 0.5), "body", (0.93, 0.62))],
   {"eye": {"open": (None, 23, None), "happy": (None, 24, None)}, "mouth": {"shut": (None, 26, None), "open": (None, 27, None)}},
   {"roll_strip": (None, 35, 1), "spike_1": (None, 32, 4), "spike_2": (None, 33, 4), "spike_3": (None, 34, 4), "spike_4": (None, 36, 4), "spike_5": (None, 37, 4), "spike_6": (None, 38, 4),
    "wisp_a": (None, 39, 4), "wisp_b": (None, 40, 4), "wisp_c": (None, 42, 4), "wisp_d": (None, 43, 4), "sparkle": (None, 25, 4)}, asm=22,
   report=["freed rolling frames: one strip #35 (the 4 balls are one piece at dil 4)"])
en("en07_stumpguard", S7, [R("body", 0, 20, (0.5, 0.97)), A("face", 1, 44, (0.5, 0.5), "body", (0.62, 0.48)), A("bell", 11, 50, (0.5, 0.1), "body", (0.80, 0.18))],
   {"face": {"open": (None, 1, 1), "happy": (None, 2, 1), "open2": (None, 3, 1), "wink": (None, 4, 1)}, "bell": {"still": (None, 11, 1), "lit": (None, 12, 1)}},
   {"arm": (None, 5, 1), "foot": (None, 6, 1), "moss": (None, 7, 1), "glow_a": (None, 8, 1), "glow_b": (None, 9, 1), "glow_c": (None, 10, 1)}, dil=1,
   report=["ONE state only (no murk/freed rows): it never attacks (EN07). Pieces from the dil-1 slicing (faces, arm and foot are merged on the dil-4 list). The body #00 is the whole figure; face/bell are overlays by anatomy"])


# ---- TASK_23: the fox again. F2/F3 use the new head sheets (empty eye socket, loose ears, neck, five eyes); the old head, eyes, ears and
# duplicate tails are gone. The eyes are fur patches (same fur as the head): the socket centre is measured on the head picture.
def fox_legs(body_leg_ids, z0=10):
    ff, bf, fn, bn = body_leg_ids          # front far, back far, front near, back near (piece ids on the parts sheet)
    return [
        {"n": "leg_f_far", "i": ff, "z": z0, "pv": (0.5, 0.06), "p": "body", "at": (0.72, 0.60)},
        {"n": "leg_b_far", "i": bf, "z": z0 + 1, "pv": (0.55, 0.06), "p": "body", "at": (0.13, 0.58)},
        {"n": "leg_f_near", "i": fn, "z": 30, "pv": (0.5, 0.06), "p": "body", "at": (0.89, 0.60)},
        {"n": "leg_b_near", "i": bn, "z": 31, "pv": (0.55, 0.06), "p": "body", "at": (0.27, 0.58)}]


def fox_tail(ids, flip=True):
    t1, t2, t3 = ids
    return [{"n": "tail_1", "i": t1, "z": 8, "pv": (0.06, 0.5), "p": "body", "at": (0.04, 0.42), "flip": flip},
            {"n": "tail_2", "i": t2, "z": 7, "pv": (0.06, 0.5), "p": "tail_1", "at": (0.20, 0.5), "flip": flip},
            {"n": "tail_3", "i": t3, "z": 6, "pv": (0.06, 0.5), "p": "tail_2", "at": (0.20, 0.5), "flip": flip}]


EYE_NAMES = ["open", "wink", "wide", "narrow", "sleepy"]
# F1 (the old sheet: the head has a hollow eye AND a hollow ear): socket measured (231,152) 66x49, ear hole centre (138,75)
SPECS["fox_s1"]["parts"] = [p for p in SPECS["fox_s1"]["parts"] if p["n"] not in ("leg_f_far", "leg_b_far", "leg_f_near", "leg_b_near", "tail_1", "tail_2", "tail_3")] + fox_legs((6, 8, 5, 7)) + fox_tail((9, 10, 11))
SPECS["fox_s1"]["parts"].sort(key=lambda q: q["z"])
SPECS["fox_s1"]["report"] = ["F1: the head has a hollow EYE (measured, the eye pictures fit the socket) and a hollow EAR (filled by the ear pictures, scale 0.42)",
                             "the jaw (#03) is the muzzle with the nose, not a lower jaw: it is laid over the face"]

SPECS["fox_s2"] = {"sheet": "characters/fox_s2_parts_v1", "note": "fox stage 2: new head sheet (fox_s2_head_v2)",
    "parts": [{"n": "wing_far", "i": 9, "z": 5, "pv": (0.12, 0.85), "p": None}, {"n": "body", "i": 3, "z": 20, "pv": (0.5, 0.5), "p": None},
              {"n": "wing_near", "i": 8, "z": 6, "pv": (0.88, 0.85), "p": "body", "at": (0.58, 0.12)}] + fox_tail((10, 11, 12)) + fox_legs((5, 7, 4, 6)) + [
        {"n": "neck", "i": 4, "z": 34, "pv": (0.40, 0.92), "p": "body", "at": (0.90, 0.30), "sc": 0.50, "psheet": "characters/fox_s2_head_v2"},
        {"n": "head", "i": 3, "z": 40, "pv": (0.45, 0.80), "p": "neck", "at": (0.50, 0.10), "sc": 0.50, "psheet": "characters/fox_s2_head_v2"},
        {"n": "ear_far", "i": 2, "z": 39, "pv": (0.5, 0.92), "p": "head", "at": (0.50, 0.14), "sc": 0.50, "psheet": "characters/fox_s2_head_v2"},
        {"n": "ear_near", "i": 1, "z": 41, "pv": (0.5, 0.92), "p": "head", "at": (0.36, 0.14), "sc": 0.50, "psheet": "characters/fox_s2_head_v2"},
        {"n": "eye", "i": 6, "z": 44, "pv": (0.55, 0.52), "p": "head", "fit_in": "head", "psheet": "characters/fox_s2_head_v2", "eye_c": (196 / 346, 97 / 441), "escale": 1.0, "rel": True,
         "how": "the socket of the new head measured: centre (196,97), 59x56 px"}],
    "variants": {"eye": {nm: ("characters/fox_s2_head_v2", 6 + k, 4) for k, nm in enumerate(EYE_NAMES)}},
    "extras": {"head_with_ears": ("characters/fox_s2_head_v2", 0, 4), "muzzle": ("characters/fox_s2_head_v2", 5, 4), "charm": ("characters/fox_s2_eyes_charm_v1", 0, 4)},
    "report": ["head = the version WITHOUT ears (#03) + the two loose ears (#01, #02); the version with ears (#00) is an extra",
               "the muzzle/jaw (#05) is a loose muzzle that doubles the head's own muzzle: NOT used (a separate lower jaw is missing, see DECISION_QUEUE)",
               "the old head, eye, ear and the duplicate tails of fox_s2_parts_v1 / eyes_charm are dropped"]}
SPECS["fox_s3"] = {"sheet": "characters/fox_s3_parts_v1", "note": "fox stage 3: new head sheet (fox_s3_head_v2), loose crown",
    "parts": [{"n": "wing_far", "i": 8, "z": 5, "pv": (0.12, 0.5), "p": None}, {"n": "body", "i": 2, "z": 20, "pv": (0.5, 0.5), "p": None},
              {"n": "wing_near", "i": 7, "z": 6, "pv": (0.88, 0.5), "p": "body", "at": (0.56, 0.12)}] + fox_tail((9, 10, 11)) + fox_legs((4, 6, 3, 5)) + [
        {"n": "neck", "i": 1, "z": 34, "pv": (0.40, 0.92), "p": "body", "at": (0.90, 0.30), "sc": 0.50, "psheet": "characters/fox_s3_head_v2"},
        {"n": "head", "i": 0, "z": 40, "pv": (0.45, 0.80), "p": "neck", "at": (0.50, 0.08), "sc": 0.50, "psheet": "characters/fox_s3_head_v2"},
        {"n": "ear_far", "i": 3, "z": 39, "pv": (0.5, 0.75), "p": "head", "at": (0.35, 0.22), "sc": 0.36, "psheet": "characters/fox_s3_head_v2"},
        {"n": "ear_near", "i": 2, "z": 41, "pv": (0.5, 0.75), "p": "head", "at": (0.37, 0.22), "sc": 0.36, "psheet": "characters/fox_s3_head_v2"},
        {"n": "crown", "i": 4, "z": 46, "pv": (0.5, 0.80), "p": "head", "at": (0.40, 0.08), "sc": 0.28, "psheet": "characters/fox_s3_head_v2"},
        {"n": "eye", "i": 6, "z": 44, "pv": (0.55, 0.52), "p": "head", "fit_in": "head", "psheet": "characters/fox_s3_head_v2", "eye_c": (338 / 532, 210 / 615), "escale": 1.0, "rel": True,
         "how": "the socket of the new head measured: centre (338,210), ~51x41 px (detected, may be a little off)"}],
    "variants": {"eye": {nm: ("characters/fox_s3_head_v2", 6 + k, 4) for k, nm in enumerate(EYE_NAMES)}},
    "extras": {"muzzle": ("characters/fox_s3_head_v2", 5, 4), "tail_big": ("characters/fox_s3_eyes_tail_crown_v1", 5, 4)},
    "report": ["head #00 has an EMPTY ear hole: the ears (#02,#03) fill it (scale 0.38, by eye); the crown (#04) is the LOOSE crown on the head (the old painted-on crown is gone with the old head)",
               "the neck piece is the long wedge (#01): the head sheet's neck; the head picture already has a short neck ruff",
               "the loose muzzle (#05) doubles the head's muzzle: not used (see DECISION_QUEUE: lower jaw)"]}
for st in ("fox_s1",):
    SPECS[st]["variants"] = {"eye": {nm: ({"fox_s1": "characters/fox_s1_eyes_charm_v1"}[st], 1 + k, 4) for k, nm in enumerate(EYE_NAMES)}}

if __name__ == "__main__":
    ids = sys.argv[1:] or list(SPECS)
    for rid in ids:
        m = build(rid, SPECS[rid])
        print("%-26s %2d parts  %s" % (rid, len(m["parts"]), ("| " + " ; ".join(m["unplaced"])[:160]) if m["unplaced"] else ""))
