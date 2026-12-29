class_name MapCard
extends Control
## Пиксельная карточка заказа-локации с нарисованным вручную превью:
## двухэтажный дом, хрущёвка, отель, офис VibeStream и склад на сваях.
## Закрытый заказ показывает порог пикового онлайна и текущий пик игрока.

signal chosen(map_id: String)
signal locked_clicked(map_id: String)

var map_id := "house2"
var selected := false
var locked := false
var hovered := false
var player_peak := 0
## В песочнице карточки не показывают зрителей/пик — там нет онлайна и денег.
var show_stream_info := true

const CARD_SIZE := Vector2(372, 170)
const PX := 4.0
const THUMB_ORIGIN := Vector2(12, 15)
const TX := 140.0


func _init() -> void:
	custom_minimum_size = CARD_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _on_hover(v: bool) -> void:
	hovered = v
	queue_redraw()


func _activate() -> void:
	if locked:
		locked_clicked.emit(map_id)
	else:
		chosen.emit(map_id)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			_activate()
	elif event.is_action_pressed("ui_accept"):
		accept_event()
		_activate()


func order_accent() -> Color:
	match map_id:
		"house3":
			return UITheme.PINK
		"manor":
			return UITheme.YELLOW
		"office":
			return UITheme.PURPLE
		"warehouse":
			return Color("#72f59a")
		"factory":
			return Color("#ff9b54")
		"tower":
			return Color("#c08bff")
		"boeing":
			return Color("#ffcf5a")
		_:
			return UITheme.CYAN


func _px(x: int, y: int, col: Color) -> void:
	draw_rect(Rect2(THUMB_ORIGIN.x + x * PX, THUMB_ORIGIN.y + y * PX, PX, PX), col, true)


