# فهرست هنر فصل ۱ — دستهٔ ورودی ۶ دسامبر ۲۰۲۶ (TASK_22)

> تولیدشده با `game_v4/tools/build_rig_intake.py` و `export_intake_items.py`. هر قطعه ← شمارهٔ برش (ترتیب خواندن `slice_sheet.py`، `dil` ذکر شده؛ پیش‌فرض ۴) ← فایل. نسخه‌های پردازش‌شده: `art_proc/ch01/...`. مانیفست ریگ: `game_v4/data/rig_<id>.json` + `game_v4/art/rig/<id>/`. contact sheet هر ریگ: `docs/screens/task22/rigs/<id>.jpg`؛ هر شیت برش‌خورده: `docs/screens/task22/slices/`.
> **همهٔ ریگ‌ها «چیدمان مرحلهٔ اول» (بر پایهٔ آناتومی) هستند؛ مفصل‌ها تنظیم نشده‌اند.** فهرست «جا نیفتاد» هر ریگ در کلید `unplaced` مانیفست است و در `ART_INTAKE_REPORT.md` خلاصه شده.

## ریگ‌ها

| id | قطعه‌ها | منبع | یادداشت‌ها |
|---|---|---|---|
| `fox_s1` | 13 (+5 تصویر جایگزین، 3 اضافه) | `characters/fox_s1_parts_v2` | eye: overlay put at (0.66, 0.40) of the head, scale 0.42 (the empty eye socket of the head measured: centre (231,152), 66x49 px); NOT pixel-matched: the eye pictures are painted at another scale/style than the head; eye: the pictures of fox |
| `fox_s2` | 14 (+5 تصویر جایگزین، 4 اضافه) | `characters/fox_s2_parts_v1` | eye: overlay put at (0.69, 0.45) of the head, scale 0.40 (by eye); NOT pixel-matched: the eye pictures are painted at another scale/style than the head; the second set of tail pictures (#13-15) is a duplicate of #10-12: kept as extras, not  |
| `fox_s3` | 13 (+5 تصویر جایگزین، 5 اضافه) | `characters/fox_s3_parts_v1` | eye: overlay put at (0.72, 0.49) of the head, scale 0.40 (by eye); NOT pixel-matched: the eye pictures are painted at another scale/style than the head; CROWN: the head picture (#00) already has the crown painted on it AND fox_s3_eyes_tail_ |
| `verdlin` | 8 (+5 تصویر جایگزین، 10 اضافه) | `characters/verdlin_side_v2` | eye: overlay put at (0.85, 0.66) of the head, scale 0.50 (by eye); NOT pixel-matched: the eye pictures are painted at another scale/style than the head; the head has its eye painted; the eye pictures #10-14 (open, angry, wide, closed, sleep |
| `antlerion_calm` | 11 (+0 تصویر جایگزین، 2 اضافه) | `enemies/antlerion_side_v2` | the head picture already has its antlers painted on it: the two loose antler pictures are extras (x_antler_a/b), not parts; leg order: pieces 6,7,8,9 are the four legs in reading order; which is near/far is a guess |
| `antlerion_murk` | 11 (+0 تصویر جایگزین، 2 اضافه) | `enemies/antlerion_side_v2` | the head picture already has its antlers painted on it: the two loose antler pictures are extras (x_antler_a/b), not parts; leg order: pieces 20,21,22,23 are the four legs in reading order; which is near/far is a guess |
| `antlerion_freed` | 11 (+0 تصویر جایگزین، 2 اضافه) | `enemies/antlerion_side_v2` | the head picture already has its antlers painted on it: the two loose antler pictures are extras (x_antler_a/b), not parts; leg order: pieces 34,35,37,38 are the four legs in reading order; which is near/far is a guess; freed row: glow flec |
| `en05_murkmoth_murk` | 8 (+2 تصویر جایگزین، 3 اضافه) | `enemies/en05_murkmoth_side_v2` | eye: overlay put at (0.74, 0.46) of the head, scale 0.60 (by eye); NOT pixel-matched: the eye pictures are painted at another scale/style than the head; the sheet has no assembled picture: layout by anatomy; the far wing is a different pict |
| `en05_murkmoth_freed` | 8 (+2 تصویر جایگزین، 3 اضافه) | `enemies/en05_murkmoth_side_v2` | eye: overlay put at (0.74, 0.46) of the head, scale 0.60 (by eye); NOT pixel-matched: the eye pictures are painted at another scale/style than the head; freed: only one eye picture (#19) |
| `en01_murkling_murk` | 7 (+2 تصویر جایگزین، 5 اضافه) | `enemies/en01_murkling_side_v2` | the body picture (#01) carries the tuft; the loose wisps #04,#10-12 are extras |
| `en01_murkling_freed` | 8 (+2 تصویر جایگزین، 4 اضافه) | `enemies/en01_murkling_side_v2` | the body #16 already has its tuft: the loose tuft #15 sits behind it (may double) |
| `en02_barkshield_murk` | 7 (+2 تصویر جایگزین، 4 اضافه) | `enemies/en02_barkshield_side_v2` | the snout (#03/#15) is a separate muzzle laid over the head's mouth (a lower jaw for the bite?); the crest sits on the shell |
| `en02_barkshield_freed` | 7 (+2 تصویر جایگزین، 4 اضافه) | `enemies/en02_barkshield_side_v2` | the snout (#03/#15) is a separate muzzle laid over the head's mouth (a lower jaw for the bite?); the crest sits on the shell |
| `en03_murkangler_murk` | 5 (+0 تصویر جایگزین، 5 اضافه) | `enemies/en03_murkangler_side_v2` | the picture #02 is the whole fish (head, eye, lure and fin painted in): the parts are extra pictures for animation (tail, fins, jaw), they overlap the painted ones; the eye (#11/#12) is NOT fitted |
| `en03_murkangler_freed` | 5 (+0 تصویر جایگزین، 5 اضافه) | `enemies/en03_murkangler_side_v2` | the picture #20 is the whole fish (head, eye, lure and fin painted in): the parts are extra pictures for animation (tail, fins, jaw), they overlap the painted ones; the eye (#28/#29) is NOT fitted |
| `en04_stiltmurk_murk` | 5 (+0 تصویر جایگزین، 6 اضافه) | `enemies/en04_stiltmurk_side_v3` | v3 sheet (v2 was front-facing). #01 is the body with its head; the stilts #05/#06 each have a belly bulb that duplicates it: the stilts are put under the body, overlapping; the head #02 and antlers #00 are extras: they have a WHITE window ( |
| `en04_stiltmurk_freed` | 5 (+0 تصویر جایگزین، 6 اضافه) | `enemies/en04_stiltmurk_side_v3` | freed: #13 has a leaf wing on the back (painted into the body) |
| `en06_spinroot_murk` | 5 (+4 تصویر جایگزین، 13 اضافه) | `enemies/en06_spinroot_side_v2` | 'body' (#00) is the whole ball with the face already painted: the eye/mouth pictures are overlays (position by anatomy, not fitted). Rolling frames: slice dil 1 #10-13 (dil 4 merges them in #09) |
| `en06_spinroot_freed` | 5 (+4 تصویر جایگزین، 13 اضافه) | `enemies/en06_spinroot_side_v2` | freed rolling frames: one strip #35 (the 4 balls are one piece at dil 4) |
| `en07_stumpguard` | 3 (+6 تصویر جایگزین، 6 اضافه) | `enemies/en07_stumpguard_side_v2` | ONE state only (no murk/freed rows): it never attacks (EN07). Pieces from the dil-1 slicing (faces, arm and foot are merged on the dil-4 list). The body #00 is the whole figure; face/bell are overlays by anatomy |

### قطعه‌های هر ریگ (نام ← منبع)

**fox_s1**: body←fox_s1_parts_v2#04، leg_f_far←fox_s1_parts_v2#06، leg_b_far←fox_s1_parts_v2#08، tail_1←fox_s1_parts_v2#09، tail_2←fox_s1_parts_v2#10، tail_3←fox_s1_parts_v2#11، leg_f_near←fox_s1_parts_v2#05، leg_b_near←fox_s1_parts_v2#07، head←fox_s1_parts_v2#00، ear_far←fox_s1_parts_v2#01، ear_near←fox_s1_parts_v2#02، jaw←fox_s1_parts_v2#03، eye←fox_s1_parts_v2#01
  - eye (جایگزین‌ها): open←fox_s1_eyes_charm_v1#01، wink←fox_s1_eyes_charm_v1#02، wide←fox_s1_eyes_charm_v1#03، narrow←fox_s1_eyes_charm_v1#04، sleepy←fox_s1_eyes_charm_v1#05
  - extras (فایل `x_<نام>.png`): charm←fox_s1_eyes_charm_v1#00، empty_socket_a←fox_s1_eyes_charm_v1#10، empty_socket_b←fox_s1_eyes_charm_v1#11

**fox_s2**: wing_far←fox_s2_parts_v1#09، body←fox_s2_parts_v1#03، wing_near←fox_s2_parts_v1#08، tail_1←fox_s2_parts_v1#10، tail_2←fox_s2_parts_v1#11، tail_3←fox_s2_parts_v1#12، leg_f_far←fox_s2_parts_v1#05، leg_b_far←fox_s2_parts_v1#07، leg_f_near←fox_s2_parts_v1#04، leg_b_near←fox_s2_parts_v1#06، head←fox_s2_parts_v1#00، ear←fox_s2_parts_v1#01، muzzle←fox_s2_parts_v1#02، eye←fox_s2_parts_v1#01
  - eye (جایگزین‌ها): open←fox_s2_eyes_charm_v1#01، wink←fox_s2_eyes_charm_v1#02، wide←fox_s2_eyes_charm_v1#03، narrow←fox_s2_eyes_charm_v1#04، sleepy←fox_s2_eyes_charm_v1#05
  - extras (فایل `x_<نام>.png`): charm←fox_s2_eyes_charm_v1#00، tail_spare_1←fox_s2_parts_v1#13، tail_spare_2←fox_s2_parts_v1#14، tail_spare_3←fox_s2_parts_v1#15

**fox_s3**: wing_far←fox_s3_parts_v1#08، body←fox_s3_parts_v1#02، wing_near←fox_s3_parts_v1#07، tail_1←fox_s3_parts_v1#09، tail_2←fox_s3_parts_v1#10، tail_3←fox_s3_parts_v1#11، leg_f_far←fox_s3_parts_v1#04، leg_b_far←fox_s3_parts_v1#06، leg_f_near←fox_s3_parts_v1#03، leg_b_near←fox_s3_parts_v1#05، head←fox_s3_parts_v1#00، ear←fox_s3_parts_v1#01، eye←fox_s3_parts_v1#00
  - eye (جایگزین‌ها): open←fox_s3_eyes_tail_crown_v1#00، wink←fox_s3_eyes_tail_crown_v1#01، wide←fox_s3_eyes_tail_crown_v1#02، narrow←fox_s3_eyes_tail_crown_v1#03، sleepy←fox_s3_eyes_tail_crown_v1#04
  - extras (فایل `x_<نام>.png`): tail_big←fox_s3_eyes_tail_crown_v1#05، crown_loose←fox_s3_eyes_tail_crown_v1#06، tail_spare_1←fox_s3_parts_v1#12، tail_spare_2←fox_s3_parts_v1#13، tail_spare_3←fox_s3_parts_v1#14

**verdlin**: vine_tail←verdlin_side_v2#06، torso←verdlin_side_v2#01، arm_far←verdlin_side_v2#03، foot_far←verdlin_side_v2#05، foot_near←verdlin_side_v2#04، head←verdlin_side_v2#00، arm_near←verdlin_side_v2#02، eye←verdlin_side_v2#10
  - eye (جایگزین‌ها): open←verdlin_side_v2#10، angry←verdlin_side_v2#11، wide←verdlin_side_v2#12، closed←verdlin_side_v2#13، sleepy←verdlin_side_v2#14
  - extras (فایل `x_<نام>.png`): bud←verdlin_side_v2#07، bloom_half←verdlin_side_v2#08، bloom_open←verdlin_side_v2#09، roots_a←verdlin_side_v2#15، roots_b←verdlin_side_v2#16، roots_c←verdlin_side_v2#17، sprout_1←verdlin_side_v2#18، sprout_2←verdlin_side_v2#19، sprout_3←verdlin_side_v2#20، sprout_4←verdlin_side_v2#21

**antlerion_calm**: tail←antlerion_side_v2#10، body←antlerion_side_v2#05، leg_b_far←antlerion_side_v2#08، leg_f_far←antlerion_side_v2#07، leg_b_near←antlerion_side_v2#09، leg_f_near←antlerion_side_v2#06، neck←antlerion_side_v2#03، chest←antlerion_side_v2#04، head←antlerion_side_v2#00، jaw←antlerion_side_v2#12، heart←antlerion_side_v2#11
  - extras (فایل `x_<نام>.png`): antler_a←antlerion_side_v2#01، antler_b←antlerion_side_v2#02

**antlerion_murk**: tail←antlerion_side_v2#24، body←antlerion_side_v2#19، leg_b_far←antlerion_side_v2#22، leg_f_far←antlerion_side_v2#21، leg_b_near←antlerion_side_v2#23، leg_f_near←antlerion_side_v2#20، neck←antlerion_side_v2#17، chest←antlerion_side_v2#18، head←antlerion_side_v2#13، jaw←antlerion_side_v2#14، heart←antlerion_side_v2#25
  - extras (فایل `x_<نام>.png`): antler_a←antlerion_side_v2#15، antler_b←antlerion_side_v2#16

**antlerion_freed**: tail←antlerion_side_v2#39، body←antlerion_side_v2#33، leg_b_far←antlerion_side_v2#37، leg_f_far←antlerion_side_v2#35، leg_b_near←antlerion_side_v2#38، leg_f_near←antlerion_side_v2#34، neck←antlerion_side_v2#30، chest←antlerion_side_v2#32، head←antlerion_side_v2#26، jaw←antlerion_side_v2#31، heart←antlerion_side_v2#40
  - extras (فایل `x_<نام>.png`): antler_a←antlerion_side_v2#28، antler_b←antlerion_side_v2#29

**en05_murkmoth_murk**: wing_far←en05_murkmoth_side_v2#09، tail←en05_murkmoth_side_v2#05، body←en05_murkmoth_side_v2#02، foot_far←en05_murkmoth_side_v2#11، foot_near←en05_murkmoth_side_v2#10، head←en05_murkmoth_side_v2#03، wing_near←en05_murkmoth_side_v2#04، eye←en05_murkmoth_side_v2#06
  - eye (جایگزین‌ها): open←en05_murkmoth_side_v2#06، alt←en05_murkmoth_side_v2#07
  - extras (فایل `x_<نام>.png`): wisp_0←en05_murkmoth_side_v2#00، wisp_1←en05_murkmoth_side_v2#08، wisp_2←en05_murkmoth_side_v2#12

**en05_murkmoth_freed**: wing_far←en05_murkmoth_side_v2#23، tail←en05_murkmoth_side_v2#18، body←en05_murkmoth_side_v2#15، foot_far←en05_murkmoth_side_v2#25، foot_near←en05_murkmoth_side_v2#24، head←en05_murkmoth_side_v2#16، wing_near←en05_murkmoth_side_v2#17، eye←en05_murkmoth_side_v2#19
  - eye (جایگزین‌ها): open←en05_murkmoth_side_v2#19، alt←en05_murkmoth_side_v2#19
  - extras (فایل `x_<نام>.png`): wisp_0←en05_murkmoth_side_v2#13، wisp_1←en05_murkmoth_side_v2#22، wisp_2←en05_murkmoth_side_v2#27

**en01_murkling_murk**: wing_far←en01_murkling_side_v2#00، foot_far←en01_murkling_side_v2#07، foot_near←en01_murkling_side_v2#06، body←en01_murkling_side_v2#01، wing_near←en01_murkling_side_v2#03، beak←en01_murkling_side_v2#02، eye←en01_murkling_side_v2#08
  - eye (جایگزین‌ها): open←en01_murkling_side_v2#08، blink←en01_murkling_side_v2#09
  - extras (فایل `x_<نام>.png`): wisp_a←en01_murkling_side_v2#04، wisp_b←en01_murkling_side_v2#10، wisp_c←en01_murkling_side_v2#11، wisp_d←en01_murkling_side_v2#12، assembled←en01_murkling_side_v2#05

**en01_murkling_freed**: wing_far←en01_murkling_side_v2#13، foot_far←en01_murkling_side_v2#20، foot_near←en01_murkling_side_v2#19، body←en01_murkling_side_v2#16، wing_near←en01_murkling_side_v2#14، beak←en01_murkling_side_v2#17، eye←en01_murkling_side_v2#21، tuft←en01_murkling_side_v2#15
  - eye (جایگزین‌ها): open←en01_murkling_side_v2#21، closed←en01_murkling_side_v2#22
  - extras (فایل `x_<نام>.png`): sparkle_a←en01_murkling_side_v2#23، sparkle_b←en01_murkling_side_v2#24، sparkle_c←en01_murkling_side_v2#25، assembled←en01_murkling_side_v2#18

**en02_barkshield_murk**: tail←en02_barkshield_side_v2#11، leg_b_far←en02_barkshield_side_v2#09، leg_f_far←en02_barkshield_side_v2#10، shell←en02_barkshield_side_v2#02، leg_b_near←en02_barkshield_side_v2#07، leg_f_near←en02_barkshield_side_v2#08، head←en02_barkshield_side_v2#00
  - head (جایگزین‌ها): open←en02_barkshield_side_v2#00، alt←en02_barkshield_side_v2#04
  - extras (فایل `x_<نام>.png`): snout←en02_barkshield_side_v2#03، crest←en02_barkshield_side_v2#06، crest_big←en02_barkshield_side_v2#05، assembled←en02_barkshield_side_v2#01

**en02_barkshield_freed**: tail←en02_barkshield_side_v2#28، leg_b_far←en02_barkshield_side_v2#26، leg_f_far←en02_barkshield_side_v2#27، shell←en02_barkshield_side_v2#20، leg_b_near←en02_barkshield_side_v2#24، leg_f_near←en02_barkshield_side_v2#25، head←en02_barkshield_side_v2#14
  - head (جایگزین‌ها): open←en02_barkshield_side_v2#14، alt←en02_barkshield_side_v2#21
  - extras (فایل `x_<نام>.png`): snout←en02_barkshield_side_v2#15، crest←en02_barkshield_side_v2#22، crest_big←en02_barkshield_side_v2#23، assembled←en02_barkshield_side_v2#19

**en03_murkangler_murk**: tail←en03_murkangler_side_v2#04، fin_far←en03_murkangler_side_v2#07، body←en03_murkangler_side_v2#02، fin_near←en03_murkangler_side_v2#08، jaw_low←en03_murkangler_side_v2#05
  - extras (فایل `x_<نام>.png`): tail_b←en03_murkangler_side_v2#06، fin_c←en03_murkangler_side_v2#09، fin_d←en03_murkangler_side_v2#10، eye_a←en03_murkangler_side_v2#11، eye_lid←en03_murkangler_side_v2#12

**en03_murkangler_freed**: tail←en03_murkangler_side_v2#21، fin_far←en03_murkangler_side_v2#24، body←en03_murkangler_side_v2#20، fin_near←en03_murkangler_side_v2#25، jaw_low←en03_murkangler_side_v2#22
  - extras (فایل `x_<نام>.png`): tail_b←en03_murkangler_side_v2#23، fin_c←en03_murkangler_side_v2#26، fin_d←en03_murkangler_side_v2#27، eye_a←en03_murkangler_side_v2#28، eye_lid←en03_murkangler_side_v2#29

**en04_stiltmurk_murk**: stilt_far←en04_stiltmurk_side_v3#06، body←en04_stiltmurk_side_v3#01، stilt_near←en04_stiltmurk_side_v3#05، arm_far←en04_stiltmurk_side_v3#04، arm_near←en04_stiltmurk_side_v3#03
  - extras (فایل `x_<نام>.png`): head_loose←en04_stiltmurk_side_v3#02، antlers_loose←en04_stiltmurk_side_v3#00، wisp_a←en04_stiltmurk_side_v3#07، wisp_b←en04_stiltmurk_side_v3#08، wisp_c←en04_stiltmurk_side_v3#09، wisp_d←en04_stiltmurk_side_v3#10

**en04_stiltmurk_freed**: stilt_far←en04_stiltmurk_side_v3#18، body←en04_stiltmurk_side_v3#13، stilt_near←en04_stiltmurk_side_v3#17، arm_far←en04_stiltmurk_side_v3#15، arm_near←en04_stiltmurk_side_v3#14
  - extras (فایل `x_<نام>.png`): head_loose←en04_stiltmurk_side_v3#11، antlers_loose←en04_stiltmurk_side_v3#12، wisp_a←en04_stiltmurk_side_v3#16، wisp_b←en04_stiltmurk_side_v3#19، wisp_c←en04_stiltmurk_side_v3#20، wisp_d←en04_stiltmurk_side_v3#21

**en06_spinroot_murk**: body←en06_spinroot_side_v2#00، foot_far←en06_spinroot_side_v2#08، foot_near←en06_spinroot_side_v2#07، eye←en06_spinroot_side_v2#02، mouth←en06_spinroot_side_v2#05
  - eye (جایگزین‌ها): open←en06_spinroot_side_v2#02، angry←en06_spinroot_side_v2#03
  - mouth (جایگزین‌ها): shut←en06_spinroot_side_v2#05، open←en06_spinroot_side_v2#06
  - extras (فایل `x_<نام>.png`): roll_1←en06_spinroot_side_v2#10، roll_2←en06_spinroot_side_v2#11، roll_3←en06_spinroot_side_v2#12، roll_4←en06_spinroot_side_v2#13، spike_1←en06_spinroot_side_v2#11، spike_2←en06_spinroot_side_v2#12، spike_3←en06_spinroot_side_v2#13، spike_4←en06_spinroot_side_v2#14، spike_5←en06_spinroot_side_v2#15، spike_6←en06_spinroot_side_v2#16، wisp_a←en06_spinroot_side_v2#04، wisp_b←en06_spinroot_side_v2#17، assembled←en06_spinroot_side_v2#01

**en06_spinroot_freed**: body←en06_spinroot_side_v2#21، foot_far←en06_spinroot_side_v2#29، foot_near←en06_spinroot_side_v2#28، eye←en06_spinroot_side_v2#23، mouth←en06_spinroot_side_v2#26
  - eye (جایگزین‌ها): open←en06_spinroot_side_v2#23، happy←en06_spinroot_side_v2#24
  - mouth (جایگزین‌ها): shut←en06_spinroot_side_v2#26، open←en06_spinroot_side_v2#27
  - extras (فایل `x_<نام>.png`): roll_strip←en06_spinroot_side_v2#35، spike_1←en06_spinroot_side_v2#32، spike_2←en06_spinroot_side_v2#33، spike_3←en06_spinroot_side_v2#34، spike_4←en06_spinroot_side_v2#36، spike_5←en06_spinroot_side_v2#37، spike_6←en06_spinroot_side_v2#38، wisp_a←en06_spinroot_side_v2#39، wisp_b←en06_spinroot_side_v2#40، wisp_c←en06_spinroot_side_v2#42، wisp_d←en06_spinroot_side_v2#43، sparkle←en06_spinroot_side_v2#25، assembled←en06_spinroot_side_v2#22

**en07_stumpguard**: body←en07_stumpguard_side_v2#00، face←en07_stumpguard_side_v2#01، bell←en07_stumpguard_side_v2#11
  - face (جایگزین‌ها): open←en07_stumpguard_side_v2#01، happy←en07_stumpguard_side_v2#02، open2←en07_stumpguard_side_v2#03، wink←en07_stumpguard_side_v2#04
  - bell (جایگزین‌ها): still←en07_stumpguard_side_v2#11، lit←en07_stumpguard_side_v2#12
  - extras (فایل `x_<نام>.png`): arm←en07_stumpguard_side_v2#05، foot←en07_stumpguard_side_v2#06، moss←en07_stumpguard_side_v2#07، glow_a←en07_stumpguard_side_v2#08، glow_b←en07_stumpguard_side_v2#09، glow_c←en07_stumpguard_side_v2#10

## جمع‌شدنی‌ها، افکت روباه، تخم، صحنه‌سازها، جانداران محیطی و آب‌وهوا

فایل‌ها: `game_v4/art/ch01_items/<گروه>/<نام>.png`؛ نمایه ماشینی: `game_v4/data/ch01_items_index.json`؛ contact sheet: `docs/screens/task22/items/<گروه>.jpg`.

### pickups
`coin_front`←pickups_v4#00، `coin_side`←pickups_v4#01، `heart`←pickups_v4#02، `dew_drop`←pickups_v4#03، `shield_bubble`←pickups_v4#04، `arrows_bundle`←pickups_v4#05، `key_blue`←pickups_v4#06، `key_orange`←pickups_v4#07، `sparkle`←pickups_v4#08

### fox_fx
`burst_a`←fox_fx_v1#00، `swoosh`←fox_fx_v1#01، `orb_glow`←fox_fx_v1#02، `ring_swirl`←fox_fx_v1#04، `ring_sparks`←fox_fx_v1#06، `burst_b`←fox_fx_v1#08، `bubble`←fox_fx_v1#11، `dome`←fox_fx_v1#12، `leaf_slash`←fox_fx_v1#13، `spark_a`←fox_fx_v1#03، `spark_b`←fox_fx_v1#05، `spark_c`←fox_fx_v1#07، `spark_d`←fox_fx_v1#09، `spark_e`←fox_fx_v1#10، `spark_f`←fox_fx_v1#14، `spark_g`←fox_fx_v1#15

### fox_egg
`egg`←fox_egg_v1#00، `egg_cracked`←fox_egg_v1#01، `egg_rays`←fox_egg_v1#02، `egg_hatching`←fox_egg_v1#03، `egg_halves`←fox_egg_v1#04، `sparkle_a`←fox_egg_v1#05، `sparkle_b`←fox_egg_v1#06، `nest_empty`←fox_egg_v1#07

### waterfall
`fall_full`←setpiece_waterfall_v1#00، `fall_mid`←setpiece_waterfall_v1#01، `fall_low`←setpiece_waterfall_v1#02، `lever_up`←setpiece_waterfall_v1#03، `lever_down`←setpiece_waterfall_v1#04

### waterfall_side
`lever_up`←setpiece_waterfall_side_v1#00، `lever_down`←setpiece_waterfall_side_v1#01، `basin_dry`←setpiece_waterfall_side_v1#02، `gate_open`←setpiece_waterfall_side_v1#03، `basin_water`←setpiece_waterfall_side_v1#04، `gate_closed`←setpiece_waterfall_side_v1#05، `ramp_water`←setpiece_waterfall_side_v1#06، `block`←setpiece_waterfall_side_v1#07

### rootcave
`arch_wide`←setpiece_rootcave_v1#00، `arch_narrow`←setpiece_rootcave_v1#01، `rune_totem`←setpiece_rootcave_v1#02، `roots_hang_a`←setpiece_rootcave_v1#03، `roots_hang_b`←setpiece_rootcave_v1#04، `door_closed`←setpiece_rootcave_v1#05، `door_open`←setpiece_rootcave_v1#06، `lamp_mushroom`←setpiece_rootcave_v1#07، `stalactites`←setpiece_rootcave_v1#08، `crystal_a`←setpiece_rootcave_v1#09، `crystal_b`←setpiece_rootcave_v1#10، `crystal_c`←setpiece_rootcave_v1#11، `crystal_d`←setpiece_rootcave_v1#12، `crystal_e`←setpiece_rootcave_v1#13

### giant_tree
`log_curved`←setpiece_giant_tree_v1#00، `tree_door`←setpiece_giant_tree_v1#01، `log_straight`←setpiece_giant_tree_v1#02، `vine_thin_a`←setpiece_giant_tree_v1#03، `vine_thin_b`←setpiece_giant_tree_v1#04، `vine_thick`←setpiece_giant_tree_v1#05، `vine_twist`←setpiece_giant_tree_v1#06، `rope_swing`←setpiece_giant_tree_v1#07، `bud`←setpiece_giant_tree_v1#08، `bud_half`←setpiece_giant_tree_v1#09، `flower_open`←setpiece_giant_tree_v1#10، `petal_a`←setpiece_giant_tree_v1#11، `petal_b`←setpiece_giant_tree_v1#12، `petal_c`←setpiece_giant_tree_v1#13، `petal_d`←setpiece_giant_tree_v1#14، `petal_e`←setpiece_giant_tree_v1#15، `petal_f`←setpiece_giant_tree_v1#16، `petal_g`←setpiece_giant_tree_v1#17، `petal_h`←setpiece_giant_tree_v1#18، `sapling_dry`←setpiece_giant_tree_v1#19، `sapling_leafy`←setpiece_giant_tree_v1#20، `float_island_a`←setpiece_giant_tree_v1#21، `float_island_b`←setpiece_giant_tree_v1#22، `float_island_c`←setpiece_giant_tree_v1#23

### mushroom_valley
`spring_s`←setpiece_mushroom_valley_v1#00، `spring_m`←setpiece_mushroom_valley_v1#01، `spring_l`←setpiece_mushroom_valley_v1#02، `spring_wide`←setpiece_mushroom_valley_v1#03، `glow_pair_red_blue`←setpiece_mushroom_valley_v1#04، `glow_pair_green_purple`←setpiece_mushroom_valley_v1#05، `bracket_platform`←setpiece_mushroom_valley_v1#06، `glow_yellow`←setpiece_mushroom_valley_v1#07

### hidden_garden
`ivy_wall`←setpiece_hidden_garden_v1#00، `arch_garden`←setpiece_hidden_garden_v1#01، `rune_sun`←setpiece_hidden_garden_v1#02، `rune_moon`←setpiece_hidden_garden_v1#03، `rune_lotus`←setpiece_hidden_garden_v1#04، `orb_a`←setpiece_hidden_garden_v1#06، `orb_b`←setpiece_hidden_garden_v1#08، `orb_c`←setpiece_hidden_garden_v1#10، `fountain`←setpiece_hidden_garden_v1#11، `mosaic_floor`←setpiece_hidden_garden_v1#23، `lantern`←setpiece_hidden_garden_v1#24، `firefly_a`←setpiece_hidden_garden_v1#17، `firefly_b`←setpiece_hidden_garden_v1#19، `firefly_c`←setpiece_hidden_garden_v1#22، `firefly_d`←setpiece_hidden_garden_v1#25، `firefly_e`←setpiece_hidden_garden_v1#26، `firefly_f`←setpiece_hidden_garden_v1#18، `firefly_g`←setpiece_hidden_garden_v1#21، `firefly_h`←setpiece_hidden_garden_v1#27، `firefly_i`←setpiece_hidden_garden_v1#29، `firefly_j`←setpiece_hidden_garden_v1#30

### guardian_lair_side
`platform_runes`←setpiece_guardian_lair_side_v1#00، `obelisk_dim`←setpiece_guardian_lair_side_v1#01، `obelisk_mid`←setpiece_guardian_lair_side_v1#02، `obelisk_lit`←setpiece_guardian_lair_side_v1#03، `stone_a`←setpiece_guardian_lair_side_v1#04، `stone_pair`←setpiece_guardian_lair_side_v1#05، `stone_c`←setpiece_guardian_lair_side_v1#06، `stone_d`←setpiece_guardian_lair_side_v1#07، `thorn_wall`←setpiece_guardian_lair_side_v1#08، `thorn_left`←setpiece_guardian_lair_side_v1#09، `thorn_right`←setpiece_guardian_lair_side_v1#10، `heart_empty`←setpiece_guardian_lair_side_v1#12، `heart_lit`←setpiece_guardian_lair_side_v1#13

### ambient
`bird_sit`←ambient_creatures_v1#00، `bird_fly`←ambient_creatures_v1#01، `butterfly_a`←ambient_creatures_v1#02، `butterfly_b`←ambient_creatures_v1#03، `firefly_sit`←ambient_creatures_v1#04، `firefly_fly`←ambient_creatures_v1#05، `frog_sit`←ambient_creatures_v1#06، `frog_jump`←ambient_creatures_v1#07، `lizard_a`←ambient_creatures_v1#08، `lizard_b`←ambient_creatures_v1#09، `snail_a`←ambient_creatures_v1#10، `snail_b`←ambient_creatures_v1#11، `squirrel_sit`←ambient_creatures_v1#12، `squirrel_run`←ambient_creatures_v1#13، `bat_a`←ambient_creatures_v1#14، `bat_b`←ambient_creatures_v1#15

### weather
`wind_s`←weather_hazards_v1#32، `wind_m`←weather_hazards_v1#33، `wind_l`←weather_hazards_v1#34، `cloud`←weather_hazards_v1#40، `leaf_a`←weather_hazards_v1#29، `leaf_b`←weather_hazards_v1#30، `leaf_c`←weather_hazards_v1#31، `leaf_d`←weather_hazards_v1#35، `leaf_e`←weather_hazards_v1#36، `leaf_f`←weather_hazards_v1#38، `leaf_g`←weather_hazards_v1#39، `rain_00`←weather_hazards_v1#00، `rain_01`←weather_hazards_v1#01، `rain_02`←weather_hazards_v1#02، `rain_03`←weather_hazards_v1#03، `rain_04`←weather_hazards_v1#04، `rain_05`←weather_hazards_v1#05، `rain_06`←weather_hazards_v1#06، `rain_07`←weather_hazards_v1#07، `rain_08`←weather_hazards_v1#08، `rain_09`←weather_hazards_v1#09، `rain_10`←weather_hazards_v1#10، `rain_11`←weather_hazards_v1#11، `rain_12`←weather_hazards_v1#12، `rain_13`←weather_hazards_v1#13، `rain_14`←weather_hazards_v1#14، `rain_15`←weather_hazards_v1#15، `rain_16`←weather_hazards_v1#16، `rain_17`←weather_hazards_v1#17، `rain_18`←weather_hazards_v1#18، `rain_19`←weather_hazards_v1#19، `rain_20`←weather_hazards_v1#20، `rain_21`←weather_hazards_v1#21، `rain_22`←weather_hazards_v1#22، `rain_23`←weather_hazards_v1#23، `rain_24`←weather_hazards_v1#24، `rain_25`←weather_hazards_v1#25، `rain_26`←weather_hazards_v1#26، `rain_27`←weather_hazards_v1#27، `rain_28`←weather_hazards_v1#28

### hazards
`boulder_a`←weather_hazards_b_v1#00، `boulder_b`←weather_hazards_b_v1#01، `boulder_c`←weather_hazards_b_v1#02، `boulder_d`←weather_hazards_b_v1#03، `spike_trap`←weather_hazards_b_v1#04، `web_branch`←weather_hazards_b_v1#05، `stone_slab`←weather_hazards_b_v1#06، `mud_slick`←weather_hazards_b_v1#07، `plank`←weather_hazards_b_v1#08، `cloud_platform`←weather_hazards_b_v1#09، `plank_broken`←weather_hazards_b_v1#10، `plank_chunk`←weather_hazards_b_v1#11، `ice_floe`←weather_hazards_b_v1#12

## کنار گذاشته‌شد

- `en04_stiltmurk_side_v2` (روبه‌رو؛ جایگزین: v3)، `setpiece_guardian_lair_v1` (ایزومتریک؛ جایگزین: `…_side_v1`)، `fox_s1_parts_v1` (قدیمی؛ جایگزین v2)
- مجرا/دریچه‌های ایزومتریک `setpiece_waterfall_v1` (#05–#08): فقط آبشار (#00–#02) و اهرم (#03–#04) فهرست شد
