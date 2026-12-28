# فصل ۱: همهٔ نیازهای هنر و صدا و همهٔ استثناهای «تا هنر نهایی»

گام ۱۲۱ (ممیزی پایان فصل ۱). همهٔ هنر L2 تا L8 **جانگهدار** است (قانون ۱۰). جزئیات هر مرحله در همان فایل مرحله است؛ این‌جا اولویت و جمع‌بندی است.

## ۱) اولویت‌ها

| اولویت | چه چیزی | فهرست کامل |
|---|---|---|
| P1 (مسیر اصلی، همیشه دیده می‌شود) | ریگ همراه و یاورهای لازم: پیلو (فرم ۱ تا ۳)، پیلوی کهن، وردلین، تامرل، کورین، درآوو، فنویل | `CH01_L2_ASSETS_NEEDED.md` تا `CH01_L8_ASSETS_NEEDED.md` |
| P1 | ریگ سه‌نمای پاسدارها و نگهبان آرنا: برینلت، ریشه‌کوب، Stiltmurk، Burrling، قارچ‌شاه، شاخ‌ریشه | L3، L4، L5، L6، L8 |
| P1 | آرنای L8-B: بچه‌آهوی دودزده، گره‌های ریشه، شکاف زمین، پیلوی پل‌شده | `CH01_L8_ASSETS_NEEDED.md` |
| P1 | تصویرهای بی‌متن کارت‌های داستان L2 تا L8 (اکنون جانگهدار عمومی) | `V6_STORY_CARDS_NEEDED.md` و فایل هر مرحله |
| P1 | پس‌زمینهٔ نقاشی‌شدهٔ مخصوص هر محیط (دست‌کم ۳ محیط در مرحله، قانون ۱۵)؛ اکنون L2 تا L8 از محیط‌های موجود قرض گرفته‌اند | هر فایل مرحله، بخش «محیط» |
| P2 (اشیای معما و خطر) | پل‌ها، ناودان‌ها، ریشه‌ها، قارچ‌ها، فانوس و منقل، ستون‌های شاخ، نت‌ها، دریچه‌ها؛ هر کدام «قبل/بعد» | هر فایل مرحله، بخش «اشیاء» |
| P2 | صداهای اختصاصی (اکنون قرضی)؛ منبع و مجوز در `docs/audio/sound_sources.json` | هر فایل مرحله، بخش «صدا»؛ `docs/audio/L3_SFX_NEEDED.md` |
| P3 (اختیاری و فروشگاهی) | همراه‌های کمکی (نیم‌بیک، شاردلینگ، برینلت، Burrling، Rootstomp، Capling، Dustwing، آهوک)، یاورهای اختیاری (کیمار، پرین، زاگو، تاشو)، آیکون‌ها، پوسته‌ها و گنج‌ها | `COMPANION_SHOP_ASSETS_NEEDED.md` و فایل مرحله‌ها |
| منتظر طرح مالک (نه فقط هنر) | صفحه‌هایی که طرح ندارند ساخته نشده‌اند (مثلاً پیشنهاد تقویتی پس از دو شکست، کارت کامل همراه) | `comms/DECISION_QUEUE.md` |

پوشهٔ `art_in/ch01/backgrounds/l3/` (نسخهٔ v1) رد شده و استفاده نشده است.

## ۲) استثناهای `until_final_art` (با ورود هنر نهایی باید حذف شوند)

### درز (seam_pixel_check): `tools/seam_allow.json` — 17 مورد

