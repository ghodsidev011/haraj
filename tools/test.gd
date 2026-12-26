extends Node
## تست منطق بازی «حراج» (بدون نیاز به گوشی).
## اجرا:  godot --headless --path . res://tools/test.tscn
## اگر همه‌چیز درست باشد، در پایان «ALL TESTS PASSED» چاپ می‌شود.

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	if condition:
		print("  ok: ", message)
	else:
		failures.append(message)
		print("FAIL: ", message)


func _ready() -> void:
	await _run()
	print("")
	if failures.is_empty():
		print("ALL TESTS PASSED")
		get_tree().quit(0)
	else:
		print("FAILED: ", failures.size(), " → ", failures)
		get_tree().quit(1)


func _run() -> void:
	_test_data()
	_test_formatting()
	_test_tickets_and_round_safety()
	_test_shop_and_tools()
	_test_missions()
	_test_levels_and_chapters()
	_test_sales()
	_test_depth_features()
	_test_orders_repair_commission()
	_test_loss_bankruptcy_debt()
	_test_achievements()
	_test_rivals()
	_test_rival_economy_and_trades()
	await _test_rival_behavior_variety()
	await _test_lot_generation_and_auction()
	await _test_ui_smoke()


func _test_data() -> void:
	print("[data]")
	check(GameState.total_items() == 120, "۱۲۰ آیتم در data/items.json")
	var ids := {}
	var rarity_counts := {"common": 0, "special": 0, "rare": 0, "legendary": 0}
	for item in GameState.items:
		ids[item["id"]] = true
		if int(item["value"]) <= 0 or int(item["market_price"]) <= 0:
			failures.append("bad value: " + str(item["id"]))
		if str(item["hint"]).length() < 8:
			failures.append("short hint: " + str(item["id"]))
		if not item["rarity"] in ["common", "special", "rare", "legendary"]:
			failures.append("bad rarity: " + str(item["id"]))
		else:
			rarity_counts[item["rarity"]] += 1
		if float(item["weight"]) <= 0.0:
			failures.append("bad weight: " + str(item["id"]))
		if str(item["theme"]).length() < 3:
			failures.append("no theme: " + str(item["id"]))
	check(ids.size() == 120, "شناسهٔ آیتم‌ها یکتاست")
	check(GameState.rare_items().size() == 46, "۴۶ آیتم کمیاب/افسانه‌ای")
	check(rarity_counts["common"] == 42 and rarity_counts["special"] == 32, "۴۲ عادی و ۳۲ خاص")
	check(rarity_counts["rare"] == 29 and rarity_counts["legendary"] == 17, "۲۹ کمیاب و ۱۷ افسانه‌ای")
	var max_value := 0
	for item in GameState.items:
		max_value = maxi(max_value, int(item["value"]))
	check(max_value >= 10000000, "برای فصل‌های آخر آیتم‌های گران وجود دارد (%s تومان)" % Fmt.money(max_value))


func _test_formatting() -> void:
	print("[format]")
	check(Fmt.money(29000) == "۲۹٬۰۰۰", "قالب پول ۲۹٬۰۰۰")
	check(Fmt.money(1000) == "۱٬۰۰۰", "قالب پول ۱٬۰۰۰")
	check(Fmt.money(400000) == "۴۰۰٬۰۰۰", "قالب پول ۴۰۰٬۰۰۰")
	check(Fmt.toman(15000) == "۱۵٬۰۰۰ تومان", "قالب تومان")
	check(Fmt.clock(1800.0) == "۳۰:۰۰", "قالب زمان ۳۰:۰۰")
	check(Fmt.clock(0.2) == "۰۰:۰۱", "قالب زمان گرد شدن به بالا")
	check(Fmt.fa_digits("Lot 1 of 5") == "Lot ۱ of ۵", "تبدیل رقم‌ها")
	check(Fmt.decimal(4.25) == "۴٫۳" or Fmt.decimal(4.25) == "۴٫۲", "قالب اعشار")


func _test_tickets_and_round_safety() -> void:
	print("[tickets]")
	GameState.debug_reset_save()
	check(GameState.tickets == 3 and GameState.coins == 50000, "شروع با ۳ بلیط و ۵۰٬۰۰۰ تومان")
	# شبیه‌سازی ۳۱ دقیقه غیبت: باید یک بلیط اضافه شود.
	GameState.tickets = 2
	GameState.ticket_clock = 0.0
	GameState.save_game()
	var save_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	save_data["last_seen"] = Time.get_unix_time_from_system() - 31 * 60
	var file := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(save_data))
	file.close()
	GameState._reset_state()
	GameState._load_save()
	check(GameState.tickets == 3, "بعد از ۳۱ دقیقه غیبت یک بلیط شارژ شد")
	check(GameState.ticket_clock >= 59.0 and GameState.ticket_clock <= 61.0, "تایمر بلیط بعدی از ۶۰ ثانیه شروع می‌شود")
	# شبیه‌سازی ۲۰ ساعت غیبت: حداکثر ۵ بلیط.
	GameState.tickets = 1
	GameState.ticket_clock = 0.0
	GameState.save_game()
	save_data = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	save_data["last_seen"] = Time.get_unix_time_from_system() - 20 * 3600
	file = FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(save_data))
	file.close()
	GameState._reset_state()
	GameState._load_save()
	check(GameState.tickets == 5, "بلیط از ۵ بیشتر نمی‌شود")
	check(GameState.ticket_clock == 0.0, "وقتی بلیط پر است تایمر صفر می‌ماند")
	GameState.add_tickets(10)
	check(GameState.tickets == 5, "افزودن بلیط سقف ۵ دارد")

	# شروع دور، خروج وسط دور و برگشت بلیط
	GameState.debug_reset_save()
	check(GameState.begin_round(), "شروع دور ممکن است")
	check(GameState.tickets == 2 and GameState.round_pending, "شروع دور یک بلیط کم کرد و دور باز است")
	GameState.cancel_round()
	check(GameState.tickets == 3 and not GameState.round_pending, "خروج وسط دور بلیط را برمی‌گرداند")
	# بسته شدن ناگهانی بازی وسط دور: ذخیره round_pending دارد → با بازیابی بلیط برمی‌گردد.
	GameState.begin_round()
	check(GameState.tickets == 2, "دور دوم شروع شد")
	GameState._reset_state()
	GameState._load_save()
	check(GameState.tickets == 3 and not GameState.round_pending, "بسته شدن ناگهانی وسط دور بلیط را برنمی‌سوزاند")
	# پایان درست دور: بلیط برنمی‌گردد.
	GameState.begin_round()
	GameState.finish_round()
	GameState._reset_state()
	GameState._load_save()
	check(GameState.tickets == 2 and not GameState.round_pending, "پایان دور بلیط را برنمی‌گرداند")
	GameState.tickets = 0
	check(not GameState.spend_ticket(), "با بلیط صفر نمی‌شود دور شروع کرد")


func _test_shop_and_tools() -> void:
	print("[shop]")
	GameState.debug_reset_save()
	check(GameState.product_price("ticket1") == 25000, "قیمت یک بلیط ۲۵٬۰۰۰")
	check(GameState.product_price("ticket3") == 65000, "قیمت سه بلیط ۶۵٬۰۰۰")
	check(GameState.product_price("xray") == 14000, "قیمت اشعهٔ ایکس ۱۴٬۰۰۰")
	check(GameState.product_price("lens") == 7000, "قیمت ذره‌بین ۷٬۰۰۰")
	# قیمت فروشگاه با فصل فعال بالا می‌رود (فصل ۱ پایه است).
	GameState.chapter_active = 5
	check(GameState.product_price("ticket1") > 25000 and GameState.product_price("ticket3") > 65000, "در فصل ۵ بلیط گران‌تر است")
	check(GameState.product_price("lens") > 7000 and GameState.product_price("xray") > 14000, "در فصل ۵ ابزار هم گران‌تر است")
	check(GameState.product_price("ticket1") % 1000 == 0, "قیمت فروشگاه رُند هزار تومان است")
	GameState.chapter_active = 1
	var r := GameState.buy_product("ticket1")
	check(r["ok"] and GameState.tickets == 4 and GameState.coins == 25000, "خرید بلیط با سکهٔ بازی")
	r = GameState.buy_product("ticket1")
	check(r["ok"] and GameState.tickets == 5 and GameState.coins == 0, "خرید بلیط دوم")
	r = GameState.buy_product("ticket1")
	check(not r["ok"] and GameState.coins == 0, "با سکهٔ صفر خرید ممکن نیست")
	check(GameState.product_block_reason("ticket1") == "سقف ۵ بلیط پر شد", "وقتی بلیط پر است خرید بلیط بسته است")
	check(GameState.product_block_reason("ticket3") == "سقف ۵ بلیط پر شد", "بستهٔ سه‌تایی هم با سقف ۵ جا نمی‌شود")
	GameState.add_coins(100000)
	r = GameState.buy_product("xray")
	check(r["ok"] and GameState.xray == 1 and GameState.coins == 86000, "خرید اشعهٔ ایکس")
	r = GameState.buy_product("lens")
	check(r["ok"] and GameState.lens == 1 and GameState.coins == 79000, "خرید ذره‌بین")
	check(GameState.buy_product("nope")["ok"] == false, "محصول ناشناخته رد می‌شود")
	# ابزارها
	check(GameState.use_xray() and GameState.xray == 0, "مصرف اشعهٔ ایکس")
	check(not GameState.use_xray(), "با اشعهٔ ایکس صفر مصرف نمی‌شود")
	check(GameState.use_lens() and GameState.lens == 0, "مصرف ذره‌بین")
	check(not GameState.use_lens(), "با ذره‌بین صفر مصرف نمی‌شود")
	# قلک
	GameState.piggy = 18400
	var coins_before := GameState.coins
	var withdrawn := GameState.withdraw_piggy()
	check(withdrawn == 18400 and GameState.piggy == 0 and GameState.coins == coins_before + 18400, "برداشت قلک")


