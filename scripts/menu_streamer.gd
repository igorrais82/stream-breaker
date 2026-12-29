class_name MenuStreamer
extends Node3D
## Детализированные воксельные 3D-модельки стримеров для хаба и витрины магазина:
## - "hero": обычный парень в бирюзовом худи с детальным джетпаком за спиной, наушниками с микрофоном,
##   кроссовками со шнуровкой и кувалдой в правой руке; фирменная анимация — приветственное махание
##   левой рукой и подъёмы кувалды под бит.
## - "tokha": ГРОМ — оригинальный шоумен VibeStream: плотный парень в тёмном худи с жёлтой эмблемой-молнией, очках с золотой
##   оправой, золотой цепи и с золотым микрофоном; фирменная анимация — пританцовывает, подносит
##   микрофон ко рту, жестикулирует, а стёкла очков периодически бликуют.
## Модели собраны из десятков мелких блоков/цилиндров/сфер и имеют подвижные узлы (голова, руки, корпус).

## Высота подиума: стример стоит на верхней площадке, а не внутри платформы.
const BASE_Y := 0.115
## Точка хвата микрофона в правом кулаке (в системе координат локтя).
const MIC_GRIP := Vector3(0.005, -0.385, 0.06)

var _holder: Node3D
var _platform: Node3D
var _rig: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _elbow_l: Node3D
var _elbow_r: Node3D
var _mic: Node3D
var _glint: Node3D
var _prop_node: Node3D
var _led_mat: StandardMaterial3D
var _t := 0.0
var _variant := ""
var _showcase := true
var _show_platform := true
var _base_y := BASE_Y
var _platform_ring_mat: StandardMaterial3D


func _ready() -> void:
	_t = float(get_instance_id() % 100) * 0.13


func set_showcase(v: bool) -> void:
	_showcase = v


## Показывать ли подиум под ногами. В хабах (сюжет и песочница) он отключён —
## персонаж стоит прямо на земле; в магазине витрина остаётся с подиумом.
func set_platform_visible(v: bool) -> void:
	_show_platform = v
	_base_y = BASE_Y if v else 0.0
	if _platform != null and is_instance_valid(_platform):
		_platform.visible = v
	if _rig != null and is_instance_valid(_rig):
		_rig.position.y = _base_y


func get_variant() -> String:
	return _variant


func set_streamer(id: String) -> void:
	if id == _variant:
		return
	_variant = id
	_build(id)


func _clear() -> void:
	if _holder != null and is_instance_valid(_holder):
		_holder.visible = false
		_holder.queue_free()
	if _platform != null and is_instance_valid(_platform):
		_platform.visible = false
		_platform.queue_free()
	_holder = null
	_platform = null
	_rig = null
	_head = null
	_arm_l = null
	_arm_r = null
	_elbow_l = null
	_elbow_r = null
	_mic = null
	_glint = null
	_prop_node = null
	_led_mat = null


func _build(id: String) -> void:
	_clear()
	_holder = Node3D.new()
	_holder.name = "StreamerModel"
	add_child(_holder)
	var glow := Color(0.3, 0.9, 1.0)
	if id == "tokha":
		glow = Color(1.0, 0.8, 0.25)
	elif id == "engineer":
		glow = Color(1.0, 0.58, 0.22)
	elif id == "clipper":
		glow = Color(1.0, 0.36, 0.66)
	elif id == "builder":
		glow = Color(1.0, 0.55, 0.18)
	_build_platform(glow)
	_base_y = BASE_Y if _show_platform else 0.0
	if _platform != null:
		_platform.visible = _show_platform
	_rig = Node3D.new()
	_rig.name = "Rig"
	_rig.position = Vector3(0, _base_y, 0)
	_holder.add_child(_rig)
	if id == "tokha":
		_build_tokha()
	elif id == "engineer":
		_build_engineer()
	elif id == "clipper":
		_build_clipper()
	elif id == "builder":
		_build_builder()
	else:
		_build_hero()


# ====================================================================== ОБЩИЕ ХЕЛПЕРЫ

