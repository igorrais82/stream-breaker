class_name PlayerRagdoll
extends Node3D
## Воксельная 3D-моделька стримера для ragdoll при смерти (вид от третьего лица).
## Варианты:
## - "hero": обычный парень в бирюзовом худи с наушниками и реактивным рюкзаком;
## - "tokha": ГРОМ — оригинальный шоумен VibeStream: плотный парень в тёмном худи с жёлтой эмблемой-молнией,
##   в очках с золотой оправой, с золотой цепью и золотым микрофоном в руке.
## Части тела — RigidBody3D, соединённые ConeTwistJoint3D.

var _torso: RigidBody3D
var _parts: Array[RigidBody3D] = []
var _base_vel := Vector3.ZERO
var _push := Vector3.ZERO
var _spin := 0.0
var _rng := RandomNumberGenerator.new()
var _variant := "hero"


func _ready() -> void:
	_rng.seed = 99173


func get_variant() -> String:
	return _variant


func build(init_pos: Vector3, yaw_rad: float, base_vel: Vector3, push: Vector3, spin: float = 5.0, variant: String = "hero") -> void:
	_variant = variant if variant in ["hero", "tokha", "engineer", "clipper", "builder"] else "hero"
	_base_vel = base_vel
	_push = push
	_spin = spin
	_rng.seed = 99173 + int(absf(init_pos.x * 31.0 + init_pos.z * 17.0))
	position = init_pos + Vector3(0, 0.07, 0)
	rotation.y = yaw_rad
	if _variant == "tokha":
		_build_tokha()
	elif _variant == "engineer":
		_build_engineer()
	elif _variant == "clipper":
		_build_clipper()
	elif _variant == "builder":
		_build_builder()
	else:
		_build_hero()


func _build_hero() -> void:
	var hoodie := Color(0.1, 0.38, 0.43)
	var hoodie_d := Color(0.075, 0.28, 0.32)
	var jeans := Color(0.18, 0.21, 0.29)
	var skin := Color(0.76, 0.58, 0.46)
	var shoe := Color(0.82, 0.82, 0.79)
	var dark := Color(0.075, 0.08, 0.09)
	var yellow := Color(0.84, 0.6, 0.2)

	# Таз / джинсы.
	var pelvis := _part("Pelvis", Vector3(0.36, 0.2, 0.24), Vector3(0, 0.76, 0), jeans, "fabric", 10.0)
	PropKit.box(pelvis, Vector3(0.38, 0.045, 0.255), Vector3(0, 0.07, 0), Color(0.12, 0.1, 0.09), "noise")
	PropKit.box(pelvis, Vector3(0.055, 0.05, 0.03), Vector3(0, 0.07, -0.13), yellow, "metal")

	# Торс в худи.
	_torso = _part("Torso", Vector3(0.42, 0.56, 0.24), Vector3(0, 1.14, 0), hoodie, "fabric", 18.0)
	PropKit.box(_torso, Vector3(0.3, 0.13, 0.1), Vector3(0, 0.24, 0.16), hoodie_d, "fabric")
	PropKit.box(_torso, Vector3(0.4, 0.055, 0.018), Vector3(0, 0.12, 0.123), yellow, "fabric")
	PropKit.box(_torso, Vector3(0.03, 0.26, 0.02), Vector3(0, 0.17, 0.124), Color(0.8, 0.8, 0.76), "fabric")
	PropKit.box(_torso, Vector3(0.26, 0.12, 0.03), Vector3(0, -0.1, 0.123), hoodie_d, "fabric")

	# Голова в наушниках.
	var head := _part("Head", Vector3(0.27, 0.28, 0.27), Vector3(0, 1.59, 0), skin, "noise", 4.0)
	PropKit.box(head, Vector3(0.282, 0.075, 0.282), Vector3(0, 0.105, 0.01), Color(0.16, 0.11, 0.08), "noise")
	PropKit.box(head, Vector3(0.285, 0.04, 0.18), Vector3(0, 0.135, 0.045), Color(0.16, 0.11, 0.08), "noise")
	PropKit.box(head, Vector3(0.055, 0.14, 0.12), Vector3(-0.155, 0.0, 0.0), dark, "noise")
	PropKit.box(head, Vector3(0.055, 0.14, 0.12), Vector3(0.155, 0.0, 0.0), dark, "noise")
	PropKit.box(head, Vector3(0.34, 0.04, 0.065), Vector3(0, 0.145, 0.0), dark, "noise")
	PropKit.box(head, Vector3(0.05, 0.04, 0.02), Vector3(-0.065, 0.015, -0.138), Color(0.05, 0.05, 0.06), "noise")
	PropKit.box(head, Vector3(0.05, 0.04, 0.02), Vector3(0.065, 0.015, -0.138), Color(0.05, 0.05, 0.06), "noise")

	# Руки (цельные воксельные сегменты: рукав + кисть).
	var arm_l := _part("ArmL", Vector3(0.13, 0.62, 0.15), Vector3(-0.3, 1.08, 0), hoodie, "fabric", 3.6)
	var arm_r := _part("ArmR", Vector3(0.13, 0.62, 0.15), Vector3(0.3, 1.08, 0), hoodie, "fabric", 3.6)
	PropKit.box(arm_l, Vector3(0.115, 0.12, 0.13), Vector3(0, -0.34, 0), skin, "noise")
	PropKit.box(arm_r, Vector3(0.115, 0.12, 0.13), Vector3(0, -0.34, 0), skin, "noise")
	PropKit.box(arm_l, Vector3(0.136, 0.045, 0.156), Vector3(0, -0.26, 0), hoodie_d, "fabric")
	PropKit.box(arm_r, Vector3(0.136, 0.045, 0.156), Vector3(0, -0.26, 0), hoodie_d, "fabric")

	# Ноги (джинсы + кроссовки).
	var leg_l := _part("LegL", Vector3(0.16, 0.7, 0.2), Vector3(-0.105, 0.36, 0), jeans, "fabric", 7.5)
	var leg_r := _part("LegR", Vector3(0.16, 0.7, 0.2), Vector3(0.105, 0.36, 0), jeans, "fabric", 7.5)
	for leg in [leg_l, leg_r]:
		PropKit.box(leg, Vector3(0.175, 0.11, 0.29), Vector3(0, -0.29, -0.055), shoe, "noise")
		PropKit.box(leg, Vector3(0.18, 0.035, 0.3), Vector3(0, -0.335, -0.055), Color(0.3, 0.3, 0.31), "noise")

	# Реактивный рюкзак на спине (виден в третьем лице).
	_build_jetpack(yellow, dark)

	# Сочленения ragdoll.
	_joint(pelvis, _torso, Vector3(0, 0.86, 0), 55.0, 25.0)
	_joint(_torso, head, Vector3(0, 1.43, 0), 55.0, 30.0)
	_joint(_torso, arm_l, Vector3(-0.235, 1.35, 0), 75.0, 30.0)
	_joint(_torso, arm_r, Vector3(0.235, 1.35, 0), 75.0, 30.0)
	_joint(pelvis, leg_l, Vector3(-0.105, 0.72, 0), 60.0, 22.0)
	_joint(pelvis, leg_r, Vector3(0.105, 0.72, 0), 60.0, 22.0)


