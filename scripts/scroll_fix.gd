class_name ScrollFix
extends RefCounted
## لمس و کشیدن انگشت را روی محتوای اسکرول درست می‌کند.
## گودو ۴٫۸ کشیدن انگشت را در خود ScrollContainer می‌فهمد، ولی فقط اگر رویداد لمس به آن برسد.
## هر کنترلی که mouse_filter = STOP داشته باشد (کارت، جعبه، دکمه) رویداد را نگه می‌دارد و
## اسکرول‌کانتینر هیچ‌وقت لمس را نمی‌بیند. این کلاس همهٔ فرزندان اسکرول را تنظیم می‌کند:
## دکمه‌ها و کارت‌های لمس‌شدنی PASS (هم کار می‌کنند، هم اسکرول با کشیدن از رویشان راه می‌افتد)
## و بقیه IGNORE تا لمس مستقیم به اسکرول‌کانتینر برسد.

## فاصله‌ای که انگشت باید حرکت کند تا کشیدن، «اسکرول» حساب شود نه «کلیک».
const TOUCH_DEADZONE := 12


## همهٔ محتوای یک اسکرول را برای لمس آماده می‌کند. بعد از هر بار ساختن دوبارهٔ لیست صدا بزنید.
static func apply(scroll: ScrollContainer) -> void:
	if scroll == null or not is_instance_valid(scroll):
		return
	if scroll.scroll_deadzone < TOUCH_DEADZONE:
		scroll.scroll_deadzone = TOUCH_DEADZONE
	for child in scroll.get_children():
		_apply_node(child)


static func _apply_node(node: Node) -> void:
	if node is Control:
		var control := node as Control
		if control is ScrollBar:
			return
		if control is ScrollContainer:
			return
		if control is BaseButton or control.has_meta("scroll_click"):
			control.mouse_filter = Control.MOUSE_FILTER_PASS
		else:
			control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_apply_node(child)