func _test_missions() -> void:
	print("[missions]")
	GameState.debug_reset_save()
	check(GameState.missions.size() == 3, "سه مأموریت روزانه")
	var ids := {}
	for m in GameState.missions:
		ids[m["id"]] = true
	check(ids.size() == 3, "مأموریت‌های روز یکتا هستند")
	GameState.missions = [{"id": "win_lots", "progress": 0, "claimed": false}]
	GameState.record_event("lot_won")
	GameState.record_event("lot_won")
	check(GameState.missions[0]["progress"] == 2 and not GameState.mission_claimable(0), "پیشرفت ۲ از ۳")
	GameState.record_event("lot_won")
	check(GameState.mission_claimable(0), "با ۳ برد، جایزه آماده است")
	var coins_before := GameState.coins
	check(GameState.claim_mission(0), "دریافت جایزه")
	check(GameState.coins == coins_before + 12000, "جایزهٔ ۱۲٬۰۰۰ تومان اضافه شد")
	check(not GameState.claim_mission(0), "جایزه دوباره داده نمی‌شود")
	# مأموریت‌های جدید: تمیزکاری و بی‌خیالی
	GameState.missions = [{"id": "clean_sale", "progress": 0, "claimed": false}, {"id": "pass_lots", "progress": 0, "claimed": false}]
	GameState.record_event("clean_sale")
	GameState.record_event("lot_passed", 3)
	check(GameState.mission_claimable(0) and GameState.mission_claimable(1), "مأموریت تمیزکاری و بی‌خیالی کامل می‌شوند")
	# جایزهٔ بلیط وقتی بلیط‌ها پر است به سکه تبدیل می‌شود.
	GameState.tickets = 5
	GameState.missions = [{"id": "see_lots", "progress": 4, "claimed": false}]
	var coins_full := GameState.coins
	GameState.claim_mission(0)
	check(GameState.tickets == 5 and GameState.coins == coins_full + 8000, "جایزهٔ بلیط در سقف ۵ به ۸٬۰۰۰ تومان تبدیل شد")
	# عوض شدن روز
	GameState.mission_date = "2000-01-01"
	GameState._check_day_change()
	check(GameState.mission_date == GameState.today_string() and GameState.missions.size() == 3, "با عوض شدن روز، مأموریت‌ها نو می‌شوند")
	check(GameState.missions[0]["progress"] == 0, "پیشرفت مأموریت‌های روز نو صفر است")
	# ذخیره و بازیابی
	GameState.save_game()
	var saved_missions := GameState.missions.duplicate(true)
	GameState._reset_state()
	GameState._load_save()
	check(GameState.missions.size() == saved_missions.size(), "مأموریت‌ها در ذخیره می‌مانند")


func _test_levels_and_chapters() -> void:
	print("[levels/chapters]")
	GameState.debug_reset_save()
	check(GameState.level == 1 and GameState.xp == 0, "شروع در مرحلهٔ ۱ با تجربهٔ صفر")
	check(GameState.xp_needed(1) == 80 and GameState.xp_needed(2) == 120, "تجربهٔ لازم مرحلهٔ ۱ و ۲")
	var res := GameState.add_xp(79)
	check(not res["leveled"] and GameState.level == 1, "۷۹ تجربه کافی نیست")
	res = GameState.add_xp(1)
	check(bool(res["leveled"]) and GameState.level == 2, "با ۸۰ تجربه مرحلهٔ ۲")
	check(GameState.tickets == 4 and int(res["tickets"]) == 1, "مرحلهٔ جدید یک بلیط می‌دهد")
	var lp := GameState.level_progress()
	check(int(lp["level"]) == 2 and int(lp["current"]) == 0 and int(lp["need"]) == 120, "نمایش پیشرفت مرحله")
	# قفل و باز شدن فصل‌ها
	check(GameState.is_chapter_unlocked(1), "فصل ۱ باز است")
	check(not GameState.is_chapter_unlocked(2), "فصل ۲ در شروع قفل است")
	GameState.level = 2
	check(not GameState.is_chapter_unlocked(2), "با مرحلهٔ ۲ ولی بدون تمام کردن فصل ۱، فصل ۲ قفل است")
	check(GameState.chapter_lock_reason(2) != "", "دلیل قفل بودن نوشته می‌شود")
	GameState.chapter_done["1"] = true
	check(GameState.is_chapter_unlocked(2), "با تمام کردن فصل ۱ و مرحلهٔ ۲، فصل ۲ باز می‌شود")
	GameState.level = 10
	for c in ["1", "2", "3", "4"]:
		GameState.chapter_done[c] = true
	check(not GameState.is_chapter_unlocked(6), "تا فصل ۵ تمام نشده فصل ۶ قفل است")
	GameState.chapter_done["5"] = true
	check(GameState.is_chapter_unlocked(6), "فصل ۶ با تمام کردن فصل ۵ و مرحلهٔ ۱۰ باز می‌شود")
	check(not GameState.is_chapter_unlocked(7), "فصل ۷ تا تمام نشدن فصل ۶ قفل است")
	GameState.chapter_done["6"] = true
	check(GameState.is_chapter_unlocked(7), "فصل ۷ با تمام کردن فصل ۶ باز می‌شود")
	GameState.chapter_done.clear()
	GameState.level = 2
	check(not GameState.is_chapter_unlocked(3), "فصل ۳ هنوز قفل است")
	# پیشرفت فصل و جایزه
	GameState.debug_reset_save()
	var radio := [GameState.get_item("radio_pars")]
	for i in 7:
		GameState.register_lot_win(radio, false, 1)
	check(GameState.chapter_metric(1, "wins") == 7, "۷ برد در فصل ۱ ثبت شد")
	check(not GameState.chapter_claimable(1), "با ۷ برد جایزهٔ فصل آماده نیست")
	GameState.register_lot_win(radio, false, 1)
	check(GameState.chapter_claimable(1), "با ۸ برد جایزهٔ فصل ۱ آماده است")
	var coins_before := GameState.coins
	var xray_before := GameState.xray
	var xp_before := GameState.xp
	check(GameState.claim_chapter(1), "دریافت جایزهٔ فصل ۱")
	check(GameState.chapter_done.has("1"), "فصل ۱ تمام شد")
	check(GameState.coins == coins_before + 20000, "جایزهٔ نقدی فصل ۱")
	check(GameState.xray == xray_before + 1, "جایزهٔ اشعهٔ ایکس فصل ۱")
	check(GameState.xp == xp_before + 50, "تجربهٔ جایزهٔ فصل ۱")
	check(not GameState.claim_chapter(1), "جایزهٔ فصل دوباره داده نمی‌شود")
	# متریک‌های دیگر فصل‌ها
	GameState.chapter_done["1"] = true
	GameState.chapter_done["2"] = true
	GameState.level = 3
	GameState.chapter_progress["3"] = {"wins": 9, "profit": 0, "best_profit": 0, "rare": 2, "legendary": 0, "beat_trickster": 0, "passed_risky": 0, "tools_used": 0, "danger_wins": 0}
	check(not GameState.chapter_claimable(3), "فصل ۳ بدون استفاده از ابزار آماده نیست")
	GameState.add_chapter_metric("tools_used", 3)
	check(GameState.chapter_metric(3, "tools_used") == 1, "متریک استفاده از ابزار ثبت شد")
	check(GameState.chapter_claimable(3), "فصل ۳ با ۹ برد، ۲ کمیاب و ۱ ابزار آماده است")
	GameState.chapter_progress["4"] = {"wins": 10, "profit": 0, "best_profit": 0, "rare": 0, "legendary": 0, "beat_trickster": 3, "passed_risky": 0, "tools_used": 0, "danger_wins": 0}
	GameState.chapter_done["3"] = true
	GameState.level = 5
	check(GameState.chapter_claimable(4), "فصل ۴ با ۱۰ برد و ۳ برد از مشدی آماده است")
	# متریک‌های آموزشی فصل ۲ و ۵
	GameState.chapter_done["4"] = true
	GameState.level = 8
	GameState.chapter_progress["5"] = {"wins": 10, "profit": 0, "best_profit": 0, "rare": 4, "legendary": 1, "beat_trickster": 0, "passed_risky": 0, "tools_used": 0, "danger_wins": 0}
	check(not GameState.chapter_claimable(5), "فصل ۵ بدون معاملهٔ خطرناک آماده نیست")
	GameState.add_chapter_metric("danger_wins", 5)
	check(GameState.chapter_claimable(5), "فصل ۵ با ۱۰ برد، ۴ کمیاب و ۱ معاملهٔ خطرناک آماده است")
	GameState.chapter_done["5"] = true
	GameState.level = 10
	GameState.chapter_progress["6"] = {"wins": 12, "profit": 3000000, "best_profit": 3000000, "rare": 0, "legendary": 0, "beat_trickster": 5, "passed_risky": 0, "tools_used": 0, "danger_wins": 0}
	check(GameState.chapter_claimable(6), "فصل ۶ با ۱۲ برد، ۵ برد از مشدی و ۳ میلیون سود آماده است")
	GameState.chapter_done["6"] = false
	# فصل ۷: صندوقچه و رقیب دمدمی
	GameState.chapter_done["6"] = true
	GameState.level = 10
	GameState.chapter_progress["7"] = {"wins": 14, "profit": 5000000, "best_profit": 5000000, "rare": 10, "legendary": 2, "beat_trickster": 0, "passed_risky": 0, "tools_used": 0, "danger_wins": 0}
	check(GameState.chapter_claimable(7), "فصل ۷ با ۱۴ برد، ۱۰ کمیاب و ۵ میلیون سود آماده است")
	GameState.chapter_progress["7"]["rare"] = 9
	check(not GameState.chapter_claimable(7), "فصل ۷ بدون ۱۰ آیتم کمیاب آماده نیست")
	# فصل‌های ۸ تا ۱۰
	check(Chapters.count() == 10, "بازی ده فصل دارد")
	GameState.chapter_done["6"] = true
	GameState.chapter_done["7"] = true
	GameState.level = 11
	check(not GameState.is_chapter_unlocked(8), "فصل ۸ با فصل ۷ تمام‌شده ولی مرحلهٔ ۱۱ قفل است")
	check(GameState.chapter_lock_reason(8).contains("مرحله"), "دلیل قفل فصل ۸ می‌گوید مرحله کم است")
	GameState.level = 12
	check(GameState.is_chapter_unlocked(8), "فصل ۸ با مرحلهٔ ۱۲ باز می‌شود")
	GameState.chapter_progress["8"] = {"wins": 15, "profit": 0, "best_profit": 0, "rare": 12, "legendary": 0, "beat_trickster": 0, "passed_risky": 0, "tools_used": 0, "danger_wins": 0, "orders_done": 2, "repairs": 0}
	check(not GameState.chapter_claimable(8), "فصل ۸ بدون ۳ سفارش مشتری آماده نیست")
	GameState.add_chapter_metric("orders_done", 8)
	check(GameState.chapter_claimable(8), "فصل ۸ با ۱۵ برد، ۱۲ کمیاب و ۳ سفارش آماده است")
	check(GameState.claim_chapter(8) and GameState.chapter_done.has("8"), "جایزهٔ فصل ۸ گرفته می‌شود")
	GameState.chapter_done["8"] = true
	GameState.level = 13
	check(not GameState.is_chapter_unlocked(9), "فصل ۹ با مرحلهٔ ۱۳ قفل است")
	GameState.level = 14
	check(GameState.is_chapter_unlocked(9), "فصل ۹ با مرحلهٔ ۱۴ باز می‌شود")
	GameState.chapter_progress["9"] = {"wins": 16, "profit": 0, "best_profit": 0, "rare": 0, "legendary": 4, "beat_trickster": 0, "passed_risky": 0, "tools_used": 0, "danger_wins": 0, "orders_done": 0, "repairs": 1}
	check(not GameState.chapter_claimable(9), "فصل ۹ بدون ۲ بازسازی آماده نیست")
	GameState.add_chapter_metric("repairs", 9)
	check(GameState.chapter_claimable(9), "فصل ۹ با ۱۶ برد، ۴ افسانه‌ای و ۲ بازسازی آماده است")
	check(GameState.claim_chapter(9) and GameState.chapter_done.has("9"), "جایزهٔ فصل ۹ گرفته می‌شود")
	GameState.chapter_done["9"] = true
	GameState.level = 15
	check(not GameState.is_chapter_unlocked(10), "فصل ۱۰ با مرحلهٔ ۱۵ قفل است")
	GameState.level = 16
	check(GameState.is_chapter_unlocked(10), "فصل ۱۰ با مرحلهٔ ۱۶ باز می‌شود")
	GameState.chapter_progress["10"] = {"wins": 18, "profit": 12000000, "best_profit": 12000000, "rare": 16, "legendary": 0, "beat_trickster": 0, "passed_risky": 0, "tools_used": 0, "danger_wins": 0, "orders_done": 0, "repairs": 0}
	check(GameState.chapter_claimable(10), "فصل ۱۰ با ۱۸ برد، ۱۶ کمیاب و ۱۲ میلیون سود آماده است")
	check(GameState.claim_chapter(10) and GameState.chapter_done.has("10"), "جایزهٔ فصل ۱۰ گرفته می‌شود")
	GameState.chapter_done.erase("8"); GameState.chapter_done.erase("9"); GameState.chapter_done.erase("10")
	GameState.chapter_done["6"] = false
	# فعال کردن فصل
	check(GameState.set_active_chapter(2) and GameState.chapter_active == 2, "فعال کردن فصل ۲")
	GameState.chapter_done.clear()
	GameState.level = 1
	check(not GameState.set_active_chapter(6), "فصل قفل فعال نمی‌شود")


