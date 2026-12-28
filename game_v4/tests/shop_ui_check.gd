extends SceneTree
## Q127 d: the shop's tabs (screens S1/S2) driven ONLY by real mouse events at the on-screen middle of each button. Throw-away save.
##   godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 60 -s res://tests/shop_ui_check.gd -- [--out=dir]
const SafeSave := preload("res://tests/safe_save.gd")
var shop: Shop
var fails := 0
var checks := 0
var out := ""


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)


func wait(t: float) -> void:
	await create_timer(t, true, false, true).timeout


func click(key: String, after := 0.35) -> void:
	if not shop.has_spot(key):
		ok(false, "button '%s' is on the screen" % key)
		return
	var p: Vector2 = root.get_final_transform() * shop.spot(key)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = p
		ev.global_position = p
		Input.parse_input_event(ev)
		await wait(0.08)
	await wait(after)


func shot(name: String) -> void:
	if out == "":
		return
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")


func _init() -> void:
	SafeSave.use("shop_ui")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	_run.call_deferred()


func _fresh() -> void:
	DirAccess.remove_absolute(OS.get_environment("EC_PATH"))
	DirAccess.remove_absolute(OS.get_environment("PROGRESS_PATH"))
	Economy.cfg = {}
	Economy._ready_done = false
	Economy._ensure()


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	_fresh()
	var poor := Economy.coins()
	if poor > 0:
		Economy.spend_coins(poor)
	Economy.add_coins(56)
	shop = Shop.new()
	root.add_child(shop)
	await wait(1.0)
	# ---- the seven tabs, in order, right column
	var last_y := -1.0
	var order := true
	for t in Shop.TABS:
		var at := shop.spot("tab_" + t)
		order = order and at.y > last_y and at.x > root.get_visible_rect().size.x * 0.82
		last_y = at.y
		await click("tab_" + t)
		ok(shop._tab == Shop.TABS.find(t), "tab %s opens by a click" % t)
		await shot("tab_%d_%s" % [shop._tab, t])
	ok(order, "the tabs stand in one column on the right, in the design's order")
	# ---- not enough coins: nothing is taken, the missing sum is shown
	await click("tab_tools")
	var c0 := Economy.coins()
	await click("buy_wedge_rope_kit")
	ok(Inventory.tool_level("wedge_rope_kit") == 0 and Economy.coins() == c0, "56 coins: the kit (80) is not sold")
	ok(shop.has_spot("tools_earn"), "the tools tab has its video / mission button")
	await click("tab_companions")
	ok(not shop.has_spot("card_pilo_elder") and not shop.has_spot("card_verdlin_elder"), "the new world's page shows nobody of the old one (Q174)")
	await click("world_old")
	ok(not shop.has_spot("card_pilo"), "... and the old world's page nobody of the new one")
	await click("card_verdlin_elder")
	await click("awaken")
	ok(not Inventory.has_companion("verdlin_elder"), "56 coins: the elder Verdlin (80) is not awakened")
	ok(shop.has_spot("awaken_earn"), "the video / mission button stands beside the grey button")
	await shot("state_short")
	# ---- with coins
	Economy.add_coins(3000)
	await click("tab_tools")
	c0 = Economy.coins()
	await click("buy_wedge_rope_kit", 0.25)
	await shot("state_bought")
	ok(Inventory.tool_level("wedge_rope_kit") == 1 and Economy.coins() == c0 - 80, "the kit is bought for 80")
	await click("up_wedge_rope_kit")
	ok(Inventory.tool_level("wedge_rope_kit") == 2, "... and upgraded")
	await click("tab_companions")
	await click("world_old")
	await click("card_verdlin_elder")
	await click("awaken")
	ok(Inventory.has_companion("verdlin_elder"), "the elder Verdlin is awakened")
	await click("world_new")
	await click("card_pilo")
	await click("power_spark")
	c0 = Economy.coins()
	await click("upgrade_power")
	ok(Inventory.companion_level("pilo") == 1 and Economy.coins() == c0 - 100, "the companion goes to level 1 for 100")
	c0 = Economy.coins()
	await click("evolve")
	ok(Inventory.stage("pilo") == 1 and Economy.coins() == c0, "no evolution without experience")
	await shot("state_companion")
	await click("tab_hero")
	await click("self_extra_heart")
	ok(Inventory.self_level("extra_heart") == 1, "one more heart is bought")
	await shot("state_hero")
	await click("row_lever_hook")
	ok(shop._tab == Shop.TABS.find("tools"), "a tool card of the hero tab leads to the tools tab")
	await click("tab_supplies")
	Economy.state.hearts = 3
	Economy.state.regen_at = Time.get_unix_time_from_system() + 600.0
	c0 = Economy.coins()
	await click("heart_coin")
	ok(Economy.hearts() == 4 and Economy.coins() == c0 - int(Economy.cfg.heart_price_coins), "a heart for coins")
	var a0 := Economy.arrows()
	await click("arrows_0")
	ok(Economy.arrows() == a0 + int(Economy.cfg.arrow_packs[0][0]), "a pack of arrows for coins")
	c0 = Economy.coins()
	var o0 := Inventory.supply("lamp_oil")
	await click("supply_lamp_oil")
	ok(Inventory.supply("lamp_oil") == o0 + 1 and Economy.coins() == c0 - 30, "a flask of lantern oil for 30 coins (supplies tab)")
	await shot("state_supplies")
	await click("tab_helpers")
	await click("world_new")
	await click("page_next")
	await click("card_dravo")
	ok(shop._helper == "dravo", "a helper of the second page is reached with the page arrow")
	await shot("state_helper_locked")
	await click("tab_helpers")
	await click("world_old")
	await click("card_tamrel")
	ok(shop._helper == "tamrel" and not shop.has_spot("helper_up"), "a helper the story has not met has no upgrade button")
	Flow.complete("ch01_l1_a", 1, 0)
	await click("tab_helpers")
	c0 = Economy.coins()
	await click("helper_buy", 0.25)
	ok(Inventory.owns_helper("tamrel") and Economy.coins() == c0 - 70, "Tamrel is hired for 70 (Q174: the story helpers are bought)")
	await wait(1.0)
	c0 = Economy.coins()
	await click("helper_up", 0.25)
	ok(Inventory.helper_level("tamrel") == 1 and Economy.coins() == c0 - 80, "tamrel is upgraded for 80")
	await click("helper_up")
	ok(Inventory.helper_level("tamrel") == 2, "... and to level 2")
	await wait(1.0)
	await shot("state_helper_up")
	await click("tab_money")
	c0 = Economy.coins()
	await click("coins_0")
	var gate := false
	for n in shop.get_children():
		gate = gate or n is ParentGate
	ok(gate and Economy.coins() == c0, "a real-money card opens the parents' gate and gives nothing")
	await shot("state_gate")
	for n in shop.get_children():
		if n is ParentGate:
			n.queue_free()
	await wait(0.3)
	var closed := [false]
	shop.closed.connect(func(): closed[0] = true)
	await click("close")
	ok(closed[0], "the back button closes the shop")
	print("shop_ui_check: %d checks, %d FAIL" % [checks, fails])
	quit(1 if fails > 0 else 0)
