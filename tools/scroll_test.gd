extends Node
## تست اسکرول با لمس (کشیدن انگشت شبیه‌سازی‌شده) روی همهٔ صفحه‌های بازی.
## اجرا:  godot --headless --path . res://tools/scroll_test.tscn
## اگر همه‌چیز درست باشد، در پایان «ALL SCROLL TESTS PASSED» چاپ می‌شود.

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
		print("ALL SCROLL TESTS PASSED")
		get_tree().quit(0)
	else:
		print("FAILED: ", failures.size(), " → ", failures)
		get_tree().quit(1)


func _run() -> void:
	print("[viewport] ", get_viewport().get_visible_rect().size)
	GameState.debug_reset_save()
	GameState.coins = 500000
	GameState.tickets = 5
	GameState.xray = 1
	GameState.lens = 1
	GameState.piggy = 25000
	GameState.level = 4
	GameState.xp = 120
	GameState.player_wins = 14
	GameState.chapter_active = 2
	GameState.chapter_done["1"] = true
	for item_id in ["radio_pars", "sini_mes", "samovar_kochak", "farsh_kashan", "gramophone", "angoshtar_firooze"]:
		GameState.collection[item_id] = 1
	GameState.stats["lots_won"] = 14
	GameState.save_game()

	await _test_main_menu()
	await _test_progress()
	await _test_collection()
	await _test_shop()
	await _test_rivals()
	await _test_auction()
	GameState.debug_reset_save()


# ------------------------------------------------------------ صفحه‌ها

func _test_main_menu() -> void:
	print("[main menu]")
	GameState.tutorial_seen = false
	GameState.save_game()
	var menu: Control = await _show("res://scenes/main_menu.tscn")

	# ۱) آموزش اول بازی: کشیدن روی کارت‌های آموزش
	check(menu._overlay != null, "آموزش اول بازی باز است")
	var tutorial_scroll := _find_scroll(menu._overlay)
	if tutorial_scroll != null and not _bar_can_scroll(tutorial_scroll):
		# آموزش در صفحهٔ ۷۲۰×۱۲۸۰ جا می‌شود؛ بلندترش می‌کنیم تا مسیر اسکرول آزمایش شود.
		(tutorial_scroll.get_child(0) as Control).custom_minimum_size.y = tutorial_scroll.size.y + 400
		await _frames(2)
	var tutorial_row := _find_control(tutorial_scroll, "PanelContainer")
	if tutorial_scroll != null and tutorial_row != null:
		check(await _drag_scroll(tutorial_scroll, tutorial_row), "آموزش اول بازی با لمس اسکرول می‌شود")
	else:
		check(false, "اسکرول آموزش پیدا شد")
	menu._on_tutorial_close()

	# ۲) اسکرول منوی اصلی با شروع کشیدن از روی دکمهٔ «شروع دور بعد»
	var menu_scroll: ScrollContainer = menu.get_node("Scroll")
	var start_button: Button = menu.get_node("%StartButton")
	var start_pressed := [false]
	start_button.pressed.connect(func() -> void: start_pressed[0] = true)
	check(_bar_can_scroll(menu_scroll), "محتوای منو بلندتر از صفحه است")
	check(await _drag_scroll(menu_scroll, start_button), "منوی اصلی با کشیدن انگشت اسکرول می‌شود")
	check(not start_pressed[0], "کشیدن از روی دکمه، دکمه را فشار نمی‌دهد")

	# ۳) دکمهٔ «تنظیمات» (داخل اسکرول) با لمس ساده باز می‌شود
	menu_scroll.scroll_vertical = 0
	await _frames(2)
	var settings_button: Button = menu.get_node("%SettingsButton")
	await _tap(settings_button.get_global_rect().get_center())
	check(menu._overlay != null, "دکمهٔ تنظیمات با لمس باز می‌شود")
	menu._close_overlay()

	# ۴) راهنما: اسکرول با کشیدن روی متن
	menu._on_help_pressed()
	await _frames(2)
	var help_scroll := _find_scroll(menu._overlay)
	var help_row := _find_control(help_scroll, "PanelContainer")
	if help_scroll != null and help_row != null:
		check(await _drag_scroll(help_scroll, help_row), "راهنما با لمس اسکرول می‌شود")
	else:
		check(false, "اسکرول راهنما پیدا شد")
	menu._close_overlay()
	await _free(menu)