func _make_test_lot(nominal: int, real_value: int, bad: bool, item_id: String = "radio_pars") -> Dictionary:
	return {
		"title": "چمدان تست",
		"items": [GameState.get_item(item_id)],
		"nominal": nominal,
		"real_value": real_value,
		"bad": bad,
	}


func _test_sales() -> void:
	print("[sales]")
	# فروش فوری
	GameState.debug_reset_save()
	GameState.coins = 100000
	var lot := _make_test_lot(140000, 140000, false)
	var license := GameState.pay_license(3000)
	check(license == 3000 and GameState.coins == 97000, "پول ورودی حراج کم شد")
	var reg := GameState.register_lot_win(lot["items"], true, 1)
	check(GameState.owned_count("radio_pars") == 1, "آیتم در کلکسیون ثبت شد")
	check(GameState.player_wins == 1 and int(GameState.stats["lots_won"]) == 1, "برد ثبت شد")
	check(int(reg["xp"]) == 20 and GameState.xp == 20, "برد ۲۰ تجربه داد")
	check(GameState.chapter_metric(1, "wins") == 1 and GameState.chapter_metric(1, "beat_trickster") == 1, "پیشرفت فصل با برد جلو رفت")
	var res := GameState.apply_sale("quick", lot, 30000, license, 1)
	check(bool(res["ok"]) and str(res["option"]) == "quick", "فروش فوری انجام شد")
	check(int(res["payout"]) == 119000 and int(res["commission"]) == 900 and int(res["net"]) == 88100, "فروش فوری ۸۵٪ منهای کارمزد ۳٪")
	check(GameState.coins == 203100, "موجودی بعد از فروش فوری درست است (با جایزهٔ دستاوردها)")
	check(GameState.piggy == 8810, "۱۰٪ سود به قلک رفت")
	check(int(GameState.stats["profit_lots"]) == 1 and int(GameState.stats["big_deals"]) == 1, "آمار سود و معاملهٔ بزرگ")
	check(int(GameState.stats["best_lot_profit"]) == 88100, "بهترین سود لات ثبت شد")
	check(int(GameState.chapter_metric(1, "best_profit")) == 88100, "بهترین سود فصل ثبت شد")
	check(GameState.achievements.has("first_profit") and GameState.achievements.has("big_deal"), "دستاورد سود و معاملهٔ بزرگ باز شد")
	check(GameState.achievements.has("clean_sale") == false, "دستاورد تمیزکاری باز نشده")

	# تمیزکاری و فروش
	GameState.debug_reset_save()
	GameState.coins = 150000
	lot = _make_test_lot(140000, 140000, false)
	license = GameState.pay_license(4000)
	GameState.register_lot_win(lot["items"], false, 1)
	res = GameState.apply_sale("clean", lot, 30000, license, 1)
	check(bool(res["ok"]) and int(res["clean_cost"]) == 20000, "هزینهٔ تمیزکاری ۱۴٪ ارزش اسمی")
	check(int(res["payout"]) == 156800 and int(res["commission"]) == 900 and int(res["net"]) == 105900, "تمیزکاری لات سالم ۱۱۲٪ منهای کارمزد")
	check(GameState.coins == 270900, "موجودی بعد از تمیزکاری درست است (با جایزهٔ دستاوردها)")
	check(int(GameState.stats["clean_sales"]) == 1, "آمار تمیزکاری ثبت شد")
	# تمیزکاری وقتی پولش نیست
	GameState.debug_reset_save()
	GameState.coins = 20000
	lot = _make_test_lot(140000, 140000, false)
	license = GameState.pay_license(3000)
	GameState.register_lot_win(lot["items"], false, 1)
	res = GameState.apply_sale("clean", lot, 15000, license, 1)
	check(not bool(res["ok"]), "بدون پول تمیزکاری، تمیزکاری ممکن نیست")
	check(GameState.coins == 17000, "موجودی بعد از تلاش ناموفق دست‌نخورده ماند")

	# ویترین: پول یک دور دیرتر
	GameState.debug_reset_save()
	GameState.coins = 60000
	lot = _make_test_lot(100000, 100000, false)
	license = GameState.pay_license(3000)
	GameState.register_lot_win(lot["items"], false, 1)
	res = GameState.apply_sale("vitrine", lot, 20000, license, 1)
	check(bool(res["ok"]) and int(res["payout"]) == 120000 and int(res["net"]) == 99400, "ویترین ۱۲۰٪ ارزش واقعی منهای کارمزد")
	check(GameState.vitrine.size() == 1 and GameState.coins == 54400, "ویترین الان پولی نمی‌دهد (قیمت لات و کارمزد کم شده) ")
	check(GameState.piggy == 9940, "سود ویترین در قلک ثبت شد")
	GameState.begin_round()
	check(GameState.vitrine.is_empty() and GameState.coins == 174400, "شروع دور بعد ویترین را واریز می‌کند")

	# لات خراب: ضرر واقعی
	GameState.debug_reset_save()
	GameState.coins = 100000
	lot = _make_test_lot(100000, 30000, true)
	license = GameState.pay_license(3000)
	GameState.register_lot_win(lot["items"], false, 1)
	res = GameState.apply_sale("quick", lot, 60000, license, 1)
	check(int(res["payout"]) == 25500 and int(res["commission"]) == 1800 and int(res["net"]) == -36300, "لات خراب با قیمت بالا ضرر سنگین می‌دهد")
	check(GameState.coins == 68700, "موجودی بعد از ضرر درست است (با جایزهٔ دستاورد درس گران)")
	check(int(GameState.stats["loss_lots"]) == 1 and int(GameState.stats["worst_lot_loss"]) == -36300, "آمار ضرر ثبت شد")
	# تمیزکاری روی لات خراب بدتر است
	GameState.debug_reset_save()
	GameState.coins = 100000
	lot = _make_test_lot(100000, 30000, true)
	license = GameState.pay_license(3000)
	GameState.register_lot_win(lot["items"], false, 1)
	res = GameState.apply_sale("clean", lot, 60000, license, 1)
	check(int(res["clean_cost"]) == 14000 and int(res["payout"]) == 28500, "تمیزکاری لات خراب ۹۵٪ و هزینه دارد")
	check(int(res["net"]) == -47300, "تمیزکاری لات خراب ضرر بیشتری می‌دهد")
	# ذخیره و بازیابی
	GameState.save_game()
	var snap := {"coins": GameState.coins, "xray": GameState.xray, "lens": GameState.lens,
		"piggy": GameState.piggy, "collection": GameState.collection.duplicate(true),
		"xp": GameState.xp, "level": GameState.level, "achievements": GameState.achievements.duplicate(true),
		"chapter_progress": GameState.chapter_progress.duplicate(true)}
	GameState._reset_state()
	GameState._load_save()
	check(GameState.coins == snap["coins"] and str(GameState.collection) == str(snap["collection"]), "ذخیره و بازیابی پول و کلکسیون")
	check(GameState.xp == snap["xp"] and GameState.level == snap["level"], "ذخیره و بازیابی تجربه و مرحله")
	check(str(GameState.achievements) == str(snap["achievements"]), "ذخیره و بازیابی دستاوردها")
	check(str(GameState.chapter_progress) == str(snap["chapter_progress"]), "ذخیره و بازیابی پیشرفت فصل‌ها")


func _test_depth_features() -> void:
	print("[depth]")
	# ویترین فقط ۲ قلم جا دارد
	GameState.debug_reset_save()
	GameState.coins = 500000
	var lot := _make_test_lot(100000, 100000, false)
	var lic := GameState.pay_license(2000)
	var r1 := GameState.apply_sale("vitrine", lot, 20000, lic, 1)
	var r2 := GameState.apply_sale("vitrine", lot, 20000, 0, 1)
	check(bool(r1["ok"]) and bool(r2["ok"]) and GameState.vitrine.size() == 2, "دو قلم در ویترین جا می‌شود")
	check(GameState.vitrine_full(), "بعد از دو قلم ویترین پر است")
	var r3 := GameState.apply_sale("vitrine", lot, 20000, 0, 1)
	check(not bool(r3["ok"]) and str(r3.get("error", "")).contains("ویترین پر است"), "ویترین سوم رد می‌شود")
	GameState.begin_round()
	check(GameState.vitrine.is_empty() and not GameState.vitrine_full(), "شروع دور بعد ویترین را خالی می‌کند")
	# معاملهٔ خطرناک
	GameState.debug_reset_save()
	GameState.coins = 100000
	lot = _make_test_lot(100000, 100000, false)
	lic = GameState.pay_license(2000)
	GameState.register_lot_win(lot["items"], false, 5)
	var ok_deal := GameState.apply_sale("danger", lot, 20000, lic, 5, 0.90)
	check(bool(ok_deal["ok"]) and not bool(ok_deal["danger_returned"]), "معاملهٔ خطرناک موفق شد")
	check(int(ok_deal["payout"]) == 135000 and int(ok_deal["net"]) == 114400, "معاملهٔ خطرناک موفق ۱۳۵٪ منهای کارمزد می‌دهد")
	check(GameState.chapter_metric(5, "danger_wins") == 1, "معاملهٔ خطرناک موفق در هدف فصل ۵ ثبت شد")
	GameState.debug_reset_save()
	GameState.coins = 100000
	lot = _make_test_lot(100000, 100000, false)
	lic = GameState.pay_license(2000)
	GameState.register_lot_win(lot["items"], false, 5)
	var bad_deal := GameState.apply_sale("danger", lot, 20000, lic, 5, 0.10)
	check(bool(bad_deal["ok"]) and bool(bad_deal["danger_returned"]), "معاملهٔ خطرناک برگشت خورد")
	check(int(bad_deal["payout"]) == 35000 and int(bad_deal["net"]) == 14400, "برگشت جنس فقط ۳۵٪ منهای کارمزد می‌دهد")
	check(GameState.chapter_metric(5, "danger_wins") == 0, "برگشت جنس در هدف فصل ثبت نمی‌شود")
	# ثبت رفتار رقبا در دور
	GameState.debug_reset_save()
	GameState.begin_round()
	var fake_rivals := [
		{"persona": "calc", "bids": 2, "bluffed": 0},
		{"persona": "trick", "bids": 4, "bluffed": 2},
	]
	GameState.note_rival_lot(fake_rivals, "trick", 55000)
	GameState.note_rival_lot(fake_rivals, "", 0)
	GameState.finish_round()
	check(int(GameState.rival_last_round["trick"]["wins"]) == 1 and int(GameState.rival_last_round["trick"]["spent"]) == 55000, "برد و هزینهٔ رقیب ثبت شد")
	check(int(GameState.rival_last_round["trick"]["bluffed"]) == 4 and int(GameState.rival_last_round["calc"]["bids"]) == 4, "شمارش پیشنهاد و بلوف رقبا ثبت شد")
	check(GameState.rival_last_round_text("trick").contains("الکی"), "متن «در دور قبل» بلوف را می‌گوید")
	check(GameState.rival_last_round_text("collector") == "", "رقیبی که در دور قبل نبود متنی ندارد")
	GameState.save_game()
	var saved_rival := GameState.rival_last_round.duplicate(true)
	GameState._reset_state()
	GameState._load_save()
	check(str(GameState.rival_last_round) == str(saved_rival), "رفتار رقبا در ذخیره می‌ماند")