func _build_tokha() -> void:
	# ГРОМ: плотное телосложение, тёмное худи с жёлтой эмблемой-молнией,
	# очки с золотой оправой, золотая цепь и золотой микрофон.
	var hoodie := Color(0.11, 0.115, 0.15)
	var hoodie_d := Color(0.07, 0.075, 0.1)
	var jeans := Color(0.15, 0.17, 0.23)
	var skin := Color(0.82, 0.63, 0.5)
	var skin_d := Color(0.7, 0.52, 0.41)
	# Светлые (блонд) волосы Грома.
	var hair := Color(0.84, 0.74, 0.47)
	var hair_l := Color(0.97, 0.9, 0.66)
	var brow := Color(0.6, 0.48, 0.28)
	var gold := Color(0.98, 0.8, 0.28)
	var dark := Color(0.06, 0.06, 0.08)
	var white := Color(0.93, 0.93, 0.9)
	var shoe := Color(0.84, 0.84, 0.82)

	# Широкий таз / джинсы.
	var pelvis := _part("Pelvis", Vector3(0.46, 0.24, 0.32), Vector3(0, 0.78, 0), jeans, "fabric", 12.0)
	PropKit.box(pelvis, Vector3(0.48, 0.052, 0.33), Vector3(0, 0.085, 0), dark, "noise")
	PropKit.box(pelvis, Vector3(0.07, 0.065, 0.035), Vector3(0, 0.085, 0.17), gold, "metal")

	# Крупный торс в тёмном худи + «пузо».
	_torso = _part("Torso", Vector3(0.62, 0.6, 0.42), Vector3(0, 1.2, 0), hoodie, "fabric", 24.0)
	PropKit.box(_torso, Vector3(0.52, 0.3, 0.14), Vector3(0, -0.02, 0.21), hoodie, "fabric")
	PropKit.box(_torso, Vector3(0.64, 0.07, 0.43), Vector3(0, -0.265, 0), hoodie_d, "fabric")
	PropKit.box(_torso, Vector3(0.46, 0.16, 0.18), Vector3(0, 0.29, -0.15), hoodie_d, "fabric")
	# Оригинальная эмблема Грома: жёлтая молния и две звезды-искры на груди.
	PropKit.box(_torso, Vector3(0.1, 0.07, 0.026), Vector3(0.03, 0.19, 0.214), gold, "fabric")
	PropKit.box(_torso, Vector3(0.1, 0.07, 0.028), Vector3(-0.02, 0.125, 0.216), gold, "fabric")
	PropKit.box(_torso, Vector3(0.085, 0.07, 0.03), Vector3(0.015, 0.06, 0.218), gold, "fabric")
	PropKit.box(_torso, Vector3(0.045, 0.03, 0.032), Vector3(0.03, 0.19, 0.22), white, "fabric")
	for px in [-1.0, 1.0]:
		PropKit.box(_torso, Vector3(0.07, 0.07, 0.026), Vector3(px * 0.18, 0.15, 0.21), gold, "fabric")
		PropKit.box(_torso, Vector3(0.03, 0.03, 0.03), Vector3(px * 0.18, 0.15, 0.216), white, "fabric")
	# Золотая цепь на шее.
	for i in 5:
		var cx := -0.16 + i * 0.08
		var cy := 0.3 - 0.04 * (1.0 - absf(float(i) - 2.0) / 2.6)
		PropKit.box(_torso, Vector3(0.05, 0.05, 0.04), Vector3(cx, cy, 0.2), gold, "metal", Vector3(0, 0, 0.78))
	PropKit.box(_torso, Vector3(0.08, 0.09, 0.035), Vector3(0, 0.19, 0.22), gold, "metal")

	# Голова: второй подбородок, светлые волосы, очки с золотой оправой.
	var head := _part("Head", Vector3(0.35, 0.33, 0.34), Vector3(0, 1.68, 0), skin, "noise", 5.0)
	PropKit.box(head, Vector3(0.3, 0.09, 0.14), Vector3(0, -0.16, 0.1), skin_d, "noise")
	PropKit.box(head, Vector3(0.38, 0.14, 0.37), Vector3(0, 0.17, -0.01), hair, "noise")
	PropKit.box(head, Vector3(0.36, 0.06, 0.3), Vector3(0, 0.245, 0.0), hair_l, "noise")
	PropKit.box(head, Vector3(0.38, 0.1, 0.07), Vector3(0, 0.11, 0.165), hair, "noise")
	PropKit.box(head, Vector3(0.07, 0.22, 0.34), Vector3(-0.19, 0.03, -0.01), hair, "noise")
	PropKit.box(head, Vector3(0.07, 0.22, 0.34), Vector3(0.19, 0.03, -0.01), hair, "noise")
	PropKit.box(head, Vector3(0.08, 0.16, 0.14), Vector3(-0.2, 0.0, 0.02), skin_d, "noise")
	PropKit.box(head, Vector3(0.08, 0.16, 0.14), Vector3(0.2, 0.0, 0.02), skin_d, "noise")
	for sx in [-1.0, 1.0]:
		PropKit.box(head, Vector3(0.135, 0.1, 0.025), Vector3(sx * 0.09, 0.02, 0.178), gold, "metal")
		PropKit.box(head, Vector3(0.105, 0.07, 0.02), Vector3(sx * 0.09, 0.02, 0.19), Color(0.56, 0.75, 0.87), "noise")
		PropKit.box(head, Vector3(0.035, 0.042, 0.022), Vector3(sx * 0.085, 0.02, 0.203), dark, "noise")
		PropKit.box(head, Vector3(0.02, 0.02, 0.2), Vector3(sx * 0.205, 0.04, 0.08), gold, "metal")
		PropKit.box(head, Vector3(0.1, 0.026, 0.02), Vector3(sx * 0.09, 0.092, 0.18), brow, "noise", Vector3(0, 0, sx * 0.18))
	PropKit.box(head, Vector3(0.05, 0.022, 0.022), Vector3(0, 0.03, 0.184), gold, "metal")
	PropKit.box(head, Vector3(0.11, 0.028, 0.02), Vector3(0.01, -0.085, 0.176), Color(0.4, 0.22, 0.2), "noise")

	# Широкие руки в тёмных рукавах; в правой — золотой микрофон.
	var arm_l := _part("ArmL", Vector3(0.19, 0.56, 0.22), Vector3(-0.42, 1.12, 0), hoodie, "fabric", 4.5)
	var arm_r := _part("ArmR", Vector3(0.19, 0.56, 0.22), Vector3(0.42, 1.12, 0), hoodie, "fabric", 4.5)
	for arm in [arm_l, arm_r]:
		PropKit.box(arm, Vector3(0.16, 0.16, 0.18), Vector3(0, -0.31, 0.02), skin, "noise")
		PropKit.box(arm, Vector3(0.2, 0.05, 0.23), Vector3(0, -0.22, 0), hoodie_d, "fabric")
	PropKit.cyl(arm_r, 0.028, 0.034, 0.3, Vector3(0.02, -0.36, 0.16), Color(0.15, 0.15, 0.18), "metal", Vector3(0.35, 0, 0), 10)
	PropKit.sphere(arm_r, 0.085, Vector3(0.02, -0.26, 0.27), gold, "metal")
	PropKit.cyl(arm_r, 0.088, 0.088, 0.04, Vector3(0.02, -0.26, 0.262), Color(0.2, 0.2, 0.22), "metal", Vector3(0.35, 0, 0), 12)

	# Ноги (тёмные джинсы + светлые кроссовки).
	var leg_l := _part("LegL", Vector3(0.21, 0.68, 0.25), Vector3(-0.15, 0.37, 0), jeans, "fabric", 9.0)
	var leg_r := _part("LegR", Vector3(0.21, 0.68, 0.25), Vector3(0.15, 0.37, 0), jeans, "fabric", 9.0)
	for leg in [leg_l, leg_r]:
		PropKit.box(leg, Vector3(0.23, 0.12, 0.35), Vector3(0, -0.28, -0.06), shoe, "noise")
		PropKit.box(leg, Vector3(0.235, 0.04, 0.36), Vector3(0, -0.335, -0.06), dark, "noise")

	# Сочленения ragdoll (те же имена частей: Pelvis, Torso, Head, ArmL, ArmR, LegL, LegR).
	_joint(pelvis, _torso, Vector3(0, 0.9, 0), 55.0, 26.0)
	_joint(_torso, head, Vector3(0, 1.44, 0), 55.0, 30.0)
	_joint(_torso, arm_l, Vector3(-0.32, 1.34, 0), 75.0, 30.0)
	_joint(_torso, arm_r, Vector3(0.32, 1.34, 0), 75.0, 30.0)
	_joint(pelvis, leg_l, Vector3(-0.15, 0.72, 0), 60.0, 22.0)
	_joint(pelvis, leg_r, Vector3(0.15, 0.72, 0), 60.0, 22.0)