func _test_progress() -> void:
	print("[progress: chapters & achievements]")
	var prog: Control = await _show("res://scenes/progress.tscn")
	var scroll: ScrollContainer = prog.get_node("Content/Column/Scroll")
	var first_card := prog.get_node("%List").get_child(0) as Control
	check(await _drag_scroll(scroll, first_card), "صفحهٔ فصل‌ها با لمس اسکرول می‌شود")

	# تب دستاوردها
	await _tap(prog.get_node("%AchievementsTab").get_global_rect().get_center())
	await _frames(2)
	check(prog._tab == "achievements", "تب دستاوردها با لمس باز می‌شود")
	var ach_card := prog.get_node("%List").get_child(1) as Control
	check(await _drag_scroll(scroll, ach_card), "صفحهٔ دستاوردها با لمس اسکرول می‌شود")
	check(not _has_stop_in_scroll(scroll), "هیچ کارتی جلوی لمس اسکرول را نمی‌گیرد")
	await _free(prog)


func _test_collection() -> void:
	print("[collection]")
	var col: Control = await _show("res://scenes/collection.tscn")
	var scroll: ScrollContainer = col.get_node("Content/Column/Scroll")
	var first_cell := col.get_node("%Grid").get_child(0) as Control
	check(await _drag_scroll(scroll, first_cell), "کلکسیون با کشیدن انگشت روی کارت اسکرول می‌شود")
	check(col._detail_overlay == null, "کشیدن روی کارت، جزئیات را باز نمی‌کند")
	scroll.scroll_vertical = 0
	await _frames(2)
	await _tap(first_cell.get_global_rect().get_center())
	check(col._detail_overlay != null, "لمس سادهٔ کارت کلکسیون جزئیات را باز می‌کند")
	col._close_detail()
	await _free(col)


func _test_shop() -> void:
	print("[shop]")
	var shop: Control = await _show("res://scenes/shop.tscn")
	var scroll: ScrollContainer = shop.get_node("Content/Column/Scroll")
	var products_list: VBoxContainer = shop.get_node("%ProductsList")
	if not _bar_can_scroll(scroll):
		# چهار محصول در صفحهٔ ۷۲۰×۱۲۸۰ جا می‌شوند؛ بلندترش می‌کنیم تا مسیر اسکرول آزمایش شود.
		products_list.custom_minimum_size.y = scroll.size.y + 500
		await _frames(2)
	check(_bar_can_scroll(scroll), "محتوای فروشگاه قابل اسکرول است")
	var buy_card := products_list.get_child(2) as Control
	var buy_button := _find_control(buy_card, "Button") as Button
	check(buy_button != null and not buy_button.disabled, "دکمهٔ خرید ابزار آماده است")
	check(await _drag_scroll(scroll, buy_button), "فروشگاه با کشیدن انگشت روی دکمهٔ خرید اسکرول می‌شود")
	check(shop._confirm_overlay == null, "کشیدن روی دکمهٔ خرید، پنجرهٔ خرید را باز نمی‌کند")
	scroll.scroll_vertical = 0
	await _frames(2)
	await _tap(buy_button.get_global_rect().get_center())
	check(shop._confirm_overlay != null, "لمس سادهٔ دکمهٔ خرید پنجرهٔ خرید را باز می‌کند")
	shop._close_confirm()
	await _free(shop)


func _test_rivals() -> void:
	print("[rivals]")
	var page: Control = await _show("res://scenes/rivals.tscn")
	var scroll: ScrollContainer = page.get_node("Content/Column/Scroll")
	var first_card := page.get_node("%List").get_child(0) as Control
	check(await _drag_scroll(scroll, first_card), "صفحهٔ رقبا با لمس اسکرول می‌شود")
	await _free(page)


