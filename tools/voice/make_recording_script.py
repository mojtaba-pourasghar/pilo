#!/usr/bin/env python3
"""
فیلم‌نامهٔ ضبط و سند متن صدا را از game_v4/data/voice/voice_lines.json می‌سازد:

    python3 tools/voice/make_recording_script.py

خروجی:
  docs/voice/RECORDING_SCRIPT.md        برای گوینده‌ها و کارگردان صدا (به تفکیک شخصیت، با لحن)
  docs/voice/recording_list.csv         برای استودیو: شناسه، نام فایل، شخصیت، متن، رویداد، وضعیت
  docs/dialogue/CH01_VOICE_SCRIPT.md    سند متن نهایی فصل ۱ (به ترتیب مرحله) + فهرست متن‌های بی‌صدا

منبع حقیقت tools/voice/ch01_lines.py است (از آن data/voice/voice_lines.json ساخته می‌شود)؛ این فایل‌ها را دستی ویرایش نکنید.
"""
import csv
import glob
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
GAME = os.path.join(ROOT, "game_v4")
SRC = os.path.join(GAME, "data", "voice", "voice_lines.json")
STRINGS = os.path.join(GAME, "data", "strings_fa.json")
OUT = os.path.join(ROOT, "docs", "voice")
DOC = os.path.join(ROOT, "docs", "dialogue", "CH01_VOICE_SCRIPT.md")
RECORDED = os.path.join(GAME, "audio", "voice")
sys.path.insert(0, HERE)
import ch01_lines as C  # noqa: E402

WHO_FA = {"hero": "قهرمان", "grandfather": "پدربزرگِ جوان", "pilo": "پیلو", "narrator": "راوی",
          "grandpa": "بابابزرگ (تلفنی)", "verdlin": "Verdlin", "antlerion": "Antlerion", "murk": "Murk"}


def fa(n: int) -> str:
    return str(n).translate(str.maketrans("0123456789", "۰۱۲۳۴۵۶۷۸۹"))


def have(name: str) -> bool:
    base = name.rsplit(".", 1)[0]
    return any(os.path.exists(os.path.join(RECORDED, base + e)) for e in (".mp3", ".ogg", ".wav"))


def recording_script(data: dict) -> None:
    lines, cues, chars = data["lines"], data.get("cues", []), data.get("characters", {})
    fmt = data.get("format", {})
    tts_path = os.path.join(OUT, "tts_generated.json")
    tts = set()
    if os.path.exists(tts_path):
        tts = {k + ".mp3" for k in json.load(open(tts_path, encoding="utf-8")).get("files", {})}
    os.makedirs(OUT, exist_ok=True)
    md = [
        "# فیلم‌نامهٔ ضبط صدای «نگهبانان زمان» — فصل ۱",
        "",
        "> خودکار از `game_v4/data/voice/voice_lines.json` ساخته می‌شود (`python3 tools/voice/make_recording_script.py`). "
        "متن‌ها را در `tools/voice/ch01_lines.py` اصلاح کنید و `python3 tools/voice/sync_ch01_strings.py && "
        "python3 tools/voice/build_voice_lines.py` را بزنید.",
        "",
        "## مخاطب",
        "",
        "کودکان و نوجوانان ۸ تا ۱۵ سال. جمله‌ها کوتاه‌اند (حداکثر ۱۲ کلمه)؛ واضح و شمرده بخوانید. فارسی محاوره‌ای روشن، بدون لهجهٔ غلیظ.",
        "**نام قهرمان هرگز گفته نمی‌شود** (بازیکن نامش را عوض می‌کند). نام‌های لاتین در گفتار: Antlerion «آنتلِریون»، Verdlin «وِردلین»، "
        "Noctyr «نُکتیر»، Murk «مورک».",
        "",
        "## مشخصات فنی",
        "",
        "- هر جمله یک فایل جدا با **دقیقاً** نام ستون «فایل» (نقطه‌های شناسه زیرخط می‌شوند: `ch01.lv02.a.1` ← `ch01_lv02_a_1`).",
        "- ضبط: WAV، ۴۸ کیلوهرتز، ۲۴ بیت، مونو، اتاق بی‌پژواک، فاصلهٔ ثابت از میکروفون؛ از هر جمله دو برداشت.",
        "- تحویل: `tools/voice/import_recordings.sh <پوشه>` ← MP3 مونو %s kbps، بلندی %s LUFS، %s ms سکوت اول و %s ms آخر در `game_v4/audio/voice/`."
        % (fmt.get("bitrateKbps", 96), fmt.get("loudnessLufs", -16), fmt.get("silenceMs", {}).get("head", 80), fmt.get("silenceMs", {}).get("tail", 150)),
        "- بازی خودش `game_v4/audio/voice/<شناسه>.ogg|mp3|wav` را اگر باشد پخش می‌کند؛ وگرنه فقط زیرنویس.",
        "- حداکثر یک خط در ۱۰ ثانیه؛ هیچ خط بیش از ۱٫۵ ثانیه روی کنش مهم نمی‌افتد.",
        "",
        "تعداد کل جمله‌ها: **%s** · صداهای بی‌کلام: **%s**" % (fa(len(lines)), fa(len(cues))),
        "",
    ]
    for who, meta in chars.items():
        items = [l for l in lines if l["who"] == who]
        if not items:
            continue
        md += ["## %s — %s جمله" % (meta.get("name", who), fa(len(items))), "", "*شخصیت:* %s" % meta.get("about", ""), "",
               "*لحن:* %s" % meta.get("tone", ""), ""]
        if meta.get("placed") is False:
            md += ["*توجه:* هنوز صفحه‌ای در بازی این خط‌ها را پخش نمی‌کند (هاب).", ""]
        md += ["| # | فایل | متن | لحن | کجا پخش می‌شود |", "|---|---|---|---|---|"]
        for i, l in enumerate(items, 1):
            md.append("| %s | `%s` | %s | %s | %s |" % (fa(i), os.path.basename(l["file"]), l["text"], l.get("tone", ""), l.get("event", "")))
        md.append("")
    if cues:
        md += ["## صداهای بی‌کلام (Antlerion، Murk، نوزاد پیلو) — %s مورد" % fa(len(cues)), "",
               "TTS ندارند؛ با ضبط، آواز یا ساخت دستی. فایل: `game_v4/audio/voice/<شناسه با زیرخط>.ogg`.", "",
               "| # | فایل | توضیح | شخصیت | کجا پخش می‌شود |", "|---|---|---|---|---|"]
        for i, c in enumerate(cues, 1):
            md.append("| %s | `%s` | %s | %s | %s |" % (fa(i), os.path.basename(c["file"]), c["about"], WHO_FA.get(c["who"], c["who"]), c["event"]))
        md.append("")
    open(os.path.join(OUT, "RECORDING_SCRIPT.md"), "w", encoding="utf-8").write("\n".join(md))

    with open(os.path.join(OUT, "recording_list.csv"), "w", encoding="utf-8-sig", newline="") as f:
        w = csv.writer(f)
        w.writerow(["id", "file", "who", "text", "event", "recorded"])           # recorded: yes | tts | no
        for l in lines:
            name = os.path.basename(l["file"])
            w.writerow([l["id"], name, l["who"], l["text"], l.get("event", ""),
                        "tts" if name in tts and have(name) else ("yes" if have(name) else "no")])
        for c in cues:
            w.writerow([c["id"], os.path.basename(c["file"]), c["who"], "(بی‌کلام) " + c["about"], c["event"], "yes" if have(os.path.basename(c["file"])) else "no"])
    print("%d lines + %d cues -> docs/voice/RECORDING_SCRIPT.md, recording_list.csv" % (len(lines), len(cues)))


