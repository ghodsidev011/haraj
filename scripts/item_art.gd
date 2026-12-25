class_name ItemArt
extends Control
## تصویر تخت و سادهٔ آیتم‌ها، فقط با شکل‌های هندسی (بدون تصویر آماده).
## اگر بعداً عکس واقعی داشتی، کافی است فایل PNG را با نام assets/items/<item_id>.png بگذاری؛
## همین کلاس خودش عکس را به‌جای شکل‌ها نشان می‌دهد.

@export var icon: String = "box"
@export var color: Color = Color("#B87333")
@export var item_id: String = ""
@export var discovered: bool = true

var _s: float = 1.0
var _o: Vector2 = Vector2.ZERO
var _c: Color = Color.WHITE
var _dark: Color = Color.GRAY
var _light: Color = Color.WHITE
var _cream: Color = Color("#F5EBDD")
var _ink: Color = Color("#3A3632")
var _gold: Color = Color("#E8B04B")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


## آیتم را از دیکشنری data/items.json روی این کنترل تنظیم می‌کند.
func setup(item: Dictionary, is_discovered: bool = true) -> void:
	icon = str(item.get("icon", "box"))
	color = Color(str(item.get("color", "#B87333")))
	item_id = str(item.get("id", ""))
	set_discovered(is_discovered)


func set_discovered(value: bool) -> void:
	discovered = value
	queue_redraw()


func _draw() -> void:
	_s = minf(size.x, size.y)
	_o = (size - Vector2(_s, _s)) * 0.5
	if _s <= 0.0:
		return

	# جای عکس واقعی: اگر assets/items/<id>.png وجود داشت، همان کشیده می‌شود.
	if discovered and item_id != "":
		var tex_path := "res://assets/items/%s.png" % item_id
		if ResourceLoader.exists(tex_path):
			var tex := load(tex_path) as Texture2D
			if tex != null:
				draw_texture_rect(tex, _fit_rect(tex.get_size(), Rect2(_o, Vector2(_s, _s))), false)
				return

	_c = color if discovered else Color("#CFC7B9")
	_dark = _c.darkened(0.28)
	_light = _c.lightened(0.24)
	_cream = Color("#F5EBDD") if discovered else Color("#DDD6CA")
	_gold = _gold if discovered else _dark

	match icon:
		"radio": _draw_radio()
		"tray": _draw_tray()
		"book": _draw_book()
		"bowl": _draw_bowl()
		"clock": _draw_clock()
		"frame": _draw_frame()
		"samovar": _draw_samovar()
		"lamp": _draw_lamp()
		"teapot": _draw_teapot()
		"typewriter": _draw_typewriter()
		"cassette": _draw_cassette()
		"phone": _draw_phone()
		"box": _draw_box()
		"carpet": _draw_carpet()
		"coin": _draw_coin()
		"vase": _draw_vase()
		"camera": _draw_camera()
		"ring": _draw_ring()
		"gramophone": _draw_gramophone()
		"jewel": _draw_jewel()
		_: _draw_box()


# ------------------------------------------------------------ کمک‌کننده‌ها

func _v(x: float, y: float) -> Vector2:
	return _o + Vector2(x, y) * _s


## مستطیل گوشه‌گرد در مختصات ۰ تا ۱.
func _rr(x: float, y: float, w: float, h: float, col: Color, radius: float = 0.04) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = col
	box.set_corner_radius_all(int(radius * _s))
	box.corner_detail = 4
	draw_style_box(box, Rect2(_o + Vector2(x, y) * _s, Vector2(w, h) * _s))


func _circle(x: float, y: float, r: float, col: Color) -> void:
	draw_circle(_v(x, y), r * _s, col)


func _ring(x: float, y: float, r: float, col: Color, width: float = 0.03) -> void:
	draw_arc(_v(x, y), r * _s, 0.0, TAU, 28, col, width * _s, true)


func _line(x1: float, y1: float, x2: float, y2: float, col: Color, width: float = 0.03) -> void:
	draw_line(_v(x1, y1), _v(x2, y2), col, width * _s, true)


func _diamond(cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		_v(cx, cy - ry), _v(cx + rx, cy), _v(cx, cy + ry), _v(cx - rx, cy),
	]), col)


func _poly(points: Array, col: Color) -> void:
	var out := PackedVector2Array()
	for p in points:
		out.append(_v(p[0], p[1]))
	draw_colored_polygon(out, col)


func _fit_rect(tex_size: Vector2, target: Rect2) -> Rect2:
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return target
	var scale_factor: float = minf(target.size.x / tex_size.x, target.size.y / tex_size.y)
	var final_size := tex_size * scale_factor
	return Rect2(target.position + (target.size - final_size) * 0.5, final_size)


