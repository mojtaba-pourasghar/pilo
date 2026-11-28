# پرامپت‌های هنر فصل ۱ (برای تولید توسط مالک)

> ۲۸ نوامبر ۲۰۲۶. **اول بخش ۰ (کجا بگذاری) و بخش ۱ (بلوک سبک) را بخوان.** هر پرامپت = «بلوک سبک» + «بلوک موضوع». همه انگلیسی است تا مدل تصویر بهتر بفهمد. الهام: حس دست‌نقاش، نرم، رنگ‌های غنی؛ **هیچ‌چیز از بازی دیگر کپی نشود** (نام و شخصیت و طرح خودمان).

## ۰) کجا بگذاری (کمترین توکن)
**در گیت بگذار، نه در چت.** دلیل: عکس در چت هر بار کامل توکن می‌خورد و چند بار دیده می‌شود. در گیت من فقط همان فایلی را که لازم است باز می‌کنم.
- مسیر: `art_in/ch01/<گروه>/<نام>.png` (مثلاً `art_in/ch01/characters/arsam_sheet.png`).
- پیام کوتاه در چت کافی است: «آرسام گذاشتم».
- نام‌گذاری: `<id>_<نوع>_v<شماره>.png` — نوع: `sheet` (شیت ژست‌ها)، `parts` (قطعات برش)، `fx`، `bg_L1`…`bg_L7`، `concept`. مثال: `tikkit_sheet_v1.png`.
- مشخصات فایل: PNG، حداقل ۲۰۴۸ پیکسل ضلع بلند، پس‌زمینه **سفید ساده یا شفاف** (برای برش)، بدون متن و لوگو.
- اگر تعداد فایل زیاد است، هر گروه را zip نکن؛ مستقیم در پوشه.
- هر تصویر نهایی بعد از تأیید تو به `game_v4/art/` می‌رود؛ `art_in/` ورودی خام است.

## ۱) بلوک سبک (به ابتدای همهٔ پرامپت‌ها بچسبان)
```
STYLE: original 2D platformer game art, hand-painted storybook look, soft painterly shading with subtle gradients, rounded chunky shapes, warm saturated color palette, gentle rim light from top-left, thick-but-soft contour only where needed, readable silhouette at small size, charming and kid-friendly (ages 8-15), magical forest-fantasy mood. Characters drawn for cutout/rig animation: head, torso, upper/lower arms, hands, upper/lower legs, feet, scarf/cloak/tail as SEPARATE overlapping parts. Clean flat white background, no text, no logos, no watermark, no cast shadow on background.
NEGATIVE: photorealistic, 3D render, anime chibi cliche, copyrighted characters, existing game mascots, text, letters, UI, blurry, extra limbs, gore, blood, weapons pointed at faces, dark horror.
```
**ثابت‌ها برای همه:** روشنایی از بالا-چپ، لبهٔ کم، رنگ‌های اشباع‌دار، شکل‌های گرد.

