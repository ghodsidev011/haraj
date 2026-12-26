extends Control
## صحنهٔ «فصل‌ها و هدف‌ها»: ده فصل با هدف و جایزه، و دستاوردهای بلندمدت + آمار کلی.

const INK := Color("#2C2A27")
const MUTED := Color("#7B7265")
const GREEN := Color("#2E8B57")
const RED := Color("#C9463D")
const GOLD_TEXT := Color("#A9691A")
const TEAL := Color("#147D74")
const SOFT_BG := Color("#F3EEE4")

@onready var _level_label: Label = %LevelLabel
@onready var _chapters_tab: Button = %ChaptersTab
@onready var _achievements_tab: Button = %AchievementsTab
@onready var _hint_label: Label = %HintLabel
@onready var _status_label: Label = %StatusLabel
@onready var _list: VBoxContainer = %List

var _tab := "chapters"


func _ready() -> void:
	Backdrop.attach(self, "menu")
	Sfx.play_music("menu")
	SafeArea.apply($Content)
	%BackButton.pressed.connect(_go_back)
	_chapters_tab.pressed.connect(_on_tab_pressed.bind("chapters"))
	_achievements_tab.pressed.connect(_on_tab_pressed.bind("achievements"))
	_tab = GameState.progress_tab if GameState.progress_tab in ["chapters", "achievements"] else "chapters"
	_refresh()


func _go_back() -> void:
	Sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()


func _on_tab_pressed(tab: String) -> void:
	if _tab == tab:
		return
	Sfx.play("click")
	_tab = tab
	_refresh()


func _refresh() -> void:
	_level_label.text = "مرحلهٔ %s" % Fmt.fa_digits(str(GameState.level))
	_chapters_tab.theme_type_variation = &"SmallButton" if _tab == "chapters" else &"TabButton"
	_achievements_tab.theme_type_variation = &"SmallButton" if _tab == "achievements" else &"TabButton"
	_status_label.visible = false
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	if _tab == "chapters":
		_hint_label.text = "فصل بعد وقتی باز می‌شود که فصل قبلی را تمام کنی و مرحله‌ات کافی باشد. هر فصل لات‌ها و رقبای خودش را دارد."
		for chapter in Chapters.LIST:
			_list.add_child(_build_chapter_card(chapter))
	else:
		_hint_label.text = "دستاوردها خودشان باز می‌شوند و جایزه‌شان به پولت اضافه می‌شود."
		var done_count := 0
		for def in GameState.ACHIEVEMENTS:
			if GameState.achievements.has(def["id"]):
				done_count += 1
		_list.add_child(_build_achievements_summary(done_count))
		for def in GameState.ACHIEVEMENTS:
			_list.add_child(_build_achievement_card(def))
	ScrollFix.apply($Content/Column/Scroll)


# ------------------------------------------------------------ فصل‌ها

