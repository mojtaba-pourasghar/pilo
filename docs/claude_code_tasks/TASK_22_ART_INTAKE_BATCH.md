# TASK_22 — پردازش دستهٔ هنر تازه (۶ دسامبر ۲۰۲۶)
فقط پردازش و آماده‌سازی؛ بدون تغییر گیم‌پلی. مسیر: `white_to_alpha.py` ← `art_proc/` ← `slice_sheet.py` ← مانیفست ریگ `game_v4/data/rig_*.json` ← `game_v4/art/`.
## فایل‌ها (art_in)
- **همراه روباه:** `characters/fox_s1_parts_v2.png`، `fox_s1_eyes_charm_v1.png` (بررسی کن چشم‌ها روی سر جدید می‌نشینند؛ اگر نه گزارش بده)، `fox_s2_parts_v1.png`، `fox_s2_eyes_charm_v1.png`، `fox_s3_parts_v1.png`، `fox_s3_eyes_tail_crown_v1.png` (تاجِ روی سر F3 دو بار هست: یکی نقاشی‌شده روی سر و یکی جدا؛ فقط یکی را به‌کار ببر و گزارش بده)، `fox_fx_v1.png`، `items/fox_egg_v1.png`.
- **Verdlin:** `characters/verdlin_side_v2.png`. **Antlerion:** `enemies/antlerion_side_v2.png`.
- **دشمن‌ها:** `en01_murkling_side_v2`، `en02_barkshield_side_v2`، `en03_murkangler_side_v2`، `en04_stiltmurk_side_v3` (نسخهٔ v3؛ v2 روبه‌رو بود و کنار گذاشته شود)، `en05_murkmoth_side_v2`، `en06_spinroot_side_v2`، `en07_stumpguard_side_v2`.
- **جمع‌شدنی‌ها:** `ui_v4/pickups_v4.png`. **صحنه‌ساز:** `items/setpiece_waterfall_v1` (فقط آبشار و اهرم)، `setpiece_waterfall_side_v1`، `setpiece_rootcave_v1`، `setpiece_giant_tree_v1`، `setpiece_mushroom_valley_v1`، `setpiece_hidden_garden_v1`، `setpiece_guardian_lair_side_v1`؛ `fx/ambient_creatures_v1`، `weather_hazards_v1`، `weather_hazards_b_v1`.
- **فهرست‌نکن/کنار بگذار:** `setpiece_guardian_lair_v1.png` و ایزومتریک‌ها (مجرا/دریچهٔ `setpiece_waterfall_v1`).
## خروجی
۱) هر شیت برش‌خورده در `art_proc/ch01/...` با نام‌گذاری ترتیب خواندن؛ ۲) مانیفست ریگ برای روباه (۳ مرحله)، Verdlin، Antlerion (۳ حالت) و ۷ دشمن (Murk و آزادشده)؛ ۳) فهرست `docs/ART_ASSET_INDEX_CH01.md` که هر قطعه را به فایل نگاشت می‌کند؛ ۴) contact sheet تصویری از هر ریگ (jpg) برای بازبینی من؛ ۵) گزارش مواردی که خوب جا نیفتاد. کامیت و پوش؛ ویدیو نه.
