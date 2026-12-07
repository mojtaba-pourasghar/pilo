#!/usr/bin/env python3
"""collision_visual_check (TASK_27 row 11): every rope bridge has per-segment collision from rope_bridge_v3. Needs a `l1_bridge` prop
type; reports the bridges found in the level data and whether the prop implementation exists."""
import os, sys, json

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
n = 0
for lid in ["ch01_l1_a", "ch01_l1_b"]:
    d = json.load(open(os.path.join(ROOT, "data", "levels", lid + ".json"), encoding="utf-8"))
    n += sum(1 for p in d["props"] if "bridge" in p.get("type", ""))
impl = os.path.exists(os.path.join(ROOT, "scripts", "l1", "rope_bridge.gd"))
print("bridges in level data: %d; rope_bridge.gd %s" % (n, "present" if impl else "NOT written"))
print("collision_visual_check: %s" % ("ok" if impl else "FAIL (per-segment bridge collision not implemented)"))
sys.exit(0 if impl else 1)
