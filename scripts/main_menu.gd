extends Control
## منوی اصلی بازی «حراج»: کیف پول، مرحله، شروع دور، فصل‌ها/اهداف، سفارش مشتری‌ها،
## کلکسیون، فروشگاه، رقیب همیشگی، مأموریت‌های روزانه، راهنما، آموزش اول بازی،
## تنظیمات و وام نجات هنگام ورشکستگی.

const INK := Color("#2A211B")
const MUTED := Color("#7C6F60")
const GREEN := Color("#2C8554")
const RED := Color("#C4453C")
const GOLD_TEXT := Color("#9A6215")
const TEAL := Color("#12786F")
const SOFT_BG := Color("#F4ECDD")

@onready var _coins_value: Label = %CoinsValue
@onready var _tickets_value: Label = %TicketsValue
@onready var _ticket_timer: Label = %TicketTimer
@onready var _piggy_label: Label = %PiggyLabel
@onready var _withdraw_piggy_button: Button = %WithdrawPiggyButton
@onready var _debt_label: Label = %DebtLabel
@onready var _vitrine_label: Label = %VitrineLabel
@onready var _level_label: Label = %LevelLabel
@onready var _xp_bar: ProgressBar = %XPBar
@onready var _xp_label: Label = %XPLabel
@onready var _start_button: Button = %StartButton
@onready var _start_hint: Label = %StartHint
@onready var _chapter_title: Label = %ChapterTitle
@onready var _chapter_subtitle: Label = %ChapterSubtitle
@onready var _chapter_goals: VBoxContainer = %ChapterGoals
@onready var _chapter_reward: Label = %ChapterReward
@onready var _rival_title: Label = %RivalTitle
@onready var _rival_state: Label = %RivalState
@onready var _player_stage: Label = %PlayerStage
@onready var _rival_stage: Label = %RivalStage
@onready var _rival_last: Label = %RivalLast
@onready var _missions_list: VBoxContainer = %MissionsList

var _overlay: Control = null
var _confirm_reset_overlay: Control = null
var _orders_list: VBoxContainer = null


func _ready() -> void:
	Backdrop.attach(self, "menu")
	Sfx.play_music("menu")
	SafeArea.apply($Scroll/Content)
	GameState.coins_changed.connect(_refresh_wallet)
	GameState.tickets_changed.connect(_refresh_wallet)
	GameState.inventory_changed.connect(_refresh_wallet)
	GameState.missions_changed.connect(_refresh_missions)
	GameState.orders_changed.connect(_refresh_orders)
	GameState.level_changed.connect(_refresh_all)
	GameState.chapter_changed.connect(_refresh_all)
	GameState.rivals_changed.connect(_refresh_rival)
	_start_button.pressed.connect(_on_start_pressed)
	%ShopButton.pressed.connect(_on_shop_pressed)
	%CollectionButton.pressed.connect(_on_collection_pressed)
	%ChaptersButton.pressed.connect(_on_chapters_pressed)
	%AchievementsButton.pressed.connect(_on_achievements_pressed)
	%HelpButton.pressed.connect(_on_help_pressed)
	%SettingsButton.pressed.connect(_on_settings_pressed)
	%RivalsButton.pressed.connect(_on_rivals_pressed)
	_withdraw_piggy_button.pressed.connect(_on_withdraw_piggy_pressed)
	_build_orders_card()
	_refresh_all()
	_check_bankrupt()
	if not GameState.tutorial_seen and _overlay == null:
		_show_tutorial()


func _process(_delta: float) -> void:
	_refresh_ticket_timer()


func _refresh_all() -> void:
	_refresh_wallet()
	_refresh_level()
	_refresh_chapter()
	_refresh_orders()
	_refresh_rival()
	_refresh_missions()


# ------------------------------------------------------------ کیف پول و بلیط

