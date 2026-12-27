#!/usr/bin/env python3
"""baseline_check (TASK_42 row 3, docs/GAME_SYSTEMS_BASELINE.md §3): the 21 shared systems, checked for ONE level.

  python tools/baseline_check.py ch01_l1_b                 every row
  python tools/baseline_check.py ch01_l1_b --rows 1,4,8    only these rows
  python tools/baseline_check.py ch01_l1_b --reviewed 2 "what was seen"     a person looked (rows that only eyes can judge)

A row is OK only when it has a check that REALLY plays this level and every one of its checks passes. A tool that only plays another
level counts as NOCOVER (never as a pass). Exit code 0 only when all asked rows are OK. GODOT env var overrides the Godot console exe.
Photos go to <repo>/../pilo_review/baseline/<level> (outside git)."""
import glob, hashlib, json, os, re, shutil, subprocess, sys, tempfile

T = os.path.dirname(os.path.abspath(__file__))
G = os.path.dirname(T)
STAMP = os.path.join(T, "baseline_review.json")


def godot():
    for c in (os.environ.get("GODOT"), shutil.which("godot4"), shutil.which("godot"),
              r"C:\Programs\Godot_v4.3-stable_win64.exe\Godot_v4.3-stable_win64_console.exe"):
        if c and os.path.exists(c):
            return c
    sys.exit("Godot not found: set the GODOT environment variable")


L1A, L1B = "ch01_l1_a", "ch01_l1_b"
L1 = {L1A, L1B}
ANY = None        # does not depend on the level
LV = "param"      # reads the LEVEL environment variable

# (kind, name, covers)   kind: tscn | gd | draw (needs a window) | py | shots (photos of this level, then an image tool)
ROWS = [
    (1, "physics and collision", [("gd", "floating_check", LV), ("gd", "collision_visual_check", LV)]),
    (2, "camera", [("manual", "photos of the level", ANY), ("shots", "coverage_check", LV)]),
    (3, "movement and jump", [("bot", "l1_bot", L1)]),
    (4, "backgrounds, no seams", [("shots", "coverage_check", LV), ("shots", "seam_pixel_check", LV)]),
    (5, "living world", [("draw", "alive_check", L1)]),
    (6, "no white", [("py", "art_alpha_check", ANY), ("shots", "scene_white_check", LV)]),
    (7, "sound", [("gd", "surface_sound_check", L1)]),
    (8, "hearts", [("tscn", "damage_check", L1), ("tscn", "projectile_hit_check", LV)]),
    (9, "death and continue", [("draw", "death_window_click_check", {L1A, L1B, "ch01_l2_a", "ch01_l2_b", "ch01_l3_a", "ch01_l3_b", "ch01_l4_a", "ch01_l4_b", "ch01_l5_a", "ch01_l5_b", "ch01_l6_a", "ch01_l6_b", "ch01_l7_a", "ch01_l7_b", "ch01_l8_a", "ch01_l8_b"})]),
    (10, "arrows", [("tscn", "ammo_check", L1)]),
    (11, "swim and oxygen", [("tscn", "drown_check", L1)]),
    (12, "hiding and enemies", [("gd", "hide_chase_check", {L1A}, "l1_bush"), ("tscn", "enemy_check", ANY)]),
    (13, "guardian and puzzle", [("bot", "l1_bot", L1)]),
    (14, "scarcity and side paths", [("tscn", "scarcity_check", L1)]),
    (15, "hints", [("manual", "docs/HINTS and photos", ANY)]),
    (16, "actions on the same rig", [("tscn", "part_alignment_check", ANY)]),
    (17, "interface", [("manual", "HUD photos", ANY)]),
    (18, "loading and story", [("manual", "photos", ANY)]),
    (19, "shop and economy", [("tscn", "economy_check", ANY), ("tscn", "shop_check", ANY), ("tscn", "companion_check", ANY)]),
    (20, "old/new pair (deeds)", [("tscn", "deed_check", LV)]),
    (21, "reset and debug", [("draw", "reset_click_check", ANY)]),
]

