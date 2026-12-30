extends Node
## Автозагрузка Pad: определяет геймпад и его раскладку (Xbox / PlayStation),
## хранит иконки кнопок, переключает подсказки интерфейса на иконки геймпада,
## ведёт фокус по кнопкам меню (D-pad / левый стик, A — выбрать, B — назад)
## и показывает нижнюю легенду с иконками в меню.

signal device_changed(using_pad: bool)
signal family_changed(family: String)

const ICON_DIR := "res://assets/ui/pad/"
const BUTTONS := [
	"a", "b", "x", "y", "lb", "rb", "lt", "rt",
	"ls", "rs", "l3", "r3", "start", "back",
	"dpad", "dpad_up", "dpad_down", "dpad_left", "dpad_right", "guide",
]
const PAD_ONLY_BUTTONS := ["dpad", "dpad_up", "dpad_down", "dpad_left", "dpad_right", "guide"]

## Какая иконка/кнопка геймпада отвечает за действие InputMap (для подсказок).
const ACTION_BUTTON := {
	"move_forward": "ls", "move_back": "ls", "move_left": "ls", "move_right": "ls",
	"jump": "a", "crouch": "b", "sprint": "l3",
	"primary": "rt", "secondary": "lt",
	"slot_next": "x",
	"vote_1": "dpad_left", "vote_2": "dpad_right",
	"chat": "dpad_up", "ad": "dpad_down",
	"hints": "back",
	"sandbox_menu": "dpad_up", "noclip": "dpad_down", "moment": "r3",
}

## Последний ввод был с геймпада (а не с клавиатуры/мыши).
var using_gamepad := false
## "xbox" | "ps"
var family := "xbox"
## Включён ли сейчас экран/меню, где работает навигация по кнопкам (выставляет main).
var ui_mode := false

## Корень игрового UI (выставляет main) — для быстрого поиска всплывающих списков.
var ui_root: Control
var _tex_cache: Dictionary = {}
var _legend_layer: CanvasLayer
var _legend_panel: PanelContainer
var _legend_row: HBoxContainer
var _legend_visible := false
var _forced_family := ""
var _popup_wait_frames := 0
var _last_focus_warn_ms := 0
var _tab_rt_down := false
var _tab_lt_down := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_forced_family = OS.get_environment("SB_PAD_FAMILY").strip_edges().to_lower()
	if _forced_family != "":
		family = _norm_family(_forced_family)
	else:
		_refresh_family_from_devices()
	if not Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.connect(_on_joy_connection_changed)
	if OS.get_environment("SB_PAD_FORCE") == "1":
		using_gamepad = true
	_build_legend()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		if (event as InputEventJoypadButton).pressed:
			_set_using(true)
			if _handle_pad_text_field(event as InputEventJoypadButton):
				return
			if _handle_pad_tab_button(event as InputEventJoypadButton):
				return
			_handle_pad_option_nav(event as InputEventJoypadButton)
			_handle_pad_scroll(event as InputEventJoypadButton)
	elif event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		if absf(jm.axis_value) > 0.45:
			_set_using(true)
		_handle_pad_tab_trigger(jm)
	elif event is InputEventKey:
		if (event as InputEventKey).pressed:
			_set_using(false)
			_release_focus_kbm()
	elif event is InputEventMouseButton:
		if (event as InputEventMouseButton).pressed:
			_set_using(false)
	elif event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative.length_squared() > 4.0:
			_set_using(false)
			_release_focus_kbm()


## Поле ввода текста (LineEdit/TextEdit и т. п.): с него нельзя снимать фокус при нажатии клавиш,
## иначе ввод секретного кода/ника обрывается на первом же символе.
func _is_text_input(c: Control) -> bool:
	if c == null:
		return false
	if c is LineEdit or c is TextEdit:
		return true
	return c.has_meta("pad_text_input") and bool(c.get_meta("pad_text_input"))


func _release_focus_kbm() -> void:
	if _popup_open():
		return
	var vp := get_viewport()
	if vp == null:
		return
	var fo := vp.gui_get_focus_owner()
	if fo != null and not _is_text_input(fo):
		vp.gui_release_focus()