func _b(parent: Node3D, size: Vector3, pos: Vector3, color: Color, pattern: String = "noise", rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return PropKit.box(parent, size, pos, color, pattern, rot)


func _c(parent: Node3D, rt: float, rb: float, h: float, pos: Vector3, color: Color, pattern: String = "metal", rot: Vector3 = Vector3.ZERO, seg: int = 12) -> MeshInstance3D:
	return PropKit.cyl(parent, rt, rb, h, pos, color, pattern, rot, seg)


func _s(parent: Node3D, radius: float, pos: Vector3, color: Color, pattern: String = "noise", seg: int = 10) -> MeshInstance3D:
	return PropKit.sphere(parent, radius, pos, color, pattern)


func _glow_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, energy: float = 2.4, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _build_platform(glow: Color) -> void:
	_platform = Node3D.new()
	_platform.name = "Platform"
	add_child(_platform)
	# Многослойный подиум с болтами и неоновым кольцом.
	_c(_platform, 0.88, 0.98, 0.06, Vector3(0, 0.03, 0), Color(0.08, 0.09, 0.13), "metal", Vector3.ZERO, 32)
	_c(_platform, 0.84, 0.88, 0.035, Vector3(0, 0.075, 0), Color(0.16, 0.18, 0.24), "metal", Vector3.ZERO, 32)
	_c(_platform, 0.78, 0.8, 0.02, Vector3(0, 0.1, 0), Color(0.1, 0.12, 0.17), "metal", Vector3.ZERO, 32)
	_platform_ring_mat = StandardMaterial3D.new()
	_platform_ring_mat.albedo_color = glow
	_platform_ring_mat.emission_enabled = true
	_platform_ring_mat.emission = glow
	_platform_ring_mat.emission_energy_multiplier = 2.2
	_platform_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for rr in [[0.74, 0.8, 0.105], [0.84, 0.87, 0.085]]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = float(rr[0])
		tm.outer_radius = float(rr[1])
		tm.rings = 36
		tm.ring_segments = 6
		ring.mesh = tm
		ring.material_override = _platform_ring_mat
		ring.position = Vector3(0, float(rr[2]), 0)
		ring.scale = Vector3(1.0, 0.3, 1.0)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_platform.add_child(ring)
	for i in 8:
		var a := i * TAU / 8.0 + 0.2
		_b(_platform, Vector3(0.055, 0.03, 0.055), Vector3(cos(a) * 0.9, 0.065, sin(a) * 0.9), Color(0.42, 0.45, 0.5), "metal", Vector3(0, a, 0))
	# Лучи-шевроны на полу подиума.
	for i in 4:
		var a2 := i * TAU / 4.0 + PI * 0.25
		_glow_box(_platform, Vector3(0.16, 0.012, 0.035), Vector3(cos(a2) * 0.55, 0.115, sin(a2) * 0.55), glow.lerp(Color.WHITE, 0.25), 1.4, Vector3(0, -a2, 0))


func _shoe(parent: Node3D, sx: float, main: Color, sole: Color, accent: Color, lace: Color) -> void:
	# Кроссовок: подошва, рант, носок, пятка, язычок, шнуровка.
	_b(parent, Vector3(0.215, 0.045, 0.35), Vector3(sx, 0.025, 0.055), sole, "noise")
	_b(parent, Vector3(0.21, 0.06, 0.34), Vector3(sx, 0.078, 0.05), main, "noise")
	_b(parent, Vector3(0.2, 0.085, 0.25), Vector3(sx, 0.135, 0.0), main, "noise")
	_b(parent, Vector3(0.195, 0.06, 0.085), Vector3(sx, 0.1, 0.19), main.lightened(0.12), "noise")
	_b(parent, Vector3(0.185, 0.095, 0.065), Vector3(sx, 0.13, -0.105), accent, "noise")
	_b(parent, Vector3(0.11, 0.055, 0.06), Vector3(sx, 0.185, 0.055), accent.lightened(0.1), "noise")
	for i in 3:
		_b(parent, Vector3(0.12, 0.016, 0.022), Vector3(sx, 0.165 + i * 0.012, 0.055 + i * 0.03), lace, "fabric")
	_b(parent, Vector3(0.035, 0.02, 0.035), Vector3(sx + 0.06, 0.15, 0.135), accent, "noise")
	_b(parent, Vector3(0.035, 0.02, 0.035), Vector3(sx - 0.06, 0.15, 0.135), accent, "noise")


func _hand(parent: Node3D, pos: Vector3, skin: Color, side: float, spread: float = 0.0) -> void:
	# Кисть с четырьмя пальцами и большим пальцем (side: -1 для левой, +1 для правой).
	_b(parent, Vector3(0.135, 0.12, 0.15), pos, skin, "noise")
	for i in 4:
		_b(parent, Vector3(0.027, 0.085, 0.045), pos + Vector3(-0.045 + i * 0.03, -0.095, 0.02), skin.lightened(0.04), "noise", Vector3(0.12 + i * 0.03, 0, 0))
	_b(parent, Vector3(0.045, 0.07, 0.055), pos + Vector3(side * 0.08, -0.035, 0.045), skin.darkened(0.06), "noise", Vector3(0.25, 0, side * (0.45 + spread)))


# ====================================================================== ГЕРОЙ (детализированная модель + фирменная анимация)

func _build_hero() -> void:
	var r := _rig
	var teal := Color(0.1, 0.42, 0.47)
	var teal_l := Color(0.16, 0.55, 0.6)
	var teal_d := Color(0.07, 0.28, 0.32)
	var jeans := Color(0.18, 0.21, 0.3)
	var jeans_d := Color(0.12, 0.15, 0.22)
	var jeans_l := Color(0.23, 0.27, 0.37)
	var skin := Color(0.8, 0.62, 0.5)
	var skin_d := Color(0.68, 0.51, 0.4)
	var hair := Color(0.2, 0.13, 0.08)
	var hair_l := Color(0.31, 0.21, 0.13)
	var dark := Color(0.08, 0.085, 0.1)
	var metal := Color(0.33, 0.36, 0.41)
	var metal_l := Color(0.52, 0.56, 0.62)
	var metal_d := Color(0.19, 0.21, 0.25)
	var shoe := Color(0.86, 0.86, 0.83)
	var sole := Color(0.3, 0.3, 0.33)
	var yellow := Color(0.94, 0.74, 0.24)
	var white := Color(0.93, 0.93, 0.9)

	# --- Ноги, джинсы, кроссовки ---
	for sx in [-1.0, 1.0]:
		_b(r, Vector3(0.19, 0.66, 0.23), Vector3(sx * 0.13, 0.43, 0), jeans, "fabric")
		_b(r, Vector3(0.014, 0.58, 0.02), Vector3(sx * 0.228, 0.43, 0.02), jeans_d, "noise")
		_b(r, Vector3(0.15, 0.13, 0.02), Vector3(sx * 0.13, 0.4, 0.118), jeans_l, "fabric")
		_b(r, Vector3(0.2, 0.06, 0.24), Vector3(sx * 0.13, 0.125, 0), jeans_d, "fabric")
		# задний карман
		_b(r, Vector3(0.11, 0.1, 0.02), Vector3(sx * 0.13, 0.86, -0.148), jeans_d, "fabric")
		_shoe(r, sx * 0.13, shoe, sole, teal_d, Color(0.95, 0.95, 0.95))

	# --- Таз, ремень, цепочка ---
	_b(r, Vector3(0.44, 0.23, 0.26), Vector3(0, 0.9, 0), jeans, "fabric")
	_b(r, Vector3(0.465, 0.055, 0.275), Vector3(0, 1.005, 0), Color(0.13, 0.11, 0.1), "noise")
	_b(r, Vector3(0.075, 0.06, 0.03), Vector3(0, 1.005, 0.142), yellow, "metal")
	_b(r, Vector3(0.045, 0.03, 0.036), Vector3(0, 1.005, 0.145), Color(0.35, 0.27, 0.1), "metal")
	for lx in [-0.17, -0.07, 0.07, 0.17]:
		_b(r, Vector3(0.03, 0.075, 0.02), Vector3(lx, 1.005, 0.142), jeans_d, "fabric")
	for i in 4:
		_b(r, Vector3(0.032, 0.032, 0.032), Vector3(0.225, 0.93 - i * 0.032, 0.065 - i * 0.012), metal_l if i % 2 == 0 else yellow, "metal", Vector3(0, 0, 0.6))

	# --- Торс в худи ---
	_b(r, Vector3(0.5, 0.56, 0.32), Vector3(0, 1.27, 0), teal, "fabric")
	_b(r, Vector3(0.54, 0.13, 0.335), Vector3(0, 1.5, 0), teal_l, "fabric")
	_b(r, Vector3(0.03, 0.52, 0.3), Vector3(-0.26, 1.27, 0), teal_d, "fabric")
	_b(r, Vector3(0.03, 0.52, 0.3), Vector3(0.26, 1.27, 0), teal_d, "fabric")
	_b(r, Vector3(0.52, 0.065, 0.34), Vector3(0, 0.99, 0), teal_d, "fabric")
	for i in 7:
		_b(r, Vector3(0.012, 0.05, 0.345), Vector3(-0.2 + i * 0.066, 0.99, 0), teal_d.darkened(0.1), "fabric")
	# карман-кенгуру со швами
	_b(r, Vector3(0.3, 0.17, 0.035), Vector3(0, 1.13, 0.17), teal_d, "fabric")
	_b(r, Vector3(0.33, 0.03, 0.045), Vector3(0, 1.215, 0.168), teal_l, "fabric")
	_b(r, Vector3(0.018, 0.15, 0.042), Vector3(0, 1.13, 0.172), teal_d.darkened(0.15), "fabric")
	_b(r, Vector3(0.02, 0.12, 0.02), Vector3(-0.17, 1.15, 0.17), teal_l, "fabric", Vector3(0, 0, 0.35))
	_b(r, Vector3(0.02, 0.12, 0.02), Vector3(0.17, 1.15, 0.17), teal_l, "fabric", Vector3(0, 0, -0.35))
	# жёлтый пиксельный принт на груди (молния/смайл из кубиков)
	_b(r, Vector3(0.075, 0.075, 0.025), Vector3(-0.09, 1.42, 0.166), yellow, "fabric")
	_b(r, Vector3(0.05, 0.05, 0.027), Vector3(-0.02, 1.37, 0.166), yellow, "fabric")
	_b(r, Vector3(0.075, 0.05, 0.025), Vector3(0.05, 1.42, 0.166), white, "fabric")
	_b(r, Vector3(0.04, 0.045, 0.027), Vector3(0.115, 1.45, 0.166), yellow, "fabric")
	# шнурки капюшона с металлическими наконечниками
	for sx in [-1.0, 1.0]:
		_b(r, Vector3(0.022, 0.24, 0.022), Vector3(sx * 0.065, 1.36, 0.17), white, "fabric", Vector3(0.06, 0, sx * 0.05))
		_b(r, Vector3(0.032, 0.045, 0.032), Vector3(sx * 0.07, 1.225, 0.176), yellow, "metal")
	# капюшон за шеей
	_b(r, Vector3(0.42, 0.19, 0.2), Vector3(0, 1.55, -0.15), teal_d, "fabric")
	_b(r, Vector3(0.34, 0.09, 0.16), Vector3(0, 1.615, -0.1), teal_l, "fabric")
	_b(r, Vector3(0.44, 0.07, 0.23), Vector3(0, 1.635, -0.07), teal_d, "fabric", Vector3(0.18, 0, 0))
	# лямки джетпака на груди
	for sx in [-1.0, 1.0]:
		_b(r, Vector3(0.06, 0.32, 0.02), Vector3(sx * 0.17, 1.37, 0.166), dark, "fabric", Vector3(0, 0, sx * 0.06))
		_b(r, Vector3(0.075, 0.05, 0.032), Vector3(sx * 0.176, 1.25, 0.172), metal_l, "metal")

	# --- Детальный реактивный рюкзак на спине ---
	_b(r, Vector3(0.35, 0.42, 0.08), Vector3(0, 1.28, -0.2), metal_d, "metal")
	_b(r, Vector3(0.3, 0.4, 0.16), Vector3(0, 1.27, -0.3), metal, "metal")
	_b(r, Vector3(0.32, 0.075, 0.18), Vector3(0, 1.49, -0.3), dark, "fabric")
	_b(r, Vector3(0.32, 0.055, 0.185), Vector3(0, 1.06, -0.3), yellow, "metal")
	_b(r, Vector3(0.2, 0.035, 0.04), Vector3(0, 1.545, -0.3), dark, "fabric")
	for sx in [-1.0, 1.0]:
		_c(r, 0.075, 0.075, 0.42, Vector3(sx * 0.19, 1.27, -0.33), metal_l, "metal", Vector3.ZERO, 12)
		_c(r, 0.082, 0.082, 0.05, Vector3(sx * 0.19, 1.5, -0.33), metal_d, "metal", Vector3.ZERO, 12)
		_c(r, 0.08, 0.08, 0.035, Vector3(sx * 0.19, 1.37, -0.33), yellow, "metal", Vector3.ZERO, 12)
		_c(r, 0.08, 0.08, 0.035, Vector3(sx * 0.19, 1.18, -0.33), yellow, "metal", Vector3.ZERO, 12)
		_c(r, 0.07, 0.085, 0.09, Vector3(sx * 0.19, 1.01, -0.33), metal_d, "metal", Vector3.ZERO, 12)
		_glow_box(r, Vector3(0.1, 0.018, 0.1), Vector3(sx * 0.19, 0.962, -0.33), Color(1.0, 0.55, 0.2), 3.2)
		# шланги к корпусу
		for k in 3:
			_b(r, Vector3(0.045, 0.045, 0.09), Vector3(sx * (0.17 - k * 0.035), 1.47 + k * 0.018, -0.2 + k * 0.03), dark, "fabric", Vector3(0.3, sx * 0.3, 0))
	# приборная панель: датчики и вентиляция
	_b(r, Vector3(0.055, 0.055, 0.025), Vector3(-0.07, 1.39, -0.215), yellow, "glow")
	_b(r, Vector3(0.03, 0.03, 0.03), Vector3(0.04, 1.39, -0.215), Color(0.9, 0.25, 0.2), "glow")
	for k in 3:
		_b(r, Vector3(0.13, 0.018, 0.02), Vector3(0, 1.2 + k * 0.035, -0.215), dark, "noise")

	# --- Голова (подвижный узел) ---
	_head = Node3D.new()
	_head.name = "HeadPivot"
	_head.position = Vector3(0, 1.62, 0)
	r.add_child(_head)
	_b(_head, Vector3(0.14, 0.12, 0.14), Vector3(0, 0.02, 0), skin_d, "noise")
	_b(_head, Vector3(0.3, 0.3, 0.29), Vector3(0, 0.2, 0), skin, "noise")
	_b(_head, Vector3(0.265, 0.09, 0.265), Vector3(0, 0.065, 0.008), skin_d, "noise")
	_b(_head, Vector3(0.045, 0.09, 0.07), Vector3(-0.16, 0.2, 0), skin_d, "noise")
	_b(_head, Vector3(0.045, 0.09, 0.07), Vector3(0.16, 0.2, 0), skin_d, "noise")
	_b(_head, Vector3(0.048, 0.065, 0.055), Vector3(0, 0.18, 0.16), skin_d, "noise")
	for sx in [-1.0, 1.0]:
		_b(_head, Vector3(0.062, 0.048, 0.02), Vector3(sx * 0.076, 0.228, 0.145), white, "noise")
		_b(_head, Vector3(0.03, 0.036, 0.024), Vector3(sx * 0.073, 0.224, 0.152), dark, "noise")
		_b(_head, Vector3(0.072, 0.022, 0.022), Vector3(sx * 0.077, 0.272, 0.148), hair, "noise", Vector3(0, 0, sx * 0.1))
		_b(_head, Vector3(0.022, 0.03, 0.022), Vector3(sx * 0.048, 0.128, 0.15), Color(0.45, 0.25, 0.22), "noise")
		# наушники: чашки, амбушюры, LED
		_b(_head, Vector3(0.075, 0.18, 0.2), Vector3(sx * 0.185, 0.2, 0.0), dark, "noise")
		_b(_head, Vector3(0.045, 0.14, 0.16), Vector3(sx * 0.225, 0.2, 0.0), metal, "metal")
		_b(_head, Vector3(0.03, 0.07, 0.07), Vector3(sx * 0.25, 0.2, 0.02), Color(0.16, 0.55, 0.62), "noise")
	_b(_head, Vector3(0.075, 0.02, 0.02), Vector3(0, 0.112, 0.152), Color(0.42, 0.23, 0.2), "noise")
	# дуга наушников
	_b(_head, Vector3(0.24, 0.05, 0.085), Vector3(0, 0.465, 0.0), dark, "noise")
	_b(_head, Vector3(0.07, 0.075, 0.085), Vector3(-0.155, 0.435, 0.0), dark, "noise")
	_b(_head, Vector3(0.07, 0.075, 0.085), Vector3(0.155, 0.435, 0.0), dark, "noise")
	_b(_head, Vector3(0.1, 0.02, 0.1), Vector3(0, 0.495, 0.0), metal_l, "metal")
	for i in 5:
		_b(_head, Vector3(0.03, 0.022, 0.03), Vector3(-0.08 + i * 0.04, 0.492, 0.0), Color(0.16, 0.55, 0.62), "noise")
	# микрофонная гарнитура у левой чашки
	_b(_head, Vector3(0.028, 0.028, 0.12), Vector3(-0.21, 0.15, 0.09), dark, "noise", Vector3(0.35, 0, 0))
	_b(_head, Vector3(0.028, 0.028, 0.1), Vector3(-0.15, 0.12, 0.165), dark, "noise", Vector3(0, 0.75, 0))
	_b(_head, Vector3(0.05, 0.05, 0.05), Vector3(-0.105, 0.108, 0.19), yellow, "noise")
	# волосы: объёмная укладка с чёлкой
	_b(_head, Vector3(0.33, 0.13, 0.32), Vector3(0, 0.375, -0.01), hair, "noise")
	_b(_head, Vector3(0.3, 0.075, 0.06), Vector3(0, 0.33, 0.142), hair, "noise")
	_b(_head, Vector3(0.26, 0.075, 0.085), Vector3(0.025, 0.43, 0.115), hair_l, "noise", Vector3(-0.25, 0, -0.08))
	_b(_head, Vector3(0.08, 0.06, 0.07), Vector3(-0.095, 0.405, 0.135), hair, "noise", Vector3(-0.3, 0.2, 0.2))
	_b(_head, Vector3(0.07, 0.055, 0.065), Vector3(0.115, 0.405, 0.13), hair, "noise", Vector3(-0.3, -0.15, -0.25))
	_b(_head, Vector3(0.065, 0.055, 0.075), Vector3(0.0, 0.395, 0.155), hair_l, "noise", Vector3(-0.35, 0.05, 0.1))
	_b(_head, Vector3(0.06, 0.17, 0.25), Vector3(-0.158, 0.27, -0.015), hair, "noise")
	_b(_head, Vector3(0.06, 0.17, 0.25), Vector3(0.158, 0.27, -0.015), hair, "noise")
	_b(_head, Vector3(0.32, 0.21, 0.075), Vector3(0, 0.27, -0.148), hair, "noise")
	# светодиод на наушнике (пульсирует в анимации)
	var led := _glow_box(_head, Vector3(0.02, 0.05, 0.05), Vector3(-0.268, 0.2, 0.03), Color(0.3, 0.9, 1.0), 2.6)
	_led_mat = led.material_override as StandardMaterial3D

	# --- Руки: плечо + локоть (подвижные узлы, руки не проходят сквозь корпус) ---
	_arm_l = _build_hero_arm(r, -1.0, teal, teal_d, teal_l, skin, yellow)
	_arm_r = _build_hero_arm(r, 1.0, teal, teal_d, teal_l, skin, yellow)
	# Кувалда в правой руке: рукоять зажата в кулаке, головка развёрнута поперёк (вдоль глубины) и смотрит наружу.
	var hammer := Node3D.new()
	hammer.name = "Hammer"
	# Сначала поворачиваем головку поперёк (длинная ось — вдоль глубины), затем наклоняем рукоять наружу от корпуса.
	hammer.transform = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), -0.42) * Basis(Vector3(0.0, 1.0, 0.0), deg_to_rad(65.0)), Vector3(0.02, -0.40, 0.085))
	_elbow_r.add_child(hammer)
	# рукоять: комель внизу (y -0.15), головка наверху (y 0.6); кулак обхватывает рукоять около нуля
	_c(hammer, 0.026, 0.034, 0.74, Vector3(0, 0.22, 0), Color(0.68, 0.53, 0.36), "wood", Vector3.ZERO, 14)
	for i in 3:
		_c(hammer, 0.032, 0.033, 0.022, Vector3(0, -0.07 + i * 0.04, 0), Color(0.48, 0.36, 0.24), "fabric", Vector3.ZERO, 12)
	_c(hammer, 0.036, 0.04, 0.045, Vector3(0, -0.16, 0), Color(0.4, 0.3, 0.2), "wood", Vector3.ZERO, 12)
	_b(hammer, Vector3(0.05, 0.05, 0.05), Vector3(0, 0.52, 0), Color(0.76, 0.6, 0.42), "wood")
	var hy := 0.6
	_b(hammer, Vector3(0.34, 0.16, 0.17), Vector3(0, hy, 0), Color(0.23, 0.25, 0.29), "metal")
	_b(hammer, Vector3(0.085, 0.185, 0.19), Vector3(-0.21, hy, 0), Color(0.23, 0.25, 0.29), "metal")
	_b(hammer, Vector3(0.085, 0.178, 0.19), Vector3(0.21, hy, 0), Color(0.32, 0.34, 0.38), "metal")
	_b(hammer, Vector3(0.32, 0.032, 0.13), Vector3(0, hy + 0.09, 0), Color(0.42, 0.45, 0.5), "metal")
	_b(hammer, Vector3(0.32, 0.03, 0.13), Vector3(0, hy - 0.09, 0), Color(0.13, 0.14, 0.17), "metal")
	_b(hammer, Vector3(0.02, 0.16, 0.172), Vector3(-0.262, hy, 0), Color(0.5, 0.53, 0.58), "metal")
	_b(hammer, Vector3(0.02, 0.15, 0.165), Vector3(0.262, hy, 0), Color(0.4, 0.42, 0.47), "metal")
	for p in [Vector3(-0.1, hy + 0.04, 0.087), Vector3(0.04, hy - 0.03, 0.087), Vector3(0.12, hy + 0.02, 0.087), Vector3(-0.04, hy - 0.01, -0.087), Vector3(0.1, hy + 0.05, -0.087)]:
		_b(hammer, Vector3(0.05, 0.03, 0.012), p, Color(0.44, 0.47, 0.52), "metal")
	# Стартовая поза: руки опущены и слегка разведены наружу, кувалда стоит вертикально в кулаке.
	_arm_l.rotation = Vector3(-0.05, 0.0, -0.14)
	_elbow_l.rotation = Vector3(0.0, 0.0, -0.12)
	_arm_r.rotation = Vector3(-0.04, 0.0, 0.12)
	_elbow_r.rotation = Vector3(-0.12, 0.0, 0.04)


