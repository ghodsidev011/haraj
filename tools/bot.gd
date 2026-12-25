extends Node
## ابزار توسعه: بازیکن خودکار که بازی واقعی (صحنهٔ حراج + منطق GameState) را چند فصل کامل بازی می‌کند.
## اجرا:  godot --headless --path . res://tools/bot.tscn
## خروجی: گزارش در /tmp/haraj_bot_report.txt و خلاصه در stdout. (در APK نیست)
##
## سیاست‌های قابل انتخاب: "novice" (تازه‌کار)، "normal" (معمولی)، "sharp" (ماهر)
## پارامترها از متغیرهای محیطی: BOT_POLICY، BOT_ROUNDS، BOT_SEED

const POLICY_NOVICE := "novice"
const POLICY_NORMAL := "normal"
const POLICY_SHARP := "sharp"
const LABEL_TRUST := {"official": 0.85, "seller": 0.60, "old": 0.45, "shady": 0.20}
const REPORT_PATH := "/tmp/haraj_bot_report.txt"

var policy := POLICY_NORMAL
var max_rounds := 90
var seed_value := 7

var auction: Node
var rng := RandomNumberGenerator.new()
var log_lines: Array[String] = []
var round_records: Array[Dictionary] = []
var total_bankruptcies := 0
var total_tools_bought := 0
var total_tickets_bought := 0

# آمار سیاست تصمیم‌ها
var bids_made := 0
var lots_skipped_free := 0
var lots_bid_lost := 0
var lots_won := 0
var bad_lots_won := 0
var bad_loss_total := 0
var good_profit_total := 0
var sales := {"quick": 0, "clean": 0, "vitrine": 0, "danger": 0, "repair": 0, "customer": 0}
var danger_wins := 0
var danger_losses := 0
var danger_profit := 0
var vitrine_full_decisions := 0
var cash_decisions := 0
var buy_ratio_sum := 0.0
var buy_ratio_n := 0


func _ready() -> void:
	policy = OS.get_environment("BOT_POLICY") if OS.get_environment("BOT_POLICY") != "" else POLICY_NORMAL
	max_rounds = int(OS.get_environment("BOT_ROUNDS")) if OS.get_environment("BOT_ROUNDS") != "" else 90
	seed_value = int(OS.get_environment("BOT_SEED")) if OS.get_environment("BOT_SEED") != "" else 7
	Engine.time_scale = 40.0
	rng.seed = seed_value
	GameState.debug_reset_save()
	GameState.missions = []  # مأموریت‌ها به تاریخ روز وابسته‌اند؛ برای تکرارپذیری خالی می‌مانند.
	# شروع از یک فصل دلخواه برای بررسی سریع تعادل آن فصل: BOT_CHAPTER=5 (فصل‌های قبل تمام‌شده فرض می‌شوند)
	var start_chapter := int(OS.get_environment("BOT_CHAPTER")) if OS.get_environment("BOT_CHAPTER") != "" else 0
	if start_chapter > 1:
		for c in range(1, start_chapter):
			GameState.chapter_done[str(c)] = true
		var def: Dictionary = Chapters.get_def(start_chapter)
		GameState.level = maxi(GameState.level, int(def.get("unlock_level", 1)))
		GameState.chapter_active = start_chapter
		if OS.get_environment("BOT_COINS") != "":
			GameState.coins = int(OS.get_environment("BOT_COINS"))
		GameState.tickets = 5
	_log("=== BOT policy=%s seed=%d rounds=%d ===" % [policy, seed_value, max_rounds])
	await _run()
	_write_report()
	print("BOT DONE")
	get_tree().quit()


func _log(text: String) -> void:
	log_lines.append(text)
	print(text)


