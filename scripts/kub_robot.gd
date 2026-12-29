class_name KubRobot
extends Node3D
## К.У.Б. — Кибернетический Учебный Бот: маленький парящий кубик-робот
## с экраном-лицом (пиксельные глаза и рот), антенной, жёлтыми вставками и соплами.
## Помогает игроку в обучающем домике: летает к целям, следит за игроком, меняет настроение.

var _body: Node3D
var _eye_l: MeshInstance3D
var _eye_r: MeshInstance3D
var _mouth: MeshInstance3D
var _face_mat: StandardMaterial3D
var _flame_l: MeshInstance3D
var _flame_r: MeshInstance3D
var _light: OmniLight3D
var _arm_l: Node3D
var _arm_r: Node3D

var _t := 0.0
var _base_y := 0.0
var _target := Vector3.ZERO
var _has_target := false
var _look_target := Vector3.ZERO
var _mood := "idle"
var _blink_t := 2.2
var _blink_anim := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 4242
	_build()


func _build() -> void:
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	var white := Color(0.92, 0.92, 0.88)
	var white_d := Color(0.78, 0.79, 0.76)
	var yellow := Color(0.98, 0.75, 0.2)
	var dark := Color(0.09, 0.1, 0.13)
	var metal := Color(0.35, 0.38, 0.42)
	# Корпус-кубик.
	PropKit.box(_body, Vector3(0.62, 0.54, 0.5), Vector3.ZERO, white, "noise")
	PropKit.box(_body, Vector3(0.64, 0.1, 0.52), Vector3(0, -0.24, 0), yellow, "noise")
	PropKit.box(_body, Vector3(0.52, 0.055, 0.46), Vector3(0, 0.295, 0), white_d, "noise")
	# Боковые «ушки»-накладки.
	PropKit.box(_body, Vector3(0.07, 0.24, 0.26), Vector3(-0.335, 0.02, 0.0), yellow, "noise")
	PropKit.box(_body, Vector3(0.07, 0.24, 0.26), Vector3(0.335, 0.02, 0.0), yellow, "noise")
	# Экран-лицо (смотрит в +Z).
	PropKit.box(_body, Vector3(0.48, 0.32, 0.05), Vector3(0, 0.03, 0.245), dark, "screen")
	PropKit.box(_body, Vector3(0.5, 0.03, 0.045), Vector3(0, 0.195, 0.255), yellow, "noise")
	PropKit.box(_body, Vector3(0.5, 0.03, 0.045), Vector3(0, -0.135, 0.255), yellow, "noise")
	_face_mat = StandardMaterial3D.new()
	_face_mat.albedo_color = Color(0.3, 0.92, 1.0)
	_face_mat.emission_enabled = true
	_face_mat.emission = Color(0.25, 0.9, 1.0)
	_face_mat.emission_energy_multiplier = 2.6
	_face_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_eye_l = _face_box(Vector3(0.085, 0.115, 0.025), Vector3(-0.115, 0.075, 0.276))
	_eye_r = _face_box(Vector3(0.085, 0.115, 0.025), Vector3(0.115, 0.075, 0.276))
	_mouth = _face_box(Vector3(0.17, 0.034, 0.025), Vector3(0.0, -0.055, 0.276))
	# Антенна с жёлтым шариком.
	PropKit.cyl(_body, 0.012, 0.012, 0.16, Vector3(0, 0.39, 0), metal, "metal", Vector3.ZERO, 8)
	var ball := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.05
	bm.height = 0.1
	bm.radial_segments = 10
	bm.rings = 5
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = yellow
	bmat.emission_enabled = true
	bmat.emission = yellow
	bmat.emission_energy_multiplier = 0.9
	ball.mesh = bm
	ball.material_override = bmat
	ball.position = Vector3(0, 0.5, 0)
	_body.add_child(ball)
	# Ручки-манипуляторы.
	_arm_l = Node3D.new()
	_arm_l.position = Vector3(-0.385, 0.0, 0.02)
	_body.add_child(_arm_l)
	PropKit.box(_arm_l, Vector3(0.09, 0.16, 0.15), Vector3(-0.02, -0.02, 0), white_d, "noise", Vector3(0, 0, -0.25))
	PropKit.box(_arm_l, Vector3(0.08, 0.07, 0.16), Vector3(-0.05, -0.11, 0.02), yellow, "noise")
	_arm_r = Node3D.new()
	_arm_r.position = Vector3(0.385, 0.0, 0.02)
	_body.add_child(_arm_r)
	PropKit.box(_arm_r, Vector3(0.09, 0.16, 0.15), Vector3(0.02, -0.02, 0), white_d, "noise", Vector3(0, 0, 0.25))
	PropKit.box(_arm_r, Vector3(0.08, 0.07, 0.16), Vector3(0.05, -0.11, 0.02), yellow, "noise")
	# Сопла и огоньки тяги.
	for sx in [-1.0, 1.0]:
		PropKit.cyl(_body, 0.065, 0.075, 0.09, Vector3(sx * 0.16, -0.31, 0.02), dark, "metal", Vector3.ZERO, 10)
		var flame := MeshInstance3D.new()
		var fm := CylinderMesh.new()
		fm.top_radius = 0.055
		fm.bottom_radius = 0.008
		fm.height = 0.16
		fm.radial_segments = 8
		flame.mesh = fm
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = Color(0.45, 0.9, 1.0)
		fmat.emission_enabled = true
		fmat.emission = Color(0.3, 0.85, 1.0)
		fmat.emission_energy_multiplier = 3.4
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flame.material_override = fmat
		flame.position = Vector3(sx * 0.16, -0.43, 0.02)
		_body.add_child(flame)
		if sx < 0.0:
			_flame_l = flame
		else:
			_flame_r = flame
	_light = OmniLight3D.new()
	_light.light_color = Color(0.55, 0.85, 1.0)
	_light.light_energy = 0.7
	_light.omni_range = 3.2
	_light.omni_attenuation = 1.4
	_light.shadow_enabled = false
	_light.position = Vector3(0, 0.1, 0.4)
	_body.add_child(_light)
	_apply_mood()