func _refresh_wallet() -> void:
	_coins_value.text = Fmt.toman(GameState.coins)
	_tickets_value.text = "%s از %s" % [
		Fmt.fa_digits(str(GameState.tickets)),
		Fmt.fa_digits(str(GameState.MAX_TICKETS)),
	]
	_refresh_ticket_timer()
	_piggy_label.text = "قلک پس‌انداز: " + Fmt.toman(GameState.piggy)
	_piggy_label.add_theme_color_override("font_color", GOLD_TEXT if GameState.piggy > 0 else MUTED)
	_withdraw_piggy_button.visible = GameState.piggy > 0
	_debt_label.visible = GameState.debt > 0
	if GameState.debt > 0:
		_debt_label.text = "قرض وام نجات: %s — از هر فروش ۲۰٪ کم می‌شود" % Fmt.toman(GameState.debt)
	_vitrine_label.visible = not GameState.vitrine.is_empty()
	if not GameState.vitrine.is_empty():
		var total := 0
		for entry in GameState.vitrine:
			total += int(entry["payout"])
		_vitrine_label.text = "ویترین: %s قلم — %s در شروع دور بعد" % [
			Fmt.fa_digits(str(GameState.vitrine.size())), Fmt.toman(total)]

	var can_play: bool = GameState.tickets > 0 and GameState.coins >= GameState.MIN_COINS_TO_PLAY
	_start_button.disabled = not can_play
	var chapter: Dictionary = GameState.chapter_def(GameState.chapter_active)
	if GameState.coins < GameState.MIN_COINS_TO_PLAY:
		_start_hint.text = "ورشکست شدی! با وام نجات دوباره شروع کن."
	elif GameState.tickets <= 0:
		_start_hint.text = "بلیطت تمام شد. از فروشگاه بلیط بخر یا صبر کن تا بلیط بعدی بیاید."
	elif not chapter.is_empty():
		_start_hint.text = "هر دور ۱ بلیط • فصل %s: %s" % [Fmt.fa_digits(str(GameState.chapter_active)), chapter["title"]]
	if can_play:
		_start_button.text = "شروع دور بعد"


var _last_ticket_text := ""


## هر فریم صدا زده می‌شود؛ فقط وقتی متن عوض شد لیبل را به‌روز می‌کند (کم‌مصرف برای گوشی ضعیف).
func _refresh_ticket_timer() -> void:
	var text := "بلیط‌ها پر است"
	if GameState.tickets < GameState.MAX_TICKETS:
		text = "بلیط بعدی: " + Fmt.clock(GameState.ticket_seconds_left())
	if text != _last_ticket_text:
		_last_ticket_text = text
		_ticket_timer.text = text


func _on_withdraw_piggy_pressed() -> void:
	var amount := GameState.withdraw_piggy()
	if amount > 0:
		Sfx.play("coin")
		Sfx.vibrate(20)


# ------------------------------------------------------------ مرحله و فصل فعلی

func _refresh_level() -> void:
	var lp := GameState.level_progress()
	_level_label.text = "مرحلهٔ " + Fmt.fa_digits(str(int(lp["level"])))
	_xp_bar.max_value = float(lp["need"])
	_xp_bar.value = float(lp["current"])
	_xp_label.text = "%s از %s" % [Fmt.fa_digits(str(int(lp["current"]))), Fmt.fa_digits(str(int(lp["need"])))]


func _refresh_chapter() -> void:
	var id := GameState.chapter_active
	var def: Dictionary = GameState.chapter_def(id)
	if def.is_empty():
		return
	_chapter_title.text = "فصل %s: %s" % [Fmt.fa_digits(str(id)), def["title"]]
	_chapter_title.add_theme_color_override("font_color", def["color"])
	_chapter_subtitle.text = str(def["subtitle"])
	_chapter_reward.text = "جایزهٔ فصل: " + GameState.chapter_reward_text(def)
	for child in _chapter_goals.get_children():
		_chapter_goals.remove_child(child)
		child.queue_free()
	for goal in GameState.chapter_goals(id):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var title := Label.new()
		title.text = "• %s%s" % [goal["title"], " — انجام شد" if bool(goal["done"]) else ""]
		title.theme_type_variation = &"Body"
		title.add_theme_font_size_override("font_size", 19)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if bool(goal["done"]):
			title.add_theme_color_override("font_color", GREEN)
		row.add_child(title)
		var progress := Label.new()
		progress.text = "%s از %s" % [Fmt.fa_digits(str(int(goal["progress"]))), Fmt.fa_digits(str(int(goal["target"])))]
		progress.theme_type_variation = &"Caption"
		progress.add_theme_color_override("font_color", GREEN if bool(goal["done"]) else MUTED)
		progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(progress)
		_chapter_goals.add_child(row)
	if GameState.chapter_claimable(id):
		var ready := Label.new()
		ready.text = "جایزهٔ این فصل آماده است! از بخش «فصل‌ها» بگیرش."
		ready.theme_type_variation = &"Caption"
		ready.add_theme_color_override("font_color", GOLD_TEXT)
		ready.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_chapter_goals.add_child(ready)
	ScrollFix.apply($Scroll)