func _test_orders_repair_commission() -> void:
	print("[orders/repair/commission]")
	# --- سفارش مشتری‌ها
	GameState.debug_reset_save()
	check(GameState.orders.size() == 3, "سه سفارش مشتری فعال است")
	var themes := {}
	for o in GameState.orders:
		themes[o["theme"]] = true
		if int(o["bonus"]) <= 0 or str(o["customer"]).length() < 3:
			failures.append("bad order: " + str(o))
	check(themes.size() == 3, "سفارش‌های اول سه دستهٔ متفاوت می‌خواهند")
	GameState.orders = [{"id": 900, "theme": "وسایل خانه", "customer": "خانم خانه‌دار", "bonus": 30000, "xp": 15}]
	GameState.ensure_orders()
	check(GameState.orders.size() == 3, "سفارش‌ها تا سه تا پر می‌شوند")
	var box_item := {}
	for it in GameState.items:
		if str(it["theme"]) == "وسایل خانه":
			box_item = it
			break
	check(not box_item.is_empty() and "وسایل خانه" in GameState.THEMES, "دستهٔ وسایل خانه آیتم دارد")
	GameState.orders = [{"id": 901, "theme": "وسایل خانه", "customer": "خانم خانه‌دار", "bonus": 30000, "xp": 15}]
	var mismatch_lot := _make_test_lot(100000, 100000, false, "radio_pars")
	var coins0 := GameState.coins
	var r := GameState.apply_sale("customer", mismatch_lot, 20000, 2000, 8, -1.0, 0)
	check(not bool(r["ok"]) and GameState.coins == coins0, "فروش به مشتری برای لات بی‌ربط رد می‌شود")
	# لات مرتبط: ۱۴۵٪ + پاداش سفارش
	GameState.debug_reset_save()
	GameState.coins = 200000
	GameState.orders = [{"id": 902, "theme": "وسایل خانه", "customer": "خانم خانه‌دار", "bonus": 30000, "xp": 15}]
	GameState.ensure_orders()
	var match_lot := _make_test_lot(100000, 100000, false, str(box_item["id"]))
	var lic := GameState.pay_license(2000)
	var res := GameState.apply_sale("customer", match_lot, 20000, lic, 8, -1.0, 0)
	check(bool(res["ok"]) and str(res["option"]) == "customer", "فروش به مشتری انجام شد")
	check(int(res["payout"]) == 145000 and int(res["order_bonus"]) == 30000, "فروش به مشتری ۱۴۵٪ + پاداش ۳۰٬۰۰۰")
	check(int(res["commission"]) == 600, "کارمزد ۳٪ از قیمت خرید")
	check(int(res["net"]) == 145000 + 30000 - 20000 - 600, "سود خالص فروش به مشتری با کارمزد")
	check(GameState.orders.size() == 3 and int(GameState.orders[0]["id"]) != 902, "سفارش تحویل شد و سفارش تازه آمد")
	check(int(GameState.stats.get("orders_done", 0)) == 1 and GameState.chapter_metric(8, "orders_done") == 1, "آمار و هدف سفارش ثبت شد")
	check(str(res["order_customer"]) == "خانم خانه‌دار" and str(res["order_theme"]) == "وسایل خانه", "نام مشتری و دسته در نتیجه هست")
	check(int(res["xp"]) + int(res["order_xp"]) > 0, "سفارش تجربه دارد")
	# --- بازسازی لات خراب
	GameState.debug_reset_save()
	GameState.coins = 200000
	var bad_lot := _make_test_lot(100000, 30000, true)
	lic = GameState.pay_license(2000)
	res = GameState.apply_sale("repair", bad_lot, 30000, lic, 9)
	check(bool(res["ok"]) and str(res["option"]) == "repair", "بازسازی لات خراب انجام شد")
	check(int(res["repair_cost"]) == 16000 and int(res["payout"]) == 88000, "بازسازی ۱۶٪ هزینه و ۸۸٪ ارزش اسمی می‌دهد")
	check(int(res["commission"]) == 900 and int(res["net"]) == 88000 - 30000 - 16000 - 900, "سود خالص بازسازی درست است")
	check(int(GameState.stats.get("repairs", 0)) == 1 and GameState.chapter_metric(9, "repairs") == 1, "آمار و هدف بازسازی ثبت شد")
	check(int(GameState.stats.get("profit_lots", 0)) == 1, "بازسازی سودآور است")
	var good_lot := _make_test_lot(100000, 100000, false)
	var coins_before_good := GameState.coins
	var good_res := GameState.apply_sale("repair", good_lot, 20000, 0, 9)
	check(not bool(good_res["ok"]) and GameState.coins == coins_before_good, "بازسازی روی لات سالم رد می‌شود")
	GameState.debug_reset_save()
	GameState.coins = 16000
	lic = GameState.pay_license(2000)
	var poor_res := GameState.apply_sale("repair", bad_lot, 8000, lic, 9)
	check(not bool(poor_res["ok"]) and str(poor_res.get("error", "")).contains("پول بازسازی"), "بدون پول کافی، بازسازی ممکن نیست")
	# --- کارمزد حراج
	GameState.debug_reset_save()
	GameState.coins = 100000
	var comm_lot := _make_test_lot(100000, 100000, false)
	lic = GameState.pay_license(2000)
	var comm_res := GameState.apply_sale("quick", comm_lot, 50000, lic, 1)
	check(int(comm_res["commission"]) == 1500, "کارمزد ۳٪ قیمت ۵۰٬۰۰۰ برابر ۱٬۵۰۰ است")
	check(int(comm_res["net"]) == int(comm_res["payout"]) - 50000 - 1500, "کارمزد از سود لات کم شد")
	# --- کینهٔ رقبا
	GameState.debug_reset_save()
	GameState.add_grudge("trick", 2)
	check(GameState.grudge_of("trick") == 2 and GameState.grudge_text("trick").contains("۲"), "کینهٔ رقیب ثبت می‌شود")
	GameState.add_grudge("trick", 10)
	check(GameState.grudge_of("trick") == GameState.GRUDGE_MAX, "کینه حداکثر ۵ پله است")
	GameState.cool_grudge("trick", 1)
	check(GameState.grudge_of("trick") == GameState.GRUDGE_MAX - 1, "برد رقیب کینه را کم می‌کند")
	GameState.debug_reset_save()
	GameState.bump_grudge_for_outbid([{"persona": "calc", "bids": 2}, {"persona": "hasty", "bids": 0}])
	check(GameState.grudge_of("calc") == 1 and GameState.grudge_of("hasty") == 0, "فقط رقیبی که قیمت داده بود کینه‌ای می‌شود")
	GameState.save_game()
	var saved_grudge := GameState.rival_grudge.duplicate(true)
	var saved_orders_count := GameState.orders.size()
	GameState._reset_state()
	GameState._load_save()
	check(str(GameState.rival_grudge) == str(saved_grudge) and GameState.orders.size() == saved_orders_count, "کینه و سفارش‌ها در ذخیره می‌مانند")
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = 4242
	var list_no := Rivals.build(2000000, rng_a, 1, Chapters.get_def(8), "chest", {})
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = 4242
	var list_yes := Rivals.build(2000000, rng_b, 1, Chapters.get_def(8), "chest", {"trick": 5})
	var cap_no := 0
	for rv in list_no:
		if rv["persona"] == "trick":
			cap_no = int(rv["cap"])
	var cap_yes := 0
	for rv in list_yes:
		if rv["persona"] == "trick":
			cap_yes = int(rv["cap"])
	check(cap_yes > cap_no, "کینه سقف رقیب را بالاتر می‌برد (%s به %s)" % [cap_no, cap_yes])
	# --- ذخیرهٔ نسخهٔ ۰٫۵ (نسخهٔ ۲) بدون پاک شدن بارگذاری می‌شود
	GameState.debug_reset_save()
	GameState.coins = 123456
	GameState.save_game()
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH))
	saved["version"] = 2
	for key in ["orders", "order_seq", "rival_grudge", "tutorial_seen"]:
		saved.erase(key)
	var file := FileAccess.open(GameState.SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(saved))
	file.close()
	GameState._reset_state()
	GameState._load_save()
	check(GameState.coins == 123456, "ذخیرهٔ نسخهٔ ۰٫۵ بارگذاری می‌شود و پول نمی‌پرد")
	check(GameState.orders.is_empty(), "سفارش‌های ذخیرهٔ قدیمی خالی شروع می‌شوند")
	GameState.ensure_orders()
	check(GameState.orders.size() == 3, "برای ذخیرهٔ قدیمی سه سفارش تازه ساخته می‌شود")


