extends Node
## Сенсорное управление (Android/iOS): пиксельные чёрно-серые полупрозрачные кнопки в духе Minecraft
## Bedrock/PE, джойстик ходьбы слева, атака (иконка текущего инструмента), контекстное действие,
## прыжок, присед/бег (переключатели), выбор слотов тапом по HUD, края прямоугольника песочницы —
## переключение инструментов, отдельная раскладка для машины.
## Автозагрузка `Touch`. Включается на мобильных устройствах; для отладки на ПК: SB_TOUCH_UI=1 (0 — выкл).

const JOY_BASE_R := 90.0
const JOY_TRAVEL := 58.0
const JOY_ZONE_R := 144.0
const JOY_MARGIN_LEFT := 150.0
const JOY_MARGIN_BOTTOM := 154.0
const UTIL_X := 18.0
const UTIL_Y0 := 196.0
const UTIL_STEP := 66.0
const UTIL_SIZE := 64.0
const LOOK_SCALE := 1.35
const STYLE_OUTER := Color(0.012, 0.014, 0.02, 0.80)
const STYLE_BORDER := Color(0.56, 0.6, 0.68, 0.42)
const STYLE_FILL := Color(0.115, 0.13, 0.16, 0.58)
const STYLE_YELLOW := Color(1.0, 0.84, 0.32, 0.92)
## Подписи кнопок (пиксельный шрифт, по-русски — чтобы назначение читалось с первого взгляда).
const CAPTIONS := {
	"pause": "ПАУЗА", "chat": "ЧАТ", "ad": "РЕКЛАМА", "workshop": "ВЕРСТАК", "noclip": "NOCLIP",
	"moment": "МОМЕНТ", "exit_view": "ВЫХОД", "jump": "ПРЫЖОК", "crouch": "ПРИСЕД", "sprint": "БЕГ",
	"interact": "СЕСТЬ", "action": "ДЕЙСТВИЕ", "gas": "ГАЗ", "brake": "ТОРМОЗ",
	"handbrake": "РУЧНИК", "gear_up": "ВВЕРХ", "gear_down": "ВНИЗ", "lights": "ФАРЫ", "exit_car": "ВЫЙТИ",
}
const TOOL_NAMES_RU := {
	"hammer": "КУВАЛДА", "mallet": "МОЛОТОК", "drill": "ДРЕЛЬ", "jetpack": "ДЖЕТПАК", "c4": "C-4",
	"pistol": "ПИСТОЛЕТ", "rpg": "РПГ", "laser": "ЛАЗЕР", "chainsaw": "БЕНЗОПИЛА", "jack": "ДОМКРАТ",
	"thermite": "ТЕРМОРЕЗ", "physicsgun": "ФИЗ-ПУШКА", "portal": "ПОРТАЛ", "crowbar": "ЛОМ",
	"ak": "АК-47", "grenade": "ГРАНАТА", "molotov": "МОЛОТОВ", "jammer": "ГЛУШИЛКА",
}

var enabled := false
## Включён ли сенсорный режим (на мобильных — всегда; на ПК — по SB_TOUCH_UI=1).
var using_touch := false
## Оверлей сейчас на экране (идёт игра/обучение/осмотр момента, не открыт UI).
var active := false
## "none" | "walk" | "car" | "moment"
var scene := "none"

## Вектор движения с джойстика (x — вправо, y — назад, как у Input.get_vector).
var move_vec := Vector2.ZERO
## Переключатели (нажатие, а не удержание).
var crouch_on := false
var sprint_on := false
## Состояние машины с экранных кнопок.
var car_fwd := 0.0
var car_steer := 0.0
var car_handbrake := false

var _layer: CanvasLayer
var _canvas: TouchCanvas
var _main: Node
var _hud_id := 0
var _sb_id := 0
var _buttons: Array = []
var _touches: Dictionary = {}
var _pressed_ids: Dictionary = {}
var _joy_offset := Vector2.ZERO
var _joy_touch := -1
var _attack_held := false
var _jump_held := false
var _car_gas_down := false
var _car_brake_down := false
var _last_sig := ""
var _force_redraw := true
var _state_sig := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var env := OS.get_environment("SB_TOUCH_UI").strip_edges()
	if env == "1":
		enabled = true
	elif env == "0":
		enabled = false
	else:
		enabled = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	using_touch = enabled
	_layer = CanvasLayer.new()
	_layer.name = "TouchLayer"
	_layer.layer = 12
	add_child(_layer)
	_canvas = TouchCanvas.new()
	_canvas.name = "TouchCanvas"
	_canvas.host = self
	_layer.add_child(_canvas)
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.visible = false


