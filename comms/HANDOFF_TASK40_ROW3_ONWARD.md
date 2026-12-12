# تحویل کار: TASK_40 از ردیف ۳ به بعد (نیمه‌کاره، ۱۲ دسامبر)

## پرامپت برای Claude بعدی (کپی کن)
```
git pull کن. CLAUDE.md (بندهای ۱۶–۲۶)، docs/claude_code_tasks/TASK_40_UNDERWATER_STORY_TWO_KEYS_DEC12.md، بخش «بازنویسی ۱۲ دسامبر» در docs/narrative/CH01_L1_PUZZLES_AND_SURVIVAL.md، Q98–Q103 در comms/DECISION_QUEUE.md و comms/HANDOFF_TASK40_ROW3_ONWARD.md را بخوان. کار را از ردیف ۳ TASK_40 (تیغ نور، B) ادامه بده: اول بخش «کار مانده در ردیف ۳» همین فایل را تمام کن (اتصال، داده، رشته‌ها، ربات، عکس)، بعد ردیف ۴ (هشت‌پا + octopus_check)، ردیف ۵ (کلید ۲ در سه فضا)، ردیف ۷ (پاسخ Q97 در Q98)، سپس Q90 و Q87. هر ردیف: کامیت «گام N: …» جدا + پوش + بخش کارنامه + عکس واقعی بازی + ربات A/B بدون شکست + floating/collision/deadend/coverage/seam/alive. هر تضاد را در DECISION_QUEUE (Q104 به بعد) بپرس. گزارش نهایی فارسی و صادقانه با فهرست «چه چیزی انجام نشد».
```

## وضعیت (کامیت‌شده تا گام ۶۳)
- گام ۶۰ هنر، ۶۱ ردیف ۶ (پاسدار قفس، آینه‌ها، قفل دوکلیدی)، ۶۲ ردیف ۱ (آب/اکسیژن)، ۶۳ ردیف ۲ (مروارید A) تمام و تست‌شده‌اند.
- **ردیف ۳ نیمه‌کاره و تست‌نشده است** (کامیت «گام ۶۴ WIP»): فقط پارس سالم است.

## کار مانده در ردیف ۳ (تیغ نور)
ساخته‌شده (کد، بدون تست/اتصال):
- `scripts/l1/l1_blade.gd` (`L1Bl`): `HollowLog` (کندهٔ توخالی با تیغ، با `l1_bladekeeper` جلویش مانع)، `BladeKeeper` (مه کوچک ۰٫۷×، نوار ۳ مرحله، گلولهٔ مه، `scare()` از زنگ، `hit()` تیر = یک مرحله)، `Bell` (قارچ زنگ، آونگ، `hit()` با دست یا تیر، حلقه‌های موج، همهٔ نگهبان‌های تا ۱۱۰۰px فرار می‌کنند).
- `hero_body.gd`: `blade`، `slash_t`، `slash()` (گروه `l1_bladeable` با `blade_center()`/`blade_hit(hero)` — برای ردیف ۴).
- `act_pose.gd`: کنش `slash`؛ `hero_view.gd`: `_blade_view()` (تیغ در دست + کمان نور).
- `hud_v4.gd`: دکمهٔ `blade_btn` (آیکن `art/l1/uw/blade_icon.png`)، فقط وقتی `hero.blade`.
- صدا: `tools/audio/synth_blade.py` → `audio/sfx/bell_ring.ogg`، `blade.ogg` (ساختهٔ خودمان؛ در `docs/audio/sound_sources.json` ثبت کن).

باید انجام شود:
1. `l1.gd` make: بعد از `L1P.make` زنجیر `L1Bl.make` را اضافه کن (انواع `l1_hollowlog`, `l1_bladekeeper`, `l1_bell`). `godot --headless --import`.
2. رشته‌ها در `data/strings_fa.json`: `hud_blade` («ببُر»)، `b_line_blade_guarded`، `b_line_bladekeeper_hit` (با `{n}`)، `b_line_bladekeeper_bell`، `b_line_bladekeeper_free`، `b_line_bell_far`، `b_line_blade_got`، `b_goal_blade` + `hint_`/`hintstuck_` آن.
3. `level.gd`: `on_puzzle_step("blade")` (بنر + هدف)؛ `GOAL_STEPS["b"]` شامل `b_goal_blade` (پیش از غواصی)؛ `l1_hints.gd` COMMENTS و `target()` (زنگ ← کنده).
4. داده B (`ch01_l1_b.json`، دستی یا با `tools/levels/task40_b.py`): کندهٔ توخالی روی تپهٔ B حدود x 1700–2600 (تپه سربالایی: ground ۷۴۰)، نگهبان تیغ جلوی دهانهٔ کنده، قارچ زنگ **پایین‌تر روی شیب و دور** (بازیکن از دور با تیر یا نزدیک با دست بزند). قانون ۱۷: همه به زمین تکیه کنند؛ قانون ۲۳: تیر در مسیر اصلی کم.
5. `tests/blade_check.gd` (تیغ ← دکمه، نگهبان مانع، زنگ فراری می‌دهد، ۳ تیر هم می‌شود)، `tests/l1_bot.gd` گام B (تیغ پیش از غواصی)، عکس‌ها با اسکریپت مثل `tests/pearl_shot.gd`، `docs/screens/task40/03_blade/`، HINTS_L1، art_gaps (زنگ = `en07_stumpguard/bell*.png`، کنده = `n/log_side`، قارچ = `mush_red_on`)، کارنامه.
6. کامیت «گام ۶۵: TASK_40 ردیف ۳ …».

## ردیف‌های بعد
- ردیف ۴: لانهٔ هشت‌پا از هنر `art/octo/` و `art/l1/uw/` (کلید ۱ از ته چاله به طاقچه؛ بازو او را می‌گیرد، اکسیژن تندتر؛ ۳ برش زمان‌بندی‌شده روی حلقه‌های مه با `slash()` + گروه `l1_bladeable`؛ بدون تیغ ۵ تیر به چشم‌ها؛ قطع‌نشدن بازو — قانون ۴)، `octopus_check`.
- ردیف ۵: کلید ۲ در سه فضا (`art/l1/k2/*`)، seed + سنگ‌نگاره، دو جای غلط با سرنخ/تیر/سکه، فهرست ترتیب صحنه‌های B در گزارش.
- ردیف ۷: پاسخ Q97 (در Q98). سپس Q90 و Q87.

## نکات فنی
- B: JSON را مستقیم ویرایش کن؛ `tools/levels/ch01_l1_b.py` را دوباره اجرا نکن.
- فیزیک ۱۲۰Hz؛ آب z=7 (پراپ داخل آب z≥8)؛ سر در آب = `global_position+(0,-70)`.
- ربات: `bash /tmp/runbots.sh` (اگر نبود: `LEVEL=ch01_l1_b DEEDS_PATH=/tmp/x.json FREE_MODE=1 KEY_SEED=1 godot --headless --fixed-fps 60 -s res://tests/l1_bot.gd`).
- مسائل باز برای گزارش: آرسام دهان puff ندارد (Q102)؛ نی در کمربند زیر آب کم دیده می‌شود؛ `seam_pixel_check` کف تیرهٔ غار را نمی‌خواند؛ ۸–۹ نقطهٔ مردهٔ انتهای باغ A از قبل بوده؛ آینه/سنگ‌نگاره جانگهدارند (Q101).