func _build_chapter_card(chapter: Dictionary) -> Control:
	var id := int(chapter["id"])
	var unlocked := GameState.is_chapter_unlocked(id)
	var done := GameState.chapter_done.has(str(id))
	var active := GameState.chapter_active == id
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	card.modulate = Color(1, 1, 1, 1) if unlocked else Color(1, 1, 1, 0.68)
	if active and not done:
		card.add_theme_stylebox_override("panel", _flat_style(Color("#FFFFFF"), 22, 18, 16, chapter["color"], 3))

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	card.add_child(box)

	# سرکارت
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	box.add_child(header)
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(52, 52)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = chapter["color"] if unlocked else Color("#B7AEA0")
	badge_style.set_corner_radius_all(14)
	badge.add_theme_stylebox_override("panel", badge_style)
	var badge_label := _make_label(Fmt.fa_digits(str(id)), &"WhiteTitle", HORIZONTAL_ALIGNMENT_CENTER)
	badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge_label.add_theme_font_size_override("font_size", 25)
	badge.add_child(badge_label)
	header.add_child(badge)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", -2)
	header.add_child(titles)
	var title := _make_label(str(chapter["title"]), &"Heading")
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", chapter["color"] if unlocked else MUTED)
	titles.add_child(title)
	var subtitle := _make_label(str(chapter["subtitle"]), &"Small")
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	titles.add_child(subtitle)
	if active and not done:
		var chip := _make_label("فصل فعلی", &"Caption", HORIZONTAL_ALIGNMENT_RIGHT)
		chip.add_theme_color_override("font_color", TEAL)
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		header.add_child(chip)
	elif done:
		var chip_done := _make_label("تمام شد", &"Caption", HORIZONTAL_ALIGNMENT_RIGHT)
		chip_done.add_theme_color_override("font_color", GREEN)
		chip_done.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		header.add_child(chip_done)

	# هدف‌ها
	if not unlocked:
		var lock_label := _make_label("قفل است — " + GameState.chapter_lock_reason(id), &"Caption")
		lock_label.add_theme_color_override("font_color", MUTED)
		lock_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(lock_label)
	else:
		for goal in GameState.chapter_goals(id):
			var goal_box := VBoxContainer.new()
			goal_box.add_theme_constant_override("separation", 2)
			box.add_child(goal_box)
			var row := HBoxContainer.new()
			goal_box.add_child(row)
			var g_title := _make_label("• %s%s" % [goal["title"], " — انجام شد" if bool(goal["done"]) else ""], &"BodyMedium")
			g_title.add_theme_font_size_override("font_size", 18)
			g_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			g_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if bool(goal["done"]):
				g_title.add_theme_color_override("font_color", GREEN)
			row.add_child(g_title)
			var g_progress := _make_label("%s از %s" % [
				Fmt.fa_digits(str(int(goal["progress"]))), Fmt.fa_digits(str(int(goal["target"])))], &"Caption")
			g_progress.add_theme_color_override("font_color", GREEN if bool(goal["done"]) else MUTED)
			row.add_child(g_progress)
			var bar := ProgressBar.new()
			bar.min_value = 0
			bar.max_value = int(goal["target"])
			bar.value = int(goal["progress"])
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(0, 10)
			goal_box.add_child(bar)

	var reward := _make_label("جایزهٔ فصل: " + GameState.chapter_reward_text(chapter), &"Caption")
	reward.add_theme_color_override("font_color", GOLD_TEXT if unlocked else MUTED)
	reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(reward)

	# دکمهٔ اقدام
	if not unlocked:
		pass
	elif done:
		var done_note := _make_label("جایزه گرفته شد. باز هم می‌توانی در این فصل بازی کنی.", &"Small")
		done_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(done_note)
		if not active:
			var replay := _make_button("انتخاب برای دور بعد", &"TabButton", Vector2(0, 56))
			replay.pressed.connect(_on_activate_pressed.bind(id))
			box.add_child(replay)
		else:
			box.add_child(_make_play_button(id, "شروع دور در این فصل"))
	elif GameState.chapter_claimable(id):
		var claim := _make_button("بگیر جایزهٔ فصل را", &"AccentButton", Vector2(0, 64))
		claim.pressed.connect(_on_claim_pressed.bind(id))
		box.add_child(claim)
		if not active:
			var act := _make_button("انتخاب برای دور بعد", &"TabButton", Vector2(0, 56))
			act.pressed.connect(_on_activate_pressed.bind(id))
			box.add_child(act)
	elif active:
		box.add_child(_make_play_button(id, "شروع دور در این فصل"))
	else:
		var select := _make_button("برو این فصل را بازی کن", &"SmallButton", Vector2(0, 60))
		select.pressed.connect(_on_activate_and_start.bind(id))
		if not _can_play():
			select.disabled = true
			select.text = "بلیط یا پول کافی نداری"
		box.add_child(select)
	return card


func _can_play() -> bool:
	return GameState.tickets > 0 and GameState.coins >= GameState.MIN_COINS_TO_PLAY