func _build_engineer() -> void:
	# ИНЖЕНЕР: тёмная рабочая куртка, оранжевый жилет со светоотражающими полосами, седая борода и каска.
	var work := Color(0.15, 0.26, 0.25)
	var orange := Color(0.88, 0.46, 0.16)
	var orange_l := Color(0.98, 0.6, 0.22)
	var reflect := Color(0.86, 0.88, 0.72)
	var jeans := Color(0.17, 0.2, 0.25)
	var skin := Color(0.79, 0.6, 0.48)
	var hair := Color(0.5, 0.5, 0.54)
	var boot := Color(0.3, 0.22, 0.16)
	var dark := Color(0.07, 0.08, 0.1)
	var steel := Color(0.56, 0.6, 0.66)

	var pelvis := _part("Pelvis", Vector3(0.42, 0.22, 0.27), Vector3(0, 0.78, 0), jeans, "fabric", 11.0)
	PropKit.box(pelvis, Vector3(0.44, 0.052, 0.285), Vector3(0, 0.08, 0), dark, "noise")
	PropKit.box(pelvis, Vector3(0.07, 0.08, 0.1), Vector3(-0.22, 0.04, 0.06), Color(0.6, 0.3, 0.1), "fabric")
	PropKit.box(pelvis, Vector3(0.06, 0.06, 0.035), Vector3(0, 0.08, 0.15), steel, "metal")

	_torso = _part("Torso", Vector3(0.54, 0.58, 0.34), Vector3(0, 1.2, 0), work, "fabric", 22.0)
	for vx in [-0.17, 0.17]:
		PropKit.box(_torso, Vector3(0.17, 0.46, 0.03), Vector3(vx, 0.02, 0.172), orange, "fabric")
		PropKit.box(_torso, Vector3(0.17, 0.46, 0.03), Vector3(vx, 0.02, -0.172), orange, "fabric")
	for sy in [0.16, -0.14]:
		PropKit.box(_torso, Vector3(0.52, 0.06, 0.35), Vector3(0, sy, 0), reflect, "fabric")
	PropKit.box(_torso, Vector3(0.555, 0.1, 0.35), Vector3(0, 0.25, 0), Color(0.22, 0.35, 0.33), "fabric")
	PropKit.box(_torso, Vector3(0.03, 0.5, 0.02), Vector3(0, 0.0, 0.176), Color(0.3, 0.33, 0.38), "metal")
	PropKit.box(_torso, Vector3(0.1, 0.075, 0.03), Vector3(-0.17, 0.14, 0.19), Color(0.93, 0.93, 0.9), "fabric")

	var head := _part("Head", Vector3(0.31, 0.31, 0.3), Vector3(0, 1.66, 0), skin, "noise", 4.5)
	PropKit.box(head, Vector3(0.24, 0.11, 0.09), Vector3(0, -0.1, 0.115), hair, "noise")
	PropKit.box(head, Vector3(0.18, 0.04, 0.035), Vector3(0, -0.035, 0.165), Color(0.68, 0.68, 0.72), "noise")
	PropKit.box(head, Vector3(0.34, 0.12, 0.3), Vector3(0, 0.11, -0.015), hair, "noise")
	# оранжевая каска с полями и гребнем.
	PropKit.box(head, Vector3(0.47, 0.045, 0.46), Vector3(0, 0.2, 0), Color(0.6, 0.3, 0.1), "noise")
	PropKit.box(head, Vector3(0.4, 0.1, 0.38), Vector3(0, 0.25, 0), orange, "noise")
	PropKit.box(head, Vector3(0.3, 0.08, 0.28), Vector3(0, 0.32, 0), orange_l, "noise")
	PropKit.box(head, Vector3(0.07, 0.08, 0.42), Vector3(0, 0.27, 0), orange_l, "noise")
	PropKit.box(head, Vector3(0.12, 0.07, 0.025), Vector3(0, 0.25, 0.2), Color(0.93, 0.93, 0.9), "fabric")

	var arm_l := _part("ArmL", Vector3(0.19, 0.58, 0.22), Vector3(-0.36, 1.12, 0), work, "fabric", 4.2)
	var arm_r := _part("ArmR", Vector3(0.19, 0.58, 0.22), Vector3(0.36, 1.12, 0), work, "fabric", 4.2)
	for arm in [arm_l, arm_r]:
		PropKit.box(arm, Vector3(0.195, 0.05, 0.225), Vector3(0, 0.08, 0), reflect, "fabric")
		PropKit.box(arm, Vector3(0.165, 0.2, 0.18), Vector3(0, -0.17, 0.02), skin, "noise")
		PropKit.box(arm, Vector3(0.16, 0.16, 0.18), Vector3(0, -0.32, 0.025), Color(0.86, 0.68, 0.56), "noise")
	# разводной ключ в правой руке и свёрнутый чертёж в левой.
	PropKit.box(arm_r, Vector3(0.05, 0.46, 0.06), Vector3(0.02, -0.4, 0.1), steel, "metal")
	PropKit.box(arm_r, Vector3(0.16, 0.14, 0.075), Vector3(0.02, -0.62, 0.1), steel, "metal")
	PropKit.cyl(arm_l, 0.048, 0.048, 0.56, Vector3(0.02, -0.36, 0.15), Color(0.66, 0.8, 0.94), "fabric", Vector3(0.95, 0.12, 0.28), 10)

	var leg_l := _part("LegL", Vector3(0.2, 0.66, 0.24), Vector3(-0.14, 0.36, 0), jeans, "fabric", 8.0)
	var leg_r := _part("LegR", Vector3(0.2, 0.66, 0.24), Vector3(0.14, 0.36, 0), jeans, "fabric", 8.0)
	for leg in [leg_l, leg_r]:
		PropKit.box(leg, Vector3(0.22, 0.13, 0.34), Vector3(0, -0.27, -0.05), boot, "noise")
		PropKit.box(leg, Vector3(0.225, 0.04, 0.35), Vector3(0, -0.33, -0.05), dark, "noise")

	_joint(pelvis, _torso, Vector3(0, 0.9, 0), 55.0, 26.0)
	_joint(_torso, head, Vector3(0, 1.44, 0), 55.0, 30.0)
	_joint(_torso, arm_l, Vector3(-0.32, 1.34, 0), 75.0, 30.0)
	_joint(_torso, arm_r, Vector3(0.32, 1.34, 0), 75.0, 30.0)
	_joint(pelvis, leg_l, Vector3(-0.14, 0.72, 0), 60.0, 22.0)
	_joint(pelvis, leg_r, Vector3(0.14, 0.72, 0), 60.0, 22.0)


