class_name TutorialHud
extends Control
## Интерфейс обучения (без стрима): шапка «ОБУЧЕНИЕ · БЕЗ СТРИМА», шаг, диалог робота К.У.Б.
## с пиксельным портретом, прогресс-бар шага, прицел и кнопки «Пропустить» / «Продолжить».

signal skip_requested
signal continue_requested


class KubFace extends Control:
	var mood := "happy"

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(74, 74)

	func _draw() -> void:
		var s := size
		var c := Vector2(s.x * 0.5, s.y * 0.5)
		# корпус-кубик
		draw_rect(Rect2(c.x - 30, c.y - 26, 60, 52), Color(0.93, 0.93, 0.89), true)
		draw_rect(Rect2(c.x - 32, c.y + 14, 64, 10), Color(0.98, 0.75, 0.2), true)
		draw_rect(Rect2(c.x - 34, c.y - 6, 6, 18), Color(0.98, 0.75, 0.2), true)
		draw_rect(Rect2(c.x + 28, c.y - 6, 6, 18), Color(0.98, 0.75, 0.2), true)
		# экран-лицо
		draw_rect(Rect2(c.x - 23, c.y - 17, 46, 30), Color(0.07, 0.08, 0.12), true)
		var eye := Color(0.35, 0.92, 1.0)
		if mood == "happy":
			draw_rect(Rect2(c.x - 15, c.y - 7, 9, 5), eye, true)
			draw_rect(Rect2(c.x + 6, c.y - 7, 9, 5), eye, true)
			draw_rect(Rect2(c.x + 8, c.y - 9, 5, 3), eye, true)
			draw_rect(Rect2(c.x - 13, c.y - 9, 5, 3), eye, true)
			draw_rect(Rect2(c.x - 10, c.y + 3, 20, 5), eye, true)
			draw_rect(Rect2(c.x - 14, c.y + 1, 4, 4), eye, true)
			draw_rect(Rect2(c.x + 10, c.y + 1, 4, 4), eye, true)
		else:
			draw_rect(Rect2(c.x - 14, c.y - 8, 8, 10), eye, true)
			draw_rect(Rect2(c.x + 6, c.y - 8, 8, 10), eye, true)
			draw_rect(Rect2(c.x - 7, c.y + 4, 14, 4), eye, true)
		# антенна
		draw_rect(Rect2(c.x - 2, c.y - 38, 4, 12), Color(0.4, 0.43, 0.48), true)
		draw_rect(Rect2(c.x - 6, c.y - 45, 12, 9), Color(0.98, 0.78, 0.25), true)
		# сопла
		draw_rect(Rect2(c.x - 18, c.y + 26, 12, 5), Color(0.12, 0.13, 0.16), true)
		draw_rect(Rect2(c.x + 6, c.y + 26, 12, 5), Color(0.12, 0.13, 0.16), true)


var _face: KubFace
var _step_label: Label
var _title_label: Label
var _text_label: RichTextLabel
var _hints_label: RichTextLabel
var _progress_label: Label
var _kb_text := ""
var _pad_text := ""
var _bar: GameHud.HudBar
var _skip_button: Button
var _continue_button: Button
var _crosshair: GameHud.HudCrosshair


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# В обучении A/RT — игровые действия, поэтому кнопки HUD не перехватывают фокус геймпада.
	set_meta("pad_no_focus", true)
	_build()
	if not Pad.device_changed.is_connected(_on_pad_changed):
		Pad.device_changed.connect(_on_pad_changed)
	if not Pad.family_changed.is_connected(_on_pad_family_changed):
		Pad.family_changed.connect(_on_pad_family_changed)
	visible = false


func _on_pad_changed(_using: bool) -> void:
	_refresh_pad_hints()


func _on_pad_family_changed(_fam: String) -> void:
	_refresh_pad_hints()


func _refresh_pad_hints() -> void:
	if _hints_label != null:
		PadHint.apply(_hints_label,
			"WASD ХОДЬБА · SHIFT БЕГ · SPACE ПРЫЖОК\nЛКМ ДЕЙСТВИЕ · 1/2 ИНСТРУМЕНТ · ESC ПРОПУСТИТЬ",
			"{ls} ХОДЬБА · {l3} БЕГ · {a} ПРЫЖОК\n{rt} ДЕЙСТВИЕ · {lb}/{rb} ИНСТРУМЕНТ · {start} ПРОПУСТИТЬ")
	if _text_label != null:
		PadHint.apply(_text_label, _kb_text, _pad_text)


