# همهٔ هنر باقی‌مانده برای فصل ۱ قابل‌بازی — دستهٔ ۳ (۵ دسامبر ۲۰۲۶)
پیشوند ثابت (همه): `Painterly 2D game art, soft watercolor shading, warm saturated colors, light from top-left, pure flat white background, no text, no letters, no numbers, no watermark. Original design, do not imitate any existing game or character.`
هر تصویر را با همین پیشوند بسازید و در پوشهٔ گفته‌شده پوش کنید. روباه: `CANVA_FOX_COMPANION_V1.md` (F1 تا F4) را هم بسازید.

## P1 — جمع‌شدنی‌ها → `art_in/ui_v4/pickups_v4.png`
```
[PREFIX] Collectible pickup icons, each isolated in its own cell on a neat grid with wide empty space, glossy cartoon style with thin dark outline and a soft glow: a gold coin with a crown emblem (front view and a slightly rotated view), a bright red heart, a golden dew drop, a blue glowing shield bubble, a bundle of three glowing arrows, a small golden key (blue-glow version and orange-glow version), a small sparkle star for a bonus. Each item 1x1 cell, centered.
```
## P2 — تخم نورانی و تولد روباه → `art_in/ch01/items/fox_egg_v1.png`
```
[PREFIX] A glowing golden egg of light resting in a nest of woven leaves and roots, shown in six isolated states on a grid: whole egg glowing, egg with a first hairline crack, egg with several cracks and light beams, egg half-opened with a tiny orange fox cub head peeking out, empty cracked shell halves with sparkles, and the empty nest. Side view, soft golden glow.
```
## P3 — صحنه‌ساز آبشار (مرحلهٔ ۳) → `art_in/ch01/items/setpiece_waterfall_v1.png`
```
[PREFIX] Forest waterfall set pieces as isolated pieces on a grid: a tall waterfall in three animation frames, an old wooden lever on a stone base in two states (up and down), a stone water channel section dry and filled, a slippery moss-covered wet slope, a dried riverbed with glowing flower, a wooden sluice gate in two states, splash and mist puffs in three sizes.
```
## P4 — تونل ریشه‌ها (مرحلهٔ ۴) → `setpiece_rootcave_v1.png`
```
[PREFIX] Underground root-tunnel set pieces as isolated pieces on a grid: thick glowing roots forming arches, carved wooden pillar with four different glowing symbols in four separate cells (leaf, drop, sun, moon), moving root tendrils in two states (reaching and relaxed), a heavy stone door in two states (closed, open), a hanging glowing-mushroom lantern, a dark cave ceiling stalactite set, small blue crystals.
```
## P5 — درخت هزارساله (مرحلهٔ ۵) → `setpiece_giant_tree_v1.png`
```
[PREFIX] A thousand-year giant tree set pieces as isolated pieces on a grid: a huge trunk section with a doorway, a thick horizontal branch used as a bridge in two states (bent and straight), hanging vines, a swing seat on ropes, a big blossom that opens in three frames, a sapling in two states (dry and healthy), floating petals, wooden platforms ringed with fungus.
```
## P6 — دره قارچ‌ها (مرحلهٔ ۶) → `setpiece_mushroom_valley_v1.png`
```
[PREFIX] Mushroom valley set pieces as isolated pieces on a grid: bouncy giant mushroom spring pads in three sizes each with a squash-and-stretch frame, glowing small mushrooms in four colors, a spore cloud in three frames, a mushroom bridge section, a seed pod that sprouts in three frames, a mossy stone with glowing runes.
```
## P7 — باغ پنهان و اتاق خاطره (مرحلهٔ ۷) → `setpiece_hidden_garden_v1.png`
```
[PREFIX] Hidden garden and memory room set pieces as isolated pieces on a grid: ivy-covered stone archway in two states (hidden, revealed), three glowing memory sigils on stone tablets, a floating memory orb in three glow frames, a fountain with a pedestal, a round flower-carved stone floor tile, a hanging lantern, drifting fireflies.
```
## P8 — لانهٔ نگهبان و سنگ آواز (مرحلهٔ ۸) → `setpiece_guardian_lair_v1.png`
```
[PREFIX] Guardian lair arena set pieces as isolated pieces on a grid: a large circular stone arena floor with moss and glowing carvings, a song stone (tall crystal pillar) in three glow states (dim, humming, bright), a ring of small standing stones, thorny vine barrier in two states, floating light notes in three frames, a heart-shaped stone socket in two states (empty and filled with green light).
```
## P9 — جانوران محیط (زنده‌بودن) → `art_in/ch01/fx/ambient_creatures_v1.png`
```
[PREFIX] Small ambient forest creatures as separate isolated pieces on a grid, each in two wing/leg frames: a small bird, a butterfly, a firefly, a frog, a lizard that walks on a trunk, a snail, a squirrel, a small bat. Side view facing right.
```
## P10 — آب‌وهوا و موانع → `art_in/ch01/fx/weather_hazards_v1.png`
```
[PREFIX] Weather and hazard effects as isolated pieces on a grid: rain streak sprite in three frames, wind gust lines in three frames, drifting fog bank, falling leaves, a rolling stone in four rotation frames, a spike trap in two states, a sticky mud puddle, a cobweb strand, a crumbling bridge plank in two states, thin ice patch.
```
## ترتیب ساخت پیشنهادی
۱) فوری برای گام‌های Claude Code: روباه F1–F4، P1، P2. ۲) برای مرحله‌های ۳ تا ۸: P3 تا P8. ۳) زنده‌بودن: P9، P10.

---
# اصلاحیه پس از بررسی تصویرها (۵ دسامبر ۲۰۲۶)
خوب و قابل‌استفاده: P1 جمع‌شدنی‌ها، P2 تخم، P4 تونل ریشه، P5 درخت، P6 قارچ، P7 باغ، P9 جانوران.
**دوباره بسازید (مشکل: نمای ایزومتریک/از بالا؛ بازی نمای جانبی است):**
## P3b — آبشار: فقط قطعات نمای جانبی → `art_in/ch01/items/setpiece_waterfall_side_v1.png`
```
[PREFIX] Strict flat SIDE VIEW (orthographic, no top-down, no isometric, no 3/4 angle) game pieces on a grid: a wooden lever on a short stone base in two states (up and down), a straight stone water channel section seen from the side dry and another filled with flowing water, a wooden sluice gate seen from the side in two states (closed and raised), a slippery wet mossy slope ramp seen from the side, a flat stone ledge platform with moss.
```
## P8b — لانهٔ نگهبان: نمای جانبی → `setpiece_guardian_lair_side_v1.png`
```
[PREFIX] Strict flat SIDE VIEW (no top-down, no isometric) arena pieces on a grid: a wide flat stone arena floor strip with glowing carvings seen from the side, a tall song-stone crystal pillar in three glow states (dim, humming, bright), five standing rune stones in a row, a thorny vine wall barrier in two states (closed, open), a heart-shaped stone socket in two states (empty, filled with green light), floating light-note sparkles in three frames.
```
## P10b — موانع (باقی‌ماندهٔ P10؛ باران و باد و ابر آمد) → `weather_hazards_b_v1.png`
```
[PREFIX] Strict flat SIDE VIEW hazard pieces on a grid: a rolling round stone in four rotation frames, a floor spike trap in two states (hidden and raised), a sticky mud puddle, a hanging cobweb strand, a crumbling wooden bridge plank in two states (whole and cracked falling), a thin ice patch on the ground, a dense fog bank strip.
```
## روباه F1 تا F4 ← **هنوز نیامده؛ مهم‌ترین مورد.**