# ------------------------------------------------------------ سفارش مشتری‌ها

## کارت سفارش‌ها را به منو اضافه می‌کند (در صحنه نیست تا اگر روزی حذف شد، منو نشکند).
func _build_orders_card() -> void:
	var layout := $Scroll/Content/Layout
	if layout == null:
		return
	var card := PanelContainer.new()
	card.name = "OrdersCard"
	card.theme_type_variation = &"Card"
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)
	var title := Label.new()
	title.text = "سفارش مشتری‌ها"
	title.theme_type_variation = &"Heading"
	title.add_theme_font_size_override("font_size", 23)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var sub := Label.new()
	sub.text = "فروش به مشتری ۱۴۵٪ می‌دهد + پاداش"
	sub.theme_type_variation = &"Tiny"
	sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(sub)
	_orders_list = VBoxContainer.new()
	_orders_list.name = "OrdersList"
	_orders_list.add_theme_constant_override("separation", 4)
	box.add_child(_orders_list)
	var hint := Label.new()
	hint.text = "اگر لات با سفارش جور باشد، موقع فروش دکمهٔ «فروش به مشتری» فعال می‌شود. با تحویل هر سفارش، جایزه‌اش را می‌گیری و یک سفارش تازه می‌آید."
	hint.theme_type_variation = &"Small"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)
	layout.add_child(card)
	var footer := layout.get_node_or_null("FooterLabel")
	if footer != null:
		layout.move_child(card, footer.get_index())


func _refresh_orders() -> void:
	if _orders_list == null or not is_instance_valid(_orders_list):
		return
	for child in _orders_list.get_children():
		_orders_list.remove_child(child)
		child.queue_free()
	for order in GameState.orders:
		var row := PanelContainer.new()
		row.theme_type_variation = &"SoftCard"
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		row.add_child(line)
		var text := Label.new()
		text.text = "%s «%s» می‌خواهد" % [str(order["customer"]), str(order["theme"])]
		text.theme_type_variation = &"BodyMedium"
		text.add_theme_font_size_override("font_size", 19)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_child(text)
		var bonus := Label.new()
		bonus.text = "پاداش %s" % Fmt.toman(int(order["bonus"]))
		bonus.theme_type_variation = &"Caption"
		bonus.add_theme_font_size_override("font_size", 18)
		bonus.add_theme_color_override("font_color", GOLD_TEXT)
		bonus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(bonus)
		_orders_list.add_child(row)
	ScrollFix.apply($Scroll)


# ------------------------------------------------------------ رقیب همیشگی

func _refresh_rival() -> void:
	var player_lv := 1 + int(GameState.player_wins / 3)
	var rival_lv := GameState.trickster_level()
	_rival_title.text = "رقیب همیشگی: " + Rivals.TRICKSTER_NAME
	_player_stage.text = "تو: مرحلهٔ " + Fmt.fa_digits(str(player_lv))
	_rival_stage.text = "%s: مرحلهٔ %s" % [Rivals.TRICKSTER_NAME, Fmt.fa_digits(str(rival_lv))]
	match GameState.rivalry_status():
		1:
			_rival_state.text = "از او جلوتری"
			_rival_state.add_theme_color_override("font_color", GREEN)
		0:
			_rival_state.text = "هم‌قدم هستید"
			_rival_state.add_theme_color_override("font_color", MUTED)
		_:
			_rival_state.text = "از تو جلوتر است"
			_rival_state.add_theme_color_override("font_color", RED)
	# خلاصهٔ رفتار رقبا در دور قبل (برای دور بعد)
	var trick_text := GameState.rival_last_round_text("trick")
	if trick_text != "":
		_rival_last.text = "مشدی رمضون در دور قبل: " + trick_text
	elif GameState.rival_last_round.is_empty():
		_rival_last.text = "هنوز دوری بازی نکرده‌ای. در «شناخت رقبا» عادت‌های هر شش رقیب را ببین."
	else:
		_rival_last.text = "مشدی رمضون در دور قبل نبود. بقیهٔ رقبا را در «شناخت رقبا» ببین."