| مرحله | x | دلیل (متن فایل) |
|---|---|---|
| ch01_l1_a | 10110..10150 | L1 بسته (قانون ۲۸): the painted hollow trunk edge, seen under the fixed baseline clock (step 114) |
| ch01_l1_a | 19725..19765 | L1 بسته (قانون ۲۸): a painted trunk post (step 114, fixed clock) |
| ch01_l1_a | 23240..23275 | L1 بسته (قانون ۲۸): the sawn log end by the arch (step 114, fixed clock) |
| ch01_l1_a | 23375..23394 | L1 بسته (قانون ۲۸): the trunk post under the branch, a few px left of the 13 Dec entry (step 114) |
| ch01_l1_a | 24150..24215 | L1 بسته (قانون ۲۸): the ground seam of L1-A near x 24181, left as it is (Q147) |
| ch01_l3_b | 2425..2455 | the east edge of the dark placeholder alcove of the Nimbeak treasure (shared v6_treasure code art; first flagged in the step-113 rerun, stable; L3-B is locked) [Q146 asks; until the final art comes] |
| ch01_l4_b | 480..580 | the placeholder pole of the altar task (code art; the altar of the rhythm stone has no art yet - CH01_L4_ASSETS_NEEDED) [Q146 asks; until the final art comes] |
| ch01_l6_b | 3320..3400 | the painted vine he climbs out of the cellar with (drawn upright thing, looked at 23 Dec) |
| ch01_l6_b | 4640..4710 | a drawn giant-mushroom stem carrying a crown board, over the dark crown backdrop (placeholder upright thing, looked at 23 Dec) |
| ch01_l6_b | 4810..4890 | a drawn giant-mushroom stem carrying a crown board, over the dark crown backdrop (placeholder upright thing, looked at 23 Dec) |
| ch01_l6_b | 5440..5510 | a drawn giant-mushroom stem carrying a crown board, over the dark crown backdrop (placeholder upright thing, looked at 23 Dec) |
| ch01_l6_b | 5610..5690 | a drawn giant-mushroom stem carrying a crown board, over the dark crown backdrop (placeholder upright thing, looked at 23 Dec) |
| ch01_l6_b | 5930..5990 | the drawn stem of the second crumbling cap over the dark crown backdrop (placeholder upright thing, looked at 23 Dec) |
| ch01_l6_b | 6240..6320 | a drawn giant-mushroom stem carrying a crown board, over the dark crown backdrop (placeholder upright thing, looked at 23 Dec) |
| ch01_l6_b | 6420..6500 | a drawn giant-mushroom stem carrying a crown board, over the dark crown backdrop (placeholder upright thing, looked at 23 Dec) |
| ch01_l7_a | 2085..2140 | the painted vine up to the arbor (drawn upright thing, looked at 23 Dec) |
| ch01_l7_a | 2710..2755 | the drawn stalk under the arbor boards (placeholder upright thing, looked at 23 Dec) |

استثناهای دائمی همین فایل (بدون `until_final_art`: لبه‌ها و سفیدی‌های طراحی‌شدهٔ نقاشی): ch01_l1_a: 8، ch01_l1_b: 5، ch01_l2_a: 1، ch01_l2_b: 1، ch01_l3_b: 4، ch01_l4_a: 2، ch01_l4_b: 1

### سفیدی (scene_white_check): `tools/scene_white_allow.json` — 31 مورد