func _run() -> void:
	var auction_scene: PackedScene = load("res://scenes/auction.tscn")
	var rounds_played := 0
	while rounds_played < max_rounds:
		# --- بین دورها: ورشکستگی، جایزه‌ها، خرید ---
		_handle_bankruptcy()
		_handle_claims()
		_handle_shop()
		if GameState.tickets <= 0:
			_handle_shop()
		if GameState.tickets <= 0:
			_log("-- نه بلیط ماند و نه پول بلیط؛ توقف در دور %d (موجودی %s) --" % [rounds_played, Fmt.toman(GameState.coins)])
			break
		if GameState.coins < GameState.MIN_COINS_TO_PLAY:
			_handle_bankruptcy()
			if GameState.coins < GameState.MIN_COINS_TO_PLAY:
				break
		var all_done := GameState.chapter_done.size() >= Chapters.count()
		if all_done:
			_log("-- هر %s فصل تمام شد؛ توقف --" % Fmt.fa_digits(str(Chapters.count())))
			break

		# --- شروع دور ---
		var chapter_id := GameState.chapter_active
		var coins_start := GameState.coins
		var stats_before := _snapshot()
		auction = auction_scene.instantiate()
		add_child(auction)
		await get_tree().process_frame
		await get_tree().process_frame
		if auction == null or not is_instance_valid(auction):
			_log("!! صحنهٔ حراج شروع نشد (بلیط یا پول کم بود) — توقف")
			break
		var lots_played := 0
		var guard := 0.0
		while guard < 400.0 and is_instance_valid(auction):
			await get_tree().process_frame
			guard += get_process_delta_time()
			if auction.phase == 0:  # PREVIEW
				_play_preview()
				auction._start_bidding()
			elif auction.phase == 1:  # BIDDING
				if auction.ai_busy:
					continue
				await _play_bidding()
			elif auction.phase == 2:  # REVEAL
				if not auction._quick_button.disabled:
					await _choose_sale()
			elif auction.phase == 3:  # RESULT
				if not auction._next_button.disabled:
					lots_played += 1
					auction._on_next_pressed()
					await get_tree().process_frame
			elif auction.phase == 4:  # SUMMARY
				break
		var record := {
			"round": rounds_played + 1,
			"chapter": chapter_id,
			"lots": lots_played,
			"wins": 0, "losses": 0,
			"coins_start": coins_start,
			"coins_end": GameState.coins,
			"profit": 0,
			"level": GameState.level,
			"end": 0,
		}
		if is_instance_valid(auction):
			record["wins"] = auction.round_wins
			record["losses"] = auction.round_losses
			record["profit"] = auction.round_profit
			round_records.append(record)
			_log("دور %2d | فصل %d | لات %d | برد %d باخت %d | سود دور %9s | موجودی %9s | مرحله %d" % [
				rounds_played + 1, chapter_id, lots_played, auction.round_wins, auction.round_losses,
				Fmt.money(auction.round_profit), Fmt.money(GameState.coins), GameState.level])
			# خلاصهٔ دور را هم اجرا می‌کنیم تا finish_round صدا زده شود.
			auction._show_summary()
			await get_tree().process_frame
			auction.queue_free()
			await get_tree().process_frame
		auction = null
		rounds_played += 1
		_unused(stats_before)
	_chapter_summary()


func _unused(_v: Variant) -> void:
	pass


func _snapshot() -> Dictionary:
	return {"coins": GameState.coins, "wins": GameState.player_wins}


# ------------------------------------------------------------ تصمیم‌های بازیکن

func _handle_bankruptcy() -> void:
	if GameState.coins < GameState.MIN_COINS_TO_PLAY:
		var res := GameState.take_bailout()
		if bool(res.get("ok", false)):
			total_bankruptcies += 1
			_log("!! ورشکستگی → وام نجات گرفته شد (موجودی %s، قرض %s)" % [Fmt.toman(GameState.coins), Fmt.toman(GameState.debt)])


func _handle_claims() -> void:
	for i in GameState.missions.size():
		if GameState.mission_claimable(i):
			GameState.claim_mission(i)
	# جایزهٔ فصل‌ها
	for id in range(1, Chapters.count() + 1):
		if GameState.chapter_claimable(id):
			var reward: Dictionary = GameState.chapter_def(id).get("reward", {})
			GameState.claim_chapter(id)
			_log("** جایزهٔ فصل %d گرفته شد: %s تومان (موجودی %s، مرحله %d)" % [
				id, Fmt.money(int(reward.get("coins", 0))), Fmt.money(GameState.coins), GameState.level])
	if OS.get_environment("BOT_DEBUG") == "1":
		for g in GameState.chapter_goals(GameState.chapter_active):
			_log("   هدف فصل %d: %s = %d/%d (done=%s)" % [GameState.chapter_active, g["metric"], g["progress"], g["target"], str(g["done"])])
	# اگر فصل فعال تمام شده ولی فصل بعد باز است، برو جلو
	if GameState.chapter_done.has(str(GameState.chapter_active)):
		for id in range(1, Chapters.count() + 1):
			if GameState.is_chapter_unlocked(id) and not GameState.chapter_done.has(str(id)):
				GameState.set_active_chapter(id)
				break


