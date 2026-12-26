extends Control
## صحنهٔ «شناخت رقبا»: هر رقیب با لقب، عادت‌ها، وضعیت زنده (سرمایه، بردها، کلکسیون و کینه)،
## خلاصهٔ رفتار دور قبل و بخش معامله: پیشنهادهای رقبا به بازیکن و پیشنهاد خرید/فروش بازیکن به هر رقیب.

const INK := Color("#2C2A27")
const MUTED := Color("#7B7265")
const GOLD_TEXT := Color("#A9691A")
const TEAL := Color("#147D74")
const RED := Color("#B3412F")
const GREEN := Color("#2E8B57")
const SOFT_BG := Color("#F3EEE4")
const ORDER := ["calc", "hasty", "trick", "collector", "moody", "whale"]

@onready var _offers_box: VBoxContainer = %OffersBox
@onready var _trade_status: Label = %TradeStatusLabel

var _player_has_items := false

# --- پوشش معامله ---
var _trade_overlay: Control = null
var _trade_persona := ""
var _trade_kind := "buy"
var _trade_item_id := ""
var _trade_price := 0
var _trade_items: Array = []
var _trade_price_label: Label = null
var _trade_item_label: Label = null
var _trade_result_label: Label = null
var _trade_item_buttons := {}


func _ready() -> void:
	Backdrop.attach(self, "menu")
	Sfx.play_music("menu")
	SafeArea.apply($Content)
	%BackButton.pressed.connect(_go_back)
	GameState.ensure_rival_economy()
	GameState.ensure_rival_offers()
	GameState.rivals_changed.connect(_on_rivals_changed)
	_refresh()


func _go_back() -> void:
	Sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if is_instance_valid(_trade_overlay) and _trade_overlay != null:
		_close_trade_overlay()
	else:
		_go_back()


func _on_rivals_changed() -> void:
	if not is_inside_tree():
		return
	if is_instance_valid(_trade_overlay) and _trade_overlay != null:
		return
	_refresh()


func _refresh() -> void:
	var player_stage := 1 + int(GameState.player_wins / 3)
	%StageLabel.text = "مرحلهٔ تو: %s  •  مرحلهٔ مشدی رمضون: %s" % [
		Fmt.fa_digits(str(player_stage)), Fmt.fa_digits(str(GameState.trickster_level()))]
	_player_has_items = not GameState.player_owned_items().is_empty()
	_build_offers()
	for child in %List.get_children():
		%List.remove_child(child)
		child.queue_free()
	for persona in ORDER:
		%List.add_child(_build_card(persona))
	ScrollFix.apply($Content/Column/Scroll)


# ------------------------------------------------------------ پیشنهادهای رقبا به بازیکن

func _build_offers() -> void:
	for child in _offers_box.get_children():
		_offers_box.remove_child(child)
		child.queue_free()
	var head := _make_label("پیشنهادهای رقبا به تو", &"Subheading")
	head.add_theme_font_size_override("font_size", 21)
	head.add_theme_color_override("font_color", TEAL)
	_offers_box.add_child(head)
	if GameState.rival_offers.is_empty():
		var hint := _make_label("الان پیشنهادی نیست. بعد از هر دور، رقبا ممکن است بخواهند از تو بخرند یا به تو بفروشند.", &"Small")
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_offers_box.add_child(hint)
		return
	for offer in GameState.rival_offers:
		_offers_box.add_child(_build_offer_row(offer))


func _build_offer_row(offer: Dictionary) -> Control:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _flat_style(SOFT_BG, 14, 12, 8))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	row.add_child(box)
	var text := _make_label(GameState.rival_offer_text(offer), &"BodyMedium")
	text.add_theme_font_size_override("font_size", 18)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	box.add_child(buttons)
	var offer_id := int(offer.get("id", 0))
	var accept := _make_button("قبول", &"SmallButton", Vector2(120, 50))
	accept.pressed.connect(_on_offer_accept.bind(offer_id))
	buttons.add_child(accept)
	var reject := _make_button("رد", &"GhostButton", Vector2(100, 50))
	reject.pressed.connect(_on_offer_reject.bind(offer_id))
	buttons.add_child(reject)
	return row