# TASK_45: the V6 levels (level 2 and on) have their own player and checks for these rows. A row not listed here is checked as above:
# where only a level-1 tool exists it stays NOCOVER (never counted as a pass).
V6 = {"ch01_l2_a", "ch01_l2_b", "ch01_l3_a", "ch01_l3_b", "ch01_l4_a", "ch01_l4_b", "ch01_l5_a", "ch01_l5_b", "ch01_l6_a", "ch01_l6_b", "ch01_l7_a", "ch01_l7_b", "ch01_l8_a", "ch01_l8_b"}
L2 = {"ch01_l2_a", "ch01_l2_b"}
L3A = {"ch01_l3_a"}        # TASK_46: L3-A has its own player (tests/l3a_bot.gd)
L3B = {"ch01_l3_b"}        # TASK_46 part B: L3-B has its own player (tests/l3b_bot.gd)
L3 = L3A | L3B
L4A = {"ch01_l4_a"}        # TASK_47 part A: L4-A has its own player (tests/l4a_bot.gd)
L4B = {"ch01_l4_b"}        # TASK_47 part B: L4-B has its own player (tests/l4b_bot.gd)
L5A = {"ch01_l5_a"}        # TASK_48 part A: L5-A has its own player (tests/l5a_bot.gd)
L5B = {"ch01_l5_b"}        # TASK_48 part B: L5-B has its own player (tests/l5b_bot.gd)
L6A = {"ch01_l6_a"}        # TASK_49 part A: L6-A has its own player (tests/l6a_bot.gd)
L6B = {"ch01_l6_b"}        # TASK_49 part B: L6-B has its own player (tests/l6b_bot.gd)
L7A = {"ch01_l7_a"}        # TASK_50 part A: L7-A has its own player (tests/l7a_bot.gd)
L7B = {"ch01_l7_b"}        # TASK_50 part B: L7-B has its own player (tests/l7b_bot.gd)
L8A = {"ch01_l8_a"}        # TASK_51 part A: L8-A has its own player (tests/l8a_bot.gd)
L8B = {"ch01_l8_b"}        # TASK_51 part B: L8-B has its own player (tests/l8b_bot.gd)
ECON = [("tscn", "economy_check", ANY), ("tscn", "shop_check", ANY), ("tscn", "companion_check", ANY)]
V6_ROWS = {
    5: [("draw", "alive_check", LV)],
    7: [("gd", "surface_sound_check", LV)],
    8: [("tscn", "damage_check", LV), ("tscn", "projectile_hit_check", LV)],
    10: [("tscn", "ammo_check", LV)],
    11: [("tscn", "drown_check", LV), ("gd", "swim_wait_check", V6)],
    12: [("gd", "hide_chase_check", LV, "l1_bush"), ("tscn", "enemy_check", ANY), ("gd", "murkling_blue_check", L3A, "level=ch01_l3_a")],
    2: [("manual", "photos of the level", ANY), ("shots", "coverage_check", LV), ("gd", "camera_pan_check", L3A, "level=ch01_l3_a")],
    15: [("manual", "docs/HINTS and photos", ANY), ("gd", "deadend_check", V6)],
    14: [("tscn", "scarcity_check", LV)],
    3: [("bot", "v6_bot", L2), ("bot", "l3a_bot", L3A), ("bot", "l3b_bot", L3B), ("bot", "l4a_bot", L4A), ("bot", "l4b_bot", L4B), ("bot", "l5a_bot", L5A), ("bot", "l5b_bot", L5B), ("bot", "l6a_bot", L6A), ("bot", "l6b_bot", L6B), ("bot", "l7a_bot", L7A), ("bot", "l7b_bot", L7B), ("bot", "l8a_bot", L8A), ("bot", "l8b_bot", L8B)],
    13: [("gd", "arena_check", ANY), ("gd", "party_modes_check", LV), ("bot", "v6_bot", L2), ("bot", "l3a_bot", L3A), ("bot", "l3b_bot", L3B), ("bot", "l4a_bot", L4A), ("bot", "l4b_bot", L4B), ("bot", "l5a_bot", L5A), ("bot", "l5b_bot", L5B), ("bot", "l6a_bot", L6A), ("bot", "l6b_bot", L6B), ("bot", "l7a_bot", L7A), ("bot", "l7b_bot", L7B), ("bot", "l8a_bot", L8A), ("bot", "l8b_bot", L8B), ("gd", "ritual_check", L8A), ("gd", "treasure_check", L5B, "v6_treasure"), ("gd", "treasure_check", L3 | L4A | L4B | L6A | L6B | L7A | L7B | L8A | L8B, "v6_treasure"), ("gd", "treasure_check", L5A, "v6_helper_zone"), ("gd", "gutter_check", L5A, "v6_gutters"), ("gd", "solutions_check", L4A | L4B | L6A | L6B, "key=solutions"), ("gd", "hubmap_check", L4A, "key=hubmap"), ("gd", "beat_check", L4A, "v6_beat"), ("gd", "helper_zone_check", L4A | L4B | L6B, "v6_helper_zone"), ("gd", "flood_check", L3A, "level=ch01_l3_a"), ("gd", "swap_required_check", ANY), ("gd", "role_gate_check", ANY)],
    16: [("tscn", "part_alignment_check", ANY), ("gd", "pilo_size_check", V6)],
    19: ECON + [("gd", "purchase_gate_check", ANY), ("gd", "helper_upgrade_check", ANY)],
    20: [("tscn", "deed_check", LV, "pair_built"), ("gd", "piece_check", ANY), ("gd", "chain_check", ANY)],
}