func _process(_delta: float) -> void:
	_refresh_ui_mode()
	_refresh_legend()
	_apply_cursor()
	if not using_gamepad or not ui_mode:
		return
	if _popup_open():
		return
	_ensure_focus()


## Курсор мыши: пока игрок пользуется геймпадом, в меню он скрыт (в игре курсор и так захвачен);
## при вводе с мыши/клавиатуры снова показывается.
func _apply_cursor() -> void:
	if using_gamepad:
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	else:
		if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _set_using(v: bool) -> void:
	if using_gamepad == v:
		return
	using_gamepad = v
	if not v:
		# Мышь/клавиатура: снимаем фокус с кнопок, чтобы не оставалась рамка геймпада
		# (но не с поля ввода текста — иначе в нём нельзя набрать код).
		var vp := get_viewport()
		if vp != null:
			var fo := vp.gui_get_focus_owner()
			if fo != null and not _is_text_input(fo):
				vp.gui_release_focus()
	_apply_cursor()
	device_changed.emit(using_gamepad)
	_refresh_legend()


## Публично: принудительно включить/выключить режим геймпада (используется автотестами).
func set_using_gamepad(v: bool) -> void:
	_set_using(v)


func _norm_family(s: String) -> String:
	var t := s.to_lower()
	if t == "ps" or t == "playstation" or t.begins_with("ps") or t == "dualsense" or t == "dualshock":
		return "ps"
	if t == "xbox" or t.begins_with("xbox"):
		return "xbox"
	for key in ["dualsense", "dualshock", "playstation", "sony", "ps3", "ps4", "ps5", "wireless controller", "dual sense"]:
		if t.contains(key):
			return "ps"
	return "xbox"


func _refresh_family_from_devices() -> void:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return
	var nm := str(Input.get_joy_name(int(pads[0])))
	if nm != "":
		var f := _norm_family(nm)
		if f != family:
			family = f
			family_changed.emit(family)
			_clear_tex_cache()


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if _forced_family != "":
		return
	if not connected:
		return
	if device != 0 and not Input.get_connected_joypads().has(device):
		return
	var nm := ""
	if Input.get_connected_joypads().size() > 0:
		nm = str(Input.get_joy_name(int(Input.get_connected_joypads()[0])))
	if nm != "":
		var f := _norm_family(nm)
		if f != family:
			family = f
			family_changed.emit(family)
			_clear_tex_cache()


## Определяет раскладку по имени устройства (Xbox / PlayStation). Доступно автотестам.
func detect_family(device_name: String) -> String:
	return _norm_family(device_name)


func set_family(fam: String) -> void:
	var f := _norm_family(fam)
	if f != family:
		family = f
		family_changed.emit(family)
		_clear_tex_cache()
		_refresh_legend()


func _clear_tex_cache() -> void:
	_tex_cache.clear()


## Путь к PNG-иконке кнопки для указанной раскладки.
func glyph_path(btn: String, fam: String = "") -> String:
	var f := family if fam == "" else _norm_family(fam)
	return ICON_DIR + f + "_" + btn + ".png"


## Текстура кнопки геймпада текущей раскладки (кэшируется).
func glyph_tex(btn: String) -> Texture2D:
	var key := family + ":" + btn
	if _tex_cache.has(key):
		return _tex_cache[key]
	var p := glyph_path(btn)
	var tex: Texture2D = null
	if ResourceLoader.exists(p):
		tex = load(p) as Texture2D
	_tex_cache[key] = tex
	return tex


func has_glyph(btn: String, fam: String = "") -> bool:
	return ResourceLoader.exists(glyph_path(btn, fam)) or FileAccess.file_exists(ProjectSettings.globalize_path(glyph_path(btn, fam)))


## Иконка геймпада для действия InputMap ("" — если для действия нет кнопки).
func action_button(action: String) -> String:
	if ACTION_BUTTON.has(action):
		return str(ACTION_BUTTON[action])
	if action.begins_with("slot_"):
		return "rb"
	return ""


