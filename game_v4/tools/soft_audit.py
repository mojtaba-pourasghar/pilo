#!/usr/bin/env python3
"""soft_audit (TASK_27 rows 21, 22): backgrounds are assembled from part kits (data/scene_kits/<env>.json), not monolithic pictures;
vines are SoftChain objects. Reports each level-1 environment and whether its kit exists."""
import os, sys, json

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
envs = set()
for lid in ["ch01_l1_a", "ch01_l1_b"]:
    d = json.load(open(os.path.join(ROOT, "data", "levels", lid + ".json"), encoding="utf-8"))
    for z in d["zones"]:
        envs.add(z[1])
bad = 0
for e in sorted(envs):
    ok = os.path.exists(os.path.join(ROOT, "data", "scene_kits", e + ".json"))
    bad += 0 if ok else 1
    print("%s %-10s %s" % ("ok  " if ok else "MONO", e, "scene kit present" if ok else "background is still a monolithic picture (no data/scene_kits/%s.json)" % e))
soft = os.path.exists(os.path.join(ROOT, "scripts", "l1", "soft_chain.gd"))
if not soft:
    bad += 1
print("%s SoftChain %s" % ("ok  " if soft else "MISS", "present" if soft else "scripts/l1/soft_chain.gd not written"))
print("soft_audit: %d environments, %d problems" % (len(envs), bad))
sys.exit(1 if bad else 0)
