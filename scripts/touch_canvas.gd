class_name TouchCanvas
extends Control
## Полотно сенсорного оверлея: отрисовку кнопок, джойстика и подсказок делегирует автозагрузке Touch.

var host: Node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	set_process(false)


func _draw() -> void:
	if host != null:
		host.draw_touch(self)