func _handle_shop() -> void:
	# قیمت‌ها با فصل فعال بالا می‌روند؛ پس اندوخته و بودجه هم با همان ضریب حساب می‌شوند.
	var scale := GameState.shop_scale()
	var lens_price := GameState.product_price("lens")
	var xray_price := GameState.product_price("xray")
	var reserve := int(15000.0 * scale)
	var tool_budget := 0
	if policy == POLICY_NORMAL:
		tool_budget = int(30000.0 * scale) if GameState.coins > 90000 else 0
	elif policy == POLICY_SHARP:
		tool_budget = int(90000.0 * scale) if GameState.coins > 120000 else 0
	if tool_budget > 0:
		if GameState.lens < 2 and GameState.coins - lens_price > int(70000.0 * scale) and tool_budget >= lens_price:
			if bool(GameState.buy_product("lens").get("ok", false)):
				total_tools_bought += 1
		if GameState.xray < (2 if policy == POLICY_SHARP else 1) and GameState.coins - xray_price > int(110000.0 * scale):
			if bool(GameState.buy_product("xray").get("ok", false)):
				total_tools_bought += 1
	# بلیط: تا وقتی بلیط کم است و پول اضافه داریم، برای دورهای بعد بخر.
	var ticket3_price := GameState.product_price("ticket3")
	var ticket1_price := GameState.product_price("ticket1")
	if GameState.tickets < 3:
		if GameState.tickets <= 2 and GameState.coins >= ticket3_price + reserve and GameState.product_block_reason("ticket3") == "":
			if bool(GameState.buy_product("ticket3").get("ok", false)):
				total_tickets_bought += 3
		elif GameState.coins >= ticket1_price + reserve and GameState.product_block_reason("ticket1") == "":
			if bool(GameState.buy_product("ticket1").get("ok", false)):
				total_tickets_bought += 1


func _play_preview() -> void:
	var lot: Dictionary = auction.lots[auction.lot_index]
	var look_id := str(lot["look"]["id"])
	var risk := float(lot["look"]["risk"]) + float(auction.chapter.get("bad_bonus", 0.0))
	var est := _estimate_nominal(lot)
	var want := _want_lot(lot, est, risk)
	if policy != POLICY_NOVICE and want > 0:
		# لات نم‌خورده/پوسیده یا گران: اول با ابزار سالم بودنش را ببین.
		var want_xray := risk >= 0.40 or (policy == POLICY_SHARP and est >= 350000 and risk >= 0.10)
		if want_xray and GameState.xray > 0 and auction._xray_button.visible:
			auction._on_xray_pressed()
		elif risk >= 0.24 and GameState.lens > 0 and auction._lens_button.visible:
			auction._on_lens_pressed()


## تخمین ارزش اسمی لات. بازیکن باتجربه‌تر خطای کمتری دارد؛ تازه‌کار بیشتر اشتباه می‌کند.
func _estimate_nominal(lot: Dictionary) -> int:
	var noise := 0.18
	match policy:
		POLICY_NOVICE:
			noise = 0.38
		POLICY_NORMAL:
			noise = 0.18
		_:
			noise = 0.08
	# برچسب معتبرتر یعنی برآورد بهتر (تم درست را می‌گوید).
	var trust := float(LABEL_TRUST.get(str(lot["label"]["source_id"]), 0.5))
	noise *= (1.2 - 0.5 * trust)
	return maxi(5000, int(float(int(lot["nominal"])) * (1.0 + rng.randf_range(-noise, noise))))


## مارجین لازم (نسبت به اسمی) بر اساس ریسک: هر چه ریسک بیشتر، سقف پیشنهاد کمتر.
func _max_bid_factor(risk: float) -> float:
	var ev_payout := (1.0 - risk) * GameState.SALE_VITRINE + risk * 0.36 * GameState.SALE_VITRINE
	var margin := 0.24
	if policy == POLICY_SHARP:
		margin = 0.22
	elif policy == POLICY_NOVICE:
		margin = 0.36
	return maxf(0.30, minf(0.92, ev_payout - margin))