func _process(_delta: float) -> void:
	if not enabled:
		_layer.visible = false
		return
	if _main == null or not is_instance_valid(_main):
		_main = get_tree().get_first_node_in_group("sb_main")
	if _main == null:
		_layer.visible = false
		if active:
			_go_inactive()
		return
	_sync_ui_modes()
	var new_scene := "none"
	if not get_tree().paused:
		var st: int = int(_main.get("state"))
		var pl = _main.get("player")
		if (st == 1 or st == 7) and pl != null and is_instance_valid(pl) and bool(pl.get("controls_enabled")) and not bool(pl.get("dead")) and not bool(_main.call("pad_ui_mode")):
			if st == 7:
				# В обучении и в осмотре записанного момента действуют свои правила (см. main.pad_ui_mode).
				if bool(_main.get("_moment_view")):
					new_scene = "moment"
				else:
					new_scene = "walk"
			elif pl.get("vehicle") != null:
				new_scene = "car"
			elif bool(_main.get("_moment_view")):
				new_scene = "moment"
			else:
				new_scene = "walk"
	if new_scene != scene:
		scene = new_scene
		_release_all_inputs()
		_force_redraw = true
	scene = new_scene
	if scene == "none":
		if active:
			_go_inactive()
		_layer.visible = false
		return
	active = true
	_layer.visible = true
	_refresh_buttons()


func _go_inactive() -> void:
	active = false
	scene = "none"
	_release_all_inputs()
	_buttons.clear()
	_last_sig = ""
	if _canvas != null:
		_canvas.queue_redraw()


# ====================================================================== ВВОД

func _input(event: InputEvent) -> void:
	if not enabled or not active:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_handle_down(t.index, t.position)
		else:
			_handle_up(t.index)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		_handle_drag(d.index, d.position, d.relative)
		get_viewport().set_input_as_handled()


func _handle_down(idx: int, pos: Vector2) -> void:
	if _touches.has(idx):
		return
	# 1) Кнопки.
	for b in _buttons:
		if not bool(b["visible"]):
			continue
		if (b["rect"] as Rect2).grow(3.0).has_point(pos):
			var id := str(b["id"])
			_touches[idx] = {"kind": "button", "id": id}
			_press(id)
			if OS.get_environment("SB_TOUCH_DEBUG") != "":
				print("TDBG down idx=%d pos=%s btn=%s vs=%s" % [idx, str(pos), id, str(_vs())])
			return
	# 2) Слоты инвентаря HUD или прямоугольник инструмента в песочнице.
	if _hit_hud(pos):
		_touches[idx] = {"kind": "ui"}
		if OS.get_environment("SB_TOUCH_DEBUG") != "":
			print("TDBG down idx=%d pos=%s hud vs=%s" % [idx, str(pos), str(_vs())])
		return
	# 3) Джойстик слева внизу.
	if pos.distance_to(_joy_center_now()) <= JOY_ZONE_R:
		_touches[idx] = {"kind": "joy"}
		_joy_touch = idx
		_update_joy(pos)
		if OS.get_environment("SB_TOUCH_DEBUG") != "":
			print("TDBG down idx=%d pos=%s joy=%s" % [idx, str(pos), str(_joy_center_now())])
		return
	# 4) Свайп по свободной части экрана — обзор.
	_touches[idx] = {"kind": "look"}
	if OS.get_environment("SB_TOUCH_DEBUG") != "":
		print("TDBG down idx=%d pos=%s look joy=%s vs=%s" % [idx, str(pos), str(_joy_center_now()), str(_vs())])


func _handle_drag(idx: int, pos: Vector2, rel: Vector2) -> void:
	if not _touches.has(idx):
		return
	var t: Dictionary = _touches[idx]
	match str(t.get("kind", "")):
		"joy":
			_update_joy(pos)
		"look":
			_do_look(rel)


func _handle_up(idx: int) -> void:
	if not _touches.has(idx):
		return
	var t: Dictionary = _touches[idx]
	_touches.erase(idx)
	var kind := str(t.get("kind", ""))
	if OS.get_environment("SB_TOUCH_DEBUG") != "":
		print("TDBG up idx=%d kind=%s id=%s" % [idx, kind, str(t.get("id", ""))])
	if kind == "button":
		_release(str(t.get("id", "")))
	elif kind == "joy":
		if _joy_touch == idx:
			_joy_touch = -1
		_joy_offset = Vector2.ZERO
		move_vec = Vector2.ZERO
		car_steer = 0.0
		_force_redraw = true


