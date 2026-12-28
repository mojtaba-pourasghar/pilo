extends "res://tests/v6_base.gd"
## TASK_44 row 6 (V6_07): every card has its text; entry 3, middle 2 (full or partial by W2), end 2; skip after 3 s the first
## time and at once after; what was seen is in the memory book.


func run() -> void:
	var missing: Array = []
	for pair in Cards.data():
		if pair == "art":                       # step 129: the pictures: every card has a painted scene that exists
			continue
		for part in ["in", "mid", "mid_partial", "out"]:
			for key in Cards.data()[pair][part]:
				if Strings.t(key) == key:
					missing.append(key)
	var art: Dictionary = Cards.data().art
	var no_art: Array = []
	for pair in Cards.data():
		for part in ["in", "mid", "mid_partial", "out"]:
			for key in (Cards.data()[pair] as Dictionary).get(part, []):
				if not art.has(key) or not ResourceLoader.exists("res://art/cards/%s.jpg" % String(art[key].bg)):
					no_art.append(key)
	var pasted: Array = []
	for key in art:                                  # Q176: one whole painting, nothing put upon it
		if (art[key] as Dictionary).keys().any(func(k): return not ["bg", "crop"].has(k)):
			pasted.append(key)
	ok(pasted.is_empty(), "no card has anything pasted on its painting %s" % str(pasted))
	ok(no_art.is_empty(), "every story card has its painted scene %s" % str(no_art))
	ok(missing.is_empty(), "every story card has its text %s" % str(missing))
	ok(Cards.keys_of("ch01_l2", "in").size() == 3 and Cards.keys_of("ch01_l2", "out").size() == 2, "3 entry cards, 2 end cards")
	ok(Cards.keys_of("ch01_l2", "mid")[1] == "story_ch01_l2_mid_partial_2", "without W2 the middle card is the partial one")
	# Q141: L3 «آبشار قدیمی» (V6_07): entry 3, middle full/partial by W3, end 2 (the end says کلیدک)
	ok(Cards.keys_of("ch01_l3", "in").size() == 3 and Cards.keys_of("ch01_l3", "out").size() == 2, "L3: 3 entry cards, 2 end cards")
	ok(Cards.keys_of("ch01_l3", "mid")[0] == "story_ch01_l3_mid_partial_1", "L3: without W3 the middle card is the partial one")
	ok(Strings.t("story_ch01_l3_out_1").contains("کلیدک") and not Strings.t("story_ch01_l3_out_1").contains("کلید ماهی"), "L3: the end card says کلیدک")
	Pieces.grant("W3")
	ok(Cards.keys_of("ch01_l3", "mid")[0] == "story_ch01_l3_mid_1", "L3: with W3 it is the full one")
	ok(Cards.keys_of("ch01_l6", "in").size() == 3 and Cards.keys_of("ch01_l6", "out").size() == 2, "L6: 3 entry cards, 2 end cards")
	ok(Cards.keys_of("ch01_l6", "mid")[0] == "story_ch01_l6_mid_partial_1", "L6: without W6 the middle card is the partial one")
	Pieces.grant("W6")
	ok(Cards.keys_of("ch01_l6", "mid")[0] == "story_ch01_l6_mid_1", "L6: with W6 it is the full one")
	ok(Cards.keys_of("ch01_l7", "in").size() == 3 and Cards.keys_of("ch01_l7", "out").size() == 2, "L7: 3 entry cards, 2 end cards")
	ok(Cards.keys_of("ch01_l7", "mid")[0] == "story_ch01_l7_mid_partial_1", "L7: without W7 the middle card is the partial one")
	Pieces.grant("W7")
	ok(Cards.keys_of("ch01_l7", "mid")[0] == "story_ch01_l7_mid_1", "L7: with W7 it is the full one")
	Pieces.grant("W2")
	ok(Cards.keys_of("ch01_l2", "mid")[1] == "story_ch01_l2_mid_2", "with W2 it is the full one")
	ok(Cards.open_book(root) == null, "the memory book is empty before any card")
	var c := Cards.open(root, "ch01_l2", "in")
	await secs(0.5)
	ok(paused and not c.skip_button.visible, "first time: the level waits and there is no skip yet")
	await secs(3.0)
	ok(c.skip_button.visible, "skip after 3 s")
	c.advance()
	c.advance()
	c.advance()
	await secs(0.2)
	ok(not paused and Cards.seen().size() == 3, "three cards seen, the game goes on")
	c = Cards.open(root, "ch01_l2", "in")
	await secs(0.2)
	ok(c.skip_button.visible, "seen before: skip at once")
	c.close()
	await secs(0.2)
	var book := Cards.open_book(root)
	ok(book != null and book.keys.size() == 3, "the memory book replays the %d cards seen" % (book.keys.size() if book else 0))
	book.close()
	await secs(0.2)
