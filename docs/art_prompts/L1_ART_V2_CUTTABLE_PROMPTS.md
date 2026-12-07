> **⚠ منسوخ‌شده (۷ دسامبر ۲۰۲۶):** پرامپت‌های شخصیت/نوار حرکتی این فایل جایگزین شد با `V3_ALL_PROMPTS.md` و `V3_RIG_PARTS_SPEC.md` (هنر قطعه‌قطعه).

# پرامپت‌های نسخهٔ ۲ — مخصوص برش و گودوت (۷ دسامبر ۲۰۲۶)
**چه چیز عوض شد و چرا:** پس‌زمینهٔ **سفید** باعث شد در برش، سفیدیِ درون درخت/شنل/آب پاک شود و لبهٔ سفید بماند. از این پس:
- **اشیا و شخصیت‌ها روی سبز-سازی نمی‌شوند؛ روی صورتی-ماژنتا (#FF00FF) خالص و یکدست ساخته می‌شوند.** (در هیچ شیء ماژنتا/صورتی-بنفش تند نباشد؛ توت صورتی را «مرجانی» بخواه.) برش ما با کروما-کی دقیق است: لبه تمیز، هیچ سفید پاک نمی‌شود.
- **افکت‌های نورانی روی مشکی خالص (#000000)** (در بازی با ترکیب افزودنی رسم می‌شوند؛ نیازی به برش نیست).
- **تصاویر محیط (far)** همان صحنهٔ کامل نقاشی‌شده‌اند (پس‌زمینه)؛ هیچ زمین/سکو/چمن پیش‌پا ندارند.
- **هر انیمیشن یک نوار (strip) افقی** با فریم‌های هم‌اندازه است تا «برش مساوی» ممکن شود.
- مرجع: همیشه در کانوا با قابلیت مرجع (Reference) تصویر داده‌شده را پیوست کن؛ در متن اسم فایل نیاید.
## بلوک‌های مشترک (جای [STYLE]، [CUT-STRIP]، [CUT-ITEM]، [FX])
`[STYLE]`:
```
Original 2D platformer game art, hand-painted storybook watercolor look, soft painterly shading, rounded chunky shapes, warm saturated colors, gentle rim light from top-left, kid-friendly (ages 8-15), magical forest fantasy mood, consistent with the attached reference. Original design, no existing game or character imitated. No gore. No text, no letters, no numbers, no watermark.
```
`[CUT-STRIP]` (برای شخصیت‌ها و جانوران):
```
FORMAT: ONE single horizontal strip of exactly N frames, all frames the SAME size, perfectly evenly spaced in equal-width cells, in one row, nothing else in the image. Background: one pure flat solid magenta #FF00FF everywhere, no gradient, no texture, no shadow, no ground. The character must NOT contain any magenta or pink-purple. Each frame: strict side view facing right, the character centered in its cell, feet resting on one common horizontal baseline at 85% of the cell height, character height about 70% of cell height, same scale in all frames, clear empty magenta margin around the figure (nothing touches the cell edges, no overlap between frames). No motion lines, no effects baked in, no scenery. Crisp clean outlines with no soft halo around the figure.
```
`[CUT-ITEM]` (برای اشیا):
```
FORMAT: separate isolated items, each in its own equal cell of an even grid, on one pure flat solid magenta #FF00FF background, no gradient, no ground, no shadow, no water, no scenery behind or around the item. Items must NOT contain magenta or pink-purple. Items that stand on the ground end exactly on one flat horizontal base line at 85% of their cell height (roots, feet and base all touch that line). Every item is completely opaque and solid: no gaps showing background inside canopies or leaves (fill gaps with darker leaves). Crisp clean outlines, no halo, no glow on the outer edge. Same scale across the sheet.
```
`[FX]`:
```
FORMAT: effect elements on a pure flat solid black #000000 background, each isolated with space around it, each made of soft glowing color that fades smoothly to pure black at its edges (so it can be drawn with additive blending). No background scenery, no frame.
```
## فهرست ساخت (ابتدا همین‌ها؛ هر ردیف = یک تصویر)
### شخصیت‌ها (هر انیمیشن یک نوار)
قالب: `[STYLE] Character: <شرح> Animation: <حرکت>, N frames. [CUT-STRIP with N]`
**پدربزرگ جوان** — Reference: `grandfather_young_model_v2.png` + `grandfather_young_work_poses_v2.png`. شرح: young clockmaker ~25, dark hair tied back, round brass spectacles on forehead, teal vest over cream shirt, brown tool belt, small brass hammer, long green-brown cloak.
| نام ذخیره | حرکت | N |
|---|---|---|
| `gf_idle` | standing breathing idle | 4 |
| `gf_run` | run cycle | 8 |
| `gf_jump` | jump: crouch, rise, apex, fall, land | 5 |
| `gf_climb` | climbing a vertical vine hands alternating (include a short vine piece drawn in each frame) | 6 |
| `gf_swing` | hanging with both hands from a liana, swinging back and forth (include the rope above in each frame) | 4 |
| `gf_slide` | sliding on a slope feet-first | 3 |
| `gf_swim` | swimming breaststroke, body horizontal, NO water drawn | 6 |
| `gf_swim_idle` | treading water, head and shoulders | 4 |
| `gf_swim_dive` | diving down then swimming underwater cheeks puffed, NO water | 4 |
| `gf_crouch` | crouch-sneak walk | 6 |
| `gf_cloak` | spreading the cloak and crouching under it, then fully covered leaf-camouflaged hidden pose | 6 |
| `gf_egg_carry` | running while carrying the glowing golden egg in both arms | 8 |
| `gf_pickup_build` | kneeling: pick up egg / place egg / press moss | 6 |
| `gf_hurt` | knocked back by smoke, surprised | 3 |
**آرسام** — Reference: `arsam_model_v2.png` + `arsam_keyposes`. شرح: 12-year-old boy, curly messy dark-brown hair, yellow scarf, tan jacket with green trim, small brown satchel, bow on back, NO cape. همان ردیف‌ها (`ar_idle, ar_run, ar_jump, ar_climb, ar_swing, ar_slide, ar_swim, ar_swim_idle, ar_swim_dive, ar_crouch`) + `ar_bow` (draw bow and shoot, 6) + `ar_feed` (kneel and offer a glowing berry in an open hand, 4) + `ar_teach` (point then tap, 4) + `ar_hurt` (3) + `ar_cheer` (4).
**پیلو** — Reference: `fox_s1_parts_v2.png` + `fox_egg_v1.png` + `pilo_baby_poses_v1.png`. شرح: baby fox cub, orange fur, thin golden vein markings clearly visible on cheeks, back and tail tip, big amber eyes, fluffy tail. نوارها: `pilo_idle` 4، `pilo_run` 6، `pilo_scared` (crouched trembling ears flat) 4، `pilo_eat` (eating a berry with both paws) 4، `pilo_sleep` (curled breathing) 4، `pilo_hop` 4، `pilo_glow` (sitting, golden glow brightening) 4، `pilo_try_fail` 3، `pilo_try_success` 4، `pilo_follow` (trot) 6.
**دشمن/جانور** — Reference: `en01_murkling_side_v2.png`. نوارها: `murk_idle` 4، `murk_walk` 6، `murk_alert` 4، `murk_freed` (turns from purple smoke to a happy light sprite) 6؛ ماهی دودی (Reference: همان پالت) `smokefish_swim` 6 (روی ماژنتا؛ بدون بنفش-ماژنتا: «grey-violet» بخواه نه بنفش تند).
### اشیا
قالب: `[STYLE] [CUT-ITEM] Items: <فهرست>` + Reference همان شیت قبلی همان خانواده.
- **درخت‌ها (یک شیت)**: «5 separate big ancient trees (each different shape) with thick trunks, dense opaque canopies, roots ending on the base line; hanging vines; 3 bushes; 3 mossy rocks.» Reference: `l1_dawn_mid.png`. دو نسخه: پالت گرم طلایی-سبز (`trees_warm`) و خاکستری-سبز فقط (`trees_grey`).
- **زمین (قطعات تایل‌پذیر)**: «Seamless horizontally tileable ground pieces: (1) grass-top strip, 256x128 proportion, soft hand-painted grass blades on top, edge repeats; (2) soil fill tile with stones and roots repeating in both directions; (3) cliff face tile with mossy stone; (4) underside edge with hanging roots, repeating.» دو نسخه: گرم (قدیم) و خاکستری (جدید). Reference: `l1_ground_kit_v1.png`. **زمین بازی از همین‌ها در کد کشیده می‌شود (بدون بلوک مستطیلی).**
- **سکو و شاخه**: `l1_climb_slide_v1` را بازسازی کن با همان [CUT-ITEM] (در آن روی سفید بود).
- **بوته/نی/مخفیگاه**، **آشیانه/خانه/قفس/غذا**، **جزیره و سنگ‌پله و نیلوفر**: همان شیت‌های `l1_stealth_v1`، `l1_safe_nest_v1`، `l1_food_home_v1`، `l1_cage_puzzle_v1`، `l1_pond_v1` با [CUT-ITEM] بازتولید شوند. (هر کدام یک تصویر.)
### آب (قطعات جدا، تایل‌پذیر)
`[STYLE] [CUT-ITEM] Water pieces, seamless horizontally tileable, no background: (1) surface strip with gentle waves and light reflections, (2) body water fill tile turquoise with soft light rays, (3) deep water tile darker, (4) shore edge where grass meets water, left and right.` Reference: `l1_pond_far.png`.
### افکت‌ها (روی مشکی)
`[STYLE] [FX] Elements: …` فهرست: مخروط دید نگهبان ۳ شدت (فقط پرتو نرم)، گرد و غبار پا، جرقهٔ تخم، هالهٔ نور پیلو ۳ مرحله، موج نور، ذرات نور، چکه/حباب، حباب نجات ۴ مرحله، پاشش آب ۴ فریم، حلقهٔ موج ۴ فریم، ذرات برگ، دود قفس.
### پس‌زمینه‌ها (far، بدون زمین)
`[STYLE] Very wide 2:1 full painted scene… NO ground strip, no walkable platform, no foreground grass, lower 35% darker and calm, nothing standing in the lower 25%.` Reference: همان far موجود. هر محیط یک نور؛ B۱–۴: جنگل خاکستری بدون هیچ درخت رنگی؛ جلوی تخم کهن رنگ‌زدایی‌شده.
## نکتهٔ برش (برای من/Claude Code)
نوارها با `N` تقسیم مساوی می‌شوند؛ پایه 85٪ ارتفاع لنگر پاست؛ کروما-کی #FF00FF با نرمی لبه (despill) → PNG شفاف. افکت مشکی بدون برش (additive).
