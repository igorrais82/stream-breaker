class_name PlayerController
extends CharacterBody3D
## Контроллер игрока от первого лица: движение, присед, бусты, ступеньки, инструменты (кувалда/дрель/джетпак/C-4),
## здоровье, урон от падений/взрывов/огня и смерть с ragdoll + камерой от третьего лица.

const BASE_SPEED := 4.9
const SPRINT_MULT := 1.3
const JUMP_VELOCITY := 6.2
const GRAVITY := 18.0
const EYE_HEIGHT := 1.62
const CROUCH_EYE_HEIGHT := 1.02
const STAND_HEIGHT := 1.75
const CROUCH_HEIGHT := 1.15
const CROUCH_SPEED_MULT := 0.55
const MOUSE_SENS := 0.0023
const HAMMER_REACH := 3.2
const MALLET_REACH := 2.8
const DRILL_REACH := 2.85
const C4_REACH := 3.4
const PISTOL_REACH := 32.0
const LASER_REACH := 14.0
const CHAINSAW_REACH := 3.0
const JACK_REACH := 3.0
const THERMITE_REACH := 4.6
const MALLET_RADIUS := 0.27
const PISTOL_RADIUS := 0.14
const LASER_RADIUS := 0.12
const CHAINSAW_RADIUS := 0.24
const JACK_RADIUS := 0.62
const THERMITE_RADIUS := 0.4
const RPG_RADIUS := 2.35
const RPG_POWER := 8.5
const MAX_STEP := 0.56
const BASE_FOV := 78.0
const MAX_HEALTH := 100.0
const FALL_SAFE_SPEED := 10.0
const FALL_DMG_PER_SPEED := 9.0
const CROWBAR_REACH := 2.9
const AK_REACH := 40.0
const PHYSGUN_REACH := 14.0
const PHYSGUN_HOLD_DIST := 2.6
const PORTAL_REACH := 38.0
const JAMMER_COOLDOWN := 180.0
const JET_UP_SPEED := 7.2
const JET_DOWN_SPEED := -3.2
const JET_LIFT_ACCEL := 34.0
const JET_DESCEND_ACCEL := 20.0

var controls_enabled := false
var camera: Camera3D
var head: Node3D
var tool_view: ToolView
var spawn_pos := Vector3.ZERO
var spawn_yaw := 0.0
var yaw := 0.0
var pitch := 0.0

# Параметры выбранного стримера и прокачки инструментов (задаются из профиля через apply_loadout).
var streamer_id := "hero"
var speed_mult := 1.0
var jump_mult := 1.0
var destruction_mult := 1.0
# Множитель взрывчатки (C-4 и РПГ): у Инженера 0.75, у остальных 1.0.
var explosive_mult := 1.0
var tool_levels: Dictionary = {}
# Скины инструментов: {tool_id: skin_id}; особая механика легендарных скинов.
var tool_skins: Dictionary = {}
var _legend_mech: Dictionary = {}
var _legend_hits: Dictionary = {}
var _legend_fire_cd := 0.0
# Песочница: свободный полёт сквозь стены (Noclip) и режим «только камера» для просмотра записанного момента.
var noclip := false
var camera_only := false
const NOCLIP_SPEED := 9.0
const NOCLIP_FAST_SPEED := 18.0
# Настройки управления/камеры из профиля (применяются через apply_settings).
var mouse_sens := MOUSE_SENS
var base_fov := BASE_FOV
var invert_y := false
var shake_enabled := true
var head_bob_enabled := true
var gamepad_sens := 1.0
const GAMEPAD_LOOK_SPEED := 2.7
# Состояние кнопок/триггеров геймпада для фронтов нажатий.
var _pad_prev: Dictionary = {}
## Геймпад: L3 — бег переключателем (нажал/отпустил), B/○ — присед переключателем.
var _pad_sprint_on := false
var _pad_crouch_on := false
var _pad_l3_prev := false
var _pad_b_prev := false
## Опрос реального геймпада (стики/триггеры/кнопки). Автотесты выключают его, чтобы случайный дрейф
## или нажатия подключённого контроллера не уводили игрока во время оконных прогонов.
var poll_gamepad := true
## Автотест: не реагировать на реальные события мыши/клавиатуры (смотрящего/игрока в фокусе окна).
var lock_real_input := false

# Здоровье и смерть
var max_health := MAX_HEALTH
var health := MAX_HEALTH
var dead := false
var _time_since_damage := 0.0
var _fire_dmg_accum := 0.0
# --- Новые инструменты: физ-пушка, портальная пушка, глушилка
var _phys_body: RigidBody3D = null
var _phys_car: CarVehicle = null        # машина, удерживаемая физ-пушкой (CharacterBody3D, не RigidBody)
var _phys_dist := PHYSGUN_HOLD_DIST
var _phys_orig_gravity := 1.0
var _phys_frozen := false
var _phys_grab_cd := 0.0
var _phys_plane_valid := false          # предмет удерживается на борту летящего самолёта
var _phys_plane_prev := Transform3D.IDENTITY
var _jammer_cd := 0.0
var _portal_pos: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _portal_nrm: Array[Vector3] = [Vector3.UP, Vector3.UP]
var _portal_ok: Array[bool] = [false, false]
var _portal_nodes: Array = [null, null]
var _portal_cd := 0.0
var _last_hit_dir := Vector3.ZERO
var _ragdoll: PlayerRagdoll
var _death_cam: Camera3D
var _death_back := Vector3(0, 0, 1)
var _death_right := Vector3(1, 0, 0)
var _death_look := Vector3.ZERO
var _death_elapsed := 0.0
var _death_kind := ""

# Присед
var _crouching := false
var _crouch_t := 0.0
var _shape: CapsuleShape3D
var _col: CollisionShape3D

# Джетпак
var _jet_thrusting := false
var _jet_descending := false

var _shake := 0.0
var _recoil := 0.0
var _bob_t := 0.0
var _last_step_phase := 0
var _land_dip := 0.0
var _land_vel := 0.0
var _step_dip := 0.0
var _step_cd := 0.0
# Внешняя тяга (поток воздуха при разгерметизации салона): задаётся миром каждый физический кадр.
var external_pull := Vector3.ZERO
var _suck_through_active := false
# Текущая машина, в которой сидит игрок (null — пешком).
var vehicle: CarVehicle = null


func set_external_pull(v: Vector3) -> void:
	external_pull = v


## Срыв в пробоину: на время затягивания в дыру отключаем коллизию и гравитацию — игрок не застревает
## в краях отверстия, а после выброса наружу (active=false) снова падает по обычной физике.
func set_suck_through(active: bool) -> void:
	if active == _suck_through_active:
		return
	_suck_through_active = active
	collision_mask = 0 if active else 3
	external_pull = Vector3.ZERO
	if active:
		velocity = Vector3.ZERO
var _zone_puddle := false
var _zone_ice := false
var _speed_boost_time := 0.0
var _speed_boost_mult := 1.4
var _was_on_floor := true
var _jump_was_pressed := false
var _respawn_lock := 0.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = 4
	collision_mask = 3
	floor_max_angle = deg_to_rad(48.0)
	floor_snap_length = 0.35
	floor_stop_on_slope = true
	max_slides = 6
	wall_min_slide_angle = deg_to_rad(12.0)
	_shape = CapsuleShape3D.new()
	_shape.radius = 0.33
	_shape.height = STAND_HEIGHT
	_col = CollisionShape3D.new()
	_col.shape = _shape
	_col.position = Vector3(0, STAND_HEIGHT * 0.5, 0)
	add_child(_col)
	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, EYE_HEIGHT, 0)
	add_child(head)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = base_fov
	camera.near = 0.035
	camera.far = 400.0
	camera.current = false
	head.add_child(camera)
	tool_view = ToolView.new()
	tool_view.name = "ToolView"
	camera.add_child(tool_view)
	# Мягкая лампа только для инструмента в руках (слой 3 = бит 4): не засвечивает мир,
	# но вытаскивает тёмные воксельные модели из ночного фона.
	var tool_light := OmniLight3D.new()
	tool_light.name = "ToolRimLight"
	tool_light.light_color = Color(0.82, 0.9, 1.0)
	tool_light.light_energy = 1.15
	tool_light.light_cull_mask = 4
	tool_light.omni_range = 2.6
	tool_light.omni_attenuation = 1.3
	tool_light.shadow_enabled = false
	tool_light.position = Vector3(0.32, -0.12, 0.18)
	camera.add_child(tool_light)
	# Тело игрока исключается из коллизии инструмента (инструмент сталкивается только с миром).
	tool_view.set_collision_exclude([get_rid()])
	tool_view.action_triggered.connect(_on_tool_triggered)
	tool_view.action_tick.connect(_on_tool_tick)
	Events.camera_shake.connect(_on_camera_shake)
	Events.damage_player.connect(_on_damage_player)


func _get_world() -> GameWorld:
	var p := get_parent()
	if p == null:
		return null
	return p.get_node_or_null("GameWorld") as GameWorld


## Применяет лоадаут, выбранного стримера и уровни прокачки инструментов.
func apply_loadout(loadout: Array, streamer: Dictionary = {}, p_levels: Dictionary = {}) -> void:
	streamer_id = str(streamer.get("id", "hero"))
	speed_mult = float(streamer.get("speed_mult", 1.0))
	jump_mult = float(streamer.get("jump_mult", 1.0))
	destruction_mult = float(streamer.get("destruction_mult", 1.0))
	explosive_mult = float(streamer.get("explosive_mult", 1.0))
	tool_levels = p_levels.duplicate(true)
	if tool_view != null:
		tool_view.set_tools(loadout, true)
	var w := _get_world()
	if w != null:
		w.c4_radius_mult = tool_power("c4", 0.12) * explosive_mult
		w.c4_power_mult = (1.0 + 0.1 * float(tool_level("c4") - 1)) * explosive_mult
	_apply_legend_world()


## Надевает скины инструментов: {tool_id: skin_id}. Легендарные скины включают особую механику инструмента.
func apply_skins(d: Dictionary) -> void:
	tool_skins = {}
	_legend_mech = {}
	for k in d.keys():
		var tid := str(k)
		var sid := str(d[k])
		if not ToolSkins.is_valid(sid) or str(ToolSkins.skin(sid).get("tool", "")) != tid:
			continue
		tool_skins[tid] = sid
		var sd: Dictionary = ToolSkins.skin(sid)
		if int(sd.get("rarity", 0)) == 3:
			var mech: Dictionary = sd.get("mech", {})
			if not mech.is_empty() and str(mech.get("id", "")) != "":
				_legend_mech[tid] = mech
	_legend_hits.clear()
	_legend_fire_cd = 0.0
	if tool_view != null:
		tool_view.set_skins(tool_skins)
	_apply_legend_world()


## Механика легендарного скина инструмента ("" — надет обычный/редкий/эпический скин или классика).
func legend_mech(tool: String) -> String:
	var m: Dictionary = _legend_mech.get(tool, {})
	return str(m.get("id", ""))


func legend_param(tool: String, key: String, default_val: float = 0.0) -> float:
	var m: Dictionary = _legend_mech.get(tool, {})
	if m.is_empty():
		return default_val
	var p: Dictionary = m.get("params", {})
	return float(p.get(key, default_val))


## Множитель легендарной механики (1.0, если у инструмента другой скин).
func legend_mult(tool: String, mech_id: String, key: String = "mult") -> float:
	if legend_mech(tool) == mech_id:
		return legend_param(tool, key, 1.0)
	return 1.0


## Передаёт миру параметры легендарных скинов для взрывчатки (C-4, РПГ, граната, молотов).
func _apply_legend_world() -> void:
	var w := _get_world()
	if w == null:
		return
	w.legend_c4_mult = legend_mult("c4", "c4", "radius")
	w.legend_c4_fire = legend_mech("c4") == "c4"
	w.legend_grenade_mult = legend_mult("grenade", "grenade", "radius")
	w.legend_grenade_fire = legend_mech("grenade") == "grenade"
	w.legend_molotov_mult = legend_mult("molotov", "molotov", "radius")
	w.legend_rpg_fire = legend_mech("rpg") == "rocket"


## Характеристики Строителя из песочницы (ползунки): скорость, прыжок, разрушение, взрывчатка, здоровье.
## refill = true — выставить здоровье по максимуму (старт раунда / смена ползунка здоровья).
func apply_builder_stats(stats: Dictionary, refill: bool = false) -> void:
	speed_mult = clampf(float(stats.get("speed_mult", 1.0)), 0.1, 6.0)
	jump_mult = clampf(float(stats.get("jump_mult", 1.0)), 0.1, 6.0)
	destruction_mult = clampf(float(stats.get("destruction_mult", 1.0)), 0.05, 8.0)
	explosive_mult = clampf(float(stats.get("explosive_mult", 1.0)), 0.05, 8.0)
	var mhp := maxi(10, int(round(float(stats.get("max_health", 100.0)))))
	max_health = mhp
	if refill:
		health = float(mhp)
	else:
		health = minf(health, float(mhp))
	var w := _get_world()
	if w != null:
		w.c4_radius_mult = tool_power("c4", 0.12) * explosive_mult
		w.c4_power_mult = (1.0 + 0.1 * float(tool_level("c4") - 1)) * explosive_mult
	Events.player_health.emit(health, max_health)