func _update_joy(pos: Vector2) -> void:
	var off := pos - _joy_center_now()
	if off.length() > JOY_TRAVEL:
		off = off.normalized() * JOY_TRAVEL
	_joy_offset = off
	var v := off / JOY_TRAVEL
	if v.length() < 0.12:
		v = Vector2.ZERO
	if scene == "car":
		car_steer = clampf(v.x, -1.0, 1.0)
	else:
		move_vec = v
	_force_redraw = true


func _do_look(rel: Vector2) -> void:
	var pl := _player()
	if pl != null and pl.has_method("touch_look"):
		pl.call("touch_look", rel * LOOK_SCALE)


func _press(id: String) -> void:
	_pressed_ids[id] = true
	_force_redraw = true
	if OS.get_environment("SB_TOUCH_DEBUG") != "":
		print("TDBG press id=%s scene=%s" % [id, scene])
	match id:
		"attack":
			_attack_held = true
			_touch_primary(true)
		"action":
			_touch_secondary()
		"jump":
			_jump_held = true
			Input.action_press("jump")
		"crouch":
			crouch_on = not crouch_on
			_sfx(1.12 if crouch_on else 0.94)
		"sprint":
			sprint_on = not sprint_on
			_sfx(1.16 if sprint_on else 0.94)
		"interact", "exit_car":
			_touch_interact()
		"pause":
			if _main != null and _main.has_method("touch_pause"):
				_main.call("touch_pause")
		"chat":
			_hud_call("toggle_chat")
		"ad":
			_hud_emit("ad_requested")
		"workshop":
			_sb_call("toggle_menu")
		"noclip":
			_sb_call("toggle_noclip")
		"moment":
			_sb_emit("moment_record_requested")
		"exit_view":
			_sb_emit("moment_exit_requested")
		"gas":
			_car_gas_down = true
			_recompute_car()
		"brake":
			_car_brake_down = true
			_recompute_car()
		"handbrake":
			car_handbrake = true
		"gear_up":
			_veh_call("touch_shift_up")
		"gear_down":
			_veh_call("touch_shift_down")
		"lights":
			_veh_call("touch_toggle_lights")


func _release(id: String) -> void:
	_pressed_ids.erase(id)
	_force_redraw = true
	if OS.get_environment("SB_TOUCH_DEBUG") != "":
		print("TDBG release id=%s" % id)
	match id:
		"attack":
			if _attack_held:
				_attack_held = false
				_touch_primary(false)
		"jump":
			if _jump_held:
				_jump_held = false
				Input.action_release("jump")
		"gas":
			_car_gas_down = false
			_recompute_car()
		"brake":
			_car_brake_down = false
			_recompute_car()
		"handbrake":
			car_handbrake = false


func _recompute_car() -> void:
	car_fwd = (1.0 if _car_gas_down else 0.0) - (1.0 if _car_brake_down else 0.0)


func _release_all_inputs() -> void:
	_touches.clear()
	_pressed_ids.clear()
	if _attack_held:
		_attack_held = false
		_touch_primary(false)
	if _jump_held:
		_jump_held = false
		Input.action_release("jump")
	_car_gas_down = false
	_car_brake_down = false
	car_fwd = 0.0
	car_steer = 0.0
	car_handbrake = false
	move_vec = Vector2.ZERO
	_joy_offset = Vector2.ZERO
	_joy_touch = -1
	_force_redraw = true


## Сброс переключателей (вызывается при возрождении/новом раунде).
func reset_state() -> void:
	crouch_on = false
	sprint_on = false
	_release_all_inputs()


# ====================================================================== ВЫБОР СЛОТОВ И ПЕСОЧНИЦА