| مرحله | x | دلیل (متن فایل) |
|---|---|---|
| ch01_l1_a | 5207..5327 | L1 بسته (قانون ۲۸; step 114, the first fixed-clock baseline): the painted sun glow in the sky behind the hero (seen in the crop) |
| ch01_l1_b | 1493..1593 | L1 بسته (قانون ۲۸; step 114, the first fixed-clock baseline): the white-hot tip of a purple bolt in flight (a designed effect, seen) |
| ch01_l1_b | 2666..2786 | L1 بسته (قانون ۲۸; step 114, the first fixed-clock baseline): light through the painted root arch of the background (seen) |
| ch01_l1_b | 3384..3464 | L1 بسته (قانون ۲۸; step 114, the first fixed-clock baseline): the white-hot tip of a purple bolt in flight (a designed effect, seen) |
| ch01_l1_b | 7404..7504 | L1 بسته (قانون ۲۸; step 114, the first fixed-clock baseline): the white-hot burst of a purple bolt (a designed effect, seen) |
| ch01_l1_b | 12690..12780 | L1 بسته (قانون ۲۸): the white blotch of L1-B near (12735, 558), left as it is (Q147) |
| ch01_l2_a | 4380..4600 | the painted waterfall and its light in the placeholder backdrop (the same background art as the approved L3-A S5 exception; the moving sky layers bring it under the scan only in some frames; not a sprite edge or halo) [Q146 asks; until the final art comes] |
| ch01_l3_a | 2260..2360 | a pale light patch of the placeholder backdrop behind the blue murkling at the foot of the climb (background painting, 246 px) [Q142 asks; until the final art comes] |
| ch01_l3_a | 2650..2740 | a pale light gap in the painted background behind the wheel (placeholder backdrop of level 2; 55 px; Q140 asks) [Q141: approved only until the final art comes] |
| ch01_l3_a | 3990..4110 | the highlight of the heart pickup (the same designed glow approved for level 1, Q124) [Q141: approved only until the final art comes] |
| ch01_l3_a | 4380..5160 | the pale painted sky and clouds of the placeholder backdrop over S5 (the level-1/2 kit), seen since the upper route (Q141) frames the camera higher; background painting, not a sprite edge or halo [Q142 asks; until the final art comes] |
| ch01_l3_a | 4400..4950 | the painted waterfall of the S5 background painting behind the curtain pool (part of the background art, not a sprite edge or halo) [Q141: approved only until the final art comes] |
| ch01_l3_a | 5700..5790 | the eye glint of the guardian's placeholder rig at the arena door (en03, the same art as level 2; a specular highlight under 50 px; Q140 asks) [Q141: approved only until the final art comes] |
| ch01_l3_b | 3000..3250 | the pale sun glare and clouds of the placeholder painted sky behind S3 (the moving sky layers bring it under the scan only in some frames; background painting, not a sprite edge or halo) [Q146 asks; until the final art comes] |
| ch01_l3_b | 7080..7190 | the eye glint of the guardian's placeholder rig at the arena door (a specular highlight under 50 px; the same kind as the approved L3-A exception) [Q146 asks; until the final art comes] |
| ch01_l4_a | 2450..2560 | the highlight of the heart pickup in the hall (the same designed glow approved for level 1, Q124; as in L3-A) [until the final art comes] |
| ch01_l4_b | 748..848 | the designed shine of a dew drop by the crystal hall's murkling (as Q124/TASK_35; step 114 fixed-clock baseline) |
| ch01_l4_b | 4180..4330 | a pale mark on the antler of Stiltmurk's borrowed placeholder rig (en04, art of another chapter) at the arena door [Q146 asks; until the final art comes] |
| ch01_l4_b | 4880..5340 | the pale painted sky and clouds of the placeholder backdrop over the surface (S7; background painting, not a sprite edge or halo) [Q146 asks; until the final art comes] |
| ch01_l5_a | 3209..3309 | the highlight of the heart pickup on the middle floor (the designed glow approved in Q124) |
| ch01_l5_a | 3579..3679 | the highlight of the heart pickup on the flower ledge (the designed glow approved in Q124) |
| ch01_l5_a | 7100..7550 | the painted surf foam of the sea in the yard backdrop (old-kit background art, looked at 21 Dec, step 114) |
| ch01_l5_b | 2500..2880 | the pale painted sky seen between the vines / the painted clouds of the backdrop (old-kit background art, looked at, step 115; NEEDS_OWNER_APPROVAL) |
| ch01_l5_b | 5740..5840 | the pale painted sky seen between the vines / the painted clouds of the backdrop (old-kit background art, looked at, step 115; NEEDS_OWNER_APPROVAL) |
| ch01_l5_b | 6030..6500 | the pale painted sky seen between the vines / the painted clouds of the backdrop (old-kit background art, looked at, step 115; NEEDS_OWNER_APPROVAL) |
| ch01_l5_b | 6730..6830 | the pale painted sky seen between the vines / the painted clouds of the backdrop (old-kit background art, looked at, step 115; NEEDS_OWNER_APPROVAL) |
| ch01_l5_b | 6990..7100 | the pale painted sky seen between the vines / the painted clouds of the backdrop (old-kit background art, looked at, step 115; NEEDS_OWNER_APPROVAL) |
| ch01_l5_b | 7270..7380 | the pale painted sky seen between the vines / the painted clouds of the backdrop (old-kit background art, looked at, step 115; NEEDS_OWNER_APPROVAL) |
| ch01_l5_b | 7870..7970 | the pale painted sky seen between the vines / the painted clouds of the backdrop (old-kit background art, looked at, step 115; NEEDS_OWNER_APPROVAL) |
| ch01_l7_a | 3700..4500 | the surface light line of the spring water (the same water as L1) |
| ch01_l8_b | 3600..3690 | برق طراحی‌شدهٔ قلبِ برداشتنی (همان قلب بقیهٔ مرحله‌ها)؛ گام ۱۲۱ |