## خروجی: سقف پیشنهاد ربات (۰ یعنی بی‌خیال).
func _want_lot(lot: Dictionary, est: int, risk: float) -> int:
	var confirmed_good: bool = (bool(auction.xray_shown) or bool(auction.lens_shown)) and not bool(lot["bad"])
	var confirmed_bad: bool = (bool(auction.xray_shown) or bool(auction.lens_shown)) and bool(lot["bad"])
	if confirmed_bad:
		return 0
	var eff_risk := 0.03 if confirmed_good else risk
	if policy == POLICY_NOVICE:
		# تازه‌کار فقط لات‌های کاملاً پوسیده را ول می‌کند؛ بقیه را ساده می‌خرد.
		if risk >= 0.50:
			return 0
		var factor_n := 0.74
		var max_n := int(float(est) * factor_n)
		if lot["base_price"] + lot["step"] + lot["license"] > GameState.coins or max_n < int(lot["base_price"]) + int(lot["step"]):
			return 0
		return max_n
	if policy == POLICY_NORMAL:
		if not confirmed_good and risk >= 0.45:
			return 0
		if not confirmed_good and risk >= 0.24 and not (bool(auction.lens_shown) or bool(auction.xray_shown)):
			# نم‌خورده: یا با ذره‌بین مطمئن شود یا محتاط‌تر پیشنهاد بدهد.
			if policy == POLICY_NORMAL and risk >= 0.24 and GameState.lens == 0 and risk >= 0.40:
				return 0
	elif policy == POLICY_SHARP:
		if not confirmed_good and risk >= 0.40:
			return 0
	var factor := _max_bid_factor(eff_risk)
	if policy == POLICY_NORMAL and not confirmed_good and risk >= 0.24:
		factor *= 0.85
	var max_bid := int(float(est) * factor)
	if lot["base_price"] + lot["step"] + lot["license"] > GameState.coins:
		return 0
	if max_bid < int(lot["base_price"]) + int(lot["step"]):
		return 0
	return max_bid


func _play_bidding() -> void:
	var lot: Dictionary = auction.lots[auction.lot_index]
	var risk := float(lot["look"]["risk"]) + float(auction.chapter.get("bad_bonus", 0.0))
	var est := _estimate_nominal(lot)
	var max_bid: int = _want_lot(lot, est, risk)
	# اگر قبلاً پیشنهاد داده‌ایم، همان سقف را نگه می‌داریم (تصمیم لحظهٔ اول).
	if auction.player_bid_count > 0:
		max_bid = _current_max_bid
	_current_max_bid = max_bid
	if auction._bid_button.disabled:
		# نمی‌توان پیشنهاد داد: یا بی‌خیال می‌شویم (اگر نوبت ما نیست و پول نیست) یا صبر
		if auction.holder == -2 or auction.ai_busy:
			return
		await _do_pass()
		return
	var next_price: int = int(auction.current_price) + int(auction.step)
	if max_bid <= 0 or next_price > max_bid:
		if auction.player_bid_count == 0:
			lots_skipped_free += 1
		else:
			lots_bid_lost += 1
		await _do_pass()
		return
	bids_made += 1
	auction._on_bid_pressed()
	await _wait_not_busy()
	if auction.phase == 2:
		return
	# اگر رقیب صاحب پیشنهاد شد، دور بعد دوباره تصمیم می‌گیریم (ادامه تا سقف یا بی‌خیالی)


var _current_max_bid := 0


func _do_pass() -> void:
	auction._on_pass_pressed()
	await _wait_not_busy()
	# اگر رقبا هنوز مشغول تمام کردن حراج‌اند، منتظر نتیجه می‌مانیم
	var guard := 0
	while is_instance_valid(auction) and auction.phase == 1 and guard < 4000:
		await get_tree().process_frame
		guard += 1


func _wait_not_busy() -> void:
	var guard := 0
	while is_instance_valid(auction) and auction.phase == 1 and auction.ai_busy and guard < 6000:
		await get_tree().process_frame
		guard += 1


