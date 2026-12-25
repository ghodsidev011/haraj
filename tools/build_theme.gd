extends SceneTree
## سازندهٔ تم بازی «حراج» → ui/theme.tres
## اجرا:  godot --headless --path . -s tools/build_theme.gd
## تم نسخهٔ ۱٫۰: کارت‌های کاغذی گرم با سایهٔ نرم، طلایی برای پول و جایزه، سبزآبی برای دکمهٔ اصلی.
## همهٔ فونت‌ها یک پله بزرگ‌ترند تا روی گوشی راحت خوانده شوند.

const INK := Color("#2A211B")
const MUTED := Color("#7C6F60")
const SURFACE := Color("#FFFDF9")
const SURFACE_ALT := Color("#F4ECDD")
const BORDER := Color("#E6D9C4")
const TEAL := Color("#12786F")
const TEAL_HOVER := Color("#169187")
const TEAL_PRESSED := Color("#0C5D57")
const TEAL_DISABLED := Color("#B7C8C4")
const GOLD := Color("#D8932B")
const GOLD_HOVER := Color("#E8A43A")
const GOLD_PRESSED := Color("#BC7D1E")
const GOLD_DISABLED := Color("#D9C7A8")
const RED := Color("#C4453C")
const GREEN := Color("#2C8554")
const WHITE := Color("#FFFFFF")
const DISABLED_TEXT := Color("#B5AD9F")
const MUTED_LIGHT := Color("#A79E90")
const SHADOW := Color(0.17, 0.12, 0.07, 0.12)

var theme: Theme
var font_regular: FontFile
var font_medium: FontFile
var font_bold: FontFile


func _init() -> void:
	font_regular = load("res://assets/fonts/Vazirmatn-Regular.ttf")
	font_medium = load("res://assets/fonts/Vazirmatn-Medium.ttf")
	font_bold = load("res://assets/fonts/Vazirmatn-Bold.ttf")
	theme = Theme.new()
	theme.default_font = font_regular
	theme.default_font_size = 23

	_build_labels()
	_build_buttons()
	_build_panels()
	_build_progress()
	_build_scrollbars()

	var err := ResourceSaver.save(theme, "res://ui/theme.tres")
	print("theme saved: ", err, " → res://ui/theme.tres")
	quit()


func _box(bg: Color, radius: int, border: Color = Color.TRANSPARENT, border_w: int = 0, pad_h: int = 16, pad_v: int = 12) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.set_corner_radius_all(radius)
	box.border_color = border
	box.set_border_width_all(border_w)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	box.anti_aliasing = true
	return box


func _with_shadow(box: StyleBoxFlat, size: int = 8, alpha: float = 0.10) -> StyleBoxFlat:
	box.shadow_color = Color(SHADOW.r, SHADOW.g, SHADOW.b, alpha)
	box.shadow_size = size
	box.shadow_offset = Vector2(0, 3)
	return box


func _label_variation(name: String, font: Font, size: int, color: Color) -> void:
	theme.set_type_variation(name, "Label")
	theme.set_font("font", name, font)
	theme.set_font_size("font_size", name, size)
	theme.set_color("font_color", name, color)


func _build_labels() -> void:
	theme.set_font("font", "Label", font_regular)
	theme.set_font_size("font_size", "Label", 23)
	theme.set_color("font_color", "Label", INK)

	_label_variation("Display", font_bold, 68, TEAL_PRESSED)
	_label_variation("Title", font_bold, 40, INK)
	_label_variation("Heading", font_bold, 29, INK)
	_label_variation("Subheading", font_medium, 25, INK)
	_label_variation("Body", font_regular, 23, INK)
	_label_variation("BodyMedium", font_medium, 23, INK)
	_label_variation("Muted", font_regular, 21, MUTED)
	_label_variation("Caption", font_medium, 20, MUTED)
	_label_variation("Tiny", font_regular, 18, MUTED)
	_label_variation("Price", font_bold, 48, INK)
	_label_variation("Money", font_bold, 32, INK)
	_label_variation("Success", font_bold, 33, GREEN)
	_label_variation("Danger", font_bold, 33, RED)
	_label_variation("GoldText", font_bold, 25, Color("#9A6215"))
	_label_variation("White", font_medium, 23, WHITE)
	_label_variation("WhiteTitle", font_bold, 29, WHITE)
	_label_variation("WhiteBig", font_bold, 42, WHITE)
	_label_variation("TealText", font_bold, 23, TEAL_PRESSED)