func _hit_hud(pos: Vector2) -> bool:
	var pl := _player()
	if pl == null or _main == null:
		return false
	if scene == "car" or scene == "moment":
		return false
	var tv = pl.get("tool_view")
	if tv == null:
		return false
	if bool(_main.get("_sandbox_mode")):
		var sb = _main.get("sandbox_ui")
		if sb != null and is_instance_valid(sb) and bool(sb.get("_active")):
			var btn = sb.get("_inventory_btn")
			if btn is Control and (btn as Control).is_visible_in_tree():
				var r: Rect2 = (btn as Control).get_global_rect()
				if r.grow(4.0).has_point(pos):
					var edge := clampf(r.size.x * 0.3, 36.0, 70.0)
					if pos.x >= r.end.x - edge:
						tv.call("cycle_slot", 1)
						_sfx(1.12)
					elif pos.x <= r.position.x + edge:
						tv.call("cycle_slot", -1)
						_sfx(0.94)
					elif sb.has_method("toggle_menu"):
						sb.call("toggle_menu")
					return true
		return false
	var hud = _main.get("hud")
	if hud != null and is_instance_valid(hud) and bool(hud.get("visible")):
		# Голосование чата: касание строки варианта отдаёт голос (вес ×3).
		var stream = _main.get("stream")
		if stream != null and is_instance_valid(stream) and bool(stream.get("vote_active")) and int(stream.get("vote_player_choice")) == -1:
			var vrows = hud.get("_vote_opt_rows")
			var vpanel = hud.get("_vote_panel")
			if vrows != null and vpanel != null and (vpanel as Control).is_visible_in_tree():
				for i in vrows.size():
					var row = vrows[i]
					if row is Control and (row as Control).is_visible_in_tree():
						var xf: Transform2D = (row as Control).get_global_transform()
						var rr: Rect2 = xf * Rect2(Vector2.ZERO, (row as Control).size)
						if rr.grow(4.0).has_point(pos):
							stream.call("cast_vote", i)
							return true
		var slots = hud.get("_slots")
		if slots != null:
			for i in slots.size():
				var s = slots[i]
				if s is Control and (s as Control).is_visible_in_tree():
					if (s as Control).get_global_rect().grow(3.0).has_point(pos):
						tv.call("select_slot", i)
						_sfx(1.06)
						return true
	return false


# ====================================================================== РАСКЛАДКА

func _mk(id: String, rect: Rect2, icon: String, visible_flag: bool = true, active_flag: bool = false, tool: String = "") -> Dictionary:
	return {"id": id, "rect": rect, "icon": icon, "visible": visible_flag, "active": active_flag, "tool": tool}


func _build_buttons(vs: Vector2) -> Array:
	var out: Array = []
	if _main == null:
		return out
	var W := vs.x
	var H := vs.y
	var pl := _player()
	var sandbox: bool = bool(_main.get("_sandbox_mode"))
	var st: int = int(_main.get("state"))
	var in_tutorial: bool = st == 7 and scene == "walk"
	# Сервисные кнопки — узкий столбик у левого края, ниже верхней панели и выше джойстика.
	if not in_tutorial:
		var util: Array = []
		var uy := UTIL_Y0
		if scene == "walk" and sandbox:
			# Песочница: пауза — в самом верхнем левом углу (над полосой HP), остальные кнопки — столбиком под HP.
			out.append(_mk("pause", Rect2(20.0, 14.0, UTIL_SIZE, UTIL_SIZE), "pause", true, false))
			uy = 140.0
			util = ["workshop", "noclip", "moment"]
		elif scene == "walk":
			util = ["pause", "chat", "ad"]
		elif scene == "car":
			util = ["pause"]
		elif scene == "moment":
			util = ["exit_view", "pause"]
		var icons := {"pause": "pause", "chat": "chat", "ad": "ad", "workshop": "workshop", "noclip": "noclip", "moment": "moment", "exit_view": "exit"}
		for uid in util:
			var act := false
			if str(uid) == "noclip" and pl != null:
				act = bool(pl.get("noclip"))
			out.append(_mk(str(uid), Rect2(UTIL_X, uy, UTIL_SIZE, UTIL_SIZE), str(icons.get(uid, "pause")), true, act))
			uy += UTIL_STEP
	if scene == "walk":
		var tv = pl.get("tool_view") if pl != null else null
		var tool := _current_tool_id(tv)
		# Атака (ЛКМ) — самая большая кнопка, приподнята и сдвинута левее — ровно над кнопкой «Прыжок»;
		# под ней ряд из трёх малых кнопок (бег, прыжок, присед). Иконка атаки — текущий инструмент.
		out.append(_mk("attack", Rect2(W - 97.0 - 148.0, H - 134.0 - 148.0, 148.0, 148.0), "", true, false, tool))
		# Действие (ПКМ) — выше и чуть правее атаки, только если у инструмента есть действие.
		var act2 := _action_info(pl, _main.get("world"))
		out.append(_mk("action", Rect2(W - 76.0 - 90.0, H - 294.0 - 90.0, 90.0, 90.0), str(act2["id"]), bool(act2["ok"]), false))
		# Ряд под атакой (снизу вправо, выровнен по правому краю атаки): бег · прыжок · присед.
		out.append(_mk("sprint", Rect2(W - 226.0 - 86.0, H - 34.0 - 86.0, 86.0, 86.0), "sprint", true, sprint_on))
		out.append(_mk("jump", Rect2(W - 128.0 - 86.0, H - 34.0 - 86.0, 86.0, 86.0), "jump", true, false))
		out.append(_mk("crouch", Rect2(W - 30.0 - 86.0, H - 34.0 - 86.0, 86.0, 86.0), "crouch", true, crouch_on))
		var can_i: bool = pl != null and pl.has_method("touch_can_interact") and bool(pl.call("touch_can_interact"))
		out.append(_mk("interact", Rect2(W - 264.0 - 86.0, H - 136.0 - 86.0, 86.0, 86.0), "interact", can_i and not in_tutorial, false))
	elif scene == "car":
		# Отдельная раскладка машины: газ, тормоз/назад, ручник, передачи, фары, выход.
		out.append(_mk("gas", Rect2(W - 28.0 - 118.0, H - 34.0 - 118.0, 118.0, 118.0), "gas", true, _car_gas_down))
		out.append(_mk("brake", Rect2(W - 160.0 - 104.0, H - 34.0 - 104.0, 104.0, 104.0), "brake", true, _car_brake_down))
		out.append(_mk("handbrake", Rect2(W - 30.0 - 80.0, H - 166.0 - 80.0, 80.0, 80.0), "handbrake", true, car_handbrake))
		out.append(_mk("gear_up", Rect2(W - 118.0 - 72.0, H - 166.0 - 72.0, 72.0, 72.0), "gear_up", true, false))
		out.append(_mk("gear_down", Rect2(W - 118.0 - 72.0, H - 248.0 - 72.0, 72.0, 72.0), "gear_down", true, false))
		out.append(_mk("lights", Rect2(W - 206.0 - 76.0, H - 166.0 - 76.0, 76.0, 76.0), "lights", true, false))
		out.append(_mk("exit_car", Rect2(W - 206.0 - 76.0, H - 248.0 - 76.0, 76.0, 76.0), "exit", true, false))
	elif scene == "moment":
		out.append(_mk("sprint", Rect2(W - 226.0 - 86.0, H - 34.0 - 86.0, 86.0, 86.0), "sprint", true, sprint_on))
		out.append(_mk("jump", Rect2(W - 128.0 - 86.0, H - 34.0 - 86.0, 86.0, 86.0), "jump", true, false))
		out.append(_mk("crouch", Rect2(W - 30.0 - 86.0, H - 34.0 - 86.0, 86.0, 86.0), "crouch", true, crouch_on))
	return out


