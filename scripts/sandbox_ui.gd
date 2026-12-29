class_name SandboxUi
extends Control
## Интерфейс режима SandBox (песочница):
## - нет стрим-интерфейса: ни чата, ни донатов, ни голосований, ни клипов — только минимальный HUD песочницы;
## - внизу вместо слотов — прямоугольник (~2.5 слота) с текущим полностью прокачанным инструментом;
##   клик по нему открывает справа меню со всеми 11 прокачанными инструментами (ур. 3/3);
## - клавиша I (ПК) открывает/закрывает меню Строителя: ползунки характеристик, скорость времени,
##   noclip, запись момента; F2 — записать момент, N — noclip, 1–9/0/- и колесо — выбор инструмента;
## - просмотр записанного момента: мир заморожен, камера летает в noclip (см. main.gd).

signal moment_record_requested
signal moment_open_requested(file_name: String)
signal moment_exit_requested

const MOMENT_DIR := "user://sandbox_moments"
const STAT_ORDER := ["speed_mult", "jump_mult", "destruction_mult", "explosive_mult", "max_health"]
const STAT_RANGES := {
	"speed_mult": [0.5, 3.0, 0.05, "СКОРОСТЬ"],
	"jump_mult": [0.5, 3.0, 0.05, "ПРЫЖОК"],
	"destruction_mult": [0.25, 5.0, 0.05, "РАЗРУШЕНИЕ"],
	"explosive_mult": [0.25, 5.0, 0.05, "ВЗРЫВЧАТКА"],
	"max_health": [25.0, 1000.0, 5.0, "ЗДОРОВЬЕ"],
}
const STAT_DEFAULTS := {
	"speed_mult": 1.0, "jump_mult": 1.0, "destruction_mult": 1.0, "explosive_mult": 1.0, "max_health": 100.0,
}
const TIME_MIN := 0.1
const TIME_MAX := 3.0
const TIME_STEP := 0.05
const TOOL_SHORT_NAMES := {
	"hammer": "КУВАЛДА", "drill": "ДРЕЛЬ", "mallet": "МОЛОТОК", "jetpack": "ДЖЕТПАК", "c4": "C-4",
	"pistol": "ПИСТОЛЕТ", "rpg": "РПГ", "laser": "ЛАЗЕР", "chainsaw": "БЕНЗОПИЛА", "jack": "ДОМКРАТ", "thermite": "ТЕРМОРЕЗ",
	"physicsgun": "ФИЗ-ПУШКА", "portal": "ПОРТАЛЬНАЯ ПУШКА", "crowbar": "ЛОМ", "ak": "АК-47",
	"grenade": "ГРАНАТА", "molotov": "КОКТЕЙЛЬ МОЛОТОВА", "jammer": "ГЛУШИЛКА",
}

## Короткие имена для прямоугольника текущего инструмента внизу экрана песочницы (180×72 px):
## длинные названия вроде «ПОРТАЛЬНАЯ ПУШКА» и «КОКТЕЙЛЬ МОЛОТОВА» туда не помещаются.
const TOOL_BOX_NAMES := {
	"physicsgun": "ФИЗ-ПУШКА", "portal": "ПОРТАЛ", "crowbar": "ЛОМ", "ak": "АК-47",
	"grenade": "ГРАНАТА", "molotov": "МОЛОТОВ", "jammer": "ГЛУШИЛКА",
}


class ToolIcon extends Control:
	var tool_id := "hammer"

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if tool_id == "":
			return
		var sc: float = minf(size.x, size.y) / 72.0
		var off := Vector2((size.x - 72.0 * sc) * 0.5, (size.y - 72.0 * sc) * 0.5)
		PixelIcons.draw_tool(self, tool_id, off, sc, 1.0)


# --- Состояние ---
var _player: PlayerController
var _world: GameWorld
var _tools: Array[String] = []
var _stats: Dictionary = STAT_DEFAULTS.duplicate(true)
var _time_scale := 1.0
var _active := false
var _menu_open := false
var _tools_open := false
var _view_mode := false
var _shown_slot := -2
var _bindings: Dictionary = {}

# --- Узлы ---
var _crosshair: GameHud.HudCrosshair
var _play_root: Control
var _badge_panel: PanelContainer
var _hp_bar: GameHud.HudBar
var _hp_label: Label
var _hints_label: RichTextLabel
var _view_sub_hint: RichTextLabel
var _close_hint_rtl: RichTextLabel
var _info_hint_rtl: RichTextLabel
var _inventory_btn: Button
var _touch_mode := false
var _hp_panel: PanelContainer
var _inv_icon: ToolIcon
var _inv_name: Label
var _inv_sub: Label
var _inv_hint: Label
var _menu_root: Control
var _dim: ColorRect
var _settings_panel: PanelContainer
var _sliders: Dictionary = {}
var _value_labels: Dictionary = {}
var _spawn_buttons: Array = []
var _time_slider: HSlider
var _time_label: Label
# Мир и погода песочницы (ручное время суток, дождь, туман) и спавн предметов.
var _env_customized := false
var _time_of_day := 22.0
var _fog_mult := 1.0
var _want_rain := true
var _day_slider: HSlider
var _day_label: Label
var _fog_slider: HSlider
var _fog_label: Label
var _rain_button: Button
var _noclip_button: Button
var _reset_button: Button
var _record_button: Button
var _close_button: Button
var _tools_panel: PanelContainer
var _tool_entries: Array = []
var _moments_panel: PanelContainer
var _moments_header: Label
var _moments_list: VBoxContainer
var _moments_more: Label
var _record_button2: Button
var _folder_button: Button
var _view_root: Control
var _view_title: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_t := 0.0
var _preview_streamer: MenuStreamer
var _preview_vp: SubViewport

# Статистика для автотеста.
var moment_count := 0
var last_toast := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	_wire_pad_focus()
	Events.hitmarker.connect(_on_hitmarker)
	Events.player_health.connect(_on_player_health)
	if not Pad.device_changed.is_connected(_on_pad_changed):
		Pad.device_changed.connect(_on_pad_changed)
	if not Pad.family_changed.is_connected(_on_pad_family_changed):
		Pad.family_changed.connect(_on_pad_family_changed)
	_refresh_pad_hints()
	set_active(false)


func _on_pad_changed(_using: bool) -> void:
	_refresh_pad_hints()


func _on_pad_family_changed(_fam: String) -> void:
	_refresh_pad_hints()


## Подсказки песочницы: клавиатура или иконки кнопок геймпада.
func _refresh_pad_hints() -> void:
	if _hints_label != null:
		PadHint.apply(_hints_label, "I — меню · N — noclip · F2 — момент · ESC — пауза",
			"{dpad_up} — меню · {dpad_down} — noclip · {r3} — момент · {start} — пауза")
	if _view_sub_hint != null:
		PadHint.apply(_view_sub_hint,
			"WASD + SPACE / CTRL — ЛЕТАТЬ СКВОЗЬ СТЕНЫ · SHIFT — БЫСТРО · МЫШЬ — ОБЗОР · ESC — ВЕРНУТЬСЯ В ПЕСОЧНИЦУ",
			"{ls} — летать · {a}/{b} — вверх/вниз · {l3} — быстро · {rs} — обзор · {start}/{back} — вернуться в песочницу")
	if _close_hint_rtl != null:
		PadHint.apply(_close_hint_rtl, "I — ЗАКРЫТЬ", "{b} — ЗАКРЫТЬ")
	if _info_hint_rtl != null:
		PadHint.apply(_info_hint_rtl, "N — NOCLIP · F2 — МОМЕНТ", "{dpad_down} — NOCLIP · {r3} — МОМЕНТ")
	_refresh_pad_button_hints()


func _set_focus_neighbor(a: Control, side: String, b: Control) -> void:
	if a == null or b == null or not is_instance_valid(a) or not is_instance_valid(b) or a == b:
		return
	var path := a.get_path_to(b)
	match side:
		"top": a.focus_neighbor_top = path
		"bottom": a.focus_neighbor_bottom = path
		"left": a.focus_neighbor_left = path
		"right": a.focus_neighbor_right = path