## Короткая подпись-заглушка для текста без картинок (например, в письмах/логах).
func button_text(btn: String) -> String:
	var ps := family == "ps"
	match btn:
		"a": return "✕" if ps else "A"
		"b": return "○" if ps else "B"
		"x": return "□" if ps else "X"
		"y": return "△" if ps else "Y"
		"lb": return "L1" if ps else "LB"
		"rb": return "R1" if ps else "RB"
		"lt": return "L2" if ps else "LT"
		"rt": return "R2" if ps else "RT"
		"ls": return "LS"
		"rs": return "RS"
		"l3": return "L3"
		"r3": return "R3"
		"start": return "OPTIONS" if ps else "MENU"
		"back": return "SHARE" if ps else "VIEW"
		"dpad": return "D-PAD"
	return btn.to_upper()


## Текст подсказки действия для геймпада (для мест, где нужна строка без картинок).
func action_text(action: String) -> String:
	var b := action_button(action)
	if b == "":
		return ""
	return button_text(b)


# ====================================================================== ФОКУС В МЕНЮ

func _refresh_ui_mode() -> void:
	var main := get_tree().get_first_node_in_group("sb_main")
	if main != null and main.has_method("pad_ui_mode"):
		ui_mode = bool(main.call("pad_ui_mode"))
	else:
		ui_mode = true


## Переключение вкладок в меню: R1/RB — вперёд, L1/LB — назад (и R2/RT, L2/LT — см. _handle_pad_tab_trigger).
func _handle_pad_tab_button(jb: InputEventJoypadButton) -> bool:
	if jb.button_index == JOY_BUTTON_RIGHT_SHOULDER:
		return _try_pad_tab(1)
	if jb.button_index == JOY_BUTTON_LEFT_SHOULDER:
		return _try_pad_tab(-1)
	return false


func _handle_pad_tab_trigger(jm: InputEventJoypadMotion) -> void:
	if jm.axis == JOY_AXIS_TRIGGER_RIGHT:
		if jm.axis_value > 0.5:
			if not _tab_rt_down:
				_tab_rt_down = true
				_try_pad_tab(1)
		elif jm.axis_value < 0.35:
			_tab_rt_down = false
	elif jm.axis == JOY_AXIS_TRIGGER_LEFT:
		if jm.axis_value > 0.5:
			if not _tab_lt_down:
				_tab_lt_down = true
				_try_pad_tab(-1)
		elif jm.axis_value < 0.35:
			_tab_lt_down = false


func _try_pad_tab(dir: int) -> bool:
	if not ui_mode or _popup_open():
		return false
	var main := get_tree().get_first_node_in_group("sb_main")
	if main == null or not main.has_method("pad_tab_step"):
		return false
	if bool(main.call("pad_tab_step", dir)):
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()
		return true
	return false


func _popup_open() -> bool:
	var root := get_tree().root
	for ch in root.get_children():
		if ch is Window and (ch as Window).visible:
			return true
	for p in root.find_children("*", "PopupMenu", true, false):
		if p is Window and (p as Window).visible:
			return true
	return false


## Прокрутка текстовых панелей (справка) с геймпада: D-pad ↑/↓ — построчно, LB/RB — по странице.
func _handle_pad_scroll(jb: InputEventJoypadButton) -> void:
	if not ui_mode or _popup_open():
		return
	var b := jb.button_index
	if b != JOY_BUTTON_DPAD_UP and b != JOY_BUTTON_DPAD_DOWN and b != JOY_BUTTON_LEFT_SHOULDER and b != JOY_BUTTON_RIGHT_SHOULDER:
		return
	for sc in get_tree().root.find_children("*", "ScrollContainer", true, false):
		var s := sc as ScrollContainer
		if s == null or not s.has_meta("pad_scroll") or not s.is_visible_in_tree():
			continue
		var step := 96 if (b == JOY_BUTTON_DPAD_UP or b == JOY_BUTTON_DPAD_DOWN) else 320
		var dir := -1 if (b == JOY_BUTTON_DPAD_UP or b == JOY_BUTTON_LEFT_SHOULDER) else 1
		s.scroll_vertical = maxi(0, s.scroll_vertical + dir * step)
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()
		return