# ------------------------------------------------------------ مأموریت‌ها

func _refresh_missions() -> void:
	for child in _missions_list.get_children():
		_missions_list.remove_child(child)
		child.queue_free()
	for i in GameState.missions.size():
		_missions_list.add_child(_build_mission_row(i))
	ScrollFix.apply($Scroll)


func _build_mission_row(index: int) -> Control:
	var mission: Dictionary = GameState.missions[index]
	var def: Dictionary = GameState.mission_def(mission["id"])
	if def.is_empty():
		return Control.new()
	var target := int(def["target"])
	var progress := mini(int(mission["progress"]), target)
	var claimed: bool = mission["claimed"]

	var row := PanelContainer.new()
	row.theme_type_variation = &"SoftCard"
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	row.add_child(line)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	line.add_child(info)

	var title := Label.new()
	title.text = str(def["title"])
	title.theme_type_variation = &"BodyMedium"
	title.add_theme_font_size_override("font_size", 20)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)

	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = target
	bar.value = progress
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 12)
	info.add_child(bar)

	var sub := Label.new()
	sub.text = "%s از %s • جایزه: %s" % [
		Fmt.fa_digits(str(progress)),
		Fmt.fa_digits(str(target)),
		GameState.mission_reward_text(def),
	]
	sub.theme_type_variation = &"Small"
	info.add_child(sub)

	var button := Button.new()
	button.custom_minimum_size = Vector2(112, 58)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if claimed:
		button.text = "گرفتی"
		button.disabled = true
		button.theme_type_variation = &"TabButton"
	elif progress >= target:
		button.text = "بگیر"
		button.theme_type_variation = &"SmallButton"
		button.pressed.connect(_on_claim_pressed.bind(index))
	else:
		button.text = "%s از %s" % [Fmt.fa_digits(str(progress)), Fmt.fa_digits(str(target))]
		button.disabled = true
		button.theme_type_variation = &"TabButton"
	line.add_child(button)
	return row


func _on_claim_pressed(index: int) -> void:
	if GameState.claim_mission(index):
		Sfx.play("coin")
		Sfx.vibrate(20)


# ------------------------------------------------------------ دکمه‌ها

func _on_start_pressed() -> void:
	if _start_button.disabled:
		return
	Sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/auction.tscn")


func _on_shop_pressed() -> void:
	Sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/shop.tscn")


func _on_collection_pressed() -> void:
	Sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/collection.tscn")


func _on_chapters_pressed() -> void:
	Sfx.play("click")
	GameState.progress_tab = "chapters"
	get_tree().change_scene_to_file("res://scenes/progress.tscn")


func _on_achievements_pressed() -> void:
	Sfx.play("click")
	GameState.progress_tab = "achievements"
	get_tree().change_scene_to_file("res://scenes/progress.tscn")


func _on_rivals_pressed() -> void:
	Sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/rivals.tscn")


# ------------------------------------------------------------ ورشکستگی و وام نجات

## دکمهٔ بازگشت گوشی: اول پوشش باز را می‌بندد، وگرنه از بازی خارج می‌شود.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if is_instance_valid(_confirm_reset_overlay) and _confirm_reset_overlay != null:
		_close_confirm_reset()
		return
	if _overlay != null and is_instance_valid(_overlay):
		_close_overlay()
		return
	GameState.save_game()
	get_tree().quit()