# ------------------------------------------------------------ شکل آیتم‌ها

func _draw_radio() -> void:
	_line(0.68, 0.32, 0.86, 0.10, _dark, 0.028)
	_circle(0.86, 0.10, 0.024, _dark)
	draw_arc(_v(0.5, 0.31), 0.17 * _s, PI, TAU, 16, _dark, 0.035 * _s, true)
	_rr(0.10, 0.32, 0.80, 0.52, _c, 0.09)
	_circle(0.34, 0.58, 0.15, _cream)
	for i in 3:
		_line(0.25, 0.54 + 0.045 * i, 0.43, 0.54 + 0.045 * i, _dark, 0.022)
	_rr(0.56, 0.42, 0.24, 0.13, _cream, 0.025)
	_line(0.64, 0.485, 0.74, 0.485, _dark, 0.022)
	_circle(0.62, 0.70, 0.055, _cream)
	_circle(0.76, 0.70, 0.045, _dark)
	_rr(0.16, 0.84, 0.10, 0.05, _dark, 0.02)
	_rr(0.74, 0.84, 0.10, 0.05, _dark, 0.02)


func _draw_tray() -> void:
	_rr(0.02, 0.44, 0.14, 0.10, _dark, 0.05)
	_rr(0.84, 0.44, 0.14, 0.10, _dark, 0.05)
	_rr(0.08, 0.35, 0.84, 0.36, _c, 0.17)
	_rr(0.16, 0.42, 0.68, 0.22, _dark, 0.11)
	for x in [0.34, 0.5, 0.66]:
		_diamond(x, 0.53, 0.055, 0.07, _cream)
	_circle(0.26, 0.53, 0.028, _cream)
	_circle(0.74, 0.53, 0.028, _cream)


func _draw_book() -> void:
	_rr(0.20, 0.10, 0.62, 0.80, _c, 0.04)
	_rr(0.20, 0.10, 0.11, 0.80, _dark, 0.03)
	_rr(0.79, 0.16, 0.06, 0.68, _cream, 0.015)
	_rr(0.38, 0.24, 0.34, 0.08, _cream, 0.02)
	_rr(0.38, 0.37, 0.22, 0.05, _cream, 0.02)
	_diamond(0.55, 0.66, 0.09, 0.10, _cream)


func _draw_bowl() -> void:
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		pts.append(_v(0.5 + 0.40 * cos(a), 0.38 + 0.44 * sin(a)))
	draw_colored_polygon(pts, _c)
	_rr(0.36, 0.82, 0.28, 0.08, _dark, 0.03)
	_rr(0.08, 0.34, 0.84, 0.09, _dark, 0.04)
	for x in [0.30, 0.50, 0.70]:
		_diamond(x, 0.385, 0.045, 0.032, _cream)


func _draw_clock() -> void:
	_circle(0.28, 0.15, 0.11, _dark)
	_circle(0.72, 0.15, 0.11, _dark)
	_line(0.32, 0.84, 0.24, 0.93, _dark, 0.05)
	_line(0.68, 0.84, 0.76, 0.93, _dark, 0.05)
	_circle(0.5, 0.52, 0.37, _c)
	_circle(0.5, 0.52, 0.29, _cream)
	for i in 12:
		var a := TAU * i / 12.0
		_line(0.5 + 0.245 * sin(a), 0.52 - 0.245 * cos(a), 0.5 + 0.27 * sin(a), 0.52 - 0.27 * cos(a), _dark, 0.018)
	_line(0.5, 0.52, 0.5, 0.34, _ink, 0.03)
	_line(0.5, 0.52, 0.64, 0.58, _ink, 0.03)
	_circle(0.5, 0.52, 0.035, _dark)


func _draw_frame() -> void:
	_rr(0.14, 0.08, 0.72, 0.84, _c, 0.03)
	_rr(0.21, 0.16, 0.58, 0.68, _cream, 0.02)
	_poly([[0.23, 0.81], [0.40, 0.52], [0.50, 0.64], [0.60, 0.48], [0.77, 0.81]], _dark)
	_circle(0.63, 0.31, 0.055, _gold)
	_rr(0.14, 0.08, 0.72, 0.055, _dark, 0.025)
	_rr(0.14, 0.865, 0.72, 0.055, _dark, 0.025)