def script_doc(data: dict) -> None:
    lines, cues = data["lines"], data.get("cues", [])
    strings = json.load(open(STRINGS, encoding="utf-8"))
    chars = data["characters"]
    out = [
        "# فصل ۱ — متن نهایی صداگذاری و دیالوگ (نسخهٔ ۶ دسامبر ۲۰۲۶)",
        "",
        "> جایگزین `CH01_SCENARIO_AND_DIALOGUE.md`. **منبع یگانه:** `tools/voice/ch01_lines.py` ← `strings_fa.json` (متن نمایش‌داده‌شده، کلید = شناسه) "
        "و `game_v4/data/voice/voice_lines.json` (استودیو). این سند خودکار ساخته می‌شود؛ دستی ویرایش نکنید.",
        "> قواعد: حداکثر ۱۲ کلمه · فارسی محاوره‌ای ۸–۱۵ سال · حداکثر یک خط صوتی در ۱۰ ثانیه · فقط آنچه از تصویر پیدا نیست · "
        "**نام قهرمان در صدا گفته نمی‌شود** · بدون خشونت (دشمن «اسیر دود» است و آزاد می‌شود) · «Tikkit» و «ساعتک» نیست. "
        "همهٔ نام‌ها `NEEDS_OWNER_APPROVAL`.",
        "",
        "## ۱) شخصیت‌ها و صدا",
        "",
        "| شخصیت | شناسه | خط | صدای آواشو | سرعت | لحن |", "|---|---|---|---|---|---|",
    ]
    for who, m in chars.items():
        n = len([l for l in lines if l["who"] == who])
        out.append("| %s | `%s` | %s | %s | %s | %s |" % (m["name"], who, fa(n), m.get("speaker", ""), m.get("speed", ""), m.get("tone", "")))
    for who, m in data.get("nonverbal", {}).items():
        n = len([c for c in cues if c["who"] == who])
        out.append("| %s | `%s` | %s صدای بی‌کلام | — | — | %s |" % (m["name"], who, fa(n), m["about"]))
    pilo = len([c for c in cues if c["who"] == "pilo"])
    if pilo:
        out.append("| (پیلو: بی‌کلام) | `pilo` | %s صدای بی‌کلام | — | — | نوزاد روباه |" % fa(pilo))
    out += ["", "## ۲) خطوط به ترتیب بازی", ""]
    groups = {}
    for l in lines:
        parts = l["id"].split(".")
        key = parts[1] if not parts[1].startswith("lv") else parts[1] + "." + parts[2]
        groups.setdefault(key, []).append(l)
    titles = {"intro": "آغاز بازی (راوی)", "birth": "تولد پیلو (کات‌سین)", "end": "پایان فصل (سه تابلو)", "hub": "هاب (تلفن؛ هنوز صفحه ندارد)"}
    order = ["intro", "birth"] + ["lv%02d.%s" % (n, p) for n in range(1, 9) for p in "ab"] + ["end", "hub"]
    for key in order:
        items = groups.get(key, [])
        if not items:
            continue
        if key.startswith("lv"):
            n, p = int(key[2:4]), key[-1]
            lid = "ch01_l%d_%s" % (n, p)
            title = "مرحلهٔ %s — %s (%s)" % (fa(n), strings.get("lvname_" + lid, ""), "قدیم" if p == "a" else "جدید")
        else:
            title = titles[key]
        out += ["### " + title, "", "| شناسه | شخصیت | متن | رویداد | لحن |", "|---|---|---|---|---|"]
        for l in items:
            out.append("| `%s` | %s | %s | %s | %s |" % (l["id"], chars[l["who"]]["name"], l["text"], l["event"], l["tone"]))
        for c in cues:
            if c["id"].startswith("ch01." + key + "."):
                out.append("| `%s` | %s | *(بی‌کلام)* %s | %s | — |" % (c["id"], WHO_FA.get(c["who"], c["who"]), c["about"], c["event"]))
        out.append("")
    out += ["## ۳) متن‌هایی که امروز در بازی نشان داده می‌شوند ولی صدا ندارند (فقط زیرنویس)", "",
            "راهنمای عملی، هدف مرحله، بنر رویداد و خبر کارهای اثرگذار (`deeds`) دستورند نه گفتگو؛ پس عمداً بی‌صدا ماندند "
            "(حذف نشدند). اگر مالک صدا برای آن‌ها خواست، یک ردیف به `ch01_lines.py` اضافه شود.", ""]
    for n in range(1, 9):
        for p in "ab":
            lid = "c1_l%d%s" % (n, p)
            hints = [strings[k] for k in sorted(strings) if k.startswith(lid + "_s") and re.fullmatch(lid + r"_s\d", k)]
            goal = strings.get(lid + "_goal", "")
            if goal or hints:
                out += ["**مرحلهٔ %s %s** — هدف: %s" % (fa(n), "قدیم" if p == "a" else "جدید", goal)]
                out += ["- " + h for h in hints]
                out.append("")
    other = [("deed_*", [k for k in strings if k.startswith("deed_")]),
             ("c1_l8b_act*", [k for k in strings if k.startswith("c1_l8b_act")]),
             ("آموزش `tut_*`", [k for k in strings if k.startswith("tut_")]),
             ("راهنمای `v4_hint_*`", [k for k in strings if k.startswith("v4_hint_")]),
             ("هشدارهای دیگر", [k for k in ("ouch", "glyph_done", "glyph_wrong", "fox_lit_ledge", "v4_need_key", "v4_key", "v4_golden", "v4_egg") if k in strings])]
    out += ["**دیگر متن‌های درون‌بازی بی‌صدا:**", ""]
    for name, keys in other:
        out.append("- %s: %s متن" % (name, fa(len(keys))))
    out += ["", "## ۴) آمار", "", "- خط گفتاری: **%s** · بی‌کلام: **%s**" % (fa(len(lines)), fa(len(cues)))]
    for who, m in chars.items():
        out.append("- %s: %s" % (m["name"], fa(len([l for l in lines if l["who"] == who]))))
    out += ["", "## ۵) هنوز لازم است", "",
            "- خطوط فصل‌های ۲ تا ۱۵ (و Orlyn، Rippa و دیگران) هنگام ساخت هر فصل به `ch01_lines.py` (یا فایل فصل) افزوده شود.",
            "- صفحهٔ هاب (تلفن بابابزرگ): طرح ندارد؛ `ch01.hub.*` فقط آماده است.",
            "- پیرمرد برگی و قارچ‌شاه (در سناریوی کلان) هنوز در مرحله‌های ساخته‌شده نیستند؛ خطی برایشان نوشته نشد.",
            "- آواز Antlerion، زمزمهٔ Murk و صدای نوزاد پیلو: ضبط/ساخت دستی.", ""]
    os.makedirs(os.path.dirname(DOC), exist_ok=True)
    open(DOC, "w", encoding="utf-8").write("\n".join(out))
    print("docs/dialogue/CH01_VOICE_SCRIPT.md written")


def main():
    data = json.load(open(SRC, encoding="utf-8"))
    recording_script(data)
    script_doc(data)


if __name__ == "__main__":
    main()