## Включает/выключает Noclip: свободный полёт сквозь стены без гравитации и коллизий.
func set_noclip(on: bool) -> void:
	if noclip == on:
		return
	noclip = on
	if _col != null:
		_col.disabled = on
	if on:
		velocity = Vector3.ZERO
		if tool_view != null:
			tool_view.set_jetpack_state(false, false)
		Sfx.set_jetpack(false)
	else:
		velocity = Vector3.ZERO
		_was_on_floor = false
		_respawn_lock = 0.3
		_crouch_t = 0.0
		_crouching = false
		_apply_crouch_shape(0.0)


func _joy_move_vec() -> Vector2:
	if not poll_gamepad:
		return Vector2.ZERO
	var gx := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	var gy := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	var out := Vector2.ZERO
	if absf(gx) > 0.18:
		out.x = gx
	if absf(gy) > 0.18:
		out.y = gy
	return out


func _noclip_fly(delta: float) -> void:
	# Полёт вдоль взгляда: действия движения (WASD/стрелки), прыжок — вверх, присед — вниз, бег — быстрее.
	var dir := Vector3.ZERO
	if camera != null:
		var b := camera.global_transform.basis
		var fwd := -b.z
		var right := b.x
		var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back") + _joy_move_vec() + Touch.move_vec
		if iv.length() > 1.0:
			iv = iv.normalized()
		dir += fwd * (-iv.y) + right * iv.x
	if Input.is_action_pressed("jump") or (poll_gamepad and Input.is_joy_button_pressed(0, JOY_BUTTON_A)):
		dir += Vector3.UP
	# Вниз — удержание CTRL/B или переключатель приседа на сенсорных кнопках.
	if Input.is_action_pressed("crouch") or (poll_gamepad and Input.is_joy_button_pressed(0, JOY_BUTTON_B)) or Touch.crouch_on:
		dir -= Vector3.UP
	if dir.length_squared() > 0.0001:
		dir = dir.normalized()
	var fast := Input.is_action_pressed("sprint") or (poll_gamepad and (Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER) or _pad_sprint_on)) or Touch.sprint_on
	var sp := NOCLIP_FAST_SPEED if fast else NOCLIP_SPEED
	velocity = dir * sp
	global_position += velocity * delta


func tool_level(id: String) -> int:
	return clampi(int(tool_levels.get(id, 1)), 1, 3)


## Множитель силы инструмента: прокачка (за уровень) × разрушаемость стримера × легендарный скин.
func tool_power(id: String, per_level: float = 0.14) -> float:
	var base := (1.0 + per_level * float(tool_level(id) - 1)) * destruction_mult
	var mech := legend_mech(id)
	if mech == "power" or mech == "power_fire":
		base *= legend_param(id, "mult", 1.0)
	return base


func jet_speed_mult() -> float:
	var m := 1.0 + 0.1 * float(tool_level("jetpack") - 1)
	if legend_mech("jetpack") == "jet":
		m *= legend_param("jetpack", "mult", 1.0)
	return m


## Применяет настройки чувствительности/обзора/доступности из профиля.
func apply_settings(sens_mult: float, fov_deg: float, inv_y: bool = false, p_shake: bool = true, p_bob: bool = true, p_gamepad_sens: float = 1.0) -> void:
	mouse_sens = MOUSE_SENS * clampf(sens_mult, 0.2, 3.0)
	base_fov = clampf(fov_deg, 60.0, 105.0)
	invert_y = inv_y
	shake_enabled = p_shake
	head_bob_enabled = p_bob
	gamepad_sens = clampf(p_gamepad_sens, 0.2, 3.0)
	if camera != null and not dead:
		camera.fov = base_fov


func setup_spawn(pos: Vector3, p_yaw: float = 0.0) -> void:
	spawn_pos = pos
	spawn_yaw = p_yaw
	respawn()


func respawn() -> void:
	_cleanup_death_objects()
	if vehicle != null:
		var old_car := vehicle
		vehicle = null
		if is_instance_valid(old_car):
			old_car.release_driver()
		visible = true
		if _col != null:
			_col.set_deferred("disabled", false)
		if tool_view != null:
			tool_view.visible = true
	_suck_through_active = false
	_release_phys_body(false)
	_clear_portals()
	_jammer_cd = 0.0
	_portal_cd = 0.0
	collision_layer = 4
	collision_mask = 3
	external_pull = Vector3.ZERO
	dead = false
	_pad_sprint_on = false
	_pad_crouch_on = false
	_pad_l3_prev = false
	_pad_b_prev = false
	Touch.reset_state()
	health = float(max_health)
	_time_since_damage = 99.0
	_fire_dmg_accum = 0.0
	global_position = spawn_pos + Vector3(0, 0.05, 0)
	velocity = Vector3.ZERO
	yaw = spawn_yaw
	pitch = 0.14
	rotation = Vector3(0, yaw, 0)
	head.rotation = Vector3.ZERO
	_was_on_floor = true
	_land_dip = 0.0
	_step_dip = 0.0
	_last_step_phase = 0
	_respawn_lock = 0.5
	_crouch_t = 0.0
	_crouching = false
	_apply_crouch_shape(0.0)
	_jet_thrusting = false
	_jet_descending = false
	_zone_puddle = false
	_zone_ice = false
	_speed_boost_time = 0.0
	_shake = 0.0
	_recoil = 0.0
	if camera != null:
		camera.current = true
		camera.fov = base_fov
		camera.position = Vector3.ZERO
		camera.rotation = Vector3.ZERO
	if tool_view != null:
		tool_view.trigger_up()
		tool_view.set_jetpack_state(false, false)
	Events.player_health.emit(health, max_health)
	Events.jetpack_state.emit(false)


func _cleanup_death_objects() -> void:
	if _death_cam != null and is_instance_valid(_death_cam):
		_death_cam.queue_free()
	_death_cam = null
	if _ragdoll != null and is_instance_valid(_ragdoll):
		_ragdoll.queue_free()
	_ragdoll = null


func _is_key_pressed_event(event: InputEvent, key: int) -> bool:
	if event is InputEventKey:
		var ke := event as InputEventKey
		return ke.pressed and not ke.echo and (ke.keycode == key or ke.physical_keycode == key)
	return false


## Сесть в машину: игрок скрывается (коллизия и камера от первого лица выключаются),
## управление переходит машине, камера переключается на третье лицо.
func enter_vehicle(car: CarVehicle) -> void:
	if vehicle != null or car == null or not is_instance_valid(car) or dead:
		return
	vehicle = car
	if tool_view != null:
		tool_view.trigger_up()
		tool_view.set_jetpack_state(false, false)
		tool_view.visible = false
	Sfx.set_jetpack(false)
	Sfx.set_drill(false)
	_jet_thrusting = false
	_jet_descending = false
	external_pull = Vector3.ZERO
	_suck_through_active = false
	_speed_boost_time = 0.0
	_crouch_t = 0.0
	_crouching = false
	_apply_crouch_shape(0.0)
	velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0
	if _col != null:
		_col.set_deferred("disabled", true)
	visible = false
	global_position = car.global_position
	if camera != null:
		camera.current = false
	car.enter_driver(self)


## Выйти из машины: игрок появляется рядом с дверью, камера снова от первого лица.
func exit_vehicle() -> void:
	if vehicle == null:
		return
	var car := vehicle
	vehicle = null
	var out := car.release_driver() if is_instance_valid(car) else global_position + Vector3(-1.6, 0.1, 0.2)
	global_position = out + Vector3(0.0, 0.05, 0.0)
	velocity = Vector3.ZERO
	visible = true
	collision_layer = 4
	collision_mask = 3
	if _col != null:
		_col.set_deferred("disabled", false)
	yaw = car.rotation.y if is_instance_valid(car) else yaw
	pitch = 0.06
	rotation = Vector3(0.0, yaw, 0.0)
	head.rotation = Vector3.ZERO
	if tool_view != null:
		tool_view.visible = true
	if camera != null:
		camera.current = true
		camera.fov = base_fov
		camera.position = Vector3.ZERO
	_was_on_floor = true
	_land_vel = 0.0
	_land_dip = 0.0


func _try_enter_vehicle() -> bool:
	if vehicle != null:
		return false
	var w := _get_world()
	if w == null or w.vehicle == null or not is_instance_valid(w.vehicle):
		return false
	if not w.vehicle.can_enter(self):
		return false
	enter_vehicle(w.vehicle)
	return true


# ---------------------------------------------------------------------- СЕНСОРНОЕ УПРАВЛЕНИЕ (Touch)

## Основное действие (кнопка «Атака»): нажал — инструмент начал удар/выстрел/бурение, отпустил — закончил.
func touch_primary(down: bool) -> void:
	if not controls_enabled or dead or camera_only or vehicle != null or tool_view == null:
		if not down and tool_view != null:
			tool_view.trigger_up()
		return
	if down:
		tool_view.trigger_down()
	else:
		tool_view.trigger_up()


## Дополнительное действие (кнопка «Действие»): C-4 — взорвать все заряды, портал — оранжевый, физ-пушка — заморозка.
func touch_secondary() -> void:
	if not controls_enabled or dead or camera_only or vehicle != null:
		return
	_detonate_all_c4()


## Сесть в машину / выйти из неё (кнопка «Сесть/Выйти»).
func touch_interact() -> void:
	if not controls_enabled or dead:
		return
	if vehicle != null:
		exit_vehicle()
	else:
		_try_enter_vehicle()


## Можно ли сейчас сесть в машину (для показа кнопки «Сесть»).
func touch_can_interact() -> bool:
	if not controls_enabled or dead or vehicle != null:
		return false
	var w := _get_world()
	return w != null and w.vehicle != null and is_instance_valid(w.vehicle) and w.vehicle.can_enter(self)


## Обзор свайпом по экрану: в пешем режиме вращает камеру, в машине — орбиту вокруг неё.
func touch_look(rel: Vector2) -> void:
	if not controls_enabled or dead:
		return
	if vehicle != null:
		if is_instance_valid(vehicle) and vehicle.has_method("touch_look"):
			vehicle.touch_look(rel)
		return
	var sens := mouse_sens * 1.35
	yaw = wrapf(yaw - rel.x * sens, -PI, PI)
	var pitch_dir := 1.0 if invert_y else -1.0
	pitch = clampf(pitch + pitch_dir * rel.y * sens, -1.42, 1.42)
	rotation.y = yaw
	if tool_view != null:
		tool_view.add_look_sway(rel)


func set_controls(enabled: bool) -> void:
	if dead and enabled:
		return
	controls_enabled = enabled
	if not enabled:
		if tool_view != null:
			tool_view.trigger_up()
			tool_view.set_jetpack_state(false, false)
		Sfx.set_jetpack(false)
		Sfx.set_drill(false)
		_jet_thrusting = false
		_jet_descending = false
		velocity.x = 0.0
		velocity.z = 0.0
		_jump_was_pressed = Input.is_key_pressed(KEY_SPACE)


func _on_camera_shake(amount: float) -> void:
	_shake = maxf(_shake, clampf(amount, 0.0, 1.6))


func _on_damage_player(amount: float, kind: String, source_pos: Vector3) -> void:
	take_damage(amount, kind, source_pos)


func take_damage(amount: float, kind: String = "", source_pos: Vector3 = Vector3.ZERO) -> void:
	if dead or not controls_enabled or amount <= 0.0:
		return
	health = maxf(0.0, health - amount)
	_time_since_damage = 0.0
	_shake = maxf(_shake, clampf(amount / 42.0, 0.16, 0.95))
	if kind == "explosion" and source_pos != Vector3.ZERO:
		var dir := global_position + Vector3(0, 0.7, 0) - source_pos
		if dir.length() > 0.05:
			_last_hit_dir = dir.normalized()
			velocity += _last_hit_dir * clampf(amount * 0.12, 0.8, 8.5) + Vector3.UP * clampf(amount * 0.05, 0.0, 3.2)
	Events.player_hurt.emit(amount)
	Events.player_health.emit(health, max_health)
	Sfx.play("hurt", lerpf(-10.0, -3.0, clampf(amount / 55.0, 0.0, 1.0)), 1.0, 0.07, 0.14)
	if health <= 0.0:
		_die(kind)