func _build_clipper() -> void:
	# КЛИПМЕЙКЕР: розовая бомбер-куртка с кремовыми рукавами, бирюзовая кепка и селфи-палка с кольцевой лампой.
	var jacket := Color(0.8, 0.2, 0.43)
	var cream := Color(0.89, 0.85, 0.84)
	var jeans := Color(0.14, 0.17, 0.25)
	var skin := Color(0.82, 0.64, 0.52)
	var skin_d := Color(0.69, 0.51, 0.41)
	var cyan := Color(0.2, 0.78, 0.9)
	var cyan_d := Color(0.1, 0.46, 0.58)
	var dark := Color(0.07, 0.075, 0.1)
	var white := Color(0.93, 0.93, 0.9)
	var hair := Color(0.13, 0.1, 0.11)

	var pelvis := _part("Pelvis", Vector3(0.41, 0.22, 0.25), Vector3(0, 0.78, 0), jeans, "fabric", 10.0)
	PropKit.box(pelvis, Vector3(0.43, 0.05, 0.27), Vector3(0, 0.08, 0), dark, "noise")
	PropKit.box(pelvis, Vector3(0.055, 0.05, 0.03), Vector3(0, 0.08, 0.14), cyan, "metal")

	_torso = _part("Torso", Vector3(0.5, 0.56, 0.33), Vector3(0, 1.2, 0), jacket, "fabric", 20.0)
	PropKit.box(_torso, Vector3(0.53, 0.085, 0.345), Vector3(0, 0.24, 0), cream, "fabric")
	PropKit.box(_torso, Vector3(0.51, 0.07, 0.345), Vector3(0, -0.26, 0), cream, "fabric")
	PropKit.box(_torso, Vector3(0.52, 0.025, 0.35), Vector3(0, -0.29, 0), cyan, "fabric")
	PropKit.box(_torso, Vector3(0.22, 0.17, 0.025), Vector3(-0.03, 0.06, 0.175), white, "fabric")
	PropKit.box(_torso, Vector3(0.05, 0.1, 0.028), Vector3(-0.06, 0.06, 0.18), cyan, "fabric")
	PropKit.box(_torso, Vector3(0.06, 0.055, 0.028), Vector3(-0.015, 0.06, 0.18), cyan, "fabric")
	PropKit.box(_torso, Vector3(0.1, 0.05, 0.03), Vector3(0.17, 0.2, 0.172), dark, "fabric")
	PropKit.box(_torso, Vector3(0.075, 0.02, 0.026), Vector3(0, 0.0, 0.172), Color(0.3, 0.33, 0.38), "metal", Vector3(0, 0, PI * 0.5))
	# наушники на шее.
	PropKit.box(_torso, Vector3(0.36, 0.065, 0.08), Vector3(0, 0.4, -0.11), dark, "noise")
	PropKit.box(_torso, Vector3(0.09, 0.12, 0.11), Vector3(-0.22, 0.31, 0.05), cyan_d, "noise")
	PropKit.box(_torso, Vector3(0.09, 0.12, 0.11), Vector3(0.22, 0.31, 0.05), cyan_d, "noise")

	var head := _part("Head", Vector3(0.3, 0.3, 0.29), Vector3(0, 1.66, 0), skin, "noise", 4.2)
	PropKit.box(head, Vector3(0.31, 0.17, 0.09), Vector3(0, 0.07, -0.14), hair, "noise")
	PropKit.box(head, Vector3(0.15, 0.06, 0.05), Vector3(-0.06, 0.13, 0.14), cyan, "noise")
	PropKit.box(head, Vector3(0.1, 0.055, 0.05), Vector3(0.06, 0.135, 0.135), Color(0.5, 0.93, 1.0), "noise")
	# бирюзовая кепка с козырьком.
	PropKit.box(head, Vector3(0.35, 0.1, 0.34), Vector3(0, 0.18, 0), cyan_d, "fabric")
	PropKit.box(head, Vector3(0.31, 0.08, 0.3), Vector3(0, 0.25, 0), cyan, "fabric")
	PropKit.box(head, Vector3(0.2, 0.04, 0.2), Vector3(0, 0.305, 0), Color(0.5, 0.93, 1.0), "fabric")
	PropKit.box(head, Vector3(0.3, 0.035, 0.23), Vector3(0, 0.14, 0.235), cyan_d, "fabric")
	PropKit.box(head, Vector3(0.075, 0.065, 0.02), Vector3(0, 0.23, 0.17), white, "fabric")

	var arm_l := _part("ArmL", Vector3(0.18, 0.58, 0.2), Vector3(-0.33, 1.12, 0), cream, "fabric", 3.8)
	var arm_r := _part("ArmR", Vector3(0.18, 0.58, 0.2), Vector3(0.33, 1.12, 0), cream, "fabric", 3.8)
	for arm in [arm_l, arm_r]:
		PropKit.box(arm, Vector3(0.19, 0.07, 0.21), Vector3(0, 0.2, 0), jacket, "fabric")
		PropKit.box(arm, Vector3(0.17, 0.055, 0.2), Vector3(0, -0.24, 0), cyan, "fabric")
		PropKit.box(arm, Vector3(0.15, 0.15, 0.17), Vector3(0, -0.32, 0.025), skin, "noise")
	# селфи-палка с кольцевой лампой в правой руке.
	PropKit.box(arm_r, Vector3(0.03, 0.5, 0.03), Vector3(0.02, -0.45, 0.14), Color(0.3, 0.33, 0.38), "metal", Vector3(0.3, 0, 0))
	PropKit.box(arm_r, Vector3(0.16, 0.28, 0.028), Vector3(0.02, -0.64, 0.26), dark, "noise")
	PropKit.box(arm_r, Vector3(0.13, 0.22, 0.014), Vector3(0.02, -0.64, 0.278), Color(0.52, 0.86, 1.0), "screen")
	var tor := TorusMesh.new()
	tor.inner_radius = 0.13
	tor.outer_radius = 0.175
	var ring := MeshInstance3D.new()
	ring.mesh = tor
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1.0, 0.82, 0.78)
	rm.emission_enabled = true
	rm.emission = Color(1.0, 0.62, 0.74)
	rm.emission_energy_multiplier = 2.2
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rm
	ring.position = Vector3(0.02, -0.64, 0.25)
	ring.rotation = Vector3(PI * 0.5, 0, 0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arm_r.add_child(ring)

	var leg_l := _part("LegL", Vector3(0.18, 0.66, 0.21), Vector3(-0.13, 0.36, 0), jeans, "fabric", 7.5)
	var leg_r := _part("LegR", Vector3(0.18, 0.66, 0.21), Vector3(0.13, 0.36, 0), jeans, "fabric", 7.5)
	for leg in [leg_l, leg_r]:
		PropKit.box(leg, Vector3(0.2, 0.12, 0.32), Vector3(0, -0.27, -0.05), white, "noise")
		PropKit.box(leg, Vector3(0.205, 0.04, 0.33), Vector3(0, -0.33, -0.05), cyan_d, "noise")
	PropKit.box(leg_r, Vector3(0.08, 0.055, 0.03), Vector3(0, -0.02, 0.11), skin_d, "noise")

	_joint(pelvis, _torso, Vector3(0, 0.9, 0), 55.0, 26.0)
	_joint(_torso, head, Vector3(0, 1.44, 0), 55.0, 30.0)
	_joint(_torso, arm_l, Vector3(-0.3, 1.34, 0), 75.0, 30.0)
	_joint(_torso, arm_r, Vector3(0.3, 1.34, 0), 75.0, 30.0)
	_joint(pelvis, leg_l, Vector3(-0.13, 0.72, 0), 60.0, 22.0)
	_joint(pelvis, leg_r, Vector3(0.13, 0.72, 0), 60.0, 22.0)


## «Строитель» из песочницы: полностью белая фигура без лица, на голове оранжевая каска.
func _build_builder() -> void:
	var white := Color(0.95, 0.95, 0.96)
	var white_d := Color(0.83, 0.85, 0.89)
	var white_l := Color(0.99, 0.99, 1.0)
	var hat := Color(1.0, 0.52, 0.12)
	var hat_d := Color(0.82, 0.38, 0.06)

	var pelvis := _part("Pelvis", Vector3(0.38, 0.2, 0.25), Vector3(0, 0.76, 0), white, "noise", 10.0)
	PropKit.box(pelvis, Vector3(0.4, 0.06, 0.265), Vector3(0, 0.06, 0), white_d, "noise")

	# Торс — гладкий белый манекен без надписей и деталей.
	_torso = _part("Torso", Vector3(0.44, 0.58, 0.25), Vector3(0, 1.14, 0), white, "noise", 18.0)
	PropKit.box(_torso, Vector3(0.03, 0.48, 0.262), Vector3(0, 0.0, 0), white_d, "noise")
	PropKit.box(_torso, Vector3(0.46, 0.05, 0.27), Vector3(0, -0.24, 0), white_d, "noise")

	# Голова без лица + оранжевая каска (поля, купол, гребень).
	var head := _part("Head", Vector3(0.28, 0.3, 0.28), Vector3(0, 1.58, 0), white, "noise", 4.0)
	PropKit.box(head, Vector3(0.4, 0.045, 0.4), Vector3(0, 0.14, -0.02), hat_d, "noise")
	PropKit.box(head, Vector3(0.31, 0.13, 0.32), Vector3(0, 0.225, 0), hat, "noise")
	PropKit.box(head, Vector3(0.24, 0.06, 0.26), Vector3(0, 0.31, 0), hat, "noise")
	PropKit.box(head, Vector3(0.06, 0.07, 0.34), Vector3(0, 0.325, 0), hat_d, "noise")

	# Белые руки и ноги.
	var arm_l := _part("ArmL", Vector3(0.14, 0.62, 0.16), Vector3(-0.31, 1.08, 0), white, "noise", 3.6)
	var arm_r := _part("ArmR", Vector3(0.14, 0.62, 0.16), Vector3(0.31, 1.08, 0), white, "noise", 3.6)
	for arm in [arm_l, arm_r]:
		PropKit.box(arm, Vector3(0.125, 0.045, 0.145), Vector3(0, -0.27, 0), white_d, "noise")
		PropKit.box(arm, Vector3(0.13, 0.15, 0.14), Vector3(0, -0.36, 0), white_l, "noise")
	var leg_l := _part("LegL", Vector3(0.17, 0.7, 0.21), Vector3(-0.105, 0.36, 0), white, "noise", 7.5)
	var leg_r := _part("LegR", Vector3(0.17, 0.7, 0.21), Vector3(0.105, 0.36, 0), white, "noise", 7.5)
	for leg in [leg_l, leg_r]:
		PropKit.box(leg, Vector3(0.18, 0.045, 0.22), Vector3(0, -0.24, 0), white_d, "noise")
		PropKit.box(leg, Vector3(0.185, 0.12, 0.3), Vector3(0, -0.29, -0.055), white_d, "noise")
		PropKit.box(leg, Vector3(0.19, 0.04, 0.31), Vector3(0, -0.34, -0.055), white_l, "noise")

	_joint(pelvis, _torso, Vector3(0, 0.86, 0), 55.0, 25.0)
	_joint(_torso, head, Vector3(0, 1.43, 0), 55.0, 30.0)
	_joint(_torso, arm_l, Vector3(-0.235, 1.35, 0), 75.0, 30.0)
	_joint(_torso, arm_r, Vector3(0.235, 1.35, 0), 75.0, 30.0)
	_joint(pelvis, leg_l, Vector3(-0.105, 0.72, 0), 60.0, 22.0)
	_joint(pelvis, leg_r, Vector3(0.105, 0.72, 0), 60.0, 22.0)


func _part(part_name: String, size: Vector3, local_pos: Vector3, color: Color, pattern: String, mass: float) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.name = part_name
	rb.position = local_pos
	rb.mass = mass
	rb.collision_layer = 2
	rb.collision_mask = 11
	rb.angular_damp = 0.18
	rb.linear_damp = 0.03
	var pm := PhysicsMaterial.new()
	pm.friction = 0.85
	pm.bounce = 0.04
	rb.physics_material_override = pm
	add_child(rb)
	PropKit.box(rb, size, Vector3.ZERO, color, pattern)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	rb.add_child(cs)
	rb.linear_velocity = _base_vel * 0.8 + _push + Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(0.1, 0.7), _rng.randf_range(-0.5, 0.5))
	rb.angular_velocity = Vector3(_rng.randf_range(-_spin, _spin), _rng.randf_range(-_spin * 0.5, _spin * 0.5), _rng.randf_range(-_spin, _spin))
	_parts.append(rb)
	return rb