func _check_bankrupt() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		remove_child(_overlay)
		_overlay.queue_free()
	_overlay = null
	if not GameState.is_bankrupt():
		return
	_overlay = _make_overlay(10)
	var dim := ColorRect.new()
	dim.color = BG_DIM
	_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	card.custom_minimum_size = Vector2(580, 0)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	var title := _make_label("ورشکست شدی!", &"Title", HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_color_override("font_color", RED)
	box.add_child(title)
	var body := _make_label("پولت از حداقل لازم برای حراج کمتر شد. می‌توانی وام نجات بگیری: %s تومان نقد، در عوض %s تومان قرض که از هر فروش ۲۰٪ کم می‌شود. اگر دوباره ببازی، قرض بیشتر می‌شود." % [
		Fmt.money(GameState.BAILOUT_COINS), Fmt.money(GameState.BAILOUT_DEBT)], &"Body", HORIZONTAL_ALIGNMENT_CENTER)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	var button := _make_button("گرفتن وام نجات", &"AccentButton", Vector2(0, 68))
	button.pressed.connect(_on_bailout_pressed)
	box.add_child(button)


func _on_bailout_pressed() -> void:
	if bool(GameState.take_bailout().get("ok", false)):
		Sfx.play("coin")
		_check_bankrupt()
		_refresh_all()


# ------------------------------------------------------------ آموزش اول بازی

## آموزش کوتاه بار اول که بازی باز می‌شود. با دکمهٔ «فهمیدم، بریم!» دیگر نشان داده نمی‌شود.
func _show_tutorial() -> void:
	_close_overlay()
	_overlay = _make_overlay(14)
	var dim := ColorRect.new()
	dim.color = BG_DIM
	_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	_overlay.add_child(margin)
	SafeArea.apply(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 30)
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	margin.add_child(card)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	card.add_child(layout)
	layout.add_child(_make_label("به حراج خوش آمدی!", &"Title", HORIZONTAL_ALIGNMENT_CENTER))
	var sub := _make_label("اینجا چمدان و انبار و عتیقه را ارزان می‌خری و گران‌تر می‌فروشی.", &"Body", HORIZONTAL_ALIGNMENT_CENTER)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(sub)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 8)
	scroll.add_child(text)
	for step in TUTORIAL_STEPS:
		text.add_child(_make_tutorial_row(step[0], step[1]))
	var close := _make_button("فهمیدم، بریم!", &"PrimaryButton", Vector2(0, 68))
	close.pressed.connect(_on_tutorial_close)
	layout.add_child(close)
	var learn := _make_button("بیشتر یاد بگیر (راهنما)", &"GhostButton", Vector2(0, 58))
	learn.pressed.connect(_on_help_pressed)
	layout.add_child(learn)
	ScrollFix.apply(scroll)


func _make_tutorial_row(title: String, body: String) -> Control:
	var box := PanelContainer.new()
	box.theme_type_variation = &"SoftCard"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	box.add_child(col)
	var head := _make_label(title, &"BodyMedium")
	head.add_theme_font_size_override("font_size", 21)
	head.add_theme_color_override("font_color", TEAL)
	col.add_child(head)
	var line := _make_label(body, &"Body")
	line.add_theme_font_size_override("font_size", 20)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(line)
	return box


func _on_tutorial_close() -> void:
	GameState.mark_tutorial_seen()
	Sfx.play("click")
	_close_overlay()


const TUTORIAL_STEPS := [
	["۱) لات را نگاه کن", "ظاهر، وزن، برچسب و «نگاه اول» را بخوان. ظاهر بد یعنی احتمال خراب بودن زیاد است."],
	["۲) قیمت بده یا بی‌خیال شو", "تا وقتی قیمت نداده‌ای، بی‌خیال شدن رایگان است. اگر قیمت بدهی و ببازی، ورودی حراج می‌سوزد."],
	["۳) ببر و بفروش", "بعد از برد، خودت انتخاب می‌کنی: فروش فوری، تمیزکاری، بازسازی لات خراب، فروش به مشتری، ویترین یا معاملهٔ خطرناک."],
	["۴) حواست به پول باشد", "برنده ۳٪ کارمزد حراج می‌دهد. اگر پولت کم شود ورشکست می‌شوی و باید وام نجات بگیری."],
	["۵) جلو برو", "هدف فصل‌ها را کامل کن تا جایزه بگیری و فصل بعد باز شود. تا ۱۰ فصل و ۱۲۰ آیتم در انتظار توست."],
]


# ------------------------------------------------------------ راهنما