func _on_offer_accept(offer_id: int) -> void:
	var res := GameState.accept_rival_offer(offer_id)
	if bool(res.get("accepted", false)):
		Sfx.play("coin")
		Sfx.vibrate(20)
		_set_status(str(res.get("reply", "قبول شد.")), GREEN)
	else:
		Sfx.play("pass")
		_set_status(str(res.get("reply", "نشد.")), RED)
	_refresh()


func _on_offer_reject(offer_id: int) -> void:
	Sfx.play("click")
	if GameState.reject_rival_offer(offer_id):
		_set_status("رد کردی. پیشنهاد از فهرست برداشته شد.", MUTED)
	_refresh()


func _set_status(text: String, color: Color) -> void:
	if _trade_status == null:
		return
	_trade_status.visible = text != ""
	_trade_status.text = text
	_trade_status.add_theme_color_override("font_color", color)


# ------------------------------------------------------------ کارت هر رقیب

func _cap_percent(persona: String) -> String:
	var info: Dictionary = Rivals.PERSONAS[persona]
	var lo := int(round(float(info["cap_min"]) * 100.0))
	var hi := int(round(float(info["cap_max"]) * 100.0))
	return "بین %s٪ تا %s٪ تخمین خودش (با فصل کمی بالاتر، ولی هیچ‌وقت بیشتر از ۸۶٪)" % [
		Fmt.fa_digits(str(lo)), Fmt.fa_digits(str(hi))]


func _build_card(persona: String) -> Control:
	var info: Dictionary = Rivals.PERSONAS[persona]
	var st := GameState.rival_state_for(persona)
	var card := PanelContainer.new()
	card.name = "Rival_" + persona
	card.theme_type_variation = &"Card"

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)

	# سرکارت: آواتار + نام و لقب
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	box.add_child(header)
	var avatar := PanelContainer.new()
	avatar.custom_minimum_size = Vector2(52, 52)
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var circle := StyleBoxFlat.new()
	circle.bg_color = info["color"]
	circle.set_corner_radius_all(26)
	avatar.add_theme_stylebox_override("panel", circle)
	var initial := _make_label(str(info["initial"]), &"WhiteTitle", HORIZONTAL_ALIGNMENT_CENTER)
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	initial.add_theme_font_size_override("font_size", 24)
	avatar.add_child(initial)
	header.add_child(avatar)

	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", -2)
	header.add_child(titles)
	var name_label := _make_label(str(info["name"]), &"Heading")
	name_label.add_theme_font_size_override("font_size", 23)
	name_label.add_theme_color_override("font_color", info["color"])
	titles.add_child(name_label)
	var tag_label := _make_label("لقب: %s" % ("رقیب همیشگی • کلک‌زن" if persona == "trick" else str(info["tag"])), &"Caption")
	tag_label.add_theme_color_override("font_color", MUTED)
	titles.add_child(tag_label)

	# --- وضعیت زنده: سرمایه، بردها، کینه و کلکسیون
	var coins_label := _add_row(box, "سرمایهٔ فعلی", Fmt.toman(int(st["coins"])), INK)
	coins_label.name = "Coins_" + persona
	var grudge_now := GameState.grudge_of(persona)
	var summary_text := "بردها: %s  •  %s  •  معامله‌های موفق: %s" % [
		Fmt.fa_digits(str(int(st["wins"]))), GameState.grudge_text(persona),
		Fmt.fa_digits(str(int(st["trades"])))]
	_add_row(box, "خلاصهٔ وضعیت", summary_text, RED if grudge_now > 0 else INK)
	var col_label := _add_row(box, "کلکسیونش", GameState.rival_collection_text(persona), TEAL)
	col_label.name = "Collection_" + persona

	_add_row(box, "چطور بازی می‌کند", str(info["desc"]), INK)
	_add_row(box, "عادتش", str(info["hobby"]), INK)
	_add_row(box, "چیزی که لو می‌دهد", str(info["tell"]), GOLD_TEXT)
	_add_row(box, "چطور از او ببری", str(info["tip"]), TEAL)
	_add_row(box, "سقف قیمتش", _cap_percent(persona), MUTED)
	_add_row(box, "کینه‌اش از تو", GameState.grudge_text(persona) + (" — سقفش برای لات بعدی بالاتر می‌رود" if grudge_now > 0 else " — هر بار از او ببری، کینه‌ای می‌شود و سقفش بالاتر می‌رود"), RED if grudge_now > 0 else MUTED)

	var last_text := GameState.rival_last_round_text(persona)
	var last_box := PanelContainer.new()
	last_box.add_theme_stylebox_override("panel", _flat_style(SOFT_BG, 14, 12, 8))
	box.add_child(last_box)
	var last_label := _make_label("در دور قبل: " + (last_text if last_text != "" else "نبود."), &"Small")
	last_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	last_box.add_child(last_label)

	# --- دکمه‌های معامله
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	box.add_child(actions)
	var buy_btn := _make_button("خرید از این رقیب", &"SmallButton", Vector2(0, 52))
	buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_btn.name = "BuyButton_" + persona
	buy_btn.disabled = GameState.rival_collection_count(persona) <= 0
	buy_btn.pressed.connect(_open_trade.bind(persona, "buy"))
	actions.add_child(buy_btn)
	var sell_btn := _make_button("فروش به این رقیب", &"SmallButton", Vector2(0, 52))
	sell_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_btn.name = "SellButton_" + persona
	sell_btn.disabled = not _player_has_items
	sell_btn.pressed.connect(_open_trade.bind(persona, "sell"))
	actions.add_child(sell_btn)
	return card


