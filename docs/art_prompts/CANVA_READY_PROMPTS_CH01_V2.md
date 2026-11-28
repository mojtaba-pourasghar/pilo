# پرامپت‌های نسخهٔ ۲ — هنر «اجزای مستقل برای ریگ» (جایگزین نسخهٔ قبلی برای شخصیت‌ها و محیط)

> **چرا نسخهٔ ۲؟** نرمی حرکت با فریم‌های تصویری ساخته نمی‌شود؛ با **قطعات جدا + ریگ در Godot + حرکت ثانویه** ساخته می‌شود. توضیح کامل و جدول حرکت: `ART_MOTION_SYSTEM.md`. پرامپت‌های قدیمی شخصیت (شیت ۸–۲۴ فریم) منسوخ‌اند؛ آیتم/افکت/پس‌زمینهٔ کامل هم با «عناصر جدا» جایگزین شد.
> **قواعد:** هر پرامپت مستقل است؛ کامل کپی کن. ابتدا مدل‌شیت (۰۱) را بساز و برای بقیه به‌عنوان Reference بده. اگر Canva قطعات را جدا و بی‌همپوشانی نداد، چند بار بساز یا تعداد قطعات را در یک تصویر کمتر کن (مثلاً بدن در یک تصویر، شال و دست‌ها در تصویر دیگر). **فایل‌ها را با همان نام در `art_in/ch01/...` بگذار.**

| پرامپت | نام فایل |
|---|---|
| 01 | `art_in/ch01/characters/arsam_model_v2.png` |
| 02 | `art_in/ch01/characters/arsam_parts_body_v2.png` |
| 03 | `art_in/ch01/characters/arsam_parts_scarf_v2.png` |
| 04 | `art_in/ch01/characters/arsam_faces_v2.png` |
| 05 | `art_in/ch01/characters/arsam_keyposes_v2.png` |
| 06 | `art_in/ch01/characters/grandfather_young_model_v2.png` |
| 07 | `art_in/ch01/characters/grandfather_young_parts_v2.png` |
| 08 | `art_in/ch01/characters/grandfather_young_faces_v2.png` |
| 09 | `art_in/ch01/characters/tikkit_parts_v2.png` |
| 10 | `art_in/ch01/characters/tikkit_stages_v2.png` |
| 11 | `art_in/ch01/characters/verdlin_parts_v2.png` |
| 12 | `art_in/ch01/characters/grandfather_old_faces_v2.png` |
| 13 | `art_in/ch01/enemies/en01_murkling_parts_v2.png` |
| 14 | `art_in/ch01/enemies/en02_barkshield_parts_v2.png` |
| 15 | `art_in/ch01/enemies/en03_murkangler_parts_v2.png` |
| 16 | `art_in/ch01/enemies/en04_stiltmurk_parts_v2.png` |
| 17 | `art_in/ch01/enemies/en05_murkmoth_parts_v2.png` |
| 18 | `art_in/ch01/enemies/en06_spinroot_parts_v2.png` |
| 19 | `art_in/ch01/enemies/antlerion_parts_v2.png` |
| 20 | `art_in/ch01/backgrounds/envA_elements_old_v2.png` |
| 21 | `art_in/ch01/backgrounds/envA_elements_new_v2.png` |
| 22 | `art_in/ch01/backgrounds/envB_elements_v2.png` |
| 23 | `art_in/ch01/backgrounds/envC_elements_v2.png` |
| 24 | `art_in/ch01/backgrounds/envD_elements_v2.png` |
| 25 | `art_in/ch01/kit/kit_old_new_v2.png` |
| 26 | `art_in/ch01/items/items_obstacles_v2.png` |
| 27 | `art_in/ch01/fx/fx_all_v2.png` |

---

