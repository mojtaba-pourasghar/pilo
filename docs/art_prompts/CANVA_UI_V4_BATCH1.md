# طرح صفحه‌های رابط v4 — دستهٔ ۱ (اولویت ۱) — ۵ دسامبر ۲۰۲۶
مرجع: `docs/V4_SCENARIO_GAP_AND_SCREENS.md` بند ۴، سبک: `docs/design_sheets/02_style_prompt.md`. هر تصویر **بدون متن** (متن‌ها در بازی از `strings_fa.json`). خروجی‌ها در `art_in/ui_v4/` با نام زیر. هر پرامپت را با **پیشوند سبک** و **پسوند** این‌طور بسازید: `[پیشوند سبک] + [متن پرامپت] + [پسوند]`.

پیشوند: `Bright saturated glossy mobile-game cartoon illustration, thick dark-navy outlines, soft painterly gradients, chunky rounded shapes, vivid joyful colors, two-tone cel shading with glossy highlights, high contrast, clean and polished, sellable casual-game quality. Original design with Persian/Iranian-inspired motifs (arabesque swirls, tile patterns, domes). Kid-friendly for ages 8-15.`
پسوند: `No text, no letters, no numbers, no labels, no watermark, no logo. Do not imitate any existing game, character or brand.`

## U1 — HUD حین بازی (اصلاح‌شده) → `art_in/ui_v4/hud_v4.png`
```
Mobile game in-level HUD mockup, 16:9 landscape, the center of the screen kept EMPTY (a soft misty forest scene faintly visible), only UI elements on the edges: top-left a round glossy blue pause button, then a row of five glossy red-gold heart icons; top-center a slim dark-blue glass progress bar with a small golden sparkle marker, and below it two small key slots (left glowing blue past key, right glowing orange present key) shown as outlines; top-right three glass pills in a row: a gold coin icon, a golden dew drop icon, a small soft-purple clock-spirit icon, each with an empty value slot. Bottom-right: a big round glossy orange ATTACK/SHOOT button with a bow-and-arrow icon, and above-left of it a smaller round glossy blue JUMP button with an up-arrow icon, and a smaller round glossy purple SKILL button with a sparkle icon showing a thin circular cooldown ring. Bottom-left: a round glossy green companion-call button with a cute small creature face icon, and a small glass ammo strip with five tiny arrow icons. Persian-inspired arabesque corner ornaments on the glass. No joystick.
```

## U2 — صفحهٔ نتیجه → `art_in/ui_v4/result_v4.png`
```
Mobile game level-complete result screen, 16:9 landscape, a big ornate glass panel in the center with a golden arabesque border and a ribbon on top (empty), three large star slots in an arc above the panel (two filled glossy gold, one empty grey), inside the panel three reward rows each with an icon on the left and an empty value slot on the right: a golden dew drop, a small soft-purple clock-spirit, a coin pile; below them an empty slim bar for bonus. Beneath the panel two big glossy buttons side by side: left blue with a circular retry arrow icon, right gold with a right-pointing arrow icon. Joyful sparkles and confetti of golden dew drops around, soft blurred forest background. Persian tile pattern in the corners.
```

## U3 — «انرژی تمام» و کارت باخت → `art_in/ui_v4/hearts_out_v4.png`
```
Mobile game "out of hearts" popup, 16:9 landscape, a medium dark-blue translucent glass panel with golden border in the center, a sad but cute large grey broken heart at the top with a tiny sleeping golden clock-spirit companion beside it (cute, not scary), below it five horizontal option rows stacked, each row a glossy rounded bar with an icon on the left and an empty value slot on the right: (1) a play-triangle video icon, (2) a gold coin icon, (3) a blue diamond gem icon, (4) a pack of hearts icon, (5) a small hourglass icon; a small round close button at the top-right corner of the panel. Calm friendly mood, no red flashing, no timers, no pressure. Persian arabesque border ornaments. Soft blurred background.
```

## U4 — فروشگاه (مرکز) → `art_in/ui_v4/shop_hub_v4.png`
```
Mobile game shop screen, 16:9 landscape, a large dark-blue glass panel with a golden Persian-arabesque frame, five vertical tab buttons on the left side stacked (icons only: gold coins, blue diamond, red-gold heart, a small hero costume/hat, a glowing booster star), a top bar with a coin pill and a diamond pill and a green back arrow button on the left and a purple settings gear on the right, the main area showing a grid of six empty product cards (3 columns by 2 rows), each card a glossy rounded rectangle with an illustration area, an empty name strip and a gold button at the bottom, plus one wide card at the bottom for a "starter bundle" with a ribbon. A small padlock-and-parent icon on the top-right corner for the parent gate. Warm friendly look, nothing flashing.
```

## U5 — سد والدین → `art_in/ui_v4/parent_gate_v4.png`
```
Mobile game parent-gate popup, 16:9 landscape, a small centered dark-blue glass panel with a golden border, a friendly owl-like wise clock character at the top holding a small key (original, cute, not copying any brand), in the middle an empty wide rounded input slot for a math answer and below it a 3x4 number pad of glossy round buttons (digits shown as empty bubbles), at the bottom a gold confirm button and a small blue cancel button. Calm and trustworthy, no pressure.
```

## U6 — جایزهٔ روزانه → `art_in/ui_v4/daily_reward_v4.png`
```
Mobile game daily reward screen, 16:9 landscape, a large dark-blue glass panel with a golden frame, a row of seven rounded reward tiles arranged in an arc (day tiles): tiles contain icons only: coins, a heart, more coins, three small growth sparkles, more coins, a glowing colorful gem, and a big final tile with two blue diamonds and a small treasure chest; the current day tile is highlighted with a golden glow, earlier tiles show a green check mark; below the arc, a smaller row of three mission cards (each with an icon: a play-level flag, dew drops, a freed cute creature) each with an empty progress bar and a coin icon on the right; a green back arrow top-left. Warm encouraging mood, no penalty look.
```

## ملاک
- مرکز HUD خالی (بازی در آن دیده شود)؛ هیچ جوی‌استیک و دکمهٔ لنز.
- هر صفحه سبک یکسان (نیلی/طلایی/آبی، لبهٔ ضخیم تیره)، جای متن خالی، بدون عدد/حرف.
- خروجی را با همان نام در `art_in/ui_v4/` پوش کنید.
