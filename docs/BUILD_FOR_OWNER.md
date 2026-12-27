# ساخت نسخهٔ قابل‌بازی برای مالک

## فرمان یک‌خطی (از ریشهٔ مخزن)

```bash
bash game_v4/tools/build_owner.sh
```

نیازها: Godot 4.3 (اگر نامش `godot` نیست: `GODOT=/path/to/godot`)، Java 17 یا بالاتر، `curl`، `unzip`، `zip`.
بار اول قالب‌های خروجی Godot و Android SDK خودکار دانلود می‌شوند (حدود ۱٫۳ گیگابایت). آزمایش‌شده روی لینوکس؛ روی مک یا ویندوز (بدون bash) از خود ادیتور Godot: Project ← Export، با presetهای «Android Debug» و «Web Debug».

## خروجی‌ها (در `build/`، کامیت نمی‌شوند)

| فایل | چیست |
|---|---|
| `build/negahbanan-debug.apk` | اندروید، دیباگ، فقط arm64، Android 5 به بالا (حدود ۴۴۰ مگابایت) |
| `build/web/` و `build/negahbanan-web.zip` | نسخهٔ وب (حدود ۴۲۰ مگابایت) |

## اگر فایل‌ها را تکه‌تکه گرفته‌اید

سقف ارسال فایل در گفتگو ۴۰۰ مگابایت است، پس هر خروجی دو تکه (`.part00` و `.part01`) فرستاده می‌شود. هر دو را دانلود کنید، در یک پوشه بگذارید و بچسبانید.

ویندوز (Command Prompt):

```
copy /b negahbanan-debug.apk.part00+negahbanan-debug.apk.part01 negahbanan-debug.apk
copy /b negahbanan-web.zip.part00+negahbanan-web.zip.part01 negahbanan-web.zip
```

مک یا لینوکس:

```bash
cat negahbanan-debug.apk.part0* > negahbanan-debug.apk
```

```bash
cat negahbanan-web.zip.part0* > negahbanan-web.zip
```

## اجرا

- **گوشی اندروید:** APK را به گوشی بفرست (کابل، درایو و…)، باز کن و «نصب از منبع ناشناس» را اجازه بده. یا با کابل: `adb install -r build/negahbanan-debug.apk`.
- **وب:** پوشه را باید سرور بدهد (دوبارکلیک روی `index.html` کار نمی‌کند):

```bash
python3 -m http.server 8000 -d build/web
```

سپس `http://localhost:8000` را باز کن. بار اول دانلود حدود ۴۲۰ مگابایت است.

## منوی آزمایش مالک

در اجرای ویرایشگر گودوت و در نسخهٔ دیباگ همیشه روشن است (ربات‌ها و بررسی‌ها با `OWNER_MENU=0` خاموشش می‌کنند). دکمهٔ «منوی آزمایش» زیر چرخ‌دندهٔ صفحهٔ اصلی:

- **پرش به هر ۱۶ بخش:** بخش‌های قبل تمام‌شده حساب می‌شوند و همهٔ پاداش‌های داستانی‌شان داده می‌شود (تکه‌ها، یاورها، همراه‌ها، تکامل‌ها، ابزارهای اجباری). ابزار یا همراه لازمِ خودِ آن بخش در پنجرهٔ آمادگی خریده می‌شود و سکه‌اش هست.
- **همه را باز کن:** هر ۱۶ بخش، همهٔ یاورها (اختیاری‌ها هم)، همراه‌ها و همراه‌های کمکی فصل ۱.
- سکه و جان آزمایشی، روشن و خاموش کردن هر deed.

این منو ذخیرهٔ بازی را تغییر می‌دهد.

## نسخهٔ انتشار

presetهای «Android Release» و «Web Release» پوشهٔ `scripts/dev_menu/` را از بسته حذف می‌کنند و منو وجود ندارد. APK انتشار کلید امضای مالک لازم دارد (هنوز ساخته نشده). نام بسته `com.negahbananezaman.game` و نماد برنامه تأیید و طرح مالک می‌خواهند (NEEDS_OWNER_APPROVAL؛ اکنون نماد پیش‌فرض Godot).
