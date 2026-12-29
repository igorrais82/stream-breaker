class_name BoostZone
extends Area3D
## Бусты на локации: мокрая лужа, батут, спринт-плита и ледяная плита.

signal player_entered(kind: String)
signal player_exited(kind: String)

const PUDDLE_RADIUS := 1.55
const ICE_RADIUS := 1.45
const SPEED_RADIUS := 0.9
const TRAMPOLINE_RADIUS := 1.08

var kind := "puddle"
var radius := 1.5
var _anim := 0.0
var _squash := 0.0
var _bounce_cd := 0.0
var _trigger_cd := 0.0
var _tramp_top: Node3D
var _ring_mat: StandardMaterial3D
var _chevron_mats: Array = []
var _label: Label3D
# Графика (пресеты Gfx): зеркальные лужи/лёд на высоких и ультре.
var _water_mat: StandardMaterial3D
var _ice_mat: StandardMaterial3D
var _puddle_discs: Array = []
var _puddle_reflection: ShaderMaterial
var _gfx_level := -1


static func create(p_kind: String, pos: Vector3) -> BoostZone:
	var z := BoostZone.new()
	z.kind = p_kind
	z.position = pos
	z.name = "Boost_" + p_kind
	return z


func _ready() -> void:
	add_to_group("boost_" + kind)
	match kind:
		"puddle":
			radius = PUDDLE_RADIUS
			_build_puddle()
		"ice":
			radius = ICE_RADIUS
			_build_ice()
		"speed":
			radius = SPEED_RADIUS
			_build_speed_pad()
		"trampoline":
			radius = TRAMPOLINE_RADIUS
			_build_trampoline()
	collision_layer = 0
	collision_mask = 4
	monitoring = true
	monitorable = false
	var area_shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = 2.8 if kind == "trampoline" else 2.4
	area_shape.shape = cyl
	area_shape.position = Vector3(0, 1.3, 0)
	add_child(area_shape)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	set_graphics(Gfx.quality)


## Пресет графики: на ВЫСОКИХ и УЛЬТРА лужи на уровне земли становятся тёмными зеркалами
## с настоящим отражением дома, окон и неба (планарное отражение: WaterReflection + puddle.gdshader),
## лёд — более глянцевым. Лужи на этажах (y >= 0.2) и НИЗКИЕ/СРЕДНИЕ остаются полупрозрачными.
func set_graphics(level: int) -> void:
	level = clampi(level, 0, Gfx.PRESETS.size() - 1)
	if level == _gfx_level:
		return
	_gfx_level = level
	var p: Dictionary = Gfx.preset(level)
	var reflective: bool = bool(p["puddles"]) and Gfx.supports_advanced
	if kind == "puddle" and _water_mat != null:
		var wr: Node = _find_water_reflection()
		var refl_mat: ShaderMaterial = wr.call("material") if (reflective and wr != null and global_position.y < 0.2) else null
		if refl_mat != null:
			_puddle_reflection = refl_mat
			for d in _puddle_discs:
				if is_instance_valid(d):
					d.material_override = refl_mat
					# слой 1 — виден основной камере; слой 2 — метка «зеркальная вода», её пропускает зеркальная камера.
					d.layers = 3
		else:
			_puddle_reflection = null
			for d in _puddle_discs:
				if is_instance_valid(d):
					d.material_override = _water_mat
					d.layers = 1
	elif kind == "ice" and _ice_mat != null:
		if reflective:
			_ice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_ice_mat.albedo_color = Color(0.46, 0.74, 0.9, 0.86)
			_ice_mat.roughness = 0.04
			_ice_mat.metallic = 0.72
			_ice_mat.metallic_specular = 1.0
		else:
			_ice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_ice_mat.albedo_color = Color(0.58, 0.84, 0.97, 0.78)
			_ice_mat.roughness = 0.02
			_ice_mat.metallic = 0.25
			_ice_mat.metallic_specular = 1.0


