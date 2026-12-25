extends Node
## حاشیهٔ امن صفحه (autoload «SafeArea»): نوار وضعیت، دوربین سوراخ‌دار و نوار ژست گوشی.
## اندروید ۱۵/۱۶ برنامه را edge-to-edge نشان می‌دهد؛ این اسکریپت حاشیهٔ امن را به
## MarginContainerهای اصلی هر صحنه اضافه می‌کند تا دکمه و متن زیر نوارها نروند.
## روی کامپیوتر حاشیه صفر است. برای تست می‌شود override را پر کرد.

const BASE_META := "safe_area_base"

## فقط برای تست: {"top": 44.0, "bottom": 28.0, ...} به واحدهای منطقی ۷۲۰×۱۲۸۰.
var override: Dictionary = {}

var _targets: Array = []
var _hooked := false


func _ready() -> void:
	# حاشیهٔ امن اندروید ممکن است کمی دیر گزارش شود؛ با تغییر اندازه و برگشت به بازی
	# دوباره حساب می‌شود.
	get_viewport().size_changed.connect(_reapply_all)
	process_mode = Node.PROCESS_MODE_ALWAYS


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_WM_SIZE_CHANGED:
		_reapply_all()


## حاشیهٔ امن به واحدهای منطقی بازی (همان مختصات ۷۲۰×۱۲۸۰).
func insets() -> Dictionary:
	if not override.is_empty():
		return {
			"left": float(override.get("left", 0.0)), "top": float(override.get("top", 0.0)),
			"right": float(override.get("right", 0.0)), "bottom": float(override.get("bottom", 0.0)),
		}
	var out := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	if not (OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")):
		return out
	var win := Vector2(DisplayServer.window_get_size())
	if win.x <= 0.0 or win.y <= 0.0:
		return out
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return out
	var viewport_size := get_viewport().get_visible_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return out
	# حالت کشش canvas_items با aspect=expand: عرض همیشه جور است و مقیاس از نسبت عرض می‌آید.
	var scale := minf(win.x / viewport_size.x, win.y / viewport_size.y)
	if scale <= 0.0:
		return out
	out["left"] = maxf(0.0, float(safe.position.x) / scale)
	out["top"] = maxf(0.0, float(safe.position.y) / scale)
	out["right"] = maxf(0.0, float(win.x - safe.end.x) / scale)
	out["bottom"] = maxf(0.0, float(win.y - safe.end.y) / scale)
	return out


## حاشیهٔ امن را به یک MarginContainer اضافه می‌کند. چند بار صدا زدن مشکلی ندارد؛
## حاشیهٔ اصلی صحنه یک بار ذخیره می‌شود.
func apply(margin: MarginContainer) -> void:
	if margin == null or not is_instance_valid(margin):
		return
	if not margin.has_meta(BASE_META):
		margin.set_meta(BASE_META, {
			"left": margin.get_theme_constant("margin_left"),
			"top": margin.get_theme_constant("margin_top"),
			"right": margin.get_theme_constant("margin_right"),
			"bottom": margin.get_theme_constant("margin_bottom"),
		})
	if not _targets.has(margin):
		_targets.append(margin)
	_apply_one(margin)


func _apply_one(margin: MarginContainer) -> void:
	if not is_instance_valid(margin):
		return
	var base: Dictionary = margin.get_meta(BASE_META, {})
	if base.is_empty():
		return
	var ins := insets()
	margin.add_theme_constant_override("margin_left", int(base["left"]) + int(round(float(ins["left"]))))
	margin.add_theme_constant_override("margin_top", int(base["top"]) + int(round(float(ins["top"]))))
	margin.add_theme_constant_override("margin_right", int(base["right"]) + int(round(float(ins["right"]))))
	margin.add_theme_constant_override("margin_bottom", int(base["bottom"]) + int(round(float(ins["bottom"]))))


func _reapply_all() -> void:
	var alive: Array = []
	for margin in _targets:
		if is_instance_valid(margin):
			alive.append(margin)
			_apply_one(margin)
	_targets = alive
