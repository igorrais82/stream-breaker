class_name InputSetup
extends RefCounted
## Единый слой управления: действия InputMap, переназначение клавиш/кнопок мыши,
## читаемые подписи для подсказок и HUD, а также привязка геймпада.
## Бинды хранятся в профиле (settings.bindings: action -> {"t":"key","k":keycode} | {"t":"mouse","b":button}).

const GROUPS := ["ДВИЖЕНИЕ", "ДЕЙСТВИЯ", "СЛОТЫ ИНСТРУМЕНТОВ", "СТРИМ И ИНТЕРФЕЙС"]

## alt — дополнительные жёстко заданные клавиши-дублёры (стрелки, C для приседа); их нельзя переназначить.
const ACTIONS := [
	{"id": "move_forward", "label": "Идти вперёд", "group": "ДВИЖЕНИЕ", "key": KEY_W, "alt": [KEY_UP]},
	{"id": "move_back", "label": "Идти назад", "group": "ДВИЖЕНИЕ", "key": KEY_S, "alt": [KEY_DOWN]},
	{"id": "move_left", "label": "Шаг влево", "group": "ДВИЖЕНИЕ", "key": KEY_A, "alt": [KEY_LEFT]},
	{"id": "move_right", "label": "Шаг вправо", "group": "ДВИЖЕНИЕ", "key": KEY_D, "alt": [KEY_RIGHT]},
	{"id": "jump", "label": "Прыжок / джетпак", "group": "ДВИЖЕНИЕ", "key": KEY_SPACE},
	{"id": "sprint", "label": "Бег", "group": "ДВИЖЕНИЕ", "key": KEY_SHIFT},
	{"id": "crouch", "label": "Присед", "group": "ДВИЖЕНИЕ", "key": KEY_CTRL, "alt": [KEY_C]},
	{"id": "primary", "label": "Основное действие (удар / бурение / выстрел)", "group": "ДЕЙСТВИЯ", "mouse": MOUSE_BUTTON_LEFT},
	{"id": "secondary", "label": "Взорвать все заряды C-4", "group": "ДЕЙСТВИЯ", "mouse": MOUSE_BUTTON_RIGHT},
	{"id": "slot_next", "label": "Следующий инструмент", "group": "ДЕЙСТВИЯ", "key": KEY_Q},
	{"id": "slot_1", "label": "Слот 1", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_1},
	{"id": "slot_2", "label": "Слот 2", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_2},
	{"id": "slot_3", "label": "Слот 3", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_3},
	{"id": "slot_4", "label": "Слот 4", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_4},
	{"id": "slot_5", "label": "Слот 5", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_5},
	{"id": "slot_6", "label": "Слот 6", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_6},
	{"id": "slot_7", "label": "Слот 7", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_7},
	{"id": "slot_8", "label": "Слот 8", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_8},
	{"id": "slot_9", "label": "Слот 9", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_9},
	{"id": "slot_10", "label": "Слот 10", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_0},
	{"id": "slot_11", "label": "Слот 11", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_MINUS},
	{"id": "slot_12", "label": "Слот 12", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_EQUAL},
	{"id": "slot_13", "label": "Слот 13", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_F3},
	{"id": "slot_14", "label": "Слот 14", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_F4},
	{"id": "slot_15", "label": "Слот 15", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_F5},
	{"id": "slot_16", "label": "Слот 16", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_F6},
	{"id": "slot_17", "label": "Слот 17", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_F7},
	{"id": "slot_18", "label": "Слот 18", "group": "СЛОТЫ ИНСТРУМЕНТОВ", "key": KEY_F8},
	{"id": "vote_1", "label": "Голос в опросе: вариант 1", "group": "СТРИМ И ИНТЕРФЕЙС", "key": KEY_Z},
	{"id": "vote_2", "label": "Голос в опросе: вариант 2", "group": "СТРИМ И ИНТЕРФЕЙС", "key": KEY_X},
	{"id": "chat", "label": "Свернуть / закрепить чат", "group": "СТРИМ И ИНТЕРФЕЙС", "key": KEY_H},
	{"id": "hints", "label": "Подсказки управления", "group": "СТРИМ И ИНТЕРФЕЙС", "key": KEY_F1},
	{"id": "ad", "label": "Рекламная вставка", "group": "СТРИМ И ИНТЕРФЕЙС", "key": KEY_R},
	{"id": "sandbox_menu", "label": "Мастерская Строителя (песочница)", "group": "СТРИМ И ИНТЕРФЕЙС", "key": KEY_I},
	{"id": "noclip", "label": "Noclip (песочница)", "group": "СТРИМ И ИНТЕРФЕЙС", "key": KEY_N},
	{"id": "moment", "label": "Записать / сохранить момент (песочница)", "group": "СТРИМ И ИНТЕРФЕЙС", "key": KEY_F2},
]