## true, если лужа сейчас рисуется зеркалом с планарным отражением (для логов и тестов).
func has_planar_reflection() -> bool:
	return _puddle_reflection != null


func _find_water_reflection() -> Node:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("water_reflection")


func _process(delta: float) -> void:
	_anim += delta
	_bounce_cd = maxf(0.0, _bounce_cd - delta)
	_trigger_cd = maxf(0.0, _trigger_cd - delta)
	_squash = maxf(0.0, _squash - delta * 5.0)
	if kind == "trampoline":
		if _tramp_top != null:
			_tramp_top.position.y = -0.05 * _squash
		if _ring_mat != null:
			_ring_mat.emission_energy_multiplier = 2.1 + 0.55 * sin(_anim * 3.0) + 2.6 * _squash
	elif kind == "speed":
		for m in _chevron_mats:
			var mat: StandardMaterial3D = m
			mat.emission_energy_multiplier = 1.5 + 0.75 * sin(_anim * 4.0 + 0.4) + 2.5 * _squash
		_squash = maxf(0.0, _squash - delta * 2.0)
	elif kind == "puddle":
		if _ring_mat != null:
			_ring_mat.emission_energy_multiplier = 0.2 + 0.35 * (0.5 + 0.5 * sin(_anim * 1.7))


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	match kind:
		"puddle":
			body.call("set_zone_state", "puddle", true)
			player_entered.emit("puddle")
			Events.boost_triggered.emit("puddle")
			Sfx.play("splash", -5.0, 1.0, 0.1, 0.25)
		"ice":
			body.call("set_zone_state", "ice", true)
			player_entered.emit("ice")
			Events.boost_triggered.emit("ice")
		"speed":
			if _trigger_cd <= 0.0:
				_trigger_cd = 0.9
				body.call("grant_timed_boost", "speed", 5.0, 1.4)
				_squash = 1.0
				player_entered.emit("speed")
				Events.boost_triggered.emit("speed_pad")
				Sfx.play("boost", -3.0, 1.0, 0.05, 0.2)
		"trampoline":
			_try_bounce(body)