def state(level):
    h = hashlib.sha1()
    files = [os.path.join(G, "data", "levels", level + ".json")] + glob.glob(os.path.join(G, "scripts", "**", "*.gd"), recursive=True)
    for f in sorted(files):
        if os.path.exists(f):
            h.update(open(f, "rb").read().replace(b"\r\n", b"\n"))
    return h.hexdigest()


SAVES = {"EC_PATH": "economy", "DEEDS_PATH": "deeds", "PROGRESS_PATH": "progress", "PIECES_PATH": "pieces", "CARDS_PATH": "cards",
         "STORY_PATH": "story_seen", "PROFILE_PATH": "profile", "SETTINGS_PATH": "settings", "DAILY_PATH": "daily",
         "TUTORIAL_PATH": "tutorial"}


def safe_saves():
    """a fresh throw-away folder of save files (outside git and outside the player's user://)"""
    d = os.path.join(tempfile.gettempdir(), "pilo_baseline_saves")
    shutil.rmtree(d, ignore_errors=True)
    os.makedirs(d, exist_ok=True)
    return {k: os.path.join(d, v + ".json").replace("\\", "/") for k, v in SAVES.items()}


def run(cmd, level=None, extra=None):
    env = dict(os.environ)
    env.update(safe_saves())        # (Q127: no tool writes the player's own save; a tool may still point at its own file)
    env["OWNER_MENU"] = "0"         # (Q170: the owner's test menu is on by default in the editor; robots never meet it)
    env.update(extra or {})
    env.pop("LEVEL", None)          # (LEVEL only for the tools that read it: set elsewhere it changes how the game starts)
    if level:
        env["LEVEL"] = level
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", cwd=G, env=env, timeout=900)
    except (OSError, subprocess.TimeoutExpired) as e:
        return 1, str(e)
    out = r.stdout + r.stderr
    lines = [l.strip() for l in out.splitlines() if l.strip()]
    key = [l for l in lines if re.search(r"FAIL|checks|OK|findings|photos|dead=|failures=|floating", l) and "leaked" not in l]
    code = r.returncode
    if "SCRIPT ERROR" in out:
        code = code or 1
    return code, (key or lines or [""])[-1][:110]


def shots(level):
    """photos every 400 px along the level, with the clear colour magenta (so a hole shows)"""
    d = os.path.normpath(os.path.join(G, "..", "..", "pilo_review", "baseline", level))
    shutil.rmtree(d, ignore_errors=True)
    data = json.load(open(os.path.join(G, "data", "levels", level + ".json"), encoding="utf-8"))
    end = int(data.get("exit", [max(data.get("bounds", [6000]))])[0])
    xs = ",".join(str(x) for x in range(300, end + 1, 400))
    if data.get("shots"):                 # (TASK_47: a hub of floors one above another: its own bands of [x, y])
        xs = ",".join("%d:%d" % (int(p[0]), int(p[1])) for p in data["shots"])
    # Q147: a fixed clock - fixed 60 fps steps (each photo 2.0 s of game time after the hero and the camera are placed, not
    # wall-clock time), one key seed, and level_shot seeds the random numbers before each photo: the same photo every run
    extra = {"KEY_SEED": os.environ.get("KEY_SEED", "1")}
    if level in V6:
        extra["NO_INTRO"] = "1"                              # (else level 2's windows cover every photo)
    run([godot(), "--rendering-driver", "opengl3", "--resolution", "1280x720", "--fixed-fps", "60", "--path", G,
         "-s", "res://tests/level_shot.gd", "--",
         "--level=" + level, "--xs=" + xs, "--out=" + d.replace("\\", "/"), "--clear", "--fixclock"]
        + (["--nohud"] if level in V6 else []) + (["--ytag"] if data.get("shots") else []),
        extra=extra)
    return d