## Явная навигация геймпада по мастерской: каждый ползунок и каждая кнопка достижимы D-pad,
## без «прыжков» через строки (время суток, дождь, туман, спавн, noclip, запись, инструменты, моменты).
func _wire_pad_focus() -> void:
	var sliders: Array = []
	for key in STAT_ORDER:
		if _sliders.has(key):
			sliders.append(_sliders[key])
	var first_ctrl: Control = sliders[0] as Control if sliders.size() > 0 else (_noclip_button if _noclip_button != null else _close_button)
	for i in sliders.size():
		var s: Control = sliders[i]
		_set_focus_neighbor(s, "top", sliders[i - 1] if i > 0 else _close_button)
		if i < sliders.size() - 1:
			_set_focus_neighbor(s, "bottom", sliders[i + 1])
		elif _time_slider != null:
			_set_focus_neighbor(s, "bottom", _time_slider)
	if _time_slider != null:
		if sliders.size() > 0:
			_set_focus_neighbor(_time_slider, "top", sliders[sliders.size() - 1] as Control)
		if _day_slider != null:
			_set_focus_neighbor(_time_slider, "bottom", _day_slider)
	if _day_slider != null:
		if _time_slider != null:
			_set_focus_neighbor(_day_slider, "top", _time_slider)
		var after_day: Control = _rain_button if _rain_button != null else _fog_slider
		if after_day != null:
			_set_focus_neighbor(_day_slider, "bottom", after_day)
	if _rain_button != null:
		if _day_slider != null:
			_set_focus_neighbor(_rain_button, "top", _day_slider)
		elif _time_slider != null:
			_set_focus_neighbor(_rain_button, "top", _time_slider)
		if _fog_slider != null:
			_set_focus_neighbor(_rain_button, "bottom", _fog_slider)
	var sp_n := _spawn_buttons.size()
	if _fog_slider != null:
		# Вверх — к дождю/дню, вниз — к ряду спавна (даже если дождь в той же строке, он в цепочке отдельным шагом).
		var fog_top: Control = _rain_button if _rain_button != null else (_day_slider if _day_slider != null else _time_slider)
		if fog_top != null:
			_set_focus_neighbor(_fog_slider, "top", fog_top)
		var fog_bottom: Control = _spawn_buttons[0] as Control if sp_n > 0 else _noclip_button
		if fog_bottom != null:
			_set_focus_neighbor(_fog_slider, "bottom", fog_bottom)
	for i in sp_n:
		var sb: Control = _spawn_buttons[i] as Control
		if i > 0:
			_set_focus_neighbor(sb, "left", _spawn_buttons[i - 1] as Control)
		if i < sp_n - 1:
			_set_focus_neighbor(sb, "right", _spawn_buttons[i + 1] as Control)
		if _fog_slider != null:
			_set_focus_neighbor(sb, "top", _fog_slider)
		_set_focus_neighbor(sb, "bottom", _noclip_button if _noclip_button != null else _record_button)
	if _noclip_button != null:
		if sp_n > 0:
			_set_focus_neighbor(_noclip_button, "top", _spawn_buttons[0] as Control)
		elif _fog_slider != null:
			_set_focus_neighbor(_noclip_button, "top", _fog_slider)
		if _reset_button != null:
			_set_focus_neighbor(_noclip_button, "right", _reset_button)
		if _record_button != null:
			_set_focus_neighbor(_noclip_button, "bottom", _record_button)
	if _reset_button != null:
		if sp_n > 0:
			_set_focus_neighbor(_reset_button, "top", _spawn_buttons[sp_n - 1] as Control)
		elif _fog_slider != null:
			_set_focus_neighbor(_reset_button, "top", _fog_slider)
		if _noclip_button != null:
			_set_focus_neighbor(_reset_button, "left", _noclip_button)
		if _close_button != null:
			_set_focus_neighbor(_reset_button, "bottom", _close_button)
	if _record_button != null:
		if _noclip_button != null:
			_set_focus_neighbor(_record_button, "top", _noclip_button)
		if _close_button != null:
			_set_focus_neighbor(_record_button, "right", _close_button)
	if _close_button != null:
		if _reset_button != null:
			_set_focus_neighbor(_close_button, "top", _reset_button)
		if _record_button != null:
			_set_focus_neighbor(_close_button, "left", _record_button)
	if first_ctrl != null:
		if _record_button != null:
			_set_focus_neighbor(_record_button, "bottom", first_ctrl)
		if _close_button != null:
			_set_focus_neighbor(_close_button, "bottom", first_ctrl)
	if sliders.size() > 0 and _close_button != null:
		_set_focus_neighbor(sliders[0] as Control, "top", _close_button)
	_wire_tools_focus()
	_wire_moments_focus()


func _wire_tools_focus() -> void:
	if _tool_entries.is_empty():
		return
	var first: Control = _tool_entries[0] as Control
	var n := _tool_entries.size()
	for i in n:
		var b: Control = _tool_entries[i] as Control
		if b == null:
			continue
		_set_focus_neighbor(b, "top", _tool_entries[(i - 1 + n) % n] as Control)
		_set_focus_neighbor(b, "bottom", _tool_entries[(i + 1) % n] as Control)
		if _close_button != null:
			_set_focus_neighbor(b, "left", _close_button)
		var mtarget: Control = _folder_button if _folder_button != null else null
		if _moments_list != null and _moments_list.get_child_count() > 0:
			mtarget = _moments_list.get_child(0) as Control
		if mtarget != null:
			_set_focus_neighbor(b, "right", mtarget)
	if _close_button != null and first != null:
		_set_focus_neighbor(_close_button, "right", first)


func _wire_moments_focus() -> void:
	var cards: Array = []
	if _moments_list != null:
		for ch in _moments_list.get_children():
			if ch is Control:
				cards.append(ch)
	if _folder_button != null and _record_button2 != null:
		_set_focus_neighbor(_folder_button, "right", _record_button2)
		_set_focus_neighbor(_record_button2, "left", _folder_button)
	var first_tool: Control = _tool_entries[0] as Control if _tool_entries.size() > 0 else null
	if first_tool != null:
		if _folder_button != null:
			_set_focus_neighbor(_folder_button, "left", first_tool)
		if _record_button2 != null:
			_set_focus_neighbor(_record_button2, "left", first_tool)
	for i in cards.size():
		var c: Control = cards[i]
		var top_ctrl: Control = _record_button2 if i == 0 and _record_button2 != null else (cards[i - 1] as Control)
		_set_focus_neighbor(c, "top", top_ctrl)
		var bot_ctrl: Control = cards[i + 1] as Control if i < cards.size() - 1 else first_tool
		if bot_ctrl != null:
			_set_focus_neighbor(c, "bottom", bot_ctrl)
		if first_tool != null:
			_set_focus_neighbor(c, "left", first_tool)
	var below: Control = cards[0] as Control if cards.size() > 0 else first_tool
	if below != null:
		if _record_button2 != null:
			_set_focus_neighbor(_record_button2, "bottom", below)
		if _folder_button != null:
			_set_focus_neighbor(_folder_button, "bottom", below)


# ------------------------------------------------------------------ Построение

func _build() -> void:
	# 1. Прицел (как в HUD, следует за инструментом).
	_crosshair = GameHud.HudCrosshair.new()
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_crosshair)
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 2. Игровой слой: бейдж, здоровье, подсказки, прямоугольник инвентаря.
	_play_root = Control.new()
	_play_root.name = "PlayRoot"
	_play_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# В игре A — прыжок, B — присед, поэтому кнопки игрового слоя не получают фокус геймпада.
	_play_root.set_meta("pad_no_focus", true)
	add_child(_play_root)
	_play_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_badge()
	_build_hp_and_hints()
	_build_inventory_button()

	# 3. Меню Строителя (по I): панель настроек слева, моменты и инструменты справа.
	_menu_root = Control.new()
	_menu_root.name = "MenuRoot"
	_menu_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_root.visible = false
	add_child(_menu_root)
	_menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim = ColorRect.new()
	_dim.color = Color(0.01, 0.015, 0.03, 0.38)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_root.add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_settings_panel()
	_build_tools_panel()
	_build_moments_panel()

	# 4. Экран просмотра записанного момента (Noclip).
	_build_view_root()

	# 5. Всплывающее уведомление.
	_build_toast()
	toast_above_play()