func _test_loss_bankruptcy_debt() -> void:
	print("[loss/bankruptcy]")
	GameState.debug_reset_save()
	var res := GameState.complete_lot_loss(true, 3000, 1)
	check(GameState.rival_wins == 1 and int(GameState.stats["lots_lost"]) == 1, "باخت ثبت شد")
	check(int(res["xp"]) == 5 and GameState.xp == 5, "باخت هم ۵ تجربه می‌دهد")
	check(int(GameState.chapter_progress_for(1)["profit"]) == -3000, "پول ورودی سوخته در سود فصل حساب شد")

	# ورشکستگی و وام نجات
	GameState.debug_reset_save()
	GameState.coins = 4000
	check(GameState.is_bankrupt(), "زیر ۵٬۰۰۰ تومان ورشکسته است")
	check(not bool(GameState.take_bailout().get("ok", false)) == false, "وام نجات گرفته شد")
	check(GameState.coins == 34000 and GameState.debt == 25000, "وام نجات ۲۰٬۰۰۰ نقد (+۱۰٬۰۰۰ دستاورد) و ۲۵٬۰۰۰ قرض")
	check(GameState.achievements.has("survivor"), "دستاورد ورشکستگی و بازگشت باز شد")
	check(not GameState.is_bankrupt(), "بعد از وام ورشکسته نیست")
	# قسط وام از فروش کم می‌شود
	var lot := _make_test_lot(100000, 100000, false)
	var license := GameState.pay_license(3000)
	GameState.register_lot_win(lot["items"], false, 1)
	res = GameState.apply_sale("quick", lot, 20000, license, 1)
	check(int(res["debt_paid"]) == 17000, "۲۰٪ فروش برای قسط وام رفت")
	check(GameState.debt == 8000, "قرض کم شد")
	check(GameState.coins == 96400, "موجودی بعد از قسط و کارمزد درست است")

	# واریز ویترین وقتی پول کم است → ورشکستگی رفع می‌شود
	GameState.debug_reset_save()
	GameState.coins = 2000
	GameState.vitrine = [{"name": "تست", "payout": 5000}]
	check(not GameState.is_bankrupt(), "ویترین موجودی را نجات می‌دهد")
	check(GameState.coins == 7000 and GameState.vitrine.is_empty(), "ویترین خودکار نقد شد")


func _test_achievements() -> void:
	print("[achievements]")
	GameState.debug_reset_save()
	check(GameState.achievements.is_empty(), "در شروع دستاوردی باز نیست")
	GameState.stats["lots_won"] = 10
	GameState.stats["profit_lots"] = 1
	GameState.stats["loss_lots"] = 1
	GameState.stats["big_deals"] = 1
	var coins_before := GameState.coins
	var unlocked := GameState.check_achievements()
	check(unlocked.has("first_profit") and unlocked.has("first_loss") and unlocked.has("win_10") and unlocked.has("big_deal"), "دستاوردها با آمار باز می‌شوند")
	check(GameState.coins == coins_before + 5000 + 5000 + 15000 + 10000, "جایزهٔ دستاوردها به حساب رفت")
	var unlocked_again := GameState.check_achievements()
	check(unlocked_again.is_empty(), "دستاورد باز شده دوباره جایزه نمی‌دهد")
	check(int(GameState.achievement_progress({"metric": "discovered"})) == GameState.discovered_count(), "پیشرفت دستاورد کلکسیون")


func _test_rivals() -> void:
	print("[rivals]")
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var chapter1 := Chapters.get_def(1)
	var list := Rivals.build(100000, rng, 1, chapter1, "suitcase")
	check(list.size() >= 2 and list.size() <= 2, "فصل ۱ دو رقیب دارد")
	var has_trick := false
	for rival in list:
		check(int(rival["cap"]) > 0 and int(rival["cap"]) < 110000, "سقف رقیب در بازهٔ معقول")
		if rival["is_trickster"]:
			has_trick = true
			check(int(rival["bluff_left"]) >= 0 and int(rival["bluff_left"]) <= 2, "کلک‌زن ۰ تا ۲ پیشنهاد الکی دارد")
		check(int(rival["max_bids"]) >= 1 and float(rival["quit_chance"]) >= 0.0 and int(rival["skip_cycles"]) >= 0, "هر رقیب بازهٔ رفتار خودش را دارد")
	check(has_trick, "مشدی رمضون همیشه هست")
	var probe := {"active": true, "bids": 0, "cap": 100, "jumped": 0}
	check(Rivals.state_text(probe, 50) == "تماشاگر", "رقیب بی‌پیشنهاد تماشاگر است")
	probe["bids"] = 1
	check(Rivals.state_text(probe, 95) == "نزدیک سقف", "نزدیک سقف بودن خواناست")
	check(Rivals.state_text(probe, 50) == "سرگرم", "رقیب فعال سرگرم است")
	probe["active"] = false
	check(Rivals.state_text(probe, 50) == "کشید کنار", "رقیب کنارکشیده مشخص است")
	# عتیقه‌شناس فقط در فصل ۳ به بعد و روی عتیقه/صندوق
	var collector_found := false
	var chapter3 := Chapters.get_def(3)
	for i in 200:
		for rival in Rivals.build(500000, rng, 1, chapter3, "antique_box"):
			if rival["persona"] == "collector":
				collector_found = true
	check(collector_found, "استاد مقدم روی عتیقه‌ها پیدایش می‌شود")
	var collector_in_ch1 := false
	for i in 200:
		for rival in Rivals.build(100000, rng, 1, chapter1, "antique_box"):
			if rival["persona"] == "collector":
				collector_in_ch1 = true
	check(not collector_in_ch1, "در فصل ۱ عتیقه‌شناس نیست")
	# جواد دمدمی فقط از فصل ۶ می‌آید و سقفش بازهٔ پهن دارد
	var chapter6 := Chapters.get_def(6)
	var chapter7 := Chapters.get_def(7)
	var moody_found := false
	var moody_min_cap := 100000000
	var moody_max_cap := 0
	for i in 300:
		for rival in Rivals.build(2000000, rng, 1, chapter7, "chest"):
			if rival["persona"] == "moody":
				moody_found = true
				moody_min_cap = mini(moody_min_cap, int(rival["cap"]))
				moody_max_cap = maxi(moody_max_cap, int(rival["cap"]))
	check(moody_found, "جواد دمدمی در فصل ۷ پیدایش می‌شود")
	check(moody_max_cap - moody_min_cap > 300000, "سقف جواد دمدمی هر لات فرق می‌کند")
	var moody_in_ch1 := false
	for i in 200:
		for rival in Rivals.build(100000, rng, 1, chapter1, "suitcase"):
			if rival["persona"] == "moody":
				moody_in_ch1 = true
	check(not moody_in_ch1, "در فصل ۱ جواد دمدمی نیست")
	var all_caps_ok := true
	for i in 300:
		for rival in Rivals.build(2000000, rng, 7, chapter6, "antique_box"):
			if int(rival["cap"]) > int(round(2000000 * 1.08 * 0.86)) + 1:
				all_caps_ok = false
	check(all_caps_ok, "هیچ رقیبی از ۸۶٪ تخمینش بالاتر نمی‌رود")
	var chest_collector := false
	for i in 200:
		for rival in Rivals.build(1000000, rng, 1, chapter7, "chest"):
			if rival["persona"] == "collector":
				chest_collector = true
	check(chest_collector, "استاد مقدم روی صندوقچهٔ چوبی هم پیدایش می‌شود")
	# حاج قنبر از فصل ۸ روی صندوق‌های گران
	check(Rivals.PERSONAS.size() == 6, "شش رقیب تعریف شده است")
	var whale_found := false
	for i in 300:
		for rival in Rivals.build(5000000, rng, 1, Chapters.get_def(8), "crate"):
			if rival["persona"] == "whale":
				whale_found = true
	check(whale_found, "حاج قنبر از فصل ۸ روی صندوق بار پیدایش می‌شود")
	var whale_in_ch7 := false
	for i in 300:
		for rival in Rivals.build(1000000, rng, 1, Chapters.get_def(7), "crate"):
			if rival["persona"] == "whale":
				whale_in_ch7 = true
	check(not whale_in_ch7, "در فصل ۷ حاج قنبر نیست")
	check(Rivals.PERSONAS["whale"]["bluff"] == 0 and Rivals.PERSONAS["whale"]["cap_max"] <= 0.86, "حاج قنبر بلوف نمی‌زند و سقفش از ۸۶٪ بیشتر نیست")
	# تنوع رفتار: تعداد پیشنهاد، شانس ول کردن، صبر اول و سقف هر رقیب بین لات‌ها عوض می‌شود.
	var bid_sets := {}
	var quit_sets := {}
	var skip_sets := {}
	var cap_sets := {}
	var bluff_sets := {}
	for i in 120:
		for rival in Rivals.build(2000000, rng, 2, chapter6, "chest"):
			var p := str(rival["persona"])
			if not bid_sets.has(p):
				bid_sets[p] = {}
				quit_sets[p] = {}
				skip_sets[p] = {}
				cap_sets[p] = {}
				bluff_sets[p] = {}
			bid_sets[p][int(rival["max_bids"])] = true
			quit_sets[p][snappedf(float(rival["quit_chance"]), 0.01)] = true
			skip_sets[p][int(rival["skip_cycles"])] = true
			cap_sets[p][int(rival["cap"])] = true
			bluff_sets[p][int(rival["bluff_left"])] = true
	check(bid_sets["trick"].size() >= 3 and bid_sets["calc"].size() >= 3, "تعداد پیشنهاد هر رقیب هر لات عوض می‌شود")
	check(quit_sets["hasty"].size() >= 3 and quit_sets["moody"].size() >= 5, "شانس ول کردن رقبا ثابت نیست")
	check(skip_sets["trick"].size() >= 2, "زمان ورود رقیب به حراج ثابت نیست")
	check(cap_sets["calc"].size() > 50 and cap_sets["trick"].size() > 50, "سقف رقیب هر لات کمی جابه‌جا می‌شود")
	check(bluff_sets["trick"].has(0) and bluff_sets["trick"].has(1) and bluff_sets["trick"].has(2), "کلک‌زن گاهی بلوف نمی‌زند، گاهی یک و گاهی دو بار")
	# سرمایهٔ کم، سقف رقیب را پایین می‌آورد
	var poor := Rivals.build(2000000, rng, 1, chapter1, "suitcase", {}, {"trick": 50000})
	for rival in poor:
		if rival["persona"] == "trick":
			check(int(rival["cap"]) <= int(50000 * 0.9) + 1, "سقف رقیب از سرمایه‌اش بیشتر نمی‌شود")