func _on_body_exited(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if kind == "puddle" or kind == "ice":
		# Если игрок одновременно попал в другую зону того же типа (например, перескочил
		# из одной лужи в другую за один кадр), не сбрасываем эффект.
		call_deferred("_finish_exit", body)


func _finish_exit(body: Node) -> void:
	if not is_instance_valid(body):
		return
	if kind == "puddle" or kind == "ice":
		for z in get_tree().get_nodes_in_group("boost_" + kind):
			if z == self or not (z is Area3D):
				continue
			if (z as Area3D).overlaps_body(body):
				return
		body.call("set_zone_state", kind, false)
		player_exited.emit(kind)


func _physics_process(_delta: float) -> void:
	if kind == "trampoline":
		for b in get_overlapping_bodies():
			if b.is_in_group("player"):
				_try_bounce(b)


func _try_bounce(body: Node) -> void:
	if _bounce_cd > 0.0:
		return
	var vel: Vector3 = body.get("velocity")
	if vel.y > 0.8:
		return
	_bounce_cd = 0.35
	_squash = 1.0
	body.call("trampoline_bounce", 12.4)
	player_entered.emit("trampoline")
	Events.boost_triggered.emit("trampoline")
	Sfx.play("trampoline", -2.0, 1.0, 0.06, 0.15)


# ====================================================================== ВИЗУАЛ

func _flat_mat(color: Color, emission: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.55
	if emission != Color.BLACK:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	return m


func _add_label(text: String, y: float, color: Color) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font = load("res://assets/fonts/PressStart2P.ttf")
	# Внутри дома (бусты на этажах) подписи компактнее, чтобы не перекрывать комнаты.
	var indoor := position.y > 0.4
	lbl.font_size = 16 if indoor else 24
	lbl.pixel_size = 0.0021 if indoor else 0.0038
	lbl.outline_size = 8 if indoor else 9
	lbl.outline_modulate = Color(0.02, 0.03, 0.06, 0.92)
	lbl.modulate = color
	lbl.position = Vector3(0, y, 0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = false
	add_child(lbl)
	_label = lbl


func _build_puddle() -> void:
	var water := StandardMaterial3D.new()
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color = Color(0.16, 0.38, 0.6, 0.62)
	water.roughness = 0.03
	water.metallic = 0.4
	water.metallic_specular = 0.9
	water.rim_enabled = true
	water.rim = 0.35
	_water_mat = water
	var discs := [
		[1.28, Vector3(0.0, 0.012, 0.0)],
		[0.95, Vector3(0.62, 0.014, 0.28)],
		[0.88, Vector3(-0.55, 0.013, -0.34)],
		[0.72, Vector3(0.18, 0.015, -0.62)],
		[0.68, Vector3(-0.28, 0.016, 0.66)],
	]
	for d in discs:
		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = float(d[0])
		cyl.bottom_radius = float(d[0]) * 0.94
		cyl.height = 0.018
		cyl.radial_segments = 20
		cyl.rings = 0
		mi.mesh = cyl
		mi.material_override = water
		mi.position = d[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_puddle_discs.append(mi)
	# блики-круги на воде
	_ring_mat = _flat_mat(Color(0.6, 0.85, 1.0, 0.28), Color(0.45, 0.75, 1.0), 0.3)
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for r in [[0.55, Vector3(0.1, 0.03, 0.0)], [1.02, Vector3(0.0, 0.03, 0.0)]]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = float(r[0])
		torus.outer_radius = float(r[0]) + 0.028
		torus.rings = 24
		torus.ring_segments = 4
		ring.mesh = torus
		ring.material_override = _ring_mat
		ring.position = r[1]
		ring.scale = Vector3(1.0, 0.25, 1.0)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
	_add_label("ЛУЖА +50% СКОРОСТЬ", 2.15, Color(0.62, 0.9, 1.0))


func _build_ice() -> void:
	var ice := StandardMaterial3D.new()
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.albedo_color = Color(0.58, 0.84, 0.97, 0.78)
	ice.roughness = 0.02
	ice.metallic = 0.25
	ice.metallic_specular = 1.0
	ice.rim_enabled = true
	ice.rim = 0.5
	_ice_mat = ice
	var discs := [
		[1.22, Vector3(0.0, 0.012, 0.0)],
		[0.9, Vector3(0.58, 0.013, 0.34)],
		[0.82, Vector3(-0.52, 0.013, -0.4)],
		[0.62, Vector3(0.2, 0.013, -0.62)],
	]
	for d in discs:
		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = float(d[0])
		cyl.bottom_radius = float(d[0]) * 0.9
		cyl.height = 0.02
		cyl.radial_segments = 7
		cyl.rings = 0
		mi.mesh = cyl
		mi.material_override = ice
		mi.position = d[1]
		mi.rotation.y = float(d[0]) * 1.7
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	var crack_mat := _flat_mat(Color(0.95, 0.99, 1.0, 0.7), Color(0.8, 0.95, 1.0), 0.25)
	crack_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in 5:
		var crack := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.75 + i * 0.08, 0.008, 0.025)
		crack.mesh = bm
		crack.material_override = crack_mat
		crack.position = Vector3(0.05 * (i - 2), 0.026, -0.25 + i * 0.13)
		crack.rotation.y = -0.8 + i * 0.42
		crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(crack)
	_add_label("ЛЁД · СКОЛЬЖЕНИЕ", 2.05, Color(0.76, 0.94, 1.0))


func _build_speed_pad() -> void:
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.5, 0.045, 1.5)
	base.mesh = bm
	base.material_override = PropKit.mat(Color(0.1, 0.12, 0.16), "metal")
	base.position = Vector3(0, 0.022, 0)
	add_child(base)
	var border_mat := _flat_mat(Color(1.0, 0.82, 0.25), Color(1.0, 0.75, 0.15), 1.4)
	for s in [-1, 1]:
		for axis in [0, 1]:
			var strip := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(1.46, 0.02, 0.06) if axis == 0 else Vector3(0.06, 0.02, 1.46)
			strip.mesh = sm
			strip.material_override = border_mat
			strip.position = Vector3(0, 0.055, s * 0.68) if axis == 0 else Vector3(s * 0.68, 0.055, 0)
			add_child(strip)
	for i in 3:
		var mat := _flat_mat(Color(1.0, 0.84, 0.28), Color(1.0, 0.74, 0.12), 1.8)
		_chevron_mats.append(mat)
		var z := -0.42 + i * 0.4
		for sx in [-1, 1]:
			var wing := MeshInstance3D.new()
			var wm := BoxMesh.new()
			wm.size = Vector3(0.62, 0.018, 0.13)
			wing.mesh = wm
			wing.material_override = mat
			wing.position = Vector3(sx * 0.22, 0.062, z)
			wing.rotation.y = sx * 0.62
			add_child(wing)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.5, 0.045, 1.5)
	cs.shape = bs
	cs.position = Vector3(0, 0.022, 0)
	body.add_child(cs)
	add_child(body)
	_add_label("СПРИНТ-ПЛИТА", 1.75, Color(1.0, 0.86, 0.35))


func _build_trampoline() -> void:
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.16
	cyl.bottom_radius = 1.08
	cyl.height = 0.15
	cyl.radial_segments = 24
	cyl.rings = 0
	base.mesh = cyl
	base.material_override = PropKit.mat(Color(0.12, 0.14, 0.19), "metal")
	base.position = Vector3(0, 0.075, 0)
	add_child(base)
	for i in 8:
		var a := i * TAU / 8.0
		var leg := PropKit.cyl(self, 0.055, 0.065, 0.36, Vector3(cos(a) * 0.99, 0.18, sin(a) * 0.99), Color(0.9, 0.78, 0.25), "metal", Vector3.ZERO, 8)
		leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_tramp_top = Node3D.new()
	_tramp_top.name = "Top"
	add_child(_tramp_top)
	var mat_mesh := MeshInstance3D.new()
	var mc := CylinderMesh.new()
	mc.top_radius = 0.93
	mc.bottom_radius = 0.93
	mc.height = 0.055
	mc.radial_segments = 24
	mc.rings = 0
	mat_mesh.mesh = mc
	mat_mesh.material_override = PropKit.mat(Color(0.14, 0.2, 0.34), "fabric")
	mat_mesh.position = Vector3(0, 0.175, 0)
	_tramp_top.add_child(mat_mesh)
	_ring_mat = _flat_mat(Color(0.3, 0.9, 1.0), Color(0.25, 0.9, 1.0), 2.2)
	_ring_mat.metallic = 0.3
	for r in [[1.0, 1.1, Color(1, 1, 1)], [0.45, 0.52, Color(1, 1, 1)]]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = float(r[0])
		torus.outer_radius = float(r[1])
		torus.rings = 28
		torus.ring_segments = 6
		ring.mesh = torus
		ring.material_override = _ring_mat
		ring.position = Vector3(0, 0.215, 0)
		_tramp_top.add_child(ring)
	# центр-звезда
	var star_mat := _flat_mat(Color(1.0, 0.35, 0.62), Color(1.0, 0.25, 0.55), 1.6)
	for i in 4:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.62, 0.018, 0.075)
		bar.mesh = bm
		bar.material_override = star_mat
		bar.position = Vector3(0, 0.222, 0)
		bar.rotation.y = i * PI / 4.0
		_tramp_top.add_child(bar)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 1.08
	sh.height = 0.2
	cs.shape = sh
	cs.position = Vector3(0, 0.1, 0)
	body.add_child(cs)
	add_child(body)
	_add_label("БАТУТ · СУПЕР-ПРЫЖОК", 2.5, Color(0.55, 0.95, 1.0))
