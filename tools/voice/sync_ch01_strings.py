#!/usr/bin/env python3
"""strings_fa.json را از tools/voice/ch01_lines.py همگام می‌کند (کلید = شناسهٔ خط).

    python3 tools/voice/sync_ch01_strings.py            # فقط strings_fa.json را همگام کن
    python3 tools/voice/sync_ch01_strings.py --migrate  # (یک‌بار) کلیدهای قدیمی را در مرحله‌ها/اسکریپت‌ها هم عوض کن
"""
import glob
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
GAME = os.path.join(ROOT, "game_v4")
sys.path.insert(0, HERE)
import ch01_lines as C  # noqa: E402

STRINGS = os.path.join(GAME, "data", "strings_fa.json")
WHO_IN_LEVEL = {"hero": "hero", "grandfather": "grandfather", "pilo": "fox", "verdlin": "fox", "narrator": "fox"}


def sync_strings() -> None:
    d = json.load(open(STRINGS, encoding="utf-8"))
    for old in C.OLD_KEYS:
        d.pop(old, None)
    for line in C.LINES:
        d[line[0]] = line[2]
    with open(STRINGS, "w", encoding="utf-8") as f:
        json.dump(d, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print("strings_fa.json: %d keys (%d voiced lines)" % (len(d), len(C.LINES)))


def migrate() -> None:
    by_id = {l[0]: l for l in C.LINES}
    files = (glob.glob(os.path.join(GAME, "data", "levels", "*.json")) + glob.glob(os.path.join(GAME, "tools", "gen_l*.py")) +
             glob.glob(os.path.join(GAME, "tools", "levels", "*.py")) + glob.glob(os.path.join(GAME, "tools", "*.gd")) +
             glob.glob(os.path.join(GAME, "scripts", "**", "*.gd"), recursive=True))
    n = 0
    for path in files:
        s0 = s = open(path, encoding="utf-8").read()
        for old, new in C.OLD_KEYS.items():
            if '"%s"' % old not in s:
                continue
            who = WHO_IN_LEVEL[by_id[new][1]]

            def ev(m):
                at = C.OVERRIDE_AT.get(new, m.group(1).strip())
                return '{"at": %s, "who": "%s", "line": "%s"}' % (at, who, new)
            s = re.sub(r'\{\s*"at":\s*([^,}]+?),\s*"who":\s*"\w+",\s*"line":\s*"%s"\s*\}' % re.escape(old), ev, s)
            s = s.replace('"%s"' % old, '"%s"' % new)
        if "ch01_l1_b" in os.path.basename(path) and '"ch01.lv01.b.1"' not in s and '"story_events": [' in s:
            s = s.replace('"story_events": [', '"story_events": [{"at": 400, "who": "hero", "line": "ch01.lv01.b.1"}, ', 1)
        if s != s0:
            open(path, "w", encoding="utf-8").write(s)
            n += 1
            print("  patched", os.path.relpath(path, ROOT))
    print("%d files patched" % n)


if __name__ == "__main__":
    sync_strings()
    if "--migrate" in sys.argv:
        migrate()