## На геймпаде D-pad ←/→ на сфокусированном OptionButton переключает варианты без открытия списка.
func _handle_pad_option_nav(jb: InputEventJoypadButton) -> void:
	if not ui_mode or _popup_open():
		return
	if jb.button_index != JOY_BUTTON_DPAD_LEFT and jb.button_index != JOY_BUTTON_DPAD_RIGHT:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var fo := vp.gui_get_focus_owner()
	if fo is OptionButton:
		var ob := fo as OptionButton
		if ob.disabled or ob.item_count <= 0:
			return
		var dir := -1 if jb.button_index == JOY_BUTTON_DPAD_LEFT else 1
		var idx := posmod(ob.selected + dir, ob.item_count)
		ob.select(idx)
		ob.item_selected.emit(idx)
		vp.set_input_as_handled()


func _is_disabled(c: Control) -> bool:
	if c is BaseButton and (c as BaseButton).disabled:
		return true
	if c is CanvasItem and not (c as CanvasItem).visible:
		return true
	return false


func _focusable(c: Control) -> bool:
	# Только явно фокусируемые элементы: у многих узлов в Godot 4.7 focus_mode == FOCUS_ACCESSIBILITY,
	# их нельзя фокусировать без экранного диктора.
	if c.focus_mode != Control.FOCUS_ALL:
		return false
	if c.is_queued_for_deletion():
		return false
	if not c.is_inside_tree():
		return false
	if c is CanvasItem and not (c as CanvasItem).is_visible_in_tree():
		return false
	if c is BaseButton and (c as BaseButton).disabled:
		return false
	if c.size.x < 2.0 or c.size.y < 2.0:
		return false
	return true


## Верхнеуровневый экран (прямой потомок ui_root / CanvasLayer), которому принадлежит элемент.
func _screen_node(c: Control) -> Node:
	var n: Node = c
	var prev: Node = c
	while n != null:
		var p := n.get_parent()
		if p == null or not (p is Control):
			if prev != n and p is CanvasLayer:
				return prev
			return n
		prev = n
		n = p
	return c


## Порядок отрисовки экрана: больше — ближе к переднему плану.
func _rank(c: Control) -> Array:
	var path: Array = []
	var n: Node = _screen_node(c)
	while n != null and n != get_tree().root:
		path.push_front(n.get_index())
		n = n.get_parent()
	return path


func _rank_less(a: Array, b: Array) -> bool:
	var n := mini(a.size(), b.size())
	for i in n:
		var x := int(a[i])
		var y := int(b[i])
		if x != y:
			return x < y
	return a.size() < b.size()


func _collect(node: Node, out: Array) -> void:
	if node.has_meta("pad_no_focus") and bool(node.get_meta("pad_no_focus")):
		return
	if node is SubViewport:
		return
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is Control:
		var c := node as Control
		if _focusable(c):
			out.append(c)
	for ch in node.get_children():
		_collect(ch, out)


## Все видимые фокусируемые элементы управления в порядке дерева.
func focusables() -> Array:
	var out: Array = []
	_collect(get_tree().root, out)
	return out


## Кандидаты верхнего (самого переднего) видимого экрана.
func top_focusables() -> Array:
	var all := focusables()
	if all.is_empty():
		return []
	var best: Array = []
	var best_rank: Array = []
	for c in all:
		var r := _rank(c as Control)
		if best.is_empty() or _rank_less(best_rank, r):
			best = [c]
			best_rank = r
		elif not _rank_less(r, best_rank) and not _rank_less(best_rank, r):
			best.append(c)
	return best


func _ensure_focus() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var cur: Control = vp.gui_get_focus_owner()
	var cands := top_focusables()
	if cands.is_empty():
		if cur != null and not _focusable(cur):
			vp.gui_release_focus()
		return
	var pick: Control = null
	# Если фокус уже на элементе того же (верхнего) экрана — оставляем его.
	if cur != null and _focusable(cur):
		var cur_rank := _rank(cur)
		var top_rank := _rank(cands[0] as Control)
		if not _rank_less(cur_rank, top_rank):
			_scroll_into_view(cur)
			return
	# Приоритетный элемент экрана (например, выбранный товар в магазине).
	for c in cands:
		if (c as Control).has_meta("pad_default_focus") and bool((c as Control).get_meta("pad_default_focus")):
			pick = c as Control
			break
	# Иначе берём первый элемент верхнего экрана.
	if pick == null:
		for c in cands:
			if (c as Control).has_meta("pad_no_autofocus") and bool((c as Control).get_meta("pad_no_autofocus")):
				continue
			pick = c as Control
			break
	if pick == null:
		pick = cands[0] as Control
	pick.grab_focus()
	_scroll_into_view(pick)