func _pxr(x: int, y: int, w: int, h: int, col: Color) -> void:
	draw_rect(Rect2(THUMB_ORIGIN.x + x * PX, THUMB_ORIGIN.y + y * PX, w * PX, h * PX), col, true)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var accent := order_accent()
	if locked:
		accent = Color(0.5, 0.3, 0.36)
	# фон
	draw_rect(Rect2(Vector2.ZERO, Vector2(w, h)), Color(0.035, 0.055, 0.1, 0.93), true)
	if selected:
		draw_rect(Rect2(0, 0, w, h), Color(accent.r, accent.g, accent.b, 0.08), true)
	elif hovered:
		draw_rect(Rect2(0, 0, w, h), Color(1, 1, 1, 0.05), true)
	# рамка
	var focused := has_focus()
	var bw := 3.0 if (selected or focused) else 2.0
	var bc := accent if selected else (Color(1, 1, 1, 0.75) if (hovered and not locked) else Color(1, 1, 1, 0.2))
	if focused:
		bc = Color(1, 1, 1, 0.96)
		draw_rect(Rect2(0, 0, w, h), Color(1, 1, 1, 0.06), true)
	draw_rect(Rect2(1, 1, w - 2, h - 2), bc, false, bw)
	if selected:
		draw_rect(Rect2(7, 7, 10, 3), accent, true)
		draw_rect(Rect2(7, 7, 3, 10), accent, true)
	else:
		draw_rect(Rect2(w - 17, 7, 10, 3), accent, true)
		draw_rect(Rect2(w - 10, 7, 3, 10), accent, true)

	_draw_thumbnail()
	if locked:
		# затемняем превью и рисуем пиксельный замок
		draw_rect(Rect2(THUMB_ORIGIN.x - 2, THUMB_ORIGIN.y - 2, 28 * PX + 4, 32 * PX + 4), Color(0.02, 0.03, 0.07, 0.55), true)
		_draw_lock_px()

	# Текст
	var data: Dictionary = GameWorld.map_data(map_id)
	var name_col := Color(0.62, 0.64, 0.7) if locked else (accent if selected else Color.WHITE)
	var nm := str(data.get("name", ""))
	var name_size := 14 if nm.length() <= 10 else 12
	draw_string(UITheme.font(), Vector2(TX, 33), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, name_col)
	draw_string(UITheme.font(), Vector2(TX, 48), str(data.get("subtitle", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, UITheme.MUTED)
	draw_line(Vector2(TX, 55), Vector2(w - 14, 55), Color(1, 1, 1, 0.14), 1.0)
	draw_string(UITheme.font(), Vector2(TX, 71), "ЗАКАЗЧИК: " + str(data.get("client", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.84, 0.88, 0.95, 0.6 if locked else 1.0))
	if show_stream_info:
		draw_string(UITheme.font(), Vector2(TX, 88), "ЗРИТЕЛИ: %d" % int(data.get("viewers", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.72, 0.75, 0.82) if locked else UITheme.WHITE)
	else:
		draw_string(UITheme.font(), Vector2(TX, 88), "СВОБОДНАЯ ИГРА", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UITheme.CYAN)
	var diff_col := Color(0.5, 0.52, 0.58) if locked else UITheme.GREEN
	if str(data.get("difficulty", "")) == "СРЕДНЕ":
		diff_col = UITheme.YELLOW if not locked else diff_col
	elif str(data.get("difficulty", "")) == "СЛОЖНО":
		diff_col = UITheme.ORANGE if not locked else diff_col
	elif str(data.get("difficulty", "")) == "ХАРД":
		diff_col = UITheme.PINK if not locked else diff_col
	elif str(data.get("difficulty", "")) == "ФИНАЛ":
		diff_col = Color("#c08bff") if not locked else diff_col
	draw_string(UITheme.font(), Vector2(TX, 102), "%s · %d ЭТ. · %d КОМН." % [str(data.get("difficulty", "")), int(data.get("floors", 2)), int(data.get("rooms", 4))], HORIZONTAL_ALIGNMENT_LEFT, -1, 7, diff_col)
	if locked:
		draw_string(UITheme.font(), Vector2(TX, 121), "ПОРОГ ПИКА: %s" % UITheme.format_money(int(data.get("peak", 0))), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1.0, 0.5, 0.54))
	elif show_stream_info:
		draw_string(UITheme.font(), Vector2(TX, 121), "ОТКРЫТО", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UITheme.GREEN)
	else:
		draw_string(UITheme.font(), Vector2(TX, 121), "ДОСТУПНО", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UITheme.GREEN)
	if locked:
		draw_string(UITheme.font(), Vector2(TX, 149), "ВАШ ПИК: %s / %s" % [UITheme.format_money(player_peak), UITheme.format_money(int(data.get("peak", 0)))], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1.0, 0.52, 0.56))
	elif selected:
		draw_string(UITheme.font(), Vector2(TX, 149), "> ВЫБРАН", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, accent)
	else:
		draw_string(UITheme.font(), Vector2(TX, 149), "ВЫБРАТЬ ЗАКАЗ" if show_stream_info else "ВЫБРАТЬ ЛОКАЦИЮ", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.8, 0.84, 0.9, 0.75))


func _draw_lock_px() -> void:
	# Замок 9×10 пикселей по центру превью.
	var ox := 10
	var oy := 13
	var c := Color(1.0, 0.62, 0.66, 0.95)
	var d := Color(0.1, 0.08, 0.12, 0.95)
	_pxr(ox + 3, oy, 3, 1, c)
	_pxr(ox + 2, oy + 1, 1, 3, c)
	_pxr(ox + 6, oy + 1, 1, 3, c)
	_pxr(ox + 1, oy + 4, 7, 6, c)
	_pxr(ox + 4, oy + 6, 1, 2, d)
	_pxr(ox + 3, oy + 7, 3, 1, d)


func _draw_thumbnail() -> void:
	# рамка превью
	draw_rect(Rect2(THUMB_ORIGIN.x - 2, THUMB_ORIGIN.y - 2, 28 * PX + 4, 32 * PX + 4), Color(0.02, 0.03, 0.06, 1), true)
	# небо полосами
	var sky := [Color("#141b36"), Color("#1c2445"), Color("#2b2b52"), Color("#46345a"), Color("#6b3d5c"), Color("#a84e5c")]
	if map_id == "manor":
		sky = [Color("#1b2a4a"), Color("#27406a"), Color("#3a5a86"), Color("#6a739a"), Color("#c98b6e"), Color("#f0b070")]
	elif map_id == "office":
		sky = [Color("#0e1230"), Color("#171b45"), Color("#25225c"), Color("#3a2c74"), Color("#5b3a8c"), Color("#8a4aa0")]
	elif map_id == "warehouse":
		sky = [Color("#14223a"), Color("#1e3350"), Color("#2f4a63"), Color("#54696f"), Color("#a07a62"), Color("#d99a6c")]
	elif map_id == "factory":
		sky = [Color("#1a1626"), Color("#2a2038"), Color("#442d42"), Color("#6b3d45"), Color("#a8583f"), Color("#e0884a")]
	elif map_id == "tower":
		sky = [Color("#080d24"), Color("#0e1638"), Color("#182152"), Color("#28296b"), Color("#443680"), Color("#6a4694")]
	elif map_id == "boeing":
		sky = [Color("#1a2548"), Color("#2b3668"), Color("#54457f"), Color("#935888"), Color("#d97a62"), Color("#f2ae5c")]
	for i in 6:
		_pxr(0, i * 3, 28, 3, sky[i])
	# солнце/луна
	if map_id == "manor":
		_pxr(20, 2, 4, 4, Color("#ffe6a8"))
		_pxr(19, 3, 6, 2, Color("#ffe6a8"))
	elif map_id == "office":
		_pxr(21, 2, 2, 2, Color("#e8e2ff"))
		_px(20, 3, Color("#e8e2ff"))
		_px(23, 3, Color("#e8e2ff"))
		_px(21, 1, Color("#e8e2ff"))
		_px(21, 4, Color("#e8e2ff"))
	elif map_id == "factory":
		_pxr(20, 4, 5, 5, Color("#ffb45e"))
		_pxr(19, 5, 7, 3, Color("#ffb45e"))
		_pxr(21, 3, 3, 7, Color("#ffb45e"))
		_pxr(21, 5, 3, 2, Color("#ffe0a6"))
	elif map_id == "tower":
		_pxr(21, 2, 3, 3, Color("#e8e2ff"))
		_px(20, 3, Color("#e8e2ff"))
		_px(24, 3, Color("#e8e2ff"))
		_px(22, 1, Color("#e8e2ff"))
		_px(22, 5, Color("#e8e2ff"))
	elif map_id == "boeing":
		# Низкое закатное солнце у горизонта и тонкие перистые полосы.
		_pxr(19, 7, 6, 4, Color("#ffd889"))
		_pxr(18, 8, 8, 2, Color("#ffd889"))
		_pxr(20, 6, 4, 6, Color("#ffe2a6"))
		for cst in [[3, 4, 5], [12, 3, 4], [7, 7, 6], [23, 5, 3]]:
			_pxr(int(cst[0]), int(cst[1]), int(cst[2]), 1, Color(0.98, 0.78, 0.72, 0.38))
	else:
		_pxr(21, 2, 3, 3, Color("#ffd27a"))
		_pxr(22, 1, 1, 5, Color("#ffd27a"))
		_pxr(20, 3, 5, 1, Color("#ffe3a0"))
	# звёзды
	for s in [[3, 2], [8, 1], [14, 3], [18, 1], [6, 5], [25, 6]]:
		_px(int(s[0]), int(s[1]), Color(0.95, 0.93, 0.88, 0.75))
	# земля
	_pxr(0, 24, 28, 8, Color("#1f3b25"))
	_pxr(0, 24, 28, 1, Color("#356234"))
	for i in 9:
		_pxr((i * 5 + 2) % 27, 26 + (i % 3), 2, 1, Color("#2b5030"))
	# дорожка
	_pxr(12, 24, 3, 8, Color("#7b828d"))
	_pxr(13, 24, 1, 8, Color("#9aa2ad"))
	for d in [26, 29]:
		_px(12, d, Color("#5d6570"))
	if map_id == "factory":
		# асфальтированная промзона вместо газона у ворот
		_pxr(0, 25, 28, 7, Color("#2a303d"))
		_pxr(0, 25, 28, 1, Color("#3a4252"))
		_pxr(11, 25, 5, 7, Color("#4c5666"))
		_pxr(12, 25, 3, 7, Color("#687386"))
		for d2 in [27, 30]:
			_pxr(11, d2, 5, 1, Color("#3a4252"))
	elif map_id == "tower":
		# ночная площадь с плиткой и бордюром
		_pxr(0, 25, 28, 7, Color("#252c40"))
		_pxr(0, 25, 28, 1, Color("#3b4460"))
		_pxr(10, 25, 8, 7, Color("#333c56"))
		for gx in [2, 6, 10, 14, 18, 22, 26]:
			_pxr(gx, 26, 1, 6, Color("#1c2233"))
		_pxr(12, 26, 4, 6, Color("#46516e"))
		_px(13, 28, Color("#8f7bff"))
		_px(14, 30, Color("#8f7bff"))
	elif map_id == "boeing":
		# Закатная взлётная полоса: асфальт, осевая разметка и огни.
		_pxr(0, 25, 28, 7, Color("#1b202c"))
		_pxr(0, 25, 28, 1, Color("#3a4152"))
		for lz in [26, 28, 30]:
			_pxr(3, lz, 3, 1, Color("#d9d6c4"))
			_pxr(22, lz, 3, 1, Color("#d9d6c4"))
		for lx2 in [0, 27]:
			_px(lx2, 25, Color("#ffe08a"))
			_px(lx2, 29, Color("#ffe08a"))
	draw_rect(Rect2(THUMB_ORIGIN.x - 2, THUMB_ORIGIN.y - 2, 28 * PX + 4, 32 * PX + 4), Color(1, 1, 1, 0.18), false, 1.0)

	match map_id:
		"house3":
			_tree(2, 19, 4)
			_tree(22, 18, 5)
			_draw_house3()
		"manor":
			_tree(0, 17, 7)
			_tree(25, 18, 6)
			_draw_manor()
		"office":
			_tree(0, 18, 6)
			_tree(25, 17, 7)
			_draw_office()
		"warehouse":
			_tree(1, 18, 6)
			_tree(25, 17, 7)
			_draw_warehouse()
		"factory":
			_draw_factory()
		"tower":
			_tree(1, 20, 5)
			_tree(25, 19, 6)
			_draw_tower()
		"boeing":
			_draw_boeing()
		_:
			_tree(2, 19, 4)
			_tree(22, 18, 5)
			_draw_house2()

	# трава/цветы
	for f in [[4, 28], [19, 30], [24, 27], [8, 31], [17, 26]]:
		_px(int(f[0]), int(f[1]), Color("#ffd447"))


func _tree(x: int, top: int, trunk: int) -> void:
	_pxr(x + 1, top + 3, 1, trunk, Color("#4a3020"))
	_pxr(x, top + 1, 3, 3, Color("#1d4a27"))
	_pxr(x - 1, top + 2, 5, 2, Color("#24602d"))
	_pxr(x, top, 3, 2, Color("#2e7434"))
	_pxr(x, top + 2, 2, 1, Color("#3f8a3d"))
	_px(x + 2, top + 3, Color("#163b20"))


func _draw_house2() -> void:
	var wall := Color("#c26540")
	var wall_l := Color("#de7d52")
	var wall_d := Color("#8f452f")
	var roof := Color("#2c3a5c")
	var roof_l := Color("#455a86")
	# корпус 2 этажа
	_pxr(5, 12, 17, 12, wall)
	_pxr(5, 12, 1, 12, wall_d)
	_pxr(21, 12, 1, 12, wall_d)
	_pxr(5, 12, 17, 1, wall_l)
	# кирпичные штрихи
	for y in [15, 18, 21]:
		for x in [7, 11, 15, 19]:
			_px(x + (y % 2), y, wall_d)
	# крыша ступенями
	_pxr(12, 4, 3, 2, roof_l)
	_pxr(10, 6, 7, 2, roof)
	_pxr(7, 8, 13, 2, roof)
	_pxr(4, 10, 19, 2, roof)
	_pxr(4, 10, 19, 1, roof_l)
	_px(3, 11, roof_l)
	_px(23, 11, roof_l)
	_pxr(6, 9, 2, 1, roof_l)
	# труба
	_pxr(17, 4, 2, 5, Color("#343843"))
	_pxr(17, 4, 2, 1, Color("#596070"))
	# окна: 2 ряда по 3
	for fy in [14, 19]:
		for wx in [7, 12, 17]:
			_pxr(wx, fy, 3, 3, Color("#ffd77a") if wx != 12 else Color("#7fe7ff"))
			_px(wx, fy, Color("#fff4c7"))
			_px(wx + 2, fy + 2, Color("#8a6a3a"))
			_pxr(wx - 1, fy + 3, 5, 1, Color("#e7e1d2"))
	# дверь
	_pxr(13, 21, 2, 3, Color("#3b2419"))
	_px(13, 21, Color("#5c3927"))
	_px(14, 22, Color("#ffd447"))
	# крыльцо
	_pxr(12, 24, 4, 1, Color("#9aa3af"))
	# лужа и батут во дворе
	_pxr(18, 27, 3, 1, Color("#4d9de0"))
	_px(17, 27, Color("#4d9de0"))
	_pxr(18, 26, 2, 1, Color("#8ad8ff"))
	_pxr(5, 26, 4, 1, Color("#4de8ff"))
	_px(6, 25, Color("#ff4d8d"))
	_px(7, 25, Color("#ff4d8d"))


func _draw_house3() -> void:
	var wall := Color("#8d96a5")
	var wall_l := Color("#b3bcc9")
	var wall_d := Color("#5d6677")
	var accent := Color("#3a2b2e")
	var roof := Color("#263354")
	var roof_l := Color("#3f547f")
	# 3 этажа
	_pxr(5, 10, 18, 14, wall)
	_pxr(5, 10, 1, 14, wall_d)
	_pxr(22, 10, 1, 14, wall_d)
	_pxr(5, 10, 18, 1, wall_l)
	_pxr(5, 17, 18, 1, wall_d)
	_pxr(5, 22, 18, 1, wall_d)
	# угловые тёмные вставки
	_pxr(5, 10, 2, 14, accent)
	_pxr(21, 10, 2, 14, accent)
	# крыша высокая
	_pxr(13, 1, 2, 2, roof_l)
	_pxr(12, 3, 4, 2, roof)
	_pxr(10, 5, 8, 2, roof)
	_pxr(8, 7, 12, 3, roof)
	_pxr(5, 8, 18, 2, roof)
	_pxr(5, 8, 18, 1, roof_l)
	_px(5, 9, roof_l)
	_px(22, 9, roof_l)
	_pxr(17, 1, 2, 5, Color("#2c2f38"))
	_pxr(17, 1, 2, 1, Color("#565d6c"))
	# окна 3 ряда
	for fy in [12, 16, 20]:
		for wx in [8, 12, 16, 19]:
			var lit := Color("#ffd77a") if (wx + fy) % 3 != 0 else Color("#7fe7ff")
			_pxr(wx, fy, 2, 2, lit)
			_px(wx, fy, Color("#fff3c4"))
			_pxr(wx, fy + 2, 2, 1, Color("#c9d1dc"))
	# дверь
	_pxr(13, 21, 2, 3, Color("#3b2419"))
	_px(14, 22, Color("#ffd447"))
	_pxr(12, 24, 4, 1, Color("#aeb6c2"))
	# разлом на углу и обломки
	_px(20, 13, Color("#141b2e"))
	_px(21, 14, Color("#141b2e"))
	_px(19, 15, Color("#141b2e"))
	_px(20, 16, Color("#6b3d5c"))
	for b in [[25, 11], [26, 14], [24, 8], [26, 19]]:
		_px(int(b[0]), int(b[1]), Color("#c26540"))
		_px(int(b[0]) + 1, int(b[1]), Color("#de7d52"))
	# лужа, плита, батут
	_pxr(19, 27, 3, 1, Color("#4d9de0"))
	_px(18, 27, Color("#4d9de0"))
	_pxr(19, 26, 2, 1, Color("#8ad8ff"))
	_pxr(24, 26, 2, 2, Color("#ffd447"))
	_pxr(4, 26, 4, 1, Color("#4de8ff"))
	_px(5, 25, Color("#ff4d8d"))
	_px(6, 25, Color("#ff4d8d"))


func _draw_manor() -> void:
	# Усадьба: светлые стены, два этажа, портик с колоннами и треугольным фронтоном, фонтан во дворе.
	var wall := Color("#e2d3b4")
	var wall_l := Color("#f5ebd3")
	var wall_d := Color("#b7a381")
	var roof := Color("#2c3a5c")
	var roof_l := Color("#465a86")
	var roof_d := Color("#1c2740")
	var col := Color("#f7f1e3")
	var col_d := Color("#c9bea6")
	var trim := Color("#8a6f45")
	var gold := Color("#ffd447")
	var lit := Color("#ffd77a")
	var cyan := Color("#7fe7ff")
	# боковые крылья (ниже центрального объёма)
	_pxr(2, 19, 3, 5, wall_d)
	_pxr(2, 19, 3, 1, wall_l)
	_pxr(2, 18, 3, 1, trim)
	_pxr(23, 19, 3, 5, wall_d)
	_pxr(23, 19, 3, 1, wall_l)
	_pxr(23, 18, 3, 1, trim)
	# основной корпус
	_pxr(4, 13, 20, 11, wall)
	_pxr(4, 13, 1, 11, wall_d)
	_pxr(23, 13, 1, 11, wall_d)
	_pxr(4, 13, 20, 1, wall_l)
	_pxr(4, 17, 20, 1, wall_d)
	_pxr(4, 23, 20, 1, Color("#8d8a86"))
	# крыша-шатёр со ступенями
	_pxr(11, 7, 6, 1, roof_l)
	_pxr(9, 8, 10, 1, roof)
	_pxr(7, 9, 14, 1, roof)
	_pxr(5, 10, 18, 1, roof)
	_pxr(4, 11, 20, 1, roof)
	_pxr(4, 12, 20, 1, roof_d)
	_px(4, 11, roof_l)
	_px(23, 11, roof_l)
	# трубы
	_pxr(6, 5, 2, 4, Color("#3b3e47"))
	_pxr(6, 5, 2, 1, Color("#6a6f7c"))
	_pxr(20, 5, 2, 4, Color("#3b3e47"))
	_pxr(20, 5, 2, 1, Color("#6a6f7c"))
	# окна второго этажа
	for wx in [5, 8, 18, 21]:
		_pxr(wx, 14, 2, 3, lit)
		_px(wx, 14, Color("#fff4c7"))
		_pxr(wx, 16, 2, 1, Color("#c9a56a"))
		_pxr(wx, 13, 2, 1, col)
	# центральное окно над портиком
	_pxr(12, 14, 4, 3, cyan)
	_pxr(13, 13, 2, 1, cyan)
	_px(12, 14, Color("#e6fbff"))
	_px(13, 15, Color("#3a7fa8"))
	_px(14, 14, Color("#3a7fa8"))
	# окна первого этажа
	for wx in [5, 8, 18, 21]:
		_pxr(wx, 19, 2, 3, Color("#ffe08a"))
		_px(wx, 19, Color("#fff4c7"))
		_pxr(wx, 18, 2, 1, col)
	# портик: фронтон, антаблемент, колонны
	_pxr(12, 9, 4, 1, col)
	_pxr(11, 10, 6, 1, col)
	_pxr(10, 11, 8, 1, col)
	_pxr(9, 12, 10, 1, col_d)
	_pxr(9, 13, 10, 1, trim)
	_pxr(9, 13, 10, 1, trim)
	_pxr(12, 11, 4, 1, gold)
	_pxr(13, 10, 2, 1, gold)
	_pxr(8, 24, 12, 1, Color("#9aa3af"))
	for cx in [10, 12, 15, 17]:
		_pxr(cx, 14, 1, 10, col)
		_pxr(cx + 1, 15, 1, 9, col_d)
		_pxr(cx, 22, 2, 2, col)
		_pxr(cx - 1, 14, 3, 1, col)
		_pxr(cx - 1, 23, 3, 1, col_d)
	# дверь
	_pxr(13, 20, 2, 4, Color("#4a2e1d"))
	_pxr(13, 19, 2, 1, Color("#6b452b"))
	_px(14, 22, gold)
	# фонари у входа
	_px(9, 18, gold)
	_px(18, 18, gold)
	# фонтан во дворе
	_pxr(8, 29, 6, 1, Color("#8f98a4"))
	_pxr(9, 28, 4, 1, Color("#6fd8f0"))
	_pxr(10, 26, 2, 2, Color("#b9c0ca"))
	_pxr(10, 25, 2, 1, Color("#a8e9fa"))
	_px(11, 23, Color("#d8f6ff"))
	_px(11, 24, Color("#8ad8ff"))


func _draw_office() -> void:
	# Офис VibeStream: стеклянный корпус с бетонными перекрытиями, розовым неоном и вывеской VIBE на крыше.
	var conc := Color("#b6bcc7")
	var conc_l := Color("#dde2ea")
	var conc_d := Color("#7c8390")
	var glass := Color("#2f6f9e")
	var glass_l := Color("#4b93c4")
	var glass_d := Color("#1d4568")
	var cyan := Color("#7fe7ff")
	var pink := Color("#ff5c9a")
	var yellow := Color("#ffd447")
	# корпус
	_pxr(4, 8, 20, 16, conc)
	_pxr(4, 8, 1, 16, conc_l)
	_pxr(23, 8, 1, 16, conc_d)
	_pxr(4, 23, 20, 1, conc_d)
	# верхний этаж: стеклянная лента
	for x in range(5, 23):
		if x % 4 == 1:
			continue
		var c := glass
		if x % 4 == 2:
			c = glass_l
		_pxr(x, 9, 1, 4, c)
		_px(x, 9, cyan)
	_pxr(11, 10, 2, 2, Color("#2a7fa8"))
	_pxr(18, 10, 2, 1, Color("#8fd8f4"))
	# межэтажное перекрытие с розовым неоном
	_pxr(4, 13, 20, 2, conc_l)
	_pxr(5, 14, 18, 1, pink)
	# первый этаж: витрины и лобби
	for x in range(5, 23):
		if x % 4 == 1:
			continue
		_pxr(x, 15, 1, 8, glass if x % 4 == 0 else glass_d)
		_px(x, 15, Color("#5aa3cf"))
	# отражения и люди-тени в окнах
	_pxr(7, 18, 2, 2, Color("#3b86b5"))
	_pxr(15, 17, 2, 3, Color("#2b6d99"))
	_px(19, 18, Color("#ffd77a"))
	_px(20, 18, yellow)
	_pxr(6, 21, 1, 1, pink)
	# входная группа
	_pxr(11, 19, 6, 4, Color("#102b45"))
	_pxr(11, 18, 6, 1, conc_l)
	_pxr(13, 20, 2, 3, Color("#1e4a70"))
	_px(14, 21, cyan)
	_pxr(10, 17, 8, 1, pink)
	_pxr(8, 24, 12, 1, Color("#9aa3af"))
	# парапет и крыша
	_pxr(3, 6, 22, 2, conc_l)
	_pxr(3, 6, 22, 1, Color("#f0f3f7"))
	# вывеска VIBE на крыше
	_pxr(5, 2, 18, 4, Color("#141a2e"))
	_pxr(5, 2, 18, 1, Color("#2a3350"))
	_px(7, 1, conc_d)
	_px(20, 1, conc_d)
	# V
	_px(7, 3, cyan)
	_px(9, 3, cyan)
	_px(7, 4, cyan)
	_px(9, 4, cyan)
	_px(8, 5, cyan)
	# I
	_px(11, 3, cyan)
	_px(11, 4, cyan)
	_px(11, 5, cyan)
	# B
	_px(13, 3, pink)
	_px(14, 3, pink)
	_px(13, 4, pink)
	_px(15, 4, pink)
	_px(13, 5, pink)
	_px(14, 5, pink)
	# E
	_px(17, 3, pink)
	_px(18, 3, pink)
	_px(19, 3, pink)
	_px(17, 4, pink)
	_px(18, 4, pink)
	_px(17, 5, pink)
	_px(18, 5, pink)
	_px(19, 5, pink)
	# антенна с маячком
	_pxr(22, 0, 1, 6, conc_d)
	_px(22, 0, pink)
	# дорожка-пандус и газон у входа
	_pxr(4, 25, 3, 1, Color("#3d6f8f"))
	_pxr(22, 25, 2, 1, pink)


func _draw_warehouse() -> void:
	# Склад на сваях у воды: деревянный ангар с двускатной крышей, большие ворота и пирс.
	var wall := Color("#8a6238")
	var wall_l := Color("#b07d48")
	var wall_d := Color("#5f4226")
	var roof := Color("#39455c")
	var roof_l := Color("#56678a")
	var roof_d := Color("#262f42")
	var water := Color("#1d3d5c")
	# вода и пирс
	_pxr(0, 27, 28, 5, water)
	for i in 5:
		_pxr(2 + i * 5, 28 + (i % 2), 3, 1, Color("#2f5a80"))
		_pxr(6 + i * 4, 30 - (i % 2), 2, 1, Color("#3d7096"))
	_pxr(8, 25, 13, 2, Color("#6b5138"))
	_pxr(8, 25, 13, 1, Color("#8c6b47"))
	# сваи
	for sx in [5, 8, 11, 14, 17, 20, 23]:
		_pxr(sx, 24, 1, 5, Color("#3d2c1d"))
	# корпус ангара
	_pxr(4, 11, 20, 13, wall)
	_pxr(4, 11, 1, 13, wall_d)
	_pxr(23, 11, 1, 13, wall_d)
	_pxr(4, 11, 20, 1, wall_l)
	for y in [14, 17, 20]:
		_pxr(5, y, 18, 1, wall_d)
	# крыша
	_pxr(12, 3, 4, 2, roof_l)
	_pxr(9, 5, 10, 2, roof)
	_pxr(6, 7, 16, 2, roof)
	_pxr(3, 9, 22, 2, roof)
	_pxr(3, 9, 22, 1, roof_l)
	_pxr(3, 11, 22, 1, roof_d)
	# вентиляция на крыше
	_pxr(8, 5, 2, 3, roof_d)
	_pxr(8, 5, 2, 1, roof_l)
	_pxr(18, 6, 2, 3, roof_d)
	# большие ворота с крестовиной
	_pxr(10, 15, 8, 9, Color("#3a2a1c"))
	_pxr(11, 16, 6, 8, wall_d)
	for i in 6:
		_pxr(11 + i, 16 + i, 1, 1, wall_l)
		_pxr(16 - i, 16 + i, 1, 1, wall_l)
	# фонарь над воротами
	_pxr(13, 13, 2, 2, Color("#ffd98a"))
	_pxr(14, 12, 1, 1, Color("#ffe6a8"))
	# ящики и бочка у входа
	_pxr(5, 21, 3, 3, Color("#b98b4f"))
	_pxr(5, 21, 3, 1, Color("#d6a765"))
	_pxr(5, 23, 3, 1, Color("#7c5a30"))
	_pxr(20, 22, 3, 2, Color("#a6703f"))
	_pxr(20, 22, 3, 1, Color("#c98c52"))
	_pxr(21, 20, 1, 2, Color("#b98b4f"))
	# вода у свай
	_pxr(4, 29, 4, 1, Color("#132b44"))
	_pxr(19, 30, 5, 1, Color("#132b44"))


func _draw_factory() -> void:
	# Завод «Гудрон»: тёмно-кирпичный цех с лентами окон, широкими воротами, цистернами на крыше и полосатой трубой.
	var wall := Color("#7a4a3a")
	var wall_l := Color("#a2654b")
	var wall_d := Color("#4c2f2b")
	var roof := Color("#2b3242")
	var roof_l := Color("#46506a")
	var conc := Color("#8b8f9a")
	var conc_l := Color("#bfc4ce")
	var dark := Color("#1a1d27")
	var glass := Color("#3a7597")
	var glass_l := Color("#67b3d6")
	var warm := Color("#ffd77a")
	var warm_l := Color("#fff0bd")
	var orange := Color("#ff9b54")
	# корпус цеха
	_pxr(4, 10, 20, 15, wall)
	_pxr(4, 10, 1, 15, wall_d)
	_pxr(23, 10, 1, 15, wall_d)
	_pxr(4, 10, 20, 1, wall_l)
	_pxr(4, 12, 20, 1, wall_d)
	_pxr(4, 16, 20, 1, wall_d)
	_pxr(4, 24, 20, 1, Color("#3a2a2a"))
	# кирпичные штрихи
	for yy in [11, 14, 18, 21]:
		for xx in [6, 9, 13, 17, 21]:
			_px(xx + (yy % 2), yy, wall_d)
	# плоская крыша с парапетом и стеклянными фонарями
	_pxr(3, 8, 22, 2, roof)
	_pxr(3, 8, 22, 1, roof_l)
	_pxr(3, 10, 22, 1, roof)
	_pxr(7, 9, 3, 1, glass_l)
	_pxr(14, 9, 3, 1, glass_l)
	_pxr(19, 9, 2, 1, glass)
	# цистерна на крыше слева
	_pxr(5, 4, 4, 5, conc)
	_pxr(5, 4, 1, 5, conc_l)
	_pxr(8, 4, 1, 5, Color("#6d717c"))
	_pxr(5, 5, 4, 1, Color("#6d717c"))
	_pxr(5, 7, 4, 1, Color("#6d717c"))
	_pxr(6, 3, 2, 1, conc_l)
	# труба справа: красно-белые бандажи, оголовок и дым
	_pxr(23, 2, 3, 7, wall_d)
	for yy in [3, 5, 7]:
		_pxr(23, yy, 3, 1, conc_l if yy == 5 else orange)
	_pxr(22, 1, 5, 1, conc)
	_pxr(24, 1, 1, 1, dark)
	_px(27, 0, Color(0.78, 0.8, 0.86, 0.55))
	_px(26, 1, Color(0.7, 0.72, 0.8, 0.5))
	_px(27, 2, Color(0.62, 0.65, 0.74, 0.4))
	# верхний ряд окон под крышей
	for wx in [6, 10, 14, 18, 21]:
		_pxr(wx, 11, 2, 1, glass)
		_px(wx, 11, glass_l)
		_pxr(wx, 13, 2, 2, glass if wx != 14 else glass_l)
		_px(wx, 13, glass_l)
		_pxr(wx, 15, 2, 1, wall_d)
	# нижний ряд окон по бокам от ворот
	for wx in [5, 9, 19, 22]:
		_pxr(wx, 18, 2, 3, warm if wx in [9, 19] else glass_l)
		_px(wx, 18, warm_l)
		_pxr(wx, 21, 2, 1, wall_d)
	# широкие ворота с крестовиной и фонарём над ними
	_pxr(11, 17, 6, 8, dark)
	_pxr(12, 18, 4, 7, wall_d)
	for i in 4:
		_px(12 + i, 21 + i, wall_l)
		_px(15 - i, 21 + i, wall_l)
	for i in 7:
		_px(12, 18 + i, wall_l)
		_px(15, 18 + i, wall_l)
	_pxr(13, 16, 2, 1, warm)
	_px(13, 16, warm_l)
	# лампа-прожектор на стене и трубы
	_pxr(5, 17, 5, 1, conc)
	_px(6, 18, warm)
	_px(4, 17, conc_l)
	# тара и бочки у ворот
	_pxr(5, 22, 3, 3, Color("#a56f42"))
	_pxr(5, 22, 3, 1, Color("#c98c55"))
	_pxr(19, 22, 2, 3, Color("#6f7a8c"))
	_pxr(19, 22, 2, 1, Color("#98a4b8"))
	_px(20, 23, orange)
	_pxr(22, 21, 2, 4, Color("#9a4a3a"))
	_pxr(22, 21, 2, 1, Color("#c4664c"))


func _draw_tower() -> void:
	# VibeStream Tower: 10-этажная стеклянная башня с бетонными простенками, подсвеченными студиями,
	# короной с неоновой вывеской и антенной-маячком.
	var conc := Color("#a9b0be")
	var conc_l := Color("#d6dbe6")
	var conc_d := Color("#6d7486")
	var roof := Color("#1d2338")
	var dark := Color("#0d1122")
	var glass := Color("#274b7e")
	var glass_l := Color("#3f78b4")
	var cyan := Color("#7fe7ff")
	var pink := Color("#ff6aa8")
	var purple := Color("#8f7bff")
	var warm := Color("#ffd77a")
	var white := Color("#f4f0ff")
	# основание-стилобат и вход
	_pxr(7, 23, 15, 3, Color("#2a3048"))
	_pxr(7, 23, 15, 1, conc_d)
	_pxr(12, 23, 4, 3, dark)
	_pxr(13, 24, 2, 2, warm)
	_px(13, 24, white)
	_pxr(9, 23, 2, 2, glass_l)
	_pxr(17, 23, 2, 2, glass_l)
	# ствол башни: бетонный каркас
	_pxr(8, 6, 13, 19, conc)
	_pxr(8, 6, 1, 19, conc_d)
	_pxr(20, 6, 1, 19, conc_d)
	# 10 этажей по 2 пикселя: витражные ленты с тёплыми и розовыми окнами
	for fi in 10:
		var yb: int = 24 - fi * 2
		_pxr(9, yb - 1, 11, 1, conc_l if fi % 2 == 0 else conc)
		for ci in 5:
			var wx: int = 10 + ci * 2
			var kind: int = (ci * 3 + fi * 2) % 6
			var c1 := glass
			var c2 := glass_l
			if kind == 0:
				c1 = warm
				c2 = Color("#fff0bd")
			elif kind == 2:
				c1 = pink
				c2 = Color("#ff9cc4")
			elif kind == 4:
				c1 = glass_l
				c2 = cyan
			_pxr(wx, yb - 1, 1, 2, c2)
			_pxr(wx, yb, 1, 1, c1)
		# вертикальная неоновая жила по центру (шахта лифта)
		_px(14, yb - 1, cyan if fi % 2 == 0 else purple)
		_px(14, yb, Color("#2a5a8e") if fi % 2 == 0 else Color("#3a3577"))
	# угловые пилоны и межэтажные тяги
	for fi in 10:
		var yy2: int = 24 - fi * 2
		_px(9, yy2, conc_d)
		_px(19, yy2, conc_d)
	# крыша, парапет и неоновая кромка
	_pxr(8, 4, 13, 2, roof)
	_pxr(8, 4, 13, 1, Color("#39436a"))
	_pxr(9, 5, 11, 1, pink)
	_pxr(10, 4, 1, 1, cyan)
	_pxr(18, 4, 1, 1, cyan)
	# корона: каркас, вывеска VIBE TOWER и антенна с маячком
	_pxr(9, 2, 11, 2, Color("#141a30"))
	_pxr(10, 2, 1, 1, cyan)
	_pxr(12, 2, 1, 1, cyan)
	_pxr(13, 3, 1, 1, cyan)
	_pxr(15, 2, 1, 1, pink)
	_pxr(17, 2, 1, 1, pink)
	_pxr(18, 3, 1, 1, pink)
	_px(10, 4, conc_d)
	_px(18, 4, conc_d)
	_pxr(13, 0, 1, 3, conc_l)
	_px(13, 0, pink)
	_px(12, 1, cyan)
	_px(14, 1, cyan)
	# блики на стекле и «искры» у короны
	_px(11, 12, Color(1, 1, 1, 0.55))
	_px(16, 17, Color(1, 1, 1, 0.45))
	_px(12, 9, Color(1, 1, 1, 0.4))
	_px(6, 3, Color(1.0, 0.62, 0.8, 0.8))
	_px(21, 1, Color(0.5, 0.9, 1.0, 0.8))
	_px(22, 7, Color(0.56, 0.48, 1.0, 0.7))


func _draw_boeing() -> void:
	# VIBE-747 на закатной ВПП: белый лайнер с тёмно-синим килем, иллюминаторами, крылом и двигателем; позади — терминал и вышка.
	var white := Color("#e4e7ee")
	var white_l := Color("#f4f5f8")
	var gray := Color("#aab1bf")
	var gray_d := Color("#6c7486")
	var blue := Color("#1f3a68")
	var blue_l := Color("#2e5596")
	var orange := Color("#ffb24a")
	var cyan := Color("#7fe7ff")
	var warm := Color("#ffd77a")
	var dark := Color("#161a24")
	# Терминал слева и диспетчерская вышка справа.
	_pxr(0, 21, 4, 4, Color("#303848"))
	_pxr(0, 21, 4, 1, Color("#4a556c"))
	_pxr(1, 22, 2, 1, warm)
	_pxr(24, 18, 2, 7, Color("#4a5160"))
	_pxr(23, 16, 4, 2, Color("#24314d"))
	_pxr(23, 17, 4, 1, cyan)
	_px(25, 15, Color("#ff5a5a"))
	# Хвостовое оперение: горизонтальный стабилизатор и высокий тёмно-синий киль.
	_pxr(21, 13, 6, 1, gray)
	_pxr(23, 13, 4, 1, blue_l)
	_pxr(24, 7, 1, 9, blue_l)
	_pxr(23, 8, 1, 8, blue)
	_pxr(22, 9, 1, 7, blue)
	_pxr(23, 11, 2, 1, orange)
	_pxr(24, 8, 1, 1, white)
	# Фюзеляж: нос слева, хвостовая часть справа.
	_pxr(4, 14, 19, 5, white)
	_pxr(4, 14, 19, 1, white_l)
	_pxr(4, 18, 19, 1, gray)
	_pxr(2, 16, 2, 2, white_l)
	_px(1, 17, white_l)
	_pxr(22, 13, 1, 5, white)
	_pxr(23, 12, 1, 3, white)
	# Тёмно-синяя ливрея-полоса и иллюминаторы.
	_pxr(4, 17, 19, 1, blue)
	_pxr(6, 18, 14, 1, gray_d)
	# Кабина пилотов.
	_pxr(3, 15, 2, 2, cyan)
	_px(3, 15, Color("#d8f6ff"))
	_px(4, 16, Color("#3d7e9e"))
	for wx in [7, 9, 11, 13, 15, 17, 19, 21]:
		_px(wx, 15, warm if wx % 3 == 1 else cyan)
		_px(wx, 16, Color(0.42, 0.48, 0.58))
	# Крыло, уходящее вниз-влево, законцовка и двигатель под ним.
	_pxr(11, 18, 5, 1, gray)
	_pxr(9, 19, 4, 1, gray)
	_pxr(8, 20, 3, 1, gray)
	_pxr(7, 21, 3, 1, gray_d)
	_pxr(6, 22, 4, 2, gray_d)
	_pxr(5, 23, 2, 1, blue_l)
	_pxr(10, 22, 3, 2, dark)
	_pxr(10, 22, 1, 2, orange)
	_pxr(12, 23, 1, 1, blue)
	# Шасси: носовая стойка и основные тележки с колёсами на полосе (y=25).
	_pxr(5, 22, 1, 2, dark)
	_px(5, 24, dark)
	_pxr(11, 22, 1, 2, gray_d)
	_pxr(11, 24, 2, 1, dark)
	_pxr(18, 21, 1, 3, gray_d)
	_pxr(17, 24, 3, 1, dark)
	_px(18, 23, gray)
	# Блики на фюзеляже и киле.
	_px(6, 14, Color(1, 1, 1, 0.75))
	_px(14, 14, Color(1, 1, 1, 0.55))
	_px(24, 9, Color(1, 1, 1, 0.5))
	_px(1, 26, Color("#ffe08a"))
	_px(26, 28, Color("#ffe08a"))