func _draw_samovar() -> void:
	_rr(0.43, 0.10, 0.14, 0.16, _dark, 0.03)
	_circle(0.5, 0.09, 0.075, _dark)
	draw_arc(_v(0.27, 0.46), 0.09 * _s, PI * 0.5, PI * 1.5, 10, _dark, 0.04 * _s, true)
	draw_arc(_v(0.73, 0.46), 0.09 * _s, -PI * 0.5, PI * 0.5, 10, _dark, 0.04 * _s, true)
	_rr(0.28, 0.30, 0.44, 0.46, _c, 0.14)
	_rr(0.68, 0.54, 0.18, 0.07, _dark, 0.03)
	_rr(0.32, 0.52, 0.36, 0.035, _cream, 0.015)
	_rr(0.46, 0.64, 0.08, 0.07, _cream, 0.02)
	_rr(0.26, 0.76, 0.48, 0.10, _dark, 0.04)


func _draw_lamp() -> void:
	draw_arc(_v(0.5, 0.12), 0.075 * _s, 0.0, TAU, 16, _dark, 0.035 * _s, true)
	_poly([[0.34, 0.28], [0.66, 0.28], [0.60, 0.19], [0.40, 0.19]], _dark)
	_rr(0.34, 0.28, 0.32, 0.40, _cream, 0.04)
	_poly([[0.5, 0.42], [0.57, 0.55], [0.5, 0.64], [0.43, 0.55]], _gold)
	_rr(0.29, 0.28, 0.055, 0.40, _c, 0.02)
	_rr(0.655, 0.28, 0.055, 0.40, _c, 0.02)
	_rr(0.26, 0.68, 0.48, 0.10, _dark, 0.04)
	_rr(0.34, 0.78, 0.32, 0.06, _c, 0.02)


func _draw_teapot() -> void:
	draw_arc(_v(0.25, 0.56), 0.14 * _s, PI * 0.5, PI * 1.5, 14, _dark, 0.055 * _s, true)
	_poly([[0.70, 0.52], [0.90, 0.40], [0.92, 0.47], [0.76, 0.64]], _dark)
	_rr(0.24, 0.38, 0.54, 0.42, _c, 0.18)
	_rr(0.28, 0.55, 0.46, 0.05, _cream, 0.02)
	_rr(0.38, 0.29, 0.26, 0.10, _dark, 0.04)
	_circle(0.51, 0.25, 0.055, _dark)
	_rr(0.36, 0.80, 0.30, 0.05, _dark, 0.02)


func _draw_typewriter() -> void:
	_rr(0.30, 0.08, 0.40, 0.38, _cream, 0.02)
	for i in 3:
		_line(0.35, 0.16 + 0.07 * i, 0.64, 0.16 + 0.07 * i, _dark, 0.02)
	_rr(0.18, 0.40, 0.64, 0.08, _dark, 0.03)
	_rr(0.08, 0.46, 0.84, 0.42, _c, 0.08)
	for row in 2:
		for col in 4:
			_circle(0.24 + col * 0.115, 0.60 + row * 0.11, 0.042, _cream)
	_rr(0.30, 0.78, 0.40, 0.045, _cream, 0.02)


func _draw_cassette() -> void:
	_rr(0.07, 0.22, 0.86, 0.56, _c, 0.07)
	_rr(0.14, 0.29, 0.72, 0.25, _cream, 0.03)
	_line(0.20, 0.37, 0.80, 0.37, _dark, 0.022)
	_line(0.20, 0.44, 0.62, 0.44, _dark, 0.022)
	_rr(0.24, 0.58, 0.52, 0.16, _dark, 0.06)
	_circle(0.37, 0.66, 0.07, _cream)
	_circle(0.63, 0.66, 0.07, _cream)
	_circle(0.37, 0.66, 0.03, _dark)
	_circle(0.63, 0.66, 0.03, _dark)


func _draw_phone() -> void:
	_rr(0.14, 0.16, 0.72, 0.13, _dark, 0.065)
	_circle(0.20, 0.30, 0.11, _dark)
	_circle(0.80, 0.30, 0.11, _dark)
	_rr(0.26, 0.38, 0.07, 0.10, _c, 0.02)
	_rr(0.67, 0.38, 0.07, 0.10, _c, 0.02)
	_poly([[0.12, 0.86], [0.22, 0.46], [0.78, 0.46], [0.88, 0.86]], _c)
	_circle(0.5, 0.66, 0.15, _cream)
	_circle(0.5, 0.66, 0.085, _dark)
	for i in 6:
		var a := TAU * i / 6.0
		_circle(0.5 + 0.115 * cos(a), 0.66 + 0.115 * sin(a), 0.018, _dark)


func _draw_box() -> void:
	_rr(0.14, 0.44, 0.72, 0.42, _c, 0.05)
	_rr(0.09, 0.28, 0.82, 0.18, _dark, 0.05)
	_rr(0.44, 0.28, 0.12, 0.58, _cream, 0.02)
	_rr(0.41, 0.42, 0.18, 0.16, _c, 0.03)
	_circle(0.5, 0.50, 0.035, _cream)