func _scroll_into_view(c: Control) -> void:
	var n: Node = c.get_parent()
	while n != null:
		if n is ScrollContainer:
			(n as ScrollContainer).ensure_control_visible(c)
		n = n.get_parent()


# ====================================================================== ЛЕГЕНДА В МЕНЮ

func _build_legend() -> void:
	if _legend_layer != null:
		return
	_legend_layer = CanvasLayer.new()
	_legend_layer.name = "PadLegendLayer"
	_legend_layer.layer = 60
	_legend_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_legend_layer)
	var root := Control.new()
	root.name = "PadLegendRoot"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_legend_layer.add_child(root)
	_legend_panel = PanelContainer.new()
	_legend_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legend_panel.add_theme_stylebox_override("panel", UITheme.style(Color(0.03, 0.045, 0.08, 0.82), Color(0.35, 0.9, 1.0, 0.45), 1, 0, 0, 10, 5, 10, 5))
	root.add_child(_legend_panel)
	_legend_panel.anchor_left = 1.0
	_legend_panel.anchor_right = 1.0
	_legend_panel.anchor_top = 1.0
	_legend_panel.anchor_bottom = 1.0
	_legend_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_legend_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_legend_panel.offset_right = -14.0
	_legend_panel.offset_bottom = -10.0
	_legend_row = HBoxContainer.new()
	_legend_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legend_row.add_theme_constant_override("separation", 6)
	_legend_panel.add_child(_legend_row)
	_legend_panel.visible = false
	_fill_legend()


func _fill_legend() -> void:
	if _legend_row == null:
		return
	for ch in _legend_row.get_children():
		ch.queue_free()
	var entries := [
		["dpad", "НАВИГАЦИЯ"],
		["a", "ВЫБРАТЬ"],
		["b", "НАЗАД"],
	]
	for e in entries:
		var tex := glyph_tex(str(e[0]))
		if tex != null:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.custom_minimum_size = Vector2(22, 22)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_legend_row.add_child(tr)
		var l := UITheme.label(str(e[1]), 7, Color(0.88, 0.92, 0.98), 0)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_legend_row.add_child(l)


func _refresh_legend() -> void:
	if _legend_panel == null:
		return
	var want := using_gamepad and ui_mode
	if want and not _legend_visible:
		_fill_legend()
	if _legend_panel.visible != want:
		_legend_panel.visible = want
	_legend_visible = want


## Геймпад на поле ввода текста: A открывает экранную клавиатуру (у поля должна быть мета
## pad_accept_method с именем метода главного узла — например, "_open_shop_keyboard" для кода скина).
## Вызывается из _input до обработки GUI, потому что LineEdit сам по себе не реагирует на A.
func _handle_pad_text_field(jb: InputEventJoypadButton) -> bool:
	if not ui_mode or _popup_open():
		return false
	if jb.button_index != JOY_BUTTON_A:
		return false
	var vp := get_viewport()
	if vp == null:
		return false
	var fo := vp.gui_get_focus_owner()
	if fo == null or not (fo is LineEdit):
		return false
	var le := fo as LineEdit
	if not le.has_meta("pad_accept_method"):
		return false
	var main := get_tree().get_first_node_in_group("sb_main")
	var m := str(le.get_meta("pad_accept_method"))
	if main == null or m == "" or not main.has_method(m):
		return false
	vp.set_input_as_handled()
	main.call(m)
	return true


## Временно скрыть легенду (например, в момент просмотра записанного момента).
func set_legend_visible(v: bool) -> void:
	if _legend_panel != null:
		_legend_panel.visible = v and _legend_visible