func _choose_sale() -> void:
	var lot: Dictionary = auction.lots[auction.lot_index]
	var bad := bool(lot["bad"])
	var real_value := int(lot["real_value"])
	var nominal := int(lot["nominal"])
	var price: int = int(auction.current_price)
	var coins_after: int = GameState.coins - price + int(auction.license_paid)
	var clean_cost: int = int(round(float(nominal) * GameState.CLEAN_COST_PERCENT / 100.0 / 1000.0)) * 1000
	buy_ratio_sum += float(price) / maxf(1.0, float(nominal))
	buy_ratio_n += 1
	var vitrine_open := not GameState.vitrine_full()
	var clean_net := int(round(float(real_value) * (GameState.SALE_CLEAN_BAD if bad else GameState.SALE_CLEAN_GOOD))) - clean_cost
	var quick_pay := int(round(float(real_value) * GameState.SALE_QUICK))
	var repair_cost: int = int(round(float(nominal) * GameState.REPAIR_COST_PERCENT / 100.0 / 1000.0)) * 1000
	var repair_net := int(round(float(nominal) * GameState.REPAIR_RECOVER_PERCENT / 100.0 / 1000.0)) * 1000 - repair_cost
	var matched_order: Dictionary = GameState.order_for_lot_index(lot, -1)
	var danger_ev := int(round(float(real_value) * (0.65 * GameState.DANGER_SUCCESS + 0.35 * GameState.DANGER_FAIL)))
	var choice := "quick"
	var reason := ""
	# پول نقدی که بعد از این لات برای ادامهٔ دور لازم است.
	var cash_needed: bool = coins_after < int(nominal * 0.30) + 8000
	var commission_now: int = int(round(float(price) * GameState.COMMISSION_PERCENT / 100.0))
	var can_clean: bool = coins_after - commission_now >= clean_cost
	var can_repair: bool = bad and repair_cost > 0 and coins_after - commission_now >= repair_cost
	# انتخاب بی‌ریسک: فوری (برای لات خراب بهتر است) یا تمیزکاری (برای لات سالم بهتر است).
	var safe_choice := "quick"
	var safe_ev := quick_pay
	if can_clean and clean_net > safe_ev:
		safe_choice = "clean"
		safe_ev = clean_net
	if can_repair and repair_net > safe_ev:
		safe_choice = "repair"
		safe_ev = repair_net
	if policy == POLICY_NOVICE:
		# تازه‌کار فقط دو گزینهٔ سادهٔ اول را بلد است: ویترین اگر جا دارد، وگرنه فروش فوری.
		choice = "vitrine" if vitrine_open else "quick"
	elif can_repair and repair_net > quick_pay:
		# لات خراب را بازسازی کن (۱۶٪ هزینه، ۸۸٪ ارزش اسمی): از هر گزینهٔ دیگری سود بیشتری دارد.
		choice = "repair"
	elif not matched_order.is_empty():
		# فروش به مشتری: ۱۴۵٪ نقد + پاداش سفارش؛ از ویترین هم بهتر است.
		choice = "customer"
	elif not cash_needed and vitrine_open:
		choice = "vitrine"
	else:
		# یا ویترین پر است یا پول نقد لازم است. معاملهٔ خطرناک فقط وقتی که موجودی
		# تحمل برگشت جنس را داشته باشد (ضرر یک برگشت حدود ۰٫۳۵ ارزش اسمی است).
		var can_absorb := coins_after >= int(float(nominal) * 0.25) + 8000
		# ربات ریسک‌گریز است: معاملهٔ خطرناک را فقط وقتی می‌گیرد که یا هدف فصل آن را
		# بخواهد یا برتری میانگینش واضح باشد (مثلاً لات خراب که تمیزکاری روی آن ضرر است).
		var wants_danger_goal := false
		for goal in GameState.chapter_goals(GameState.chapter_active):
			if str(goal["metric"]) == "danger_wins" and not bool(goal["done"]):
				wants_danger_goal = true
		var danger_edge := float(danger_ev) >= float(safe_ev) * (1.0 if wants_danger_goal else 1.03)
		if policy != POLICY_NOVICE and can_absorb and danger_edge:
			choice = "danger"
		else:
			choice = safe_choice
		reason = "cash" if cash_needed else "vitrine_full"
	auction._customer_order_index = int(matched_order.get("index", -1)) if choice == "customer" else -1
	auction._on_sale_pressed(choice)
	await get_tree().process_frame
	await get_tree().process_frame
	var res: Dictionary = auction.last_result
	if not bool(res.get("ok", false)):
		auction._customer_order_index = -1
		auction._on_sale_pressed("quick")
		await get_tree().process_frame
		res = auction.last_result
	if is_instance_valid(auction) and bool(res.get("ok", false)):
		var opt := str(res.get("option", choice))
		sales[opt] = int(sales.get(opt, 0)) + int(1)
		var net := int(res.get("net", 0))
		if opt == "danger":
			if bool(res.get("danger_returned", false)):
				danger_losses += 1
			else:
				danger_wins += 1
				danger_profit += net
		if bad:
			bad_loss_total += net
			bad_lots_won += 1
		else:
			good_profit_total += net
		lots_won += 1
		if reason == "vitrine_full":
			vitrine_full_decisions += 1
		elif reason == "cash":
			cash_decisions += 1


