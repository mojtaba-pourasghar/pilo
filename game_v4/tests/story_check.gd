extends "res://tests/v6_base.gd"
## TASK_44 row 6 (V6_07): every card has its text; entry 3, middle 2 (full or partial by W2), end 2; skip after 3 s the first
## time and at once after; what was seen is in the memory book.


func run() -> void:
	var missing: Array = []
	for pair in Cards.data():
		for part in ["in", "mid", "mid_partial", "out"]:
			for key in Cards.data()[pair][part]:
				if Strings.t(key) == key:
					missing.append(key)
	ok(missing.is_empty(), "every story card has its text %s" % str(missing))
	ok(Cards.keys_of("ch01_l2", "in").size() == 3 and Cards.keys_of("ch01_l2", "out").size() == 2, "3 entry cards, 2 end cards")
	ok(Cards.keys_of("ch01_l2", "mid")[1] == "story_ch01_l2_mid_partial_2", "without W2 the middle card is the partial one")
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
