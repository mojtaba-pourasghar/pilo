#!/usr/bin/env python3
"""run_all_checks (TASK_27 + TASK_28 A): every control tool in one table. GREEN needs all of them AND a person's look at the
screenshots of the level as it is now.
  python tools/run_all_checks.py                      run everything (opens a game window for the picture checks)
  python tools/run_all_checks.py --reviewed "notes"   after LOOKING at the overlay shots: remember that this state was seen
Screenshots go to <repo>/../pilo_review/scene_shots (outside git). GODOT env var overrides the Godot console exe."""
import subprocess, sys, os, glob, hashlib, json, shutil

os.environ["OWNER_MENU"] = "0"      # Q170: no test menu in the checks and their pictures

T = os.path.dirname(os.path.abspath(__file__))
G = os.path.dirname(T)
SHOTS = os.path.normpath(os.path.join(G, "..", "..", "pilo_review", "scene_shots"))
STAMP = os.path.join(T, "scene_review.json")
GODOT = os.environ.get("GODOT", r"C:\Programs\Godot_v4.3-stable_win64.exe\Godot_v4.3-stable_win64_console.exe")


def state():
    """what the pictures show: level data, scripts and level art"""
    h = hashlib.sha1()
    files = glob.glob(os.path.join(G, "data", "levels", "ch01_l1_*.json")) + glob.glob(os.path.join(G, "scripts", "**", "*.gd"), recursive=True) \
        + glob.glob(os.path.join(G, "art", "l1", "**", "*.png"), recursive=True)
    for f in sorted(files):
        h.update(os.path.relpath(f, G).replace("\\", "/").encode())
        h.update(open(f, "rb").read().replace(b"\r\n", b"\n"))
    return h.hexdigest()


def row(name, code, last):
    print("%-22s %s  %s" % (name, "OK  " if code == 0 else "FAIL", last), flush=True)
    return code != 0


def run(name, cmd):
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", cwd=G, timeout=900)
    except (OSError, subprocess.TimeoutExpired) as e:
        return row(name, 1, str(e))
    lines = [l for l in r.stdout.splitlines() if name.split()[0] in l] or r.stdout.strip().splitlines() or [""]
    return row(name, r.returncode, lines[-1])


if len(sys.argv) > 1 and sys.argv[1] == "--reviewed":
    if len(sys.argv) < 3 or not os.path.exists(os.path.join(SHOTS, "index.json")):
        sys.exit("say what you saw: --reviewed \"...\" (after a run that made the screenshots)")
    json.dump({"state": state(), "notes": sys.argv[2]}, open(STAMP, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("recorded")
    sys.exit(0)

bad = False
for t in ["art_alpha_check", "terrain_seam_check", "anim_audit", "soft_audit", "collision_visual_check"]:
    bad |= run(t, [sys.executable, os.path.join(T, t + ".py")])
shutil.rmtree(SHOTS, ignore_errors=True)
game = [GODOT, "--path", G, "--fixed-fps", "60", "-s"]
bad |= run("contact_check", game + ["res://tests/contact_check.gd", "--", "--shots=" + SHOTS.replace("\\", "/")])
bad |= run("water_check", game + ["res://tests/water_check.gd"])
bad |= run("pause_click_check", game + ["res://tests/pause_click_check.gd"])
bad |= run("rock_check", game + ["res://tests/rock_check.gd"])
bad |= run("story_first_time_check", game + ["res://tests/story_first_time_check.gd"])
bad |= run("scene_white_check", [sys.executable, os.path.join(T, "scene_white_check.py"), SHOTS])
seen = json.load(open(STAMP, encoding="utf-8")) if os.path.exists(STAMP) else {}
ok = seen.get("state") == state()
bad |= row("screenshot_review", 0 if ok else 1, ("seen: " + seen["notes"]) if ok else "the screenshots of this state were NOT looked at (%s)" % SHOTS)
sys.exit(1 if bad else 0)