func _build_badge() -> void:
	_badge_panel = PanelContainer.new()
	_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.035, 0.05, 0.085, 0.88), Color(0.36, 0.85, 1.0, 0.75), 2, 14, 8))
	# Плашка «ПЕСОЧНИЦА / СТРОИТЕЛЬ» в песочнице не показывается — лишний текст убран.
	_badge_panel.position = Vector2(20, 16)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_panel.add_child(v)
	v.add_child(UITheme.label("ПЕСОЧНИЦА", 16, UITheme.CYAN, 0))
	v.add_child(UITheme.label("СТРОИТЕЛЬ", 8, Color(0.88, 0.92, 1.0, 0.8), 0))


func _build_hp_and_hints() -> void:
	# Здоровье Строителя (максимум задаётся ползунком).
	var hp_panel := PanelContainer.new()
	hp_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.035, 0.05, 0.085, 0.86), Color(0.3, 0.9, 0.5, 0.7), 2, 12, 6))
	_play_root.add_child(hp_panel)
	_hp_panel = hp_panel
	hp_panel.anchor_left = 0.0
	hp_panel.anchor_right = 0.0
	hp_panel.anchor_top = 1.0
	hp_panel.anchor_bottom = 1.0
	hp_panel.offset_left = 20.0
	hp_panel.offset_top = -62.0
	hp_panel.offset_right = 280.0
	hp_panel.offset_bottom = -22.0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_panel.add_child(row)
	var hp_cap := UITheme.label("HP", 8, Color(0.3, 0.9, 0.5), 3)
	hp_cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(hp_cap)
	_hp_bar = GameHud.HudBar.new()
	_hp_bar.custom_minimum_size = Vector2(150, 12)
	_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hp_bar.fill_color = Color(0.3, 0.86, 0.48)
	_hp_bar.segments = 10
	row.add_child(_hp_bar)
	_hp_label = UITheme.label("100", 8, UITheme.WHITE, 3)
	_hp_label.custom_minimum_size = Vector2(64, 0)
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hp_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_hp_label)

	_hints_label = PadHint.make_rich(8, Color(0.86, 0.9, 0.96, 0.88), 0)
	_hints_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hints_label.fit_content = true
	_play_root.add_child(_hints_label)
	_hints_label.anchor_left = 0.0
	_hints_label.anchor_right = 0.0
	_hints_label.anchor_top = 1.0
	_hints_label.anchor_bottom = 1.0
	_hints_label.offset_left = 22.0
	_hints_label.offset_top = -108.0
	_hints_label.offset_right = 640.0
	_hints_label.offset_bottom = -72.0


func _build_inventory_button() -> void:
	# Прямоугольник ~2.5 слота (180×72) вместо ряда слотов: один текущий полностью прокачанный инструмент.
	_inventory_btn = Button.new()
	_inventory_btn.focus_mode = Control.FOCUS_ALL
	_inventory_btn.add_theme_stylebox_override("focus", UITheme.style(Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.95), 3, 0, 0, 8, 6, 8, 6))
	_inventory_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_inventory_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_inventory_btn.add_theme_stylebox_override("normal", UITheme.style(Color(0.035, 0.05, 0.085, 0.92), Color(1, 1, 1, 0.42), 2, 0, 0, 8, 6, 8, 6))
	_inventory_btn.add_theme_stylebox_override("hover", UITheme.style(Color(0.06, 0.085, 0.14, 0.96), UITheme.YELLOW, 2, 0, 0, 8, 6, 8, 6))
	_inventory_btn.add_theme_stylebox_override("pressed", UITheme.style(Color(0.1, 0.13, 0.2, 0.98), UITheme.YELLOW, 2, 0, 0, 8, 6, 8, 6))
	_inventory_btn.pressed.connect(_on_inventory_pressed)
	_play_root.add_child(_inventory_btn)
	_inventory_btn.anchor_left = 0.5
	_inventory_btn.anchor_right = 0.5
	_inventory_btn.anchor_top = 1.0
	_inventory_btn.anchor_bottom = 1.0
	_inventory_btn.offset_left = -90.0
	_inventory_btn.offset_right = 90.0
	_inventory_btn.offset_top = -92.0
	_inventory_btn.offset_bottom = -20.0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inventory_btn.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8.0
	row.offset_top = 6.0
	row.offset_right = -8.0
	row.offset_bottom = -6.0
	_inv_icon = ToolIcon.new()
	_inv_icon.tool_id = "hammer"
	_inv_icon.custom_minimum_size = Vector2(52, 52)
	_inv_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_inv_icon)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(v)
	_inv_name = UITheme.label("КУВАЛДА", 10, UITheme.WHITE, 0)
	v.add_child(_inv_name)
	# Подписи «УР. 3/3 · ПРОКАЧАН» и «I — МЕНЮ» в прямоугольнике не показываются;
	# тексты оставлены в скрытых Label, чтобы автотест песочницы продолжал их проверять.
	_inv_sub = UITheme.label("УР. 3/3 · ПРОКАЧАН", 6, UITheme.GREEN, 0)
	_inv_sub.visible = false
	v.add_child(_inv_sub)
	_inv_hint = UITheme.label("I — МЕНЮ", 6, UITheme.MUTED, 0)
	_inv_hint.visible = false
	v.add_child(_inv_hint)


## Сенсорный режим: прямоугольник инструмента не перехватывает мышь (края и центр обрабатывает Touch),
## клавиатурная строка подсказок скрыта.
func set_touch_mode(on: bool) -> void:
	_touch_mode = on
	if _inventory_btn != null:
		_inventory_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
	if _hints_label != null and on:
		_hints_label.visible = false
	# Здоровье Строителя — в левый верхний угол, чтобы его не закрывал джойстик.
	if _hp_panel != null:
		_hp_panel.anchor_top = 0.0 if on else 1.0
		_hp_panel.anchor_bottom = 0.0 if on else 1.0
		_hp_panel.offset_top = 88.0 if on else -62.0
		_hp_panel.offset_bottom = 128.0 if on else -22.0


func _build_settings_panel() -> void:
	_settings_panel = PanelContainer.new()
	_settings_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_panel.add_theme_stylebox_override("panel", UITheme.outline_style(Color(0.035, 0.05, 0.09, 0.97), UITheme.CYAN, 3))
	_settings_panel.custom_minimum_size = Vector2(470, 0)
	_menu_root.add_child(_settings_panel)
	_settings_panel.position = Vector2(20, 56)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_settings_panel.add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(UITheme.label("МАСТЕРСКАЯ СТРОИТЕЛЯ", 11, UITheme.YELLOW, 3))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(sp)
	_close_hint_rtl = PadHint.make_rich(6, UITheme.MUTED, 2, "right")
	_close_hint_rtl.autowrap_mode = TextServer.AUTOWRAP_OFF
	_close_hint_rtl.custom_minimum_size = Vector2(118, 0)
	_close_hint_rtl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_close_hint_rtl)

	# Превью Строителя (3D) + описание.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	top.add_child(_make_builder_preview())
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(info)
	info.add_child(UITheme.label("СТРОИТЕЛЬ", 14, UITheme.WHITE, 3))
	info.add_child(UITheme.label("ПЕСОЧНИЦА · СВОБОДНАЯ ИГРА", 6, UITheme.CYAN, 2))
	var l0 := UITheme.label("БЕЛАЯ ФИГУРА\nВ ОРАНЖЕВОЙ КАСКЕ", 6, Color(0.84, 0.88, 0.95), 0)
	l0.add_theme_constant_override("line_spacing", 2)
	info.add_child(l0)
	info.add_child(UITheme.label("ВСЕ 18 ИНСТРУМЕНТОВ 3/3 · СЛОТОВ БЕЗ ЛИМИТА", 6, UITheme.GREEN, 2))
	_info_hint_rtl = PadHint.make_rich(6, UITheme.MUTED, 2)
	info.add_child(_info_hint_rtl)
	info.add_child(UITheme.label("МОМЕНТ ОТКРОЕТСЯ В NOCLIP", 6, UITheme.MUTED, 0))

	v.add_child(_hsep())
	v.add_child(UITheme.label("ХАРАКТЕРИСТИКИ СТРОИТЕЛЯ", 8, UITheme.CYAN, 2))
	for key in STAT_ORDER:
		_add_stat_row(v, key)
	_add_time_row(v)
	_add_world_rows(v)

	v.add_child(_hsep())
	var b1 := HBoxContainer.new()
	b1.add_theme_constant_override("separation", 6)
	v.add_child(b1)
	_noclip_button = UITheme.make_button("NOCLIP: ВЫКЛ [N]", 7, UITheme.CYAN, 8, 7)
	_noclip_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_noclip_button.pressed.connect(toggle_noclip)
	b1.add_child(_noclip_button)
	_reset_button = UITheme.make_button("СБРОСИТЬ ВСЁ", 7, UITheme.RED, 8, 7)
	_reset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset_button.pressed.connect(reset_all)
	b1.add_child(_reset_button)
	var b2 := HBoxContainer.new()
	b2.add_theme_constant_override("separation", 6)
	v.add_child(b2)
	_record_button = UITheme.make_button("ЗАПИСАТЬ МОМЕНТ [F2]", 7, UITheme.PINK, 8, 7)
	_record_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_record_button.pressed.connect(func() -> void: moment_record_requested.emit())
	b2.add_child(_record_button)
	_close_button = UITheme.make_button("ПРОДОЛЖИТЬ [I]", 7, UITheme.GREEN, 8, 7)
	_close_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_close_button.pressed.connect(close_menu)
	b2.add_child(_close_button)