func _refresh_buttons() -> void:
	var vs := _vs()
	_buttons = _build_buttons(vs)
	var sig := "%s|%s|%s|%s|%s|%s|%s" % [str(vs), scene, str(_joy_offset), str(crouch_on), str(sprint_on), str(car_fwd), str(car_handbrake)]
	for b in _buttons:
		sig += "|%s,%s,%s,%s,%s" % [str(b["id"]), str(b["visible"]), str(b["icon"]), str(b["active"]), str(_pressed_ids.has(str(b["id"])))]
	if sig != _last_sig or _force_redraw:
		_last_sig = sig
		_force_redraw = false
		_canvas.queue_redraw()


func _current_tool_id(tv) -> String:
	if tv == null:
		return "hammer"
	var t := str(tv.get("current_tool"))
	if t != "":
		return t
	var ts: int = int(tv.call("get_target_slot"))
	var tools = tv.get("tools")
	if tools != null and ts >= 0 and ts < tools.size():
		return str(tools[ts])
	return "hammer"


## Есть ли у текущего инструмента действие (ПКМ) и с какой иконкой.
func _action_info(pl, w) -> Dictionary:
	if pl == null:
		return {"ok": false, "id": ""}
	var tv = pl.get("tool_view")
	if tv == null:
		return {"ok": false, "id": ""}
	match _current_tool_id(tv):
		"c4":
			if w != null and is_instance_valid(w) and int(w.call("get_c4_count")) > 0:
				return {"ok": true, "id": "explosion"}
		"portal":
			return {"ok": true, "id": "portal"}
		"physicsgun":
			if pl.get("_phys_body") != null:
				return {"ok": true, "id": "unfreeze" if bool(pl.get("_phys_frozen")) else "freeze"}
	return {"ok": false, "id": ""}


## Публичные геттеры для автотестов и отладки.
func button_rect(id: String) -> Rect2:
	for b in _buttons:
		if str(b["id"]) == id:
			return b["rect"]
	return Rect2()


func button_visible(id: String) -> bool:
	for b in _buttons:
		if str(b["id"]) == id:
			return bool(b["visible"])
	return false


func button_icon(id: String) -> String:
	for b in _buttons:
		if str(b["id"]) == id:
			return str(b["icon"])
	return ""


func button_tool(id: String) -> String:
	for b in _buttons:
		if str(b["id"]) == id:
			return str(b["tool"])
	return ""