func _add_row(parent: VBoxContainer, title: String, body: String, color: Color) -> Label:
	var head := _make_label(title, &"Caption")
	head.add_theme_color_override("font_color", MUTED)
	parent.add_child(head)
	var label := _make_label(body, &"BodyMedium")
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


# ------------------------------------------------------------ معامله با رقیب

func _open_trade(persona: String, kind: String) -> void:
	Sfx.play("click")
	_close_trade_overlay(true)
	var items: Array = GameState.rival_collection_items(persona) if kind == "buy" else GameState.player_owned_items()
	if items.is_empty():
		_set_status("چیزی برای معامله با این رقیب نیست.", MUTED)
		return
	_trade_persona = persona
	_trade_kind = kind
	_trade_items = items
	_trade_item_id = ""
	_trade_result_label = null
	_trade_overlay = Control.new()
	_trade_overlay.name = "TradeOverlay"
	add_child(_trade_overlay)
	_trade_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_trade_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_trade_overlay.z_index = 20
	var dim := ColorRect.new()
	dim.color = Color(0.17, 0.13, 0.09, 0.55)
	_trade_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_trade_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	card.custom_minimum_size = Vector2(640, 0)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var info: Dictionary = Rivals.PERSONAS[persona]
	var title := _make_label("خرید از %s" % info["name"] if kind == "buy" else "فروش به %s" % info["name"], &"Heading", HORIZONTAL_ALIGNMENT_CENTER)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", info["color"])
	box.add_child(title)
	var hint := _make_label("یک قلم انتخاب کن و قیمت بده. رقیب بر اساس ارزش قلم، علاقه‌اش به آن دسته، کینه و سرمایه‌اش قبول یا رد می‌کند.", &"Small")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 300)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list_box := VBoxContainer.new()
	list_box.name = "TradeList"
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 6)
	scroll.add_child(list_box)
	_trade_item_buttons.clear()
	for entry in items:
		var item: Dictionary = entry["item"]
		var count := int(entry["count"])
		var b := _make_button("", &"SmallButton", Vector2(0, 52))
		var text := "%s — ارزش: %s" % [_quote_name(str(item["name"])), Fmt.toman(int(item["value"]))]
		if count > 1:
			text += " — %s عدد" % Fmt.fa_digits(str(count))
		b.text = text
		b.pressed.connect(_select_trade_item.bind(str(entry["id"])))
		list_box.add_child(b)
		_trade_item_buttons[str(entry["id"])] = b

	_trade_item_label = _make_label("", &"BodyMedium")
	_trade_item_label.add_theme_font_size_override("font_size", 19)
	_trade_item_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_trade_item_label)

	var price_row := HBoxContainer.new()
	price_row.alignment = BoxContainer.ALIGNMENT_CENTER
	price_row.add_theme_constant_override("separation", 8)
	box.add_child(price_row)
	var minus := _make_button("− ۵٪", &"SmallButton", Vector2(110, 54))
	minus.pressed.connect(_adjust_trade_price.bind(-1))
	price_row.add_child(minus)
	_trade_price_label = _make_label("", &"Money", HORIZONTAL_ALIGNMENT_CENTER)
	_trade_price_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trade_price_label.add_theme_font_size_override("font_size", 24)
	price_row.add_child(_trade_price_label)
	var plus := _make_button("+ ۵٪", &"SmallButton", Vector2(110, 54))
	plus.pressed.connect(_adjust_trade_price.bind(1))
	price_row.add_child(plus)

	_trade_result_label = _make_label("", &"BodyMedium")
	_trade_result_label.name = "TradeResult"
	_trade_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trade_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_trade_result_label)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	box.add_child(buttons)
	var submit := _make_button("پیشنهاد بده", &"PrimaryButton", Vector2(0, 62))
	submit.name = "TradeSubmit"
	submit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	submit.pressed.connect(_submit_trade)
	buttons.add_child(submit)
	var close := _make_button("بستن", &"GhostButton", Vector2(130, 62))
	close.pressed.connect(_close_trade_overlay)
	buttons.add_child(close)
	ScrollFix.apply(scroll)
	_select_trade_item(str(items[0]["id"]))


