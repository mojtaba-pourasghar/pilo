# موسیقی و صدا — بریف (۸ دسامبر ۲۰۲۶)
**قانون:** هر منو/صفحه موسیقی و صدای رابط دارد؛ هیچ صفحه‌ای ساکت نیست. موسیقی با ابزار دارای **مجوز تجاری** ساخته یا خریده شود (مثلاً Suno/Udio با پلن پولی) و منبع/مجوز در `docs/audio/sound_sources.json` ثبت شود. فایل‌ها را مالک در `audio_in/music/` و `audio_in/sfx/` می‌گذارد (mp3/ogg/wav)، ۴۴٫۱ kHz، **لوپ‌شونده بدون سکوت ابتدا/انتها**.
## موسیقی (پرامپت انگلیسی برای ابزار موسیقی؛ بی‌کلام؛ ۶۰ تا ۹۰ ثانیه لوپ)
| فایل | کاربرد | پرامپت |
|---|---|---|
| `music_menu.mp3` | منوی اصلی | whimsical warm orchestral folk, music box and soft clock ticks, harp, light strings, hopeful and magical, 90 BPM, instrumental, seamless loop |
| `music_story.mp3` | داستان | gentle storybook piano with soft strings and glockenspiel, tender, mysterious, 70 BPM, instrumental, loop |
| `music_map.mp3` | نقشهٔ فصل | calm adventurous acoustic guitar, flute and light percussion, curious, 95 BPM, instrumental, loop |
| `music_a_forest.mp3` | A: جنگل رنگین، پنهان‌کاری | playful tiptoe stealth music, pizzicato strings, woodwinds, soft marimba, 100 BPM, light and fun for kids, instrumental, loop |
| `music_a_chase.mp3` | A: تعقیب | exciting driving chase, staccato strings, hand drums, brass stabs, 140 BPM, adventurous not scary, instrumental, loop |
| `music_pond.mp3` | برکه/زیرآب | dreamy underwater harp and flute, bubbly textures, shimmering, 75 BPM, instrumental, loop |
| `music_b_grey.mp3` | B: جنگل خاکستری | misty melancholic yet hopeful, soft cello, glass bells, light pads, 80 BPM, instrumental, loop |
| `music_b_cave.mp3` | B: غار بند دودی | tense but gentle mystery, low drone, tiny bells, soft taiko, 85 BPM, kid-friendly, instrumental, loop |
| `music_b_home.mp3` | B: خانه/شب/صبح | tender lullaby, warm guitar and celesta, glowing sunrise, 65 BPM, instrumental, loop |
| `jingle_win.mp3` | پیروزی (۵ ثانیه) | short bright magical fanfare with chimes and strings, 5 seconds |
| `jingle_fail.mp3` | شکست (۳ ثانیه) | short soft descending chime, gentle, 3 seconds |
| `jingle_star.mp3` | ستاره (۲ ثانیه) | sparkling harp glissando with a bell, 2 seconds |
## افکت‌های رابط و بازی (کوتاه، قابل‌پخش)
کلیک دکمه، برگشت، باز/بسته‌شدن پنل، قفل‌باز، سکه، الماس، قلب، ستاره، صندوق‌بازشدن، تیک شمارش، «برو!»، شروع مرحله (گونگ نرم)، رسیدن به صحنهٔ تازه، دویدن (چمن/سنگ/چوب)، پرش، فرود، گرفتن پیچک، خش‌خش برگ/علف، شنا (پاشش ورود/خروج، حباب)، شنل پهن‌شدن، چکش، تیر کمان، برخورد، **آزادشدن دشمن** (زنگ نورانی)، پیلو (خوشحال، ترسیده، خوردن، خواب)، قارچ‌فنر، پل‌پنهان ظاهر می‌شود، اهرم، در.
## رفتار در کد (Claude Code)
بین موسیقی‌ها کراس‌فید ۱–۲ ثانیه؛ پایین‌آوردن موسیقی هنگام راوی/دیالوگ (ducking)؛ تغییر موسیقی با صحنه (A: جنگل→برکه→تعقیب؛ B: خاکستری→غار→خانه)؛ تنظیمات: ولوم موسیقی و صدا جدا، بی‌صدا؛ شروع صدا فقط پس از اولین لمس (قانون مرورگر/اندروید).