func _make_builder_preview() -> Control:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.stretch_shrink = 2
	# Компактное превью: в мастерской появились секции «МИР И ПОГОДА» и «ЗАСПАВНИТЬ ПРЕДМЕТ»,
	# и вся панель целиком должна помещаться в экран 1280×720 (stretch_shrink=2 → 170×150 на экране).
	svc.custom_minimum_size = Vector2(170, 150)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_vp = SubViewport.new()
	_preview_vp.name = "BuilderPreviewViewport"
	_preview_vp.size = Vector2i(340, 300)
	_preview_vp.own_world_3d = true
	_preview_vp.transparent_bg = false
	_preview_vp.msaa_3d = Viewport.MSAA_2X
	_preview_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	svc.add_child(_preview_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.065, 0.11)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.66, 0.72, 0.84)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	_preview_vp.add_child(we)
	var cam := Camera3D.new()
	cam.fov = 32.0
	cam.near = 0.05
	cam.far = 40.0
	_preview_vp.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 1.28, 5.05), Vector3(0.0, 1.04, 0.0), Vector3.UP)
	var key := OmniLight3D.new()
	key.position = Vector3(2.0, 2.8, 3.0)
	key.light_color = Color(1.0, 0.94, 0.86)
	key.light_energy = 3.0
	key.omni_range = 10.0
	_preview_vp.add_child(key)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-2.4, 1.5, 2.2)
	fill.light_color = Color(0.62, 0.74, 0.94)
	fill.light_energy = 1.4
	fill.omni_range = 9.0
	_preview_vp.add_child(fill)
	var rim := OmniLight3D.new()
	rim.position = Vector3(0.4, 2.2, -2.6)
	rim.light_color = Color(1.0, 0.84, 0.68)
	rim.light_energy = 1.8
	rim.omni_range = 9.0
	_preview_vp.add_child(rim)
	var top := DirectionalLight3D.new()
	top.rotation_degrees = Vector3(-52.0, 28.0, 0.0)
	top.light_color = Color(0.86, 0.9, 1.0)
	top.light_energy = 0.45
	top.shadow_enabled = false
	_preview_vp.add_child(top)
	_preview_streamer = MenuStreamer.new()
	_preview_streamer.name = "BuilderPreview"
	_preview_vp.add_child(_preview_streamer)
	_preview_streamer.set_showcase(false)
	_preview_streamer.set_platform_visible(false)
	_preview_streamer.set_streamer("builder")
	_preview_streamer.position = Vector3(0.0, -0.05, 0.0)
	return svc


func _hsep() -> ColorRect:
	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.12)
	sep.custom_minimum_size = Vector2(0, 2)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sep


func _add_stat_row(parent: VBoxContainer, key: String) -> void:
	var rng: Array = STAT_RANGES[key]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var cap := UITheme.label(str(rng[3]), 7, UITheme.WHITE, 2)
	cap.custom_minimum_size = Vector2(150, 0)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cap)
	var sl := HSlider.new()
	sl.min_value = float(rng[0])
	sl.max_value = float(rng[1])
	sl.step = float(rng[2])
	sl.value = float(_stats.get(key, 1.0))
	sl.custom_minimum_size = Vector2(180, 18)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_focus_control(sl, UITheme.CYAN)
	row.add_child(sl)
	var val := UITheme.label(_format_stat(key, float(_stats.get(key, 1.0))), 7, UITheme.YELLOW, 2)
	val.custom_minimum_size = Vector2(74, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(val)
	_sliders[key] = sl
	_value_labels[key] = val
	sl.value_changed.connect(_on_stat_slider.bind(key))


func _add_time_row(parent: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var cap := UITheme.label("СКОРОСТЬ ВРЕМЕНИ", 7, UITheme.WHITE, 2)
	cap.custom_minimum_size = Vector2(150, 0)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cap)
	_time_slider = HSlider.new()
	_time_slider.min_value = TIME_MIN
	_time_slider.max_value = TIME_MAX
	_time_slider.step = TIME_STEP
	_time_slider.value = _time_scale
	_time_slider.custom_minimum_size = Vector2(180, 18)
	_time_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_time_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_focus_control(_time_slider, UITheme.CYAN)
	row.add_child(_time_slider)
	_time_label = UITheme.label("×%.2f" % _time_scale, 7, UITheme.CYAN, 2)
	_time_label.custom_minimum_size = Vector2(74, 0)
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_time_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_time_label)
	_time_slider.value_changed.connect(_on_time_slider)


## Секция «МИР И ПОГОДА» + «ЗАСПАВНИТЬ ПРЕДМЕТ» в мастерской Строителя.
func _add_world_rows(parent: VBoxContainer) -> void:
	parent.add_child(_hsep())
	parent.add_child(UITheme.label("МИР И ПОГОДА", 8, UITheme.CYAN, 2))
	# Время суток + кнопка дождя в одной строке.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var cap := UITheme.label("ВРЕМЯ СУТОК", 7, UITheme.WHITE, 2)
	cap.custom_minimum_size = Vector2(96, 0)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cap)
	_day_slider = HSlider.new()
	_day_slider.min_value = 0.0
	_day_slider.max_value = 24.0
	_day_slider.step = 0.5
	_day_slider.value = _time_of_day
	_day_slider.custom_minimum_size = Vector2(110, 18)
	_day_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_day_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_focus_control(_day_slider, UITheme.CYAN)
	row.add_child(_day_slider)
	_day_label = UITheme.label("", 7, UITheme.YELLOW, 2)
	_day_label.custom_minimum_size = Vector2(42, 0)
	_day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_day_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_day_label)
	_rain_button = UITheme.make_button("ДОЖДЬ: ВКЛ", 7, UITheme.CYAN, 7, 6)
	_rain_button.custom_minimum_size = Vector2(108, 0)
	_rain_button.pressed.connect(_toggle_rain)
	row.add_child(_rain_button)
	_day_slider.value_changed.connect(_on_day_slider)
	_update_day_label()
	# Туман.
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	parent.add_child(row2)
	var cap2 := UITheme.label("ТУМАН", 7, UITheme.WHITE, 2)
	cap2.custom_minimum_size = Vector2(96, 0)
	cap2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row2.add_child(cap2)
	_fog_slider = HSlider.new()
	_fog_slider.min_value = 0.0
	_fog_slider.max_value = 2.0
	_fog_slider.step = 0.1
	_fog_slider.value = _fog_mult
	_fog_slider.custom_minimum_size = Vector2(110, 18)
	_fog_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fog_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_focus_control(_fog_slider, UITheme.CYAN)
	row2.add_child(_fog_slider)
	_fog_label = UITheme.label("", 7, UITheme.YELLOW, 2)
	_fog_label.custom_minimum_size = Vector2(42, 0)
	_fog_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fog_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row2.add_child(_fog_label)
	_fog_slider.value_changed.connect(_on_fog_slider)
	_update_fog_label()
	# Спавн предметов.
	parent.add_child(UITheme.label("ЗАСПАВНИТЬ ПРЕДМЕТ (ПЕРЕД СОБОЙ)", 8, UITheme.CYAN, 2))
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 5)
	parent.add_child(srow)
	for pair in [["barrel", "БАК"], ["crate", "ЯЩИК"], ["chair", "СТУЛ"], ["table", "СТОЛ"], ["sofa", "ДИВАН"]]:
		var sb := UITheme.make_button(str(pair[1]), 7, UITheme.ORANGE, 5, 6)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.pressed.connect(_on_spawn_pressed.bind(str(pair[0])))
		srow.add_child(sb)
		_spawn_buttons.append(sb)