func _write_report() -> void:
	var lines: Array[String] = []
	lines.append("policy=%s seed=%d rounds=%d" % [policy, seed_value, round_records.size()])
	lines.append("bankruptcies=%d tools_bought=%d tickets_bought=%d" % [total_bankruptcies, total_tools_bought, total_tickets_bought])
	lines.append("lots_won=%d bad_lots_won=%d (%.1f%%) skipped_free=%d bid_lost=%d bids=%d" % [
		lots_won, bad_lots_won, (100.0 * bad_lots_won / maxf(1.0, lots_won)), lots_skipped_free, lots_bid_lost, bids_made])
	lines.append("sales=%s danger: wins=%d losses=%d profit=%d vitrine_full_decisions=%d cash_decisions=%d" % [str(sales), danger_wins, danger_losses, danger_profit, vitrine_full_decisions, cash_decisions])
	lines.append("bad_loss_total=%d good_profit_total=%d avg_buy_ratio=%.3f win_rate=%.1f%%" % [bad_loss_total, good_profit_total, buy_ratio_sum / maxf(1.0, float(buy_ratio_n)), 100.0 * lots_won / maxf(1.0, float(lots_won + lots_bid_lost + lots_skipped_free))])
	var by_ch := {}
	for r in round_records:
		var c := int(r["chapter"])
		if not by_ch.has(c):
			by_ch[c] = {"rounds": 0, "wins": 0, "losses": 0, "profit": 0, "lots": 0}
		by_ch[c]["rounds"] += 1
		by_ch[c]["wins"] += int(r["wins"])
		by_ch[c]["losses"] += int(r["losses"])
		by_ch[c]["lots"] += int(r["lots"])
		by_ch[c]["profit"] += int(r["profit"])
	for c in by_ch:
		var b: Dictionary = by_ch[c]
		lines.append("chapter %d: rounds=%d lots=%d wins=%d losses=%d avg_profit_per_round=%d" % [
			c, b["rounds"], b["lots"], b["wins"], b["losses"], int(b["profit"] / maxi(1, b["rounds"]))])
	lines.append("final coins=%d level=%d chapters_done=%s total_rounds=%d active_chapter=%d progress=%s" % [
		GameState.coins, GameState.level, str(GameState.chapter_done.keys()), round_records.size(), GameState.chapter_active, str(GameState.chapter_progress.get(str(GameState.chapter_active), {}))])
	for line in lines:
		_log("REPORT " + line)


func _chapter_summary() -> void:
	_log("--- خلاصهٔ ربات ---")
	var by_ch := {}
	for r in round_records:
		var c := int(r["chapter"])
		if not by_ch.has(c):
			by_ch[c] = {"rounds": 0, "wins": 0, "losses": 0, "profit": 0, "lots": 0}
		by_ch[c]["rounds"] = int(by_ch[c]["rounds"]) + 1
		by_ch[c]["wins"] = int(by_ch[c]["wins"]) + int(r["wins"])
		by_ch[c]["losses"] = int(by_ch[c]["losses"]) + int(r["losses"])
		by_ch[c]["lots"] = int(by_ch[c]["lots"]) + int(r["lots"])
		by_ch[c]["profit"] = int(by_ch[c]["profit"]) + int(r["profit"])
	for c in by_ch:
		var b: Dictionary = by_ch[c]
		_log("فصل %d: %d دور، %d لات، %d برد، %d باخت، میانگین سود دور %s" % [
			c, b["rounds"], b["lots"], b["wins"], b["losses"], Fmt.money(int(b["profit"] / maxi(1, b["rounds"])))])
	_log("بردها: %d (خراب: %d = %.1f%%) | بی‌خیال رایگان: %d | باخت بعد از پیشنهاد: %d" % [
		lots_won, bad_lots_won, 100.0 * bad_lots_won / maxf(1.0, lots_won), lots_skipped_free, lots_bid_lost])
	_log("فروش‌ها: %s | خطرناک: %d برد / %d برگشت" % [str(sales), danger_wins, danger_losses])
	_log("ورشکستگی: %d | ابزار خریده‌شده: %d | بلیط خریده‌شده: %d | موجودی پایانی: %s | مرحله: %d | فصل‌های تمام‌شده: %s" % [
		total_bankruptcies, total_tools_bought, total_tickets_bought, Fmt.toman(GameState.coins), GameState.level, str(GameState.chapter_done.keys())])
	# گزارش برای مقایسه
	var f := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(log_lines) + "\n")
		f.close()