func joy_center() -> Vector2:
	return _joy_center_now()


func _joy_center_now() -> Vector2:
	var vs := _vs()
	return Vector2(JOY_MARGIN_LEFT, maxf(320.0, vs.y - JOY_MARGIN_BOTTOM))


func _vs() -> Vector2:
	var s := Vector2.ZERO
	if _canvas != null:
		s = _canvas.size
	if s.x < 10.0 or s.y < 10.0:
		s = get_viewport().get_visible_rect().size
	if s.x < 10.0 or s.y < 10.0:
		s = Vector2(1280.0, 720.0)
	return s


# ====================================================================== ХЕЛПЕРЫ

func _player() -> PlayerController:
	if _main == null or not is_instance_valid(_main):
		return null
	var pl = _main.get("player")
	if pl != null and is_instance_valid(pl):
		return pl as PlayerController
	return null


func _sync_ui_modes() -> void:
	var hud = _main.get("hud")
	if hud != null and is_instance_valid(hud):
		if hud.get_instance_id() != _hud_id:
			_hud_id = hud.get_instance_id()
			if hud.has_method("set_touch_mode"):
				hud.call("set_touch_mode", true)
	var sb = _main.get("sandbox_ui")
	if sb != null and is_instance_valid(sb):
		if sb.get_instance_id() != _sb_id:
			_sb_id = sb.get_instance_id()
			if sb.has_method("set_touch_mode"):
				sb.call("set_touch_mode", true)


func _touch_primary(down: bool) -> void:
	var pl := _player()
	if pl != null and pl.has_method("touch_primary"):
		pl.call("touch_primary", down)


func _touch_secondary() -> void:
	var pl := _player()
	if pl != null and pl.has_method("touch_secondary"):
		pl.call("touch_secondary")


func _touch_interact() -> void:
	var pl := _player()
	if pl != null and pl.has_method("touch_interact"):
		pl.call("touch_interact")


func _hud_call(method: String) -> void:
	if _main == null:
		return
	var hud = _main.get("hud")
	if hud != null and is_instance_valid(hud) and hud.has_method(method):
		hud.call(method)


func _hud_emit(sig_name: String) -> void:
	if _main == null:
		return
	var hud = _main.get("hud")
	if hud != null and is_instance_valid(hud) and hud.has_signal(sig_name):
		hud.emit_signal(sig_name)


func _sb_call(method: String) -> void:
	if _main == null:
		return
	var sb = _main.get("sandbox_ui")
	if sb != null and is_instance_valid(sb) and sb.has_method(method):
		sb.call(method)


func _sb_emit(sig_name: String) -> void:
	if _main == null:
		return
	var sb = _main.get("sandbox_ui")
	if sb != null and is_instance_valid(sb) and sb.has_signal(sig_name):
		sb.emit_signal(sig_name)


func _veh_call(method: String) -> void:
	var pl := _player()
	if pl == null:
		return
	var veh = pl.get("vehicle")
	if veh != null and is_instance_valid(veh) and veh.has_method(method):
		veh.call(method)


func _sfx(pitch: float) -> void:
	if Sfx != null and Sfx.has_method("play"):
		Sfx.play("ui_click", -10.0, pitch, 0.02, 0.035)


# ====================================================================== ОТРИСОВКА

func draw_touch(c: CanvasItem) -> void:
	if not active or _main == null:
		return
	var vs := _vs()
	_draw_joystick(c, Vector2(JOY_MARGIN_LEFT, vs.y - JOY_MARGIN_BOTTOM))
	if scene == "walk" and bool(_main.get("_sandbox_mode")):
		_draw_sandbox_edges(c)
	for b in _buttons:
		if bool(b["visible"]):
			_draw_button(c, b)


func _pixel_plate(c: CanvasItem, r: Rect2, col: Color, cut: float) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	if cut <= 0.0 or r.size.x < cut * 2.0 + 2.0 or r.size.y < cut * 2.0 + 2.0:
		c.draw_rect(r, col, true)
		return
	c.draw_rect(Rect2(r.position.x + cut, r.position.y, r.size.x - cut * 2.0, r.size.y), col, true)
	c.draw_rect(Rect2(r.position.x, r.position.y + cut, r.size.x, r.size.y - cut * 2.0), col, true)


func _caption_for(id: String, tool: String) -> String:
	if id == "attack":
		return str(TOOL_NAMES_RU.get(tool, tool.to_upper()))
	return str(CAPTIONS.get(id, ""))