func _die(kind: String) -> void:
	if dead:
		return
	if vehicle != null:
		exit_vehicle()
	set_suck_through(false)
	external_pull = Vector3.ZERO
	dead = true
	health = 0.0
	controls_enabled = false
	camera_only = false
	if noclip:
		set_noclip(false)
	_death_kind = kind
	_shake = 0.0
	_release_phys_body(false)
	_clear_portals()
	if tool_view != null:
		tool_view.trigger_up()
		tool_view.hide_tool()
		tool_view.set_jetpack_state(false, false)
	Sfx.set_drill(false)
	Sfx.set_jetpack(false)
	Sfx.stop_loops()

	var parent := get_parent()
	if parent != null:
		# Моделька игрока с ragdoll.
		var rg := PlayerRagdoll.new()
		rg.name = "PlayerRagdoll"
		parent.add_child(rg)
		var push := _last_hit_dir * clampf(velocity.length() * 0.25, 0.4, 2.2) + Vector3.UP * 0.9
		# Моделька в виде от третьего лица соответствует выбранному стримеру (герой или Гром).
		rg.build(global_position, yaw, velocity, push, 5.5, streamer_id)
		_ragdoll = rg
		# Камера от третьего лица, плавно отъезжающая от головы.
		_death_back = Vector3(sin(yaw), 0.0, cos(yaw))
		_death_right = Vector3(cos(yaw), 0.0, -sin(yaw))
		_death_look = rg.get_focus_position()
		_death_elapsed = 0.0
		_death_cam = Camera3D.new()
		_death_cam.name = "DeathCamera"
		parent.add_child(_death_cam)
		_death_cam.fov = 64.0
		_death_cam.near = 0.05
		_death_cam.far = 400.0
		_death_cam.global_transform = camera.global_transform
		_death_cam.current = true
	camera.current = false
	Events.player_died.emit(kind)


func _unhandled_input(event: InputEvent) -> void:
	if lock_real_input and not event.has_meta("sb_test"):
		return
	if not controls_enabled or dead:
		return
	# В сенсорном режиме на мобильных тач порождает эмулированные мышиные события — их игнорируем,
	# обзор и атака идут через Touch (иначе тап по экрану бил бы инструментом и крутил камеру).
	if Touch.using_touch and (event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	# E на клавиатуре или Y / △ на геймпаде — сесть в машину / выйти из неё.
	var pad_interact: bool = event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_Y
	if _is_key_pressed_event(event, KEY_E) or pad_interact:
		if vehicle != null:
			exit_vehicle()
			get_viewport().set_input_as_handled()
			return
		if _try_enter_vehicle():
			get_viewport().set_input_as_handled()
			return
	if vehicle != null:
		# В машине мышь и F обрабатывает CarVehicle; инструменты недоступны.
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless":
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		yaw = wrapf(yaw - mm.relative.x * mouse_sens, -PI, PI)
		var pitch_dir := 1.0 if invert_y else -1.0
		pitch = clampf(pitch + pitch_dir * mm.relative.y * mouse_sens, -1.42, 1.42)
		rotation.y = yaw
		if tool_view != null:
			tool_view.add_look_sway(mm.relative)
		return
	# Режим «только камера» (осмотр записанного момента): смотрим, но не бьём и не переключаем инструменты.
	if camera_only:
		return
	# Основное и дополнительное действия — через InputMap: работают и для мыши, и для переназначенных клавиш.
	if event.is_action("primary"):
		if event.is_action_pressed("primary"):
			tool_view.trigger_down()
		elif event.is_action_released("primary"):
			tool_view.trigger_up()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("secondary"):
		_detonate_all_c4()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			tool_view.cycle_slot(-1)
			get_viewport().set_input_as_handled()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			tool_view.cycle_slot(1)
			get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		# Слоты инструментов: 18 переназначаемых действий slot_1…slot_18 (1–9, 0, «-», «=», F3–F8).
		for i in 18:
			if event.is_action_pressed("slot_%d" % (i + 1)):
				tool_view.select_slot(i)
				get_viewport().set_input_as_handled()
				return
		if event.is_action_pressed("slot_next"):
			tool_view.cycle_slot(1)
			get_viewport().set_input_as_handled()


# ====================================================================== ФИЗИКА

func _apply_crouch_shape(t: float) -> void:
	var h := lerpf(STAND_HEIGHT, CROUCH_HEIGHT, t)
	_shape.height = h
	_col.position = Vector3(0, h * 0.5, 0)


func _can_stand_up() -> bool:
	var lift := maxf(0.05, (STAND_HEIGHT - _shape.height) + 0.02)
	return not test_move(global_transform, Vector3.UP * lift)


## Геймпад: RT — основное действие, LT — взорвать C-4, X — следующий инструмент, LB/RB — слоты.
## Фронты нажатий хранятся в _pad_prev, чтобы удержание не срабатывало каждый кадр.
func _process_gamepad_tools() -> void:
	if camera_only or tool_view == null or not poll_gamepad:
		return
	var rt_down := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.45
	if rt_down != bool(_pad_prev.get("rt", false)):
		_pad_prev["rt"] = rt_down
		if rt_down:
			tool_view.trigger_down()
		else:
			tool_view.trigger_up()
	var lt_down := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.55
	if lt_down and not bool(_pad_prev.get("lt", false)):
		_detonate_all_c4()
	_pad_prev["lt"] = lt_down
	var x_down := Input.is_joy_button_pressed(0, JOY_BUTTON_X)
	if x_down and not bool(_pad_prev.get("x", false)):
		tool_view.cycle_slot(1)
	_pad_prev["x"] = x_down
	var rb_down := Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER)
	if rb_down and not bool(_pad_prev.get("rb", false)):
		tool_view.cycle_slot(1)
	_pad_prev["rb"] = rb_down
	var lb_down := Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER)
	if lb_down and not bool(_pad_prev.get("lb", false)):
		tool_view.cycle_slot(-1)
	_pad_prev["lb"] = lb_down


## Геймпад: бег — нажатие L3 (переключатель, не удержание), присед — нажатие B/○ (переключатель).
func _poll_pad_toggles(allow_crouch: bool) -> void:
	if not poll_gamepad:
		_pad_l3_prev = false
		_pad_b_prev = false
		return
	var l3 := Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_STICK)
	var pb := Input.is_joy_button_pressed(0, JOY_BUTTON_B)
	if Pad.ui_mode:
		# Открыт экран/мастерская песочницы: там B/○ и L3 — это UI (назад/навигация), а не переключатели игрока.
		# Запоминаем удержание, чтобы закрытие меню кнопкой B не переключило присед.
		_pad_l3_prev = l3
		_pad_b_prev = pb
		return
	if l3 and not _pad_l3_prev:
		_pad_sprint_on = not _pad_sprint_on
	_pad_l3_prev = l3
	if allow_crouch and pb and not _pad_b_prev:
		_pad_crouch_on = not _pad_crouch_on
	_pad_b_prev = pb


func _physics_process(delta: float) -> void:
	if dead:
		return
	if vehicle != null:
		if is_instance_valid(vehicle):
			global_position = vehicle.global_position
		velocity = Vector3.ZERO
		return
	if not controls_enabled:
		return
	_jammer_cd = maxf(0.0, _jammer_cd - delta)
	_portal_cd = maxf(0.0, _portal_cd - delta)
	_legend_fire_cd = maxf(0.0, _legend_fire_cd - delta)
	_update_physgun(delta)
	_poll_pad_toggles(not noclip)
	if noclip:
		# Свободный полёт сквозь стены: без гравитации, коллизий и урона от падения.
		_noclip_fly(delta)
		return
	_process_gamepad_tools()
	if _suck_through_active:
		# Игрока затягивает в пробоину: позицию ведёт мир, обычная физика на паузе.
		velocity = Vector3.ZERO
		_step_cd = 0.0
		return
	_step_cd = maxf(0.0, _step_cd - delta)
	_respawn_lock = maxf(0.0, _respawn_lock - delta)
	_time_since_damage += delta
	if _speed_boost_time > 0.0:
		_speed_boost_time = maxf(0.0, _speed_boost_time - delta)
	if global_position.y < -16.0:
		respawn()
		return

	# Приседание: CTRL / C (удержание), B/○ на геймпаде или кнопка на сенсорном экране (переключатели).
	# Встать можно только если сверху есть место.
	var want_crouch := Input.is_action_pressed("crouch") or (poll_gamepad and _pad_crouch_on) or Touch.crouch_on
	if not want_crouch and _crouch_t > 0.01:
		want_crouch = not _can_stand_up()
	_crouching = want_crouch
	_crouch_t = move_toward(_crouch_t, 1.0 if _crouching else 0.0, delta * 7.5)
	_apply_crouch_shape(_crouch_t)

	# Движение: действия InputMap (WASD/стрелки) + левый стик геймпада.
	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back") + _joy_move_vec() + Touch.move_vec
	if input_vec.length() > 1.0:
		input_vec = input_vec.normalized()
	var moving := input_vec.length() > 0.05
	var basis_yaw := Basis(Vector3.UP, yaw)
	var wish_dir := basis_yaw * Vector3(input_vec.x, 0.0, input_vec.y)
	var flat_wish := Vector3(wish_dir.x, 0.0, wish_dir.z)

	# Инструмент и режим джетпака.
	var jet_mode: bool = tool_view.current_tool == "jetpack" and tool_view.get_state() == "idle"
	var jump_pressed := Input.is_action_pressed("jump") or (poll_gamepad and Input.is_joy_button_pressed(0, JOY_BUTTON_A))

	# Множители скорости и управляемости (бусты, присед).
	var mult := 1.0
	var control := 1.0
	var crouched := _crouch_t > 0.45
	if (Input.is_action_pressed("sprint") or (poll_gamepad and _pad_sprint_on) or Touch.sprint_on) and moving and not crouched:
		mult *= (1.12 if _zone_puddle else SPRINT_MULT)
	if crouched:
		mult *= CROUCH_SPEED_MULT
	if _zone_puddle:
		mult *= 1.5
		control = minf(control, 0.3)
	if _zone_ice:
		mult *= 1.06
		control = minf(control, 0.1)
	if _speed_boost_time > 0.0:
		mult *= _speed_boost_mult
	var base_spd := BASE_SPEED * speed_mult
	var target_speed := base_spd * mult
	var on_floor := is_on_floor()

	var hv := Vector2(velocity.x, velocity.z)
	if moving:
		var target := Vector2(wish_dir.x, wish_dir.z) * target_speed
		var accel := (44.0 if on_floor else (17.0 if jet_mode else 13.0)) * (control if on_floor else 1.0)
		hv = hv.move_toward(target, accel * delta)
	else:
		var decel := (38.0 if on_floor else 2.5) * (control if on_floor else 1.0)
		if on_floor:
			decel = maxf(decel, 1.2)
		hv = hv.move_toward(Vector2.ZERO, decel * delta)
	var max_allowed := target_speed * 1.12 if moving else maxf(target_speed, base_spd) * 1.5
	if hv.length() > max_allowed:
		hv = hv.normalized() * max_allowed
	velocity.x = hv.x
	velocity.z = hv.y

	if jet_mode:
		# Джетпак: зажал пробел — подъём, отпустил — плавный спуск.
		var was_thrusting := _jet_thrusting
		_jet_thrusting = jump_pressed
		if _jet_thrusting != was_thrusting:
			Events.jetpack_state.emit(_jet_thrusting)
		_jet_descending = (not jump_pressed) and not on_floor
		floor_snap_length = 0.0 if _jet_thrusting else 0.35
		if _jet_thrusting:
			velocity.y = move_toward(velocity.y, JET_UP_SPEED * jet_speed_mult(), JET_LIFT_ACCEL * delta)
		else:
			if on_floor and velocity.y <= 0.0:
				velocity.y = -0.5
			else:
				velocity.y = move_toward(velocity.y, JET_DOWN_SPEED, JET_DESCEND_ACCEL * delta)
		_jump_was_pressed = jump_pressed
		if _jet_thrusting:
			on_floor = false
	else:
		if _jet_thrusting:
			Events.jetpack_state.emit(false)
		_jet_thrusting = false
		_jet_descending = false
		floor_snap_length = 0.35
		if on_floor:
			if velocity.y < 0.0:
				velocity.y = -0.5
		else:
			velocity.y -= GRAVITY * delta
		if jump_pressed and not _jump_was_pressed and on_floor and _step_cd <= 0.0 and not _crouching:
			velocity.y = JUMP_VELOCITY * jump_mult
			on_floor = false
			_step_dip = -0.03
		_jump_was_pressed = jump_pressed
	Sfx.set_jetpack(_jet_thrusting)
	tool_view.set_jetpack_state(_jet_thrusting, _jet_descending)

	var pre_vel_y := velocity.y
	# Внешняя тяга (поток воздуха в пробоину): гасим прилипание к полу, чтобы поток мог оторвать игрока.
	var pull := external_pull
	external_pull = Vector3.ZERO
	if pull.length_squared() > 0.0004 and not dead:
		floor_snap_length = 0.0
	move_and_slide()
	if pull.length_squared() > 0.0004 and not dead:
		move_and_collide(pull * delta)

	# Приземление и урон от падения.
	if is_on_floor() and not _was_on_floor:
		var impact := maxf(0.0, -_land_vel)
		if _land_vel < -4.5:
			_land_dip = clampf(-_land_vel * 0.012, 0.0, 0.11)
			Sfx.play("land", -8.0, 1.0, 0.08, 0.06)
		if impact > FALL_SAFE_SPEED and not dead:
			var dmg := (impact - FALL_SAFE_SPEED) * FALL_DMG_PER_SPEED
			take_damage(dmg, "fall", global_position)
	_was_on_floor = is_on_floor()
	_land_vel = pre_vel_y
	if dead:
		return

	# Подъём по ступенькам (лестницы из вокселей 0.5 м).
	if is_on_floor() and is_on_wall() and moving and _step_cd <= 0.0 and flat_wish.length() > 0.1:
		if _try_step_up(flat_wish.normalized() * 0.3):
			_step_cd = 0.05
			_step_dip = -0.42
			velocity.y = 0.0
			_was_on_floor = true

	# Огонь и регенерация здоровья.
	var w := _get_world()
	if w != null:
		if w.heat_at(global_position + Vector3(0, 0.75, 0), 1.15):
			_fire_dmg_accum += delta
			if _fire_dmg_accum >= 0.5:
				_fire_dmg_accum -= 0.5
				take_damage(4.5, "fire", global_position)
		else:
			_fire_dmg_accum = 0.0
	if not dead and health < max_health and _time_since_damage > 7.0:
		health = minf(max_health, health + 3.0 * delta)
		Events.player_health.emit(health, max_health)
	_update_portals()


