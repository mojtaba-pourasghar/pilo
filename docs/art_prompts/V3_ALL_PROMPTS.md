# همهٔ پرامپت‌های هنر — نسخهٔ ۳ (قطعه‌قطعه) — ۷ دسامبر ۲۰۲۶
جایگزین: `L1_ART_V2_CUTTABLE_PROMPTS.md`، `L1_ART_04_FIXES_AND_NEW.md` (بخش شخصیت/نوار) و پرامپت‌های شخصیت در `L1_ART_01_CHARACTERS.md`. قواعد قطعات: `V3_RIG_PARTS_SPEC.md`. **هیچ نوار حرکتی/فریم کامل نساز.**
**روش کار:** هر پرامپت را در Canva (یا ابزار دلخواه) بزن، **تصویر مرجع تأییدشدهٔ همان شخصیت را ضمیمه کن**، خروجی را با نام و مسیر زیر در `art_in/` بگذار و به من بده.

## [STYLE] (به ابتدای همهٔ پرامپت‌ها بچسبان)
Hand-painted 2D children's-book game art, soft painterly shading, warm clean outlines, rich but gentle colors, consistent with the approved reference image. No text, no letters, no watermark, no signature.

## [SOFT-RULE] (به ابتدای پرامپت هر شیء نرم/زنده و هر محیط بچسبان)
Every soft or living thing (vines, leaves, branches, reeds, grass, rope, bridge planks, mushrooms, canopy) is drawn as separate overlapping SEGMENTS with rounded, slightly extended ends so they can bend and sway in a game engine. Leaves and flowers are separate pieces from the stem. Make 2–3 shape variants of each piece. Soft graduated edges on thin tips. Same color and thickness at both ends of each segment so joints are invisible. Painted inner shading only, no ground shadow. Never one single flat picture of the whole object.