func _draw_button(c: CanvasItem, b: Dictionary) -> void:
	var r: Rect2 = b["rect"]
	var id: String = str(b["id"])
	var pressed: bool = _pressed_ids.has(id)
	var active_flag: bool = bool(b["active"])
	var icon: String = str(b["icon"])
	var tool: String = str(b["tool"])
	var cap := _caption_for(id, tool)
	var has_cap: bool = cap != ""
	var s := minf(r.size.x, r.size.y)
	var cut := clampf(roundf(s * 0.085), 5.0, 9.0)
	# Пиксельная рамка со срезанными углами: чёрная окантовка -> серый/жёлтый кант -> полупрозрачная тёмно-серая заливка.
	_pixel_plate(c, r, Color(0.012, 0.014, 0.02, 0.68), cut + 3.0)
	var border_col := Color(0.98, 0.82, 0.32, 0.86) if active_flag else Color(0.58, 0.62, 0.70, 0.50)
	_pixel_plate(c, r.grow(-2.5), border_col, cut + 1.0)
	var fill := Color(0.095, 0.105, 0.13, 0.46)
	if pressed:
		fill = Color(0.05, 0.055, 0.07, 0.60)
	if active_flag:
		fill = Color(0.19, 0.17, 0.115, 0.54) if not pressed else Color(0.11, 0.10, 0.075, 0.64)
	_pixel_plate(c, r.grow(-5.0), fill, cut - 1.0)
	# Аккуратная пиксельная фаска: светлая кромка сверху-слева, тень снизу-справа (по прямым участкам между срезами).
	var hi := Color(0.88, 0.92, 0.99, 0.26)
	var lo := Color(0.0, 0.0, 0.0, 0.30)
	var i := r.grow(-3.0)
	var h := 2.0
	if not pressed:
		c.draw_rect(Rect2(i.position.x + cut, i.position.y, i.size.x - cut * 2.0, h), hi, true)
		c.draw_rect(Rect2(i.position.x, i.position.y + cut, h, i.size.y - cut * 2.0), hi, true)
	c.draw_rect(Rect2(i.position.x + cut, i.end.y - h, i.size.x - cut * 2.0, h), lo, true)
	c.draw_rect(Rect2(i.end.x - h, i.position.y + cut, h, i.size.y - cut * 2.0), lo, true)
	# Тонкий тёмный кант внутри заливки для чёткости.
	var j := r.grow(-6.0)
	c.draw_rect(Rect2(j.position.x + cut, j.position.y, j.size.x - cut * 2.0, 1.0), Color(0.0, 0.0, 0.0, 0.16), true)
	c.draw_rect(Rect2(j.position.x + cut, j.end.y - 1.0, j.size.x - cut * 2.0, 1.0), Color(0.0, 0.0, 0.0, 0.16), true)
	if active_flag:
		# Жёлтый пиксельный индикатор включённого переключателя.
		var bx := roundf(r.position.x + r.size.x * 0.5)
		c.draw_rect(Rect2(bx - 12.0, r.position.y + 6.0, 24.0, 3.0), Color(1.0, 0.86, 0.36, 0.95), true)
	# Подпись: пиксельный шрифт, центрируется и при необходимости чуть уменьшается.
	var cap_fs := 8
	if has_cap:
		var max_w := r.size.x - 12.0
		while cap_fs > 6 and float(cap.length()) * float(cap_fs) > max_w:
			cap_fs -= 1
	# Иконка: область над подписью, по центру; тёмная тень для контраста.
	var icon_top := r.position.y + 8.0 + (2.0 if active_flag else 0.0)
	var icon_bottom := (r.end.y - float(cap_fs) - 10.0) if has_cap else (r.end.y - 8.0)
	var ic_center := Vector2(r.position.x + r.size.x * 0.5, (icon_top + icon_bottom) * 0.5)
	if pressed:
		ic_center += Vector2(1.5, 1.5)
	var ic := Color(0.9, 0.925, 0.97, 0.72 if pressed else 0.96)
	if active_flag:
		ic = Color(1.0, 0.94, 0.78, 0.98)
	if tool != "":
		var avail := minf(r.size.x - 20.0, maxf(24.0, icon_bottom - icon_top))
		var sc := minf(avail / 72.0, 1.25)
		var origin := Vector2(roundf(ic_center.x - 36.0 * sc), roundf(ic_center.y - 36.0 * sc))
		PixelIcons.draw_tool(c, tool, origin, sc, ic.a)
	elif icon != "":
		var avail2 := minf(r.size.x - 20.0, maxf(24.0, icon_bottom - icon_top))
		var px := clampf(floorf(avail2 / 12.0), 2.0, 8.0)
		var org := Vector2(roundf(ic_center.x - 6.0 * px), roundf(ic_center.y - 6.0 * px))
		TouchIcons.draw(c, icon, org + Vector2(roundf(px * 0.3), roundf(px * 0.3)), px, Color(0.0, 0.0, 0.0, 0.38))
		TouchIcons.draw(c, icon, org, px, ic)
	if has_cap:
		var fnt: Font = UITheme.font()
		var tw := fnt.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, cap_fs).x
		var tx := roundf(r.position.x + (r.size.x - tw) * 0.5)
		var ty := roundf(r.end.y - 7.0)
		var cc := Color(1.0, 0.92, 0.70, 0.96) if active_flag else Color(0.88, 0.91, 0.96, 0.94 if not pressed else 0.70)
		c.draw_string(fnt, Vector2(tx + 1.0, ty + 1.0), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, cap_fs, Color(0.0, 0.0, 0.0, 0.72))
		c.draw_string(fnt, Vector2(tx, ty), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, cap_fs, cc)


