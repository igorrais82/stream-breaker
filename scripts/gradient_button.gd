class_name GradientButton
extends Button
## Большая квадратная кнопка главного меню: тёмный вертикальный градиент сверху вниз,
## детализированная пиксель-иконка, заголовок, короткая подпись и пиксельная стрелка.

var title := ""
var subtitle := ""
var colors: Array = [Color(0.16, 0.5, 0.28), Color(0.05, 0.22, 0.12)]
var ink := Color(0.96, 0.97, 0.93)
var icon_kind := "story"
var _hovered := false
var _tex: ImageTexture
var _tex_key := ""


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(548, 112)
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
	var key := "%s|%d|%d" % [str(colors), sz.x, sz.y]
	if _tex != null and _tex_key == key:
		return
	_tex_key = key
	# Строго вертикальный градиент сверху вниз, почти квадратные углы.
	_tex = UITheme.gradient_texture(colors, sz, 3, true)


func _draw() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	_ensure_tex()
	var r := Rect2(Vector2.ZERO, size)
	draw_texture_rect(_tex, r, false)
	var focused := has_focus()
	if focused:
		draw_rect(Rect2(3, 3, size.x - 6, size.y - 6), Color(1, 1, 1, 0.1), true)
	# Тонкая рамка: при наведении светлее, при фокусе геймпада — яркая белая.
	draw_rect(Rect2(0.0, 0.0, size.x, size.y), Color(1, 1, 1, 0.95 if focused else (0.55 if _hovered else 0.18)), false, 4.0 if focused else 2.0)
	# Пиксельная «фаска» сверху и тёмная линия снизу.
	draw_rect(Rect2(2.0, 2.0, size.x - 4.0, 2.0), Color(1, 1, 1, 0.08 if not _hovered else 0.15), true)
	draw_rect(Rect2(2.0, size.y - 4.0, size.x - 4.0, 2.0), Color(0, 0, 0, 0.28), true)
	# Уголки-засечки в пиксельном стиле.
	for corner in [Vector2(6, 6), Vector2(size.x - 12, 6), Vector2(6, size.y - 12), Vector2(size.x - 12, size.y - 12)]:
		draw_rect(Rect2(corner.x, corner.y, 6.0, 2.0), Color(1, 1, 1, 0.22), true)
		draw_rect(Rect2(corner.x, corner.y, 2.0, 6.0), Color(1, 1, 1, 0.22), true)
	if _hovered:
		draw_rect(Rect2(2.0, 2.0, size.x - 4.0, size.y - 4.0), Color(1, 1, 1, 0.07), true)

	var icon_sz := minf(84.0, size.y - 24.0)
	var icon_rect := Rect2(22.0, (size.y - icon_sz) * 0.5, icon_sz, icon_sz)
	# Квадратная плашка под иконку с пиксельным вырезом углов.
	draw_rect(icon_rect, Color(0, 0, 0, 0.24), true)
	draw_rect(Rect2(icon_rect.position.x + 4.0, icon_rect.position.y, icon_sz - 8.0, 2.0), Color(1, 1, 1, 0.12), true)
	draw_rect(Rect2(icon_rect.position.x + 4.0, icon_rect.end.y - 2.0, icon_sz - 8.0, 2.0), Color(0, 0, 0, 0.3), true)
	draw_rect(icon_rect, Color(1, 1, 1, 0.18), false, 2.0)
	_draw_icon(icon_rect.position, icon_sz, icon_kind)

	var text_x := icon_rect.end.x + 24.0
	var f := UITheme.body_font()
	var title_px := 36
	var sub_px := 18
	var title_y := size.y * 0.5 - 2.0
	draw_string(f, Vector2(text_x + 3.0, title_y + 3.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_px, Color(0, 0, 0, 0.55))
	draw_string(f, Vector2(text_x, title_y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_px, ink)
	draw_string(f, Vector2(text_x, title_y + 28.0), subtitle, HORIZONTAL_ALIGNMENT_LEFT, size.x - text_x - 58.0, sub_px, Color(ink.r, ink.g, ink.b, 0.8))

	# Пиксельная стрелка-уголок.
	var ax := size.x - 42.0 + (4.0 if _hovered else 0.0)
	var cy := size.y * 0.5
	var ac := Color(ink.r, ink.g, ink.b, 0.9)
	for i in 5:
		var off := float(i) * 4.0
		draw_rect(Rect2(ax - 12.0 + off, cy - 16.0 + off, 4.0, 4.0), ac, true)
		draw_rect(Rect2(ax - 12.0 + off, cy + 12.0 - off, 4.0, 4.0), ac, true)


# ====================================================================== ИКОНКИ

func _draw_icon(origin: Vector2, sz: float, kind: String) -> void:
	# Рисуем на сетке 26×26 «пикселей» и масштабируем — иконки всегда чёткие и детальные.
	var cell := sz / 28.0
	var ox := origin.x + (sz - cell * 26.0) * 0.5
	var oy := origin.y + (sz - cell * 26.0) * 0.5
	if kind == "story":
		_draw_building_icon(ox, oy, cell)
	else:
		_draw_sand_icon(ox, oy, cell)


func _px(ox: float, oy: float, cell: float, x: int, y: int, w: int, h: int, col: Color) -> void:
	draw_rect(Rect2(ox + float(x) * cell, oy + float(y) * cell, float(w) * cell, float(h) * cell), col, true)


## Здание: центральный корпус с черепичной крышей, труба, два крыла, светящиеся окна с переплётами,
## двустворчатая дверь с крыльцом, ступени, антенна и кусты у основания.
func _draw_building_icon(ox: float, oy: float, cell: float) -> void:
	var c := ink
	var c_dim := Color(ink.r, ink.g, ink.b, 0.62)
	var c_dark := Color(ink.r * 0.35, ink.g * 0.35, ink.b * 0.35, 0.95)
	var cut := Color(0.02, 0.05, 0.04, 0.9)
	var glow := Color(1.0, 0.84, 0.42, 0.95)
	# Задние крылья.
	_px(ox, oy, cell, 1, 10, 6, 13, c_dim)
	_px(ox, oy, cell, 19, 10, 6, 13, c_dim)
	_px(ox, oy, cell, 0, 11, 1, 12, c_dark)
	_px(ox, oy, cell, 25, 11, 1, 12, c_dark)
	_px(ox, oy, cell, 1, 9, 6, 1, c)
	_px(ox, oy, cell, 19, 9, 6, 1, c)
	# Центральный корпус.
	_px(ox, oy, cell, 7, 8, 12, 15, c)
	_px(ox, oy, cell, 7, 8, 1, 15, c_dim)
	_px(ox, oy, cell, 18, 8, 1, 15, c_dark)
	# Крыша ступенчатая, с «черепицей».
	for row in 5:
		var w := 16 - row * 3
		_px(ox, oy, cell, 13 - w / 2, 3 + row, w, 1, c)
		if w >= 6:
			for tx in range(1, w - 1, 2):
				_px(ox, oy, cell, 13 - w / 2 + tx, 3 + row, 1, 1, c_dark)
	_px(ox, oy, cell, 7, 8, 12, 1, c_dark)
	# Труба.
	_px(ox, oy, cell, 16, 1, 3, 5, c_dim)
	_px(ox, oy, cell, 15, 0, 5, 1, c)
	_px(ox, oy, cell, 17, 2, 1, 3, c_dark)
	# Антенна.
	_px(ox, oy, cell, 9, 0, 1, 4, c_dim)
	_px(ox, oy, cell, 8, 1, 3, 1, c_dim)
	# Окна центра: 2 этажа по 3 окна, тёплое свечение + переплёты.
	for row in 2:
		for col_i in 3:
			var wx := 8 + col_i * 4
			var wy := 10 + row * 5
			_px(ox, oy, cell, wx - 1, wy - 1, 4, 4, c_dark)
			_px(ox, oy, cell, wx, wy, 2, 2, glow)
			_px(ox, oy, cell, wx, wy + 2, 2, 1, glow.darkened(0.25))
	# Боковые окна.
	for wy2 in [12, 17]:
		_px(ox, oy, cell, 3, wy2, 2, 2, glow)
		_px(ox, oy, cell, 21, wy2, 2, 2, glow)
		_px(ox, oy, cell, 3, wy2 + 2, 2, 1, c_dark)
		_px(ox, oy, cell, 21, wy2 + 2, 2, 1, c_dark)
	# Дверь с аркой и крыльцом.
	_px(ox, oy, cell, 11, 17, 4, 6, cut)
	_px(ox, oy, cell, 12, 16, 2, 1, cut)
	_px(ox, oy, cell, 10, 16, 1, 7, c_dark)
	_px(ox, oy, cell, 15, 16, 1, 7, c_dark)
	_px(ox, oy, cell, 13, 17, 1, 6, c_dark)
	_px(ox, oy, cell, 14, 20, 1, 1, glow)
	_px(ox, oy, cell, 9, 23, 8, 1, c_dim)
	_px(ox, oy, cell, 8, 24, 10, 1, c_dim)
	_px(ox, oy, cell, 7, 25, 12, 1, c_dim)
	# Кусты и земля.
	_px(ox, oy, cell, 1, 24, 4, 2, c_dim)
	_px(ox, oy, cell, 21, 24, 4, 2, c_dim)
	_px(ox, oy, cell, 0, 25, 26, 1, Color(c_dim.r, c_dim.g, c_dim.b, 0.45))


## Песок и молоток: слоёные дюны, крупинки, молоток с деревянной рукоятью,
## стальным бойком и бликом, плюс пара искр-пикселей.
func _draw_sand_icon(ox: float, oy: float, cell: float) -> void:
	var c := ink
	var c_dim := Color(ink.r, ink.g, ink.b, 0.62)
	var c_dune := Color(ink.r, ink.g, ink.b, 0.42)
	var c_dune_d := Color(ink.r, ink.g, ink.b, 0.26)
	var c_dark := Color(0.07, 0.035, 0.008, 0.95)
	# Песчаные дюны: дальняя (полупрозрачная) и передняя с полосами слоёв.
	for row in 4:
		_px(ox, oy, cell, 4 + row, 16 + row, 18 - row * 2, 1, c_dune)
	_px(ox, oy, cell, 3, 20, 20, 1, c_dune)
	_px(ox, oy, cell, 2, 21, 22, 1, c_dune_d)
	_px(ox, oy, cell, 2, 22, 22, 1, c_dune_d)
	_px(ox, oy, cell, 1, 23, 24, 2, c_dune_d)
	_px(ox, oy, cell, 3, 25, 20, 1, c_dark)
	# Слои и крупинки песка.
	_px(ox, oy, cell, 6, 19, 5, 1, c_dune_d)
	_px(ox, oy, cell, 13, 21, 6, 1, c_dune_d)
	_px(ox, oy, cell, 3, 17, 1, 1, c_dim)
	_px(ox, oy, cell, 21, 16, 1, 1, c_dim)
	_px(ox, oy, cell, 24, 18, 1, 1, c_dune)
	_px(ox, oy, cell, 8, 15, 1, 1, c_dune)
	# Молоток: рукоять по диагонали снизу-слева вверх-вправо, с тёмной обводкой.
	var hx := [4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]
	var hy := [23, 22, 21, 20, 19, 18, 17, 16, 15, 14, 13]
	for i in hx.size():
		_px(ox, oy, cell, hx[i] - 1, hy[i] - 1, 4, 4, c_dark)
	for i in hx.size():
		_px(ox, oy, cell, hx[i], hy[i], 2, 2, c)
		_px(ox, oy, cell, hx[i] + 1, hy[i] + 1, 1, 1, c_dim)
	# Обмотка на рукояти.
	for i in [1, 2, 5, 6]:
		_px(ox, oy, cell, hx[i], hy[i], 2, 2, c_dark)
		_px(ox, oy, cell, hx[i], hy[i], 2, 1, c_dim)
	# Головка молотка: массивная, с тёмной обводкой, светлой гранью и бойком.
	_px(ox, oy, cell, 13, 4, 14, 8, c_dark)
	_px(ox, oy, cell, 14, 5, 11, 2, c)
	_px(ox, oy, cell, 14, 7, 11, 1, c_dim)
	_px(ox, oy, cell, 15, 8, 9, 1, c_dim)
	_px(ox, oy, cell, 16, 9, 7, 1, c)
	# Гвоздодёр слева.
	_px(ox, oy, cell, 11, 6, 3, 1, c)
	_px(ox, oy, cell, 11, 7, 2, 1, c_dim)
	_px(ox, oy, cell, 10, 8, 2, 1, c)
	# Блик на головке и тёмный торец.
	_px(ox, oy, cell, 16, 5, 5, 1, Color(1, 1, 1, 0.75))
	_px(ox, oy, cell, 24, 6, 1, 4, c_dark)
	_px(ox, oy, cell, 23, 7, 1, 1, c)
	# Искры-пиксели у бойка.
	_px(ox, oy, cell, 22, 2, 1, 1, c)
	_px(ox, oy, cell, 18, 1, 1, 1, c_dim)
	_px(ox, oy, cell, 25, 3, 1, 1, c_dim)
	_px(ox, oy, cell, 7, 11, 1, 1, c_dim)
	_px(ox, oy, cell, 3, 13, 1, 1, c_dim)