## ۲) قهرمان‌ها
### ۲.۱ آرسام (جدید) — `arsam`
```
SUBJECT: Arsam, 12-year-old adventurer boy. Short messy dark-brown hair, big curious dark eyes, light-brown skin, small friendly smile. Cream tunic with green trim, brown shorts, wrapped cloth boots, long golden scarf with flowing ends, small leather satchel, hourglass pendant glowing sand-gold on chest. Slim athletic proportions, head about 1/4.5 of body height.
SHEET: one wide sheet, same scale, side view facing right: idle (3 frames: breathe/blink/scarf sway), walk (6), run (8), jump-start, jump-up, jump-peak, fall, land, glide with scarf spread, wall-cling, wall-jump, slide-down-slope, swing-on-vine (3), crouch, hurt, collect-pickup, victory, plus 3/4 front portrait and a back view. Add a separate PARTS sheet: head with 4 expressions (neutral, happy, scared, determined), torso, scarf in 3 segments, each arm/leg/hand/foot isolated, satchel, pendant.
```
### ۲.۲ پدربزرگِ جوان (قدیم) — `grandfather_young`
```
SUBJECT: the young grandfather as a 25-year-old clockmaker adventurer in the old world. Tall, calm, neat. Dark hair tied back, thin round spectacles pushed up on forehead, short neat beard shadow, sleeveless vest in deep teal, rolled shirt sleeves, tool belt with tiny gears and a small brass hammer, leather gloves, long cloak that can open as a glider (earth-brown with gold inner lining), brass wristwatch. Same proportions as Arsam but taller and broader.
SHEET: same pose list as Arsam, plus glide with cloak wide open, tool-use (turn lever), plant-seed, push/pull, victory. PARTS sheet as Arsam.
```
### ۲.۳ Tikkit (همراه) — `tikkit`
```
SUBJECT: Tikkit, tiny time-spirit companion. Egg-shaped golden-amber body, round clock-face on the belly with two small hands, two small feather-like wings made of drifting sand-light, big round shiny eyes, tiny feet. Adorable, warm glow, small particles of sand-light around it.
STATES (one row each, 4 poses minimum): (1) calm follow: hover bob, blink, tilt; (2) move/action: body stretched, wings fully open, sand trail, spinning clock hands; (3) attack/help: chest clock opens wide, bright golden pulse ring, eyes glowing; (4) transform/evolve: body glowing cracks of light, silhouette changing.
STAGES: Stage 1 small egg form; Stage 2 sleeker with ribbon wings; Stage 3 majestic crowned form with halo of floating hourglasses and long ribbon wings. Keep the same face and color identity across stages.
```
### ۲.۴ Verdlin — `verdlin`
```
SUBJECT: Verdlin, shy root-and-leaf companion. Small deer-fawn-like body made of woven roots and moss, tiny antler-buds sprouting leaves, big gentle green eyes, soft petal ears, vine tail. Stage 1 sprout, Stage 2 leaf-antlered young, Stage 3 grand antlers with flowering branches. States: calm follow, move (vines extend), attack/help (roots burst from ground), evolve (flowers bloom).
```
### ۲.۵ بابابزرگ ساعت‌ساز (پیر، هاب) — `grandfather_old`
```
SUBJECT: old clockmaker grandfather, warm gentle face, white beard and moustache, round spectacles, brown cardigan with brass buttons, pocket watch chain, kind tired eyes. Portrait bust (6 expressions: warm, worried, thinking, surprised, guilty, smiling) and one full-body standing pose.
```

## ۳) دشمن‌ها و نگهبان (بدون خشونت، ماورایی)
**الگو برای همه:** هر دشمن = خانوادهٔ Murk (دود بنفش-نیلی با چشم‌های سرخ-بنفش و ذرات شناور)؛ ردیف ۱ حالت دشمن، ردیف ۲ تلگراف حمله (بدن بزرگ‌تر و تیره‌تر)، ردیف ۳ ضربه/آسیب، ردیف ۴ **شکل آزادشده** (روشن، دوست‌داشتنی).
```
EN01 Murkling: small chick-shaped violet smoke cloud, two magenta glowing eyes -> released: Nimbeak, cute pale-blue cloud chick.
EN02 Barkshield: armored turtle-like creature with tree-bark shell, glowing eyes in shell gaps, floating bark shield -> released: Shardling, small crystal-shelled critter.
EN03 Murkangler: deep-forest anglerfish with violet lantern, floating fins -> released: Brinelet, round blue fish spirit.
EN04 Stiltmurk: tall stilt-legged creature on root stilts, branch-crowned head -> released: Rootstomp, friendly tall root walker.
EN05 Murkmoth: moth with smoky wings bearing eye-patterns, pollen cloud -> released: Dustwing, golden-dust moth.
EN06 Spinroot: spiky rolling root ball with crystal thorns -> released: Burrling, round fuzzy hedgehog-sprite.
EN07 Stumpguard: slow stump-shaped garden guardian with a light trail (neutral, not Murk).
EN08 Antlerion: enormous gentle stag spirit, antlers like a living tree with leaves and tiny lanterns, glowing amber heart crystal in chest. Two versions: smoke-bound (violet smoke wrapped, dim) and freed (warm gold light, leaves blooming). Plus Antlet, a small fawn with soft glowing spots.
```
**شیت‌های حرکتی بخواه:** idle (3)، walk/move (6)، telegraph (3)، attack (4)، hurt (2)، released (4).