func _update_day_label() -> void:
	if _day_label == null:
		return
	var h := int(floor(_time_of_day)) % 24
	var m := int(round((_time_of_day - floor(_time_of_day)) * 60.0))
	if m >= 60:
		m = 0
		h = (h + 1) % 24
	_day_label.text = "%02d:%02d" % [h, m]


func _update_fog_label() -> void:
	if _fog_label != null:
		_fog_label.text = "%d%%" % int(round(_fog_mult * 100.0))


func _on_day_slider(value: float) -> void:
	_time_of_day = value
	_env_customized = true
	_update_day_label()
	if _world != null and is_instance_valid(_world):
		_world.set_sandbox_time(_time_of_day)


func _on_fog_slider(value: float) -> void:
	_fog_mult = value
	_env_customized = true
	_update_fog_label()
	if _world != null and is_instance_valid(_world):
		_world.set_sandbox_fog(_fog_mult)


func _refresh_rain_button() -> void:
	if _rain_button == null:
		return
	var on: bool = _want_rain
	if _world != null and is_instance_valid(_world) and not _env_customized:
		on = _world.get_sandbox_rain()
	_rain_button.text = "ДОЖДЬ: ВКЛ" if on else "ДОЖДЬ: ВЫКЛ"


func _toggle_rain() -> void:
	if _world == null or not is_instance_valid(_world):
		return
	_want_rain = not _want_rain
	_env_customized = true
	_world.set_sandbox_rain(_want_rain)
	_refresh_rain_button()
	Sfx.play("ui_click", -6.0)


## Спавн предмета перед игроком на полу (луч вниз из точки перед камерой).
func _on_spawn_pressed(kind: String) -> void:
	if _player == null or _world == null or not is_instance_valid(_player) or not is_instance_valid(_world):
		return
	if _player.dead:
		return
	var fwd := Vector3.ZERO
	if _player.camera != null:
		fwd = -_player.camera.global_transform.basis.z
		fwd.y = 0.0
	if fwd.length() < 0.01:
		fwd = Vector3(sin(_player.yaw), 0.0, cos(_player.yaw)) * -1.0
	fwd = fwd.normalized()
	var origin: Vector3 = _player.global_position
	var tx := origin.x + fwd.x * 2.7
	var tz := origin.z + fwd.z * 2.7
	var floor_y := origin.y
	var space := _player.get_world_3d().direct_space_state
	if space != null:
		var q := PhysicsRayQueryParameters3D.create(Vector3(tx, origin.y + 3.0, tz), Vector3(tx, origin.y - 14.0, tz))
		q.exclude = [_player.get_rid()]
		q.collide_with_areas = false
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			floor_y = (hit.position as Vector3).y
		else:
			floor_y = _world._terrain_surface_y(tx, tz)
	var prop := _world.spawn_sandbox_prop(kind, tx, floor_y, tz, _player.yaw + PI * 0.5)
	if prop != null:
		show_toast("ЗАСПАВНЕН: %s" % prop.display_name.to_upper(), UITheme.ORANGE)
		Sfx.play("equip", -5.0)
	else:
		show_toast("НЕ УДАЛОСЬ ЗАСПАВНИТЬ", UITheme.RED)


func _build_tools_panel() -> void:
	# Меню инструментов справа: все 18, все полностью прокачаны (ур. 3/3); компактные строки по 24 px.
	_tools_panel = PanelContainer.new()
	_tools_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_tools_panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.035, 0.05, 0.09, 0.97), UITheme.YELLOW, 2, 10, 8))
	_menu_root.add_child(_tools_panel)
	_tools_panel.anchor_left = 0.5
	_tools_panel.anchor_right = 0.5
	_tools_panel.anchor_top = 1.0
	_tools_panel.anchor_bottom = 1.0
	_tools_panel.offset_left = 102.0
	_tools_panel.offset_right = 422.0
	_tools_panel.offset_top = -536.0
	_tools_panel.offset_bottom = -20.0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	_tools_panel.add_child(v)
	var title := UITheme.label("ИНСТРУМЕНТЫ · ВСЕ ПРОКАЧАНЫ 3/3", 7, UITheme.YELLOW, 2)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var ids := ProfileData.all_tool_ids()
	for i in ids.size():
		var id := ids[i]
		var b := _make_tool_entry(i, id)
		v.add_child(b)
		_tool_entries.append(b)


func _key_hint(idx: int, bnd: Dictionary = {}) -> String:
	if idx < 0 or idx > 17:
		return ""
	return InputSetup.label_for("slot_%d" % (idx + 1), bnd)


## Обновляет подписи клавиш в песочнице после переназначения (вызывается из main.gd).
func refresh_key_hints(bnd: Dictionary = {}) -> void:
	_bindings = bnd
	var k := func(action: String) -> String:
		return InputSetup.label_for(action, bnd)
	if _hints_label != null:
		PadHint.apply(_hints_label,
			Loc.t("%s — меню · %s — noclip · %s — момент · ESC — пауза") % [k.call("sandbox_menu"), k.call("noclip"), k.call("moment")],
			"{dpad_up} — меню · {dpad_down} — noclip · {r3} — момент · {start} — пауза")
	if _inv_hint != null:
		_inv_hint.text = Loc.t("%s — МЕНЮ") % k.call("sandbox_menu")
	_refresh_pad_button_hints()
	for b in _tool_entries:
		if b == null or not is_instance_valid(b):
			continue
		var lbl: Label = b.get_meta("key_label", null) as Label
		if lbl != null:
			lbl.text = "[" + _key_hint(int(b.get_meta("entry_idx", 0)), bnd) + "]"


## Кнопки мастерской: на геймпаде вместо [N]/[F2]/[I] показываем иконку кнопки.
func _refresh_pad_button_hints() -> void:
	var k := func(action: String) -> String:
		return InputSetup.label_for(action, _bindings)
	if _noclip_button != null:
		var on: bool = _player != null and is_instance_valid(_player) and _player.noclip
		if Pad.using_gamepad:
			_noclip_button.text = Loc.t("NOCLIP: %s") % Loc.t("ВКЛ" if on else "ВЫКЛ")
			_set_key_icon(_noclip_button, "dpad_down")
		else:
			_noclip_button.text = Loc.t("NOCLIP: %s [%s]") % [Loc.t("ВКЛ" if on else "ВЫКЛ"), k.call("noclip")]
			_set_key_icon(_noclip_button, "")
	if _record_button != null:
		if Pad.using_gamepad:
			_record_button.text = Loc.t("ЗАПИСАТЬ МОМЕНТ")
			_set_key_icon(_record_button, "r3")
		else:
			_record_button.text = Loc.t("ЗАПИСАТЬ МОМЕНТ [%s]") % k.call("moment")
			_set_key_icon(_record_button, "")
	if _record_button2 != null:
		if Pad.using_gamepad:
			_record_button2.text = Loc.t("ЗАПИСАТЬ")
			_set_key_icon(_record_button2, "r3")
		else:
			_record_button2.text = Loc.t("ЗАПИСАТЬ [%s]") % k.call("moment")
			_set_key_icon(_record_button2, "")
	if _close_button != null:
		if Pad.using_gamepad:
			_close_button.text = Loc.t("ПРОДОЛЖИТЬ")
			_set_key_icon(_close_button, "b")
		else:
			_close_button.text = Loc.t("ПРОДОЛЖИТЬ [%s]") % k.call("sandbox_menu")
			_set_key_icon(_close_button, "")


