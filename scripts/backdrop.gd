class_name Backdrop
extends Control
## پس‌زمینهٔ نقاشی‌شدهٔ بازی: تالار حراج با نور گرم، بافت لوزی، بوکه‌های طلایی و کف چوبی.
## هر صحنه با Backdrop.attach(self) آن را پشت محتوا می‌گذارد. تمامش با کد کشیده می‌شود
## تا در همهٔ اندازه‌های صفحه تیز و سبک باشد.

@export var style: String = "menu"

const TOP := Color("#FBF6EC")
const MID := Color("#F3E8D6")
const LOW := Color("#E9D8BF")
const FLOOR_A := Color("#8A5A32")
const FLOOR_B := Color("#5E3A1E")
const GOLD := Color("#E0A63A")
const TEAL := Color("#12786F")


## پس‌زمینه را به صحنه اضافه می‌کند (زیر همهٔ گره‌ها) و ColorRect قدیمی را پنهان می‌کند.
static func attach(root: Control, backdrop_style: String = "menu") -> Backdrop:
	if root == null:
		return null
	var old := root.get_node_or_null("Background")
	if old is Control:
		(old as Control).visible = false
	var existing := root.get_node_or_null("Backdrop")
	if existing is Backdrop:
		return existing as Backdrop
	var bd := Backdrop.new()
	bd.name = "Backdrop"
	bd.style = backdrop_style
	bd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bd)
	root.move_child(bd, 0)
	bd.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return bd


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 1.0 or h <= 1.0:
		return
	# ۱) زمینهٔ گرم از بالا به پایین
	var strips := 48
	for i in strips:
		var t := float(i) / float(strips - 1)
		var col: Color
		if t < 0.5:
			col = TOP.lerp(MID, clampf(t * 2.0, 0.0, 1.0))
		else:
			col = MID.lerp(LOW, clampf((t - 0.5) * 2.0, 0.0, 1.0))
		draw_rect(Rect2(0, h * t, w, h / float(strips) + 1.0), col)
	# ۲) هالهٔ نور گرم پشت سربرگ
	var glow_center := Vector2(w * 0.5, h * 0.14)
	for i in 14:
		var k := float(14 - i) / 14.0
		draw_circle(glow_center, w * 0.72 * k, Color(GOLD.r, GOLD.g, GOLD.b, 0.020))
	# ۳) بافت لوزی محو
	var step := 64.0
	var line_col := Color(0.17, 0.13, 0.09, 0.035)
	var x := -h
	while x < w + h:
		draw_line(Vector2(x, 0), Vector2(x + h, h), line_col, 1.0)
		draw_line(Vector2(x, 0), Vector2(x - h, h), line_col, 1.0)
		x += step
	# ۴) بوکه‌های طلایی در نیمهٔ بالا
	for i in 16:
		var fx := fposmod(float(i) * 0.6180339 + 0.13, 1.0)
		var fy := fposmod(float(i) * 0.381966 + 0.05, 0.42)
		var r := 10.0 + fposmod(float(i) * 7.3, 26.0)
		draw_circle(Vector2(fx * w, fy * h), r, Color(GOLD.r, GOLD.g, GOLD.b, 0.05))
	# ۵) حالت حراج: نور چراغ از بالا روی صحنه
	if style == "auction":
		var top := Vector2(w * 0.5, -20)
		var spread := w * 0.46
		var bottom_y := h * 0.62
		draw_colored_polygon(PackedVector2Array([
			top + Vector2(-26, 0), top + Vector2(26, 0),
			Vector2(w * 0.5 + spread, bottom_y), Vector2(w * 0.5 - spread, bottom_y),
		]), Color(1.0, 0.97, 0.86, 0.16))
		for i in 10:
			var k2 := float(10 - i) / 10.0
			draw_circle(Vector2(w * 0.5, h * 0.25), w * 0.42 * k2, Color(1.0, 0.95, 0.82, 0.035))
	# ۶) نوار طلایی نازک بالای صفحه
	draw_rect(Rect2(0, 0, w, 5.0), Color(GOLD.r, GOLD.g, GOLD.b, 0.85))
	draw_rect(Rect2(0, 5.0, w, 2.0), Color(TEAL.r, TEAL.g, TEAL.b, 0.35))
	# ۷) کف چوبی نیمه‌شفاف پایین صفحه
	var floor_h := maxf(74.0, h * 0.075)
	var floor_top := h - floor_h
	for i in 12:
		var t2 := float(i) / 11.0
		var fc := FLOOR_A.lerp(FLOOR_B, t2)
		fc.a = 0.26 + 0.16 * t2
		draw_rect(Rect2(0, floor_top + floor_h * t2, w, floor_h / 11.0 + 1.0), fc)
	draw_rect(Rect2(0, floor_top - 3.0, w, 3.0), Color(GOLD.r, GOLD.g, GOLD.b, 0.40))
	for i in range(1, 7):
		var py := floor_top + floor_h * float(i) / 7.0
		draw_line(Vector2(0, py), Vector2(w, py), Color(0, 0, 0, 0.10), 2.0)
