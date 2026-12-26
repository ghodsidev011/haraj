class_name ScrollClick
extends PanelContainer
## کارت لمس‌شدنی داخل اسکرول.
## با لمس یا کلیک باز می‌شود؛ ولی اگر انگشت کشیده شود و اسکرول شروع شود، کلیک لغو می‌شود
## تا جابه‌جا کردن صفحه، تصادفی جزئیات یک آیتم را باز نکند.

signal clicked

var _down := false
var _canceled := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	set_meta("scroll_click", true)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_down = true
			_canceled = false
		elif _down:
			_finish()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down = true
			_canceled = false
		elif _down:
			_finish()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SCROLL_BEGIN:
		_down = false
		_canceled = true


func _finish() -> void:
	var fire := not _canceled
	_down = false
	_canceled = false
	if fire:
		clicked.emit()