func _trade_entry(item_id: String) -> Dictionary:
	for entry in _trade_items:
		if str(entry["id"]) == item_id:
			return entry
	return {}


func _select_trade_item(item_id: String) -> void:
	var entry := _trade_entry(item_id)
	if entry.is_empty():
		return
	_trade_item_id = item_id
	var item: Dictionary = entry["item"]
	var value := int(item["value"])
	if _trade_kind == "buy":
		_trade_price = GameState.rival_buy_floor(_trade_persona, item)
	else:
		_trade_price = maxi(1000, int(round(float(value) * Rivals.theme_interest(_trade_persona, str(item["theme"])) / 1000.0)) * 1000)
	if _trade_item_label != null:
		_trade_item_label.text = "انتخاب: %s — ارزش پایه: %s" % [_quote_name(str(item["name"])), Fmt.toman(value)]
	for id in _trade_item_buttons:
		var b := _trade_item_buttons[id] as Button
		b.theme_type_variation = &"TabButton" if id == item_id else &"SmallButton"
	_update_trade_price_label()


func _adjust_trade_price(steps: int) -> void:
	var entry := _trade_entry(_trade_item_id)
	if entry.is_empty():
		return
	var value := int(entry["item"]["value"])
	var step := maxi(1000, int(round(float(value) * 0.05 / 1000.0)) * 1000)
	_trade_price = maxi(1000, _trade_price + steps * step)
	Sfx.play("click")
	_update_trade_price_label()


func _update_trade_price_label() -> void:
	if _trade_price_label != null:
		_trade_price_label.text = Fmt.toman(_trade_price)


func _submit_trade() -> void:
	if _trade_item_id == "":
		return
	var res := GameState.propose_trade(_trade_persona, _trade_kind, _trade_item_id, _trade_price)
	if bool(res.get("accepted", false)):
		Sfx.play("coin")
		Sfx.vibrate(20)
		_set_status(str(res.get("reply", "قبول شد.")), GREEN)
		_close_trade_overlay()
	else:
		Sfx.play("pass")
		if _trade_result_label != null:
			_trade_result_label.text = str(res.get("reply", "رد شد."))
			_trade_result_label.add_theme_color_override("font_color", RED)


func _select_for_test(item_id: String, price: int) -> void:
	_select_trade_item(item_id)
	_trade_price = price
	_update_trade_price_label()


func _close_trade_overlay(skip_refresh: bool = false) -> void:
	if is_instance_valid(_trade_overlay) and _trade_overlay != null:
		remove_child(_trade_overlay)
		_trade_overlay.queue_free()
	_trade_overlay = null
	_trade_persona = ""
	_trade_item_id = ""
	_trade_items = []
	_trade_item_buttons.clear()
	_trade_price_label = null
	_trade_item_label = null
	_trade_result_label = null
	if not skip_refresh:
		_refresh()


# ------------------------------------------------------------ کمک‌کننده‌ها

func _make_label(text: String, variation: StringName = &"Body", align: int = -1) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	if align >= 0:
		label.horizontal_alignment = align
	return label


func _make_button(text: String, variation: StringName, min_size: Vector2 = Vector2(0, 56)) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.custom_minimum_size = min_size
	return button


func _quote_name(item_name: String) -> String:
	return item_name if item_name.contains("«") else "«%s»" % item_name


func _flat_style(bg: Color, radius: int, pad_h: int, pad_v: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.set_corner_radius_all(radius)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	return box
