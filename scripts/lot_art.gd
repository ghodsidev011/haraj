class_name LotArt
extends Control
## تصویر تخت شش نوع لات: چمدان، انبار، جعبهٔ عتیقه، صندوق امانات، صندوقچهٔ چوبی و صندوق بار.
## open_amount از ۰ (بسته) تا ۱ (باز) با انیمیشن عوض می‌شود.

@export var kind: String = "suitcase"
@export var open_amount: float = 0.0

var _s: float = 1.0
var _o: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func set_lot(container_kind: String, opened: float = 0.0) -> void:
	kind = container_kind
	open_amount = clampf(opened, 0.0, 1.0)
	queue_redraw()


func set_open(value: float) -> void:
	open_amount = clampf(value, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	_s = minf(size.x, size.y)
	_o = (size - Vector2(_s, _s)) * 0.5
	if _s <= 0.0:
		return
	# هالهٔ نور گرم پشت لات (مثل نور چراغ روی میز حراج)
	for i in 6:
		var k := float(6 - i) / 6.0
		draw_circle(_v(0.5, 0.5), 0.52 * k * _s, Color(0.88, 0.63, 0.23, 0.045))
	# سایهٔ بیضی زیر لات
	draw_set_transform(_v(0.5, 0.905), 0.0, Vector2(1.0, 0.28))
	draw_circle(Vector2.ZERO, 0.36 * _s, Color(0.17, 0.13, 0.09, 0.16))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_flat_rect(0.20, 0.885, 0.60, 0.035, Color(0.17, 0.13, 0.09, 0.10), 0.02)
	match kind:
		"warehouse": _draw_warehouse()
		"antique_box": _draw_antique_box()
		"chest": _draw_chest()
		"crate": _draw_crate()
		_: _draw_suitcase()


func _v(x: float, y: float) -> Vector2:
	return _o + Vector2(x, y) * _s


func _flat_rect(x: float, y: float, w: float, h: float, col: Color, radius: float = 0.04) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = col
	box.set_corner_radius_all(int(radius * _s))
	box.corner_detail = 5
	draw_style_box(box, Rect2(_o + Vector2(x, y) * _s, Vector2(w, h) * _s))


## مستطیل گوشه‌گرد در مختصات محلی (بعد از draw_set_transform).
func _local_rect(x: float, y: float, w: float, h: float, col: Color, radius: float = 0.04) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = col
	box.set_corner_radius_all(int(radius * _s))
	box.corner_detail = 5
	draw_style_box(box, Rect2(Vector2(x, y) * _s, Vector2(w, h) * _s))


func _draw_suitcase() -> void:
	var body := Color("#3E7C8A")
	var dark := Color("#2B5964")
	var cream := Color("#F3E7D3")
	var brass := Color("#E2B24F")
	var inside := Color("#263238")
	var open := open_amount

	# داخل چمدان که با باز شدن پیدا می‌شود
	if open > 0.01:
		_flat_rect(0.16, 0.30, 0.68, 0.16 + 0.10 * open, inside, 0.05)
		_flat_rect(0.20, 0.36, 0.60, 0.035, Color("#3B4A55"), 0.015)

	# دستهٔ چمدان روی درب
	var handle_y := 0.20 - 0.20 * open
	draw_arc(_v(0.5, handle_y + 0.02), 0.11 * _s, PI, TAU, 16, dark, 0.05 * _s, true)

	# درب (با باز شدن بالا می‌رود و کمی کج می‌شود)
	var pivot := _v(0.5, 0.46 - 0.20 * open)
	draw_set_transform(pivot, -0.32 * open, Vector2.ONE)
	_local_rect(-0.38, -0.26, 0.76, 0.24, body, 0.05)
	_local_rect(-0.38, -0.26, 0.76, 0.05, dark, 0.025)
	_local_rect(-0.22, -0.24, 0.07, 0.20, cream, 0.015)
	_local_rect(0.15, -0.24, 0.07, 0.20, cream, 0.015)
	_local_rect(-0.30, -0.07, 0.12, 0.06, brass, 0.02)
	_local_rect(0.18, -0.07, 0.12, 0.06, brass, 0.02)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# بدنهٔ پایین
	_flat_rect(0.12, 0.44, 0.76, 0.42, body, 0.06)
	_flat_rect(0.12, 0.44, 0.76, 0.05, dark, 0.02)
	_flat_rect(0.27, 0.44, 0.07, 0.42, cream, 0.015)
	_flat_rect(0.66, 0.44, 0.07, 0.42, cream, 0.015)
	# گوشه‌های محافظ
	_flat_rect(0.12, 0.78, 0.10, 0.08, dark, 0.03)
	_flat_rect(0.78, 0.78, 0.10, 0.08, dark, 0.03)
	# قفل‌ها
	_flat_rect(0.26, 0.41, 0.09, 0.09, brass, 0.02)
	_flat_rect(0.65, 0.41, 0.09, 0.09, brass, 0.02)


func _draw_warehouse() -> void:
	var wall := Color("#C9B79C")
	var roof := Color("#8A6C52")
	var shutter := Color("#8CA3AB")
	var shutter_dark := Color("#5E7880")
	var inside := Color("#2F3A40")
	var box_col := Color("#B07A4A")
	var open := open_amount

	# دیوار و سقف
	_flat_rect(0.10, 0.30, 0.80, 0.58, wall, 0.03)
	draw_colored_polygon(PackedVector2Array([_v(0.04, 0.31), _v(0.5, 0.09), _v(0.96, 0.31)]), roof)
	# تابلو
	_flat_rect(0.34, 0.34, 0.32, 0.075, Color("#F3E7D3"), 0.02)
	_flat_rect(0.38, 0.365, 0.24, 0.025, roof, 0.01)

	# چارچوب در
	_flat_rect(0.20, 0.45, 0.60, 0.43, shutter_dark, 0.03)

	# داخل انبار و جعبه‌ها (از پایین پیدا می‌شود)
	var inner_h := 0.39 * open
	if inner_h > 0.01:
		var inner_y := 0.84 - inner_h
		_flat_rect(0.235, inner_y, 0.53, inner_h, inside, 0.015)
	if open > 0.35:
		_flat_rect(0.30, 0.70, 0.16, 0.14, box_col, 0.02)
		_flat_rect(0.50, 0.74, 0.18, 0.10, box_col.darkened(0.15), 0.02)
		_flat_rect(0.44, 0.62, 0.10, 0.08, Color("#D9C7A6"), 0.02)

	# کرکرهٔ فلزی (با باز شدن بالا می‌رود)
	var sh_h := 0.39 * (1.0 - open)
	if sh_h > 0.015:
		_flat_rect(0.235, 0.455, 0.53, sh_h, shutter, 0.015)
		var lines := int(sh_h / 0.045)
		for i in lines:
			var ly := 0.48 + i * 0.045
			if ly < 0.45 + sh_h - 0.02:
				draw_line(_v(0.26, ly), _v(0.74, ly), shutter_dark, 0.018 * _s, true)
		_flat_rect(0.235, 0.455 + sh_h - 0.035, 0.53, 0.04, Color("#F3E7D3"), 0.02)


func _draw_antique_box() -> void:
	var wood := Color("#8A5A3B")
	var wood_dark := Color("#6A4127")
	var brass := Color("#E2B24F")
	var inside := Color("#33251D")
	var open := open_amount

	# داخل جعبه
	if open > 0.01:
		_flat_rect(0.15, 0.30, 0.70, 0.22 + 0.06 * open, inside, 0.03)

	# درب
	var pivot := _v(0.5, 0.50 - 0.12 * open)
	draw_set_transform(pivot, -0.5 * open, Vector2.ONE)
	_local_rect(-0.41, -0.28, 0.82, 0.27, wood_dark, 0.05)
	_local_rect(-0.41, -0.28, 0.82, 0.06, wood, 0.03)
	_local_rect(-0.27, -0.24, 0.06, 0.21, brass, 0.015)
	_local_rect(0.21, -0.24, 0.06, 0.21, brass, 0.015)
	_local_rect(-0.09, -0.10, 0.18, 0.09, brass, 0.02)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# بدنهٔ جعبه
	_flat_rect(0.12, 0.49, 0.76, 0.38, wood, 0.04)
	_flat_rect(0.12, 0.49, 0.76, 0.05, wood_dark, 0.02)
	_flat_rect(0.25, 0.49, 0.06, 0.38, brass, 0.015)
	_flat_rect(0.69, 0.49, 0.06, 0.38, brass, 0.015)
	_flat_rect(0.12, 0.80, 0.76, 0.07, wood_dark, 0.03)
	# قفل
	_flat_rect(0.43, 0.47, 0.14, 0.14, brass, 0.03)
	draw_circle(_v(0.5, 0.535), 0.028 * _s, wood_dark)
	# گوشه‌های فلزی
	_flat_rect(0.12, 0.49, 0.09, 0.08, brass, 0.02)
	_flat_rect(0.79, 0.49, 0.09, 0.08, brass, 0.02)
	_flat_rect(0.12, 0.79, 0.09, 0.08, brass, 0.02)
	_flat_rect(0.79, 0.79, 0.09, 0.08, brass, 0.02)


func _draw_chest() -> void:
	var wood := Color("#A9663A")
	var wood_dark := Color("#7A4526")
	var wood_light := Color("#C98452")
	var iron := Color("#5B6470")
	var brass := Color("#E2B24F")
	var inside := Color("#2E2118")
	var open := open_amount

	# داخل صندوقچه
	if open > 0.01:
		_flat_rect(0.16, 0.34, 0.68, 0.20 + 0.08 * open, inside, 0.03)

	# درب قوس‌دار (با باز شدن بالا می‌رود)
	var pivot := _v(0.5, 0.52 - 0.10 * open)
	draw_set_transform(pivot, -0.55 * open, Vector2.ONE)
	_local_rect(-0.38, -0.30, 0.76, 0.30, wood_dark, 0.12)
	_local_rect(-0.38, -0.30, 0.76, 0.09, wood_light, 0.06)
	_local_rect(-0.24, -0.30, 0.065, 0.30, iron, 0.02)
	_local_rect(0.175, -0.30, 0.065, 0.30, iron, 0.02)
	_local_rect(-0.07, -0.12, 0.14, 0.10, brass, 0.025)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# بدنهٔ صندوقچه
	_flat_rect(0.12, 0.51, 0.76, 0.36, wood, 0.05)
	_flat_rect(0.12, 0.51, 0.76, 0.06, wood_light, 0.025)
	_flat_rect(0.12, 0.80, 0.76, 0.07, wood_dark, 0.03)
	_flat_rect(0.24, 0.51, 0.065, 0.36, iron, 0.02)
	_flat_rect(0.695, 0.51, 0.065, 0.36, iron, 0.02)
	# قفل
	_flat_rect(0.42, 0.49, 0.16, 0.15, brass, 0.03)
	draw_circle(_v(0.5, 0.555), 0.028 * _s, wood_dark)
	# گوشه‌های فلزی
	_flat_rect(0.12, 0.51, 0.09, 0.07, iron, 0.02)
	_flat_rect(0.79, 0.51, 0.09, 0.07, iron, 0.02)
	_flat_rect(0.12, 0.80, 0.09, 0.07, iron, 0.02)
	_flat_rect(0.79, 0.80, 0.09, 0.07, iron, 0.02)


func _draw_crate() -> void:
	var wood := Color("#B98555")
	var wood_dark := Color("#8A5A32")
	var wood_light := Color("#D8A76E")
	var iron := Color("#6E6257")
	var cream := Color("#F3E7D3")
	var inside := Color("#33251D")
	var open := open_amount

	# داخل صندوق بار
	if open > 0.01:
		_flat_rect(0.15, 0.30, 0.70, 0.22 + 0.08 * open, inside, 0.03)

	# درب تخته‌ای (با باز شدن بالا می‌رود)
	var pivot := _v(0.5, 0.48 - 0.10 * open)
	draw_set_transform(pivot, -0.42 * open, Vector2.ONE)
	_local_rect(-0.40, -0.24, 0.80, 0.22, wood_dark, 0.03)
	_local_rect(-0.40, -0.24, 0.80, 0.055, wood_light, 0.02)
	_local_rect(-0.40, -0.13, 0.80, 0.035, wood, 0.015)
	_local_rect(-0.345, -0.235, 0.09, 0.21, iron, 0.02)
	_local_rect(0.255, -0.235, 0.09, 0.21, iron, 0.02)
	_local_rect(-0.10, -0.065, 0.20, 0.055, iron, 0.02)
	_local_rect(-0.42, -0.03, 0.84, 0.05, wood_light, 0.02)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# بدنهٔ صندوق بار: سه تخته با فاصله
	_flat_rect(0.11, 0.50, 0.78, 0.36, wood_dark, 0.04)
	_flat_rect(0.125, 0.512, 0.75, 0.092, wood, 0.025)
	_flat_rect(0.125, 0.618, 0.75, 0.092, wood_light, 0.025)
	_flat_rect(0.125, 0.724, 0.75, 0.12, wood, 0.025)
	# تیرک عمودی دو طرف
	_flat_rect(0.11, 0.50, 0.085, 0.36, wood_dark, 0.03)
	_flat_rect(0.805, 0.50, 0.085, 0.36, wood_dark, 0.03)
	# مهاربند مورب
	draw_line(_v(0.22, 0.82), _v(0.78, 0.55), wood_light, 0.035 * _s, true)
	# میخ‌های فلزی
	for p in [[0.165, 0.535], [0.835, 0.535], [0.165, 0.835], [0.835, 0.835]]:
		draw_circle(_v(p[0], p[1]), 0.016 * _s, iron)
	# برچسب اداری روی صندوق
	_flat_rect(0.42, 0.64, 0.25, 0.11, cream, 0.02)
	_flat_rect(0.445, 0.665, 0.20, 0.022, wood_dark, 0.01)
	_flat_rect(0.445, 0.70, 0.13, 0.022, wood_dark, 0.01)