func _try_step_up(motion: Vector3) -> bool:
	var t := global_transform
	if test_move(t, Vector3.UP * MAX_STEP):
		return false
	t.origin += Vector3.UP * MAX_STEP
	if test_move(t, motion):
		return false
	t.origin += motion
	var down := Vector3.DOWN * (MAX_STEP + 0.08)
	var col := KinematicCollision3D.new()
	if test_move(t, down, col):
		if col.get_normal().angle_to(Vector3.UP) <= floor_max_angle + 0.08:
			t.origin += col.get_travel()
			global_transform = t
			return true
	return false


func _process(delta: float) -> void:
	if dead:
		_update_death_camera(delta)
		return
	if vehicle != null:
		return
	# Обзор правым стиком геймпада (только когда идёт игра и курсор захвачен).
	if controls_enabled and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless"):
		var rx := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X) if poll_gamepad else 0.0
		var ry := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y) if poll_gamepad else 0.0
		if absf(rx) > 0.14:
			yaw = wrapf(yaw - rx * GAMEPAD_LOOK_SPEED * gamepad_sens * delta, -PI, PI)
			rotation.y = yaw
		if absf(ry) > 0.14:
			var gp_dir := 1.0 if invert_y else -1.0
			pitch = clampf(pitch + gp_dir * ry * GAMEPAD_LOOK_SPEED * 0.8 * gamepad_sens * delta, -1.42, 1.42)
	var hspeed := Vector2(velocity.x, velocity.z).length()
	var ratio := hspeed / maxf(0.5, BASE_SPEED * speed_mult)
	if is_on_floor() and hspeed > 0.4:
		_bob_t += delta * (4.2 + minf(ratio, 1.8) * 5.2)
	# Шаги: один шаг на каждый цикл покачивания головы (в такт ходьбе/бегу).
	var step_phase := int(floor(_bob_t / PI))
	var walking := is_on_floor() and hspeed > 1.7 and not dead and not _jet_thrusting and _respawn_lock <= 0.0
	if walking and step_phase != _last_step_phase:
		var step_db := lerpf(-21.0, -12.5, clampf((ratio - 0.3) / 1.0, 0.0, 1.0))
		if _crouching:
			step_db -= 4.5
		Sfx.play("footstep", step_db, 1.0, 0.08, 0.04)
	_last_step_phase = step_phase
	var bob_amt := clampf(ratio, 0.0, 1.4) if is_on_floor() else 0.0
	var bob_scale := lerpf(1.0, 0.65, _crouch_t) * (1.0 if head_bob_enabled else 0.0)
	var bob_y := sin(_bob_t * 2.0) * 0.028 * bob_amt * bob_scale
	var bob_x := cos(_bob_t) * 0.02 * bob_amt * bob_scale
	_land_dip = move_toward(_land_dip, 0.0, delta * 0.6)
	_step_dip = move_toward(_step_dip, 0.0, delta * 4.8)
	_shake = move_toward(_shake, 0.0, delta * 2.8)
	_recoil = move_toward(_recoil, 0.0, delta * 2.4)

	var eye := lerpf(EYE_HEIGHT, CROUCH_EYE_HEIGHT, _crouch_t)
	head.position = Vector3(bob_x, eye + bob_y + _step_dip - _land_dip, 0)
	head.rotation.x = pitch + _recoil * 0.32
	if camera != null:
		var shk := _shake if shake_enabled else 0.0
		var sx := randf_range(-1.0, 1.0) * shk * 0.055
		var sy := randf_range(-1.0, 1.0) * shk * 0.055
		camera.position = Vector3(sx, sy, _recoil * 0.13)
		camera.rotation.z = randf_range(-1.0, 1.0) * shk * 0.018
		var target_fov := base_fov
		if _speed_boost_time > 0.0:
			target_fov += 5.0
		if _jet_thrusting:
			target_fov += 4.0
		target_fov += clampf((hspeed - 6.0) * 1.1, 0.0, 5.0)
		camera.fov = lerpf(camera.fov, target_fov, clampf(delta * 5.0, 0.0, 1.0))
	if tool_view != null:
		tool_view.set_motion(ratio * bob_scale, is_on_floor())
	# Вид из порталов обновляем после всех движений камеры в этом кадре.
	_update_portal_views()


func _update_death_camera(delta: float) -> void:
	_death_elapsed += delta
	if _death_cam == null or not is_instance_valid(_death_cam) or _ragdoll == null or not is_instance_valid(_ragdoll):
		return
	var focus := _ragdoll.get_focus_position()
	var eye_focus := focus + Vector3(0, 0.35, 0)
	var desired := focus + _death_back * 3.15 + _death_right * 0.95 + Vector3.UP * 0.85
	# Чтобы камера не заезжала в стены, забор и мебель, подтягиваем её к цели перед препятствием.
	var target_pos := desired
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	if space != null:
		var dir := desired - eye_focus
		var dist := dir.length()
		if dist > 0.05:
			var q := PhysicsRayQueryParameters3D.create(eye_focus, desired, 1)
			q.collide_with_areas = false
			q.collide_with_bodies = true
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				var hp: Vector3 = hit.get("position", desired)
				target_pos = hp - dir.normalized() * 0.32
				if target_pos.distance_to(eye_focus) < 1.15:
					target_pos = eye_focus + dir.normalized() * 1.15
	var k := 1.0 - exp(-delta * 3.4)
	_death_cam.global_position = _death_cam.global_position.lerp(target_pos, k)
	_death_look = _death_look.lerp(eye_focus, 1.0 - exp(-delta * 4.8))
	if _death_cam.global_position.distance_to(_death_look) > 0.25:
		_death_cam.look_at(_death_look, Vector3.UP)


# ====================================================================== БУСТЫ

func set_zone_state(kind: String, inside: bool) -> void:
	if kind == "puddle":
		_zone_puddle = inside
	elif kind == "ice":
		_zone_ice = inside


func grant_timed_boost(kind: String, duration: float, mult: float) -> void:
	if kind == "speed":
		_speed_boost_time = maxf(_speed_boost_time, duration)
		_speed_boost_mult = mult
		_recoil = 0.25


func trampoline_bounce(strength: float = 12.4) -> void:
	velocity.y = strength
	_was_on_floor = false
	_jump_was_pressed = true
	_step_cd = 0.1
	_shake = maxf(_shake, 0.16)


func get_boost_status() -> String:
	var parts: Array[String] = []
	if _zone_puddle:
		parts.append("ЛУЖА: +50% СКОРОСТЬ / УПРАВЛЕНИЕ -70%")
	if _zone_ice:
		parts.append("ЛЁД: СКОЛЬЖЕНИЕ")
	if _speed_boost_time > 0.0:
		parts.append("СПРИНТ-БУСТ x%.1f · %.1fс" % [_speed_boost_mult, _speed_boost_time])
	return "  |  ".join(parts)


# ====================================================================== ИНСТРУМЕНТЫ

func _raycast(reach: float) -> Dictionary:
	var fwd := -camera.global_transform.basis.z.normalized()
	return _raycast_dir(fwd, reach)


func _raycast_dir(dir: Vector3, reach: float) -> Dictionary:
	var space := get_world_3d().direct_space_state
	if space == null:
		return {}
	var from := camera.global_position
	var d := dir.normalized()
	var q := PhysicsRayQueryParameters3D.create(from, from + d * reach, 1 | 2)
	q.exclude = [get_rid()]
	q.collide_with_areas = false
	q.collide_with_bodies = true
	return space.intersect_ray(q)


func _on_tool_triggered(tool_name: String) -> void:
	match tool_name:
		"hammer":
			_on_melee_impact("hammer")
		"mallet":
			_on_melee_impact("mallet")
		"c4":
			_on_c4_place()
		"pistol":
			_on_pistol_shot()
		"rpg":
			_on_rpg_fire()
		"jack":
			_on_jack_strike()
		"crowbar":
			_on_crowbar_strike()
		"portal":
			_on_portal_shot(0)
		"grenade":
			_on_throw_projectile("grenade")
		"molotov":
			_on_throw_projectile("molotov")
		"jammer":
			_on_jammer_use()


func _on_tool_tick(tool_name: String) -> void:
	match tool_name:
		"drill":
			_on_drill_tick()
		"laser":
			_on_laser_tick()
		"chainsaw":
			_on_chainsaw_tick()
		"thermite":
			_on_thermite_tick()
		"ak":
			_on_ak_shot()


func _on_melee_impact(tool: String) -> void:
	if not controls_enabled or dead:
		return
	var reach := HAMMER_REACH if tool == "hammer" else MALLET_REACH
	var hit := _raycast(reach)
	var did_hit := _apply_hit(tool, hit)
	Events.tool_used.emit(tool, did_hit)
	if tool == "hammer":
		_recoil = 1.0
		_shake = maxf(_shake, 0.34 if did_hit else 0.12)
	else:
		_recoil = 0.62
		_shake = maxf(_shake, 0.2 if did_hit else 0.07)
	if did_hit:
		Events.hitmarker.emit(tool)


func _on_drill_tick() -> void:
	if not controls_enabled or dead:
		return
	var hit := _raycast(DRILL_REACH)
	var did_hit := _apply_hit("drill", hit)
	tool_view.set_contact(did_hit)
	Events.tool_used.emit("drill", did_hit)


func _on_laser_tick() -> void:
	if not controls_enabled or dead:
		return
	var reach := LASER_REACH
	var hit := _raycast(reach)
	var did_hit := false
	if not hit.is_empty():
		did_hit = _apply_hit("laser", hit)
	var fwd := -camera.global_transform.basis.z.normalized()
	var end_pos: Vector3 = camera.global_position + fwd * reach
	if not hit.is_empty():
		end_pos = hit.get("position", end_pos)
	tool_view.set_laser_target(end_pos, did_hit)
	tool_view.set_contact(did_hit)
	if did_hit:
		Sfx.play("laser_hit", -12.0, 1.0, 0.1, 0.05)
	Events.tool_used.emit("laser", did_hit)


func _on_chainsaw_tick() -> void:
	if not controls_enabled or dead:
		return
	var hit := _raycast(CHAINSAW_REACH)
	var did_hit := _apply_hit("chainsaw", hit)
	tool_view.set_contact(did_hit)
	Events.tool_used.emit("chainsaw", did_hit)


func _on_thermite_tick() -> void:
	if not controls_enabled or dead:
		return
	var hit := _raycast(THERMITE_REACH)
	var did_hit := false
	if not hit.is_empty():
		did_hit = _apply_hit("thermite", hit)
	tool_view.set_contact(did_hit)
	Events.tool_used.emit("thermite", did_hit)


func _on_jack_strike() -> void:
	if not controls_enabled or dead:
		return
	var hit := _raycast(JACK_REACH)
	var did_hit := _apply_hit("jack", hit)
	_recoil = 0.9
	_shake = maxf(_shake, 0.36 if did_hit else 0.1)
	Events.tool_used.emit("jack", did_hit)
	if did_hit:
		Events.hitmarker.emit("jack")


# ====================================================================== НОВЫЕ ИНСТРУМЕНТЫ

