# صداهای سطح — فهرست برای جایگزینی با ضبط واقعی (TASK_34 ردیف ۹)

اکنون همهٔ این فایل‌ها **ساختهٔ خود پروژه‌اند** (`tools/audio/synth_surfaces.py`، بدون ضبط، بدون مجوز شخص ثالث؛ ثبت در `docs/audio/sound_sources.json` → `game_v4.surfaces`). کیفیتشان جانگهدار است. Freesound برای دانلود کلید API می‌خواهد و این نشست کلید ندارد؛ پس فایل واقعی دانلود نشد.

**جایگزینی:** فایل ضبط‌شده را با **همان نام** (ogg، مونو، ۴۴.۱kHz، ۰٫۱۵–۰٫۵ ثانیه، بدون سکوت اول) در `audio_in/sfx/` بگذارید؛ پس از بازبینی به `game_v4/audio/sfx/` منتقل و منبع/مجوزش (CC0 یا CC-BY با نام سازنده) در `sound_sources.json` ثبت می‌شود.

| نام فایل | سطح | جست‌وجوی پیشنهادی (Freesound، فقط CC0/CC-BY) |
|---|---|---|
| `step_grass_0..2`، `land_grass` | علف | footstep grass soft, boots on grass |
| `step_stone_0..2`، `land_stone` | سنگ/صخره | footstep stone boots, footstep rock |
| `step_wood_0..2`، `land_wood` | چوب (پل، شاخه، کنده، طناب‌بالابر) | footstep wooden bridge, footsteps wood planks |
| `step_dirt_0..2`، `land_dirt` | خاک (غار قفس) | footstep dirt path, footsteps soil |
| `step_mud_0..2`، `land_mud` | گل | footstep mud squelch |
| `step_snow_0..2`، `land_snow` | برف | footstep snow crunch |
| `step_water_0..2`، `land_water` | آب کم‌عمق | footstep shallow water splash |
| `swim_0..2` | شنا (یک ضربهٔ دست) | swimming stroke water |
| `splash` | افتادن در آب عمیق | body splash into water |
| (کمبود) `fox_whimper` | نالهٔ سایهٔ پیلو در B | fox whimper, small fox cry |

**کجا پخش می‌شوند:** `level.gd` — `surface_under()` (آب از روی حوض؛ وگرنه نوع/نام هنرِ سطح زیر پا: rock/stone ← سنگ، log/branch/bridge/stump/rope ← چوب؛ زمین برهنه بر پایهٔ محیط: باز = علف، `l1_cage` = خاک، `l1_trunk` = چوب). قدم هر ۱۵۰px دویدن، فرود با سرعت > ۳۵۰، شنا هر ۰٫۶۲ث حرکت، `splash` هنگام ورود به آب. رنگ گرد زیر پا به‌ازای سطح؛ در آب/برف/گل با هر قدم پاشش کوچک.

**آزمون:** `game_v4/tests/surface_sound_check.gd` (فایل‌ها، مجوز، تشخیص سطح در A و B).