استثناهای دائمی همین فایل (بدون `until_final_art`: لبه‌ها و سفیدی‌های طراحی‌شدهٔ نقاشی): ch01_l1_a: 24، ch01_l1_b: 47، ch01_l2_a: 3، ch01_l2_b: 1، ch01_l3_b: 2، ch01_l4_b: 1، ch01_l6_a: 1، ch01_l7_a: 1، ch01_l8_a: 1

### `tools/art_alpha_allow.json` — 18 قطعه

سفیدِ طبیعی (گل، ابر، حباب، نور افزوده) یا قطعهٔ استفاده‌نشده؛ وابسته به هنر نهایی نیست: `n/lamp_cone`، `arsam/arrow_fade`، `arsam/arrow_flight`، `arsam/arrow_flight2`، `arsam/arrow_hit`، `atmosphere_v3/00`، `atmosphere_v3/03`، `atmosphere_v3/04`، `atmosphere_v3/05`، `atmosphere_v3/06`، `dawn_kit_v3/36`، `garden_kit_v3/05`، `trunk_kit_v3/13`، `l1_pond_v3/08`، `grandfather_face_v3/25`، `grandfather_face_v3/27`، `arsam_face_profile_v4/00`، `arsam_face_profile_v4/02`

## صداهای الگوهای تازهٔ آرنای L8-B (Q168)

اکنون بی‌صدا یا با صدای قرضی‌اند. منبع CC0/CC-BY یا ساختهٔ خود؛ ثبت در `docs/audio/sound_sources.json` (قاعدهٔ ۱۷).

| کلید پیشنهادی | کی پخش می‌شود | شرح صدا | طول | اولویت |
|---|---|---|---|---|
| `boss_spore_smoke` | ابر دود روی زمین (فاز ۱ و ۳) | دمیدن نرم و خفهٔ دود | ۱ تا ۱٫۵ث | P2 |
| `boss_roots_grow` | برپاشدن سپر ریشه‌ای و سه گره | ترک و خزیدن ریشه در خاک | ۱ث | P1 |
| `root_knot_cut` | بریدن هر گره | پارگی چوب تازه + جرقهٔ کوتاه | ۰٫۴ث | P1 |
| `boss_shield_down` | آخرین گره بریده شد | فروریختن ریشه‌ها | ۰٫۸ث | P2 |
| `fawn_appear` | بیرون‌آمدن سه بچه‌آهوی دودزده | نالهٔ ریز و ترسیده (نه دردناک) | ۰٫۶ث | P1 |
| `fawn_calm` | پیلو یا نور شاخ آرامشان می‌کند | آوای آرام و زنگ لطیف | ۰٫۸ث | P1 |
| `fawn_bump` | برخورد بچه‌آهو با قهرمان | تنهٔ نرم | ۰٫۲ث | P3 |
| `arena_swap_needed` | یاور باید عوض شود | دو نت هشدار دوستانه | ۰٫۵ث | P2 |
| `lullaby_faster` | تندشدن ضرب لالایی | همان ساز لالایی، دو ضرب تندشونده | ۱ث | P1 |
| `lullaby_beat_fast` | ضرب ۰٫۹۵ث | تیک ضرب با همان ساز | ۰٫۲ث | P2 |
| `ground_split` | بازشدن شکاف زمین | غرش و ترک سنگ و ریزش خاک | ۱٫۵ث | P1 |
| `pilo_bridge` | پیلو بزرگ می‌شود و پل می‌شود | آوای پیلو + دم گرم بزرگ‌شدن | ۱ث | P1 |
| `bridge_step` | گذشتن قهرمان از روی پیلو | گام نرم روی خز | ۰٫۲ث | P3 |

## نقاشی کارت‌های داستان L2 تا L8 (Q176)

کارت = یک نقاشی تمام‌قاب و بی‌حاشیه؛ هیچ اسپرایت یا قطعه‌ای رویش چیده نمی‌شود. نسبت ۱۶:۹ (۱۶۸۰×۹۴۴)، بی‌نوشته؛ یک‌پنجم پایین صحنه آرام بماند چون متن آنجا می‌نشیند. «موقت» = نقاشی موجودی که اکنون در بازی است. **P1** = نقاشی موجود با متن نمی‌خواند؛ P2 = فضای صحنه می‌خواند.