func _face_box(size: Vector3, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _face_mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(mi)
	return mi


func set_look_target(world_pos: Vector3) -> void:
	_look_target = world_pos


## Плавно перелететь к мировой точке (с учётом покачивания).
func fly_to(world_pos: Vector3) -> void:
	_target = world_pos
	_base_y = world_pos.y
	_has_target = true


func set_mood(mood: String) -> void:
	_mood = mood
	if _eye_l != null:
		_apply_mood()


func _apply_mood() -> void:
	if _eye_l == null or _mouth == null:
		return
	match _mood:
		"happy":
			_eye_l.scale.y = 0.62
			_eye_r.scale.y = 0.62
			_mouth.scale = Vector3(1.5, 1.6, 1.0)
			_mouth.position.y = -0.05
		"think":
			_eye_l.scale.y = 0.5
			_eye_r.scale.y = 1.0
			_mouth.scale = Vector3(0.7, 1.0, 1.0)
		"ooh":
			_eye_l.scale = Vector3(1.15, 1.25, 1.0)
			_eye_r.scale = Vector3(1.15, 1.25, 1.0)
			_mouth.scale = Vector3(0.55, 1.9, 1.0)
		_:
			_eye_l.scale = Vector3.ONE
			_eye_r.scale = Vector3.ONE
			_mouth.scale = Vector3.ONE
			_mouth.position.y = -0.055


func _process(delta: float) -> void:
	_t += delta
	if _body != null:
		_body.position.y = sin(_t * 2.3) * 0.055
		_body.rotation.z = sin(_t * 1.4) * 0.035
		_body.rotation.x = sin(_t * 1.1 + 0.7) * 0.03
	# Перелёт к цели.
	if _has_target:
		var pos := global_position
		var dy := _target.y - pos.y
		var flat := Vector3(_target.x - pos.x, 0.0, _target.z - pos.z)
		pos.x += flat.x * clampf(delta * 2.1, 0.0, 1.0)
		pos.z += flat.z * clampf(delta * 2.1, 0.0, 1.0)
		pos.y += dy * clampf(delta * 2.1, 0.0, 1.0)
		global_position = pos
		if flat.length() < 0.04 and absf(dy) < 0.04:
			_has_target = false
	# Смотрит на игрока/цель.
	if _look_target != Vector3.ZERO:
		var d := _look_target - global_position
		d.y = 0.0
		if d.length() > 0.15:
			rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), clampf(delta * 3.6, 0.0, 1.0))
	# Моргание и огоньки сопел.
	_blink_t -= delta
	if _blink_t <= 0.0:
		_blink_t = _rng.randf_range(2.2, 4.6)
		_blink_anim = 0.13
	if _blink_anim > 0.0:
		_blink_anim -= delta
		var sy := 0.12 if _blink_anim > 0.0 else 1.0
		_eye_l.scale.y = sy
		_eye_r.scale.y = sy
	elif _mood == "happy":
		_eye_l.scale.y = 0.62
		_eye_r.scale.y = 0.62
	var flick := 0.8 + 0.35 * sin(_t * 24.0)
	if _flame_l != null:
		_flame_l.scale = Vector3(1.0, flick, 1.0)
	if _flame_r != null:
		_flame_r.scale = Vector3(1.0, 0.8 + 0.35 * sin(_t * 27.0 + 1.3), 1.0)
	if _face_mat != null:
		_face_mat.emission_energy_multiplier = 2.4 + 0.45 * sin(_t * 3.1) + (0.5 if _mood == "happy" else 0.0)