## [PARTS-RULES] (به ابتدای همهٔ پرامپت‌های قطعات بچسبان)
Game-asset PART SHEET on a flat pure magenta background (#FF00FF, solid, no gradient, no texture). Do NOT use magenta, pink or purple-pink anywhere in the artwork (use coral or orange for any pink). Every part is drawn separately in its own empty grid cell with generous spacing so no parts touch or overlap. All parts are the SAME scale as if they belong to one character. Neutral straight pose: limbs straight, not bent. Side view facing right. Limb ends are rounded and extended about 10–15% beyond the joint so they overlap neatly when rotated. No cast shadow, no ground, no glow halo, no white edge. Clean crisp outlines. Do not draw a complete assembled character and do not draw any animation frames.

---
## P1 — پدربزرگ جوان: بدن (مرجع: مدل‌شیت تأییدشدهٔ پدربزرگ جوان)
→ `art_in/ch01/parts/grandfather_body_v3.png`
[STYLE] [PARTS-RULES] Part sheet of the young clockmaker (~25 years old): dark hair tied back, teal vest over cream shirt, brown trousers, leather boots. Grid 5×2, parts in order: (1) head WITHOUT eyes, mouth or eyebrows, with ear and front hair, (2) back hair/ponytail piece, (3) torso with vest and shoulders, (4) pelvis with belt, (5) neck. Row 2: (6) upper arm sleeve, (7) forearm sleeve with no hand, (8) thigh, (9) shin with trouser cuff, (10) boot foot.

## P2 — پدربزرگ: دست‌ها (۸)
→ `art_in/ch01/parts/grandfather_hands_v3.png`
[STYLE] [PARTS-RULES] Eight right hands, same skin tone and cuff, each in own cell, grid 4×2: relaxed open, fist/grip, flat open palm, pointing index finger, two-hand cupped bowl shape holding a round egg (draw the half-hand only, egg omitted), hook grip around a rope, grip around a small hammer handle, pushing palm forward.

## P3 — پدربزرگ: چهره (۲۰)
→ `art_in/ch01/parts/grandfather_face_v3.png`
[STYLE] [PARTS-RULES] Facial feature sets for a young man, side-ish three-quarter facing right, each in its own cell on magenta, no head: 8 eyes (open, half-closed, fully closed, wide-surprised, happy-arc, looking up, squinting with effort, sad), 8 mouths (closed, gentle smile, small open, wide open, cheeks puffed with effort, sad, round O, grin), 4 eyebrows (neutral, raised, worried, stern). Same line weight and colors as the character.

## P4 — پدربزرگ: وسایل و شنل
→ `art_in/ch01/parts/grandfather_gear_v3.png`
[STYLE] [PARTS-RULES] Gear parts for the young clockmaker, grid 5×2: round brass spectacles resting on forehead, same spectacles worn over eyes, long forest-green cloak upper segment (shoulder clasp), cloak middle segment, cloak lower segment with ragged hem (three segments must stack vertically into one cloak), wide-open cloak spread like a curtain (one flat piece), leather tool belt with small pouches, small brass hammer, small leather satchel.
→ **P4b** `…/grandfather_cloak_domes_v3.png`: three cloak-hide domes (a person crouched under a spread cloak; low rounded mound shape with a narrow eye slit), one in lush green foliage pattern, one in grey-faded pattern, one in violet-dusk pattern. Magenta background, same rules.

## P5 — آرسام: بدن (مرجع: آرسام تأییدشده)
→ `art_in/ch01/parts/arsam_body_v3.png`
Same layout as P1 for Arsam, a 12-year-old boy: curly messy dark-brown hair, tan jacket with green trim, brown trousers, boots. No cape. (head without face, back hair, torso, pelvis, neck, upper arm, forearm, thigh, shin, boot.)

## P6 — آرسام: دست‌ها (۸) و چهره (۲۰)
→ `…/arsam_hands_v3.png` همان فهرست P2 ولی «hold a bow» به‌جای «hammer».
→ `…/arsam_face_v3.png` همان فهرست P3، چهرهٔ پسربچه، گردتر و معصوم‌تر.

## P7 — آرسام: وسایل
→ `art_in/ch01/parts/arsam_gear_v3.png`
[STYLE] [PARTS-RULES] Grid 5×2: yellow scarf knot piece, scarf segment 1, scarf segment 2, scarf tail end (segments stack into one long scarf), small brown satchel, wooden bow (unstrung curve, straight neutral), bowstring (thin line, separate), glowing arrow made of light (golden), quiver, small handheld lantern lamp (off).

## P8 — پیلو (مرجع: پیلو تأییدشده، سه مرحلهٔ رشد فقط مرحلهٔ ۱ فعلاً)
→ `art_in/ch01/parts/pilo_body_v3.png`
[STYLE] [PARTS-RULES] Baby orange fox with thin golden vein markings, big amber eyes (eyes NOT drawn here), fluffy tail. Four-legged, side view facing right. Parts, grid 4×3: (1) head WITHOUT eyes, nose or mouth, (2) near ear, (3) far ear, (4) torso with fluffy chest ruff, (5) foreleg upper, (6) foreleg lower with paw, (7) hind thigh, (8) hind lower leg with paw, (9) tail segment 1 (base), (10) tail segment 2, (11) tail segment 3 (tip, cream). Golden vein lines painted on the parts, flat bright gold so a glow can be added in-game.
→ `…/pilo_face_v3.png`: 8 eyes (open, half, closed, wide, happy-arc, sad, scared, sparkle-focus), 6 mouths/muzzles (closed, tiny open, chewing, tongue out, whimper, grin), 1 nose, 2 whisker sets.

## P9 — Murkling (دشمن)
→ `art_in/ch01/parts/murkling_v3.png`
[STYLE] [PARTS-RULES] Round fluffy purple smoke creature (use blue-violet and dark indigo, not pink). Parts grid 5×2: body ball WITHOUT eyes, 4 eyes (open glowing, half, wide alert, happy freed), 2 small puff arms, 2 small feet, top curl tuft. 
→ `…/murkling_fx_v3.png`: three smoke wisps, and a freed-light version of the body (same shape, warm white-gold, soft) — draw on pure BLACK #000000 background instead of magenta.

## P10 — ماهی دودی و پاسدار
→ `…/smoke_fish_v3.png` (magenta): body, 3 eyes, tail fin, dorsal fin, side fin; smoke trails ×3 on a separate black-background sheet `…/smoke_fish_fx_v3.png`.
→ `…/guardian_v3.png` (magenta): Murkling, 1.8× size, extra crown of smoke tufts (3 pieces), same part layout as P9.

## P11 — قطعات محیطی متحرک (magenta)
→ `art_in/ch01/parts/env_moving_v3.png`
[STYLE] [PARTS-RULES] Grid 4×3: vertical vine tile (seamless top-bottom), vine tip with curl, swing rope segment, swing handle, three big leaves of different shape, three reeds of different height, three sticky algae pieces, mushroom lamp OFF, mushroom lamp ON (soft warm glow painted, no halo).

## P12 — اشیای ثابت (مجزا، magenta) — از `L1_ART_02_OBJECTS.md` معتبر است
O1–O11 بدون تغییر؛ فقط پس‌زمینه را ماژنتا بگیر (نه سفید). تخم همه‌جا **طلایی**.

## P13 — زمین و آب (تایل‌پذیر)
→ `art_in/ch01/kit/ground_tiles_v3.png`
[STYLE] Seamless horizontally tileable ground strips on magenta: 3 grass-top soil strips (flat, up-slope 20°, down-slope 20°), soil underside fill tile, rock-face tile, moss log top, stone top; each strip 512×128 style, edges tileable. Plus water: surface wave strip (semi-transparent teal with light highlights, tileable), deep water fill tile (tileable, soft), shore edge pieces left and right. No borders box.

## P14 — پس‌زمینه‌ها (کامل، بدون زمین/پلتفرم/چمن پیش‌زمینه) (منسوخ — جایگزین: P21)
از `L1_ART_03_ENVIRONMENTS.md` و هنرهای فعلی `art_in/ch01/env/` معتبرند؛ **هر صحنه یک پالت و یک روشنایی**. اگر لازم شد: far/mid/near را جدا، mid/near روی ماژنتا با درختان قطع‌شده از پایین (نه تنه بریده با زمین).

## P15 — FX (روی مشکی خالص #000000، additive)
→ `art_in/ch01/fx/fx_sheet_v3.png`
[STYLE] No-character FX sheet on pure black: water splash drops (3), ripple rings (3), rising bubbles (3 sizes), golden light motes (6), light-arrow trail, spark burst, dust puff (warm), snow-like pollen, soft white-gold glow disc, soft cone gradient (white→transparent, for guard sight cone), freed-light burst rings.

## P16 — منو، نتیجه، داستان (کامل، بدون متن)
- `art_in/ch01/ui/menu_key_art_v3.png`: key art 16:9 — Arsam and baby fox Pilo on a hill at dawn, ancient clock tree in the distance, painted, left 40% calm for buttons. No text.
- `…/result_bg_v3.png`: warm forest clearing at golden hour, no palace/Arabic architecture.
- `…/story_01..06_v3.png`: 6 story panels 16:9: (1) grey forest and stopped clocks (2) the young grandfather under the tree seeing the glowing egg (3) Murkling smoke rising (4) grandfather running with the egg in his cloak (5) Arsam finding a faint light trail (6) baby fox in a smoke cage. No text.

## ترتیب پیشنهادی تولید
۱) P1–P4 پدربزرگ ۲) P5–P7 آرسام ۳) P8 پیلو ۴) P9–P10 دشمن ۵) P11، P13 ۶) P15 ۷) P16. پس از هر شیت برایم بفرست تا بررسی/برش کنم.

