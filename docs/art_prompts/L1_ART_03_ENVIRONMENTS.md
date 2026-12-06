# محیط‌های پهن نقاشی‌شده — مرحلهٔ ۱ (نسخهٔ ۲)
**چرا:** پس‌زمینهٔ فعلی از تکه‌های جدا ساخته شده و درخت و قارچ «افتاده» به نظر می‌رسد. اینجا هر محیط **به‌صورت صحنهٔ نقاشی‌شدهٔ کامل** با لایه‌های عمق ساخته می‌شود تا طبیعی و هماهنگ باشد.
**قالب هر محیط:** سه لایه با نام یکسان: `*_far` (آسمان و دورنما، کامل و بدون شفافیت)، `*_mid` (درختان و صخره‌های میانه روی **پس‌زمینهٔ سفید** تا شفاف شود)، `*_near` (قاب جلو: برگ، ریشه، ساقه، گیاه، روی **پس‌زمینهٔ سفید**).
هر لایه: **بسیار پهن (ترجیحاً ۲۱:۹ یا پهن‌ترین نسبت کانوا)**، **افقی بی‌درز** (لبهٔ چپ و راست به هم بخورد)، افق پایین‌تر از وسط تا زمین بازی پایین فضا بگیرد، پایین ۳۰٪ تصویر نسبتاً خالی (زمین قابل‌بازی کد/نقاشی روی آن می‌نشیند).
همه: [STYLE] + مرجع هنر `art_in/ch01/backgrounds/layers` برای هماهنگی رنگ.
ذخیره: `art_in/ch01/env/l1_<نام>_far.png` و `_mid.png` و `_near.png`.

## E1 «سپیده‌دم جنگل» (A صحنه ۱–۳، ۸) — قدیم، زنده و درخشان
`far: [STYLE] Very wide seamless panorama, a golden sunrise over a lush living forest valley, soft misty far hills, distant waterfall, sky with warm peach and pale blue clouds, volumetric light rays, birds far away. mid: [STYLE] Wide seamless layer of big ancient trees with thick trunks and roots and hanging vines, mossy rocks, glowing flowers, ferns, on white. near: [STYLE] Wide seamless foreground framing on white: leaves, drooping vines, fern fronds, flower stems, soft blur at edges, upper and lower edges only.`
## E2 «تنهٔ توخالی کهن» (A صحنه ۴) — داخل درخت
`far: [STYLE] Very wide seamless interior of a gigantic hollow tree trunk, deep warm brown and amber, a round opening far above letting golden light shafts fall, glowing mushrooms on walls, hanging roots, cozy mysterious mood. mid: ... carved shelves, root arches, glowing bracket fungi, vine curtains on white. near: ... dangling roots and moss on white.` 
نکته: برای این محیط یک نسخهٔ **بلند عمودی** هم بسازید: `l1_trunk_vertical_far.png` (۲:۳، بالا روزنهٔ نور، پایین تاریک‌تر).
## E3 «برکهٔ نورانی و جزیره» (A صحنه ۵–۷) — آب
`far: [STYLE] Very wide seamless panorama of a glowing turquoise pond cave-lake at golden hour, the great ancient tree at the left far side, soft reflections on water, drifting light motes, distant rock walls with waterfalls, misty. mid: ... rock pillars, lily pads, reeds, a small rock island in the middle on white. near: ... foreground reeds, hanging roots, water splash edges on white.` همراه با نسخهٔ **زیرآب** `l1_pond_under_far.png` (نور از بالا، حباب، گیاه آبی-فیروزه‌ای، سنگ‌ها، ماهی‌های دور).
## E4 «باغ پنهان» (A صحنه ۸) — آرام و امن
`far: [STYLE] Very wide seamless panorama of a hidden secret garden clearing inside the forest, soft green and gold light, a big tree with a cozy hollow, flowers, fireflies in daylight sparkles, gentle peaceful mood. mid: ... bushes, flower beds, stone arch with moss on white. near: ... foreground flowers and leaves on white.`
## E5 «جنگل خاکستری» (B صحنه ۱–۲) — نسخهٔ امروز E1
`far: [STYLE] The SAME composition as E1 (attach l1_E1_far) but grey and desaturated: pale grey-green fog, no sun, faded sky, very faint hint of pink at one point, violet Murk smoke drifting in the valley, sad but beautiful. mid: ... the same big trees, bare patches, grey moss, a few dead branches, on white. near: ... drooping grey leaves, bare vines on white.`
## E6 «غار قفس دودی» (B صحنه ۲)
`far: [STYLE] Very wide seamless dark cave of giant roots with violet Murk smoke clouds, soft violet-teal glow of a few mushrooms, a pale beam from a hole in the ceiling, mysterious not scary. mid: ... root pillars, hanging stone teeth, smoky tendrils on white. near: ... dark root silhouettes and dangling moss on white.`
## E7 «چمنزار خانهٔ پیلو» (B صحنه ۳–۶) — سه زمان روز
سه نسخه از **یک چیدمان**: `l1_meadow_dusk`، `l1_meadow_night`، `l1_meadow_dawn`. هر کدام far و mid و near (جمعاً ۹ تصویر؛ می‌توانید ابتدا far و mid را بسازید).
`far dusk: [STYLE] Very wide seamless meadow valley at dusk, orange and violet sky, first stars, lingering grey fog fading, a few faded glints of color. mid: ... gentle hills, small trees, a mossy boulder cluster on white. near: ... grass tufts and flowers on white.`
`night: same composition, deep blue night, fireflies, glowing mushrooms on the ground lighting softly.`
`dawn: same composition, soft pink-gold dawn, the first fresh green color returning in patches over grey.`
## زمین قابل‌بازی (کیت) → `art_in/ch01/kit/l1_ground_kit_v1.png`
`[STYLE] A modular ground tile kit for a side-scrolling platformer, seen from the side on white: flat grass-topped soil piece (3 lengths), gentle slope up, gentle slope down, steep slope, step up, step down, pit edge left and right, thin floating platform with grass top and roots under it (3 lengths), cliff end cap, underside of soil with roots, a wooden plank bridge (2 lengths), a stone ledge. Two versions side by side: lush warm golden-green (old world) and grey-green desaturated (new world). The surface edge must be a clean line so pieces tile horizontally.`