## Лом: быстрый точный удар, хорошо вскрывает дерево и кирпич, хуже — бетон.
func _on_crowbar_strike() -> void:
	if not controls_enabled or dead:
		return
	var hit := _raycast(CROWBAR_REACH)
	var did_hit := _apply_hit("crowbar", hit)
	_recoil = 0.72
	_shake = maxf(_shake, 0.22 if did_hit else 0.08)
	Events.tool_used.emit("crowbar", did_hit)
	if did_hit:
		Events.hitmarker.emit("crowbar")
		Sfx.play("hammer_hit", -5.0, 1.45, 0.08, 0.04)
	else:
		Sfx.play("hammer_swing", -6.0, 1.3, 0.06, 0.08)


## Автомат Калашникова: очередь с отдачей вверх и небольшим разбросом.
func _on_ak_shot() -> void:
	if not controls_enabled or dead:
		return
	var fwd := -camera.global_transform.basis.z.normalized()
	var right := camera.global_transform.basis.x.normalized()
	var up := camera.global_transform.basis.y.normalized()
	var spread := 0.02
	fwd = (fwd + right * randf_range(-spread, spread) + up * randf_range(-spread, spread)).normalized()
	var hit := _raycast_dir(fwd, AK_REACH)
	var did_hit := _apply_hit("ak", hit)
	Events.tool_used.emit("ak", did_hit)
	_recoil = minf(_recoil + 0.3, 1.2)
	_shake = maxf(_shake, 0.14)
	pitch = clampf(pitch + 0.011 + randf_range(0.0, 0.007), -1.42, 1.42)
	Sfx.play("pistol_shot", -7.0, 0.86, 0.06, 0.02)
	if did_hit:
		Events.hitmarker.emit("ak")


## --- Физ-пушка (в духе Garry's Mod): зажал ЛКМ — предмет висит перед тобой, ПКМ — заморозка ---

## Скорость носителя (летящего VIBE-747) для физ-пушки. Предметы в самолёте должны лететь вместе с ним:
## иначе на крейсерских ~64 м/с они отстают от кабины и «улетают назад» относительно игрока.
func _phys_plane_aboard() -> bool:
	var w := _get_world()
	if w == null or w.map_id != "boeing" or w.plane_root == null:
		return false
	if not w.is_plane_flying():
		return false
	var cam_pos: Vector3 = camera.global_position if camera != null else global_position
	return w._plane_point_aboard(cam_pos)


func _phys_carrier_velocity() -> Vector3:
	if not _phys_plane_aboard():
		return Vector3.ZERO
	var w := _get_world()
	return w._plane_world_velocity() if w != null else Vector3.ZERO


func _grab_phys_body(rb: RigidBody3D, hit: Dictionary) -> void:
	_phys_body = rb
	_phys_orig_gravity = rb.gravity_scale
	_phys_frozen = rb.freeze
	rb.gravity_scale = 0.0
	# На борту самолёта предмет переносится вместе с самолётом (см. _update_physgun), а его линейная
	# скорость считается относительно салона: переводим скорость мира в систему самолёта.
	var w := _get_world()
	var was_loose: bool = w != null and w.plane_body_is_loose(rb)
	if was_loose:
		# Предмет уже летел с самолётом (его вели в системе салона) — скорость уже относительная.
		w.plane_release_body(rb)
	var aboard := _phys_plane_aboard()
	var carrier := _phys_carrier_velocity()
	_phys_plane_valid = aboard or was_loose
	if _phys_plane_valid and w != null and w.plane_root != null:
		_phys_plane_prev = w.plane_root.global_transform
		if not rb.freeze and not was_loose and carrier != Vector3.ZERO:
			rb.linear_velocity = rb.linear_velocity - carrier
	var point: Vector3 = hit.get("position", rb.global_position)
	_phys_dist = clampf(camera.global_position.distance_to(point), 1.8, PHYSGUN_REACH)
	rb.sleeping = false
	if tool_view != null:
		tool_view.set_phys_beam(rb.global_position, true, _phys_frozen)
	_recoil = 0.45
	_shake = maxf(_shake, 0.12)
	Sfx.play("equip", -6.0, 0.9, 0.05, 0.06)
	Events.tool_used.emit("physgun", true)


## Захват машины физ-пушкой: CarVehicle — кинематическое тело (CharacterBody3D), поэтому его ведёт
## собственный режим переноса (phys_grab/phys_set_target/phys_release), а не скорость RigidBody.
func _grab_phys_car(car: CarVehicle, hit: Dictionary) -> void:
	_phys_body = null
	_phys_car = car
	_phys_frozen = false
	_phys_plane_valid = false
	var center: Vector3 = car.global_position + Vector3(0.0, 0.85, 0.0)
	var point: Vector3 = hit.get("position", center)
	# Машина длиной ~4.3 м: держим её не ближе 4 м от камеры, чтобы кузов не задевал игрока.
	_phys_dist = clampf(camera.global_position.distance_to(point), 4.2, PHYSGUN_REACH)
	var fwd := -camera.global_transform.basis.z.normalized()
	var target := camera.global_position + fwd * _phys_dist
	car.phys_grab(target, 11.0 * tool_power("physicsgun", 0.1))
	if tool_view != null:
		tool_view.set_phys_beam(center, true, false)
	_recoil = 0.45
	_shake = maxf(_shake, 0.2)
	Sfx.play("equip", -6.0, 0.85, 0.05, 0.06)
	Events.tool_used.emit("physgun", true)


func _release_phys_body(velocity_keep: bool = true) -> void:
	var car := _phys_car
	_phys_car = null
	var grab_boost := legend_mult("physicsgun", "grab")
	if car != null:
		if is_instance_valid(car):
			var throw_v := Vector3.ZERO
			if velocity_keep and camera != null:
				throw_v = -camera.global_transform.basis.z.normalized() * 3.2 * grab_boost
			car.phys_release(throw_v)
		_phys_frozen = false
		_phys_body = null
		_phys_plane_valid = false
		if tool_view != null:
			tool_view.set_phys_beam(Vector3.ZERO, false, false)
		return
	var rb := _phys_body
	var was_on_carrier := _phys_plane_valid
	_phys_body = null
	_phys_frozen = false
	_phys_plane_valid = false
	if rb != null and is_instance_valid(rb):
		# Замороженный предмет при отпускании снова становится обычным телом (иначе так и висел бы в воздухе).
		var was_frozen := rb.freeze
		rb.freeze = false
		rb.gravity_scale = _phys_orig_gravity
		var rel := Vector3.ZERO if was_frozen else rb.linear_velocity
		if velocity_keep and camera != null:
			var fwd := -camera.global_transform.basis.z.normalized()
			rel = (rel * 0.55 + fwd * 3.2) * grab_boost
		var w := _get_world()
		if was_on_carrier and w != null and w.is_plane_flying():
			# Уронили/бросили на борту летящего лайнера: оставляем предмет в системе отсчёта салона.
			# GameWorld каждый физический тик переносит его вместе с самолётом (plane_carry_body), поэтому
			# предмет сохраняет скорость самолёта, не тормозясь об пол/стены и не отставая от кабины.
			rb.linear_velocity = rel
			w.plane_carry_body(rb)
		elif was_on_carrier and w != null:
			rb.linear_velocity = rel + w._plane_world_velocity()
		else:
			rb.linear_velocity = rel
		rb.sleeping = false
	if tool_view != null:
		tool_view.set_phys_beam(Vector3.ZERO, false, false)


## Физ-пушка вырывает из стены/пола область вокруг точки попадания и превращает её в динамический
## воксельный обломок, который сразу захватывается лучом: его можно держать, заморозить (ПКМ),
## швырнуть (отпустить ЛКМ) или разбить о стену — при жёстком ударе обломок раскалывается.
func _rip_phys_wall(vw, hit: Dictionary) -> void:
	if vw == null or not is_instance_valid(vw) or not (vw is VoxelWorld):
		return
	var lvl := clampi(tool_level("physicsgun"), 1, 3)
	var world_center: Vector3 = hit.get("position", Vector3.ZERO)
	var radius := 0.5 + 0.13 * float(lvl - 1)          # 0.50 / 0.63 / 0.76 м
	var max_cells := 120 + 60 * (lvl - 1)              # 120 / 180 / 240 вокселей
	var rb := (vw as VoxelWorld).rip_area_to_cluster(world_center, radius, max_cells)
	if rb == null:
		# В точке попадания нет вокселей (тонкая отделка/декор) — только искра и короткая задержка.
		_phys_grab_cd = 0.2
		Sfx.play("c4_beep", -14.0, 0.7, 0.03, 0.06)
		return
	_grab_phys_body(rb, hit)
	# Кусок сразу удерживается в системе самолёта (перенос + относительная скорость) и не отстаёт от луча.
	rb.linear_velocity = Vector3.ZERO
	rb.angular_velocity = Vector3.ZERO
	_shake = maxf(_shake, 0.3)
	Events.camera_shake.emit(0.16)


func _toggle_phys_freeze() -> void:
	if _phys_car != null:
		if not is_instance_valid(_phys_car) or not _phys_car.phys_held:
			return
		_phys_frozen = _phys_car.phys_toggle_freeze()
		_shake = maxf(_shake, 0.12)
		Sfx.play("c4_beep", -10.0, 1.5 if _phys_frozen else 1.0, 0.03, 0.08)
		Events.tool_used.emit("physgun", true)
		return
	if _phys_body == null or not is_instance_valid(_phys_body):
		return
	_phys_frozen = not _phys_body.freeze
	_phys_body.freeze = _phys_frozen
	if _phys_frozen:
		_phys_body.linear_velocity = Vector3.ZERO
		_phys_body.angular_velocity = Vector3.ZERO
	_phys_body.sleeping = false
	_shake = maxf(_shake, 0.1)
	Sfx.play("c4_beep", -10.0, 1.5 if _phys_frozen else 1.0, 0.03, 0.08)
	Events.tool_used.emit("physgun", true)