func _joint(a: RigidBody3D, b: RigidBody3D, anchor_local: Vector3, swing_deg: float, twist_deg: float) -> void:
	var j := ConeTwistJoint3D.new()
	j.name = "Joint_%s_%s" % [a.name, b.name]
	j.position = anchor_local
	add_child(j)
	j.node_a = NodePath("../" + str(a.name))
	j.node_b = NodePath("../" + str(b.name))
	j.exclude_nodes_from_collision = true
	j.swing_span = deg_to_rad(swing_deg)
	j.twist_span = deg_to_rad(twist_deg)
	j.bias = 0.25
	j.softness = 0.85
	j.relaxation = 1.0


func _build_jetpack(accent: Color, dark: Color) -> void:
	var metal := Color(0.2, 0.22, 0.25)
	# Корпус рюкзака на спине (+Z — спина, персонаж смотрит в -Z).
	PropKit.box(_torso, Vector3(0.3, 0.4, 0.15), Vector3(0, 0.0, 0.195), metal, "metal")
	PropKit.box(_torso, Vector3(0.33, 0.07, 0.17), Vector3(0, 0.17, 0.2), dark, "fabric")
	PropKit.box(_torso, Vector3(0.33, 0.06, 0.17), Vector3(0, -0.16, 0.2), accent, "metal")
	# Два воксельных баллона-ускорителя.
	for sx in [-1.0, 1.0]:
		PropKit.cyl(_torso, 0.06, 0.06, 0.38, Vector3(sx * 0.115, 0.0, 0.3), accent, "metal", Vector3.ZERO, 12)
		PropKit.cyl(_torso, 0.066, 0.066, 0.045, Vector3(sx * 0.115, 0.115, 0.3), dark, "metal", Vector3.ZERO, 12)
		PropKit.cyl(_torso, 0.066, 0.066, 0.045, Vector3(sx * 0.115, -0.09, 0.3), dark, "metal", Vector3.ZERO, 12)
		PropKit.cyl(_torso, 0.07, 0.048, 0.11, Vector3(sx * 0.115, -0.23, 0.3), dark, "metal", Vector3.ZERO, 12)
		PropKit.cyl(_torso, 0.05, 0.062, 0.07, Vector3(sx * 0.115, 0.21, 0.3), metal, "metal", Vector3.ZERO, 12)
	PropKit.box(_torso, Vector3(0.09, 0.05, 0.035), Vector3(0, 0.05, 0.38), Color(0.9, 0.35, 0.2), "glow")


func get_focus_position() -> Vector3:
	if _torso != null and is_instance_valid(_torso):
		return _torso.global_position
	return global_position + Vector3(0, 1.1, 0)
