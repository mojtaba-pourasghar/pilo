#!/usr/bin/env python3
"""run_all_checks (TASK_27): runs every control tool and prints a table; exit 1 if any fails.  python tools/run_all_checks.py"""
import subprocess, sys, os
T = os.path.dirname(os.path.abspath(__file__))
tools = ["art_alpha_check", "terrain_seam_check", "ground_contact_check", "anim_audit", "soft_audit", "collision_visual_check"]
res = {}
for t in tools:
    r = subprocess.run([sys.executable, os.path.join(T, t + ".py")], capture_output=True, text=True)
    res[t] = r.returncode
    last = (r.stdout.strip().splitlines() or [""])[-1]
    print("%-24s %s   %s" % (t, "OK  " if r.returncode == 0 else "FAIL", last))
sys.exit(1 if any(res.values()) else 0)