func _update_physgun(delta: float) -> void:
	_phys_grab_cd = maxf(0.0, _phys_grab_cd - delta)
	var tv := tool_view
	var is_tool: bool = tv != null and tv.current_tool == "physicsgun"
	var holding_state: bool = is_tool and tv.get_state() == "physgun_hold" and controls_enabled and not dead and not noclip
	if _phys_body != null and (not is_instance_valid(_phys_body) or not holding_state):
		_release_phys_body(is_tool and controls_enabled and not dead)
		return
	if _phys_car != null and (not is_instance_valid(_phys_car) or not holding_state or not _phys_car.phys_held or _phys_car.broken or _phys_car.driver != null):
		_release_phys_body(is_tool and controls_enabled and not dead)
		return
	if holding_state and _phys_body == null and _phys_car == null and _phys_grab_cd <= 0.0:
		_phys_grab_cd = 0.12
		var reach := PHYSGUN_REACH * tool_power("physicsgun", 0.1)
		var hit := _raycast(reach)
		if not hit.is_empty():
			var col = hit.get("collider")
			if col is RigidBody3D and is_instance_valid(col):
				_grab_phys_body(col as RigidBody3D, hit)
			elif col is CarVehicle and is_instance_valid(col):
				var car_hit := col as CarVehicle
				if car_hit.phys_can_grab():
					_grab_phys_car(car_hit, hit)
				else:
					# Машина с водителем или уже разбитая — захват невозможен, короткий отказ.
					_phys_grab_cd = 0.3
					Sfx.play("task_fail", -14.0, 1.4, 0.03, 0.08)
					Events.tool_used.emit("physgun", false)
			elif col != null and col.has_meta("voxel_world"):
				# Статика воксельного мира (стена, пол, крыша): вырываем кусок и берём его лучом.
				_rip_phys_wall(col.get_meta("voxel_world"), hit)
	if _phys_car != null:
		# Машина на луче: ведём её к точке перед камерой; стены не просвечиваем — подтягиваем цель ближе.
		if not is_instance_valid(_phys_car) or camera == null:
			return
		var fwd_c := -camera.global_transform.basis.z.normalized()
		var target_c := camera.global_position + fwd_c * _phys_dist
		var space_c := get_world_3d().direct_space_state
		if space_c != null:
			var qc := PhysicsRayQueryParameters3D.create(camera.global_position, target_c, 1)
			qc.exclude = [get_rid()]
			qc.collide_with_areas = false
			var wall_c := space_c.intersect_ray(qc)
			if not wall_c.is_empty():
				var wpos_c: Vector3 = wall_c.get("position", target_c)
				var dw_c := camera.global_position.distance_to(wpos_c)
				target_c = camera.global_position + fwd_c * clampf(dw_c - 1.5, 2.6, _phys_dist)
		# Не опускаем машину в пол: нижняя точка кузова должна оставаться над поверхностью.
		_phys_car.phys_set_target(target_c, _phys_frozen)
		if tv != null:
			tv.set_phys_beam(_phys_car.global_position + Vector3(0.0, 0.85, 0.0), true, _phys_frozen)
		return
	if _phys_body == null or not is_instance_valid(_phys_body):
		return
	if camera == null:
		return
	# На борту летящего самолёта удерживаемый предмет переносится вместе с plane_root (как игрок):
	# даже если обломок задевает обшивку или пол, он не отстаёт и не «улетает назад». Скорость при этом
	# относительная (в системе салона), поэтому трение о статику самолёта её не гасит.
	if _phys_plane_aboard():
		var w := _get_world()
		if w != null and w.plane_root != null:
			var plane_xf: Transform3D = w.plane_root.global_transform
			if not _phys_plane_valid:
				_phys_plane_valid = true
				_phys_plane_prev = plane_xf
			if not (_phys_frozen or _phys_body.freeze):
				# Полный перенос (позиция + поворот), чтобы предмет не отставал и при кувыркании самолёта.
				var moved: Transform3D = plane_xf * _phys_plane_prev.affine_inverse()
				_phys_body.global_transform = moved * _phys_body.global_transform
			_phys_plane_prev = plane_xf
	elif _phys_plane_valid:
		# Игрок/камера вышли за габариты самолёта: предмет больше не ведём в системе салона.
		_phys_plane_valid = false
	var fwd := -camera.global_transform.basis.z.normalized()
	var target := camera.global_position + fwd * _phys_dist
	# Не тащим предмет сквозь стены: если между камерой и целью стена — цель подтягивается ближе.
	var space := get_world_3d().direct_space_state
	if space != null:
		var q := PhysicsRayQueryParameters3D.create(camera.global_position, target, 1)
		q.exclude = [get_rid(), _phys_body.get_rid()]
		q.collide_with_areas = false
		var wall := space.intersect_ray(q)
		if not wall.is_empty():
			var wall_pos: Vector3 = wall.get("position", target)
			var d_wall := camera.global_position.distance_to(wall_pos)
			target = camera.global_position + fwd * clampf(d_wall - 0.35, 1.2, _phys_dist)
	if _phys_frozen or _phys_body.freeze:
		_phys_body.global_position = _phys_body.global_position.lerp(target, clampf(delta * 14.0, 0.0, 1.0))
		_phys_body.linear_velocity = Vector3.ZERO
		_phys_body.angular_velocity = Vector3.ZERO
	else:
		var want := (target - _phys_body.global_position) * 12.0
		var max_v := 22.0 * tool_power("physicsgun", 0.1)
		if want.length() > max_v:
			want = want.normalized() * max_v
		# Скорость относительная (мировая вне самолёта, относительно салона — на борту).
		_phys_body.linear_velocity = _phys_body.linear_velocity.lerp(want, clampf(delta * 16.0, 0.0, 1.0))
		_phys_body.angular_velocity = _phys_body.angular_velocity.lerp(Vector3.ZERO, clampf(delta * 8.0, 0.0, 1.0))
		_phys_body.sleeping = false
	if tv != null:
		tv.set_phys_beam(_phys_body.global_position, true, _phys_frozen or _phys_body.freeze)


## --- Портальная пушка: ЛКМ — синий портал (0), ПКМ — оранжевый (1) ---

func _portal_basis(n: Vector3) -> Basis:
	var ref := Vector3.UP
	if absf(n.dot(ref)) > 0.95:
		ref = Vector3(0.0, 0.0, 1.0)
	var x := ref.cross(n).normalized()
	var y := n.cross(x).normalized()
	return Basis(x, y, n).orthonormalized()


func _ensure_portal_node(idx: int) -> PortalVox:
	var cur = _portal_nodes[idx]
	if cur != null and is_instance_valid(cur):
		return cur as PortalVox
	var pv := PortalVox.new()
	pv.name = "Portal_%d" % idx
	pv.setup(idx)
	_portal_nodes[idx] = pv
	return pv


## Портал, поставленный на борт VIBE-747, крепится к plane_root и летит вместе с лайнером.
func _portal_on_plane(collider: Object, point: Vector3, w: GameWorld) -> bool:
	if w == null or w.map_id != "boeing" or w.plane_root == null:
		return false
	if w.plane_state == "crashed":
		return false
	if collider != null and is_instance_valid(collider):
		if collider == w.plane_root or (collider is Node and w.plane_root.is_ancestor_of(collider as Node)):
			return true
		if w._plane_collider_is_plane(collider):
			return true
	if w.plane_state != "ground" and w._plane_point_aboard(point):
		return true
	return false


func _on_portal_shot(idx: int) -> void:
	if not controls_enabled or dead:
		return
	var reach := PORTAL_REACH * tool_power("portal", 0.08) * legend_mult("portal", "portal") * (1.0 if legend_mech("portal") != "portal" else 1.25)
	var hit := _raycast(reach)
	if hit.is_empty():
		Events.tool_used.emit("portal", false)
		return
	var col = hit.get("collider")
	if col is RigidBody3D:
		# Порталы ставятся только на неподвижные поверхности (стены, пол, потолок, плиты, борт лайнера).
		Events.tool_used.emit("portal", false)
		Sfx.play("task_fail", -14.0, 1.4, 0.03, 0.08)
		return
	var point: Vector3 = hit.get("position", Vector3.ZERO)
	var normal: Vector3 = (hit.get("normal", Vector3.UP) as Vector3).normalized()
	var pv := _ensure_portal_node(idx)
	if pv == null:
		return
	var w := _get_world()
	var parent_node: Node = get_parent()
	if w != null and _portal_on_plane(col, point, w):
		parent_node = w.plane_root
	if parent_node == null:
		return
	if pv.get_parent() != parent_node:
		if pv.get_parent() != null:
			pv.get_parent().remove_child(pv)
		parent_node.add_child(pv)
	var target := Transform3D(_portal_basis(normal), point + normal * 0.035)
	pv.global_transform = target
	pv.visible = true
	_portal_pos[idx] = target.origin
	_portal_nrm[idx] = normal
	_portal_ok[idx] = true
	_update_portal_views()
	_recoil = 0.55
	_shake = maxf(_shake, 0.16)
	Sfx.play("laser_hit", -5.0, 1.75 if idx == 0 else 1.2, 0.04, 0.05)
	Events.tool_used.emit("portal", true)
	Events.hitmarker.emit("portal")


func _clear_portals() -> void:
	for i in 2:
		_portal_ok[i] = false
		var n = _portal_nodes[i]
		if n != null and is_instance_valid(n):
			(n as Node).queue_free()
		_portal_nodes[i] = null
	_portal_cd = 0.0


## «Дверной» вид: каждый портал показывает то, что видно из парного портала (SubViewport-камера).
func _update_portal_views() -> void:
	var both: bool = _portal_ok[0] and _portal_ok[1] and camera != null
	var pv0 := _portal_nodes[0] as PortalVox
	var pv1 := _portal_nodes[1] as PortalVox
	var ok0: bool = pv0 != null and is_instance_valid(pv0)
	var ok1: bool = pv1 != null and is_instance_valid(pv1)
	if ok0:
		if both and ok1:
			pv0.update_view(camera, pv1)
		else:
			pv0.disable_view()
	if ok1:
		if both and ok0:
			pv1.update_view(camera, pv0)
		else:
			pv1.disable_view()


func _update_portals() -> void:
	if not (_portal_ok[0] and _portal_ok[1]):
		return
	if _portal_cd > 0.0 or dead or noclip:
		return
	if camera == null:
		return
	var center := global_position + Vector3(0.0, 0.9, 0.0)
	for idx in 2:
		var pv_a := _portal_nodes[idx] as PortalVox
		var pv_b := _portal_nodes[1 - idx] as PortalVox
		if pv_a == null or not is_instance_valid(pv_a) or pv_b == null or not is_instance_valid(pv_b):
			continue
		if not pv_a.is_inside_tree() or not pv_b.is_inside_tree():
			continue
		# Текущие мировые положения берём из узлов порталов: так порталы на борту самолёта
		# автоматически движутся вместе с лайнером.
		var ta := pv_a.global_transform
		var tb := pv_b.global_transform
		var pp := ta.origin
		var n := ta.basis.z.normalized()
		var rel := center - pp
		var along := rel.dot(n)
		var tangent := rel - n * along
		# Игрок касается портала, если его центр (грудь) близок к плоскости портала по нормали
		# и не дальше радиуса кольца в стороны: так работают и настенные, и напольные порталы.
		if absf(along) > 0.95 or tangent.length() > 0.78:
			continue
		if velocity.dot(n) > 1.5:
			continue
		var p2 := tb.origin
		var n2 := tb.basis.z.normalized()
		# «Дверной» перенос: локальные координаты входа (в системе портала A) переносятся в портал B
		# с поворотом на 180° вокруг вертикали портала — направление взгляда и скорость сохраняются,
		# поэтому выход из портала выглядит как продолжение шага сквозь дверной проём.
		var flip := Basis(Vector3.UP, PI)
		var rot_map := (tb.basis * flip * ta.basis.inverse()).orthonormalized()
		var speed := maxf(velocity.length(), 4.5)
		var new_vel := rot_map * velocity
		if new_vel.length() < 0.1:
			new_vel = n2 * speed
		new_vel = new_vel.normalized() * clampf(speed * 1.04, 4.5, 24.0)
		global_position = p2 + n2 * 1.05 + Vector3(0.0, 0.06, 0.0)
		velocity = new_vel
		var look_dir: Vector3 = -(camera.global_transform.basis.z.normalized())
		var new_look: Vector3 = (rot_map * look_dir).normalized()
		yaw = atan2(-new_look.x, -new_look.z)
		pitch = clampf(asin(clampf(new_look.y, -1.0, 1.0)), -1.42, 1.42)
		rotation.y = yaw
		_portal_cd = 0.45 * (0.5 if legend_mech("portal") == "portal" else 1.0)
		Sfx.play("boost", -4.0, 1.35, 0.05, 0.08)
		Events.camera_shake.emit(0.22)
		return


## --- Граната и коктейль Молотова: бросок от лица ---

func _on_throw_projectile(kind: String) -> void:
	if not controls_enabled or dead:
		return
	var w := _get_world()
	if w == null:
		return
	var fwd := -camera.global_transform.basis.z.normalized()
	var right := camera.global_transform.basis.x.normalized()
	var up := camera.global_transform.basis.y.normalized()
	var origin := camera.global_position + fwd * 0.6 + right * 0.18 - up * 0.1
	var speed := 15.5 if kind == "grenade" else 14.0
	var dir := (fwd * 0.92 + up * 0.3).normalized()
	var vel := dir * speed + Vector3(velocity.x, 0.0, velocity.z) * 0.3
	if kind == "grenade":
		w.throw_grenade(origin, vel, 2.3)
	else:
		w.throw_molotov(origin, vel)
	_recoil = 0.75
	_shake = maxf(_shake, 0.16)
	Events.tool_used.emit(kind, true)


## --- Глушилка: чат молчит 10 с, задание доната сбрасывается, лайнер падает; кулдаун 180 с ---

func jammer_cooldown() -> float:
	var cd := maxf(60.0, JAMMER_COOLDOWN - 20.0 * float(tool_level("jammer") - 1))
	if legend_mech("jammer") == "jammer":
		cd *= 0.5
	return cd


## Длительность глушения эфира: 10 с, у легендарного скина «Конец эфира» — 20 с.
func jammer_duration() -> float:
	return 20.0 if legend_mech("jammer") == "jammer" else 10.0


func jammer_cooldown_left() -> float:
	return _jammer_cd


func _on_jammer_use() -> void:
	if not controls_enabled or dead:
		return
	if _jammer_cd > 0.0:
		Sfx.play("task_fail", -10.0, 1.35, 0.03, 0.12)
		Events.tool_used.emit("jammer", false)
		return
	_jammer_cd = jammer_cooldown()
	_recoil = 0.6
	_shake = maxf(_shake, 0.22)
	Sfx.play("c4_beep", -3.0, 0.55, 0.02, 0.05)
	Events.jammer_activated.emit()
	Events.tool_used.emit("jammer", true)
	Events.hitmarker.emit("jammer")


func _on_pistol_shot() -> void:
	if not controls_enabled or dead:
		return
	var hit := _raycast(PISTOL_REACH)
	var did_hit := _apply_hit("pistol", hit)
	Events.tool_used.emit("pistol", did_hit)
	_recoil = 0.85
	_shake = maxf(_shake, 0.2)
	pitch = clampf(pitch + 0.035, -1.42, 1.42)
	Sfx.play("pistol_shot", -4.0, 1.0, 0.05, 0.03)
	if did_hit:
		Events.hitmarker.emit("pistol")