| کارت | متن | صحنهٔ لازم | موقت (`art/cards/`) | اولویت |
|---|---|---|---|---|
| `l2_in_1` | بعد از آن شب، دود مورک تا کنار رودخانه پیش آمد. | شب، دود بنفش مورک میان درخت‌ها می‌خزد و به کنار رودخانه می‌رسد | `dusk` | P1 |
| `l2_in_2` | پل کنده‌ها تنها راه کرانه‌ها بود، ولی تکیه‌گاهش لق بود. | پل کنده‌ای بزرگ روی رودخانهٔ پرآب، پایه‌ها در آب، وسطش لق (دو پیش‌نویس در art_in/ch01/story/cards منتظر انتخاب مالک) | `river_old` | P1 |
| `l2_in_3` | ساعت‌ساز جوان باید پل را محکم می‌کرد؛ هر کاری که امروز نیمه‌کاره بماند، فردا ویران می‌شود. | پدربزرگ جوان با ابزار، زیر پل پایهٔ سنگی می‌چیند | `forest_old` | P1 |
| `l2_mid_1` | سال‌ها گذشت. پل هنوز ایستاده، ولی چوب‌هایش خسته‌اند. | همان پل در دنیای جدید، خاکستری و خسته، هنوز ایستاده | `grey` | P1 |
| `l2_mid_2` | پایهٔ میانی که او چید، هنوز زیر پل نفس می‌کشد. | نمای نزدیک پایهٔ میانی خزه‌بسته زیر پل کهنه | `valley_new` | P1 |
| `l2_mid_partial_2` | پایهٔ میانی هیچ‌وقت چیده نشد؛ دهانهٔ وسط پل خالی مانده و می‌لرزد. | پل با دهانهٔ خالی میانی، تخته‌های آویزان، مه زیر آن | `forest_new` | P1 |
| `l2_out_1` | قطعهٔ ساعت پیدا شد. زنگ دور از دره صدایی داد. | آرسام قطعهٔ درخشان ساعت را در دست دارد، دره در پس‌زمینه | `valley_new` | P1 |
| `l2_out_2` | صدای آب می‌آمد؛ آبشار قدیمی منتظر بود. | آبشار قدیمی از دور میان درخت‌ها | `falls` | P2 |
| `l3_in_1` | آب با ترس از راهی پایین می‌ریخت که غار را بسته بود. | آبشار تند که دهانهٔ غار را بسته است | `falls` | P2 |
| `l3_in_2` | ساعت‌ساز و دوستانش دیدند اهرم‌های قدیمی هنوز زنده‌اند. | پدربزرگ جوان و تامرل کنار اهرم‌های قدیمی و چرخ آب | `water` | P1 |
| `l3_in_3` | باید آب را منحرف کند؛ دریچهٔ پشت آبشار فردا کار را راحت می‌کند. | دریچهٔ پشت آبشار و مسیر انحراف آب | `wheels` | P1 |
| `l3_mid_1` | بستر امروز خشک است و مجرای فرعی باز. | بستر خشک رود با سنگ‌های گرد و مجرای فرعی باز | `water` | P2 |
| `l3_mid_partial_1` | دریچهٔ فرعی هرگز باز نشد؛ غار هنوز زیر آب است. | غار زیر آب مانده، نور کم | `pond_under` | P2 |
| `l3_out_1` | کلیدک از ته حوضچه برگشت. | کلیدک از ته حوضچه بالا می‌آید، حلقه‌های آب | `pond` | P1 |
| `l3_out_2` | از دل ریشه‌ها صدای ضرب‌آهنگی می‌آمد. | دهانهٔ تاریک ریشه‌ها با نورهای تپنده | `log` | P2 |
| `l4_in_1` | ریشه‌ها زنده بودند و با ریتمی نامرئی می‌تپیدند. | ریشه‌های زندهٔ درخشان که می‌تپند | `roots` | P2 |
| `l4_in_2` | نقش‌هایی روی تنه‌ها حک بود؛ ترتیبش را هرکس بداند راه باز می‌شود. | نقش‌های حک‌شده روی تنهٔ درخت‌ها | `trunk` | P1 |
| `l4_in_3` | سه نشان روی ریشهٔ اصلی بماند تا آینده هم بداند. | پدربزرگ جوان سه نشان روی ریشهٔ اصلی می‌کَند | `roots` | P1 |
| `l4_mid_1` | امروز ریشه‌ها دوباره نت‌ها را به یاد می‌آورند. | همان ریشه‌ها در دنیای جدید، نشان‌ها روشن | `cage` | P1 |
| `l4_mid_partial_1` | نشان‌ها هیچ‌وقت حک نشد؛ ریشه‌ها خوابیده‌اند. | ریشه‌های خاموش و خوابیده، بی‌نشان | `cage` | P1 |
| `l4_out_1` | برگ طلسم در دست بود. | برگ طلسم درخشان در دست آرسام | `log` | P1 |
| `l4_out_2` | بالاتر، درختی عظیم سایه انداخته بود. | درختی عظیم که سایه‌اش همه‌جا را گرفته | `garden_l1` | P2 |
| `l5_in_1` | نهالی کوچک در خاک خشک می‌لرزید. | نهال کوچک لرزان در خاک ترک‌خورده | `forest_old` | P1 |
| `l5_in_2` | آب باید از میان ناودان‌ها تا ریشه‌اش می‌رسید. | ناودان‌های چوبی که آب را تا نهال می‌برند | `wheels` | P1 |
| `l5_in_3` | خاکش را با گردهٔ قدیمی غنی کن تا فردا شاخه‌هایش پل شوند. | پدربزرگ جوان گردهٔ طلایی روی خاک نهال می‌پاشد | `garden_l1` | P1 |
| `l5_mid_1` | امروز نهال درختی عظیم است و شاخه‌اش پل. | درخت غول‌پیکر، شاخهٔ پهنش مثل پل | `canopy` | P2 |
| `l5_mid_partial_1` | خاک هیچ‌وقت غنی نشد؛ درخت کوتاه و بی‌شاخه مانده. | همان درخت، کوتاه و بی‌شاخه و پژمرده | `forest_new` | P1 |
| `l5_out_1` | تخمی سبز لای شاخه‌ها خوابیده بود. | تخم سبز درخشان لای شاخه‌ها | `canopy` | P1 |
| `l5_out_2` | قارچ‌ها در دره منتظر یک بذر بودند. | درهٔ قارچ‌ها از بالا | `mushrooms` | P2 |
| `l6_in_1` | قارچ‌های دره از روشنایی تغذیه می‌کردند. | قارچ‌های درخشان دره | `mushrooms` | P2 |
| `l6_in_2` | بذرها را باید در جاهای درست می‌کاشتی. | پدربزرگ جوان بذرها را در خاک نرم می‌کارد | `mushrooms` | P1 |
| `l6_in_3` | سه بذر اضافه بکار؛ فردا آنجا سکو می‌شود. | سه بذر درخشان در سه گودال کنار هم | `mushrooms` | P1 |
| `l6_mid_1` | امروز قارچ‌های غول، پل‌های نرم‌اند. | قارچ‌های غول پل‌مانند در دنیای جدید، آرسام و پیلو روی کلاهک | `mushrooms` | P1 |
| `l6_mid_partial_1` | آن بذرها نیامدند؛ میان قارچ‌ها شکاف است. | میان دو قارچ غول شکاف مه‌آلود | `valley_new` | P1 |
| `l6_out_1` | نت اول لالایی در دست بود. | نت درخشان اول لالایی در دست آرسام | `night` | P1 |
| `l6_out_2` | باغ پنهان با صدای آرامی صدا زد. | دروازهٔ باغ پنهان با نور آرام | `garden` | P2 |
| `l7_in_1` | باغی که فقط با خاطره باز می‌شد. | باغ پنهان با طاق شاخ‌ها | `garden` | P2 |
| `l7_in_2` | سه نقش را باید در جایشان می‌گذاشتی. | سه جای خالی نقش روی سنگ‌ها | `garden` | P1 |
| `l7_in_3` | فانوس خاطره را روشن کن تا بعدها هم دیده شود. | پدربزرگ جوان فانوس خاطره را روشن می‌کند | `night` | P1 |
| `l7_mid_1` | امروز اتاق خاطره روشن است. | اتاق خاطره با فانوس روشن و نقاشی دیوار | `trunk` | P1 |
| `l7_mid_partial_1` | فانوس خاموش مانده؛ اتاق خالی است. | همان اتاق، تاریک و خالی، فانوس خاموش | `log` | P1 |
| `l7_out_1` | خاطرهٔ نقره‌ای پیدا شد؛ شاخ‌ریشه زمانی نگهبان جنگل بود. | خاطرهٔ نقره‌ای: شاخ‌ریشه، نگهبان جوان جنگل | `heart` | P1 |
| `l7_out_2` | کوه‌ها در دور صدا می‌زدند. | کوه‌ها در دور | `river_old` | P2 |
| `l8_in_1` | نگهبانِ جنگل با دود در جنگ بود. | شاخ‌ریشه در میان دود بنفش می‌جنگد | `heart` | P1 |
| `l8_in_2` | سنگِ آواز باید با لالایی بیدار شود. | سنگ آواز بزرگ که نور می‌گیرد | `garden` | P1 |
| `l8_in_3` | دو سنگِ کوچک را هم بیدار کن؛ فردا لالایی سه نت می‌خواهد. | پدربزرگ جوان دو سنگ کوچک را بیدار می‌کند | `heart` | P1 |
| `l8_mid_1` | امروز سنگ‌های آواز سه‌تا شده‌اند. | سه سنگ آواز روشن در دنیای جدید | `heart` | P1 |
| `l8_mid_partial_1` | فقط یکی صدا می‌دهد؛ لالایی ناقص است. | تنها یک سنگ روشن، دو تا خاموش | `grey` | P1 |
| `l8_out_1` | قلبِ اول نور گرفت و رنگِ سبز به دهکده برگشت. | قلب اول نورانی، رنگ سبز به دهکده برمی‌گردد (نزدیک به ch01_end_2_village) | `dawn` | P1 |
| `l8_out_2` | در برج، جای خالیِ دیگری دیده شد؛ تیک‌تاک از ساحل می‌آمد. | برج با جای خالی قلب‌ها، ساحل در دور (نزدیک به ch01_end_3_tower) | `meadow_dawn` | P1 |