## Собирает руку героя из двух сегментов: плечо -> верхняя часть рукава -> локоть -> предплечье -> кисть.
## side: -1 — левая рука, +1 — правая.
func _build_hero_arm(r: Node3D, side: float, teal: Color, teal_d: Color, teal_l: Color, skin: Color, accent: Color) -> Node3D:
	var shoulder := Node3D.new()
	shoulder.name = "ArmL" if side < 0.0 else "ArmR"
	shoulder.position = Vector3(side * 0.335, 1.475, 0.0)
	r.add_child(shoulder)
	_b(shoulder, Vector3(0.185, 0.06, 0.215), Vector3(side * 0.0, -0.035, 0), teal, "fabric")
	_b(shoulder, Vector3(0.175, 0.26, 0.205), Vector3(side * 0.005, -0.16, 0), teal, "fabric")
	var elbow := Node3D.new()
	elbow.name = "ElbowL" if side < 0.0 else "ElbowR"
	elbow.position = Vector3(0.0, -0.295, 0.0)
	shoulder.add_child(elbow)
	_b(elbow, Vector3(0.182, 0.05, 0.212), Vector3(side * 0.005, -0.01, 0), teal_d, "fabric")
	_b(elbow, Vector3(0.155, 0.23, 0.185), Vector3(side * 0.005, -0.125, 0.008), teal, "fabric")
	_b(elbow, Vector3(0.17, 0.05, 0.2), Vector3(side * 0.005, -0.24, 0.01), teal_d, "fabric")
	if side < 0.0:
		# жёлтая манжета-резинка на левом запястье
		_b(elbow, Vector3(0.175, 0.04, 0.205), Vector3(side * 0.005, -0.272, 0.01), accent, "fabric")
	_hand(elbow, Vector3(side * 0.005, -0.335, 0.025), skin, side)
	if side < 0.0:
		_elbow_l = elbow
	else:
		_elbow_r = elbow
	return shoulder


func _anim_hero(_delta: float) -> void:
	var t := _t
	# Лёгкий ритм: пружинка корпуса и покачивание.
	var beat := absf(sin(t * 3.0))
	_rig.position = Vector3(sin(t * 1.5) * 0.012, _base_y + beat * 0.025, 0.0)
	_rig.rotation = Vector3(0.0, sin(t * 0.8) * 0.14, sin(t * 1.5) * 0.025)
	# Голова осматривает чат и кивает.
	_head.rotation = Vector3(sin(t * 3.0) * 0.03 + 0.015, sin(t * 1.25) * 0.24, sin(t * 1.7) * 0.04)
	# Левая рука: приветственное махание. Плечо отводится НАРУЖУ (отрицательный Z), локоть поднимает предплечье вверх —
	# рука всё время снаружи корпуса и не проходит сквозь голову/торс.
	var wave_ph := fmod(t, 4.4) / 4.4
	var wave := smoothstep(0.04, 0.2, wave_ph) * (1.0 - smoothstep(0.7, 0.86, wave_ph))
	var wave_osc := sin(t * 9.5) * wave
	_arm_l.rotation = Vector3(-0.05 - wave * 0.12, 0.0, -0.14 - wave * 1.18)
	_elbow_l.rotation = Vector3(0.0, 0.0, -0.12 - wave * 1.55 - wave_osc * 0.28)
	# Правая рука с кувалдой: слегка приподнимает её под бит; кувалда зажата в кулаке и движется вместе с предплечьем.
	var pump_ph := fmod(t + 1.1, 3.0) / 3.0
	var pump := smoothstep(0.06, 0.22, pump_ph) * (1.0 - smoothstep(0.52, 0.82, pump_ph))
	_arm_r.rotation = Vector3(-0.04 - pump * 0.14, 0.0, 0.12 + pump * 0.2)
	_elbow_r.rotation = Vector3(-0.12 - pump * 0.16, 0.0, 0.04)
	if _led_mat != null:
		_led_mat.emission_energy_multiplier = 2.2 + 1.4 * (0.5 + 0.5 * sin(t * 5.0))


# ====================================================================== ГРОМ (детализированная модель + фирменная анимация; id "tokha" — для совместимости сохранений)