func _on_rpg_fire() -> void:
	if not controls_enabled or dead:
		return
	var w := _get_world()
	if w == null:
		return
	var fwd := -camera.global_transform.basis.z.normalized()
	var right := camera.global_transform.basis.x.normalized()
	var up := camera.global_transform.basis.y.normalized()
	var origin := camera.global_position + fwd * 0.8 + right * 0.16 - up * 0.14
	var radius := RPG_RADIUS * tool_power("rpg", 0.12) * explosive_mult * legend_mult("rpg", "rocket", "radius")
	var power := RPG_POWER * (0.7 + 0.3 * destruction_mult) * explosive_mult
	w.fire_rocket(origin, fwd, radius, power, GameWorld.ROCKET_SPEED, legend_mech("rpg") == "rocket")
	_recoil = 1.15
	_shake = maxf(_shake, 0.42)
	Events.tool_used.emit("rpg", true)
	Events.hitmarker.emit("rpg")


func _on_c4_place() -> void:
	if not controls_enabled or dead:
		return
	var hit := _raycast(C4_REACH)
	if hit.is_empty():
		Events.tool_used.emit("c4", false)
		return
	var collider = hit.get("collider")
	if collider == null or not is_instance_valid(collider):
		return
	var point: Vector3 = hit.get("position", Vector3.ZERO)
	var normal: Vector3 = hit.get("normal", Vector3.UP)
	var w := _get_world()
	if w != null and w.place_c4(point, normal, collider):
		_recoil = 0.45
		_shake = maxf(_shake, 0.12)
		Events.tool_used.emit("c4", true)
		Events.hitmarker.emit("c4")


func _detonate_all_c4() -> void:
	if not controls_enabled or dead:
		return
	# ПКМ у портальной пушки — оранжевый портал, у физ-пушки — заморозка/разморозка предмета.
	if tool_view != null and tool_view.current_tool == "portal":
		_on_portal_shot(1)
		return
	if tool_view != null and tool_view.current_tool == "physicsgun":
		_toggle_phys_freeze()
		return
	var w := _get_world()
	if w == null:
		return
	var n := w.detonate_all_c4()
	if n > 0:
		_recoil = 0.35
		_shake = maxf(_shake, 0.22)
		Events.hitmarker.emit("c4")


## Особая механика легендарных скинов при попадании по статической кладке:
##  shock/zap — ударная волна (доп. воронка вокруг точки удара; у mallet — каждый N-й удар);
##  blast — разрывные пули (небольшой взрыв вокруг попадания; у ak — каждая N-я пуля);
##  power_fire — поджиг горючих вокселей у точки попадания (дрель/пила/лазер/терморез).
func _legend_voxel_extra(tool: String, vw, point: Vector3, normal: Vector3, col: Color, count: int) -> void:
	var mech := legend_mech(tool)
	if mech == "" or vw == null:
		return
	match mech:
		"shock", "zap":
			var every := maxi(1, int(round(legend_param(tool, "every", 1.0))))
			var n := int(_legend_hits.get(tool, 0)) + 1
			_legend_hits[tool] = n
			if every > 1 and posmod(n, every) != 0:
				return
			var rad := legend_param(tool, "radius", 0.5)
			var extra: int = vw.carve_tool_impact(point - normal * 0.18, rad, tool, 0.24, 1.0, 1.0, true, false)
			var is_zap: bool = mech == "zap"
			Events.impact_fx.emit(point, normal, "laser" if is_zap else "hammer", Color(0.75, 0.9, 1.0) if is_zap else col, not is_zap)
			if extra > 0 or count > 0:
				Events.debris_burst.emit(point, [col, col.darkened(0.22), Color(1.0, 0.92, 0.6)], 9 if is_zap else 6, 4.4 if is_zap else 3.4)
				_shake = maxf(_shake, 0.28 if is_zap else 0.22)
				Sfx.play("laser_hit" if is_zap else "hammer_hit", -6.0 if is_zap else -8.0, 1.45 if is_zap else 0.9, 0.06, 0.05)
		"blast":
			var every2 := maxi(1, int(round(legend_param(tool, "every", 1.0))))
			var n2 := int(_legend_hits.get(tool, 0)) + 1
			_legend_hits[tool] = n2
			if every2 > 1 and posmod(n2, every2) != 0:
				return
			var rad2 := legend_param(tool, "radius", 0.32)
			var hc: int = vw.carve_tool_impact(point - normal * 0.04, rad2, "rpg", 0.36, 1.0, 1.0, false, false)
			Events.impact_fx.emit(point, normal, "pistol", Color(1.0, 0.72, 0.3), true)
			if hc > 0:
				Events.debris_burst.emit(point, [col, Color(1.0, 0.75, 0.32), col.darkened(0.25)], 7, 4.4)
				Sfx.play("explosion", -10.0, 1.5, 0.06, 0.05)
				_shake = maxf(_shake, 0.2)
		"power_fire":
			if _legend_fire_cd > 0.0:
				return
			_legend_fire_cd = 0.22
			vw.ignite_rays(point + normal * 0.26, 1.25, 45)


