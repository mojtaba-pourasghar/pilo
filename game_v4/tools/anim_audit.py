#!/usr/bin/env python3
"""anim_audit (TASK_27 rows 9, 15): every creature of level 1 must be a V3 part rig (data/rig_<name>.json made by build_rig_v3.py,
pieces from art/rig3/<name>/), not a still picture. Reports each creature type used by ch01_l1_a/b and its rig status."""
import os, sys, json

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
# creature type -> manifest it must have
NEEDS = {"grandfather": "rig_grandfather", "arsam": "rig_arsam", "murkling": "rig_murkling", "barkshield": "rig_barkshield",
         "smoke_fish": "rig_smoke_fish", "pilo": "rig_pilo", "guard": "rig_guardian",
         "murkling_big": "rig_murkling", "murkling_moth": "rig_murkling", "murkmoth": "rig_bat"}
used = set(["grandfather", "arsam", "pilo"])
for lid in ["ch01_l1_a", "ch01_l1_b"]:
    d = json.load(open(os.path.join(ROOT, "data", "levels", lid + ".json"), encoding="utf-8"))
    for e in d.get("enemies", []):
        used.add(e[0])
    for p in d["props"]:
        t = p.get("type", "")
        if "guard" in t:
            used.add("guard")
        if "fish" in t:
            used.add("smoke_fish")
bad = 0
for who in sorted(used):
    m = NEEDS.get(who, "rig_" + who)
    path = os.path.join(ROOT, "data", m + ".json")
    v3 = False
    if os.path.exists(path):
        parts = json.load(open(path))["parts"]
        v3 = all("rig3" in (p.get("file") or list(p["variants"].values())[0]["file"]) for p in parts.values())
    ok = v3
    if not ok:
        bad += 1
    print("%s %-12s %s" % ("ok  " if ok else "STILL", who, ("V3 rig " + m + ".json") if ok else "no V3 part rig (" + m + ".json)"))
print("anim_audit: %d creature types, %d without a V3 part rig" % (len(used), bad))
sys.exit(1 if bad else 0)
