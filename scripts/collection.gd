extends Control
## دفترچهٔ کلکسیون: هر آیتمی که در حراج می‌بری این‌جا ثبت می‌شود.
## تب «کمیاب‌ها» آیتم‌های کمیاب و افسانه‌ای را جدا نشان می‌دهد. با لمس هر آیتم جزئیات باز می‌شود.

const RARITY_RANK := {"common": 0, "special": 1, "rare": 2, "legendary": 3}
const INK := Color("#2C2A27")
const MUTED := Color("#7B7265")
const SOFT_BG := Color("#F3EEE4")

@onready var _count_label: Label = %CountLabel
@onready var _progress_bar: ProgressBar = %ProgressBar
@onready var _all_tab: Button = %AllTab
@onready var _rare_tab: Button = %RareTab
@onready var _hint_label: Label = %HintLabel
@onready var _grid: GridContainer = %Grid

var _show_rare := false
var _detail_overlay: Control = null


func _ready() -> void:
	Backdrop.attach(self, "menu")
	Sfx.play_music("menu")
	SafeArea.apply($Content)
	%BackButton.pressed.connect(_go_back)
	_all_tab.pressed.connect(_on_tab_pressed.bind(false))
	_rare_tab.pressed.connect(_on_tab_pressed.bind(true))
	_refresh()


func _go_back() -> void:
	Sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if is_instance_valid(_detail_overlay) and _detail_overlay != null:
		_close_detail()
	elif _show_rare:
		_show_rare = false
		_refresh()
	else:
		_go_back()


func _on_tab_pressed(show_rare: bool) -> void:
	if _show_rare == show_rare:
		return
	Sfx.play("click")
	_show_rare = show_rare
	_refresh()


func _refresh() -> void:
	_all_tab.text = "همه (%s از %s)" % [
		Fmt.fa_digits(str(GameState.discovered_count())),
		Fmt.fa_digits(str(GameState.total_items())),
	]
	_rare_tab.text = "کمیاب‌ها (%s از %s)" % [
		Fmt.fa_digits(str(GameState.discovered_rare_count())),
		Fmt.fa_digits(str(GameState.rare_items().size())),
	]
	_all_tab.theme_type_variation = &"TabButton" if _show_rare else &"SmallButton"
	_rare_tab.theme_type_variation = &"SmallButton" if _show_rare else &"TabButton"
	_progress_bar.max_value = GameState.total_items()
	_progress_bar.value = GameState.discovered_count()

	if _show_rare:
		_count_label.text = "%s از %s" % [
			Fmt.fa_digits(str(GameState.discovered_rare_count())),
			Fmt.fa_digits(str(GameState.rare_items().size())),
		]
		_hint_label.text = "آیتم‌های کمیاب آبی و افسانه‌ای‌ها نارنجی‌اند. روی هر آیتم بزن تا جزئیاتش را ببینی."
	else:
		_count_label.text = "%s از %s" % [
			Fmt.fa_digits(str(GameState.discovered_count())),
			Fmt.fa_digits(str(GameState.total_items())),
		]
		_hint_label.text = "هر آیتمی که در حراج ببری این‌جا ثبت می‌شود. روی آیتم بزن تا جزئیاتش را ببینی."

	var list: Array = GameState.rare_items() if _show_rare else GameState.items.duplicate()
	list.sort_custom(_compare_items)

	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	for item in list:
		_grid.add_child(_make_cell(item))


func _compare_items(a: Dictionary, b: Dictionary) -> bool:
	# اول آیتم‌های پیدا نشده، بعد پیدا شده‌ها؛ و کمیاب‌ترها بالاتر.
	var owned_a := GameState.owned_count(str(a["id"])) > 0
	var owned_b := GameState.owned_count(str(b["id"])) > 0
	if owned_a != owned_b:
		return owned_a
	var rank_a := int(RARITY_RANK.get(a["rarity"], 0))
	var rank_b := int(RARITY_RANK.get(b["rarity"], 0))
	if rank_a != rank_b:
		return rank_a > rank_b
	return int(a["value"]) > int(b["value"])