const MOUSE_LABELS := {
	MOUSE_BUTTON_LEFT: "ЛКМ",
	MOUSE_BUTTON_RIGHT: "ПКМ",
	MOUSE_BUTTON_MIDDLE: "СКМ",
	MOUSE_BUTTON_WHEEL_UP: "КОЛЕСО ↑",
	MOUSE_BUTTON_WHEEL_DOWN: "КОЛЕСО ↓",
	MOUSE_BUTTON_XBUTTON1: "МЫШЬ 4",
	MOUSE_BUTTON_XBUTTON2: "МЫШЬ 5",
}

const KEY_LABELS := {
	KEY_SPACE: "ПРОБЕЛ",
	KEY_SHIFT: "SHIFT",
	KEY_CTRL: "CTRL",
	KEY_ALT: "ALT",
	KEY_ENTER: "ENTER",
	KEY_KP_ENTER: "ENTER",
	KEY_ESCAPE: "ESC",
	KEY_TAB: "TAB",
	KEY_BACKSPACE: "BACKSPACE",
	KEY_MINUS: "-",
	KEY_EQUAL: "=",
	KEY_BRACKETLEFT: "[",
	KEY_BRACKETRIGHT: "]",
	KEY_SEMICOLON: ";",
	KEY_APOSTROPHE: "'",
	KEY_COMMA: ",",
	KEY_PERIOD: ".",
	KEY_SLASH: "/",
	KEY_BACKSLASH: "\\",
	KEY_QUOTELEFT: "`",
}


static func action_cfg(id: String) -> Dictionary:
	for a in ACTIONS:
		if str(a["id"]) == id:
			return a
	return {}


static func default_binding(a: Dictionary) -> Dictionary:
	if a.has("mouse"):
		return {"t": "mouse", "b": int(a["mouse"])}
	return {"t": "key", "k": int(a["key"])}


static func default_bindings() -> Dictionary:
	var out: Dictionary = {}
	for a in ACTIONS:
		out[str(a["id"])] = default_binding(a)
	return out


## Кнопки геймпада, жёстко привязанные к действиям (в дополнение к клавише/мыши из профиля).
## Основное действие (RT), C-4 (LT), слоты (LB/RB/X) и прыжок/присед/бег дополнительно
## опрашиваются в player.gd; здесь — действия интерфейса и дубли для машин/меню.
const PAD_EVENTS := {
	"jump": [JOY_BUTTON_A],
	"vote_1": [JOY_BUTTON_DPAD_LEFT],
	"vote_2": [JOY_BUTTON_DPAD_RIGHT],
	"chat": [JOY_BUTTON_DPAD_UP],
	"hints": [JOY_BUTTON_BACK],
	"ad": [JOY_BUTTON_DPAD_DOWN],
	"sandbox_menu": [JOY_BUTTON_DPAD_UP],
	"noclip": [JOY_BUTTON_DPAD_DOWN],
	"moment": [JOY_BUTTON_RIGHT_STICK],
}


## В стандартных действиях Godot (ui_accept / ui_cancel) нет кнопок геймпада — добавляем:
## A / ✕ — подтвердить (ui_accept), B / ○ и BACK / VIEW — назад (ui_cancel).
static func ensure_ui_joy_events() -> void:
	for a in ["ui_accept", "ui_cancel"]:
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.5)
	var acc := InputEventJoypadButton.new()
	acc.button_index = JOY_BUTTON_A
	if not InputMap.action_has_event("ui_accept", acc):
		InputMap.action_add_event("ui_accept", acc)
	for bi in [JOY_BUTTON_B, JOY_BUTTON_BACK]:
		var can := InputEventJoypadButton.new()
		can.button_index = int(bi)
		if not InputMap.action_has_event("ui_cancel", can):
			InputMap.action_add_event("ui_cancel", can)


## Создаёт действия InputMap (если их ещё нет) и применяет переданные бинды.
static func apply_bindings(bindings: Dictionary = {}) -> void:
	ensure_ui_joy_events()
	for a in ACTIONS:
		var id := str(a["id"])
		if not InputMap.has_action(id):
			InputMap.add_action(id, 0.2)
		InputMap.action_erase_events(id)
		var b: Dictionary = bindings.get(id, {}) if bindings.get(id, null) is Dictionary else {}
		if not _valid_binding(b):
			b = default_binding(a)
		InputMap.action_add_event(id, event_from_binding(b))
		for alt in a.get("alt", []):
			var ev := InputEventKey.new()
			ev.physical_keycode = int(alt)
			ev.keycode = int(alt)
			InputMap.action_add_event(id, ev)
		for pad_btn in PAD_EVENTS.get(id, []):
			var je := InputEventJoypadButton.new()
			je.button_index = int(pad_btn)
			InputMap.action_add_event(id, je)