func _apply_hit(tool: String, hit: Dictionary) -> bool:
	if hit.is_empty():
		return false
	var collider = hit.get("collider")
	if collider == null or not is_instance_valid(collider):
		return false
	var point: Vector3 = hit.get("position", Vector3.ZERO)
	var normal: Vector3 = hit.get("normal", Vector3.UP)
	var fwd := -camera.global_transform.basis.z.normalized()
	var big_tool: bool = tool == "hammer" or tool == "mallet"

	# --- кабина лифта: ломаемый объект с запасом прочности ---
	if collider.has_meta("lift_ref"):
		var wl := _get_world()
		if wl == null:
			return false
		var ldmg := 0.0
		match tool:
			"hammer":
				ldmg = 62.0
			"mallet":
				ldmg = 27.0
			"jack":
				ldmg = 58.0
			"rpg":
				ldmg = 140.0
			"pistol":
				ldmg = 17.0
			"drill":
				ldmg = 10.0 * tool_power("drill", 0.15)
			"laser":
				ldmg = 8.0 * tool_power("laser", 0.15)
			"chainsaw":
				ldmg = 15.0 * tool_power("chainsaw", 0.12)
			"thermite":
				ldmg = 11.0 * tool_power("thermite", 0.15)
			"crowbar":
				ldmg = 24.0 * tool_power("crowbar", 0.12)
			"ak":
				ldmg = 11.0 * tool_power("ak", 0.12)
		var lres: Dictionary = wl.damage_elevator(collider, tool, point, fwd, ldmg)
		Events.impact_fx.emit(point, normal, "hammer" if (tool == "hammer" or tool == "jack") else "laser", Color(0.72, 0.76, 0.8), tool == "hammer" or tool == "jack")
		Events.debris_burst.emit(point, [Color(0.42, 0.44, 0.46), Color(1.0, 0.78, 0.32), Color(0.24, 0.25, 0.27)], 4, 2.6)
		Sfx.play("hammer_hit" if (tool == "hammer" or tool == "mallet" or tool == "jack") else "debris", -5.0, 1.25 if tool == "mallet" else 0.9, 0.08, 0.05)
		Events.hitmarker.emit(tool)
		if bool(lres.get("destroyed", false)):
			Sfx.play("collapse", -2.0, 0.78, 0.12, 0.22)
		return true

	if collider.has_meta("voxel_world"):
		var vw: VoxelWorld = collider.get_meta("voxel_world")
		# --- динамический кластер (отвалившийся кусок) ---
		if collider is RigidBody3D and collider.has_meta("cluster_cells"):
			var cluster_color := Color(0.75, 0.75, 0.78)
			var mats: Dictionary = collider.get_meta("cluster_cells")
			if not mats.is_empty():
				var any_key = mats.keys()[0]
				cluster_color = VoxelMaterials.dust_color(mats[any_key])
			vw.hit_dynamic_cluster(collider, point, normal, fwd, tool)
			Events.impact_fx.emit(point, normal, tool, cluster_color, tool == "hammer")
			match tool:
				"hammer":
					Sfx.play("hammer_hit", -2.0, 1.0, 0.08, 0.03)
					Events.debris_burst.emit(point, [cluster_color, cluster_color.darkened(0.2)], 4, 3.0)
					Events.hitmarker.emit("hammer")
				"mallet":
					Sfx.play("hammer_hit", -5.0, 1.35, 0.08, 0.03)
					Events.debris_burst.emit(point, [cluster_color, cluster_color.darkened(0.2)], 3, 2.4)
					Events.hitmarker.emit("mallet")
				"pistol":
					Sfx.play("debris", -11.0, 1.6, 0.2, 0.05)
					Events.debris_burst.emit(point, [cluster_color, cluster_color.darkened(0.2)], 2, 2.4)
				"rpg":
					pass
				_:
					Sfx.play("debris", -13.0, 1.35, 0.2, 0.05)
			return true

		# --- статическая часть дома / забора / дерева ---
		var probe := vw.world_to_cell(point - normal * 0.06)
		var mat: int = int(vw.cells.get(probe, VoxelMaterials.Mat.BRICK))
		var col := VoxelMaterials.dust_color(mat)
		var count := 0
		match tool:
			"hammer":
				var htp := tool_power("hammer", 0.14)
				count = vw.carve_tool_impact(point - normal * 0.16, 0.42 * htp, "hammer", 0.28, 1.0, htp, true, false)
				Events.impact_fx.emit(point, normal, "hammer", col, true)
				Events.debris_burst.emit(point, [col, col.darkened(0.22), col.lightened(0.18)], 8, 3.6)
				if count > 0:
					Sfx.play("hammer_hit", -1.0, 1.0, 0.08, 0.03)
					if int(vw.last_break_mats.get(VoxelMaterials.Mat.GLASS, 0)) > 0 or mat == VoxelMaterials.Mat.GLASS:
						Sfx.play("glass", -2.0, 1.0, 0.08, 0.04)
					Events.hitmarker.emit("hammer")
				else:
					Sfx.play("hammer_hit", -7.0, 1.1, 0.08, 0.03)
			"mallet":
				var mtp := tool_power("mallet", 0.14)
				count = vw.carve_tool_impact(point - normal * 0.12, MALLET_RADIUS * mtp, "mallet", 0.3, 1.0, mtp, true, false)
				Events.impact_fx.emit(point, normal, "mallet", col, false)
				Events.debris_burst.emit(point, [col, col.darkened(0.22), col.lightened(0.18)], 5, 2.8)
				if count > 0:
					Sfx.play("hammer_hit", -5.0, 1.35, 0.08, 0.03)
					if int(vw.last_break_mats.get(VoxelMaterials.Mat.GLASS, 0)) > 0 or mat == VoxelMaterials.Mat.GLASS:
						Sfx.play("glass", -4.0, 1.15, 0.08, 0.04)
					Events.hitmarker.emit("mallet")
				else:
					Sfx.play("hammer_hit", -10.0, 1.4, 0.08, 0.03)
			"drill":
				# Дрель бурит ствол вдоль взгляда: каждый тик углубляет выработку, пока хватает энергии на материал.
				var dtp := tool_power("drill", 0.15)
				count = vw.carve_tool_bore(point - fwd * 0.04, fwd, 0.5, 0.2 * dtp, "drill", 1.0, dtp, true, false)
				Events.impact_fx.emit(point, normal, "drill", col, false)
				if count > 0:
					Events.debris_burst.emit(point, [col, col.darkened(0.22)], 2, 2.2)
					Sfx.play("debris", -14.0, 1.3, 0.25, 0.055)
					if int(vw.last_break_mats.get(VoxelMaterials.Mat.GLASS, 0)) > 0:
						Sfx.play("glass", -7.0, 1.15, 0.1, 0.08)
			"pistol":
				# Пуля с проникновением: навылет сквозь стекло/штукатурку/дерево, вязнет в кирпиче и бетоне.
				var ptp := tool_power("pistol", 0.15)
				count = vw.carve_tool_bore(point - fwd * 0.03, fwd, PISTOL_REACH, 0.16 * ptp, "pistol", 1.0, ptp, true, false)
				Events.impact_fx.emit(point, normal, "pistol", col, false)
				if count > 0:
					Events.debris_burst.emit(point, [col, col.darkened(0.22), col.lightened(0.15)], 3, 3.2)
					Sfx.play("debris", -10.0, 1.55, 0.2, 0.04)
					if int(vw.last_break_mats.get(VoxelMaterials.Mat.GLASS, 0)) > 0 or mat == VoxelMaterials.Mat.GLASS:
						Sfx.play("glass", -4.0, 1.2, 0.1, 0.05)
					Events.hitmarker.emit("pistol")
			"laser":
				# Лазер прожигает узкий канал вдоль луча; каждый тик углубляет его.
				var ltp := tool_power("laser", 0.15)
				count = vw.carve_tool_bore(point - fwd * 0.02, fwd, 0.6, 0.18 * ltp, "laser", 1.0, ltp, true, false)
				Events.impact_fx.emit(point, normal, "laser", Color(0.5, 0.95, 1.0), false)
				if count > 0:
					Events.debris_burst.emit(point, [Color(0.45, 0.9, 1.0), col, col.darkened(0.2)], 2, 2.0)
			"chainsaw":
				# Пила режет широкий канал вдоль взгляда: дерево берёт быстро, бетон — почти нет.
				var ctp := tool_power("chainsaw", 0.12)
				count = vw.carve_tool_bore(point - fwd * 0.06, fwd, 0.45, CHAINSAW_RADIUS * ctp, "chainsaw", 1.0, ctp, true, false)
				Events.impact_fx.emit(point, normal, "drill", Color(0.95, 0.72, 0.4), false)
				if count > 0:
					Events.debris_burst.emit(point, [col, col.darkened(0.25), Color(0.9, 0.72, 0.45)], 3, 2.6)
					Sfx.play("debris", -12.0, 1.45, 0.2, 0.04)
					Events.hitmarker.emit("chainsaw")
			"jack":
				var jtp := tool_power("jack", 0.14)
				count = vw.carve_tool_impact(point - normal * 0.2, JACK_RADIUS * jtp, "jack", 0.2, 1.0, jtp, true, false)
				Events.impact_fx.emit(point, normal, "hammer", col, true)
				Events.debris_burst.emit(point, [col, col.darkened(0.22), col.lightened(0.16)], 10, 4.4)
				if count > 0:
					Sfx.play("hammer_hit", -1.0, 0.72, 0.1, 0.05)
					if int(vw.last_break_mats.get(VoxelMaterials.Mat.GLASS, 0)) > 0 or mat == VoxelMaterials.Mat.GLASS:
						Sfx.play("glass", -3.0, 1.0, 0.08, 0.04)
					Events.hitmarker.emit("jack")
				else:
					Sfx.play("hammer_hit", -8.0, 0.8, 0.1, 0.05)
			"thermite":
				var lvl := tool_level("thermite")
				# Терморез прожигает канал в стене и поджигает всё вокруг.
				var ttp := tool_power("thermite", 0.15)
				count = vw.carve_tool_bore(point - fwd * 0.03, fwd, 0.35, THERMITE_RADIUS * ttp, "thermite", 1.0, ttp, true, false)
				Events.impact_fx.emit(point, normal, "laser", Color(1.0, 0.55, 0.2), false)
				if count > 0:
					Events.debris_burst.emit(point, [Color(1.0, 0.62, 0.25), Color(0.95, 0.35, 0.12), col], 3, 2.4)
					Sfx.play("debris", -12.0, 0.9, 0.2, 0.05)
				var fire_rad := 1.8 + 0.35 * float(lvl)
				if legend_mech("thermite") == "power_fire":
					fire_rad *= legend_param("thermite", "fire_radius", 1.4)
				vw.ignite_rays(point + normal * 0.28, fire_rad, 55)
			"crowbar":
				# Лом выбивает компактную выбоину: дерево и кирпич поддаются, бетон — хуже.
				var ctp3 := tool_power("crowbar", 0.12)
				count = vw.carve_tool_impact(point - normal * 0.12, 0.3 * ctp3, "crowbar", 0.26, 1.0, ctp3, true, false)
				Events.impact_fx.emit(point, normal, "mallet", col, false)
				Events.debris_burst.emit(point, [col, col.darkened(0.22), col.lightened(0.16)], 5, 2.8)
				if count > 0:
					Sfx.play("hammer_hit", -4.0, 1.45, 0.08, 0.04)
					if int(vw.last_break_mats.get(VoxelMaterials.Mat.GLASS, 0)) > 0 or mat == VoxelMaterials.Mat.GLASS:
						Sfx.play("glass", -4.0, 1.15, 0.08, 0.04)
					Events.hitmarker.emit("crowbar")
				else:
					Sfx.play("hammer_hit", -9.0, 1.5, 0.08, 0.04)
			"ak":
				# Автомат: короткая узкая очередь — каждый выстрел бурит небольшой канал.
				var atp := tool_power("ak", 0.12)
				count = vw.carve_tool_bore(point - fwd * 0.03, fwd, AK_REACH, 0.13 * atp, "ak", 1.0, atp, true, false)
				Events.impact_fx.emit(point, normal, "pistol", col, false)
				if count > 0:
					Events.debris_burst.emit(point, [col, col.darkened(0.22), col.lightened(0.15)], 3, 3.0)
					Sfx.play("debris", -11.0, 1.5, 0.2, 0.03)
					if int(vw.last_break_mats.get(VoxelMaterials.Mat.GLASS, 0)) > 0 or mat == VoxelMaterials.Mat.GLASS:
						Sfx.play("glass", -5.0, 1.2, 0.1, 0.05)
					Events.hitmarker.emit("ak")
		# Легендарный скин: особая механика инструмента (ударная волна, разрывные пули, поджог).
		_legend_voxel_extra(tool, vw, point, normal, col, count)
		return true

	# --- мебель и реквизит: ломаются ровно так же, как стены (те же радиусы, смещения, сила,
	#     энергия и уровни инструмента — параметры ниже совпадают с веткой стен выше) ---
	if collider.has_method("take_hit"):
		var car := collider as CarVehicle
		if car != null:
			# Машина ломается инструментами как стены/мебель (кузов, салон и колёса).
			var c_pow := tool_power(tool, 0.14)
			var c_removed: int = car.take_tool_hit(point, normal, fwd, tool, 1.0, c_pow)
			var fx_kind := "hammer"
			if tool == "drill" or tool == "chainsaw":
				fx_kind = "drill"
			elif tool == "laser" or tool == "thermite":
				fx_kind = "laser"
			elif tool == "pistol" or tool == "ak":
				fx_kind = "pistol"
			elif tool == "mallet":
				fx_kind = "mallet"
			Events.impact_fx.emit(point, normal, fx_kind, car.paint_color, tool == "hammer" or tool == "jack" or tool == "crowbar" or tool == "mallet")
			if c_removed > 0:
				Events.hitmarker.emit(tool)
				Sfx.play("hammer_hit" if tool == "hammer" or tool == "mallet" or tool == "jack" or tool == "crowbar" else "debris", -5.0, 1.05, 0.08, 0.04)
				Events.debris_burst.emit(point, [car.paint_color, car.paint_color.darkened(0.25)], 3, 2.4)
			else:
				Sfx.play("hammer_hit", -9.0, 1.3, 0.08, 0.04)
			return true
		var prop := collider as DestructibleProp
		var pcol := Color(0.8, 0.75, 0.65)
		if prop != null and not prop.debris_colors.is_empty():
			pcol = prop.debris_colors[0]
		match tool:
			"hammer":
				if prop != null:
					var htp2 := tool_power("hammer", 0.14)
					prop.take_tool_hit(point, normal, fwd, "hammer", 1.0, htp2)
				else:
					collider.take_hit(point, fwd, 60.0 * (0.85 + 0.15 * destruction_mult), "hammer", 0.0)
				Events.impact_fx.emit(point, normal, "hammer", pcol, true)
				Sfx.play("hammer_hit", -2.0, 1.05, 0.08, 0.03)
				Events.hitmarker.emit("hammer")
			"mallet":
				if prop != null:
					var mtp2 := tool_power("mallet", 0.14)
					prop.take_tool_hit(point, normal, fwd, "mallet", 1.0, mtp2)
				else:
					collider.take_hit(point, fwd, 26.0 * destruction_mult, "mallet", 0.0)
				Events.impact_fx.emit(point, normal, "mallet", pcol, false)
				Sfx.play("hammer_hit", -5.0, 1.35, 0.08, 0.03)
				Events.hitmarker.emit("mallet")
			"drill":
				if prop != null:
					var dtp2 := tool_power("drill", 0.15)
					prop.take_tool_hit(point, normal, fwd, "drill", 1.0, dtp2)
				else:
					collider.take_hit(point, fwd, 8.5 * tool_power("drill", 0.15), "drill", 0.0)
				Events.impact_fx.emit(point, normal, "drill", pcol, false)
			"pistol":
				if prop != null:
					var ptp2 := tool_power("pistol", 0.15)
					prop.take_tool_hit(point, normal, fwd, "pistol", 1.0, ptp2)
				else:
					collider.take_hit(point, fwd, 20.0 * tool_power("pistol", 0.15), "pistol", 0.0)
				Events.impact_fx.emit(point, normal, "pistol", pcol, false)
				Events.debris_burst.emit(point, [pcol, pcol.darkened(0.2)], 2, 2.4)
				Events.hitmarker.emit("pistol")
			"laser":
				if prop != null:
					var ltp2 := tool_power("laser", 0.15)
					prop.take_tool_hit(point, normal, fwd, "laser", 1.0, ltp2)
				else:
					collider.take_hit(point, fwd, 7.0 * tool_power("laser", 0.15), "laser", 0.0)
				Events.impact_fx.emit(point, normal, "laser", pcol, false)
			"chainsaw":
				if prop != null:
					var ctp2 := tool_power("chainsaw", 0.12)
					prop.take_tool_hit(point, normal, fwd, "chainsaw", 1.0, ctp2)
				else:
					collider.take_hit(point, fwd, 18.0 * tool_power("chainsaw", 0.12), "chainsaw", 0.0)
				Events.impact_fx.emit(point, normal, "drill", pcol, false)
				Events.debris_burst.emit(point, [pcol, pcol.darkened(0.2)], 2, 2.2)
				Events.hitmarker.emit("chainsaw")
			"jack":
				if prop != null:
					var jtp2 := tool_power("jack", 0.14)
					prop.take_tool_hit(point, normal, fwd, "jack", 1.0, jtp2)
				else:
					collider.take_hit(point, fwd, 48.0 * tool_power("jack", 0.14), "jack", 0.0)
				Events.impact_fx.emit(point, normal, "hammer", pcol, true)
				Sfx.play("hammer_hit", -3.0, 0.78, 0.08, 0.04)
				Events.hitmarker.emit("jack")
			"thermite":
				if prop != null:
					var ttp2 := tool_power("thermite", 0.15)
					prop.take_tool_hit(point, normal, fwd, "thermite", 1.0, ttp2)
				else:
					collider.take_hit(point, fwd, 12.0 * tool_power("thermite", 0.15), "thermite", 0.0)
				Events.impact_fx.emit(point, normal, "laser", pcol, false)
			"crowbar":
				if prop != null:
					var crp2 := tool_power("crowbar", 0.12)
					prop.take_tool_hit(point, normal, fwd, "crowbar", 1.0, crp2)
				else:
					collider.take_hit(point, fwd, 34.0 * tool_power("crowbar", 0.12), "crowbar", 0.0)
				Events.impact_fx.emit(point, normal, "mallet", pcol, false)
				Events.debris_burst.emit(point, [pcol, pcol.darkened(0.2)], 3, 2.4)
				Sfx.play("hammer_hit", -6.0, 1.45, 0.08, 0.04)
				Events.hitmarker.emit("crowbar")
			"ak":
				if prop != null:
					var akp2 := tool_power("ak", 0.12)
					prop.take_tool_hit(point, normal, fwd, "ak", 1.0, akp2)
				else:
					collider.take_hit(point, fwd, 12.5 * tool_power("ak", 0.12), "ak", 0.0)
				Events.impact_fx.emit(point, normal, "pistol", pcol, false)
				Events.debris_burst.emit(point, [pcol, pcol.darkened(0.2)], 2, 2.2)
				Events.hitmarker.emit("ak")
		return true

	# --- земля, бетонные плиты, бустовые платформы ---
	match tool:
		"hammer":
			Events.impact_fx.emit(point, normal, "hammer", Color(0.62, 0.62, 0.58), true)
			Events.debris_burst.emit(point, [Color(0.5, 0.5, 0.48), Color(0.65, 0.63, 0.58)], 3, 2.5)
			Sfx.play("hammer_hit", -7.0, 1.1, 0.08, 0.05)
			Events.hitmarker.emit("hammer")
		"mallet":
			Events.impact_fx.emit(point, normal, "mallet", Color(0.62, 0.62, 0.58), false)
			Events.debris_burst.emit(point, [Color(0.5, 0.5, 0.48)], 2, 2.0)
			Sfx.play("hammer_hit", -10.0, 1.35, 0.08, 0.05)
			Events.hitmarker.emit("mallet")
		"pistol":
			Events.impact_fx.emit(point, normal, "pistol", Color(0.62, 0.62, 0.6), false)
			Events.debris_burst.emit(point, [Color(0.5, 0.5, 0.48), Color(0.66, 0.64, 0.6)], 2, 2.2)
		"laser":
			Events.impact_fx.emit(point, normal, "laser", Color(0.5, 0.9, 1.0), false)
		_:
			Events.impact_fx.emit(point, normal, "drill", Color(0.62, 0.62, 0.62), false)
			Sfx.play("debris", -19.0, 1.5, 0.25, 0.06)
	return true