func _on_help_pressed() -> void:
	Sfx.play("click")
	_close_overlay()
	_overlay = _make_overlay(12)
	var dim := ColorRect.new()
	dim.color = BG_DIM
	_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	_overlay.add_child(margin)
	SafeArea.apply(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 30)
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	margin.add_child(card)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	card.add_child(layout)
	layout.add_child(_make_label("راهنمای حراج", &"Title", HORIZONTAL_ALIGNMENT_CENTER))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 10)
	scroll.add_child(text)
	for section in HELP_SECTIONS:
		var box := PanelContainer.new()
		box.theme_type_variation = &"SoftCard"
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		box.add_child(col)
		var heading := _make_label(section[0], &"Subheading")
		heading.add_theme_font_size_override("font_size", 22)
		heading.add_theme_color_override("font_color", TEAL)
		col.add_child(heading)
		var body := _make_label(section[1], &"Body")
		body.add_theme_font_size_override("font_size", 20)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(body)
		text.add_child(box)
	var close := _make_button("فهمیدم", &"PrimaryButton", Vector2(0, 68))
	close.pressed.connect(_close_overlay)
	layout.add_child(close)
	ScrollFix.apply(scroll)


const HELP_SECTIONS := [
	["لات را چطور بخوانم؟", "• ظاهر: سالم و خشک ۴٪ احتمال خرابی دارد، معمولی ۱۲٪، نم‌خورده ۲۸٪، پوسیده ۵۰٪.\n• برچسب: رسمی انبار ۸۵٪ راست است، فروشنده ۶۰٪، قدیمی ۴۵٪، مشکوک فقط ۲۰٪.\n• وزن: وزن واقعی است. وزن خالی ظرف‌ها: چمدان ۱٫۵، جعبهٔ عتیقه ۱٫۸، صندوقچه ۲٫۶، صندوق امانات ۴٫۵، صندوق بار ۶٫۵، انبار ۹ کیلو.\n• نگاه اول: همیشه راست است و یکی از آیتم‌های داخل لات را می‌گوید.\n• اگر لات با سفارش مشتری جور باشد، زیر «نگاه اول» نوشته می‌شود."],
	["لات خراب و ضرر", "بعضی لات‌ها خراب یا بدل‌اند و ارزش واقعی‌شان فقط ۲۸٪ تا ۴۵٪ ارزش اسمی است.\nبی‌خیال شدن قبل از اولین قیمت هیچ هزینه‌ای ندارد. بعد از باخت یا خرید لات خراب، کادر «چرا؟» می‌گوید کدام سرنخ چه می‌گفت."],
	["قیمت دادن و کارمزد", "هر لات یک ورودی حراج دارد (۲٪ ارزش اسمی، بین ۲٬۰۰۰ تا ۱۲٬۰۰۰ تومان). این پول با اولین قیمتت کم می‌شود؛ اگر ببری برمی‌گردد، اگر ببازی می‌سوزد.\nبرندهٔ لات ۳٪ قیمت نهایی را به‌عنوان کارمزد حراج می‌دهد.\nپله‌های قیمت را رقیب‌ها و تو یکی‌یکی بالا می‌برید؛ هر کس بالاترین قیمت را داد، لات مال اوست."],
	["بعد از برد چه کنم؟", "• فروش فوری: ۸۵٪ ارزش واقعی، همان لحظه.\n• تمیزکاری: هزینه ۱۴٪ ارزش اسمی؛ لات سالم ۱۱۲٪ و لات خراب ۹۵٪ ارزش واقعی می‌دهد.\n• بازسازی: فقط برای لات خراب. هزینه ۱۶٪ ارزش اسمی و بعد فروش با ۸۸٪ ارزش اسمی (خیلی بهتر از فروش خراب).\n• فروش به مشتری: اگر لات آیتمی از سفارش مشتری داشته باشد، ۱۴۵٪ ارزش واقعی + پاداش سفارش. سفارش تازه جایش می‌آید.\n• ویترین: ۱۲۰٪ ارزش واقعی، ولی پولش در شروع دور بعد می‌رسد و فقط ۲ قلم جا دارد.\n• معاملهٔ خطرناک: نقد؛ ۶۵٪ احتمال ۱۳۵٪ ارزش واقعی، ۳۵٪ احتمال برگشت جنس و فقط ۳۵٪."],
	["سفارش مشتری‌ها", "سه سفارش فعال داری. هر سفارش یک دستهٔ کالا می‌خواهد (فرش، ظروف و زیورآلات، ساعت، کتاب و قاب، لوازم برقی و مکانیکی، وسایل خانه).\nهر لات که آیتمی از آن دسته داشته باشد، موقع فروش دکمهٔ «فروش به مشتری» می‌گیرد: ۱۴۵٪ ارزش واقعی + پاداش نقدی و تجربه."],
	["رقبا، کینه و معامله", "در منو «شناخت رقبا» را بزن. هر شش رقیب عادت، لحن و سقف خودشان را دارند:\nخانم دقیقی (حسابگر): حدود ۴۴–۵۸٪، دو پله نمی‌پرد.\nبهرام تنددست (عجول): حدود ۵۴–۶۸٪، گاهی دو پله می‌پرد و زود ول می‌کند.\nمشدی رمضون (کلک‌زن): حدود ۴۶–۶۰٪، بعضی لات‌ها ۰ تا ۲ بار الکی قیمت را بالا می‌برد.\nاستاد مقدم (عتیقه‌شناس): از فصل ۳ روی عتیقه‌ها و صندوق‌ها، حدود ۶۶–۸۰٪.\nجواد دمدمی (دمدمی): از فصل ۶، هر لات بین ۵۰–۸۶٪ و حالش عوض می‌شود.\nحاج قنبر (سرمایه‌دار): از فصل ۸ روی صندوق‌های گران، حدود ۶۰–۷۶٪ و بلوف نمی‌زند.\nرفتار هر رقیب هر لات فرق دارد: تعداد پیشنهاد، زمان کنار کشیدن، پرش قیمت و سقفش کمی بالا و پایین می‌رود؛ پس با شمردن یک الگو نمی‌شود برد.\nکینه: هر بار از رقیبی ببری، دفعهٔ بعد سقفش ۱٫۵٪ بالاتر می‌رود (تا ۵ پله). اگر او لات را ببرد، کینه‌اش کم می‌شود. سقف هیچ رقیبی از ۸۶٪ تخمینش بیشتر نمی‌شود.\nمعامله: هر رقیب سرمایه، بردها و کلکسیون زنده دارد. می‌توانی از او بخری یا به او بفروشی؛ او بر اساس ارزش قلم، علاقه‌اش به آن دسته، کینه و سرمایه‌اش قبول یا رد می‌کند. رقبا هم خودشان به تو پیشنهاد می‌دهند."],
	["پول، بلیط و ورشکستگی", "هر دور ۱ بلیط می‌خواهد؛ هر ۳۰ دقیقه یک بلیط شارژ می‌شود (تا ۵). خروج وسط دور بلیط را برنمی‌سوزاند.\n۱۰٪ سود خالص به قلک پس‌انداز می‌رود و هر وقت خواستی می‌توانی برداشتش کنی.\nقیمت بلیط و ابزار در فروشگاه با فصل فعال بالا می‌رود.\nاگر پولت زیر ۵٬۰۰۰ تومان برسد ورشکست می‌شوی و باید وام نجات بگیری: ۲۰٬۰۰۰ تومان نقد و ۲۵٬۰۰۰ تومان قرض که از هر فروش ۲۰٪ کم می‌شود."],
	["ابزارها", "اشعهٔ ایکس: همهٔ آیتم‌ها و سالم یا خراب بودن لات را نشان می‌دهد.\nذره‌بین: فقط می‌گوید لات سالم است یا خراب.\nهر دو را با پول داخل بازی از فروشگاه بخر؛ پول واقعی وجود ندارد."],
	["فصل‌ها", "بازی ۱۰ فصل دارد و در هر فصل لات‌ها، رقبا و هدف‌ها سخت‌تر می‌شوند. فصل بعد وقتی باز می‌شود که فصل قبل را تمام کرده باشی و مرحله‌ات کافی باشد:\n۱) بازار محله  •  ۲) انبارهای جنوب شهر  •  ۳) حراج عتیقه‌فروش‌ها  •  ۴) حراج شبانهٔ بندر  •  ۵) مزایدهٔ عمارت قدیمی\n۶) استاد حراج  •  ۷) گنجینهٔ زیرشیروانی  •  ۸) بازار عتیقهٔ شهر  •  ۹) مزایدهٔ بارِ بندر  •  ۱۰) شب طلایی حراج."],
]