func _button_styles(name: String, bg: Color, hover: Color, pressed: Color, disabled: Color, border: Color, radius: int, pad_h: int, pad_v: int) -> void:
	theme.set_stylebox("normal", name, _with_shadow(_box(bg, radius, border, 2 if border.a > 0.0 else 0, pad_h, pad_v), 5, 0.14))
	theme.set_stylebox("hover", name, _with_shadow(_box(hover, radius, border, 2 if border.a > 0.0 else 0, pad_h, pad_v), 6, 0.16))
	theme.set_stylebox("pressed", name, _box(pressed, radius, border, 2 if border.a > 0.0 else 0, pad_h, pad_v))
	theme.set_stylebox("disabled", name, _box(disabled, radius, border, 2 if border.a > 0.0 else 0, pad_h, pad_v))
	theme.set_stylebox("focus", name, StyleBoxEmpty.new())


func _button_colors(name: String, normal: Color, hover: Color, pressed: Color, disabled: Color) -> void:
	theme.set_color("font_color", name, normal)
	theme.set_color("font_hover_color", name, hover)
	theme.set_color("font_pressed_color", name, pressed)
	theme.set_color("font_hover_pressed_color", name, pressed)
	theme.set_color("font_focus_color", name, normal)
	theme.set_color("font_disabled_color", name, disabled)


func _build_buttons() -> void:
	# دکمهٔ پیش‌فرض: سطح کاغذی با حاشیهٔ نرم
	theme.set_font("font", "Button", font_medium)
	theme.set_font_size("font_size", "Button", 25)
	_button_styles("Button", SURFACE, Color("#FAF4E9"), SURFACE_ALT, Color("#EFE9DE"), BORDER, 18, 20, 16)
	_button_colors("Button", INK, INK, INK, DISABLED_TEXT)

	# دکمهٔ اصلی (سبزآبی)
	theme.set_type_variation("PrimaryButton", "Button")
	theme.set_font("font", "PrimaryButton", font_bold)
	theme.set_font_size("font_size", "PrimaryButton", 31)
	_button_styles("PrimaryButton", TEAL, TEAL_HOVER, TEAL_PRESSED, TEAL_DISABLED, Color.TRANSPARENT, 24, 26, 18)
	_button_colors("PrimaryButton", WHITE, WHITE, WHITE, Color("#F3F6F5"))

	# دکمهٔ طلایی (خرید و اقدام ویژه)
	theme.set_type_variation("AccentButton", "Button")
	theme.set_font("font", "AccentButton", font_bold)
	theme.set_font_size("font_size", "AccentButton", 24)
	_button_styles("AccentButton", GOLD, GOLD_HOVER, GOLD_PRESSED, GOLD_DISABLED, Color.TRANSPARENT, 16, 16, 14)
	_button_colors("AccentButton", WHITE, WHITE, WHITE, Color("#FFF9EF"))

	# دکمهٔ کم‌اهمیت (شبح‌وار)
	theme.set_type_variation("GhostButton", "Button")
	theme.set_font("font", "GhostButton", font_medium)
	theme.set_font_size("font_size", "GhostButton", 23)
	_button_styles("GhostButton", Color(1, 1, 1, 0), SURFACE_ALT, BORDER, Color(1, 1, 1, 0), Color.TRANSPARENT, 16, 18, 14)
	_button_colors("GhostButton", MUTED, INK, INK, DISABLED_TEXT)

	# دکمهٔ کوچک (دریافت جایزه و…)
	theme.set_type_variation("SmallButton", "Button")
	theme.set_font("font", "SmallButton", font_bold)
	theme.set_font_size("font_size", "SmallButton", 21)
	_button_styles("SmallButton", TEAL, TEAL_HOVER, TEAL_PRESSED, SURFACE_ALT, Color.TRANSPARENT, 14, 16, 12)
	_button_colors("SmallButton", WHITE, WHITE, WHITE, MUTED_LIGHT)

	# دکمهٔ سفید کوچک (تب‌ها)
	theme.set_type_variation("TabButton", "Button")
	theme.set_font("font", "TabButton", font_medium)
	theme.set_font_size("font_size", "TabButton", 21)
	_button_styles("TabButton", SURFACE, Color("#FAF4E9"), SURFACE, SURFACE_ALT, BORDER, 16, 16, 13)
	_button_colors("TabButton", INK, INK, TEAL_PRESSED, DISABLED_TEXT)