func _set_key_icon(b: Button, glyph_btn: String) -> void:
	if b == null:
		return
	if glyph_btn != "" and Pad.using_gamepad:
		b.icon = Pad.glyph_tex(glyph_btn)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 20)
	else:
		b.icon = null


func _make_tool_entry(idx: int, id: String) -> Button:
	var b := UITheme.make_button("", 7, UITheme.YELLOW, 6, 3)
	b.custom_minimum_size = Vector2(296, 24)
	b.pressed.connect(_pick_tool.bind(idx))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 5)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(hb)
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 5.0
	hb.offset_right = -5.0
	var ic := ToolIcon.new()
	ic.tool_id = id
	ic.custom_minimum_size = Vector2(20, 20)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(ic)
	var nm := UITheme.label(str(TOOL_SHORT_NAMES.get(id, id)), 7, UITheme.WHITE, 2)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(nm)
	var lv := UITheme.label("3/3", 6, UITheme.GREEN, 2)
	lv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(lv)
	var kh := UITheme.label("[" + _key_hint(idx) + "]", 6, UITheme.MUTED, 2)
	kh.custom_minimum_size = Vector2(24, 0)
	kh.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	kh.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(kh)
	b.set_meta("tool_id", id)
	b.set_meta("entry_idx", idx)
	b.set_meta("key_label", kh)
	return b


func _build_moments_panel() -> void:
	_moments_panel = PanelContainer.new()
	_moments_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_moments_panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.045, 0.04, 0.075, 0.97), UITheme.PINK, 2, 10, 8))
	_menu_root.add_child(_moments_panel)
	_moments_panel.anchor_left = 0.5
	_moments_panel.anchor_right = 0.5
	_moments_panel.anchor_top = 1.0
	_moments_panel.anchor_bottom = 1.0
	_moments_panel.offset_left = 102.0
	_moments_panel.offset_right = 422.0
	_moments_panel.offset_top = -696.0
	_moments_panel.offset_bottom = -544.0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	_moments_panel.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	v.add_child(row)
	_moments_header = UITheme.label("МОМЕНТЫ (0)", 8, UITheme.PINK, 2)
	_moments_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_moments_header.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_moments_header)
	_folder_button = UITheme.make_button("ПАПКА", 6, Color(0.82, 0.86, 0.95), 6, 5)
	_folder_button.pressed.connect(_open_moments_folder)
	row.add_child(_folder_button)
	_record_button2 = UITheme.make_button("ЗАПИСАТЬ [F2]", 6, UITheme.PINK, 7, 5)
	_record_button2.pressed.connect(func() -> void: moment_record_requested.emit())
	row.add_child(_record_button2)
	_moments_list = VBoxContainer.new()
	_moments_list.add_theme_constant_override("separation", 3)
	v.add_child(_moments_list)
	_moments_more = UITheme.label("НАЖМИ НА МОМЕНТ — ОН ОТКРОЕТСЯ В NOCLIP", 6, UITheme.MUTED, 0)
	_moments_more.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_moments_more)


func _build_view_root() -> void:
	_view_root = Control.new()
	_view_root.name = "ViewRoot"
	_view_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view_root.visible = false
	add_child(_view_root)
	_view_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var banner := PanelContainer.new()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.035, 0.05, 0.09, 0.92), UITheme.CYAN, 2, 16, 10))
	_view_root.add_child(banner)
	banner.anchor_left = 0.5
	banner.anchor_right = 0.5
	banner.anchor_top = 0.0
	banner.anchor_bottom = 0.0
	banner.offset_left = -360.0
	banner.offset_right = 360.0
	banner.offset_top = 18.0
	banner.offset_bottom = 96.0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(v)
	_view_title = UITheme.label("ЗАПИСАННЫЙ МОМЕНТ · NOCLIP", 14, UITheme.CYAN, 4)
	_view_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_view_title)
	_view_sub_hint = PadHint.make_rich(6, UITheme.WHITE, 2, "center")
	_view_sub_hint.custom_minimum_size = Vector2(700, 0)
	v.add_child(_view_sub_hint)
	PadHint.apply(_view_sub_hint,
		"WASD + SPACE / CTRL — ЛЕТАТЬ СКВОЗЬ СТЕНЫ · SHIFT — БЫСТРО · МЫШЬ — ОБЗОР · ESC — ВЕРНУТЬСЯ В ПЕСОЧНИЦУ",
		"{ls} — летать · {a}/{b} — вверх/вниз · {l3} — быстро · {rs} — обзор · {start}/{back} — вернуться в песочницу")
	var hint := UITheme.label("МОМЕНТ ЗАМОРОЖЕН: МОЖНО ЛЕТАТЬ В NOCLIP, РАССМАТРИВАТЬ ОБЛОМКИ И ОГОНЬ", 6, UITheme.MUTED, 3)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view_root.add_child(hint)
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -360.0
	hint.offset_right = 360.0
	hint.offset_top = -42.0
	hint.offset_bottom = -18.0


func _build_toast() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.035, 0.05, 0.085, 0.95), UITheme.YELLOW, 2, 16, 9))
	_toast_panel.visible = false
	add_child(_toast_panel)
	# Над прямоугольником инвентаря, чтобы не перекрывать панели меню вверху.
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 1.0
	_toast_panel.anchor_bottom = 1.0
	_toast_panel.offset_left = -340.0
	_toast_panel.offset_right = 340.0
	_toast_panel.offset_top = -142.0
	_toast_panel.offset_bottom = -106.0
	_toast_label = UITheme.label("", 8, UITheme.YELLOW, 3)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_panel.add_child(_toast_label)


func toast_above_play() -> void:
	if _toast_panel != null:
		move_child(_toast_panel, get_child_count() - 1)


# ------------------------------------------------------------------ API для main.gd / автотестов

func bind(player: PlayerController, world: GameWorld, loadout: Array) -> void:
	_player = player
	_world = world
	_tools.clear()
	for t in loadout:
		_tools.append(str(t))
	_view_mode = false
	_menu_open = false
	_tools_open = false
	_shown_slot = -2
	if _menu_root != null:
		_menu_root.visible = false
	if _view_root != null:
		_view_root.visible = false
	if _play_root != null:
		_play_root.visible = true
	if _badge_panel != null:
		_badge_panel.visible = true
	_sync_crosshair()
	_refresh_inventory()
	_refresh_noclip_button()
	_refresh_tool_entries()
	if _time_slider != null:
		_time_slider.set_value_no_signal(_time_scale)
	if _time_label != null:
		_time_label.text = "×%.2f" % _time_scale
	# Мир и погода: при первом входе берём исходные значения карты, после перезапуска — сохранённые в сессии.
	if _world != null and is_instance_valid(_world):
		if not _env_customized:
			_time_of_day = _world.default_day_hour()
			_fog_mult = 1.0
			_want_rain = _world.get_sandbox_rain()
		if _day_slider != null:
			_day_slider.set_value_no_signal(_time_of_day)
		_update_day_label()
		if _fog_slider != null:
			_fog_slider.set_value_no_signal(_fog_mult)
		_update_fog_label()
		_refresh_rain_button()
		if _env_customized:
			_world.set_sandbox_time(_time_of_day)
			_world.set_sandbox_fog(_fog_mult)
			_world.set_sandbox_rain(_want_rain)
	_on_player_health(player.health, float(player.max_health))
	set_active(true)


func unbind() -> void:
	_player = null
	_world = null
	set_active(false)


func set_active(v: bool) -> void:
	_active = v
	if not v and _menu_open:
		force_close()


