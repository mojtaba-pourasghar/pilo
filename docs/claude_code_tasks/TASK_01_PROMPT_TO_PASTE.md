# پرامپتی که به Claude Code می‌دهی (کپی کن)

```
تو Claude Code هستی و روی پروژهٔ «نگهبانان زمان» (Godot 4.3، پوشهٔ game_v4/) کار می‌کنی. اول `git pull` بزن، بعد این فایل‌ها را به ترتیب بخوان: CLAUDE.md، docs/claude_code_tasks/TASK_01_SPEC_RIG_ANIMATION_COMBAT.md (قرارداد کار؛ همهٔ بخش‌هایش را اجرا کن)، docs/PRODUCTION_SOURCE_OF_TRUTH.md، docs/art_prompts/ART_MOTION_SYSTEM.md.

مسئله: مالک نمونهٔ وب (prototype_web/) را بازی کرد و گفت حرکت آرسام، کاراکترها و همراه‌ها «مسخره» است و انگار عکس جابه‌جا می‌شود؛ باید حسِ حرکت مثل Rayman Adventures شود (قطعات جدا + ریگ + حرکت ثانویه + squash/stretch)، و دشمن‌ها هم نرم حرکت کنند، حمله کنند و تیر/پرتابه بزنند.

هدف: طبق TASK_01 (۱) مانیفست قطعات از art_proc/ch01 بساز، (۲) سیستم ریگ و آرسام (idle/run/jump/fall/land/glide) را بساز و ویدیو/GIF بده، (۳) بعد بایست و گزارش بده تا مالک تأیید کند، (۴) سپس بقیهٔ حالت‌ها، تیراندازی کمان نور، Tikkit/Verdlin/Antlet، دشمن‌ها با چرخهٔ حمله و پرتابه، و انتقال مرحلهٔ ۱ به Godot.

قواعد: هنر را بازطراحی نکن؛ فقط از هنر موجود استفاده کن و اگر چیزی کم بود در comms/ART_REQUESTS.md بنویس. هر گام کامیت «گام N: …» + پوش روی master + به‌روزرسانی docs/15_work_log_claude_code.md. نقص‌ها را صادقانه بنویس. ابهام → comms/DECISION_QUEUE.md. اجرای Godot را حتماً تست کن و اسکرین‌شات بگذار؛ بدون اجرا «تمام» ننویس.
```
