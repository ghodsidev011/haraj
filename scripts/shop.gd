extends Control
## فروشگاه درون‌بازی: ابزار و بلیط با سکهٔ بازی خریده می‌شود. پرداخت واقعی وجود ندارد.

const UI_COLORS := {
	"ticket1": Color("#147D74"),
	"ticket3": Color("#0F655E"),
	"xray": Color("#C07A1E"),
	"lens": Color("#3F6FB5"),
}
const UI_LETTERS := {
	"ticket1": "ب",
	"ticket3": "۳",
	"xray": "ا",
	"lens": "ذ",
}

@onready var _coins_label: Label = %CoinsLabel
@onready var _tickets_label: Label = %TicketsLabel
@onready var _xray_label: Label = %XrayLabel
@onready var _lens_label: Label = %LensLabel
@onready var _piggy_label: Label = %PiggyLabel
@onready var _withdraw_piggy_button: Button = %WithdrawPiggyButton
@onready var _status_label: Label = %StatusLabel
@onready var _products_list: VBoxContainer = %ProductsList

var _confirm_overlay: Control = null
var _confirm_product_id := ""


func _ready() -> void:
	Backdrop.attach(self, "menu")
	Sfx.play_music("menu")
	SafeArea.apply($Content)
	%BackButton.pressed.connect(_go_back)
	_withdraw_piggy_button.pressed.connect(_on_withdraw_piggy_pressed)
	# با هر تغییر موجودی یا بلیط، قیمت‌ها و دکمه‌های محصولات هم دوباره ساخته می‌شوند تا
	# دکمهٔ غیرفعال یا قیمت کهنه نماند.
	GameState.coins_changed.connect(_refresh_all)
	GameState.tickets_changed.connect(_refresh_all)
	GameState.inventory_changed.connect(_refresh_all)
	_refresh_all()


func _go_back() -> void:
	Sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if is_instance_valid(_confirm_overlay) and _confirm_overlay != null:
		_close_confirm()
	else:
		_go_back()


# ------------------------------------------------------------ نمایش

func _refresh_all() -> void:
	_refresh_wallet()
	_refresh_products()


func _refresh_wallet() -> void:
	_coins_label.text = Fmt.toman(GameState.coins)
	_tickets_label.text = "بلیط: %s از %s" % [
		Fmt.fa_digits(str(GameState.tickets)), Fmt.fa_digits(str(GameState.MAX_TICKETS)),
	]
	_xray_label.text = "اشعهٔ ایکس: " + Fmt.fa_digits(str(GameState.xray))
	_lens_label.text = "ذره‌بین: " + Fmt.fa_digits(str(GameState.lens))
	_piggy_label.text = "قلک: " + Fmt.toman(GameState.piggy)
	_withdraw_piggy_button.visible = GameState.piggy > 0


func _refresh_products() -> void:
	for child in _products_list.get_children():
		_products_list.remove_child(child)
		child.queue_free()
	for product in GameState.PRODUCTS:
		_products_list.add_child(_make_product_card(product))
	ScrollFix.apply($Content/Column/Scroll)


func _make_product_card(product: Dictionary) -> Control:
	var id := str(product["id"])
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)

	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(62, 62)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var badge_box := StyleBoxFlat.new()
	badge_box.bg_color = UI_COLORS.get(id, Color("#147D74"))
	badge_box.set_corner_radius_all(16)
	badge.add_theme_stylebox_override("panel", badge_box)
	var letter := Label.new()
	letter.text = UI_LETTERS.get(id, "؟")
	letter.theme_type_variation = &"WhiteTitle"
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(letter)
	row.add_child(badge)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 2)
	row.add_child(info)

	var title := Label.new()
	title.text = str(product["title"])
	title.theme_type_variation = &"Heading"
	title.add_theme_font_size_override("font_size", 21)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(title)

	var desc := Label.new()
	desc.text = str(product["desc"])
	desc.theme_type_variation = &"Small"
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(desc)

	var button := Button.new()
	button.theme_type_variation = &"AccentButton"
	button.custom_minimum_size = Vector2(192, 64)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var block_reason := GameState.product_block_reason(id)
	if block_reason != "":
		button.text = block_reason
		button.disabled = true
	else:
		button.text = Fmt.toman(GameState.product_price(id))
		button.pressed.connect(_open_confirm.bind(id))
	row.add_child(button)
	return card


# ------------------------------------------------------------ خرید با سکهٔ بازی

func _open_confirm(product_id: String) -> void:
	Sfx.play("click")
	_close_confirm()
	var product := {}
	for p in GameState.PRODUCTS:
		if p["id"] == product_id:
			product = p
	if product.is_empty():
		return
	_confirm_product_id = product_id

	_confirm_overlay = Control.new()
	add_child(_confirm_overlay)
	_confirm_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_overlay.z_index = 10

	var dim := ColorRect.new()
	dim.color = Color(0.17, 0.16, 0.15, 0.45)
	_confirm_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	_confirm_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	card.custom_minimum_size = Vector2(580, 0)
	center.add_child(card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	card.add_child(box)

	var title := Label.new()
	title.text = "خرید با پول بازی"
	title.theme_type_variation = &"Heading"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var item := Label.new()
	item.text = "%s — %s" % [product["title"], Fmt.toman(GameState.product_price(product_id))]
	item.theme_type_variation = &"BodyMedium"
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(item)

	var note := Label.new()
	note.text = "بعد از خرید، %s از پولت کم می‌شود و %s می‌ماند." % [
		Fmt.toman(GameState.product_price(product_id)), Fmt.toman(GameState.coins - GameState.product_price(product_id))]
	note.theme_type_variation = &"Small"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(buttons)

	var confirm := Button.new()
	confirm.text = "بخر"
	confirm.theme_type_variation = &"AccentButton"
	confirm.custom_minimum_size = Vector2(220, 64)
	confirm.pressed.connect(_on_confirm_buy)
	buttons.add_child(confirm)

	var cancel := Button.new()
	cancel.text = "بی‌خیال"
	cancel.theme_type_variation = &"GhostButton"
	cancel.custom_minimum_size = Vector2(170, 64)
	cancel.pressed.connect(_close_confirm)
	buttons.add_child(cancel)


func _on_confirm_buy() -> void:
	var product_id := _confirm_product_id
	_close_confirm()
	var result := GameState.buy_product(product_id)
	if bool(result["ok"]):
		Sfx.play("coin")
		Sfx.vibrate(20)
		_show_status(str(result["message"]), true)
	else:
		Sfx.play("pass")
		_show_status(str(result["message"]), false)


func _close_confirm() -> void:
	if is_instance_valid(_confirm_overlay):
		remove_child(_confirm_overlay)
		_confirm_overlay.queue_free()
	_confirm_overlay = null


func _on_withdraw_piggy_pressed() -> void:
	var amount := GameState.withdraw_piggy()
	if amount > 0:
		Sfx.play("coin")
		_show_status("قلک خالی شد: %s به پولت اضافه شد." % Fmt.toman(amount), true)


func _show_status(message: String, success: bool) -> void:
	_status_label.text = message
	_status_label.visible = message != ""
	_status_label.add_theme_color_override("font_color", Color("#0F655E") if success else Color("#C9463D"))