static func _valid_binding(b: Dictionary) -> bool:
	var t := str(b.get("t", ""))
	if t == "key":
		return int(b.get("k", 0)) > 0
	if t == "mouse":
		return int(b.get("b", 0)) > 0
	return false


static func event_from_binding(b: Dictionary) -> InputEvent:
	if str(b.get("t", "")) == "mouse":
		var mb := InputEventMouseButton.new()
		mb.button_index = clampi(int(b.get("b", MOUSE_BUTTON_LEFT)), 1, 9) as MouseButton
		return mb
	var ev := InputEventKey.new()
	ev.physical_keycode = int(b.get("k", KEY_W)) as Key
	ev.keycode = int(b.get("k", KEY_W)) as Key
	return ev


## Превращает нажатие клавиши/кнопки мыши в бинд; {} — если событие не подходит для привязки.
static func binding_from_event(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var k := event as InputEventKey
		var code := int(k.keycode)
		if code <= 0:
			code = int(k.physical_keycode)
		if code <= 0 or code == KEY_ESCAPE or code == KEY_F11:
			return {}
		return {"t": "key", "k": code}
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not mb.pressed:
			return {}
		var b := int(mb.button_index)
		if b == MOUSE_BUTTON_WHEEL_UP or b == MOUSE_BUTTON_WHEEL_DOWN:
			return {}
		return {"t": "mouse", "b": b}
	return {}


static func same_binding(a: Dictionary, b: Dictionary) -> bool:
	if not _valid_binding(a) or not _valid_binding(b):
		return false
	if str(a.get("t", "")) != str(b.get("t", "")):
		return false
	if str(a.get("t", "")) == "key":
		return int(a.get("k", 0)) == int(b.get("k", 0))
	return int(a.get("b", 0)) == int(b.get("b", 0))


static func binding_label(b: Dictionary) -> String:
	if not _valid_binding(b):
		return "—"
	if str(b.get("t", "")) == "mouse":
		var mb := int(b.get("b", 1))
		return str(MOUSE_LABELS.get(mb, "МЫШЬ %d" % mb))
	var k := int(b.get("k", 0))
	if KEY_LABELS.has(k):
		return str(KEY_LABELS[k])
	if k >= KEY_F1 and k <= KEY_F25:
		return "F%d" % (k - KEY_F1 + 1)
	var s := OS.get_keycode_string(k)
	if s == "":
		s = "KEY_%d" % k
	return s.to_upper()


static func label_for(action: String, bindings: Dictionary = {}) -> String:
	var b: Dictionary = bindings.get(action, {}) if bindings.get(action, null) is Dictionary else {}
	if not _valid_binding(b):
		var a := action_cfg(action)
		b = default_binding(a) if not a.is_empty() else {}
	return Loc.t(binding_label(b))


## Возвращает id другого действия с тем же биндом (конфликт) или "".
static func find_conflict(bindings: Dictionary, action: String, binding: Dictionary) -> String:
	for a in ACTIONS:
		var id := str(a["id"])
		if id == action:
			continue
		var b: Dictionary = bindings.get(id, {}) if bindings.get(id, null) is Dictionary else {}
		if same_binding(b, binding):
			return id
	return ""


static func action_group_label(id: String) -> String:
	return str(action_cfg(id).get("group", ""))


static func action_label(id: String) -> String:
	return str(action_cfg(id).get("label", id))


## Подсказка по умолчанию для геймпада.
const GAMEPAD_HINT := "ГЕЙМПАД: LS — движение · RS — обзор · RT — основное действие (удерживай для серии ударов) · LT — взорвать C-4 · A — прыжок · B — присед (нажатие-переключатель) · L3 — бег (нажатие-переключатель) · LB / RB / X — слоты инструментов · D-PAD ← → — голос в опросе · D-PAD ↑ — чат · D-PAD ↓ — реклама · Y — сесть в машину / выйти · VIEW / SHARE — подсказки · START — пауза. Песочница: D-PAD ↑ — мастерская, D-PAD ↓ — noclip, R3 — момент. Меню: D-PAD / LS — выбор, A — подтвердить, B — назад, R1 / L1 или RT / LT — вкладки."