func _make_cell(item: Dictionary) -> Control:
	var owned_count := GameState.owned_count(str(item["id"]))
	var owned := owned_count > 0

	var cell := PanelContainer.new()
	cell.theme_type_variation = &"Card"
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.mouse_filter = Control.MOUSE_FILTER_STOP
	cell.gui_input.connect(_on_cell_input.bind(item))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(box)

	var art_box := Control.new()
	art_box.custom_minimum_size = Vector2(0, 102)
	art_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(art_box)
	var art := ItemArt.new()
	art_box.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.setup(item, owned)
	if not owned:
		var mark := Label.new()
		art_box.add_child(mark)
		mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mark.text = "؟"
		mark.theme_type_variation = &"Title"
		mark.add_theme_font_size_override("font_size", 44)
		mark.add_theme_color_override("font_color", Color(0.17, 0.16, 0.15, 0.45))
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var name_label := Label.new()
	name_label.text = str(item["name"]) if owned else "ناشناخته"
	name_label.theme_type_variation = &"BodyMedium" if owned else &"Muted"
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size = Vector2(0, 48)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_label)

	var rarity := str(item["rarity"])
	var rarity_label := Label.new()
	rarity_label.text = Fmt.rarity_label(rarity) if owned else "پیدا نشده"
	rarity_label.theme_type_variation = &"Caption"
	rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rarity_label.add_theme_color_override("font_color", Fmt.rarity_color(rarity) if owned else Color("#A79E90"))
	rarity_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(rarity_label)

	if owned:
		var count_label := Label.new()
		count_label.text = "%s بار پیدا شد" % Fmt.fa_digits(str(owned_count))
		count_label.theme_type_variation = &"Tiny"
		count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(count_label)
	return cell


func _on_cell_input(event: InputEvent, item: Dictionary) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_open_detail(item)
	elif event is InputEventScreenTouch and event.pressed:
		_open_detail(item)


func _open_detail(item: Dictionary) -> void:
	Sfx.play("click")
	_close_detail()
	var owned_count := GameState.owned_count(str(item["id"]))
	var owned := owned_count > 0
	_detail_overlay = Control.new()
	add_child(_detail_overlay)
	_detail_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_detail_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_detail_overlay.z_index = 10

	var dim := ColorRect.new()
	dim.color = Color(0.17, 0.16, 0.15, 0.45)
	_detail_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_detail_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	card.custom_minimum_size = Vector2(560, 0)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)

	var art := ItemArt.new()
	art.custom_minimum_size = Vector2(0, 150)
	art.setup(item, owned)
	box.add_child(art)

	var title := Label.new()
	title.text = str(item["name"]) if owned else "آیتم ناشناخته"
	title.theme_type_variation = &"Heading"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)

	var rarity := Label.new()
	rarity.text = "%s  •  %s" % [Fmt.rarity_label(str(item["rarity"])), str(item["theme"])]
	rarity.theme_type_variation = &"Caption"
	rarity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rarity.add_theme_color_override("font_color", Fmt.rarity_color(str(item["rarity"])) if owned else MUTED)
	box.add_child(rarity)

	if owned:
		var stats := Label.new()
		stats.text = "ارزش: %s  •  وزن: %s کیلوگرم\n%s بار پیدا شده" % [
			Fmt.toman(int(item["value"])), Fmt.decimal(float(item["weight"])), Fmt.fa_digits(str(owned_count))]
		stats.theme_type_variation = &"BodyMedium"
		stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(stats)
	else:
		var unknown := Label.new()
		unknown.text = "هنوز پیدایش نکردی. در حراج بگرد و پیدایش کن."
		unknown.theme_type_variation = &"Small"
		unknown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		unknown.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(unknown)

	if owned:
		var hint_box := PanelContainer.new()
		hint_box.add_theme_stylebox_override("panel", _flat_style(SOFT_BG, 14, 12, 8))
		box.add_child(hint_box)
		var hint := Label.new()
		hint.text = "«%s»" % str(item["hint"])
		hint.theme_type_variation = &"Body"
		hint.add_theme_font_size_override("font_size", 18)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint_box.add_child(hint)

	var close := Button.new()
	close.text = "بستن"
	close.theme_type_variation = &"PrimaryButton"
	close.custom_minimum_size = Vector2(0, 62)
	close.add_theme_font_size_override("font_size", 23)
	close.pressed.connect(_close_detail)
	box.add_child(close)


func _close_detail() -> void:
	if is_instance_valid(_detail_overlay):
		remove_child(_detail_overlay)
		_detail_overlay.queue_free()
	_detail_overlay = null


func _flat_style(bg: Color, radius: int, pad_h: int, pad_v: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.set_corner_radius_all(radius)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	return box