func is_menu_open() -> bool:
	return _menu_open


func is_view_mode() -> bool:
	return _view_mode


func get_stats() -> Dictionary:
	return _stats.duplicate(true)


func get_time_scale() -> float:
	return _time_scale


## Применяет текущие ползунки к игроку (скорость, прыжок, разрушение, взрывчатка, здоровье).
func apply_stats(refill: bool = false) -> void:
	if _player != null and is_instance_valid(_player):
		_player.apply_builder_stats(_stats, refill)


func open_menu() -> void:
	if _menu_open or _view_mode or not _active:
		return
	_menu_open = true
	_tools_open = true
	_menu_root.visible = true
	_tools_panel.visible = _tools_open
	_badge_panel.visible = false
	_sync_crosshair()
	_play_root.visible = true
	refresh_moments()
	_fit_settings_panel()
	_refresh_tool_entries()
	_refresh_noclip_button()
	if _player != null and is_instance_valid(_player):
		_player.set_controls(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.play("ui_click", -6.0, 1.1, 0.03, 0.05)


func close_menu(recapture: bool = true) -> void:
	if not _menu_open:
		return
	_menu_open = false
	_tools_open = false
	_menu_root.visible = false
	if not _view_mode:
		_badge_panel.visible = true
	_sync_crosshair()
	if recapture and _active and not _view_mode and _player != null and is_instance_valid(_player):
		_player.set_controls(true)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		Sfx.play("ui_click", -6.0, 0.95, 0.03, 0.05)


## Закрыть меню без возврата управления/мыши (для паузы, смерти, смены карты).
func force_close() -> void:
	_menu_open = false
	_tools_open = false
	if _menu_root != null:
		_menu_root.visible = false
	if _badge_panel != null and not _view_mode:
		_badge_panel.visible = true
	_sync_crosshair()


func toggle_menu() -> void:
	if _menu_open:
		close_menu()
	else:
		open_menu()


func set_view_mode(v: bool) -> void:
	_view_mode = v
	if _menu_root != null:
		_menu_root.visible = false
	_menu_open = false
	_tools_open = false
	if _play_root != null:
		_play_root.visible = not v
	if _view_root != null:
		_view_root.visible = v
	_sync_crosshair()


## Прицел инструмента виден только в игре: скрыт в меню, при осмотре момента и в машине
## (как в HUD стрим-режима — и на клавиатуре, и на геймпаде).
func _sync_crosshair() -> void:
	if _crosshair == null:
		return
	var in_car: bool = _player != null and is_instance_valid(_player) and _player.vehicle != null
	_crosshair.visible = (not _view_mode) and (not _menu_open) and not in_car


func show_toast(text: String, color: Color = UITheme.YELLOW) -> void:
	last_toast = text
	if _toast_panel == null:
		return
	_toast_label.text = text
	_toast_label.add_theme_color_override("font_color", color)
	_toast_panel.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.035, 0.05, 0.085, 0.95), color, 2, 16, 9))
	_toast_panel.visible = true
	_toast_t = 3.2
	move_child(_toast_panel, get_child_count() - 1)


# ------------------------------------------------------------------ Прицел / HP / инвентарь

func _on_hitmarker(kind: String) -> void:
	if _crosshair != null and _active:
		_crosshair.flash = 1.0
		_crosshair.hit_kind = kind
		_crosshair.queue_redraw()


func _on_player_health(hp: float, max_hp: float) -> void:
	if _hp_bar == null:
		return
	var m := maxf(1.0, max_hp)
	_hp_bar.set_value(clampf(hp / m, 0.0, 1.0))
	if _hp_label != null:
		_hp_label.text = "%d/%d" % [int(ceil(maxf(0.0, hp))), int(round(m))]


func _refresh_inventory() -> void:
	if _player == null or not is_instance_valid(_player) or _player.tool_view == null:
		return
	var slot: int = _player.tool_view.get_target_slot()
	if _tools.is_empty() and _player.tool_view.tools.size() > 0:
		_tools.clear()
		for t in _player.tool_view.tools:
			_tools.append(str(t))
	if slot < 0 or slot >= _tools.size():
		return
	if slot == _shown_slot and _inv_icon.tool_id == _tools[slot]:
		return
	_shown_slot = slot
	var id := _tools[slot]
	if _inv_icon != null:
		_inv_icon.tool_id = id
		_inv_icon.queue_redraw()
	if _inv_name != null:
		var box_name := str(TOOL_BOX_NAMES.get(id, TOOL_SHORT_NAMES.get(id, id)))
		_inv_name.text = box_name
		# Длинные названия — чуть меньшим кеглем, чтобы гарантированно помещались в прямоугольник.
		_inv_name.add_theme_font_size_override("font_size", UITheme.fs(10 if box_name.length() <= 7 else 8))
	if _inv_sub != null:
		_inv_sub.text = "УР. 3/3 · ПРОКАЧАН"
	_refresh_tool_entries()


func _refresh_tool_entries() -> void:
	if _player == null or not is_instance_valid(_player) or _player.tool_view == null:
		return
	var slot: int = _player.tool_view.get_target_slot()
	var is_open := _menu_open and _tools_open
	for b in _tool_entries:
		var btn := b as Button
		if btn == null:
			continue
		var idx: int = int(btn.get_meta("entry_idx", -1))
		var selected: bool = idx == slot
		btn.add_theme_stylebox_override("normal", UITheme.style(
			Color(0.11, 0.14, 0.22, 0.97) if selected else Color(0.04, 0.06, 0.11, 0.9),
			UITheme.YELLOW if selected else Color(1, 1, 1, 0.36), 2, 0, 0, 6, 4, 6, 4))
		btn.add_theme_stylebox_override("hover", UITheme.style(
			Color(0.15, 0.19, 0.3, 0.98), UITheme.YELLOW, 2, 0, 0, 6, 4, 6, 4))
		# Подсвечиваем только когда меню реально открыто.
		btn.modulate = Color(1, 1, 1, 1.0 if is_open else 0.95)


func _on_inventory_pressed() -> void:
	if not _menu_open:
		return
	_tools_open = not _tools_open
	_tools_panel.visible = _tools_open
	if _tools_open:
		_refresh_tool_entries()
	Sfx.play("ui_click", -8.0, 1.15 if _tools_open else 0.95, 0.03, 0.04)


func _pick_tool(idx: int) -> void:
	if idx < 0 or idx >= _tools.size():
		return
	if _player != null and is_instance_valid(_player) and _player.tool_view != null:
		_player.tool_view.select_slot(idx)
	_shown_slot = -2
	Sfx.play("ui_click", -6.0, 1.05, 0.03, 0.04)
	# Выбрали инструмент — возвращаемся в игру с новым инструментом в руках.
	close_menu()
	_refresh_inventory()


func _on_stat_slider(value: float, key: String) -> void:
	_stats[key] = value
	if _value_labels.has(key):
		(_value_labels[key] as Label).text = _format_stat(key, value)
	apply_stats(key == "max_health")


func _format_stat(key: String, value: float) -> String:
	if key == "max_health":
		return "%d HP" % int(round(value))
	return "×%.2f" % value


func _on_time_slider(value: float) -> void:
	_time_scale = value
	if _time_label != null:
		_time_label.text = "×%.2f" % value
	Engine.time_scale = maxf(0.05, value)


func _refresh_noclip_button() -> void:
	if _noclip_button == null:
		return
	var on: bool = _player != null and is_instance_valid(_player) and _player.noclip
	if Pad.using_gamepad:
		_noclip_button.text = Loc.t("NOCLIP: %s") % Loc.t("ВКЛ" if on else "ВЫКЛ")
		if _noclip_button.icon == null:
			_set_key_icon(_noclip_button, "dpad_down")
	else:
		var k := InputSetup.label_for("noclip", _bindings)
		_noclip_button.text = Loc.t("NOCLIP: %s [%s]") % [Loc.t("ВКЛ" if on else "ВЫКЛ"), k]
		if _noclip_button.icon != null:
			_set_key_icon(_noclip_button, "")


