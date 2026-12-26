extends Control
## صحنهٔ «رقبا»: هر رقیب با لقب، عادت‌ها، چیزی که لو می‌دهد، راه بردن از او، سقف تقریبی،
## کینه‌اش از بازیکن و خلاصهٔ رفتارش در دور قبل.

const INK := Color("#2C2A27")
const MUTED := Color("#7B7265")
const GOLD_TEXT := Color("#A9691A")
const TEAL := Color("#147D74")
const RED := Color("#B3412F")
const SOFT_BG := Color("#F3EEE4")
const ORDER := ["calc", "hasty", "trick", "collector", "moody", "whale"]


func _ready() -> void:
	Backdrop.attach(self, "menu")
	Sfx.play_music("menu")
	SafeArea.apply($Content)
	%BackButton.pressed.connect(_go_back)
	_refresh()


func _go_back() -> void:
	Sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()


func _refresh() -> void:
	# همان مرحلهٔ رقیب همیشگی که در منو نشان داده می‌شود (بر اساس لات‌های برده‌شده).
	var player_stage := 1 + int(GameState.player_wins / 3)
	%StageLabel.text = "مرحلهٔ تو: %s  •  مرحلهٔ مشدی رمضون: %s" % [
		Fmt.fa_digits(str(player_stage)), Fmt.fa_digits(str(GameState.trickster_level()))]
	for child in %List.get_children():
		%List.remove_child(child)
		child.queue_free()
	for persona in ORDER:
		%List.add_child(_build_card(persona))
	ScrollFix.apply($Content/Column/Scroll)


func _cap_percent(persona: String) -> String:
	var info: Dictionary = Rivals.PERSONAS[persona]
	var lo := int(round(float(info["cap_min"]) * 100.0))
	var hi := int(round(float(info["cap_max"]) * 100.0))
	return "بین %s٪ تا %s٪ تخمین خودش (با فصل کمی بالاتر، ولی هیچ‌وقت بیشتر از ۸۶٪)" % [
		Fmt.fa_digits(str(lo)), Fmt.fa_digits(str(hi))]


func _build_card(persona: String) -> Control:
	var info: Dictionary = Rivals.PERSONAS[persona]
	var card := PanelContainer.new()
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

	_add_row(box, "چطور بازی می‌کند", str(info["desc"]), INK)
	_add_row(box, "عادتش", str(info["hobby"]), INK)
	_add_row(box, "چیزی که لو می‌دهد", str(info["tell"]), GOLD_TEXT)
	_add_row(box, "چطور از او ببری", str(info["tip"]), TEAL)
	_add_row(box, "سقف قیمتش", _cap_percent(persona), MUTED)
	var grudge_now := GameState.grudge_of(persona)
	_add_row(box, "کینه‌اش از تو", GameState.grudge_text(persona) + (" — سقفش برای لات بعدی بالاتر می‌رود" if grudge_now > 0 else " — هر بار از او ببری، کینه‌ای می‌شود و سقفش بالاتر می‌رود"), RED if grudge_now > 0 else MUTED)

	var last_text := GameState.rival_last_round_text(persona)
	var last_box := PanelContainer.new()
	last_box.add_theme_stylebox_override("panel", _flat_style(SOFT_BG, 14, 12, 8))
	box.add_child(last_box)
	var last_label := _make_label("در دور قبل: " + (last_text if last_text != "" else "نبود."), &"Small")
	last_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	last_box.add_child(last_label)
	return card


func _add_row(parent: VBoxContainer, title: String, body: String, color: Color) -> void:
	var head := _make_label(title, &"Caption")
	head.add_theme_color_override("font_color", MUTED)
	parent.add_child(head)
	var label := _make_label(body, &"BodyMedium")
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)


func _make_label(text: String, variation: StringName = &"Body", align: int = -1) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	if align >= 0:
		label.horizontal_alignment = align
	return label


func _flat_style(bg: Color, radius: int, pad_h: int, pad_v: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.set_corner_radius_all(radius)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	return box