func _panel_variation(name: String, bg: Color, radius: int, border: Color, border_w: int, pad: int, shadow: int = 0) -> void:
	theme.set_type_variation(name, "PanelContainer")
	var box := _box(bg, radius, border, border_w, pad, pad)
	if shadow > 0:
		_with_shadow(box, shadow, 0.10)
	theme.set_stylebox("panel", name, box)


func _build_panels() -> void:
	theme.set_stylebox("panel", "Panel", _with_shadow(_box(SURFACE, 24, BORDER, 2, 20, 20), 8, 0.10))
	theme.set_stylebox("panel", "PanelContainer", _with_shadow(_box(SURFACE, 24, BORDER, 2, 20, 20), 8, 0.10))
	_panel_variation("Card", SURFACE, 24, BORDER, 2, 20, 8)
	_panel_variation("SoftCard", SURFACE_ALT, 20, Color.TRANSPARENT, 0, 16)
	_panel_variation("Chip", SURFACE, 16, BORDER, 2, 12)
	_panel_variation("TealCard", TEAL, 22, Color.TRANSPARENT, 0, 18)
	_panel_variation("GoldCard", Color("#FBF1DF"), 20, Color("#EBD3A6"), 2, 16)
	_panel_variation("OfferCard", Color("#FFF6E6"), 20, GOLD, 3, 16)
	_panel_variation("MutedCard", Color("#E7DFD1"), 18, Color.TRANSPARENT, 0, 14)


func _build_progress() -> void:
	var bg := _box(SURFACE_ALT, 9, Color.TRANSPARENT, 0, 0, 0)
	bg.content_margin_top = 6
	bg.content_margin_bottom = 6
	var fill := _box(TEAL, 9, Color.TRANSPARENT, 0, 0, 0)
	theme.set_stylebox("background", "ProgressBar", bg)
	theme.set_stylebox("fill", "ProgressBar", fill)
	theme.set_color("font_color", "ProgressBar", INK)
	theme.set_font_size("font_size", "ProgressBar", 20)


func _build_scrollbars() -> void:
	var track := _box(Color(0, 0, 0, 0), 6, Color.TRANSPARENT, 0, 0, 0)
	var grabber := _box(Color("#CDBFA8"), 6, Color.TRANSPARENT, 0, 0, 0)
	var grabber_hl := _box(Color("#B7A485"), 6, Color.TRANSPARENT, 0, 0, 0)
	for bar in ["VScrollBar", "HScrollBar"]:
		theme.set_stylebox("scroll", bar, track)
		theme.set_stylebox("grabber", bar, grabber)
		theme.set_stylebox("grabber_highlight", bar, grabber_hl)
		theme.set_stylebox("grabber_pressed", bar, grabber_hl)