func _build_tokha() -> void:
	var r := _rig
	var hoodie := Color(0.11, 0.115, 0.15)
	var hoodie_l := Color(0.17, 0.175, 0.23)
	var hoodie_d := Color(0.07, 0.075, 0.1)
	var jeans := Color(0.15, 0.17, 0.23)
	var jeans_d := Color(0.1, 0.12, 0.17)
	var jeans_l := Color(0.2, 0.22, 0.3)
	var skin := Color(0.82, 0.63, 0.5)
	var skin_d := Color(0.7, 0.52, 0.41)
	var skin_l := Color(0.88, 0.7, 0.57)
	# Светлые (блонд) волосы Грома — ярко выделяются на фоне тёмного худи.
	var hair := Color(0.84, 0.74, 0.47)
	var hair_l := Color(0.97, 0.9, 0.66)
	var brow := Color(0.6, 0.48, 0.28)
	var stubble := Color(0.5, 0.4, 0.3)
	var gold := Color(0.98, 0.8, 0.28)
	var gold_d := Color(0.75, 0.56, 0.15)
	var dark := Color(0.06, 0.06, 0.08)
	var white := Color(0.93, 0.93, 0.9)
	var shoe := Color(0.86, 0.86, 0.84)
	var sole := Color(0.32, 0.32, 0.35)
	var lens := Color(0.56, 0.75, 0.87)

	# --- Ноги, джинсы, кроссовки ---
	for sx in [-1.0, 1.0]:
		_b(r, Vector3(0.215, 0.64, 0.255), Vector3(sx * 0.155, 0.43, 0), jeans, "fabric")
		_b(r, Vector3(0.016, 0.56, 0.022), Vector3(sx * 0.266, 0.43, 0.02), jeans_d, "noise")
		_b(r, Vector3(0.17, 0.13, 0.022), Vector3(sx * 0.155, 0.39, 0.13), jeans_l, "fabric")
		_b(r, Vector3(0.222, 0.065, 0.262), Vector3(sx * 0.155, 0.13, 0), jeans_d, "fabric")
		_b(r, Vector3(0.12, 0.1, 0.022), Vector3(sx * 0.155, 0.86, -0.163), jeans_d, "fabric")
		_shoe(r, sx * 0.155, shoe, sole, gold_d, white)

	# --- Широкий таз, ремень с золотой бляхой ---
	_b(r, Vector3(0.56, 0.26, 0.34), Vector3(0, 0.9, 0), jeans, "fabric")
	_b(r, Vector3(0.585, 0.06, 0.355), Vector3(0, 1.005, 0), dark, "noise")
	_b(r, Vector3(0.09, 0.075, 0.03), Vector3(0, 1.005, 0.185), gold, "metal")
	_b(r, Vector3(0.05, 0.035, 0.036), Vector3(0, 1.005, 0.188), gold_d, "metal")
	for lx in [-0.21, -0.1, 0.1, 0.21]:
		_b(r, Vector3(0.035, 0.085, 0.022), Vector3(lx, 1.005, 0.185), jeans_d, "fabric")

	# --- Крупный торс в тёмном худи + пузо ---
	_b(r, Vector3(0.68, 0.6, 0.42), Vector3(0, 1.28, 0), hoodie, "fabric")
	_b(r, Vector3(0.57, 0.36, 0.16), Vector3(0, 1.13, 0.24), hoodie, "fabric")
	_b(r, Vector3(0.5, 0.26, 0.1), Vector3(0, 1.1, 0.3), hoodie_l, "fabric")
	_b(r, Vector3(0.3, 0.07, 0.03), Vector3(0, 1.02, 0.34), hoodie_d, "fabric")
	_b(r, Vector3(0.7, 0.08, 0.44), Vector3(0, 0.99, 0), hoodie_d, "fabric")
	for i in 9:
		_b(r, Vector3(0.014, 0.065, 0.445), Vector3(-0.31 + i * 0.0775, 0.99, 0), hoodie_d.darkened(0.12), "fabric")
	_b(r, Vector3(0.74, 0.15, 0.45), Vector3(0, 1.52, 0), hoodie_l, "fabric")
	_b(r, Vector3(0.035, 0.56, 0.43), Vector3(-0.355, 1.28, 0), hoodie_d, "fabric")
	_b(r, Vector3(0.035, 0.56, 0.43), Vector3(0.355, 1.28, 0), hoodie_d, "fabric")
	# Оригинальная эмблема ГРОМА на груди: жёлтая молния и две звезды-искры.
	_b(r, Vector3(0.11, 0.07, 0.028), Vector3(0.03, 1.5, 0.22), gold, "fabric")
	_b(r, Vector3(0.1, 0.07, 0.03), Vector3(-0.025, 1.44, 0.222), gold_d, "fabric")
	_b(r, Vector3(0.09, 0.07, 0.032), Vector3(0.015, 1.38, 0.224), gold, "fabric")
	_b(r, Vector3(0.05, 0.03, 0.034), Vector3(0.03, 1.5, 0.226), white, "fabric")
	for px in [-1.0, 1.0]:
		_b(r, Vector3(0.075, 0.075, 0.028), Vector3(px * 0.2, 1.47, 0.218), gold, "fabric")
		_b(r, Vector3(0.045, 0.045, 0.032), Vector3(px * 0.2, 1.47, 0.222), gold_d, "fabric")
		_b(r, Vector3(0.028, 0.028, 0.034), Vector3(px * 0.2, 1.47, 0.226), white, "fabric")
	_b(r, Vector3(0.3, 0.03, 0.03), Vector3(0, 1.31, 0.22), gold, "fabric")
	_b(r, Vector3(0.16, 0.024, 0.032), Vector3(0.02, 1.285, 0.22), white, "fabric")
	# карман-кенгуру и шнурки
	_b(r, Vector3(0.42, 0.15, 0.035), Vector3(0, 1.08, 0.33), hoodie_d, "fabric")
	_b(r, Vector3(0.45, 0.03, 0.04), Vector3(0, 1.155, 0.33), hoodie_l, "fabric")
	for sx in [-1.0, 1.0]:
		_b(r, Vector3(0.028, 0.25, 0.028), Vector3(sx * 0.085, 1.4, 0.224), gold, "fabric", Vector3(0.08, 0, sx * 0.06))
		_b(r, Vector3(0.042, 0.05, 0.042), Vector3(sx * 0.092, 1.265, 0.232), gold, "metal")
	# капюшон
	_b(r, Vector3(0.55, 0.2, 0.24), Vector3(0, 1.58, -0.19), hoodie_d, "fabric")
	_b(r, Vector3(0.46, 0.1, 0.18), Vector3(0, 1.65, -0.13), hoodie_l, "fabric")
	_b(r, Vector3(0.58, 0.08, 0.27), Vector3(0, 1.66, -0.09), hoodie_d, "fabric", Vector3(0.2, 0, 0))
	# золотая цепь (звенья) с крупным кулоном
	for i in 7:
		var k := float(i) - 3.0
		var cy := 1.6 - 0.055 * (1.0 - absf(k) / 3.6)
		_b(r, Vector3(0.055, 0.055, 0.045), Vector3(k * 0.085, cy, 0.215), gold if i % 2 == 0 else gold_d, "metal", Vector3(0, 0, 0.78 * (1.0 if i < 3 else -1.0)))
	# цепь уходит за шею
	for sx in [-1.0, 1.0]:
		_b(r, Vector3(0.055, 0.05, 0.06), Vector3(sx * 0.29, 1.6, 0.12), gold, "metal", Vector3(0, sx * 0.7, sx * 0.7))
		_b(r, Vector3(0.05, 0.07, 0.2), Vector3(sx * 0.32, 1.6, 0.0), gold_d, "metal", Vector3(0, sx * 0.4, 0))
	_b(r, Vector3(0.1, 0.11, 0.04), Vector3(0, 1.5, 0.24), gold, "metal")
	_b(r, Vector3(0.07, 0.07, 0.046), Vector3(0, 1.495, 0.243), gold_d, "metal", Vector3(0, 0, 0.78))

	# --- Голова (подвижный узел) ---
	_head = Node3D.new()
	_head.name = "HeadPivot"
	_head.position = Vector3(0, 1.64, 0)
	r.add_child(_head)
	_b(_head, Vector3(0.2, 0.12, 0.2), Vector3(0, 0.02, 0), skin_d, "noise")
	_b(_head, Vector3(0.35, 0.32, 0.34), Vector3(0, 0.21, 0), skin, "noise")
	_b(_head, Vector3(0.31, 0.1, 0.3), Vector3(0, 0.065, 0.02), skin_d, "noise")
	_b(_head, Vector3(0.26, 0.07, 0.2), Vector3(0, 0.0, 0.06), skin_d, "noise")
	# пухлые щёки и нос
	_b(_head, Vector3(0.075, 0.11, 0.1), Vector3(-0.165, 0.17, 0.09), skin_l, "noise")
	_b(_head, Vector3(0.075, 0.11, 0.1), Vector3(0.165, 0.17, 0.09), skin_l, "noise")
	_b(_head, Vector3(0.06, 0.065, 0.07), Vector3(0, 0.175, 0.185), skin_l, "noise")
	_b(_head, Vector3(0.07, 0.035, 0.03), Vector3(0, 0.155, 0.205), skin_d, "noise")
	# уши
	for sx in [-1.0, 1.0]:
		_b(_head, Vector3(0.055, 0.11, 0.085), Vector3(sx * 0.2, 0.2, 0.0), skin_d, "noise")
		_b(_head, Vector3(0.03, 0.06, 0.05), Vector3(sx * 0.228, 0.2, 0.0), skin, "noise")
	# волосы: объёмный тёмный верх с чёлкой и выбритыми висками
	_b(_head, Vector3(0.4, 0.15, 0.38), Vector3(0, 0.385, -0.01), hair, "noise")
	_b(_head, Vector3(0.32, 0.09, 0.08), Vector3(0.0, 0.335, 0.18), hair, "noise", Vector3(-0.22, 0, 0))
	_b(_head, Vector3(0.1, 0.07, 0.08), Vector3(-0.12, 0.41, 0.155), hair_l, "noise", Vector3(-0.3, 0.15, 0.25))
	_b(_head, Vector3(0.09, 0.065, 0.085), Vector3(0.11, 0.415, 0.15), hair_l, "noise", Vector3(-0.3, -0.2, -0.25))
	_b(_head, Vector3(0.075, 0.06, 0.09), Vector3(0.0, 0.42, 0.16), hair, "noise", Vector3(-0.35, 0.05, 0.08))
	_b(_head, Vector3(0.08, 0.07, 0.08), Vector3(0.16, 0.4, 0.11), hair, "noise", Vector3(-0.2, -0.3, -0.35))
	_b(_head, Vector3(0.05, 0.16, 0.3), Vector3(-0.2, 0.3, -0.02), hair, "noise")
	_b(_head, Vector3(0.05, 0.16, 0.3), Vector3(0.2, 0.3, -0.02), hair, "noise")
	_b(_head, Vector3(0.38, 0.22, 0.08), Vector3(0, 0.3, -0.18), hair, "noise")
	# очки с золотой оправой, линзами и бликом
	for sx in [-1.0, 1.0]:
		_b(_head, Vector3(0.145, 0.11, 0.028), Vector3(sx * 0.092, 0.22, 0.182), gold, "metal")
		_b(_head, Vector3(0.115, 0.08, 0.022), Vector3(sx * 0.092, 0.22, 0.196), lens, "noise")
		_b(_head, Vector3(0.038, 0.048, 0.024), Vector3(sx * 0.086, 0.215, 0.208), dark, "noise")
		_b(_head, Vector3(0.018, 0.018, 0.026), Vector3(sx * 0.086 - 0.012, 0.228, 0.21), white, "noise")
		_b(_head, Vector3(0.022, 0.024, 0.22), Vector3(sx * 0.215, 0.24, 0.075), gold, "metal")
		_b(_head, Vector3(0.02, 0.02, 0.06), Vector3(sx * 0.218, 0.238, 0.18), gold_d, "metal")
		_b(_head, Vector3(0.105, 0.028, 0.022), Vector3(sx * 0.092, 0.3, 0.185), brow, "noise", Vector3(0, 0, sx * 0.16))
	_b(_head, Vector3(0.05, 0.024, 0.026), Vector3(0, 0.235, 0.19), gold, "metal")
	# ухмылка с белозубой полоской и ямочками
	_b(_head, Vector3(0.13, 0.035, 0.022), Vector3(0.012, 0.098, 0.176), Color(0.4, 0.22, 0.2), "noise", Vector3(0, 0, 0.05))
	_b(_head, Vector3(0.08, 0.02, 0.024), Vector3(0.016, 0.102, 0.18), white, "noise", Vector3(0, 0, 0.05))
	_b(_head, Vector3(0.03, 0.025, 0.02), Vector3(-0.06, 0.11, 0.172), Color(0.42, 0.24, 0.22), "noise", Vector3(0, 0, 0.5))
	# лёгкая щетина на подбородке
	for i in 5:
		_b(_head, Vector3(0.022, 0.02, 0.02), Vector3(-0.08 + i * 0.04, 0.052, 0.165), stubble, "noise")
	# блик на очках (появляется в анимации)
	_glint = Node3D.new()
	_glint.position = Vector3(-0.115, 0.245, 0.215)
	_head.add_child(_glint)
	_glow_box(_glint, Vector3(0.11, 0.022, 0.012), Vector3.ZERO, Color(1.0, 1.0, 1.0), 4.0, Vector3(0, 0, 0.5))
	_glow_box(_glint, Vector3(0.022, 0.1, 0.012), Vector3.ZERO, Color(1.0, 1.0, 1.0), 4.0, Vector3(0, 0, 0.5))
	_glint.visible = false

	# --- Широкие руки: плечо + локоть (подвижные узлы) ---
	_arm_l = _build_tokha_arm(r, -1.0, hoodie, hoodie_d, hoodie_l, skin, dark, gold)
	_arm_r = _build_tokha_arm(r, 1.0, hoodie, hoodie_d, hoodie_l, skin, dark, gold)
	# часы на левом запястье
	_b(_elbow_l, Vector3(0.2, 0.05, 0.24), Vector3(0.0, -0.2, 0.008), dark, "noise")
	_b(_elbow_l, Vector3(0.075, 0.065, 0.035), Vector3(0.0, -0.2, 0.135), gold, "metal")
	_b(_elbow_l, Vector3(0.05, 0.045, 0.04), Vector3(0.0, -0.2, 0.138), dark, "screen")
	# Золотой микрофон в правом кулаке: рукоять проходит сквозь кулак; поворот микрофона каждый кадр
	# подбирается так, чтобы головка смотрела вверх-вперёд-наружу (в покое) или точно в рот (при читке).
	_mic = Node3D.new()
	_mic.name = "Mic"
	_mic.position = MIC_GRIP
	_elbow_r.add_child(_mic)
	_c(_mic, 0.034, 0.04, 0.32, Vector3(0, 0.04, 0), dark, "metal", Vector3.ZERO, 12)
	for k in 3:
		_c(_mic, 0.042, 0.042, 0.028, Vector3(0, -0.07 + k * 0.09, 0), gold, "metal", Vector3.ZERO, 12)
	_c(_mic, 0.036, 0.048, 0.05, Vector3(0, 0.21, 0), gold, "metal", Vector3.ZERO, 12)
	_s(_mic, 0.09, Vector3(0, 0.285, 0), gold, "metal", 14)
	_c(_mic, 0.094, 0.094, 0.025, Vector3(0, 0.285, 0), gold_d, "metal", Vector3.ZERO, 14)
	_c(_mic, 0.076, 0.076, 0.04, Vector3(0, 0.285, 0), Color(0.25, 0.25, 0.28), "metal", Vector3.ZERO, 14)
	# провод-петля уходит вниз от рукояти
	for k in 4:
		_b(_mic, Vector3(0.022, 0.07, 0.022), Vector3(0.03 + k * 0.012, -0.17 - k * 0.04, 0.01), dark, "fabric", Vector3(0, 0, 0.4))

	# Стартовая поза: руки опущены и слегка разведены наружу, микрофон в кулаке смотрит вверх.
	_arm_l.rotation = Vector3(-0.04, 0.0, -0.2)
	_elbow_l.rotation = Vector3(-0.2, 0.0, -0.15)
	_arm_r.rotation = Vector3(-0.12, 0.0, 0.16)
	_elbow_r.rotation = Vector3(-0.22, 0.0, -0.05)
	_aim_mic(0.0)


## Собирает широкую руку Грома из двух сегментов: плечо -> рукав -> локоть -> предплечье -> кисть.
func _build_tokha_arm(r: Node3D, side: float, hoodie: Color, hoodie_d: Color, hoodie_l: Color, skin: Color, dark: Color, gold: Color) -> Node3D:
	var shoulder := Node3D.new()
	shoulder.name = "ArmL" if side < 0.0 else "ArmR"
	shoulder.position = Vector3(side * 0.475, 1.475, 0.0)
	r.add_child(shoulder)
	_b(shoulder, Vector3(0.21, 0.055, 0.262), Vector3(0.0, -0.025, 0), hoodie_l, "fabric")
	_b(shoulder, Vector3(0.2, 0.27, 0.25), Vector3(0.0, -0.155, 0), hoodie, "fabric")
	var elbow := Node3D.new()
	elbow.name = "ElbowL" if side < 0.0 else "ElbowR"
	elbow.position = Vector3(0.0, -0.295, 0.0)
	shoulder.add_child(elbow)
	_b(elbow, Vector3(0.212, 0.055, 0.26), Vector3(0.0, -0.005, 0), hoodie_d, "fabric")
	_b(elbow, Vector3(0.185, 0.23, 0.23), Vector3(0.0, -0.125, 0.008), hoodie, "fabric")
	_b(elbow, Vector3(0.2, 0.055, 0.245), Vector3(0.0, -0.245, 0.01), hoodie_d, "fabric")
	_b(elbow, Vector3(0.03, 0.19, 0.028), Vector3(side * 0.1, -0.13, 0.02), hoodie_l, "fabric")
	_hand(elbow, Vector3(0.0, -0.335, 0.025), skin, -side, 0.18)
	if side < 0.0:
		_elbow_l = elbow
	else:
		_elbow_r = elbow
	return shoulder