func _draw_carpet() -> void:
	for i in 7:
		var x := 0.20 + i * 0.10
		_line(x, 0.05, x, 0.11, _dark, 0.025)
		_line(x, 0.89, x, 0.95, _dark, 0.025)
	_rr(0.16, 0.10, 0.68, 0.80, _c, 0.025)
	_rr(0.22, 0.17, 0.56, 0.66, _dark, 0.02)
	_rr(0.26, 0.22, 0.48, 0.56, _c, 0.015)
	_diamond(0.5, 0.5, 0.19, 0.26, _cream)
	_diamond(0.5, 0.5, 0.10, 0.14, _dark)
	for p in [Vector2(0.33, 0.31), Vector2(0.67, 0.31), Vector2(0.33, 0.69), Vector2(0.67, 0.69)]:
		_diamond(p.x, p.y, 0.045, 0.05, _cream)


func _draw_coin() -> void:
	_circle(0.5, 0.5, 0.38, _c)
	_ring(0.5, 0.5, 0.29, _dark, 0.03)
	_diamond(0.5, 0.5, 0.11, 0.15, _cream)
	draw_arc(_v(0.5, 0.5), 0.335 * _s, PI * 1.05, PI * 1.45, 8, _cream, 0.025 * _s, true)


func _draw_vase() -> void:
	_poly([[0.41, 0.15], [0.59, 0.15], [0.60, 0.26], [0.76, 0.46], [0.78, 0.64], [0.66, 0.83], [0.34, 0.83], [0.22, 0.64], [0.24, 0.46], [0.40, 0.26]], _c)
	_rr(0.36, 0.10, 0.28, 0.08, _dark, 0.03)
	_rr(0.25, 0.50, 0.50, 0.07, _cream, 0.02)
	for x in [0.36, 0.50, 0.64]:
		_diamond(x, 0.535, 0.035, 0.032, _c)
	_rr(0.36, 0.80, 0.28, 0.04, _dark, 0.015)


func _draw_camera() -> void:
	_rr(0.32, 0.20, 0.30, 0.12, _dark, 0.04)
	_rr(0.62, 0.24, 0.14, 0.07, _dark, 0.02)
	_rr(0.07, 0.30, 0.86, 0.50, _c, 0.08)
	_circle(0.5, 0.55, 0.19, _dark)
	_circle(0.5, 0.55, 0.13, _cream)
	_circle(0.5, 0.55, 0.075, _dark)
	_circle(0.54, 0.51, 0.025, _cream)
	_rr(0.15, 0.38, 0.14, 0.07, _cream, 0.02)
	_circle(0.79, 0.42, 0.035, _gold)


func _draw_ring() -> void:
	draw_arc(_v(0.5, 0.64), 0.23 * _s, 0.0, TAU, 28, _c, 0.085 * _s, true)
	_poly([[0.5, 0.10], [0.68, 0.25], [0.60, 0.43], [0.40, 0.43], [0.32, 0.25]], _light)
	_diamond(0.5, 0.29, 0.06, 0.08, _cream)
	_line(0.40, 0.43, 0.42, 0.55, _dark, 0.045)
	_line(0.60, 0.43, 0.58, 0.55, _dark, 0.045)


func _draw_gramophone() -> void:
	_poly([[0.42, 0.60], [0.58, 0.62], [0.86, 0.22], [0.72, 0.08]], _c)
	_circle(0.80, 0.16, 0.15, _c)
	_circle(0.80, 0.16, 0.085, _dark)
	_rr(0.12, 0.62, 0.60, 0.26, _dark, 0.05)
	_circle(0.36, 0.62, 0.15, _c)
	_circle(0.36, 0.62, 0.04, _dark)
	_line(0.72, 0.74, 0.86, 0.74, _dark, 0.035)
	_circle(0.88, 0.74, 0.05, _cream)


func _draw_jewel() -> void:
	var pearl_count := 9
	for i in pearl_count:
		var t := float(i) / float(pearl_count - 1)
		var x := 0.16 + 0.68 * t
		var y := 0.28 + 0.34 * sin(PI * t)
		_circle(x, y, 0.052, _cream)
		_ring(x, y, 0.052, _dark, 0.014)
	_rr(0.44, 0.64, 0.12, 0.07, _dark, 0.02)
	_poly([[0.5, 0.70], [0.64, 0.82], [0.5, 0.93], [0.36, 0.82]], _c.darkened(0.05))
	_diamond(0.5, 0.82, 0.05, 0.065, _cream)