---
## P17 — پیچک و طناب (قطعه‌ای، magenta) — [STYLE] [PARTS-RULES] [SOFT-RULE]
→ `art_in/ch01/parts/vines_v3.png`
Grid 4×3: 3 vine stem segments of different length and slight curve (seamless at both ends), 3 vine tip pieces with a curl, 3 small leaf pairs, 1 large heart-shaped leaf, 2 tendrils, 1 rope segment, 1 rope knot. All as separate pieces.
## P18 — شاخه، برگ‌های بزرگ و تاج (magenta)
→ `…/branches_leaves_v3.png`
Grid 5×3: 3 branch segments (thick base, medium, thin tip) that connect end to end, 2 side twigs, 4 big leaf shapes (broad, long, round lily-like, fern frond), 3 foliage cluster pieces (small, medium, large), 3 single hanging leaf pieces.
## P19 — علف، نی، سرخس، قارچ‌فنر (magenta)
→ `…/plants_v3.png`
Grid 4×3: 4 grass blade tufts (each a separate tuft, 3 blades), 3 reeds of different height with a separate seed-head, 2 fern fronds, 1 bush clump, mushroom spring cap (separate), mushroom spring stem (separate) so the cap can squash.
## P20 — پل طنابی و تخته‌ها (magenta)
→ `…/rope_bridge_v3.png`
Parts: 3 plank pieces (different wear), 2 rope segment pieces (left/right rails, tileable ends), 2 end post pieces, 1 hanging knot. Separate pieces only.
## P21 — پس‌زمینه قطعه‌ای (برای هر محیط؛ ۶ محیط: dawn, trunk, pond, garden, grey, cage_cave)
هر محیط یک شیت magenta جدا: `art_in/ch01/env_kit/<env>_kit_v3.png`
[STYLE] [PARTS-RULES] [SOFT-RULE] Environment kit sheet for <env>: far-layer pieces (3 hill silhouettes, 3 cloud shapes, 3 distant tree trunks, 4 distant tree canopies), mid-layer (2 big tileable vertical trunks, 4 branch pieces, 6 foliage clusters, 3 hanging vine chains, 3 root pieces), near-layer (4 big corner leaves, 4 tall grass tufts, 3 ferns, 3 flowers). All pieces separate, no ground, no sky fill, no baked light. Color palette consistent per kit; use mid-value tones so the engine can tint it to night/grey.
(سپس `grey` را تنها با رنگ‌دهی از همین کیت بساز، نه نقاشی جدا؛ اگر شیت جدا خواستی `dawn` را با رنگ‌های خاکستری نقاشی کن.)
## P22 — نور و جو (روی مشکی، additive)
→ `…/fx/atmosphere_v3.png`: 4 light shaft rays (soft white-gold), 3 mist banks, 6 floating pollen/dust, 4 falling leaf pieces (separate, simple), 3 glow motes.