## Микрофон всегда «смотрит» головкой в нужную сторону: в покое — вверх-вперёд-наружу от кулака,
## при читке — точно в рот. Позиция узла фиксирована в кулаке, меняется только его поворот.
func _aim_mic(talk: float) -> void:
	if _mic == null or _elbow_r == null or _arm_r == null:
		return
	var eb: Basis = _arm_r.transform.basis * _elbow_r.transform.basis
	var fist_rig: Vector3 = _arm_r.position + _arm_r.transform.basis * (_elbow_r.position + _elbow_r.transform.basis * MIC_GRIP)
	var rest_target := fist_rig + Vector3(0.34, 0.9, 0.46)
	var mouth := Vector3(0.06, 1.7, 0.26)
	var target := rest_target.lerp(mouth, clampf(talk, 0.0, 1.0))
	var dir := (target - fist_rig).normalized()
	_mic.transform = Transform3D(eb.inverse() * _basis_with_y(dir), MIC_GRIP)


static func _basis_with_y(y_dir: Vector3) -> Basis:
	var ref := Vector3(0.0, 0.0, 1.0)
	if absf(y_dir.dot(ref)) > 0.92:
		ref = Vector3(0.0, 1.0, 0.0)
	var x_dir := y_dir.cross(ref).normalized()
	var z_dir := x_dir.cross(y_dir).normalized()
	return Basis(x_dir, y_dir, z_dir)


func _anim_tokha(_delta: float) -> void:
	var t := _t
	# Танцевальный бит: пружинка и лёгкое покачивание корпуса.
	var bounce := absf(sin(t * 4.4))
	_rig.position = Vector3(sin(t * 2.2) * 0.03, _base_y + bounce * 0.035, 0.0)
	_rig.rotation = Vector3(0.0, sin(t * 1.1) * 0.22, sin(t * 2.2) * 0.04)
	# Голова кивает в такт и поглядывает по сторонам.
	_head.rotation = Vector3(sin(t * 4.4 + 0.6) * 0.055 + 0.02, sin(t * 1.3 + 0.5) * 0.26, sin(t * 2.2 + 0.4) * 0.05)
	# Правая рука с микрофоном: поднимает микрофон ко рту (плечо чуть вперёд-наружу, локоть сгибается вверх-внутрь),
	# «зачитывает» реплику и опускает. Предплечье проходит перед грудью и не задевает пузо и голову.
	var ph := fmod(t, 4.4) / 4.4
	var talk := smoothstep(0.04, 0.2, ph) * (1.0 - smoothstep(0.68, 0.84, ph))
	var chatter := sin(t * 17.0) * 0.03 * talk
	_arm_r.rotation = Vector3(-0.12 - talk * 0.33, 0.0, 0.16 + talk * 0.24)
	_elbow_r.rotation = Vector3(-0.22 - talk * 1.98 + chatter, 0.0, -0.05 - talk * 0.45)
	_aim_mic(talk)
	# Левая рука: широкий жест ладонью вверх — плечо отводится наружу (отрицательный Z), локоть поднимает предплечье.
	var gest := 0.5 + 0.5 * sin(t * 2.2 + 1.0)
	_arm_l.rotation = Vector3(-0.04 - gest * 0.1, 0.0, -0.2 - gest * 0.55)
	_elbow_l.rotation = Vector3(-0.2 - gest * 0.35, 0.0, -0.15 - gest * 0.95 + sin(t * 2.2) * 0.06)
	# Блик на очках.
	if _glint != null:
		var gt := fmod(t, 3.4)
		_glint.visible = gt < 0.42
		if _glint.visible:
			var gs := 0.6 + 0.6 * sin(gt / 0.42 * PI)
			_glint.scale = Vector3(gs, gs, 1.0)


# ====================================================================== ИНЖЕНЕР (структурщик: каска, оранжевый жилет, чертёж и разводной ключ)

func _build_engineer() -> void:
	var r := _rig
	var work := Color(0.15, 0.26, 0.25)
	var work_l := Color(0.22, 0.35, 0.33)
	var work_d := Color(0.09, 0.17, 0.17)
	var orange := Color(0.88, 0.46, 0.16)
	var orange_l := Color(0.98, 0.6, 0.22)
	var orange_d := Color(0.6, 0.3, 0.1)
	var jeans := Color(0.17, 0.2, 0.25)
	var jeans_d := Color(0.11, 0.13, 0.17)
	var jeans_l := Color(0.24, 0.27, 0.33)
	var skin := Color(0.79, 0.6, 0.48)
	var skin_d := Color(0.66, 0.48, 0.38)
	var skin_l := Color(0.86, 0.68, 0.56)
	var hair := Color(0.46, 0.46, 0.5)
	var hair_l := Color(0.68, 0.68, 0.72)
	var steel := Color(0.6, 0.64, 0.7)
	var steel_d := Color(0.3, 0.33, 0.38)
	var dark := Color(0.07, 0.08, 0.1)
	var white := Color(0.93, 0.93, 0.9)
	var reflect := Color(0.86, 0.88, 0.72)
	var boot := Color(0.3, 0.22, 0.16)
	var sole := Color(0.12, 0.12, 0.13)
	var paper := Color(0.66, 0.8, 0.94)
	var paper_l := Color(0.84, 0.92, 1.0)

	# --- Ноги: рабочие брюки с карманами и тяжёлые ботинки ---
	for sx in [-1.0, 1.0]:
		_b(r, Vector3(0.21, 0.64, 0.25), Vector3(sx * 0.14, 0.43, 0), jeans, "fabric")
		_b(r, Vector3(0.018, 0.56, 0.024), Vector3(sx * 0.247, 0.43, 0.02), jeans_d, "noise")
		_b(r, Vector3(0.17, 0.15, 0.03), Vector3(sx * 0.14, 0.42, 0.138), jeans_l, "fabric")
		_b(r, Vector3(0.19, 0.035, 0.16), Vector3(sx * 0.14, 0.49, 0.13), work_d, "fabric")
		_b(r, Vector3(0.22, 0.06, 0.25), Vector3(sx * 0.14, 0.12, 0), jeans_d, "fabric")
		_shoe(r, sx * 0.14, boot, sole, steel_d, Color(0.78, 0.74, 0.68))

	# --- Таз, ремень с подсумками ---
	_b(r, Vector3(0.46, 0.23, 0.27), Vector3(0, 0.9, 0), jeans, "fabric")
	_b(r, Vector3(0.485, 0.06, 0.285), Vector3(0, 1.005, 0), dark, "noise")
	_b(r, Vector3(0.08, 0.065, 0.03), Vector3(0, 1.005, 0.15), steel, "metal")
	_b(r, Vector3(0.045, 0.035, 0.036), Vector3(0, 1.005, 0.153), steel_d, "metal")
	# подсумок с метрой/ключом слева и рацией справа
	_b(r, Vector3(0.13, 0.16, 0.1), Vector3(-0.24, 0.95, 0.07), orange_d, "fabric")
	_b(r, Vector3(0.11, 0.04, 0.105), Vector3(-0.24, 1.02, 0.07), orange, "fabric")
	_b(r, Vector3(0.06, 0.13, 0.09), Vector3(0.24, 0.96, 0.06), work_d, "fabric")
	_b(r, Vector3(0.045, 0.14, 0.05), Vector3(0.24, 1.08, 0.06), dark, "metal")
	_b(r, Vector3(0.02, 0.07, 0.02), Vector3(0.24, 1.18, 0.06), steel_d, "metal")
	_b(r, Vector3(0.06, 0.055, 0.06), Vector3(-0.29, 0.9, 0.08), orange, "noise")

	# --- Торс: рабочий жилет поверх тёмной куртки, светоотражающие полосы ---
	_b(r, Vector3(0.55, 0.58, 0.34), Vector3(0, 1.27, 0), work, "fabric")
	_b(r, Vector3(0.58, 0.13, 0.35), Vector3(0, 1.5, 0), work_l, "fabric")
	_b(r, Vector3(0.565, 0.07, 0.35), Vector3(0, 0.98, 0), work_d, "fabric")
	# оранжевый жилет-накидка (передние полы и спина)
	for vx in [-0.18, 0.18]:
		_b(r, Vector3(0.17, 0.5, 0.03), Vector3(vx, 1.27, 0.172), orange, "fabric")
		_b(r, Vector3(0.17, 0.5, 0.03), Vector3(vx, 1.27, -0.172), orange_d, "fabric")
	_b(r, Vector3(0.1, 0.52, 0.035), Vector3(0, 1.27, -0.174), orange, "fabric")
	# светоотражающие полосы: горизонтальные на груди/спине/боках и вертикальные на жилете
	for sy in [1.43, 1.13]:
		_b(r, Vector3(0.53, 0.06, 0.02), Vector3(0, float(sy), 0.181), reflect, "fabric")
		_b(r, Vector3(0.53, 0.06, 0.02), Vector3(0, float(sy), -0.181), reflect, "fabric")
		_b(r, Vector3(0.02, 0.06, 0.33), Vector3(-0.28, float(sy), 0), reflect, "fabric")
		_b(r, Vector3(0.02, 0.06, 0.33), Vector3(0.28, float(sy), 0), reflect, "fabric")
	for vx2 in [-0.18, 0.18]:
		_b(r, Vector3(0.055, 0.42, 0.018), Vector3(vx2, 1.34, 0.19), reflect, "fabric")
		_b(r, Vector3(0.055, 0.42, 0.018), Vector3(vx2, 1.34, -0.19), reflect, "fabric")
	# молния и воротник
	_b(r, Vector3(0.03, 0.5, 0.034), Vector3(0, 1.26, 0.174), steel_d, "metal")
	_b(r, Vector3(0.045, 0.055, 0.04), Vector3(0, 1.4, 0.178), steel, "metal")
	_b(r, Vector3(0.32, 0.08, 0.28), Vector3(0, 1.565, -0.01), work_d, "fabric")
	_b(r, Vector3(0.28, 0.045, 0.25), Vector3(0, 1.61, -0.01), orange_d, "fabric")
	# нагрудный карман с карандашом и бейдж
	_b(r, Vector3(0.12, 0.11, 0.026), Vector3(0.18, 1.24, 0.186), work_d, "fabric")
	_b(r, Vector3(0.02, 0.11, 0.02), Vector3(0.16, 1.31, 0.19), orange_l, "fabric")
	_b(r, Vector3(0.09, 0.07, 0.028), Vector3(-0.18, 1.31, 0.186), white, "fabric")
	_b(r, Vector3(0.06, 0.022, 0.03), Vector3(-0.18, 1.32, 0.188), work_d, "fabric")
	_b(r, Vector3(0.04, 0.018, 0.03), Vector3(-0.18, 1.29, 0.188), orange, "fabric")

	# --- Голова: седой прораб с усами, бородой, очками на каске и оранжевой каской ---
	_head = Node3D.new()
	_head.name = "HeadPivot"
	_head.position = Vector3(0, 1.6, 0)
	r.add_child(_head)
	_b(_head, Vector3(0.17, 0.13, 0.17), Vector3(0, 0.02, 0), skin_d, "noise")
	_b(_head, Vector3(0.31, 0.31, 0.3), Vector3(0, 0.2, 0), skin, "noise")
	_b(_head, Vector3(0.28, 0.08, 0.26), Vector3(0, 0.07, 0.015), skin_d, "noise")
	_b(_head, Vector3(0.055, 0.08, 0.07), Vector3(0, 0.19, 0.17), skin_l, "noise")
	for sx in [-1.0, 1.0]:
		_b(_head, Vector3(0.05, 0.1, 0.075), Vector3(sx * 0.17, 0.2, 0.0), skin_d, "noise")
		_b(_head, Vector3(0.07, 0.045, 0.02), Vector3(sx * 0.077, 0.235, 0.146), white, "noise")
		_b(_head, Vector3(0.032, 0.036, 0.024), Vector3(sx * 0.075, 0.232, 0.153), dark, "noise")
		_b(_head, Vector3(0.085, 0.028, 0.03), Vector3(sx * 0.08, 0.278, 0.146), hair_l, "noise", Vector3(0, 0, sx * 0.1))
		_b(_head, Vector3(0.07, 0.025, 0.02), Vector3(sx * 0.07, 0.145, 0.15), skin_d, "noise")
	# усы, борода и бакенбарды
	_b(_head, Vector3(0.17, 0.04, 0.04), Vector3(0, 0.125, 0.165), hair, "noise")
	_b(_head, Vector3(0.075, 0.035, 0.045), Vector3(-0.09, 0.105, 0.16), hair, "noise", Vector3(0, 0, 0.35))
	_b(_head, Vector3(0.075, 0.035, 0.045), Vector3(0.09, 0.105, 0.16), hair, "noise", Vector3(0, 0, -0.35))
	_b(_head, Vector3(0.24, 0.11, 0.08), Vector3(0, 0.05, 0.13), hair, "noise")
	_b(_head, Vector3(0.18, 0.07, 0.05), Vector3(0, 0.075, 0.165), hair_l, "noise")
	_b(_head, Vector3(0.17, 0.04, 0.026), Vector3(0, 0.09, 0.172), Color(0.35, 0.23, 0.2), "noise")
	for sx in [-1.0, 1.0]:
		_b(_head, Vector3(0.065, 0.16, 0.16), Vector3(sx * 0.155, 0.17, 0.055), hair, "noise")
	# седые волосы из-под каски
	_b(_head, Vector3(0.33, 0.12, 0.29), Vector3(0, 0.31, -0.02), hair, "noise")
	_b(_head, Vector3(0.31, 0.16, 0.07), Vector3(0, 0.27, -0.145), hair, "noise")
	_b(_head, Vector3(0.065, 0.14, 0.25), Vector3(-0.16, 0.25, -0.015), hair_l, "noise")
	_b(_head, Vector3(0.065, 0.14, 0.25), Vector3(0.16, 0.25, -0.015), hair_l, "noise")
	# каска: поля, купол, гребень, козырёк и эмблема
	_b(_head, Vector3(0.47, 0.035, 0.46), Vector3(0, 0.345, 0), orange_d, "noise")
	_b(_head, Vector3(0.28, 0.03, 0.14), Vector3(0, 0.34, 0.24), orange, "noise", Vector3(0.08, 0, 0))
	_b(_head, Vector3(0.4, 0.09, 0.38), Vector3(0, 0.39, 0), orange, "noise")
	_b(_head, Vector3(0.345, 0.085, 0.33), Vector3(0, 0.45, 0), orange_l, "noise")
	_b(_head, Vector3(0.24, 0.055, 0.23), Vector3(0, 0.505, 0), orange_l, "noise")
	_b(_head, Vector3(0.065, 0.06, 0.42), Vector3(0, 0.43, 0), orange_l, "noise")
	_b(_head, Vector3(0.065, 0.03, 0.4), Vector3(0, 0.47, 0), orange_d, "noise")
	_b(_head, Vector3(0.13, 0.075, 0.025), Vector3(0, 0.405, 0.195), white, "fabric")
	_b(_head, Vector3(0.075, 0.035, 0.03), Vector3(0, 0.405, 0.198), orange_d, "fabric")
	# защитные очки, сдвинутые на лоб
	for sx in [-1.0, 1.0]:
		_b(_head, Vector3(0.125, 0.08, 0.035), Vector3(sx * 0.075, 0.297, 0.163), dark, "noise")
		_b(_head, Vector3(0.095, 0.055, 0.03), Vector3(sx * 0.075, 0.297, 0.18), Color(0.48, 0.72, 0.84), "noise")
		_b(_head, Vector3(0.05, 0.035, 0.02), Vector3(sx * 0.07, 0.305, 0.193), Color(0.85, 0.95, 1.0), "noise")
		_b(_head, Vector3(0.035, 0.055, 0.03), Vector3(sx * 0.195, 0.3, 0.02), orange_d, "fabric")
	_b(_head, Vector3(0.04, 0.03, 0.035), Vector3(0, 0.3, 0.172), steel_d, "metal")

	# --- Руки: закатанные рукава, в левой — свёрнутый чертёж, в правой — разводной ключ ---
	_arm_l = _build_engineer_arm(r, -1.0, work, work_d, work_l, skin, skin_d, orange, reflect, steel)
	_arm_r = _build_engineer_arm(r, 1.0, work, work_d, work_l, skin, skin_d, orange, reflect, steel)
	# свёрнутый в рулон чертёж (синяя бумага с оранжевой резинкой) в левом локте
	var roll_rot := Vector3(0.95, 0.12, 0.28)
	_c(_elbow_l, 0.048, 0.048, 0.62, Vector3(0.02, -0.43, 0.17), paper, "fabric", roll_rot, 12)
	_c(_elbow_l, 0.05, 0.05, 0.08, Vector3(0.02, -0.43, 0.17), paper_l, "fabric", roll_rot, 12)
	_c(_elbow_l, 0.056, 0.056, 0.045, Vector3(0.02, -0.43, 0.17), orange_d, "fabric", roll_rot, 12)
	_c(_elbow_l, 0.036, 0.036, 0.03, Vector3(0.056, -0.29, 0.17), paper_l, "fabric", roll_rot, 12)
	# разводной ключ в правом кулаке
	var wrench := Node3D.new()
	wrench.name = "Wrench"
	wrench.position = Vector3(0.02, -0.36, 0.08)
	_elbow_r.add_child(wrench)
	_b(wrench, Vector3(0.052, 0.46, 0.06), Vector3(0, 0.1, 0), steel, "metal")
	_b(wrench, Vector3(0.035, 0.38, 0.066), Vector3(0, 0.08, 0), steel_d, "metal")
	_b(wrench, Vector3(0.16, 0.14, 0.075), Vector3(0, -0.14, 0), steel, "metal")
	_b(wrench, Vector3(0.05, 0.14, 0.08), Vector3(-0.075, -0.24, 0), steel, "metal")
	_b(wrench, Vector3(0.045, 0.1, 0.08), Vector3(0.064, -0.21, 0), steel_d, "metal")
	_b(wrench, Vector3(0.055, 0.03, 0.085), Vector3(0.064, -0.165, 0), steel, "metal")
	_b(wrench, Vector3(0.07, 0.07, 0.085), Vector3(0.02, -0.13, 0), steel_d, "metal")
	_c(wrench, 0.02, 0.02, 0.09, Vector3(0.02, -0.2, 0), dark, "metal", Vector3(0, 0, PI * 0.5), 10)
	_b(wrench, Vector3(0.07, 0.1, 0.07), Vector3(0, 0.37, 0), orange_d, "fabric")

	# Стартовая поза: чертёж перед собой, ключ опущен.
	_arm_l.rotation = Vector3(-0.36, 0.0, -0.18)
	_elbow_l.rotation = Vector3(-0.95, 0.0, -0.12)
	_arm_r.rotation = Vector3(-0.08, 0.0, 0.15)
	_elbow_r.rotation = Vector3(-0.18, 0.0, -0.05)