# ------------------------------------------------------------ تنظیمات

func _on_settings_pressed() -> void:
	Sfx.play("click")
	_close_overlay()
	_overlay = _make_overlay(12)
	var dim := ColorRect.new()
	dim.color = BG_DIM
	_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	card.custom_minimum_size = Vector2(560, 0)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)
	box.add_child(_make_label("تنظیمات", &"Title", HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(_make_toggle_row("موسیقی پس‌زمینه", "music"))
	box.add_child(_make_toggle_row("صدای افکت‌ها", "sfx"))
	box.add_child(_make_toggle_row("لرزش گوشی", "vibrate"))
	var tutorial_btn := _make_button("دیدن دوبارهٔ آموزش اول بازی", &"TabButton", Vector2(0, 60))
	tutorial_btn.pressed.connect(_show_tutorial)
	box.add_child(tutorial_btn)
	var reset := _make_button("شروع دوباره از اول (پاک کردن ذخیره)", &"GhostButton", Vector2(0, 60))
	reset.add_theme_color_override("font_color", RED)
	reset.pressed.connect(_on_reset_pressed)
	box.add_child(reset)
	var close := _make_button("بستن", &"PrimaryButton", Vector2(0, 68))
	close.pressed.connect(_close_overlay)
	box.add_child(close)


func _make_toggle_row(title: String, key: String) -> Control:
	var row := PanelContainer.new()
	row.theme_type_variation = &"SoftCard"
	var line := HBoxContainer.new()
	row.add_child(line)
	var label := _make_label(title, &"BodyMedium")
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(label)
	var toggle := CheckButton.new()
	toggle.button_pressed = bool(GameState.settings.get(key, true))
	toggle.text = "روشن" if toggle.button_pressed else "خاموش"
	toggle.pressed.connect(func() -> void:
		var value := toggle.button_pressed
		toggle.text = "روشن" if value else "خاموش"
		GameState.set_setting(key, value)
		Sfx.play("click")
	)
	line.add_child(toggle)
	return row


func _on_reset_pressed() -> void:
	_close_confirm_reset()
	_confirm_reset_overlay = Control.new()
	add_child(_confirm_reset_overlay)
	_confirm_reset_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_reset_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_reset_overlay.z_index = 30
	var dim := ColorRect.new()
	dim.color = BG_DIM
	_confirm_reset_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_confirm_reset_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	card.custom_minimum_size = Vector2(560, 0)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	var label := _make_label("همهٔ پیشرفت بازی (پول، فصل‌ها، کلکسیون و دستاوردها) پاک می‌شود. مطمئنی؟", &"Body", HORIZONTAL_ALIGNMENT_CENTER)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var yes := _make_button("بله، پاک کن", &"AccentButton", Vector2(220, 62))
	yes.pressed.connect(_on_reset_confirm_yes)
	row.add_child(yes)
	var no := _make_button("بی‌خیال", &"GhostButton", Vector2(180, 62))
	no.pressed.connect(_close_confirm_reset)
	row.add_child(no)


func _on_reset_confirm_yes() -> void:
	_close_confirm_reset()
	GameState.debug_reset_save()
	_close_overlay()
	_refresh_all()
	_check_bankrupt()


func _close_confirm_reset() -> void:
	if is_instance_valid(_confirm_reset_overlay):
		remove_child(_confirm_reset_overlay)
		_confirm_reset_overlay.queue_free()
	_confirm_reset_overlay = null


# ------------------------------------------------------------ کمک‌کننده‌های رابط

const BG_DIM := Color(0.17, 0.13, 0.09, 0.55)


func _make_overlay(z: int) -> Control:
	var overlay := Control.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = z
	return overlay


func _close_overlay() -> void:
	if _overlay != null and is_instance_valid(_overlay):
		remove_child(_overlay)
		_overlay.queue_free()
	_overlay = null


func _make_label(text: String, variation: StringName = &"Body", align: int = -1) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	if align >= 0:
		label.horizontal_alignment = align
	return label


func _make_button(text: String, variation: StringName, min_size: Vector2 = Vector2(0, 62)) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.custom_minimum_size = min_size
	return button