func _build() -> void:
	# Шапка «ОБУЧЕНИЕ · БЕЗ СТРИМА»
	var chip_box := PanelContainer.new()
	chip_box.add_theme_stylebox_override("panel", UITheme.style(Color(0.05, 0.1, 0.16, 0.9), Color(0.35, 0.9, 1.0, 0.9), 2, 12, 8, 14, 8))
	chip_box.position = Vector2(20, 16)
	chip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(chip_box)
	var chip_row := HBoxContainer.new()
	chip_row.add_theme_constant_override("separation", 10)
	chip_box.add_child(chip_row)
	var dot := PanelContainer.new()
	dot.add_theme_stylebox_override("panel", UITheme.style(UITheme.CYAN, Color(0, 0, 0, 0), 0, 0, 0, 6, 3, 6, 3))
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_child(UITheme.label("К.У.Б.", 8, Color(0.03, 0.06, 0.1), 0))
	chip_row.add_child(dot)
	chip_row.add_child(UITheme.label("ОБУЧЕНИЕ · БЕЗ СТРИМА", 9, Color(0.85, 0.96, 1.0), 0))

	# Шаг
	var step_panel := PanelContainer.new()
	step_panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.2, 0.08, 0.32, 0.9), Color(1.0, 0.5, 0.8, 0.95), 2, 14, 8))
	step_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(step_panel)
	step_panel.anchor_left = 0.5
	step_panel.anchor_right = 0.5
	step_panel.anchor_top = 0.0
	step_panel.anchor_bottom = 0.0
	step_panel.offset_left = -260.0
	step_panel.offset_right = 260.0
	step_panel.offset_top = 16.0
	step_panel.offset_bottom = 56.0
	_step_label = UITheme.label("ШАГ 1 / 5 · ЗНАКОМСТВО", 10, Color(1.0, 0.9, 0.97), 3)
	_step_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_step_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	step_panel.add_child(_step_label)

	# Подсказка управления справа сверху (клавиатура или иконки геймпада).
	_hints_label = PadHint.make_rich(7, Color(0.86, 0.92, 0.98, 0.8), 3, "right")
	add_child(_hints_label)
	_hints_label.anchor_left = 1.0
	_hints_label.anchor_right = 1.0
	_hints_label.offset_left = -560.0
	_hints_label.offset_right = -20.0
	_hints_label.offset_top = 20.0
	_hints_label.offset_bottom = 96.0
	PadHint.apply(_hints_label,
		"WASD ХОДЬБА · SHIFT БЕГ · SPACE ПРЫЖОК\nЛКМ ДЕЙСТВИЕ · 1/2 ИНСТРУМЕНТ · ESC ПРОПУСТИТЬ",
		"{ls} ХОДЬБА · {l3} БЕГ · {a} ПРЫЖОК\n{rt} ДЕЙСТВИЕ · {lb}/{rb} ИНСТРУМЕНТ · {start} ПРОПУСТИТЬ")

	# Диалог К.У.Б. снизу
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.style(Color(0.045, 0.07, 0.12, 0.95), Color(0.35, 0.9, 1.0, 0.95), 3, 18, 16, 18, 14))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -450.0
	panel.offset_right = 450.0
	panel.offset_top = -212.0
	panel.offset_bottom = -22.0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	_face = KubFace.new()
	_face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_face)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	head.add_child(UITheme.label("К.У.Б.", 12, Color(0.45, 0.93, 1.0), 3))
	_title_label = UITheme.label("ЗНАКОМСТВО", 10, Color(1.0, 0.84, 0.32), 3)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title_label)
	_progress_label = UITheme.label("", 8, Color(0.82, 0.88, 0.96), 3)
	head.add_child(_progress_label)
	_text_label = PadHint.make_rich(9, Color.WHITE, 0)
	_text_label.custom_minimum_size = Vector2(700, 44)
	v.add_child(_text_label)
	_bar = GameHud.HudBar.new()
	_bar.custom_minimum_size = Vector2(700, 12)
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.fill_color = Color(0.35, 0.9, 1.0)
	_bar.value = 0.0
	v.add_child(_bar)
	var row_b := HBoxContainer.new()
	row_b.add_theme_constant_override("separation", 12)
	v.add_child(row_b)
	_skip_button = UITheme.make_button("ПРОПУСТИТЬ ОБУЧЕНИЕ ▸", 8, Color(0.8, 0.84, 0.9), 12, 8)
	_skip_button.pressed.connect(func() -> void: skip_requested.emit())
	row_b.add_child(_skip_button)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_b.add_child(sp)
	_continue_button = UITheme.make_button("ПРОДОЛЖИТЬ ▶", 12, UITheme.PINK, 20, 12)
	_continue_button.custom_minimum_size = Vector2(250, 42)
	_continue_button.visible = false
	_continue_button.pressed.connect(func() -> void: continue_requested.emit())
	row_b.add_child(_continue_button)

	_crosshair = GameHud.HudCrosshair.new()
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_crosshair)
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func show_step(index: int, total: int, title: String, text: String, progress_text: String, ratio: float, continue_visible: bool, mood: String = "happy", pad_text: String = "") -> void:
	visible = true
	_step_label.text = Loc.t("ШАГ %d / %d · %s") % [index + 1, total, Loc.t(title)]
	_title_label.text = Loc.t(title)
	_kb_text = Loc.t(text)
	_pad_text = Loc.t(pad_text) if pad_text != "" else ""
	PadHint.apply(_text_label, _kb_text, _pad_text)
	_refresh_pad_hints()
	_progress_label.text = Loc.t(progress_text)
	_bar.set_value(ratio)
	_continue_button.visible = continue_visible
	_skip_button.visible = not continue_visible
	_face.mood = mood
	_face.queue_redraw()


func set_progress(progress_text: String, ratio: float) -> void:
	_progress_label.text = progress_text
	_bar.set_value(ratio)


func close() -> void:
	visible = false
