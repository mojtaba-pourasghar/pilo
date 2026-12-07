> **⚠ منسوخ‌شده (۷ دسامبر ۲۰۲۶):** پرامپت‌های شخصیت/نوار حرکتی این فایل جایگزین شد با `V3_ALL_PROMPTS.md` و `V3_RIG_PARTS_SPEC.md` (هنر قطعه‌قطعه).

# هنر اصلاحی و تازهٔ مرحلهٔ ۱ (۷ دسامبر ۲۰۲۶)
همه: [STYLE] (از `L1_ART_00_START_HERE.md`) + بند [GODOT] (از `GODOT_ART_RULES.md`) در انتها.
**چیزی که از بازی دیده شد:** (۱) درخت‌های mid شفافیت سفید دارند؛ (۲) شنای آرسام/پدربزرگ درون مستطیل آبی؛ (۳) صفحهٔ نتیجه کاخ عربی دارد؛ (۴) مخروط نور نگهبان سفید و مربع؛ (۵) نبود تصویر شروع/داستان/راهنما؛ (۶) درختان رنگی در جنگل خاکستری.
## N1 آرسام — بالا رفتن، سُر خوردن، شنا (جدا از آب) → `art_in/ch01/characters/arsam_climb_slide_swim_v1.png`
`[STYLE] The SAME boy Arsam (curly dark-brown hair, yellow scarf, tan jacket with green trim, small brown satchel, no cape). Strict side view facing right. Rows (one pose per cell): (1) climbing a vertical vine, hands alternating (4 frames); (2) hanging from a branch with both hands (2 frames); (3) sliding down a slope feet-first (3 frames); (4) swimming breaststroke at the water surface, ONLY the character with no water drawn around him, body mostly horizontal (6 frames); (5) tread-water idle, head and shoulders (2 frames); (6) diving down (2 frames); (7) swimming underwater with puffed cheeks, body horizontal (4 frames); (8) pulling himself up onto a ledge (3 frames). [GODOT]`
## N2 آب و افکت‌های آب (جدا) → `art_in/ch01/fx/l1_water_fx_v1.png`
`[STYLE] Water effects as separate items, each fading to full transparency: splash when entering water (4 frames), small ripple rings expanding (4 frames), a body-shaped trail of bubbles (3 frames), surface foam line segment tileable horizontally, a soft glowing light shaft (vertical, fading), small floating bubbles (3 sizes). No background. [GODOT]`
## N3 مخروط دید نگهبان و علامت‌ها (نرم) → `art_in/ch01/fx/l1_guard_sight_v1.png`
`[STYLE] A guard sight cone as a soft pale violet beam fanning to the right, brightest at the narrow origin and fading to full transparency at the far end with NO hard edges and no rectangle, in 3 intensities (calm, searching, alert red-violet); a bubble "?" and "!" symbol made of smoke (no letters, only shapes); a footstep dust puff (3 frames). [GODOT]`
## N4 درخت‌های mid درست (بدون سفید داخلی) → `art_in/ch01/env/l1_dawn_mid_v2.png`
`[STYLE] Very wide strip of 5 separate big ancient trees with thick trunks, dense canopies with NO gaps showing white, roots ending on one flat ground line, hanging vines, two bushes and two mossy rocks, all separated by empty padding, same warm golden-green palette as a sunrise forest. Make canopies opaque and solid (fill every gap between leaves with darker green leaves instead of leaving white). [GODOT]`
`l1_grey_mid_v2.png` همان با پالت خاکستری-سبز و برگ‌ریخته اما تاج پر و بسته (نه شاخهٔ خالی)؛ بدون هیچ درخت رنگی.
## N5 تصویر منوی اصلی (کلید هنری) → `art_in/ui_v4/menu_keyart_v1.png`
`[STYLE] Key art background for a main menu (no characters, no text): a magical forest valley at golden dawn seen from a hilltop, a giant glowing ancient tree on the right with a cozy hollow and a small antique clockwork gear weathervane in its branches, warm light rays, drifting golden light motes, a winding path leading into the distance on the left, far waterfall, soft clouds; the central and lower-left area calm and uncluttered so UI buttons can sit on top. Ratio 16:9. Painted background, no white. (This one is a full scene, NOT a sprite sheet: ignore the sprite-sheet asset rules.)`
## N6 پس‌زمینهٔ صفحهٔ نتیجه (هماهنگ با بازی) → `art_in/ui_v4/result_bg_v1.png`
`[STYLE] Soft full-scene background for a level-complete screen (no characters, no text): a calm sunlit forest clearing at golden hour, gentle bokeh of leaves and light motes, warm and celebratory, center softly blurred and empty. 16:9. Painted, no white. (Full scene, not a sprite sheet.)`
## N7 تابلوهای داستان آغاز (۶ تصویر) → `art_in/ch01/story/intro_1..6_v1.png`
هر کدام جداگانه، ۱۶:۹، نقاشی کامل، بدون متن، با آرسام (۱۲ ساله، موی فرفری، شال زرد) و پدربزرگ جوان (ساعت‌ساز، عینک روی پیشانی، جلیقهٔ فیروزه‌ای) مطابق مرجع؛ اگر مرجع کانوا ندادی، توصیف کامل شخصیت را در متن بگذار:
1. «برج ساعت قدیمی در جنگل، ساعت‌ها از حرکت ایستاده‌اند و رنگ جنگل دارد خاکستری می‌شود»
2. «آرسام نوجوان کنار ساعت شکستهٔ پدربزرگ‌اش در اتاق زیرشیروانی، ساعتی که می‌درخشد»
3. «پدربزرگ جوان (۲۵ ساله) در جنگل رنگین پیش از دود، کنار درخت کهن»
4. «دود بنفش مورک از دل جنگل بالا می‌آید، موجودات بنفش پفی از لای بوته‌ها»
5. «تخم درخشان طلایی در لانه‌ای روی جزیرهٔ سنگی برکه، نور از آن به آسمان می‌رود»
6. «آرسام و پدربزرگ جوان از دو زمان، دستشان به سوی یک نور مشترک»
`[STYLE] Cinematic painted storybook illustration, wide 16:9, rich depth, warm-to-grey color story (panel 1 and 4 grey/violet, panel 3 and 5 warm gold), no text, no letters. (Full scene, not a sprite sheet.)`
## N8 پیلو — بازبینی حالت‌ها (تکمیل) → `art_in/ch01/characters/pilo_baby_poses_v2.png`
Reference: fox_s1_parts_v2 و pilo_baby_poses_v1. توضیح: همان بچه‌روباه نارنجی با **رگه‌های طلایی روی بدن واضح** (گونه، پشت، دم)، چشم درشت کهربایی.
`[STYLE] Baby fox cub Pilo (orange fur, clearly visible thin golden vein markings on cheeks, back and tail tip, big amber eyes, fluffy tail). Strict side view facing right, feet on one common baseline, same size every frame, one pose per cell, no ground or rock behind. Rows: scared crouch with ears flat (3); trembling and hiding low (3); hungry sitting (2); eating a berry (4); sleeping curled (3); wobbly baby run (6); clumsy hop (3); sitting with a soft golden glow (3); weak spark failed trick (2); strong light pulse success (3); trotting follow (4); curious head-tilt (2); happy jump (3). [GODOT]`
