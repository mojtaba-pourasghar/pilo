#!/usr/bin/env python3
"""Builds game_v4/data/voice/voice_lines.json — every line a character says in chapter 1 — for tools/voice-studio.

    python3 tools/voice/build_voice_lines.py

Source of truth: tools/voice/ch01_lines.py (ids, speakers, texts, vowelled forms, events). The game reads the same
texts from game_v4/data/strings_fa.json (key = line id; `tools/voice/sync_ch01_strings.py` keeps them equal) and plays
game_v4/audio/voice/<id with dots as underscores>.ogg|mp3|wav when the clip exists (Sfx.play_voice), otherwise only the subtitle.

  - lines : spoken lines {id, file, who, text, spoken, level, kind, event, tone}
  - cues  : wordless sounds (Antlerion's song, Murk's murmur, the newborn fox) — not given to the TTS; recorded/made by hand
  - spoken: tools/voice/spoken_fa.json {written text -> vowelled form}. The studio edits it; a form already there is kept,
            the form in ch01_lines.py only seeds texts that have none yet.
The studio reads "characters" (voice + rate); tools/voice/make_recording_script.py builds docs/voice/RECORDING_SCRIPT.md from this file.
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import ch01_lines as C  # noqa: E402

OUT = os.path.join(ROOT, "game_v4", "data", "voice", "voice_lines.json")
SPOKEN_FILE = os.path.join(HERE, "spoken_fa.json")
STRINGS = os.path.join(ROOT, "game_v4", "data", "strings_fa.json")

KIND = {"intro": "story", "birth": "story", "end": "chapter_end", "hub": "hub"}
MARKS = re.compile("[ًَُِّْ]")


def file_of(line_id: str) -> str:
    return "voice/%s.mp3" % line_id.replace(".", "_")


def level_and_kind(line_id: str):
    parts = line_id.split(".")
    if parts[1].startswith("lv"):
        return int(parts[1][2:]), "level_" + parts[2]
    return 0, KIND.get(parts[1], "story")


def fit_zwnj(text: str, spoken: str) -> str:
    """The hand-written vowelled form may lack the half-spaces (ZWNJ) of the text; put them back so both have the same letters."""
    out, i, j = [], 0, 0
    while i < len(text) and j < len(spoken):
        if MARKS.match(spoken[j]):
            out.append(spoken[j])
            j += 1
        elif text[i] == "\u200c" and spoken[j] != "\u200c":
            out.append("\u200c")
            i += 1
        elif spoken[j] == "\u200c" and text[i] != "\u200c":
            j += 1
        elif text[i] == spoken[j]:
            out.append(spoken[j])
            i += 1
            j += 1
        else:
            return spoken
    out.extend(c for c in spoken[j:] if MARKS.match(c))
    return "".join(out) if i == len(text) else spoken


def clean_event(event: str) -> str:
    return re.sub(r"\s*\(x[^)]*\)", "", event)


def latin_free(text: str) -> str:
    return re.sub(r"[A-Za-z]+", "", MARKS.sub("", text))


def main():
    spoken_map = json.load(open(SPOKEN_FILE, encoding="utf-8")) if os.path.exists(SPOKEN_FILE) else {}
    previous = {}
    if os.path.exists(OUT):
        previous = {l["id"]: l for l in json.load(open(OUT, encoding="utf-8")).get("lines", [])}
    strings = json.load(open(STRINGS, encoding="utf-8"))

    lines, problems = [], []
    for line_id, who, text, spoken, event, tone, *_ in C.LINES:
        if who not in C.CHARACTERS:
            problems.append("%s: unknown speaker %s" % (line_id, who))
        words = len(text.replace("…", " ").replace("؛", " ").split())
        if words > 12:
            problems.append("%s: %d words (max 12)" % (line_id, words))
        if strings.get(line_id) != text:
            problems.append("%s: strings_fa.json differs (run sync_ch01_strings.py)" % line_id)
        spoken_map.setdefault(text, fit_zwnj(text, spoken) if not re.search("[A-Za-z]", text) else spoken)
        spoken = spoken_map[text]
        if latin_free(spoken).replace(" ", "") != latin_free(text).replace(" ", "") and not re.search("[A-Za-z]", text):
            problems.append("%s: the vowelled form has other letters than the text" % line_id)
        if "آرسام" in text:
            problems.append("%s: says the hero's name" % line_id)
        level, kind = level_and_kind(line_id)
        entry = {"id": line_id, "file": file_of(line_id), "who": who, "text": text, "spoken": spoken_map[text],
                 "level": level, "kind": kind, "event": clean_event(event), "tone": tone}
        if C.CHARACTERS[who].get("placed") is False:
            entry["placed"] = False                       # no screen plays it yet (hub)
        old = previous.get(line_id, {})
        if old.get("stale_audio") or (old.get("text") not in (None, text)):
            entry["stale_audio"] = True                   # the clip on disk says something else: re-record
        lines.append(entry)
    cues = [{"id": i, "file": file_of(i).replace(".mp3", ".ogg"), "who": w, "about": about, "event": event}
            for i, w, about, event in C.CUES]

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump({
            "note": "Built by tools/voice/build_voice_lines.py from tools/voice/ch01_lines.py. Only 'spoken' (TTS respelling) may be "
                    "edited in the studio; it is kept in tools/voice/spoken_fa.json and survives rebuilds.",
            "characters": {k: {kk: vv for kk, vv in v.items() if kk != "placed"} for k, v in C.CHARACTERS.items()},
            "nonverbal": C.CHARACTERS_NONVERBAL,
            "format": {"bitrateKbps": 96, "loudnessLufs": -16, "silenceMs": {"head": 80, "tail": 150}},
            "lines": lines,
            "cues": cues,
        }, f, ensure_ascii=False, indent=1)
        f.write("\n")
    with open(SPOKEN_FILE, "w", encoding="utf-8") as f:
        json.dump(dict(sorted(spoken_map.items(), key=lambda kv: kv[0])), f, ensure_ascii=False, indent=1)
        f.write("\n")
    per = {}
    for l in lines:
        per[l["who"]] = per.get(l["who"], 0) + 1
    print("%d lines + %d cues -> %s" % (len(lines), len(cues), os.path.relpath(OUT, ROOT)))
    for who, n in per.items():
        print("  %-12s %d" % (who, n))
    if problems:
        print("PROBLEMS:")
        for p in problems:
            print("  -", p)
        sys.exit(1)


if __name__ == "__main__":
    main()
