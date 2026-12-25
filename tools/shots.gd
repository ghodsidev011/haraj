extends Node
## ابزار توسعه: اسکرین‌شات از صحنه‌ها برای بازبینی ظاهر و تست سریع مسیرها.
## اجرا:  godot --path . res://tools/shots.tscn
## خروجی‌ها در /tmp/haraj_shots/ ذخیره می‌شوند. (در خروجی نهایی بازی نیست)

const OUT_DIR := "/tmp/haraj_shots"


func _ready() -> void:
	if OS.get_environment("SHOTS_SAFE") != "":
		SafeArea.override = {"top": 44.0, "bottom": 28.0}
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	GameState.debug_reset_save()
	await _run()
	print("SHOTS DONE")
	get_tree().quit()


func _run() -> void:
	# آماده‌سازی یک وضعیت نمونه برای اسکرین‌شات‌ها
	GameState.coins = 185000
	GameState.tickets = 4
	GameState.xray = 1
	GameState.lens = 1
	GameState.piggy = 24600
	GameState.xp = 420
	GameState.level = 4
	GameState.player_wins = 14
	GameState.rival_wins = 6
	GameState.chapter_active = 2
	GameState.chapter_done["1"] = true
	GameState.chapter_progress["2"] = {"wins": 3, "profit": 82000, "best_profit": 112000, "rare": 1, "legendary": 0, "beat_trickster": 1, "passed_risky": 2, "tools_used": 0, "danger_wins": 0}
	GameState.chapter_progress["1"] = {"wins": 8, "profit": 100000, "best_profit": 100000, "rare": 1, "legendary": 0, "beat_trickster": 1, "passed_risky": 0, "tools_used": 0, "danger_wins": 0}
	GameState.rival_last_round = {
		"calc": {"appeared": 5, "wins": 1, "bids": 6, "bluffed": 0, "spent": 120000},
		"hasty": {"appeared": 4, "wins": 2, "bids": 9, "bluffed": 0, "spent": 560000},
		"trick": {"appeared": 6, "wins": 1, "bids": 11, "bluffed": 3, "spent": 240000},
		"moody": {"appeared": 4, "wins": 1, "bids": 7, "bluffed": 0, "spent": 610000},
		"collector": {"appeared": 3, "wins": 1, "bids": 5, "bluffed": 0, "spent": 880000},
	}
	GameState.collection = {
		"radio_pars": 2, "sini_mes": 1, "samovar_kochak": 1, "navaar_kaset": 1,
		"farsh_kashan": 1, "gramophone": 1, "angoshtar_firooze": 1, "saat_mochi": 1,
		"chamedan_charmi": 1, "tasbih_kehbar": 1, "ghoori_chini": 1,
	}
	GameState.achievements = {"first_profit": true, "first_loss": true, "win_10": true, "big_deal": true}
	GameState.stats["lots_won"] = 14
	GameState.stats["lots_lost"] = 5
	GameState.stats["worst_lot_loss"] = -38000
	GameState.rival_grudge = {"trick": 2, "hasty": 1}
	GameState.orders[0] = {"id": 50, "theme": "وسایل خانه", "customer": "حاج‌آقا رضایی", "bonus": 40000, "xp": 20}
	GameState.save_game()

	# ۱) آموزش اول بازی، منوی اصلی + راهنما + تنظیمات
	var menu := await _show("res://scenes/main_menu.tscn")
	await _save("00_tutorial.png")
	if menu._overlay != null:
		menu._on_tutorial_close()
	await _wait(0.2)
	await _save("01_menu.png")
	menu._on_help_pressed()
	await _wait(0.25)
	await _save("02_help.png")
	menu._close_overlay()
	menu._on_settings_pressed()
	await _wait(0.25)
	await _save("03_settings.png")
	menu._close_overlay()
	_remove(menu)

	# ۱.۵) صفحهٔ رقبا
	var rivals := await _show("res://scenes/rivals.tscn")
	await _wait(0.3)
	await _save("20_rivals.png")
	rivals.queue_free()
	await get_tree().process_frame

	# ۲) فصل‌ها و دستاوردها
	GameState.progress_tab = "chapters"
	var progress := await _show("res://scenes/progress.tscn")
	await _save("04_chapters.png")
	progress._on_tab_pressed("achievements")
	await _wait(0.25)
	await _save("05_achievements.png")
	progress._on_tab_pressed("chapters")
	await _wait(0.25)
	var ch_scroll: ScrollContainer = progress.get_node("Content/Column/Scroll")
	ch_scroll.scroll_vertical = 100000
	await _wait(0.2)
	await _save("23_chapters_end.png")
	_remove(progress)

	# ۳) فروشگاه و کلکسیون
	var shop := await _show("res://scenes/shop.tscn")
	await _save("06_shop.png")
	_remove(shop)
	var collection := await _show("res://scenes/collection.tscn")
	await _save("07_collection.png")
	collection._open_detail(GameState.get_item("farsh_kashan"))
	await _wait(0.2)
	await _save("08_collection_detail.png")
	_remove(collection)

	# ۴) حراج: پیش‌نمایش، اشعهٔ ایکس، پیشنهاد، باز شدن، انتخاب فروش، نتیجه
	GameState.coins = 400000
	GameState.tickets = 5
	GameState.xray = 1
	GameState.lens = 1
	GameState.chapter_active = 2
	GameState.chapter_done["1"] = true
	var auction := await _show("res://scenes/auction.tscn")
	await _wait(0.4)
	await _save("09_auction_preview.png")
	auction._on_xray_pressed()
	await _wait(0.25)
	await _save("10_auction_xray.png")
	await _wait_until(func() -> bool: return auction.phase == 1, 8.0)
	await _wait(0.25)
	await _save("11_auction_bidding.png")

	# یک لات سالم را پیدا کن و رقبا را صفر کن تا بازیکن با یک پیشنهاد ببرد
	var good_index := _find_lot(auction, false)
	if good_index >= 0:
		var good_lot: Dictionary = auction.lots[good_index]
		var good_theme := str(good_lot["items"][0]["theme"])
		GameState.orders[0] = {"id": 71, "theme": good_theme, "customer": "حاج‌آقا رضایی", "bonus": 40000, "xp": 20}
		auction._start_lot(good_index)
		auction._start_bidding()
		for rival in auction.rivals:
			rival["cap"] = 0
			rival["bluff_left"] = 0
		auction._on_bid_pressed()
		await _wait_until(func() -> bool: return auction.phase == 2, 8.0)
		await _wait(0.45)
		await _save("12_auction_reveal.png")
		await _wait(0.85)
		await _save("13_auction_sale_choice.png")
		auction._customer_order_index = int(GameState.order_for_lot_index(good_lot, good_index).get("index", 0))
		auction._on_sale_pressed("customer")
		await _wait(0.35)
		await _save("14_auction_win_result.png")
		auction._on_next_pressed()
		await _wait(0.2)

	# ۵) لات خراب: نمایش ضرر واقعی (اگر در این دور لات خراب نبود، یکی جایگزین می‌شود)
	var bad_index := _find_lot(auction, true)
	if bad_index < 0:
		var slot := 0 if good_index != 0 else 1
		for _try in 60:
			auction.lots[slot] = auction._make_lot()
			if bool(auction.lots[slot]["bad"]):
				bad_index = slot
				break
	if bad_index >= 0:
		auction._start_lot(bad_index)
		auction._start_bidding()
		for rival in auction.rivals:
			rival["cap"] = 0
			rival["bluff_left"] = 0
		auction._on_bid_pressed()
		await _wait_until(func() -> bool: return auction.phase == 2, 8.0)
		await _wait(1.3)
		await _save("15_auction_bad_lot.png")
		auction._on_sale_pressed("repair")
		await _wait(0.35)
		await _save("16_auction_repair_result.png")
		auction._on_next_pressed()
		await _wait(0.2)

	# ۵.۵) فصل ۷: صندوقچهٔ چوبی و رقبای تازه
	_remove(auction)
	GameState.coins = 4000000
	GameState.tickets = 5
	GameState.xray = 1
	GameState.lens = 0
	GameState.chapter_active = 7
	for c in ["1", "2", "3", "4", "5", "6"]:
		GameState.chapter_done[c] = true
	GameState.level = 10
	var auction7 := await _show("res://scenes/auction.tscn")
	var chest_index := -1
	for _try in 80:
		for i in auction7.lots.size():
			if str(auction7.lots[i]["container"]) == "chest" and not bool(auction7.lots[i]["bad"]):
				chest_index = i
				break
		if chest_index >= 0:
			break
		auction7.lots[0] = auction7._make_lot()
	if chest_index < 0:
		chest_index = 0
	# یک لات صندوقچهٔ تضمینی بساز تا تصویرش ثبت شود
	for _try in 80:
		var probe: Dictionary = auction7._make_lot()
		if str(probe["container"]) == "chest":
			auction7.lots[chest_index] = probe
			break
	auction7._start_lot(chest_index)
	await _wait(0.4)
	await _save("21_auction_chest.png")
	auction7._start_bidding()
	await _wait(0.25)
	await _save("22_auction_chest_bidding.png")
	_remove(auction7)
	# ۵.۶) فصل ۹: صندوق بار چوبی و حاج قنبر
	GameState.coins = 8000000
	GameState.tickets = 5
	GameState.xray = 1
	GameState.lens = 0
	GameState.chapter_active = 9
	for c in ["1", "2", "3", "4", "5", "6", "7", "8"]:
		GameState.chapter_done[c] = true
	GameState.level = 15
	GameState.rival_grudge = {"trick": 2, "hasty": 1, "collector": 1}
	var auction9 := await _show("res://scenes/auction.tscn")
	var crate_index := -1
	for _try in 120:
		for i in auction9.lots.size():
			if str(auction9.lots[i]["container"]) == "crate" and not bool(auction9.lots[i]["bad"]):
				crate_index = i
				break
		if crate_index >= 0:
			break
		auction9.lots[0] = auction9._make_lot()
	if crate_index >= 0:
		var crate_lot: Dictionary = auction9.lots[crate_index]
		# سفارش مشتری را با دستهٔ همین لات هم‌خوان کن تا دکمه‌اش در تصویر دیده شود
		var crate_theme := str(crate_lot["items"][0]["theme"])
		GameState.orders[0] = {"id": 88, "theme": crate_theme, "customer": "خانم فرهادی", "bonus": 90000, "xp": 20}
		auction9._start_lot(crate_index)
		await _wait(0.4)
		await _save("24_auction_crate.png")
		auction9._start_bidding()
		await _wait(0.25)
		await _save("25_auction_crate_bidding.png")
	_remove(auction9)
	# برگرد به فصل ۲ برای ادامهٔ شات‌ها
	GameState.level = 4
	GameState.chapter_active = 2
	GameState.chapter_done.erase("2")
	GameState.coins = 185000
	GameState.tickets = 5
	GameState.xray = 1
	GameState.lens = 1
	auction = await _show("res://scenes/auction.tscn")
	await _wait(0.3)

	# ۶) باخت با بی‌خیال شدن و خلاصهٔ دور
	var live_index := -1
	for i in auction.lots.size():
		if auction.lots[i]["bad"] == false:
			live_index = i
			break
	if live_index >= 0:
		auction._start_lot(live_index)
		auction._start_bidding()
		await _wait(0.15)
		auction._on_pass_pressed()
		await _wait_until(func() -> bool: return auction.phase == 3, 10.0)
		await _wait(0.3)
		await _save("17_auction_passed.png")
	auction._show_summary()
	await _wait(0.3)
	await _save("18_round_summary.png")
	_remove(auction)

	# ۷) ورشکستگی
	GameState.debug_reset_save()
	GameState.coins = 3200
	GameState.tickets = 2
	GameState.save_game()
	var menu2 := await _show("res://scenes/main_menu.tscn")
	await _wait(0.25)
	await _save("19_bankrupt.png")
	_remove(menu2)


func _find_lot(auction: Node, want_bad: bool) -> int:
	for i in auction.lots.size():
		if bool(auction.lots[i]["bad"]) == want_bad:
			return i
	return -1


func _show(scene_path: String) -> Node:
	var packed: PackedScene = load(scene_path)
	var inst := packed.instantiate()
	add_child(inst)
	await get_tree().process_frame
	await get_tree().process_frame
	return inst


func _remove(inst: Node) -> void:
	remove_child(inst)
	inst.queue_free()


func _save(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(OUT_DIR + "/" + file_name)
	print("shot: ", file_name)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _wait_until(predicate: Callable, timeout: float) -> bool:
	var elapsed := 0.0
	while elapsed < timeout:
		if predicate.call():
			return true
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	return false
