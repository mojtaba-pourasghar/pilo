#!/usr/bin/env python3
"""TASK_44/45: the texts of the party, pieces, story cards, preparation window, arena and level 2 -> data/strings_fa.json.
(rule 11: every text is Persian, from this file; never inside a picture). c1_l2a_goal / c1_l2b_goal replace the old placeholder level's."""
import json, os

P = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "strings_fa.json")
NEW = {
    "helper_tamrel": "تامرل", "helper_fenwyl": "فنویل", "helper_quorin": "کورین", "helper_dravo": "دراوو",
    "helper_tamrel_short": "تامرل", "helper_fenwyl_short": "فنویل", "helper_quorin_short": "کورین", "helper_dravo_short": "دراوو",
    "companion_pilo_short": "پیلو", "companion_pilo_elder_short": "پیلوی کهن",
    "role_build": "ساخت", "role_combat": "رزم", "role_puzzle": "معما", "role_heal": "درمان", "role_scout": "دیدبان",
    "power_build": "ساختن", "power_axe": "تبر چرخان", "power_wall": "سنگر", "power_read": "خواندن نشانه", "power_song": "آواز آرام",
    "power_heal": "درمان گروه", "power_sling": "فلاخن", "power_flash": "برق فریبنده", "power_volley": "رگبار نور", "power_forge": "آهنگری", "power_anvil": "سندان",
    "helper_back_time": "وقتِ کمک تمام شد؛ برگشتیم.", "helper_back_far": "زیادی دور شد؛ برگشتیم.",
    "order_stay": "بمان", "order_come": "بیا",
    "v6_closed": "راه بسته است", "v6_need_tool": "ابزارش را نداری", "v6_need_wedge": "گوه را پیدا کن", "v6_need_pierstone": "سنگِ پایه را پیدا کن",
    "v6_too_heavy": "زیادی سنگین شد! سنگ‌ها برگشتند.", "v6_span_fell": "دهانه ریخت! باید وزنی نگهش دارد.",
    "why_beam": "تیرِ افتاده؛ تامرل می‌تواند بتراشدش", "why_wedges": "پل هنوز لق است: دو گوه", "why_rope": "طناب راه را بسته",
    "why_knot": "گرهِ پوسیده؛ جرقهٔ پیلو", "why_dark": "تاریک است؛ کسی باید روشنش کند", "why_escape": "اهرمِ دروازه را بکش",
    "piece_got": "پیدا شد: %s", "piece_P1": "سر گوه", "piece_Q1": "قرقره", "piece_W2": "پایهٔ میانیِ پل", "piece_P2": "دستگیرهٔ اهرم", "piece_Q2": "کلید دریچهٔ ماهی",
    "level_ch01_l1_a": "مرحلهٔ ۱ · گذشته", "level_ch01_l1_b": "مرحلهٔ ۱ · امروز", "level_ch01_l2_a": "مرحلهٔ ۲ · گذشته", "level_ch01_l2_b": "مرحلهٔ ۲ · امروز",
    "trace_title": "ردِّ زمان", "trace_note": "کاری از گذشته مانده. برو تمامش کن و برگرد؛ جانی کم نمی‌شود.", "trace_go": "برو به گذشته و تمامش کن",
    "trace_back": "برگرد به آرسام", "trace_missing": "چیزی از گذشته کم است", "trace_companion": "پیلو: اینجا چیزی از گذشته کم است…",
    "item_wedge_rope_kit": "کیت گوه و طناب", "item_pilo_elder": "بیدار کردنِ پیلوی کهن", "item_extra_heart": "یک قلبِ بیشتر", "item_hammer_up": "چکش سطح ۲",
    "prep_title": "آمادگیِ پیش از راه", "prep_coins": "سکه‌های تو: %s", "prep_needed": "برای این مرحله لازم است:", "prep_ready": "همه‌چیز آماده است.",
    "prep_suggested": "پیشنهادی (اختیاری):", "prep_start": "شروع", "prep_go_on": "ادامه", "prep_back": "بازگشت", "prep_coin_word": "سکه",
    "story_ch01_l2_given": "در ادامهٔ ماجرا، سر گوه و قرقره از لانه به دستت رسید.",
    "story_ch01_l2_in_1": "بعد از آن شب، دود مورک تا کنار رودخانه پیش آمد.",
    "story_ch01_l2_in_2": "پل کنده‌ها تنها راه کرانه‌ها بود، ولی تکیه‌گاهش لق بود.",
    "story_ch01_l2_in_3": "ساعت‌ساز جوان باید پل را محکم می‌کرد؛ هر کاری که امروز نیمه‌کاره بماند، فردا ویران می‌شود.",
    "story_ch01_l2_mid_1": "سال‌ها گذشت. پل هنوز ایستاده، ولی چوب‌هایش خسته‌اند.",
    "story_ch01_l2_mid_2": "پایهٔ میانی که او چید، هنوز زیر پل نفس می‌کشد.",
    "story_ch01_l2_mid_partial_2": "پایهٔ میانی هیچ‌وقت چیده نشد؛ دهانهٔ وسط پل خالی مانده و می‌لرزد.",
    "story_ch01_l2_out_1": "قطعهٔ ساعت پیدا شد. زنگ دور از دره صدایی داد.",
    "story_ch01_l2_out_2": "صدای آب می‌آمد؛ آبشار قدیمی منتظر بود.",
    "card_next": "بعدی", "card_skip": "رد کردن", "book_title": "دفتر خاطره", "book_empty": "هنوز خاطره‌ای ثبت نشده.", "book_open": "دفتر خاطره",
    "c1_l2a_goal": "پل کنده‌ها را محکم کن", "c1_l2b_goal": "قطعهٔ ساعت را از آن‌سوی پل بیاور",
    "l2a_goal_tamrel": "با تامرل تیرِ افتاده را بردار", "l2a_goal_platform": "تامرل سکو بسازد", "l2a_goal_pan": "تامرل کفهٔ ترازو را ببندد",
    "l2a_goal_stones": "وزنه‌ها را بگذار: خورشید دو، ماه سه", "l2a_goal_guardian": "سنگ‌بالک را آزاد کن", "l2a_goal_wedges": "دو گوه را بکوب", "l2a_goal_exit": "از پل بگذر",
    "l2a_say_start": "این پل لق است. اول باید بفهمم کجایش نمی‌ایستد.", "l2a_say_tamrel": "تامرل: نزدیکم بیا و دکمهٔ جابه‌جایی را بزن؛ تیر با من.",
    "l2a_say_beam": "راه باز شد.", "l2a_say_platform": "سکو سرِ جایش است.", "l2a_say_wedge": "گوه. علامتش می‌گوید کجا می‌رود.",
    "l2a_say_stone": "سنگِ وزنه؛ برای ترازو.", "l2a_say_unfinished": "این‌جا چیزی ناتمام است… پایهٔ وسطِ پل.", "l2a_say_pier": "تامرل: زیرش را بستم؛ حالا سنگ بچین.",
    "l2a_say_pier_done": "پایه ایستاد. سال‌ها بعد هم همین‌جا می‌ماند.", "l2a_say_grooves": "خورشید دو شیار، ماه سه شیار. هر شیار یک سنگ.", "l2a_say_pan": "کفه آماده است.",
    "l2a_say_guardian": "سنگ‌بالک راه را گرفته. از روبه‌رو نمی‌شود.", "l2a_say_done": "پل آرام گرفت.",
    "l2b_goal_rope": "کورین طناب را ببُرد", "l2b_goal_pipe": "پیلو از لولهٔ توخالی برود", "l2b_goal_knot": "جرقهٔ پیلو گره را بسوزاند", "l2b_goal_light": "کورین تاریکی را روشن کند",
    "l2b_goal_guardian": "سنگ‌بالکِ آلوده را آزاد کن", "l2b_goal_piece": "قطعهٔ ساعت را بردار", "l2b_goal_escape": "فرار کن! پل می‌ریزد", "l2b_goal_exit": "به کرانه برس",
    "l2b_say_start": "پیلو، این پل همان است که پدربزرگ ساخت.", "l2b_say_quorin": "کورین: سرِ طناب دستم است. دکمهٔ جابه‌جایی را بزن.", "l2b_say_rope": "طناب افتاد.",
    "l2b_say_plate": "روی صفحه «بمان» بگو؛ پیلو دهانه را نگه می‌دارد.", "l2b_say_pipe": "لوله باریک است؛ کنارش بمان تا پیلو برود.", "l2b_say_pipe_done": "پیلو قفل را باز کرد.",
    "l2b_say_knot": "گره سوخت.", "l2b_say_light": "حالا راه پیداست.", "l2b_say_guardian": "سنگ‌بالک آلوده شده. سپرش تیر را برمی‌گرداند.", "l2b_say_collapse": "قطعهٔ ساعت! بدو، پل دارد می‌ریزد.",
    "l2b_say_pilo_grew": "پیلو بزرگ شد!",
    "l2b_goal_sling": "کورین طنابِ سدّ را ببُرد", "l2b_say_sling": "سد افتاد. قطعهٔ ساعت پیداست.", "why_sling": "سدِ طنابی؛ کارِ فلاخنِ کورین",
    "boss_barkshield": "سنگ‌بالک", "boss_barkshield_murk": "سنگ‌بالکِ آلوده",
    "arena_intro_a": "نقش‌های بالا را به ترتیب انجام بده تا سپرش باز شود.", "arena_intro_b": "اول جرقه، بعد لوله، بعد تیر از پشت.",
    "arena_chain": "سپرش باز شد!", "arena_window": "حالا بزن!", "arena_log": "صدای کندهٔ توخالی او را می‌کشاند.", "arena_stuck": "توی سبد گیر کرد!",
    "arena_phase": "خشمگین شد!", "arena_phase2": "زمین را می‌کوبد!", "arena_freed": "دودِ مورک رفت؛ سنگ‌بالک آزاد شد.", "arena_lost": "این بار نشد.",
    "arena_reflect": "سپرش تیر را برگرداند!", "arena_revive": "کنارش بمان",
    "btn_attack": "حمله", "btn_dodge": "جاخالی", "btn_special": "ویژه", "btn_companion": "همراه",
    "chain_shield": "تبر", "chain_spark": "جرقه", "chain_hammer": "چکش", "chain_tool": "لوله", "chain_aim": "تیر",
}

s = json.load(open(P, encoding="utf-8"))
for k, v in NEW.items():
    s[k] = v
with open(P, "w", encoding="utf-8", newline="\n") as f:
    json.dump(s, f, ensure_ascii=False, indent=1)
    f.write("\n")
print(len(NEW), "texts")