func _build_engineer_arm(r: Node3D, side: float, work: Color, work_d: Color, work_l: Color, skin: Color, skin_d: Color, orange: Color, reflect: Color, steel: Color) -> Node3D:
	var shoulder := Node3D.new()
	shoulder.name = "ArmL" if side < 0.0 else "ArmR"
	shoulder.position = Vector3(side * 0.365, 1.475, 0.0)
	r.add_child(shoulder)
	_b(shoulder, Vector3(0.2, 0.065, 0.23), Vector3(0.0, -0.035, 0), orange, "fabric")
	_b(shoulder, Vector3(0.19, 0.27, 0.22), Vector3(0.0, -0.16, 0), work, "fabric")
	_b(shoulder, Vector3(0.195, 0.05, 0.225), Vector3(0.0, -0.16, 0), reflect, "fabric")
	var elbow := Node3D.new()
	elbow.name = "ElbowL" if side < 0.0 else "ElbowR"
	elbow.position = Vector3(0.0, -0.295, 0.0)
	shoulder.add_child(elbow)
	_b(elbow, Vector3(0.195, 0.07, 0.225), Vector3(0.0, -0.02, 0), work_d, "fabric")
	_b(elbow, Vector3(0.165, 0.22, 0.19), Vector3(0.0, -0.125, 0.008), skin, "noise")
	_b(elbow, Vector3(0.17, 0.045, 0.2), Vector3(0.0, -0.05, 0.008), work_l, "fabric")
	# часы на левом запястье
	if side < 0.0:
		_b(elbow, Vector3(0.178, 0.045, 0.205), Vector3(0.0, -0.225, 0.01), work_d, "fabric")
		_b(elbow, Vector3(0.08, 0.07, 0.035), Vector3(0.0, -0.225, 0.115), steel, "metal")
		_b(elbow, Vector3(0.055, 0.048, 0.04), Vector3(0.0, -0.225, 0.118), Color(0.6, 0.88, 0.9), "screen")
	_hand(elbow, Vector3(0.0, -0.335, 0.025), skin, -side, 0.1)
	if side < 0.0:
		_elbow_l = elbow
	else:
		_elbow_r = elbow
	return shoulder


func _anim_engineer(_delta: float) -> void:
	var t := _t
	# Спокойная стойка: лёгкое покачивание и пружинка.
	_rig.position = Vector3(sin(t * 1.1) * 0.022, _base_y + absf(sin(t * 1.9)) * 0.012, 0.0)
	_rig.rotation = Vector3(0.0, sin(t * 0.7) * 0.11, sin(t * 1.1) * 0.015)
	# Смотрит то в чертёж, то на чат.
	var look := 0.5 + 0.5 * sin(t * 0.9 - 0.8)
	_head.rotation = Vector3(0.06 + look * 0.12, -0.22 + look * 0.28, sin(t * 1.1) * 0.03)
	_arm_l.rotation = Vector3(-0.36 - look * 0.18, 0.0, -0.18)
	_elbow_l.rotation = Vector3(-0.95 - look * 0.32, 0.0, -0.12)
	# Правой рукой с ключом постукивает по чертежу и жестикулирует.
	var tap := 0.5 + 0.5 * sin(t * 3.4)
	_arm_r.rotation = Vector3(-0.08 - tap * 0.22, 0.0, 0.15 + sin(t * 0.9) * 0.06)
	_elbow_r.rotation = Vector3(-0.18 - tap * 0.28, 0.0, -0.05 - tap * 0.08)


# ====================================================================== КЛИПМЕЙКЕР (охотник за вирусными моментами: розовая куртка, кепка, кольцевая лампа)