## موجوداتی که اکنون هنر قرضی دارند (گام ۱۳۰، Q177)

این موجودات نقاشی خودشان را ندارند. تا رسیدن هنر، نزدیک‌ترین نقاشی مخزن با رنگ دیگر به‌جایشان است (`game_v4/scripts/rig/blank_rig.gd`، `CREATURE`). برای هر کدام یک ریگ مفصلی لازم است (قانون ۲۷): آرام و دودزده، نمای راست، کف پا روی خط.

| موجود | اکنون به‌جایش | چه فرقی باید داشته باشد | اولویت |
|---|---|---|---|
| Nimbeak | پرندهٔ محیط، آبی | نوک خمیدهٔ درخشان، تاج پر | P3 |
| Smoke Crow | همان پرنده، بنفش تیره | کلاغ دودی، لبه‌های محو | P2 |
| Dustwing | پروانهٔ محیط | بال گردآلود، بدن شب‌پره | P3 |
| Rootstomp | بارک‌شیلد آزاد | پای ریشه‌ای پهن | P2 |
| Shardling | بارک‌شیلد آزاد، آبی | تن بلوری | P3 |
| Brinelet | ماهی دودی، فیروزه‌ای | نگهبان آب، باله‌های کف | P1 |
| Burrling | اسپین‌روت آزاد | گلولهٔ خار | P1 |
| Root Beetle | اسپین‌روت دودزده | سوسک با شاخ ریشه‌ای | P2 |
| Capling | مورکلینگ آزاد با کلاه قارچ | قارچ زنده | P3 |
| آهوک شاخ‌نور | شاخ‌ریشهٔ آرام، کوچک | بچه‌آهو با شاخ روشن | P3 |
| پژواک | مورکلینگ آبی نیمه‌محو | سایهٔ روشن خود قهرمان | P2 |
| آدم برگی | تن پرین، سبز، با تاج برگ | تن از برگ و شاخه | P2 |