func _make_play_button(id: int, text: String) -> Button:
	var button := _make_button(text, &"PrimaryButton", Vector2(0, 66))
	button.add_theme_font_size_override("font_size", 23)
	if _can_play():
		button.pressed.connect(_on_start_pressed)
	else:
		button.disabled = true
		if GameState.coins < GameState.MIN_COINS_TO_PLAY:
			button.text = "ورشکسته‌ای؛ از منو وام نجات بگیر"
		else:
			button.text = "بلیط نداری؛ صبر کن یا از فروشگاه بخر"
	return button


func _on_claim_pressed(id: int) -> void:
	if GameState.claim_chapter(id):
		Sfx.play("coin")
		Sfx.vibrate(25)
		_status_label.visible = true
		_status_label.add_theme_color_override("font_color", GREEN)
		_status_label.text = "جایزهٔ فصل %s گرفتی!" % Fmt.fa_digits(str(id))
		_refresh()


func _on_activate_pressed(id: int) -> void:
	if GameState.set_active_chapter(id):
		Sfx.play("click")
		_refresh()


func _on_activate_and_start(id: int) -> void:
	if not GameState.set_active_chapter(id):
		return
	_on_start_pressed()


func _on_start_pressed() -> void:
	if not _can_play():
		return
	Sfx.play("click")
	get_tree().change_scene_to_file("res://scenes/auction.tscn")


# ------------------------------------------------------------ دستاوردها

func _build_achievements_summary(done_count: int) -> Control:
	var card := PanelContainer.new()
	card.theme_type_variation = &"SoftCard"
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var head := _make_label("دستاوردها: %s از %s" % [
		Fmt.fa_digits(str(done_count)), Fmt.fa_digits(str(GameState.ACHIEVEMENTS.size()))], &"Heading")
	head.add_theme_font_size_override("font_size", 22)
	box.add_child(head)
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = GameState.ACHIEVEMENTS.size()
	bar.value = done_count
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	box.add_child(bar)
	var stats_line := _make_label("لات برده: %s  •  باخته: %s  •  کلکسیون: %s از %s  •  بدترین ضرر: %s" % [
		Fmt.fa_digits(str(int(GameState.stats.get("lots_won", 0)))),
		Fmt.fa_digits(str(int(GameState.stats.get("lots_lost", 0)))),
		Fmt.fa_digits(str(GameState.discovered_count())),
		Fmt.fa_digits(str(GameState.total_items())),
		Fmt.toman(absi(int(GameState.stats.get("worst_lot_loss", 0))))], &"Small")
	stats_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(stats_line)
	return card


func _build_achievement_card(def: Dictionary) -> Control:
	var unlocked := GameState.achievements.has(def["id"])
	var progress := mini(int(def["target"]), GameState.achievement_progress(def))
	var card := PanelContainer.new()
	card.theme_type_variation = &"SoftCard" if unlocked else &"Card"
	if unlocked:
		card.modulate = Color(1, 1, 1, 0.85)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var title := _make_label(str(def["title"]), &"BodyMedium")
	title.add_theme_font_size_override("font_size", 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color", GREEN if unlocked else INK)
	row.add_child(title)
	var status := _make_label("گرفته شد" if unlocked else "%s از %s" % [
		Fmt.fa_digits(str(progress)), Fmt.fa_digits(str(int(def["target"])))], &"Caption")
	status.add_theme_color_override("font_color", GREEN if unlocked else MUTED)
	status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(status)
	var desc := _make_label(str(def["desc"]), &"Small")
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(desc)
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = int(def["target"])
	bar.value = progress
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
	box.add_child(bar)
	var reward := _make_label("جایزه: " + GameState.achievement_reward_text(def), &"Caption")
	reward.add_theme_color_override("font_color", GOLD_TEXT if not unlocked else MUTED)
	box.add_child(reward)
	return card


# ------------------------------------------------------------ کمک‌کننده‌ها

func _flat_style(bg: Color, radius: int, pad_h: int, pad_v: int, border: Color, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.set_corner_radius_all(radius)
	box.border_color = border
	box.set_border_width_all(border_w)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	return box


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