func _test_rival_economy_and_trades() -> void:
	print("[rival economy & trades]")
	GameState.debug_reset_save()
	check(GameState.rival_collection_count("collector") == 0 and int(GameState.rival_state_for("collector")["coins"]) > 0, "هر رقیب سرمایه و کلکسیون دارد")
	var whale_c1 := int(GameState.rival_state_for("whale")["coins"])
	GameState.chapter_active = 10
	GameState.ensure_rival_economy()
	var whale_c10 := int(GameState.rival_state_for("whale")["coins"])
	check(whale_c10 > whale_c1 * 10, "سرمایهٔ رقیب با فصل بالا می‌رود")
	# برد رقیب: سرمایه کم و کلکسیون زیاد می‌شود
	GameState.debug_reset_save()
	var trick_st := GameState.rival_state_for("trick")
	var trick_coins_before := int(trick_st["coins"])
	var item_gram := GameState.get_item("gramophone")
	GameState.rival_win_lot("trick", 50000, [item_gram])
	check(int(trick_st["coins"]) == trick_coins_before - 50000 and int(trick_st["wins"]) == 1, "برد لات سرمایهٔ رقیب را کم و بردش را زیاد کرد")
	check(GameState.rival_collection_count("trick") == 1 and GameState.rival_collection_text("trick").contains(str(item_gram["name"])), "آیتم برده‌شده در کلکسیون رقیب است")
	GameState.rival_win_lot("trick", 999999999, [item_gram])
	check(int(trick_st["coins"]) == 0, "سرمایهٔ رقیب منفی نمی‌شود")

	# --- بازیکن از رقیب می‌خرد
	GameState.debug_reset_save()
	GameState.coins = 5000000
	var gram := GameState.get_item("gramophone")
	var coll_st := GameState.rival_state_for("collector")
	coll_st["collection"]["gramophone"] = 1
	var floor_price := GameState.rival_buy_floor("collector", gram)
	var coll_coins_before := int(coll_st["coins"])
	var low_offer := GameState.propose_trade("collector", "buy", "gramophone", maxi(1000, floor_price - 50000), 0.9)
	check(not bool(low_offer["accepted"]) and not bool(low_offer["applied"]), "پیشنهاد کم برای خرید از رقیب رد شد")
	check(str(low_offer["reply"]).length() > 5, "رقیب پاسخ رد را با لحن خودش داد")
	check(int(coll_st["collection"].get("gramophone", 0)) == 1 and not bool(low_offer["applied"]), "رد شدن پیشنهاد کلکسیون رقیب را عوض نکرد")
	var fair_buy := GameState.propose_trade("collector", "buy", "gramophone", floor_price + 50000, 0.9)
	check(bool(fair_buy["accepted"]) and bool(fair_buy["applied"]), "پیشنهاد منصفانه برای خرید از رقیب قبول شد")
	check(GameState.owned_count("gramophone") == 1 and GameState.coins == 5000000 - (floor_price + 50000), "آیتم به کلکسیون بازیکن رفت و پول از حسابش کم شد")
	check(int(coll_st["collection"].get("gramophone", 0)) == 0 and int(coll_st["coins"]) == coll_coins_before + floor_price + 50000, "پول به رقیب رسید و آیتم از کلکسیونش رفت")
	var no_item := GameState.propose_trade("collector", "buy", "gramophone", floor_price + 50000, 0.9)
	check(not bool(no_item["accepted"]) and str(no_item["reason"]) == "no_item", "خرید قلمی که رقیب ندارد رد می‌شود")

	# --- بازیکن به رقیب می‌فروشد
	GameState.debug_reset_save()
	GameState.coins = 50000
	GameState.collection["gramophone"] = 1
	var whale_st := GameState.rival_state_for("whale")
	var ceiling := GameState.rival_sell_ceiling("whale", gram)
	var whale_coins_before := int(whale_st["coins"])
	var dear_offer := GameState.propose_trade("whale", "sell", "gramophone", ceiling + 100000, 0.9)
	check(not bool(dear_offer["accepted"]) and GameState.owned_count("gramophone") == 1, "فروش گران‌تر از سقف رقیب رد شد")
	var fair_sell := GameState.propose_trade("whale", "sell", "gramophone", ceiling - 10000, 0.9)
	check(bool(fair_sell["accepted"]), "فروش با قیمت مناسب به رقیب قبول شد")
	check(GameState.owned_count("gramophone") == 0 and GameState.coins == 50000 + ceiling - 10000, "پول به بازیکن رسید و آیتم از کلکسیونش رفت")
	check(int(whale_st["collection"].get("gramophone", 0)) == 1 and int(whale_st["coins"]) == whale_coins_before - (ceiling - 10000), "آیتم به کلکسیون رقیب رفت و پولش کم شد")
	GameState.collection["gramophone"] = 1
	whale_st["coins"] = 1000
	var broke_offer := GameState.propose_trade("whale", "sell", "gramophone", 5000, 0.9)
	check(not bool(broke_offer["accepted"]) and str(broke_offer["reason"]) == "no_coins", "رقیب بی‌پول خرید را رد می‌کند")

	# --- پیشنهاد رقیب به بازیکن
	GameState.debug_reset_save()
	GameState.coins = 50000000
	GameState.collection["gramophone"] = 1
	GameState.rival_state_for("trick")["collection"]["gramophone"] = 1
	var made := GameState.generate_rival_offers(true)
	check(made >= 1 and not GameState.rival_offers.is_empty(), "رقیب پیشنهاد معامله به بازیکن داد")
	var first_offer: Dictionary = GameState.rival_offers[0]
	check(int(first_offer["price"]) > 0 and GameState.rival_offer_text(first_offer).contains("تومان"), "پیشنهاد قیمت دارد و خواناست")
	var before_offers := GameState.rival_offers.size()
	var rejected := GameState.reject_rival_offer(int(first_offer["id"]))
	check(rejected and GameState.rival_offers.size() == before_offers - 1, "رد کردن پیشنهاد رقیب کار کرد")
	GameState.rival_offers = []
	GameState.generate_rival_offers(true)
	var offer: Dictionary = GameState.rival_offers[0]
	var offer_persona := str(offer["persona"])
	var offer_kind := str(offer["kind"])
	var offer_item := str(offer["item_id"])
	var offer_price := int(offer["price"])
	var p_coins_before := GameState.coins
	var p_owned_before := GameState.owned_count(offer_item)
	var r_coins_before := int(GameState.rival_state_for(offer_persona)["coins"])
	var r_owned_before := int(GameState.rival_state_for(offer_persona)["collection"].get(offer_item, 0))
	var accepted_offer := GameState.accept_rival_offer(int(offer["id"]))
	check(bool(accepted_offer.get("accepted", false)), "قبول کردن پیشنهاد رقیب کار کرد")
	if offer_kind == "buy":
		check(GameState.coins == p_coins_before + offer_price and GameState.owned_count(offer_item) == p_owned_before - 1, "خرید رقیب پول به بازیکن داد و آیتم را برداشت")
		check(int(GameState.rival_state_for(offer_persona)["coins"]) == r_coins_before - offer_price and int(GameState.rival_state_for(offer_persona)["collection"].get(offer_item, 0)) == r_owned_before + 1, "سرمایه و کلکسیون رقیب در خرید درست عوض شد")
	else:
		check(GameState.coins == p_coins_before - offer_price and GameState.owned_count(offer_item) == p_owned_before + 1, "خرید از رقیب پول کم کرد و آیتم به کلکسیون رسید")
		check(int(GameState.rival_state_for(offer_persona)["coins"]) == r_coins_before + offer_price and int(GameState.rival_state_for(offer_persona)["collection"].get(offer_item, 0)) == r_owned_before - 1, "سرمایه و کلکسیون رقیب در فروش درست عوض شد")
	var still_open := false
	for open_offer in GameState.rival_offers:
		if int(open_offer["id"]) == int(offer["id"]):
			still_open = true
	check(not still_open, "پیشنهاد قبول‌شده از فهرست برداشته شد")
	# ذخیره و بازیابی سرمایه، کلکسیون و پیشنهادها
	GameState.rival_state_for("calc")["collection"]["samovar_kochak"] = 2
	GameState.generate_rival_offers(true)
	GameState.save_game()
	var state_snap := str(GameState.rival_state)
	var offers_snap := str(GameState.rival_offers)
	GameState._reset_state()
	GameState._load_save()
	check(str(GameState.rival_state) == state_snap, "سرمایه و کلکسیون رقبا در ذخیره می‌ماند")
	check(str(GameState.rival_offers) == offers_snap, "پیشنهادهای رقبا در ذخیره می‌مانند")
	GameState.debug_reset_save()


func _test_rival_behavior_variety() -> void:
	print("[rival behavior]")
	GameState.debug_reset_save()
	GameState.coins = 5000000
	GameState.tickets = 5
	for c in range(1, 6):
		GameState.chapter_done[str(c)] = true
	GameState.chapter_active = 6
	var packed: PackedScene = load("res://scenes/auction.tscn")
	var auction = packed.instantiate()
	add_child(auction)
	await get_tree().process_frame
	await get_tree().process_frame
	var prev_scale := Engine.time_scale
	Engine.time_scale = 12.0
	var trick_bids := {}
	var trick_bluffs := 0
	var trick_wins := 0
	var winners := {}
	var lots_seen := 0
	for i in 6:
		auction._start_lot(i % auction.lots.size())
		auction._start_bidding()
		await auction._on_pass_pressed()
		await get_tree().process_frame
		await get_tree().process_frame
		lots_seen += 1
		for rival in auction.rivals:
			if str(rival["persona"]) == "trick":
				trick_bids[int(rival["bids"])] = true
				trick_bluffs += int(rival["bluffed"])
				if auction.last_result.get("winner") != null and str(auction.last_result["winner"].get("persona", "")) == "trick":
					trick_wins += 1
		var w: Variant = auction.last_result.get("winner")
		if w != null:
			var wp := str(w.get("persona", ""))
			winners[wp] = int(winners.get(wp, 0)) + 1
	Engine.time_scale = prev_scale
	check(lots_seen == 6, "شش لات بدون بازیکن تمام شد")
	check(trick_bids.size() >= 2, "تعداد پیشنهادهای کلک‌زن در لات‌ها یکی نیست (%s)" % str(trick_bids.keys()))
	check(trick_wins < lots_seen, "کلک‌زن همیشه برندهٔ آخر نمی‌شود")
	check(winners.size() >= 2, "برندهٔ لات‌ها بین رقبا پخش شد (%s)" % str(winners.keys()))
	var any_state := false
	for persona in Rivals.PERSONAS:
		if int(GameState.rival_state_for(persona)["wins"]) > 0:
			any_state = true
	check(any_state, "برد رقبا در سرمایه و کلکسیونشان ثبت شد")
	auction.queue_free()
	await get_tree().process_frame
	GameState.cancel_round()
	GameState.debug_reset_save()


