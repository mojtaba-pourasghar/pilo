# قواعد هنر برای گودوت (۷ دسامبر ۲۰۲۶) — اصلاح خطای مدیر پروژه
**اعتراف:** پرامپت‌های قبلی من «نقاشی قشنگ» می‌خواستند، نه «قطعهٔ قابل‌استفاده در گودوت». نتیجه: اشیا هوا ماندند، سفید لابلای درخت، آب مستطیلی، پس‌زمینهٔ نامتناسب. از این پس **هر پرامپت این بند را در انتها دارد** (جای `[GODOT]`).
## بند [GODOT] (به انتهای هر پرامپت شیت چسبانده شود)
```
ASSET RULES (strict): this is a production sprite sheet for a game engine, not an illustration. Pure flat #FFFFFF background only; NO white or near-white inside the objects (no white highlights, white holes, white mist or white glow on the outer edge of any object; use cream or light yellow instead). Every object is complete, isolated, fully inside its own cell with generous empty padding, nothing touches the image border or another object. Objects that stand on the ground have a clean flat horizontal base line at the very bottom of their cell (roots/feet/base all end on that same line) so they can be placed exactly on a ground line. Each cell contains ONLY the object: no ground strip, no water, no background scenery, no shadow, no cast shadow, no sky, no frame, no square or rectangle shape behind it. Same scale for all items of one family. Characters: strict side view facing right, feet on one common baseline, same height in every frame, evenly spaced grid, one pose per cell, no motion lines baked in. Soft glow effects are separate items on their own, drawn as soft colored light that fades to full transparency (no hard edge). Flat lighting from top-left. No text, no letters, no numbers, no watermark.
```
## قواعد ثابت برای تصاویر محیط (پس‌زمینه)
- هر محیط **یک‌ساعت** است: یک مرحله فقط یک حال‌وهوای نوری دارد (روز/غروب/شب فقط در لحظهٔ داستانی و با گذار).
- `far`: بدون هیچ سکو/شیء «قابل‌ایستادن» (فقط دور و منظره) تا بازیکن گمان نکند راه است. پایین ۳۵٪ آرام و تیره‌تر.
- `mid` و `near`: هیچ‌وقت درخت/شیء روی سفید «تنها و بدون زمین» نیست؛ همه روی خط پایین که به زمین کد می‌نشیند.
- زمین بازی را کد با کیت می‌سازد؛ **در تصویر far هیچ خط زمین/چمن پهن نماند** (نسخهٔ بعدی far بدون چمنزار پیش‌پای).
## پرامپت‌های جدید لازم (بعد از TASK_25)
فایل: `docs/art_prompts/L1_ART_04_FIXES_AND_NEW.md` (ساخته شد همراه این فایل).