## 01) آرسام — مدل‌شیت (چرخش)
**ذخیره با نام:** `art_in/ch01/characters/arsam_model_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. ARSAM, a 12-year-old boy adventurer: short messy dark-brown hair, big curious dark eyes, light-brown skin, friendly smile, cream tunic with green trim, brown shorts, wrapped cloth boots, long golden scarf, small brown leather satchel, glowing sand-gold hourglass pendant. Turnaround model sheet in one row: front, three-quarter, side facing right, back, standing relaxed pose, same scale. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 02) آرسام — قطعات بدن
**ذخیره با نام:** `art_in/ch01/characters/arsam_parts_body_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. ARSAM, a 12-year-old boy adventurer: short messy dark-brown hair, big curious dark eyes, light-brown skin, friendly smile, cream tunic with green trim, brown shorts, wrapped cloth boots, long golden scarf, small brown leather satchel, glowing sand-gold hourglass pendant. Parts to draw: head without hair, front hair, back hair, neck, torso, pelvis, left and right upper arm, lower arm, hand open, hand fist, hand pointing, left and right thigh, shin, foot, satchel, hourglass pendant. This is a modular cutout-animation PART SHEET: draw each body part as a separate isolated piece on a neat grid with generous empty space between pieces, every piece flat, front-facing, complete and fully visible; neighbouring parts overlap-ready (each piece includes extra 10-15 percent hidden overlap area where it joins the next piece, such as the top of the upper arm and the top of the thigh). Hands and feet are slightly oversized and chunky for expressive motion. Mark nothing with text. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 03) آرسام — شال و قطعات حرکتی
**ذخیره با نام:** `art_in/ch01/characters/arsam_parts_scarf_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. ARSAM, a 12-year-old boy adventurer: short messy dark-brown hair, big curious dark eyes, light-brown skin, friendly smile, cream tunic with green trim, brown shorts, wrapped cloth boots, long golden scarf, small brown leather satchel, glowing sand-gold hourglass pendant. Parts to draw: golden scarf as 5 chained segments (knot, 4 trailing segments), same scarf fully spread wide like a wing in 3 pieces, satchel strap, hair tuft side pieces. This is a modular cutout-animation PART SHEET: draw each body part as a separate isolated piece on a neat grid with generous empty space between pieces, every piece flat, front-facing, complete and fully visible; neighbouring parts overlap-ready (each piece includes extra 10-15 percent hidden overlap area where it joins the next piece, such as the top of the upper arm and the top of the thigh). Hands and feet are slightly oversized and chunky for expressive motion. Mark nothing with text. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 04) آرسام — چهره‌های جایگزین
**ذخیره با نام:** `art_in/ch01/characters/arsam_faces_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. ARSAM, a 12-year-old boy adventurer: short messy dark-brown hair, big curious dark eyes, light-brown skin, friendly smile, cream tunic with green trim, brown shorts, wrapped cloth boots, long golden scarf, small brown leather satchel, glowing sand-gold hourglass pendant. Head only, 8 interchangeable face expressions with the same head shape in a 4x2 grid: neutral, happy, laughing, surprised, scared, determined, sad, thinking. Also separate blinking eyelid pieces and 4 mouth shapes (open, closed, smile, ooh) in a row below. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 05) آرسام — ژست‌های کلیدی مرجع
**ذخیره با نام:** `art_in/ch01/characters/arsam_keyposes_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. ARSAM, a 12-year-old boy adventurer: short messy dark-brown hair, big curious dark eyes, light-brown skin, friendly smile, cream tunic with green trim, brown shorts, wrapped cloth boots, long golden scarf, small brown leather satchel, glowing sand-gold hourglass pendant. Six key reference poses only, each a different clear silhouette: run, jump peak, fall, glide with scarf spread wide, swing from a vine, slide down a slope. Side view facing right. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 06) پدربزرگِ جوان — مدل‌شیت
**ذخیره با نام:** `art_in/ch01/characters/grandfather_young_model_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. YOUNG CLOCKMAKER, a tall calm 25-year-old man: dark hair tied back, thin round spectacles on the forehead, light stubble, deep-teal sleeveless vest over cream rolled-sleeve shirt, tool belt with tiny brass gears and small hammer, leather gloves, brass wristwatch, long earth-brown cloak with gold lining. Turnaround model sheet in one row: front, three-quarter, side facing right, back, same scale. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 07) پدربزرگِ جوان — قطعات
**ذخیره با نام:** `art_in/ch01/characters/grandfather_young_parts_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. YOUNG CLOCKMAKER, a tall calm 25-year-old man: dark hair tied back, thin round spectacles on the forehead, light stubble, deep-teal sleeveless vest over cream rolled-sleeve shirt, tool belt with tiny brass gears and small hammer, leather gloves, brass wristwatch, long earth-brown cloak with gold lining. Parts to draw: head without hair, hair, spectacles, neck, torso, pelvis, left and right upper arm, lower arm, hands (open, fist, holding lever), thighs, shins, feet, cloak as 4 chained segments plus the cloak opened wide as glider in 3 pieces, tool belt, brass hammer. This is a modular cutout-animation PART SHEET: draw each body part as a separate isolated piece on a neat grid with generous empty space between pieces, every piece flat, front-facing, complete and fully visible; neighbouring parts overlap-ready (each piece includes extra 10-15 percent hidden overlap area where it joins the next piece, such as the top of the upper arm and the top of the thigh). Hands and feet are slightly oversized and chunky for expressive motion. Mark nothing with text. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 08) پدربزرگِ جوان — چهره‌ها
**ذخیره با نام:** `art_in/ch01/characters/grandfather_young_faces_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. YOUNG CLOCKMAKER, a tall calm 25-year-old man: dark hair tied back, thin round spectacles on the forehead, light stubble, deep-teal sleeveless vest over cream rolled-sleeve shirt, tool belt with tiny brass gears and small hammer, leather gloves, brass wristwatch, long earth-brown cloak with gold lining. Head only, 6 expressions in a 3x2 grid: calm, focused, surprised, proud, worried, smiling. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 09) Tikkit — قطعات
**ذخیره با نام:** `art_in/ch01/characters/tikkit_parts_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. TIKKIT, a tiny time-spirit companion: egg-shaped golden-amber body, round clock face on the belly with two hands, two small wings of glowing sand-light, big shiny eyes, tiny feet. Parts to draw: body shell, belly clock face, two clock hands separate, left and right wing each in 3 feather segments, eyes with 3 expressions (calm, happy, glowing), feet, tiny tail spark. Plus a row of glow rings and 6 separate sand-light particles. This is a modular cutout-animation PART SHEET: draw each body part as a separate isolated piece on a neat grid with generous empty space between pieces, every piece flat, front-facing, complete and fully visible; neighbouring parts overlap-ready (each piece includes extra 10-15 percent hidden overlap area where it joins the next piece, such as the top of the upper arm and the top of the thigh). Hands and feet are slightly oversized and chunky for expressive motion. Mark nothing with text. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 10) Tikkit — سه تکامل
**ذخیره با نام:** `art_in/ch01/characters/tikkit_stages_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. TIKKIT, a tiny time-spirit companion: egg-shaped golden-amber body, round clock face on the belly with two hands, two small wings of glowing sand-light, big shiny eyes, tiny feet. Three evolution stages side by side at increasing size: small egg form; sleeker body with long ribbon wings; majestic crowned form with a halo of tiny floating hourglasses and long ribbon wings. Same face and golden identity. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 11) Verdlin — قطعات و تکامل
**ذخیره با نام:** `art_in/ch01/characters/verdlin_parts_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. VERDLIN, a shy fawn-like forest spirit made of woven roots and moss, tiny antler buds with green leaves, big gentle green eyes, petal ears, vine tail. This is a modular cutout-animation PART SHEET: draw each body part as a separate isolated piece on a neat grid with generous empty space between pieces, every piece flat, front-facing, complete and fully visible; neighbouring parts overlap-ready (each piece includes extra 10-15 percent hidden overlap area where it joins the next piece, such as the top of the upper arm and the top of the thigh). Hands and feet are slightly oversized and chunky for expressive motion. Mark nothing with text. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 12) بابابزرگ پیر — چهره‌ها
**ذخیره با نام:** `art_in/ch01/characters/grandfather_old_faces_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. An old kind clockmaker grandfather: white beard and moustache, round spectacles, brown cardigan with brass buttons, pocket-watch chain, kind tired eyes. Head and shoulders, 6 expressions in a 3x2 grid: warm, worried, thinking, surprised, guilty, smiling. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 13) Murkling — قطعات
**ذخیره با نام:** `art_in/ch01/enemies/en01_murkling_parts_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. MURKLING: a small chick-shaped violet smoke cloud with two glowing magenta eyes, supernatural but cute; released form a pale-blue cloud chick. Draw as modular cutout parts for animation on a grid (body, eyes, limbs/wings/fins, smoke wisps as 4 separate pieces) PLUS one row of 3 key poses (idle, telegraph with body swelling bigger and darker, released form: a cute bright friendly version). Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 14) Barkshield — قطعات
**ذخیره با نام:** `art_in/ch01/enemies/en02_barkshield_parts_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. BARKSHIELD: an armored turtle-like creature with a tree-bark shell, glowing violet eyes in shell gaps, floating bark shield; released form a small crystal-shelled critter. Draw as modular cutout parts for animation on a grid (body, eyes, limbs/wings/fins, smoke wisps as 4 separate pieces) PLUS one row of 3 key poses (idle, telegraph with body swelling bigger and darker, released form: a cute bright friendly version). Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 15) Murkangler — قطعات
**ذخیره با نام:** `art_in/ch01/enemies/en03_murkangler_parts_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. MURKANGLER: a deep-forest anglerfish spirit with a violet glowing lantern, floating fins; released form a round blue fish spirit. Draw as modular cutout parts for animation on a grid (body, eyes, limbs/wings/fins, smoke wisps as 4 separate pieces) PLUS one row of 3 key poses (idle, telegraph with body swelling bigger and darker, released form: a cute bright friendly version). Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 16) Stiltmurk — قطعات
**ذخیره با نام:** `art_in/ch01/enemies/en04_stiltmurk_parts_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. STILTMURK: a tall creature on root stilt legs with a branch-crowned head and smoky violet glow; released form a friendly tall root walker. Draw as modular cutout parts for animation on a grid (body, eyes, limbs/wings/fins, smoke wisps as 4 separate pieces) PLUS one row of 3 key poses (idle, telegraph with body swelling bigger and darker, released form: a cute bright friendly version). Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 17) Murkmoth — قطعات
**ذخیره با نام:** `art_in/ch01/enemies/en05_murkmoth_parts_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. MURKMOTH: a moth with smoky wings bearing eye patterns and violet pollen; released form a golden-dust moth. Draw as modular cutout parts for animation on a grid (body, eyes, limbs/wings/fins, smoke wisps as 4 separate pieces) PLUS one row of 3 key poses (idle, telegraph with body swelling bigger and darker, released form: a cute bright friendly version). Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 18) Spinroot — قطعات
**ذخیره با نام:** `art_in/ch01/enemies/en06_spinroot_parts_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. SPINROOT: a rolling spiky ball of roots with crystal thorns and glowing eyes; released form a round fuzzy hedgehog-sprite. Draw as modular cutout parts for animation on a grid (body, eyes, limbs/wings/fins, smoke wisps as 4 separate pieces) PLUS one row of 3 key poses (idle, telegraph with body swelling bigger and darker, released form: a cute bright friendly version). Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 19) Antlerion — قطعات
**ذخیره با نام:** `art_in/ch01/enemies/antlerion_parts_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. ANTLERION, an enormous gentle stag forest spirit with antlers like a living tree with leaves and tiny lanterns, glowing amber heart crystal in the chest. Parts: head, neck, body, four legs in 3 segments each, antler left and right in 4 chained pieces each, amber heart crystal, smoke wisps as 6 separate pieces, tail. Plus two reference poses: smoke-bound dim and freed glowing gold. A small glowing-spotted fawn called Antlet as a full separate figure. This is a modular cutout-animation PART SHEET: draw each body part as a separate isolated piece on a neat grid with generous empty space between pieces, every piece flat, front-facing, complete and fully visible; neighbouring parts overlap-ready (each piece includes extra 10-15 percent hidden overlap area where it joins the next piece, such as the top of the upper arm and the top of the thigh). Hands and feet are slightly oversized and chunky for expressive motion. Mark nothing with text. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 20) عناصر محیط A (دشت و تاج) — قدیم
**ذخیره با نام:** `art_in/ch01/backgrounds/envA_elements_old_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character.  Create SEPARATE ELEMENT SPRITES for a living game environment, each isolated on white on a neat grid with a visible attachment base: large leaves (6 kinds), leaf clusters, hanging vines in 3 segments, flowers, dew drops, tree trunk sections, branches, moss, small rocks, grass tufts, mushrooms. Lush saturated greens and golds, OLD WORLD alive. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 21) عناصر محیط A — جدید
**ذخیره با نام:** `art_in/ch01/backgrounds/envA_elements_new_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. SAME elements as the old meadow set but NEW WORLD: desaturated grey-green, drooping, violet smoke wisps, a few glints of color. Create SEPARATE ELEMENT SPRITES for a living game environment, each isolated on white on a neat grid with a visible attachment base: leaves, vines in 3 segments, flowers, trunk sections, branches, moss, rocks, grass tufts, mushrooms. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 22) عناصر محیط B (زیر ریشه)
**ذخیره با نام:** `art_in/ch01/backgrounds/envB_elements_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character.  Create SEPARATE ELEMENT SPRITES for a living game environment, each isolated on white on a neat grid with a visible attachment base: giant root pieces, hanging roots in 3 segments, glowing fungus, fireflies, lantern, crystal glow stones, moss hangings, cave rocks. Bioluminescent violet-teal, show OLD alive row and NEW dim row. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 23) عناصر محیط C (آبشار)
**ذخیره با نام:** `art_in/ch01/backgrounds/envC_elements_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character.  Create SEPARATE ELEMENT SPRITES for a living game environment, each isolated on white on a neat grid with a visible attachment base: waterfall strips as seamless vertical flowing water pieces, spray puffs, wet mossy rocks, rainbow mist, ripples, stepping stones. Show OLD bright row and NEW dry grey row. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 24) عناصر محیط D (قارچ)
**ذخیره با نام:** `art_in/ch01/backgrounds/envD_elements_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character.  Create SEPARATE ELEMENT SPRITES for a living game environment, each isolated on white on a neat grid with a visible attachment base: giant glowing mushrooms with separate caps and stems and gills, spore puffs, small mushrooms, bouncy cap in 4 squash states, glowing flowers. Show OLD vivid row and NEW faded row. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 25) کیت زمین (اجزای مسیر)
**ذخیره با نام:** `art_in/ch01/kit/kit_old_new_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. Side-view terrain kit pieces, each isolated: flat ground tile, upward slope, downward slope, ledge end, cliff drop, wooden plank bridge, rope vine in 4 segments, slippery root slide tube, mossy wall for wall-jump, moving platform. Two rows: OLD lush and NEW grey with violet smoke. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 26) آیتم‌ها و موانع جدا
**ذخیره با نام:** `art_in/ch01/items/items_obstacles_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. Collectible and obstacle icons each isolated with glow: dew drop, gear coin, heart, half heart, shield bubble, growth seed, Aura Gem, berry, diamond, brass hourglass key, coin pouch, egg, checkpoint flag, spring mushroom in 4 states, rope log, falling bridge in 3 states, thorn bush, rolling stone, rhythmic root gate in 2 states, seed-lock stone. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

## 27) افکت‌ها (ذره‌ای، فریم‌به‌فریم)
**ذخیره با نام:** `art_in/ch01/fx/fx_all_v2.png`

```
Original 2D video game art for a kids' platformer (ages 8-15). Hand-painted storybook style: soft painterly shading, smooth gradients, rounded chunky shapes, rich saturated warm colors, light from top-left, clean readable silhouette, magical forest-fantasy mood. Pure flat white background, no text, no letters, no numbers, no logos, no watermark, no shadows on the background. Do not imitate any existing game or character. Visual-effect frame strips on pure black background, 6-8 frames each in a row, soft, glowing, non-violent: dust puff, grass-leaf burst, water splash, sand-light trail, pollen drift, spring squash ring, slide spray, vine snap sparks, shield pop, heart sparkle, dew ping, key burst, violet smoke puff, smoke turning into light rings, lullaby note rings, amber glow pulse, checkpoint beam, evolve aura rings, glide wind lines. Avoid: photorealism, 3D render, horror, blood, copyrighted characters, merged or overlapping pieces, cropped parts, blurry details.
```

