# دستهٔ ۴ — اصلاح روباه، نمای جانبی دشمن/نگهبان/Verdlin، صفحه‌های باقی‌مانده (۵ دسامبر ۲۰۲۶)
پیشوند هنر نقاشی: `Painterly 2D character part sheet, soft watercolor shading, warm saturated colors, light from top-left, pure flat white background, no text, no letters, no numbers. Strict SIDE PROFILE facing right. Original design, do not imitate any existing game or character.`
پیشوند رابط و پسوند: از `CANVA_UI_V4_BATCH2_UNIFIED.md` (مرجع سبک: تصویر فروشگاه).

## A1 — روباه کوچک را هم‌سبک F2/F3 دوباره بسازید → `art_in/ch01/characters/fox_s1_parts_v2.png`
مشکل: F1 کارتونی گرد و کلفت‌خط است و F2/F3 نقاشی ظریف و واقع‌گراترند؛ سه مرحله شبیه سه جانور جدا دیده می‌شوند و «تغییر شکل» حس نمی‌شود. تصویر F2 (`fox_s2_parts_v1.png`) را مرجع بگذارید.
```
[PREFIX] Reference: attach fox_s2_parts_v1.png. The SAME fox as a young cub: identical face shape, muzzle, golden vein markings and fur style as the reference, but a smaller, softer, rounder body, shorter legs, large amber eyes, slightly oversized ears, one short bushy tail with a glowing tip. Separate isolated pieces on a grid: head with ear socket (eye area left blank), near ear, far ear, lower jaw, body, front leg near, front leg far, back leg near, back leg far (FOUR LEGS in total), tail in three segments. Painterly fur, same line weight and shading as the reference.
```
## A2 — نگهبان Antlerion، نمای جانبی (سه حالت) → `art_in/ch01/enemies/antlerion_side_v2.png`
مشکل: سر فقط از روبه‌رو است و بدن از کنار؛ با هم ریگ نمی‌شوند. تصویر `antlerion_parts_v2.png` را مرجع بگذارید.
```
[PREFIX] Reference: attach antlerion_parts_v2.png. The same majestic forest stag guardian in strict SIDE PROFILE facing right: head in profile with separate jaw and one visible ear, both antlers as separate pieces (near and far) with glowing leaf-buds, neck, chest, body, four separate legs with hooves, short tail, glowing heart-shaped gem on the chest as a separate piece. Draw it in three state sets on a grid: calm golden state, shadow-covered captured state (grey-purple smoke, dim eyes), and freed state (golden glow with falling leaves).
```
## A3 — دشمن‌های فصل ۱، نمای جانبی (هفت دشمن؛ هر کدام جدا) → `art_in/ch01/enemies/enNN_<name>_side_v2.png`
برای هر کدام از هفت دشمن (`en01_murkling` تا `en07_stumpguard`) فایل موجود را مرجع بگذارید و:
```
[PREFIX] Reference: attach the existing sheet of this enemy. Redraw the SAME creature design in strict SIDE PROFILE facing right as separate isolated pieces on a grid: body, head, eye in two states (angry glow and freed calm), near and far limbs/wings/feet, tail or fluff tuft, small aura wisps, and the freed (friendly) version of the same pieces in soft colors. No violence, cute-supernatural.
```
## A4 — Verdlin نمای جانبی → `art_in/ch01/characters/verdlin_side_v2.png`
```
[PREFIX] Reference: attach verdlin_parts_v2.png. The same plant-spirit companion in strict SIDE PROFILE facing right as separate pieces: head with leaf ears, body, near and far limbs, tail made of a vine, bloom crown in three states (bud, half open, open), eyes in five expressions, and root/vine effect pieces.
```

## صفحه‌های رابط باقی‌مانده (پیشوند و پسوند یکسان؛ مرجع سبک: فروشگاه)
### U7 — انتخاب قهرمان و همراه → `art_in/ui_v4/loadout_v4.png`
```
[UI PREFIX] Hero and companion selection screen: left a tall empty navy-gold glass frame for a hero portrait with an empty slate-blue name bar below; right a row of four round companion slots (the first with a small fox icon, others locked with padlock icons) and below them a wide empty ability description panel; bottom a large glossy gold start button with a play icon and a glossy green back button top-left. [UI SUFFIX]
```
### U8 — مکث/تنظیمات → `art_in/ui_v4/pause_settings_v4.png`
```
[UI PREFIX] Pause and settings popup: a centered navy glass panel with a thick ornate gold frame; three rows each with an icon on the left (speaker, music note, vibration), an empty slate-blue slider bar, and a round toggle; below four glossy buttons in a row with icons only (resume play triangle gold, restart arrow blue, map flag green, home purple); a small round close button top-right. [UI SUFFIX]
```
### U9 — نام قهرمان → `art_in/ui_v4/name_entry_v4.png`
```
[UI PREFIX] Hero name entry screen: a centered small navy glass panel with gold frame, a boy-adventurer portrait slot on the left (empty), a wide empty slate-blue name input bar on the right, three small round glossy preset-name chips below the bar (empty), a glossy gold confirm button with a check icon. [UI SUFFIX]
```
### U10 — کارت هدف مرحله (آغاز مرحله) → `art_in/ui_v4/level_goal_card_v4.png`
```
[UI PREFIX] Level start goal card: a wide navy glass panel with gold frame in the center, on the left a round slot for a world icon (a glowing key), a wide empty slate-blue goal text bar on the right and a smaller empty bar under it, three small star-requirement icons at the bottom of the panel, a glossy gold start button with a play triangle at the lower right. [UI SUFFIX]
```
### U11 — مسابقهٔ روح (پیش از مرحله) → `art_in/ui_v4/ghost_race_v4.png`
```
[UI PREFIX] Ghost race pre-level screen: a centered navy glass panel with gold frame, two side-by-side player cards (left yours with a hero portrait slot, right a translucent ghost silhouette), a thin empty progress bar between them, a glossy gold race button with a lightning icon and a small blue cancel button. [UI SUFFIX]
```
## ترتیب
۱) A1، A2، A4 (برای همراه و نگهبان). ۲) A3 (دشمن‌ها). ۳) U7 تا U11.