func _px_circle(c: CanvasItem, center: Vector2, radius: float, step: float, col: Color) -> void:
	var cx := roundf(center.x)
	var cy := roundf(center.y)
	var y := -radius
	while y < radius - 0.01:
		var yy := y + step * 0.5
		var half := sqrt(maxf(0.0, radius * radius - yy * yy))
		var x0 := -floorf(half / step) * step
		var w := ceilf(half / step) * step * 2.0
		if w > 0.0:
			c.draw_rect(Rect2(cx + x0, cy + roundf(y), w, step + 0.25), col, true)
		y += step


func _px_chevron(c: CanvasItem, pos: Vector2, dir: int, col: Color, rows: int = 5, unit: float = 4.0) -> void:
	var span := (float(rows) - 1.0) * 0.5
	var w := unit * 2.2
	for i in rows:
		var k := absf(float(i) - span)
		var adv := (span - k) * unit
		var x := pos.x + (adv if dir > 0 else -adv - w)
		var y := pos.y - span * unit + float(i) * unit
		c.draw_rect(Rect2(roundf(x), roundf(y), w, unit + 0.35), col, true)


func _draw_joystick(c: CanvasItem, center: Vector2) -> void:
	# Пиксельный круглый джойстик: тёмная окантовка, полупрозрачный серый корпус, ручка.
	_px_circle(c, center, JOY_BASE_R + 8.0, 6.0, Color(0.012, 0.014, 0.02, 0.52))
	_px_circle(c, center, JOY_BASE_R + 2.0, 6.0, Color(0.52, 0.55, 0.62, 0.26))
	_px_circle(c, center, JOY_BASE_R - 4.0, 6.0, Color(0.075, 0.085, 0.11, 0.36))
	var mark := Color(0.82, 0.85, 0.9, 0.42)
	if scene == "car":
		_px_chevron(c, Vector2(center.x - 44.0, center.y), -1, mark)
		_px_chevron(c, Vector2(center.x + 44.0, center.y), 1, mark)
	else:
		for d in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
			var p: Vector2 = center + d * (JOY_BASE_R - 22.0)
			c.draw_rect(Rect2(roundf(p.x) - 3.0, roundf(p.y) - 3.0, 6.0, 6.0), mark, true)
	var kc := center + _joy_offset
	_px_circle(c, kc, 42.0, 5.0, Color(0.012, 0.014, 0.02, 0.58))
	_px_circle(c, kc, 38.0, 5.0, Color(0.44, 0.47, 0.54, 0.56))
	_px_circle(c, kc, 30.0, 5.0, Color(0.60, 0.63, 0.70, 0.38))
	c.draw_rect(Rect2(roundf(kc.x) - 16.0, roundf(kc.y) - 16.0, 10.0, 10.0), Color(0.92, 0.94, 0.98, 0.34), true)


func _draw_sandbox_edges(c: CanvasItem) -> void:
	var sb = _main.get("sandbox_ui")
	if sb == null or not is_instance_valid(sb) or not bool(sb.get("_active")):
		return
	var btn = sb.get("_inventory_btn")
	if not (btn is Control) or not (btn as Control).is_visible_in_tree():
		return
	var r: Rect2 = (btn as Control).get_global_rect()
	var cy := r.position.y + r.size.y * 0.5
	var col := Color(0.86, 0.89, 0.95, 0.66)
	# Пиксельные стрелки-подсказки у краёв прямоугольника: слева — предыдущий, справа — следующий инструмент.
	_px_chevron(c, Vector2(r.position.x - 6.0, cy), -1, col)
	_px_chevron(c, Vector2(r.end.x + 6.0, cy), 1, col)