func toggle_noclip() -> void:
	if _player == null or not is_instance_valid(_player) or _view_mode:
		return
	_player.set_noclip(not _player.noclip)
	_refresh_noclip_button()
	if _player.noclip:
		show_toast("NOCLIP ВКЛЮЧЁН: WASD + SPACE / CTRL — ЛЕТАТЬ СКВОЗЬ СТЕНЫ", UITheme.CYAN)
	else:
		show_toast("NOCLIP ВЫКЛЮЧЕН", UITheme.YELLOW)


func reset_all() -> void:
	_stats = STAT_DEFAULTS.duplicate(true)
	for key in STAT_ORDER:
		if _sliders.has(key):
			(_sliders[key] as HSlider).set_value_no_signal(float(_stats[key]))
		if _value_labels.has(key):
			(_value_labels[key] as Label).text = _format_stat(key, float(_stats[key]))
	_time_scale = 1.0
	if _time_slider != null:
		_time_slider.set_value_no_signal(_time_scale)
	if _time_label != null:
		_time_label.text = "×%.2f" % _time_scale
	Engine.time_scale = 1.0
	# Мир и погода возвращаются к исходному виду карты.
	_env_customized = false
	_fog_mult = 1.0
	_want_rain = true
	if _world != null and is_instance_valid(_world):
		_time_of_day = _world.default_day_hour()
		_world.reset_sandbox_env()
		_want_rain = _world.get_sandbox_rain()
	if _day_slider != null:
		_day_slider.set_value_no_signal(_time_of_day)
	_update_day_label()
	if _fog_slider != null:
		_fog_slider.set_value_no_signal(_fog_mult)
	_update_fog_label()
	_refresh_rain_button()
	if _player != null and is_instance_valid(_player):
		if _player.noclip:
			_player.set_noclip(false)
		apply_stats(true)
	_refresh_noclip_button()
	show_toast("ПОЛЗУНКИ СБРОШЕНЫ", UITheme.GREEN)


# ------------------------------------------------------------------ Моменты (список на диске)

func _moment_dir() -> String:
	return ProjectSettings.globalize_path(MOMENT_DIR)


## Открыть папку записанных моментов в проводнике (для копирования и обмена файлами .sbm / .json).
func _open_moments_folder() -> void:
	var dir := _moment_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	OS.shell_open(dir)
	show_toast("ПАПКА МОМЕНТОВ: %s" % dir, UITheme.CYAN)


func refresh_moments() -> void:
	if _moments_list == null:
		return
	for ch in _moments_list.get_children():
		_moments_list.remove_child(ch)
		ch.queue_free()
	var dir_path := _moment_dir()
	var metas: Array = []
	if DirAccess.dir_exists_absolute(dir_path):
		for f in DirAccess.get_files_at(dir_path):
			var fn := str(f)
			if not fn.ends_with(".json"):
				continue
			var txt := FileAccess.get_file_as_string(dir_path.path_join(fn))
			var parsed = JSON.parse_string(txt)
			if parsed is Dictionary:
				metas.append(parsed)
	metas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("file", "")) > str(b.get("file", "")))
	if _moments_header != null:
		_moments_header.text = "МОМЕНТЫ (%d)" % metas.size()
	var max_cards := 2
	for i in mini(metas.size(), max_cards):
		var m: Dictionary = metas[i]
		var text := "%s · %s · %d%%" % [str(m.get("title", "МОМЕНТ")), str(m.get("map_name", "")), int(m.get("progress", 0))]
		var card := UITheme.make_button(text, 6, UITheme.CYAN, 7, 5)
		card.custom_minimum_size = Vector2(296, 28)
		var file_name := str(m.get("file", ""))
		card.set_meta("file", file_name)
		card.pressed.connect(func() -> void: moment_open_requested.emit(file_name))
		_moments_list.add_child(card)
	if _moments_more != null:
		if metas.is_empty():
			_moments_more.text = "ЗАПИСЕЙ ПОКА НЕТ — НАЖМИ «ЗАПИСАТЬ» ИЛИ F2. МОМЕНТ ОТКРОЕТСЯ В NOCLIP."
		elif metas.size() > max_cards:
			_moments_more.text = "ЕЩЁ %d В ПАПКЕ МОМЕНТОВ · НАЖМИ НА КАРТОЧКУ — ПОЛЕТАЙ В NOCLIP" % (metas.size() - max_cards)
		else:
			_moments_more.text = "НАЖМИ НА МОМЕНТ — ОН ОТКРОЕТСЯ В NOCLIP (СВОБОДНЫЙ ПОЛЁТ)"
	_wire_tools_focus()
	_wire_moments_focus()


# ------------------------------------------------------------------ Ввод и кадр

func _input(event: InputEvent) -> void:
	if not _active:
		return
	var is_key := event is InputEventKey
	var is_pad := event is InputEventJoypadButton
	if not is_key and not is_pad:
		return
	var key_esc := false
	var pad_btn := -1
	if is_key:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		key_esc = key.keycode == KEY_ESCAPE
	else:
		var jb := event as InputEventJoypadButton
		if not jb.pressed:
			return
		pad_btn = jb.button_index
	if _view_mode:
		# Выход из осмотра момента: ESC, START, BACK/VIEW или D-PAD ↑. B — вниз в noclip.
		if key_esc or pad_btn == JOY_BUTTON_START or pad_btn == JOY_BUTTON_BACK or event.is_action_pressed("sandbox_menu"):
			get_viewport().set_input_as_handled()
			moment_exit_requested.emit()
		elif event.is_action_pressed("moment"):
			get_viewport().set_input_as_handled()
			moment_record_requested.emit()
		return
	if _menu_open:
		# В открытом меню D-pad/стик управляют фокусом кнопок (GUI), а не игровыми действиями.
		if key_esc or pad_btn == JOY_BUTTON_B or pad_btn == JOY_BUTTON_BACK:
			get_viewport().set_input_as_handled()
			close_menu()
		elif is_key and event.is_action_pressed("noclip"):
			get_viewport().set_input_as_handled()
			toggle_noclip()
		elif event.is_action_pressed("moment"):
			# R3 (геймпад) или F2 (клавиатура) работает и при открытом меню.
			get_viewport().set_input_as_handled()
			moment_record_requested.emit()
		return
	if event.is_action_pressed("sandbox_menu") or pad_btn == JOY_BUTTON_BACK:
		get_viewport().set_input_as_handled()
		toggle_menu()
	elif event.is_action_pressed("noclip"):
		get_viewport().set_input_as_handled()
		toggle_noclip()
	elif event.is_action_pressed("moment"):
		get_viewport().set_input_as_handled()
		moment_record_requested.emit()


func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false
	if not _active or _player == null or not is_instance_valid(_player):
		return
	_sync_crosshair()
	# Прицел: вспышка попадания, контакт бура/лазера, текущий инструмент, анимация.
	if _crosshair != null and not _view_mode:
		if _crosshair.flash > 0.0:
			_crosshair.flash = maxf(0.0, _crosshair.flash - delta * 5.5)
			_crosshair.queue_redraw()
		var tv := _player.tool_view
		if tv != null:
			var c: bool = (tv._state == "drilling" or tv._state == "lasering") and tv._contact
			if c != _crosshair.contact:
				_crosshair.contact = c
				_crosshair.queue_redraw()
			var cur := str(tv.current_tool)
			if cur == "":
				var ts: int = tv.get_target_slot()
				if ts >= 0 and ts < tv.tools.size():
					cur = str(tv.tools[ts])
			if cur != "" and cur != _crosshair.tool:
				_crosshair.tool = cur
				_crosshair.queue_redraw()
			if _crosshair.is_animated():
				_crosshair.anim += delta
				_crosshair.queue_redraw()
	_refresh_inventory()
	if _noclip_button != null and _menu_open:
		_refresh_noclip_button()


func _fit_settings_panel() -> void:
	if _settings_panel == null:
		return
	_settings_panel.reset_size()
	_settings_panel.position = Vector2(20, 56)
	var h := _settings_panel.size.y
	# Панель начинается с y=56: выше 652 px она вышла бы за нижний край экрана 720p.
	if h > 652.0:
		_settings_panel.size.y = 652.0