func _build_clipper() -> void:
	var r := _rig
	var jacket := Color(0.8, 0.2, 0.43)
	var jacket_d := Color(0.55, 0.12, 0.3)
	var jacket_l := Color(0.95, 0.36, 0.58)
	var cream := Color(0.89, 0.85, 0.84)
	var cream_d := Color(0.72, 0.68, 0.7)
	var jeans := Color(0.14, 0.17, 0.25)
	var jeans_d := Color(0.09, 0.11, 0.17)
	var jeans_l := Color(0.21, 0.24, 0.34)
	var skin := Color(0.82, 0.64, 0.52)
	var skin_d := Color(0.69, 0.51, 0.41)
	var skin_l := Color(0.9, 0.72, 0.6)
	var hair := Color(0.13, 0.1, 0.11)
	var cyan := Color(0.2, 0.78, 0.9)
	var cyan_l := Color(0.5, 0.93, 1.0)
	var cyan_d := Color(0.1, 0.46, 0.58)
	var dark := Color(0.07, 0.075, 0.1)
	var steel := Color(0.55, 0.59, 0.65)
	var steel_d := Color(0.3, 0.33, 0.38)
	var white := Color(0.93, 0.93, 0.9)
	var sole := Color(0.24, 0.25, 0.3)

	# --- Ноги: узкие джинсы с прорехой и белые кроссовки ---
	for sx in [-1.0, 1.0]:
		_b(r, Vector3(0.18, 0.65, 0.21), Vector3(sx * 0.13, 0.425, 0), jeans, "fabric")
		_b(r, Vector3(0.014, 0.56, 0.02), Vector3(sx * 0.222, 0.425, 0.02), jeans_d, "noise")
		_b(r, Vector3(0.145, 0.12, 0.022), Vector3(sx * 0.13, 0.39, 0.115), jeans_l, "fabric")
		_b(r, Vector3(0.2, 0.06, 0.22), Vector3(sx * 0.13, 0.125, 0), jeans_d, "fabric")
		_b(r, Vector3(0.1, 0.09, 0.022), Vector3(sx * 0.13, 0.86, -0.118), jeans_d, "fabric")
		_shoe(r, sx * 0.13, white, sole, cyan_d, jacket_l)
	# прореха на правом колене
	_b(r, Vector3(0.075, 0.055, 0.024), Vector3(0.13, 0.41, 0.107), skin_d, "noise")
	_b(r, Vector3(0.09, 0.018, 0.026), Vector3(0.13, 0.445, 0.108), white, "fabric")

	# --- Таз и ремень ---
	_b(r, Vector3(0.43, 0.23, 0.25), Vector3(0, 0.9, 0), jeans, "fabric")
	_b(r, Vector3(0.455, 0.055, 0.268), Vector3(0, 1.005, 0), dark, "noise")
	_b(r, Vector3(0.07, 0.06, 0.03), Vector3(0, 1.005, 0.14), cyan, "metal")
	_b(r, Vector3(0.04, 0.03, 0.036), Vector3(0, 1.005, 0.143), cyan_d, "metal")
	for lx in [-0.17, -0.07, 0.07, 0.17]:
		_b(r, Vector3(0.03, 0.075, 0.02), Vector3(lx, 1.005, 0.142), jeans_d, "fabric")
	# цепочка-брелок на поясе
	for i in 3:
		_b(r, Vector3(0.035, 0.035, 0.035), Vector3(-0.215, 0.98 - i * 0.035, 0.07 + i * 0.01), cyan if i % 2 == 0 else steel, "metal", Vector3(0, 0, 0.6))

	# --- Торс: розовая бомбер-куртка с кремовыми плечами, игральной эмблемой и нашивкой REC ---
	_b(r, Vector3(0.5, 0.56, 0.33), Vector3(0, 1.27, 0), jacket, "fabric")
	_b(r, Vector3(0.54, 0.1, 0.345), Vector3(0, 1.52, 0), cream, "fabric")
	_b(r, Vector3(0.035, 0.54, 0.315), Vector3(-0.258, 1.27, 0), jacket_d, "fabric")
	_b(r, Vector3(0.035, 0.54, 0.315), Vector3(0.258, 1.27, 0), jacket_d, "fabric")
	# резинка-пояс с полосами
	_b(r, Vector3(0.53, 0.075, 0.345), Vector3(0, 0.98, 0), cream, "fabric")
	_b(r, Vector3(0.535, 0.026, 0.35), Vector3(0, 0.953, 0), cyan, "fabric")
	_b(r, Vector3(0.535, 0.02, 0.35), Vector3(0, 0.985, 0), jacket_l, "fabric")
	for i in 9:
		_b(r, Vector3(0.012, 0.064, 0.35), Vector3(-0.2 + i * 0.05, 0.98, 0), cream_d, "fabric")
	# воротник-стойка и молния
	_b(r, Vector3(0.32, 0.09, 0.27), Vector3(0, 1.585, -0.01), jacket_l, "fabric")
	_b(r, Vector3(0.29, 0.045, 0.24), Vector3(0, 1.63, -0.01), cream_d, "fabric")
	_b(r, Vector3(0.024, 0.5, 0.024), Vector3(0.02, 1.26, 0.169), steel, "metal")
	_b(r, Vector3(0.04, 0.05, 0.034), Vector3(0.02, 1.38, 0.174), white, "metal")
	# эмблема «плей» на груди: белый скруглённый квадрат с голубым треугольником
	_b(r, Vector3(0.22, 0.18, 0.025), Vector3(-0.03, 1.36, 0.169), white, "fabric")
	_b(r, Vector3(0.04, 0.11, 0.028), Vector3(-0.065, 1.36, 0.173), cyan, "fabric")
	_b(r, Vector3(0.065, 0.06, 0.028), Vector3(-0.02, 1.36, 0.173), cyan, "fabric")
	_b(r, Vector3(0.035, 0.08, 0.028), Vector3(-0.045, 1.36, 0.173), jacket, "fabric")
	_b(r, Vector3(0.045, 0.045, 0.026), Vector3(0.055, 1.36, 0.172), cyan_l, "fabric")
	# нашивка REC с красной точкой
	_b(r, Vector3(0.1, 0.055, 0.025), Vector3(0.17, 1.47, 0.168), dark, "fabric")
	var rec_dot := _glow_box(r, Vector3(0.03, 0.03, 0.015), Vector3(0.145, 1.47, 0.183), Color(1.0, 0.25, 0.4), 2.8)
	rec_dot.name = "RecDot"
	_b(r, Vector3(0.04, 0.014, 0.02), Vector3(0.188, 1.47, 0.18), white, "fabric")
	# карман-молния и маленькие часы-браслеты на груди
	for i in 3:
		_b(r, Vector3(0.035, 0.028, 0.036), Vector3(0.1 + i * 0.035, 1.54, 0.16), cyan if i == 1 else jacket_l, "fabric")

	# --- Наушники на шее ---
	_b(r, Vector3(0.38, 0.07, 0.08), Vector3(0, 1.66, -0.12), dark, "noise")
	for sx in [-1.0, 1.0]:
		_b(r, Vector3(0.065, 0.17, 0.09), Vector3(sx * 0.2, 1.6, -0.02), dark, "noise", Vector3(0.3, 0, sx * 0.25))
		_b(r, Vector3(0.095, 0.13, 0.115), Vector3(sx * 0.23, 1.55, 0.065), cyan_d, "noise")
		_b(r, Vector3(0.035, 0.09, 0.09), Vector3(sx * 0.28, 1.55, 0.07), cyan, "noise")
		_glow_box(r, Vector3(0.015, 0.055, 0.055), Vector3(sx * 0.3, 1.55, 0.07), Color(0.3, 0.9, 1.0), 2.2)

	# --- Голова: бирюзовая кепка, голубая чёлка, довольная ухмылка ---
	_head = Node3D.new()
	_head.name = "HeadPivot"
	_head.position = Vector3(0, 1.6, 0)
	r.add_child(_head)
	_b(_head, Vector3(0.15, 0.13, 0.15), Vector3(0, 0.02, 0), skin_d, "noise")
	_b(_head, Vector3(0.3, 0.3, 0.29), Vector3(0, 0.2, 0), skin, "noise")
	_b(_head, Vector3(0.26, 0.085, 0.25), Vector3(0, 0.065, 0.012), skin_d, "noise")
	_b(_head, Vector3(0.05, 0.075, 0.065), Vector3(0, 0.185, 0.165), skin_l, "noise")
	for sx in [-1.0, 1.0]:
		_b(_head, Vector3(0.05, 0.095, 0.07), Vector3(sx * 0.165, 0.2, 0.0), skin_d, "noise")
		_b(_head, Vector3(0.07, 0.05, 0.02), Vector3(sx * 0.077, 0.225, 0.146), white, "noise")
		_b(_head, Vector3(0.038, 0.045, 0.024), Vector3(sx * 0.074, 0.22, 0.153), cyan_d, "noise")
		_b(_head, Vector3(0.03, 0.03, 0.026), Vector3(sx * 0.074, 0.22, 0.156), dark, "noise")
		_b(_head, Vector3(0.012, 0.012, 0.028), Vector3(sx * 0.074 - 0.01, 0.232, 0.158), white, "noise")
		_b(_head, Vector3(0.078, 0.026, 0.026), Vector3(sx * 0.078, 0.27, 0.148), hair, "noise", Vector3(0, 0, sx * 0.14))
		_b(_head, Vector3(0.022, 0.03, 0.022), Vector3(sx * 0.048, 0.13, 0.152), Color(0.5, 0.28, 0.26), "noise")
		_b(_head, Vector3(0.05, 0.034, 0.05), Vector3(sx * 0.07, 0.095, 0.16), Color(0.86, 0.45, 0.48), "noise")
	# ухмылка с зубами
	_b(_head, Vector3(0.14, 0.04, 0.024), Vector3(0.012, 0.1, 0.167), Color(0.4, 0.22, 0.22), "noise", Vector3(0, 0, 0.08))
	_b(_head, Vector3(0.095, 0.024, 0.028), Vector3(0.02, 0.105, 0.171), white, "noise", Vector3(0, 0, 0.08))
	# волосы: тёмные бока и затылок, голубая чёлка из-под кепки
	_b(_head, Vector3(0.32, 0.18, 0.09), Vector3(0, 0.27, -0.145), hair, "noise")
	for sx in [-1.0, 1.0]:
		_b(_head, Vector3(0.065, 0.16, 0.22), Vector3(sx * 0.158, 0.27, -0.03), hair, "noise")
	_b(_head, Vector3(0.15, 0.065, 0.05), Vector3(-0.07, 0.337, 0.142), cyan, "noise", Vector3(-0.12, 0.1, 0.2))
	_b(_head, Vector3(0.11, 0.06, 0.05), Vector3(0.055, 0.345, 0.138), cyan_l, "noise", Vector3(-0.12, -0.15, -0.2))
	_b(_head, Vector3(0.055, 0.05, 0.045), Vector3(0.125, 0.33, 0.115), cyan_d, "noise", Vector3(-0.15, -0.3, -0.3))
	# кепка: околыш, тулья, верх, козырёк и логотип
	_b(_head, Vector3(0.355, 0.1, 0.345), Vector3(0, 0.385, -0.005), cyan_d, "fabric")
	_b(_head, Vector3(0.32, 0.085, 0.31), Vector3(0, 0.45, -0.01), cyan, "fabric")
	_b(_head, Vector3(0.21, 0.045, 0.2), Vector3(0, 0.505, -0.01), cyan_l, "fabric")
	_b(_head, Vector3(0.31, 0.035, 0.23), Vector3(0, 0.345, 0.235), cyan_d, "fabric", Vector3(0.1, 0, 0))
	_b(_head, Vector3(0.08, 0.07, 0.022), Vector3(0, 0.43, 0.165), white, "fabric")
	_b(_head, Vector3(0.04, 0.04, 0.026), Vector3(0, 0.43, 0.17), jacket_l, "fabric")
	_b(_head, Vector3(0.035, 0.035, 0.03), Vector3(0, 0.507, -0.01), cyan_d, "fabric")

	# --- Руки: кремовые рукава, розовые и голубые манжеты ---
	_arm_l = _build_clipper_arm(r, -1.0, jacket, cream, cream_d, skin, cyan, jacket_l, dark)
	_arm_r = _build_clipper_arm(r, 1.0, jacket, cream, cream_d, skin, cyan, jacket_l, dark)
	# --- Селфи-палка с кольцевой лампой и телефоном (отдельный узел, который двигается в анимации) ---
	_prop_node = Node3D.new()
	_prop_node.name = "SelfieRig"
	_prop_node.position = Vector3(0.37, 1.02, 0.36)
	r.add_child(_prop_node)
	var pr := _prop_node
	# рукоять и телескопическая штанга
	_b(pr, Vector3(0.05, 0.24, 0.055), Vector3(0, -0.02, 0), dark, "noise")
	_b(pr, Vector3(0.062, 0.035, 0.065), Vector3(0, 0.085, 0), steel_d, "metal")
	_b(pr, Vector3(0.03, 0.44, 0.03), Vector3(0, 0.3, 0.02), steel_d, "metal", Vector3(-0.12, 0, 0))
	_b(pr, Vector3(0.038, 0.15, 0.038), Vector3(0, 0.6, 0.085), steel, "metal", Vector3(-0.12, 0, 0))
	_b(pr, Vector3(0.07, 0.05, 0.07), Vector3(0, 0.7, 0.13), steel_d, "metal")
	# телефон в держателе
	_b(pr, Vector3(0.16, 0.29, 0.028), Vector3(0, 0.76, 0.165), dark, "noise")
	_b(pr, Vector3(0.17, 0.035, 0.04), Vector3(0, 0.76, 0.150), steel_d, "metal")
	_glow_box(pr, Vector3(0.125, 0.225, 0.012), Vector3(0, 0.76, 0.182), Color(0.52, 0.86, 1.0), 1.7)
	_glow_box(pr, Vector3(0.03, 0.03, 0.014), Vector3(0.035, 0.845, 0.19), Color(1.0, 0.3, 0.45), 3.0)
	# два светящихся «сердечка» и полоска комментария на экране
	_glow_box(pr, Vector3(0.02, 0.02, 0.012), Vector3(-0.02, 0.69, 0.19), Color(1.0, 0.45, 0.7), 2.6)
	_glow_box(pr, Vector3(0.012, 0.012, 0.012), Vector3(-0.035, 0.69, 0.19), Color(1.0, 0.3, 0.55), 2.6)
	_glow_box(pr, Vector3(0.08, 0.018, 0.012), Vector3(0.0, 0.655, 0.19), Color(0.9, 0.95, 1.0), 1.2)
	# кольцевая лампа вокруг телефона (торус с тёплым розовато-белым свечением)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.16
	tor.outer_radius = 0.205
	tor.rings = 24
	tor.ring_segments = 8
	ring.mesh = tor
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(1.0, 0.88, 0.82)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(1.0, 0.62, 0.74)
	ring_mat.emission_energy_multiplier = 2.4
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = ring_mat
	ring.position = Vector3(0, 0.76, 0.18)
	ring.rotation = Vector3(PI * 0.5, 0, 0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pr.add_child(ring)
	_led_mat = ring_mat

	# Стартовая поза: правой рукой держит селфи-палку с кольцевой лампой, левая свободна.
	_arm_l.rotation = Vector3(-0.04, 0.0, -0.16)
	_elbow_l.rotation = Vector3(-0.2, 0.0, -0.12)
	_arm_r.rotation = Vector3(-0.35, 0.0, 0.16)
	_elbow_r.rotation = Vector3(-0.55, 0.0, -0.08)


func _build_clipper_arm(r: Node3D, side: float, jacket: Color, cream: Color, cream_d: Color, skin: Color, cyan: Color, jacket_l: Color, dark: Color) -> Node3D:
	var shoulder := Node3D.new()
	shoulder.name = "ArmL" if side < 0.0 else "ArmR"
	shoulder.position = Vector3(side * 0.335, 1.475, 0.0)
	r.add_child(shoulder)
	_b(shoulder, Vector3(0.195, 0.07, 0.225), Vector3(0.0, -0.03, 0), jacket, "fabric")
	_b(shoulder, Vector3(0.185, 0.27, 0.21), Vector3(0.0, -0.16, 0), cream, "fabric")
	_b(shoulder, Vector3(0.19, 0.035, 0.215), Vector3(0.0, -0.11, 0), cyan, "fabric")
	var elbow := Node3D.new()
	elbow.name = "ElbowL" if side < 0.0 else "ElbowR"
	elbow.position = Vector3(0.0, -0.295, 0.0)
	shoulder.add_child(elbow)
	_b(elbow, Vector3(0.19, 0.055, 0.215), Vector3(0.0, -0.01, 0), jacket_l, "fabric")
	_b(elbow, Vector3(0.165, 0.22, 0.185), Vector3(0.0, -0.12, 0.008), cream, "fabric")
	_b(elbow, Vector3(0.178, 0.065, 0.2), Vector3(0.0, -0.235, 0.01), cream_d, "fabric")
	_b(elbow, Vector3(0.18, 0.022, 0.202), Vector3(0.0, -0.225, 0.01), jacket, "fabric")
	_b(elbow, Vector3(0.181, 0.016, 0.203), Vector3(0.0, -0.255, 0.01), cyan, "fabric")
	_hand(elbow, Vector3(0.0, -0.335, 0.025), skin, -side, 0.12)
	if side < 0.0:
		_elbow_l = elbow
	else:
		_elbow_r = elbow
	return shoulder


func _anim_clipper(_delta: float) -> void:
	var t := _t
	# Энергичный ритм: пружинка и покачивание в такт.
	var beat := absf(sin(t * 3.6))
	_rig.position = Vector3(sin(t * 1.8) * 0.025, _base_y + beat * 0.03, 0.0)
	_rig.rotation = Vector3(0.0, sin(t * 0.9) * 0.1, sin(t * 1.8) * 0.03)
	# Взгляд то в телефон, то в чат.
	var look := 0.5 + 0.5 * sin(t * 1.1 - 0.6)
	_head.rotation = Vector3(0.02 + look * 0.08, -0.18 + look * 0.3, sin(t * 1.8) * 0.05)
	# Селфи-палка плавно панорамирует и покачивается.
	if _prop_node != null:
		_prop_node.rotation = Vector3(sin(t * 1.1) * 0.035, sin(t * 0.75) * 0.34, sin(t * 0.9) * 0.06)
	_arm_r.rotation = Vector3(-0.35 + sin(t * 1.1) * 0.03, sin(t * 0.75) * 0.2, 0.16 - sin(t * 0.75) * 0.06)
	_elbow_r.rotation = Vector3(-0.55, 0.0, -0.08 + sin(t * 0.75) * 0.04)
	# Левая рука: жест «мир» / подбадривающий взмах.
	var ph := fmod(t, 3.8) / 3.8
	var wave := smoothstep(0.04, 0.2, ph) * (1.0 - smoothstep(0.68, 0.84, ph))
	var osc := sin(t * 8.5) * wave
	_arm_l.rotation = Vector3(-0.04 - wave * 0.25, 0.0, -0.16 - wave * 0.95)
	_elbow_l.rotation = Vector3(-0.2 - wave * 0.5, 0.0, -0.12 - wave * 1.35 - osc * 0.22)
	# Кольцевая лампа пульсирует.
	if _led_mat != null:
		_led_mat.emission_energy_multiplier = 2.2 + 0.8 * (0.5 + 0.5 * sin(t * 4.4))


# ====================================================================== СТРОИТЕЛЬ (песочница)

## «Строитель»: полностью белая фигура без лица, на голове оранжевая каска.
## Никаких глаз, рта, волос, наушников и логотипов — чистый белый манекен в каске.
func _build_builder() -> void:
	var r := _rig
	var white := Color(0.96, 0.96, 0.97)
	var white_l := Color(0.99, 0.99, 1.0)
	var white_d := Color(0.84, 0.86, 0.9)
	var white_s := Color(0.74, 0.77, 0.82)
	var hat := Color(1.0, 0.52, 0.12)
	var hat_l := Color(1.0, 0.65, 0.26)
	var hat_d := Color(0.8, 0.37, 0.06)

	# Ноги: белые, без швов и надписей.
	for sx in [-1.0, 1.0]:
		_b(r, Vector3(0.2, 0.6, 0.24), Vector3(sx * 0.13, 0.47, 0), white, "noise")
		_b(r, Vector3(0.17, 0.1, 0.2), Vector3(sx * 0.13, 0.15, 0), white_d, "noise")
		_b(r, Vector3(0.2, 0.07, 0.32), Vector3(sx * 0.13, 0.05, 0.045), white_d, "noise")
		_b(r, Vector3(0.21, 0.025, 0.33), Vector3(sx * 0.13, 0.012, 0.045), white_s, "noise")
	# Таз и торс: ровные белые блоки, только мягкие тени по граням.
	_b(r, Vector3(0.42, 0.22, 0.25), Vector3(0, 0.92, 0), white, "noise")
	_b(r, Vector3(0.44, 0.55, 0.3), Vector3(0, 1.27, 0), white, "noise")
	_b(r, Vector3(0.46, 0.075, 0.315), Vector3(0, 1.505, 0), white_l, "noise")
	_b(r, Vector3(0.435, 0.05, 0.31), Vector3(0, 1.025, 0), white_d, "noise")
	_b(r, Vector3(0.03, 0.48, 0.305), Vector3(0, 1.27, 0), white_d, "noise")
	# Руки.
	_arm_l = _build_builder_arm(r, -1.0, white, white_d, white_l)
	_arm_r = _build_builder_arm(r, 1.0, white, white_d, white_l)
	# Голова: белый манекен без лица + оранжевая каска.
	_head = Node3D.new()
	_head.name = "HeadPivot"
	_head.position = Vector3(0, 1.62, 0)
	r.add_child(_head)
	_b(_head, Vector3(0.16, 0.11, 0.16), Vector3(0, 0.03, 0), white_d, "noise")
	_b(_head, Vector3(0.28, 0.3, 0.28), Vector3(0, 0.21, 0), white_l, "noise")
	# Каска: поля, козырёк, купол, светлая макушка и гребень.
	_b(_head, Vector3(0.44, 0.045, 0.44), Vector3(0, 0.345, 0.0), hat, "noise")
	_b(_head, Vector3(0.4, 0.04, 0.2), Vector3(0, 0.335, 0.21), hat, "noise", Vector3(0.12, 0, 0))
	_b(_head, Vector3(0.32, 0.14, 0.33), Vector3(0, 0.43, 0.0), hat, "noise")
	_b(_head, Vector3(0.24, 0.06, 0.26), Vector3(0, 0.52, 0.0), hat_l, "noise")
	_b(_head, Vector3(0.065, 0.08, 0.38), Vector3(0, 0.535, 0.0), hat_d, "noise")
	# Стартовая поза: руки опущены и чуть разведены.
	_arm_l.rotation = Vector3(-0.05, 0.0, -0.12)
	_elbow_l.rotation = Vector3(0.0, 0.0, -0.08)
	_arm_r.rotation = Vector3(-0.05, 0.0, 0.12)
	_elbow_r.rotation = Vector3(0.0, 0.0, 0.08)


func _build_builder_arm(r: Node3D, side: float, white: Color, white_d: Color, white_l: Color) -> Node3D:
	var shoulder := Node3D.new()
	shoulder.name = "ArmL" if side < 0.0 else "ArmR"
	shoulder.position = Vector3(side * 0.3, 1.47, 0.0)
	r.add_child(shoulder)
	_b(shoulder, Vector3(0.17, 0.06, 0.2), Vector3(0.0, -0.03, 0), white, "noise")
	_b(shoulder, Vector3(0.15, 0.28, 0.18), Vector3(0.0, -0.16, 0), white, "noise")
	var elbow := Node3D.new()
	elbow.name = "ElbowL" if side < 0.0 else "ElbowR"
	elbow.position = Vector3(0.0, -0.3, 0.0)
	shoulder.add_child(elbow)
	_b(elbow, Vector3(0.14, 0.26, 0.16), Vector3(0.0, -0.13, 0.0), white, "noise")
	_b(elbow, Vector3(0.15, 0.045, 0.17), Vector3(0.0, -0.24, 0.0), white_d, "noise")
	_b(elbow, Vector3(0.13, 0.13, 0.12), Vector3(0.0, -0.33, 0.02), white_l, "noise")
	if side < 0.0:
		_elbow_l = elbow
	else:
		_elbow_r = elbow
	return shoulder


func _anim_builder(_delta: float) -> void:
	var t := _t
	# Ровное «дыхание» манекена, осмотр по сторонам и редкое дружелюбное помахивание правой рукой.
	var beat := absf(sin(t * 2.1))
	_rig.position = Vector3(sin(t * 0.9) * 0.01, _base_y + beat * 0.022, 0.0)
	_rig.rotation = Vector3(0.0, sin(t * 0.6) * 0.2, sin(t * 1.1) * 0.022)
	_head.rotation = Vector3(sin(t * 2.1) * 0.03, sin(t * 0.85) * 0.3, sin(t * 1.4) * 0.03)
	var wave_ph := fmod(t, 5.2) / 5.2
	var wave := smoothstep(0.05, 0.2, wave_ph) * (1.0 - smoothstep(0.68, 0.84, wave_ph))
	var osc := sin(t * 8.0) * wave
	_arm_l.rotation = Vector3(-0.05, 0.0, -0.12)
	_elbow_l.rotation = Vector3(0.0, 0.0, -0.08)
	_arm_r.rotation = Vector3(-0.05 - wave * 0.2, 0.0, 0.12 + wave * 1.15)
	_elbow_r.rotation = Vector3(0.0, 0.0, 0.08 + wave * 1.25 + osc * 0.25)


func _process(delta: float) -> void:
	_t += delta
	if _platform_ring_mat != null:
		_platform_ring_mat.emission_energy_multiplier = 2.0 + 0.5 * sin(_t * 2.8)
	if _avatar_ready():
		if _variant == "tokha":
			_anim_tokha(delta)
		elif _variant == "engineer":
			_anim_engineer(delta)
		elif _variant == "clipper":
			_anim_clipper(delta)
		elif _variant == "builder":
			_anim_builder(delta)
		else:
			_anim_hero(delta)


func _avatar_ready() -> bool:
	return _rig != null and is_instance_valid(_rig) and _head != null and _arm_l != null and _arm_r != null and _elbow_l != null and _elbow_r != null