func _test_auction() -> void:
	print("[auction: rivals list, result, summary]")
	GameState.coins = 600000
	GameState.tickets = 5
	GameState.chapter_active = 1
	GameState.save_game()
	var auction: Control = await _show("res://scenes/auction.tscn")
	auction.preview_left = 0.0
	auction._start_bidding()
	await _frames(3)

	# لیست رقبا
	var rivals_scroll: ScrollContainer = auction._rivals_scroll
	if rivals_scroll == null or auction._rivals_list.get_child_count() == 0:
		check(false, "لیست رقبای حراج ساخته شد")
	else:
		if not _bar_can_scroll(rivals_scroll):
			# در فصل ۱ فقط دو رقیب هست؛ محتوا را بلندتر می‌کنیم تا مسیر اسکرول آزمایش شود.
			auction._rivals_list.custom_minimum_size.y = rivals_scroll.size.y + 500
			await _frames(2)
		var rival_row := auction._rivals_list.get_child(0) as Control
		check(await _drag_scroll(rivals_scroll, rival_row), "لیست رقبا در حراج با لمس اسکرول می‌شود")

	# برد یک لات سالم تا پوشش نتیجه باز شود
	var good_index := -1
	for i in auction.lots.size():
		if not bool(auction.lots[i]["bad"]):
			good_index = i
			break
	if good_index < 0:
		good_index = 0
	auction._start_lot(good_index)
	auction._start_bidding()
	for rival in auction.rivals:
		rival["cap"] = 0
		rival["bluff_left"] = 0
	auction._on_bid_pressed()
	var waited := 0
	while auction.phase != 2 and waited < 600:
		await get_tree().process_frame
		waited += 1
	check(auction.phase == 2, "لات سالم برده شد و پوشش نتیجه باز شد")
	await _frames(3)

	var result_scroll: ScrollContainer = auction._result_scroll
	if result_scroll == null or not _bar_can_scroll(result_scroll):
		# محتوای نتیجه ممکن است در صفحهٔ ۷۲۰×۱۲۸۰ جا شود؛ بلندترش می‌کنیم تا اسکرول آزمایش شود.
		var margin := result_scroll.get_child(0) as Control
		margin.custom_minimum_size.y = result_scroll.size.y + 600
		await _frames(2)
	check(_bar_can_scroll(result_scroll), "پوشش نتیجه قابل اسکرول است")
	var sale_button := _first_button_in_scroll(result_scroll)
	check(sale_button != null, "دکمهٔ فروش داخل پوشش نتیجه پیدا شد")
	if sale_button != null:
		check(await _drag_scroll(result_scroll, sale_button), "پوشش نتیجه با کشیدن انگشت روی دکمه اسکرول می‌شود")
		check(auction.phase == 2, "کشیدن روی دکمهٔ فروش، فروش را انجام نمی‌دهد")

	# خلاصهٔ دور
	auction._show_summary()
	await _frames(3)
	check(auction._summary_overlay.visible, "پوشش خلاصهٔ دور باز شد")
	var summary_scroll: ScrollContainer = auction._summary_scroll
	if not _bar_can_scroll(summary_scroll):
		var margin2 := summary_scroll.get_child(0) as Control
		margin2.custom_minimum_size.y = summary_scroll.size.y + 600
		await _frames(2)
	check(_bar_can_scroll(summary_scroll), "خلاصهٔ دور قابل اسکرول است")
	var summary_button := _first_button_in_scroll(summary_scroll)
	check(summary_button != null, "دکمهٔ خلاصهٔ دور پیدا شد")
	if summary_button != null:
		check(await _drag_scroll(summary_scroll, summary_button), "خلاصهٔ دور با کشیدن انگشت روی دکمه اسکرول می‌شود")
	await _free(auction)


# ------------------------------------------------------------ ابزارها

