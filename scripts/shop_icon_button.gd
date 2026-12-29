extends Control
## Кнопка-иконка магазина: пиксельная иконка инструмента или портрет стримера,
## название и короткий статус (цена / уровень / «в слоте» / «нужен пик»).
## Используется в сетке вкладок «Инструменты» и «Стримеры».

signal pressed(id: String)

const BTN_SIZE := Vector2(188, 132)
const COMPACT_SIZE := Vector2(120, 78)
const ICON := 72.0

var item_id := ""
var kind := "tool"            # "tool" | "streamer"
var title := ""
var status := ""
var state := "locked"         # "locked" | "available" | "owned" | "equipped" | "selected"
var status_color := Color(0.55, 0.93, 1.0)
var selected := false
var hovered := false
var compact := false          # уменьшенная плитка для сетки из 11 инструментов (3 колонки)


func _init() -> void:
	custom_minimum_size = BTN_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## Компактный режим: плитка 120×84 рисуется в той же 188×132-системе координат с масштабом.
func set_compact(v: bool) -> void:
	compact = v
	custom_minimum_size = COMPACT_SIZE if v else BTN_SIZE
	queue_redraw()


func _on_hover(v: bool) -> void:
	hovered = v
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			pressed.emit(item_id)
	elif event.is_action_pressed("ui_accept"):
		accept_event()
		pressed.emit(item_id)


func _draw() -> void:
	# Виртуальная система координат плитки — всегда 188×132; при необходимости масштабируем.
	var real_w := maxf(1.0, size.x)
	var real_h := maxf(1.0, size.y)
	var k := minf(real_w / BTN_SIZE.x, real_h / BTN_SIZE.y)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	var w := BTN_SIZE.x
	var h := BTN_SIZE.y
	var locked := state == "locked"
	var accent := Color(1.0, 0.83, 0.28)
	if selected:
		accent = Color(1.0, 0.83, 0.28)
	elif state == "owned" or state == "equipped" or state == "selected":
		accent = Color(0.4, 0.9, 0.56)
	elif state == "available":
		accent = Color(0.3, 0.9, 1.0)
	else:
		accent = Color(0.52, 0.26, 0.32)
	# фон
	draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color(0.06, 0.075, 0.135, 0.96), true)
	if selected:
		draw_rect(Rect2(0, 0, w, h), Color(1.0, 0.83, 0.28, 0.09), true)
	elif hovered:
		draw_rect(Rect2(0, 0, w, h), Color(1, 1, 1, 0.06), true)
	# рамка
	var focused := has_focus()
	var bw := 3.0 if (selected or focused) else 2.0
	var bc: Color = accent if (selected or hovered) else Color(accent.r, accent.g, accent.b, 0.55)
	if focused:
		bc = Color(1, 1, 1, 0.96)
		draw_rect(Rect2(0, 0, w, h), Color(1, 1, 1, 0.07), true)
	draw_rect(Rect2(1, 1, w - 2, h - 2), bc, false, bw)
	if selected:
		draw_rect(Rect2(7, 7, 9, 3), accent, true)
		draw_rect(Rect2(7, 7, 3, 9), accent, true)
	# иконка
	var ix := (w - ICON) * 0.5
	var iy := 7.0
	var alpha := 0.38 if locked else 1.0
	if kind == "streamer":
		PixelIcons.draw_streamer(self, item_id, Vector2(ix, iy), 1.0, alpha)
	else:
		PixelIcons.draw_tool(self, item_id, Vector2(ix, iy), 1.0, alpha)
	# бейдж состояния в углу иконки
	if locked:
		_draw_lock(Vector2(w - 30.0, 9.0), Color(1.0, 0.42, 0.46, 0.95))
	elif selected:
		_draw_check(Vector2(w - 30.0, 9.0), Color(1.0, 0.83, 0.28))
	elif state == "equipped":
		_draw_check(Vector2(w - 30.0, 9.0), Color(0.45, 0.92, 0.6))
	# название (длинные имена вроде «АВТОМАТ КАЛАШНИКОВА» рисуются меньшим кеглем, чтобы влезть в плитку)
	var title_col := Color(0.6, 0.62, 0.68) if locked else Color(0.98, 0.97, 0.93)
	var title_fs := 8
	if title.length() > 15:
		title_fs = 5
	elif title.length() > 12:
		title_fs = 6
	draw_string(UITheme.font(), Vector2(0, 98), title, HORIZONTAL_ALIGNMENT_CENTER, w, title_fs, title_col)
	# статус
	var sc := status_color
	if locked:
		sc = Color(1.0, 0.5, 0.54)
	draw_string(UITheme.font(), Vector2(0, 117), status, HORIZONTAL_ALIGNMENT_CENTER, w, 7, sc)


func _draw_lock(o: Vector2, col: Color) -> void:
	# Пиксельный замочек 10×12.
	draw_rect(Rect2(o.x + 2, o.y, 6, 2), col, true)
	draw_rect(Rect2(o.x + 1, o.y + 2, 2, 4), col, true)
	draw_rect(Rect2(o.x + 7, o.y + 2, 2, 4), col, true)
	draw_rect(Rect2(o.x, o.y + 6, 10, 7), col, true)
	draw_rect(Rect2(o.x + 4, o.y + 8, 2, 3), Color(0.12, 0.1, 0.14), true)


func _draw_check(o: Vector2, col: Color) -> void:
	# Пиксельная галочка.
	draw_rect(Rect2(o.x, o.y + 6, 3, 3), col, true)
	draw_rect(Rect2(o.x + 3, o.y + 9, 3, 3), col, true)
	draw_rect(Rect2(o.x + 6, o.y + 6, 3, 3), col, true)
	draw_rect(Rect2(o.x + 9, o.y + 3, 3, 3), col, true)
	draw_rect(Rect2(o.x + 12, o.y, 3, 3), col, true)