def check(kind, name, level, cache, per_level=False):
    g = godot()
    base = [g, "--path", G, "--fixed-fps", "60"]
    if kind == "py":
        return run([sys.executable, os.path.join(T, name + ".py")])
    if kind == "gd":
        return run(base + ["--headless", "-s", "res://tests/%s.gd" % name], level)
    if kind == "tscn":
        return run(base + ["--headless", "res://tests/%s.tscn" % name], level if per_level else None)
    if kind == "draw":
        return run(base + ["--rendering-driver", "opengl3", "--resolution", "1280x720", "-s", "res://tests/%s.gd" % name],
                   level if per_level else None)
    if kind == "bot":
        return run(base + ["--headless", "-s", "res://tests/%s.gd" % name, "--", "--quiet"], level)
    if kind == "shots":
        if "dir" not in cache:
            cache["dir"] = shots(level)
        if not glob.glob(os.path.join(cache["dir"], "s_*.png")):
            return 1, "no photos were taken"
        args = ["--any"] if name == "seam_pixel_check" else []
        return run([sys.executable, os.path.join(T, name + ".py"), cache["dir"]] + args)
    return 1, "?"


def has_prop(level, kind):
    if kind == "pair_built":              # TASK_47: an A part's deed is seen in its B pair: n/a until that B is built on V6 (L4-B comes later)
        b = level[:-2] + "_b" if level.endswith("_a") else level
        bd = json.load(open(os.path.join(G, "data", "levels", b + ".json"), encoding="utf-8"))
        return level.endswith("_b") or "party" in bd or level not in V6
    if kind.startswith("level="):         # (a check of one level's own thing: n/a elsewhere, said out loud)
        return level == kind[6:]
    data = json.load(open(os.path.join(G, "data", "levels", level + ".json"), encoding="utf-8"))
    if kind.startswith("key="):           # (step 113: a key of the level's data or of one of its props, e.g. hubmap, solutions)
        k = kind[4:]
        return k in data or any(k in p for p in data.get("props", []))
    return any(p.get("type") == kind for p in data.get("props", []))


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    level = sys.argv[1]
    if not os.path.exists(os.path.join(G, "data", "levels", level + ".json")):
        sys.exit("no such level: " + level)
    seen = json.load(open(STAMP, encoding="utf-8")) if os.path.exists(STAMP) else {}
    if "--reviewed" in sys.argv:
        i = sys.argv.index("--reviewed")
        seen.setdefault(level, {})[sys.argv[i + 1]] = {"state": state(level), "notes": sys.argv[i + 2]}
        json.dump(seen, open(STAMP, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
        print("recorded")
        return 0
    only = [int(x) for x in sys.argv[sys.argv.index("--rows") + 1].split(",")] if "--rows" in sys.argv else None
    cache, done, bad = {}, {}, 0
    print("baseline_check %s" % level)
    for num, title, checks in ROWS:
        if only and num not in only:
            continue
        if level in V6:
            checks = V6_ROWS.get(num, checks)
        notes, ok = [], True
        for kind, name, covers, *needs in checks:
            if needs and not has_prop(level, needs[0]):      # (said out loud: the level has nothing of the kind this tool looks at)
                notes.append("n/a %s: %s" % (name, "only for " + needs[0][6:] if needs[0].startswith("level=") else
                             "its B pair is not built on V6 yet (said in the report)" if needs[0] == "pair_built" else "no %s in the level's data" % needs[0]))
                continue
            if kind == "manual":
                s = seen.get(level, {}).get(str(num))
                good = bool(s) and s["state"] == state(level)
                ok &= good
                notes.append("seen: " + s["notes"] if good else "MANUAL not reviewed (%s)" % name)
                continue
            if kind == "missing":
                ok = False
                notes.append("MISSING tool %s" % name)
                continue
            if covers not in (ANY, LV) and level not in covers:
                if any(c[0] == kind and c[2] not in (ANY, LV) and level in c[2] for c in checks):
                    continue                                 # (another player of the same kind plays this level: L2 / L3-A)
                ok = False
                notes.append("NOCOVER %s plays only %s" % (name, "/".join(sorted(covers))))
                continue
            if (kind, name) not in done:
                done[(kind, name)] = check(kind, name, level, cache, covers == LV or name == "death_window_click_check")
            code, last = done[(kind, name)]
            ok &= code == 0
            notes.append("%s %s: %s" % ("ok" if code == 0 else "FAIL", name, last))
        bad += not ok
        print("%2d %-28s %s  %s" % (num, title, "OK  " if ok else "FAIL", " | ".join(notes)), flush=True)
    print("%d row(s) not OK" % bad)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