## ۴) پس‌زمینه‌ها (۴ حس × ۷ لایه)
برای هر حس، ۷ لایه جدا، هر کدام **پانوراما بی‌درز افقی** با شفافیت (لایهٔ ۱ آسمان فقط تیره‌رنگ‌تر):
`L1 sky/far gradient · L2 far silhouettes · L3 mid-far shapes · L4 mid scenery · L5 near-mid foliage · L6 playable ground/platform kit · L7 foreground framing (leaves, roots, blurred, partial)`
```
ENV-A MEADOW & CANOPY (open, bright): morning golden light, huge ancient tree trunks, hanging vines, glowing dew drops, pollen drifting, distant misty valleys.
ENV-B UNDER-ROOTS (dark, enclosed): cavern of giant roots, soft violet-teal bioluminescence, fireflies, lantern light, hanging moss.
ENV-C WATERFALL & MIST: layered waterfalls, wet rocks, rainbow haze, slippery mossy stones, water spray.
ENV-D MUSHROOM VALLEY (colorful, dusk): giant glowing mushrooms, spores, warm magenta-teal light, bouncy caps.
OLD-WORLD variant of each: lush, saturated, alive. NEW-WORLD variant of each: grey-green desaturated, violet Murk fog, dim, with small hopeful glints of color.
```
**قطعات مسیر (کیت زمین):** سطح صاف، شیب بالا، شیب پایین، سرسره (لوله/ریشهٔ لغزان)، لبه، پرتگاه، پل چوبی سالم و فروریزنده، طناب/پیچک، قارچ فنر، دیوار برای دیوارپرش، سکوی متحرک؛ هر کدام با ظاهر قدیم و جدید.

## ۵) آیتم‌ها و موانع
```
Dew drop (collectible, glowing blue-silver) · coin (small golden gear-coin) · heart (green-gold, soft pulse) · half-heart · shield bubble (blue) · growth mote (small glowing seed) · Aura Gem (faceted colorful gem) · food (round berry) · diamond (crystal) · key (ornate brass hourglass-key, 3 variants) · checkpoint flag (light beam) · egg (companion egg with patterned shell) · coin pouch.
Obstacles: rope-tied log, falling log-bridge, spring mushroom (squash and stretch states), thorn bush, rolling stone, root gate that moves rhythmically, Murk fog wall (chase), seed-lock stone.
```
هر آیتم: حالت عادی + «جمع‌شدن» (۴ فریم).

## ۶) افکت‌ها (FX)
هر افکت شیت جدا با حداقل ۶–۸ فریم، پس‌زمینه سیاه یا شفاف:
```
dust puff (land/run), grass-leaf burst, water splash, sand-light trail (Tikkit), pollen drift, spring squash-ring, slide spark/water spray, vine snap, shield pop, heart pickup sparkle, dew pickup ping, key pickup burst, Murk smoke puff, Murk release (smoke -> light rings), Antlerion lullaby note rings, amber heart glow pulse, checkpoint beam, hit flash (soft, non-violent), evolve/Fuse aura rings, glide wind lines.
```
حرکت ثانویه را حتماً بخواه (شال، دم، برگ‌های شاخ، موی نرم).

## ۷) ترتیب پیشنهادی ارسال (برای صرفه‌جویی)
1. آرسام (sheet + parts) 2. Tikkit (۴ حالت) 3. پدربزرگِ جوان 4. پس‌زمینهٔ A قدیم/جدید 5. کیت زمین 6. Murkling و EN01 7. FX پایه 8. بقیه.
هر مرحله یک پوشه؛ بعد از هر گروه یک خط در چت بنویس تا همان‌ها را بررسی کنم. مرور و تأیید هر طرح پیش از ساخت صحنه الزامی است (قانون طراحی).