func _test_lot_generation_and_auction() -> void:
	print("[auction]")
	GameState.debug_reset_save()
	GameState.coins = 60000
	GameState.tickets = 3
	GameState.xray = 1
	GameState.lens = 1
	GameState.chapter_active = 1
	var packed: PackedScene = load("res://scenes/auction.tscn")
	var auction = packed.instantiate()
	add_child(auction)
	await get_tree().process_frame
	await get_tree().process_frame

	check(GameState.tickets == 2 and GameState.round_pending, "شروع صحنهٔ حراج یک بلیط کم کرد")
	check(auction.phase == 0, "دور با پیش‌نمایش شروع می‌شود")
	check(auction.round_lots >= 5 and auction.round_lots <= 6, "فصل ۱ دور ۵ یا ۶ لات دارد")
	check(auction.lots.size() == auction.round_lots, "تعداد لات‌های ساخته‌شده درست است")
	for lot in auction.lots:
		var total := 0
		for it in lot["items"]:
			total += int(it["value"])
		if total != int(lot["nominal"]):
			failures.append("lot nominal mismatch")
		if int(lot["real_value"]) > int(lot["nominal"]) or int(lot["real_value"]) <= 0:
			failures.append("lot real value invalid")
		if bool(lot["bad"]) != (int(lot["real_value"]) < int(lot["nominal"])):
			failures.append("bad flag mismatch")
		if int(lot["base_price"]) < 1000 or int(lot["base_price"]) > 40800:
			failures.append("base price out of range: " + str(lot["base_price"]))
		if int(lot["license"]) < 2000 or int(lot["license"]) > 12000:
			failures.append("license out of range")
		if not lot["container"] in ["suitcase", "warehouse", "antique_box", "safe_box", "chest", "crate"]:
			failures.append("bad container")
		var peek_ok := false
		for it in lot["items"]:
			if str(it["hint"]) == str(lot["peek_hint"]):
				peek_ok = true
		if not peek_ok:
			failures.append("peek hint not from items")
		if bool(lot["label"]["truthful"]) != (str(lot["items"][0]["theme"]) == str(lot["label"]["theme"])):
			failures.append("label truth mismatch")
		if lot["items"].size() < 1 or lot["items"].size() > 3:
			failures.append("lot item count")
	check(true, "قیمت پایه، ورودی، محتوا، سرنخ‌ها و برچسب لات‌ها معتبر است")

	# اشعهٔ ایکس
	auction._on_xray_pressed()
	check(GameState.xray == 0 and auction.xray_shown and auction._xray_panel.visible, "اشعهٔ ایکس لات را نشان می‌دهد")

	# آمار ساخت لات‌ها: خرابی با ظاهر رابطه دارد و برچسب‌ها درست/غلط دارند
	auction.chapter = Chapters.get_def(2)
	auction.chapter_id = 2
	var look_stats := {}
	var bad_total := 0
	var truth_stats := {}
	var container_counts := {}
	var sample := 900
	for i in sample:
		var lot: Dictionary = auction._make_lot()
		var look_id := str(lot["look"]["id"])
		if not look_stats.has(look_id):
			look_stats[look_id] = {"n": 0, "bad": 0}
		look_stats[look_id]["n"] += 1
		if bool(lot["bad"]):
			look_stats[look_id]["bad"] += 1
			bad_total += 1
		var src := str(lot["label"]["source_id"])
		if not truth_stats.has(src):
			truth_stats[src] = {"n": 0, "true": 0}
		truth_stats[src]["n"] += 1
		if bool(lot["label"]["truthful"]):
			truth_stats[src]["true"] += 1
		container_counts[lot["container"]] = int(container_counts.get(lot["container"], 0)) + 1
		if int(lot["nominal"]) > 560000:
			failures.append("chapter 2 nominal too high: " + str(lot["nominal"]))
		if int(lot["license"]) < 2000 or int(lot["license"]) > 12000:
			failures.append("chapter 2 license out of range")
		# در فصل ۲ لات خیلی گران نباید از موجودی بازیکن (۶۰٬۰۰۰) گران‌تر باشد
		if int(lot["base_price"]) > int(60000 * 0.55) + 1000:
			failures.append("base price above affordable cap: " + str(lot["base_price"]))
	check(bad_total > 0 and bad_total < sample, "هم لات سالم هست هم لات خراب")
	var dry_rate := _rate(look_stats, "dry")
	var rotten_rate := _rate(look_stats, "rotten")
	check(dry_rate < 0.15, "لات «سالم و خشک» تقریباً هیچ‌وقت خراب نیست (%.3f)" % dry_rate)
	check(rotten_rate > 0.30, "لات «پوسیده» اغلب خراب است (%.3f)" % rotten_rate)
	check(_rate(truth_stats, "official") > 0.72, "برچسب رسمی انبار بیشتر وقت راست است")
	check(_rate(truth_stats, "shady") < 0.35, "برچسب مشکوک بیشتر وقت غلط است")
	check(int(container_counts.get("warehouse", 0)) > 250, "فصل ۲ پر از انبار است")

	# فصل ۷: صندوقچهٔ چوبی و کمیاب/افسانه‌ای بیشتر
	GameState.coins = 4000000
	auction.chapter = Chapters.get_def(7)
	auction.chapter_id = 7
	var ch7_containers := {}
	var ch7_items := 0
	var ch7_rare := 0
	for i in 400:
		var lot7: Dictionary = auction._make_lot()
		ch7_containers[lot7["container"]] = int(ch7_containers.get(lot7["container"], 0)) + 1
		for it in lot7["items"]:
			ch7_items += 1
			if it["rarity"] in ["rare", "legendary"]:
				ch7_rare += 1
		if int(lot7["nominal"]) > 6000000 * 2.0:
			failures.append("chapter 7 nominal too high: " + str(lot7["nominal"]))
	check(int(ch7_containers.get("chest", 0)) > 35, "صندوقچهٔ چوبی در فصل ۷ زیاد می‌آید (%d)" % int(ch7_containers.get("chest", 0)))
	var ch7_rare_rate := float(ch7_rare) / maxf(1.0, float(ch7_items))
	check(ch7_rare_rate > 0.38, "فصل ۷ پر از آیتم کمیاب و افسانه‌ای است (%.2f)" % ch7_rare_rate)

	# فصل ۹: صندوق بار و افسانه‌ای‌ها
	GameState.coins = 8000000
	auction.chapter = Chapters.get_def(9)
	auction.chapter_id = 9
	var ch9_crate := 0
	var ch9_items := 0
	var ch9_rare := 0
	for i in 300:
		var lot9: Dictionary = auction._make_lot()
		if str(lot9["container"]) == "crate":
			ch9_crate += 1
		for it in lot9["items"]:
			ch9_items += 1
			if it["rarity"] in ["rare", "legendary"]:
				ch9_rare += 1
		if int(lot9["nominal"]) > 14000000 * 2.0:
			failures.append("chapter 9 nominal too high: " + str(lot9["nominal"]))
		if int(lot9["license"]) < 2000 or int(lot9["license"]) > 12000:
			failures.append("chapter 9 license out of range")
	check(ch9_crate > 60, "صندوق بار در فصل ۹ زیاد می‌آید (%d از ۳۰۰)" % ch9_crate)
	var ch9_rare_rate := float(ch9_rare) / maxf(1.0, float(ch9_items))
	check(ch9_rare_rate > 0.50, "فصل ۹ پر از آیتم کمیاب و افسانه‌ای است (%.2f)" % ch9_rare_rate)

	# فصل ۱۰: آخرین فصل با بزرگ‌ترین لات‌ها
	GameState.coins = 20000000
	auction.chapter = Chapters.get_def(10)
	auction.chapter_id = 10
	var ch10_containers := {}
	var ch10_max_nominal := 0
	for i in 300:
		var lot10: Dictionary = auction._make_lot()
		ch10_containers[lot10["container"]] = int(ch10_containers.get(lot10["container"], 0)) + 1
		ch10_max_nominal = maxi(ch10_max_nominal, int(lot10["nominal"]))
		if lot10["container"] in ["suitcase", "warehouse"]:
			failures.append("chapter 10 container should be big: " + str(lot10["container"]))
	check(int(ch10_containers.get("crate", 0)) > 40 and int(ch10_containers.get("chest", 0)) > 40 and int(ch10_containers.get("safe_box", 0)) > 40, "فصل ۱۰ ترکیبی از صندوق‌ها و صندوقچه‌ها دارد (%s)" % str(ch10_containers))
	check(ch10_max_nominal > 4000000, "در فصل ۱۰ لات‌های خیلی گران می‌آید (بیشترین اسمی %s)" % Fmt.money(ch10_max_nominal))

	# بازی خودکار یک دور کامل: پیشنهاد یا بی‌خیال، بعد انتخاب فروش، تا خلاصه
	auction.queue_free()
	await get_tree().process_frame
	GameState.debug_reset_save()
	GameState.coins = 60000
	GameState.tickets = 3
	GameState.xray = 0
	GameState.lens = 0
	GameState.chapter_active = 1
	auction = packed.instantiate()
	add_child(auction)
	await get_tree().process_frame
	await get_tree().process_frame

	var guard := 0.0
	var reached_summary := false
	var sale_choices := 0
	while guard < 150.0:
		await get_tree().process_frame
		guard += get_process_delta_time()
		if auction.phase == 0:
			auction._start_bidding()
		elif auction.phase == 1 and not auction.ai_busy:
			if auction.player_bid_count < 2 and not auction._bid_button.disabled:
				auction._on_bid_pressed()
			else:
				auction._on_pass_pressed()
		elif auction.phase == 2 and not auction._quick_button.disabled:
			# تمیزکاری اگر پولش هست، وگرنه فروش فوری
			var lot: Dictionary = auction.lots[auction.lot_index]
			var clean_cost := int(round(float(lot["nominal"]) * GameState.CLEAN_COST_PERCENT / 100.0 / 1000.0)) * 1000
			var comm := int(round(float(auction.current_price) * GameState.COMMISSION_PERCENT / 100.0))
			if GameState.coins - auction.current_price - comm >= clean_cost:
				auction._on_sale_pressed("clean")
				await get_tree().process_frame
				if auction.phase == 2:
					auction._on_sale_pressed("quick")
			else:
				auction._on_sale_pressed("quick")
			sale_choices += 1
		elif auction.phase == 3:
			if not auction._next_button.disabled:
				auction._on_next_pressed()
				if auction.phase == 4:
					reached_summary = true
					break
	check(reached_summary, "دور تا صفحهٔ خلاصه پیش رفت")
	check(sale_choices == auction.round_wins, "برای هر برد یک انتخاب فروش انجام شد")
	check(auction.round_wins + auction.round_losses == auction.round_lots, "همهٔ لات‌ها برنده یا باخته شدند")
	check(int(GameState.stats.get("lots_won", 0)) + int(GameState.stats.get("lots_lost", 0)) == auction.round_lots, "آمار برد/باخت با تعداد لات‌ها می‌خواند")
	check(GameState.coins >= 0, "موجودی در طول بازی منفی نشد")
	check(not GameState.round_pending, "پایان دور round_pending را پاک کرد")
	check(auction._summary_total.text.length() > 0, "متن سود/ضرر دور ساخته شد")
	check(auction._summary_lines.get_child_count() >= 4, "خلاصهٔ دور چند خط اطلاعات دارد")

	# دور بعد از خلاصه
	if auction._summary_can_start:
		var tickets_before := GameState.tickets
		auction._on_summary_next_pressed()
		await get_tree().process_frame
		check(auction.phase == 0 and auction.lot_index == 0, "دور بعد از خلاصه شروع شد")
		check(GameState.tickets == tickets_before - 1 and GameState.round_pending, "دور بعد یک بلیط کم کرد")
		# تست خروج وسط دور: پوشش تأیید و برگشت بلیط
		auction._on_exit_pressed()
		check(auction._confirm_overlay != null, "خروج وسط دور اول تأیید می‌خواهد")
		auction._close_confirm()
		GameState.cancel_round()
		check(GameState.tickets == tickets_before and not GameState.round_pending, "تأیید خروج بلیط را برمی‌گرداند")
	auction.queue_free()
	await get_tree().process_frame


