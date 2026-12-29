extends Button
## Квадратная серая градиентная кнопка только с пиксельной иконкой шестерёнки (настройки).
## Используется на главном экране; на хабе песочницы из неё же делается большая кнопка.

var _hovered := false
var _tex: ImageTexture
var _tex_key := ""


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(56, 56)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		add_theme_color_override(c, Color(0, 0, 0, 0))
	mouse_entered.connect(func() -> void:
		_hovered = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hovered = false
		queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _ensure_tex() -> void:
	var sz := Vector2i(maxi(8, int(round(size.x))), maxi(8, int(round(size.y))))
	var key := "%d|%d" % [sz.x, sz.y]
	if _tex != null and _tex_key == key:
		return
	_tex_key = key
	# Тёмно-серый вертикальный градиент сверху вниз, квадратные углы.
	_tex = UITheme.gradient_texture([Color(0.38, 0.4, 0.46), Color(0.14, 0.15, 0.19)], sz, 2, true)


func _draw() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	_ensure_tex()
	var r := Rect2(Vector2.ZERO, size)
	draw_texture_rect(_tex, r, false)
	var focused := has_focus()
	if _hovered or focused:
		draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color(1, 1, 1, 0.12 if focused else 0.1), true)
	draw_rect(Rect2(0, 0, size.x, size.y), Color(1, 1, 1, 0.95 if focused else (0.55 if _hovered else 0.2)), false, 3.0 if focused else 2.0)
	draw_rect(Rect2(2, 2, size.x - 4, 2), Color(1, 1, 1, 0.12), true)
	draw_rect(Rect2(2, size.y - 4, size.x - 4, 2), Color(0, 0, 0, 0.28), true)
	# Уголки-засечки.
	for corner in [Vector2(6, 6), Vector2(size.x - 12, 6), Vector2(6, size.y - 12), Vector2(size.x - 12, size.y - 12)]:
		draw_rect(Rect2(corner.x, corner.y, 6, 2), Color(1, 1, 1, 0.2), true)
		draw_rect(Rect2(corner.x, corner.y, 2, 6), Color(1, 1, 1, 0.2), true)
	_draw_gear(size * 0.5)


## Детализированная пиксельная шестерёнка: 8 зубьев со скосами, тело кольца, ступица и отверстие.
func _draw_gear(center: Vector2) -> void:
	var cell: float = maxf(1.0, floorf(minf(size.x, size.y) / 28.0))
	# Сетка 28×28 клеток, центр в (0,0).
	var base := Color(0.9, 0.92, 0.95, 0.96)
	var hi := Color(1.0, 1.0, 1.0, 0.98)
	var sh := Color(0.6, 0.63, 0.69, 0.95)
	var deep := Color(0.36, 0.39, 0.45, 0.95)
	var teeth := []
	for k in 8:
		var a := float(k) * PI / 4.0
		teeth.append(Vector2(cos(a), sin(a)))
	for gy in range(-13, 14):
		for gx in range(-13, 14):
			var cx := float(gx) + 0.5
			var cy := float(gy) + 0.5
			var r := sqrt(cx * cx + cy * cy)
			if r < 4.9:
				continue  # отверстие в центре
			var solid := false
			# Кольцо шестерёнки.
			if r >= 5.1 and r <= 9.4:
				solid = true
			# Зубья: выступы по 8 направлениям.
			if not solid:
				for d in teeth:
					var along: float = cx * d.x + cy * d.y
					var perp: float = absf(-cx * d.y + cy * d.x)
					if along >= 8.2 and along <= 12.4 and perp <= 1.65 - maxf(0.0, along - 11.0) * 0.55:
						solid = true
						break
			if not solid:
				continue
			# Внутренняя ступица.
			var col := base
			if r >= 6.9 and r <= 7.7:
				col = deep  # тёмная канавка вокруг ступицы
			elif r < 6.2:
				col = hi if (cx + cy < 0.0) else base
			elif cx > cy + 1.5:
				col = sh
			elif cx + cy < -4.0:
				col = hi
			var px: float = round(center.x + (float(gx) + 0.5) * cell - cell * 0.5)
			var py: float = round(center.y + (float(gy) + 0.5) * cell - cell * 0.5)
			draw_rect(Rect2(px, py, cell, cell), col, true)