func _show(path: String) -> Control:
	var inst: Control = load(path).instantiate()
	add_child(inst)
	await _frames(3)
	return inst


func _free(node: Node) -> void:
	remove_child(node)
	node.queue_free()
	await _frames(1)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _touch(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = pos
	ev.pressed = pressed
	get_viewport().push_input(ev, true)


func _drag(start: Vector2, delta: Vector2, steps: int = 12) -> void:
	_touch(start, true)
	await get_tree().process_frame
	for i in range(1, steps + 1):
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = start + delta * (float(i) / float(steps))
		ev.relative = delta / float(steps)
		ev.velocity = Vector2.ZERO
		get_viewport().push_input(ev, true)
		await get_tree().process_frame
	_touch(start + delta, false)
	await _frames(3)


func _tap(pos: Vector2) -> void:
	_touch(pos, true)
	await get_tree().process_frame
	_touch(pos, false)
	await _frames(3)


func _bar_can_scroll(scroll: ScrollContainer) -> bool:
	if scroll == null:
		return false
	var bar := scroll.get_v_scroll_bar()
	return bar.max_value > bar.page + 1.0


## کشیدن انگشت به بالای صفحه، با شروع از روی یک کنترل مشخص داخل اسکرول.
func _drag_scroll(scroll: ScrollContainer, over: Control) -> bool:
	scroll.scroll_vertical = 0
	await _frames(2)
	var rect := scroll.get_global_rect()
	if over == null or not is_instance_valid(over):
		return false
	var start := over.get_global_rect().get_center()
	if not rect.has_point(start):
		# اگر کنترل بیرون بخش دیده‌شده است، اول اسکرول را رویش می‌آوریم.
		scroll.scroll_vertical = int(over.get_global_rect().position.y - rect.position.y - rect.size.y * 0.4)
		await _frames(2)
		start = over.get_global_rect().get_center()
	if not rect.has_point(start):
		start = rect.get_center()
	var before := scroll.scroll_vertical
	await _drag(start, Vector2(0, -260))
	var moved := scroll.scroll_vertical > before
	print("   drag on ", over.name, " at ", start, ": ", before, " → ", scroll.scroll_vertical)
	return moved


func _find_scroll(node: Node) -> ScrollContainer:
	if node is ScrollContainer:
		return node as ScrollContainer
	for child in node.get_children():
		var found := _find_scroll(child)
		if found != null:
			return found
	return null


func _find_control(node: Node, type_name: String) -> Control:
	if node == null:
		return null
	if node.get_class() == type_name and node is Control and (node as Control).is_visible_in_tree():
		return node as Control
	for child in node.get_children():
		var found := _find_control(child, type_name)
		if found != null:
			return found
	return null


func _first_button_in_scroll(scroll: ScrollContainer) -> Button:
	var buttons: Array = []
	_collect_buttons(scroll, buttons)
	if buttons.is_empty():
		return null
	# دکمه‌ای که در بخش دیده‌شدهٔ اسکرول است را ترجیح می‌دهیم.
	var rect := scroll.get_global_rect()
	for b in buttons:
		var button := b as Button
		if button.is_visible_in_tree() and rect.has_point(button.get_global_rect().get_center()):
			return button
	return buttons[0] as Button


func _collect_buttons(node: Node, out: Array) -> void:
	if node is Button and (node as Button).is_visible_in_tree():
		out.append(node)
	for child in node.get_children():
		_collect_buttons(child, out)


func _has_stop_in_scroll(scroll: ScrollContainer) -> bool:
	return _check_no_stop(scroll)


func _check_no_stop(node: Node) -> bool:
	for child in node.get_children():
		if child is ScrollBar:
			continue
		if child is ScrollContainer:
			continue
		if child is Control:
			var control := child as Control
			if control.mouse_filter == Control.MOUSE_FILTER_STOP:
				print("   STOP control inside scroll: ", control.name, " (", control.get_class(), ")")
				return true
		if _check_no_stop(child):
			return true
	return false