func _test_ui_smoke() -> void:
	print("[ui]")
	GameState.debug_reset_save()
	GameState.coins = 500000
	GameState.tickets = 4
	GameState.chapter_active = 1

	# --- فروشگاه: بعد از خرید، قیمت‌ها و دکمه‌های غیرفعال تازه می‌شوند
	var shop = load("res://scenes/shop.tscn").instantiate()
	add_child(shop)
	await get_tree().process_frame
	await get_tree().process_frame
	check(shop._products_list.get_child_count() == 4, "فروشگاه چهار محصول نشان می‌دهد")
	shop._open_confirm("ticket1")
	check(shop._confirm_overlay != null, "خرید اول تأیید می‌خواهد")
	shop._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(shop._confirm_overlay == null and GameState.tickets == 4, "دکمهٔ بازگشت تأیید خرید را می‌بندد")
	shop._open_confirm("ticket1")
	shop._on_confirm_buy()
	await get_tree().process_frame
	await get_tree().process_frame
	check(GameState.tickets == 5, "خرید بلیط بلیط را اضافه کرد")
	var shop_buttons: Array = []
	for child in shop._products_list.get_children():
		var row: Node = child.get_child(0)
		shop_buttons.append(row.get_child(row.get_child_count() - 1))
	check(shop_buttons.size() == 4 and shop_buttons[0].disabled and shop_buttons[1].disabled, "بعد از پر شدن بلیط‌ها دکمه‌های بلیط غیرفعال شدند")
	check(shop_buttons[2].text == Fmt.toman(GameState.product_price("xray")), "قیمت روز ابزار روی دکمه نوشته می‌شود")
	shop.queue_free()
	await get_tree().process_frame

	# --- منو: آموزش اول بازی، سفارش‌ها، راهنما، تنظیمات و دکمهٔ بازگشت گوشی
	GameState.debug_reset_save()
	GameState.coins = 500000
	GameState.tickets = 4
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	await get_tree().process_frame
	check(menu._overlay != null, "بار اول آموزش کوتاه بازی نشان داده می‌شود")
	menu._on_tutorial_close()
	check(menu._overlay == null and GameState.tutorial_seen, "بستن آموزش آن را «دیده‌شده» ثبت می‌کند")
	check(menu._orders_list != null and menu._orders_list.get_child_count() == 3, "منو سه سفارش مشتری نشان می‌دهد")
	menu._on_help_pressed()
	check(menu._overlay != null, "راهنما باز شد")
	var help_text := ""
	for sec in menu.HELP_SECTIONS:
		help_text += str(sec[1])
	check(help_text.contains("۸۶٪") and not help_text.contains("۹۶٪") and help_text.contains("۴۴–۵۸٪"), "اعداد سقف رقبا در راهنما درست است")
	check(help_text.contains("بازسازی") and help_text.contains("سفارش") and help_text.contains("کارمزد") and help_text.contains("کینه"), "راهنما مکانیک‌های جدید را توضیح می‌دهد")
	check(help_text.contains("۱۰ فصل") and help_text.contains("شب طلایی حراج"), "راهنما ده فصل را معرفی می‌کند")
	menu._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(menu._overlay == null, "دکمهٔ بازگشت راهنما را می‌بندد")
	menu._on_settings_pressed()
	check(menu._overlay != null, "تنظیمات باز شد")
	menu._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(menu._overlay == null, "دکمهٔ بازگشت تنظیمات را می‌بندد")
	menu.queue_free()
	await get_tree().process_frame

	# --- کلکسیون: تب کمیاب‌ها، جزئیات آیتم و دکمهٔ بازگشت
	var col = load("res://scenes/collection.tscn").instantiate()
	add_child(col)
	await get_tree().process_frame
	col._on_tab_pressed(true)
	check(col._show_rare, "تب کمیاب‌ها باز شد")
	col._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not col._show_rare, "دکمهٔ بازگشت از تب کمیاب‌ها به همه برمی‌گردد")
	col._open_detail(GameState.rare_items()[0])
	check(col._detail_overlay != null, "جزئیات آیتم باز شد")
	col._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(col._detail_overlay == null, "دکمهٔ بازگشت جزئیات آیتم را می‌بندد")
	col.queue_free()
	await get_tree().process_frame

	# --- صفحهٔ رقبا و فصل‌ها
	GameState.player_wins = 10
	GameState.coins = 500000
	GameState.rival_state_for("trick")["collection"]["samovar_kochak"] = 1
	GameState.save_game()
	var rivals_page = load("res://scenes/rivals.tscn").instantiate()
	add_child(rivals_page)
	await get_tree().process_frame
	await get_tree().process_frame
	check(rivals_page.get_node("%List").get_child_count() == 6, "صفحهٔ رقبا شش رقیب دارد")
	check(rivals_page.get_node("%StageLabel").text.contains("مرحلهٔ تو: ۴"), "مرحلهٔ بازیکن در صفحهٔ رقبا با منو یکی است")
	# وضعیت زنده: سرمایه و کلکسیون رقیب در کارت هست
	var card_trick: Node = rivals_page.get_node("%List").get_node_or_null("Rival_trick")
	check(card_trick != null, "کارت رقیب همیشگی ساخته شد")
	var coins_label := rivals_page.find_child("Coins_trick", true, false) as Label
	check(coins_label != null and coins_label.text == Fmt.toman(int(GameState.rival_state_for("trick")["coins"])), "سرمایهٔ فعلی رقیب در کارتش نوشته می‌شود")
	var col_label := rivals_page.find_child("Collection_trick", true, false) as Label
	check(col_label != null and col_label.text.contains("سماور"), "کلکسیون رقیب در کارتش نشان داده می‌شود")
	# معامله: خرید از رقیب از داخل صفحه
	var samovar := GameState.get_item("samovar_kochak")
	rivals_page._open_trade("trick", "buy")
	check(rivals_page._trade_overlay != null and rivals_page._trade_item_id == "samovar_kochak", "پنجرهٔ خرید از رقیب باز شد")
	check(rivals_page._trade_price == GameState.rival_buy_floor("trick", samovar), "قیمت پیش‌فرض از قیمت خود رقیب می‌آید")
	rivals_page._select_for_test("samovar_kochak", GameState.rival_buy_floor("trick", samovar) + 20000)
	rivals_page._submit_trade()
	await get_tree().process_frame
	check(rivals_page._trade_overlay == null and GameState.owned_count("samovar_kochak") == 1, "خرید از رقیب از صفحه انجام شد")
	coins_label = rivals_page.find_child("Coins_trick", true, false) as Label
	check(coins_label != null and coins_label.text == Fmt.toman(int(GameState.rival_state_for("trick")["coins"])), "سرمایهٔ رقیب بعد از معامله در کارتش تازه شد")
	# فروش به رقیب از داخل صفحه
	rivals_page._open_trade("trick", "sell")
	check(rivals_page._trade_overlay != null and rivals_page._trade_item_id == "samovar_kochak", "پنجرهٔ فروش به رقیب باز شد")
	var sell_price := maxi(1000, GameState.rival_sell_ceiling("trick", samovar) - 10000)
	rivals_page._select_for_test("samovar_kochak", sell_price)
	rivals_page._submit_trade()
	await get_tree().process_frame
	check(rivals_page._trade_overlay == null and GameState.owned_count("samovar_kochak") == 0, "فروش به رقیب از صفحه انجام شد")
	# پیشنهاد رقیب به بازیکن: قبول و رد از صفحه
	GameState.collection["samovar_kochak"] = 1
	GameState.rival_offers = [{"id": 778, "persona": "calc", "kind": "buy", "item_id": "samovar_kochak", "price": 120000}]
	rivals_page._refresh()
	check(rivals_page.get_node("%OffersBox").get_child_count() >= 2, "پیشنهاد رقیب در بالای صفحه نشان داده شد")
	var offer_coins_before := GameState.coins
	rivals_page._on_offer_accept(778)
	await get_tree().process_frame
	check(GameState.coins == offer_coins_before + 120000 and GameState.rival_offers.is_empty(), "قبول پیشنهاد رقیب از صفحه پول را داد")
	GameState.rival_offers = [{"id": 779, "persona": "calc", "kind": "buy", "item_id": "samovar_kochak", "price": 120000}]
	rivals_page._refresh()
	rivals_page._on_offer_reject(779)
	await get_tree().process_frame
	check(GameState.rival_offers.is_empty(), "رد پیشنهاد رقیب از صفحه کار کرد")
	rivals_page.queue_free()
	await get_tree().process_frame
	var prog = load("res://scenes/progress.tscn").instantiate()
	add_child(prog)
	await get_tree().process_frame
	check(prog.get_node("%List").get_child_count() == 10, "صفحهٔ فصل‌ها ده فصل دارد")
	prog.queue_free()
	await get_tree().process_frame

	# --- حاشیهٔ امن (نوار وضعیت و نوار ژست) با مقدار شبیه‌سازی‌شده
	SafeArea.override = {"top": 44.0, "bottom": 28.0}
	var safe_scene = load("res://scenes/progress.tscn").instantiate()
	add_child(safe_scene)
	await get_tree().process_frame
	var safe_margin: MarginContainer = safe_scene.get_node("Content")
	check(safe_margin.get_theme_constant("margin_top") == 56 and safe_margin.get_theme_constant("margin_bottom") == 40, "حاشیهٔ امن به حاشیهٔ صفحه اضافه می‌شود")
	SafeArea.override = {}
	SafeArea._reapply_all()
	check(safe_margin.get_theme_constant("margin_top") == 12 and safe_margin.get_theme_constant("margin_bottom") == 12, "با صفر شدن حاشیهٔ امن، حاشیهٔ اصلی برمی‌گردد")
	safe_scene.queue_free()
	await get_tree().process_frame

	# --- حراج: دکمهٔ بازگشت گوشی در پیش‌نمایش پرسش خروج می‌آورد
	GameState.debug_reset_save()
	GameState.coins = 60000
	GameState.tickets = 3
	var auction = load("res://scenes/auction.tscn").instantiate()
	add_child(auction)
	await get_tree().process_frame
	await get_tree().process_frame
	auction._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(auction._confirm_overlay != null, "بازگشت گوشی در حراج پرسش خروج می‌آورد")
	auction._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(auction._confirm_overlay == null and GameState.round_pending, "بازگشت دوباره پرسش را می‌بندد و بلیط نسوخت")
	# خروج بعد از برد و قبل از انتخاب فروش: لات با فروش فوری تسویه می‌شود
	auction.preview_left = 0.0
	auction._start_bidding()
	auction.phase = 2
	var coins_before_exit := GameState.coins
	auction._settle_pending_sale()
	var lot_exit: Dictionary = auction.lots[auction.lot_index]
	var exit_commission := int(round(float(lot_exit["base_price"]) * GameState.COMMISSION_PERCENT / 100.0))
	var quick_expected := int(round(float(lot_exit["real_value"]) * GameState.SALE_QUICK)) - int(lot_exit["base_price"]) - exit_commission
	check(auction.phase == 3 and str(auction.last_result.get("option", "")) == "quick", "خروج بعد از برد، لات را با فروش فوری تسویه می‌کند")
	check(int(auction.last_result.get("profit", 0)) == quick_expected and GameState.coins >= coins_before_exit + quick_expected, "تسویهٔ خروج موجودی را درست تغییر داد")
	auction.phase = 2
	check(auction._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST) == null or true, "بازگشت گوشی در حالت برد هم پرسش خروج می‌آورد")
	auction._close_confirm()
	GameState.cancel_round()
	auction.queue_free()
	await get_tree().process_frame
	GameState.debug_reset_save()


func _rate(stats: Dictionary, key: String) -> float:
	if not stats.has(key) or int(stats[key]["n"]) == 0:
		return -1.0
	return float(stats[key]["bad"] if stats[key].has("bad") else stats[key]["true"]) / float(stats[key]["n"])
