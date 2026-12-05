# رابط v4 — دستهٔ ۱ یکدست (جایگزین `CANVA_UI_V4_BATCH1.md`) — ۵ دسامبر ۲۰۲۶

**طرح الگو (مرجع سبک): فروشگاه** (`Enchanted_Game_Shop.png`). همهٔ صفحه‌ها باید شبیه آن باشند. در Canva تصویر فروشگاه را به‌عنوان **مرجع سبک (Style reference / Reference image)** ضمیمه کنید و هر پرامپت را با پیشوند زیر بسازید. اگر Canva مرجع تصویر نمی‌پذیرد، فقط همین پیشوند کافی است.

## ایرادهای دستهٔ قبل
| طرح | ایراد |
|---|---|
| HUD | فتورئال سینمایی، دکمه‌ها بدون قاب طلایی هم‌خانواده، پس‌زمینه سنگین |
| نتیجه | پنل سفید/فیروزه‌ای و کاشی‌کاری آبی؛ دکمه‌ها قاب شکل دیگر |
| جایزهٔ روزانه | نزدیک است ولی پس‌زمینهٔ جنگل/آبشار متفاوت |
| «انرژی تمام» | نزدیک است؛ پس‌زمینهٔ شب و شهر |
| سد والدین | **پیکسار شبانه، حرف و عدد در تصویر (ممنوع)**، دکمه‌ها شکل دیگر |
| فروشگاه | ✅ الگو |

## پیشوند یکسان (کپی در ابتدای هر پرامپت)
```
Polished mobile-game UI screen in one consistent style: deep royal-navy glass panels with a subtle arabesque pattern, thick ornate gold frame with scroll-flourish corners, glossy gold pill buttons for primary actions, glossy green button for back, glossy blue for secondary, round glossy purple for settings, glossy 3D cartoon icons with soft gradients and thin dark outlines, empty muted slate-blue bars for value slots, top bar with round currency pills (coin icon, diamond icon). Background: softly blurred warm painterly fantasy palace garden at dusk (purple-orange sky, carved stone columns, palm leaves, glowing lantern, domed towers in the distance), the same background family on every screen. 16:9 landscape. Warm, friendly, kid-friendly (ages 8-15), Persian-inspired motifs only as gold ornament. 
```
## پسوند یکسان
```
Absolutely no text, no letters, no digits, no numbers, no labels, no watermark, no logo. Do not imitate any existing game or brand.
```

## U1 HUD → `art_in/ui_v4/hud_v4.png`
```
[PREFIX] In-level HUD overlay: the whole center and background must be a plain soft neutral misty gradient (no detailed scene), only UI on the edges in the same navy-glass and gold style: top-left round glossy blue pause button with gold rim and a row of five glossy hearts in a slim navy-gold glass strip; top-center a slim navy-gold glass progress bar with a gold sparkle marker and below it two small key slots (blue key outline, orange key outline) in a navy-gold glass pill; top-right two navy-gold glass pills, one with a gold coin icon and one with a golden dew-drop icon, empty value slots; bottom-right a large round glossy orange attack/shoot button with a bow-and-arrow icon and gold rim, above-left of it a smaller round glossy blue jump button with an up-arrow, and a round glossy purple skill button with a sparkle and thin cooldown ring; bottom-left a round glossy green companion button with a cute creature face and a slim navy-gold ammo strip with five small arrows. [SUFFIX]
```
## U2 نتیجه → `art_in/ui_v4/result_v4.png`
```
[PREFIX] Level-complete result screen: a large navy glass panel with the thick ornate gold frame in the center, a gold arabesque arc on top holding three big glossy gold stars (two filled, one grey), an empty gold ribbon under the stars, inside the panel three rows each with an icon on the left (golden dew drop, coin pile, a small glowing gem) and an empty slate-blue value bar on the right, one wide empty bar at the bottom; below the panel two glossy buttons side by side: left blue with a circular retry arrow, right gold with a right arrow. Soft golden sparkles. [SUFFIX]
```
## U3 انرژی تمام → `art_in/ui_v4/hearts_out_v4.png`
```
[PREFIX] Out-of-hearts popup: a medium navy glass panel with the thick ornate gold frame, a cute sad grey broken heart at the top with a tiny sleeping golden spirit beside it, below five stacked glossy navy-gold option bars each with an icon on the left (play-video triangle, gold coin, blue diamond, pack of hearts, hourglass) and an empty slate-blue value slot on the right, a small round glossy close button at the panel's top-right corner. Calm, no flashing. [SUFFIX]
```
## U4 فروشگاه ← **همین طرح فعلی الگوست؛ تغییر نمی‌کند.**
## U5 سد والدین → `art_in/ui_v4/parent_gate_v4.png`
```
[PREFIX] Parent-gate popup: a small centered navy glass panel with the thick ornate gold frame, a friendly wise owl with round gold glasses holding a golden key peeking over the top edge of the panel, inside an empty wide slate-blue input bar and below it a grid of twelve plain round glossy blue bubbles in a 3 by 4 layout that are COMPLETELY EMPTY (no digits at all), at the bottom a glossy gold pill confirm button with a check-mark icon and a glossy blue pill cancel button with an X icon. [SUFFIX]
```
## U6 جایزهٔ روزانه → `art_in/ui_v4/daily_reward_v4.png`
```
[PREFIX] Daily reward screen: a large navy glass panel with thick ornate gold frame, a green glossy back button top-left, seven glossy rounded reward tiles in an arc (coins, heart, more coins, golden sparkles, more coins, glowing gem, large final tile with two blue diamonds and a small chest), earlier tiles with a green check, the current tile glowing gold, below it three navy-gold mission cards each with an icon (red flag, blue dew drops, a cute freed creature), an empty slate-blue bar and a coin icon on the right. [SUFFIX]
```
## ملاک تأیید (من از روی تصویر چک می‌کنم)
- یک پس‌زمینهٔ هم‌خانواده، یک قاب طلایی، یک خانوادهٔ دکمه و آیکون.
- بدون هیچ حرف و عدد؛ HUD با مرکز خالی.
