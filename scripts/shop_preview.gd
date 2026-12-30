class_name ShopPreview
extends SubViewportContainer
## 3D-витрина магазина: выбранный инструмент крупным планом, вращающийся на 360°,
## или выбранный стример крупным планом с его фирменной анимацией.

var _vp: SubViewport
var _env: Environment
var _cam: Camera3D
var _tool_stage: Node3D
var _streamer_stage: Node3D
var _tool_view: ToolView
var _streamer: MenuStreamer
var _jetpack_model: Node3D
var _jetpack_mats: Dictionary = {}
var _jetpack_skin_nodes: Array = []
var _skin_id := ""
var _mode := "tool"
var _tool_id := ""
var _angle := 0.4
var _spin_speed := 1.15
var _center := Vector3.ZERO
var _radius := 0.5
var _base_basis := Basis.IDENTITY
var _spin_node: Node3D
var _current_root: Node3D
const JETPACK_ID := "__jetpack__"


func _init() -> void:
	stretch = true
	custom_minimum_size = Vector2(560, 380)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _ready() -> void:
	_ensure_built()
	# Если выбор сделали до входа в дерево (модели ToolView строятся в _ready), применяем его сейчас.
	if _tool_id != "":
		show_tool(_tool_id)
	elif _mode == "streamer" and _streamer != null and _streamer.get_variant() != "":
		show_streamer(_streamer.get_variant())


## Пресет графики для витрины магазина: Bloom/SSAO вкл-выкл по настройкам (без SSR/SSIL — витрина маленькая).
func apply_graphics(level: int = -1) -> void:
	var p: Dictionary = Gfx.preset(level)
	if _env == null:
		return
	_env.glow_enabled = bool(p["glow"])
	if _env.glow_enabled:
		_env.glow_intensity = float(p["glow_intensity"]) * 0.7 + 0.08
		_env.glow_bloom = float(p["glow_bloom"]) * 0.45
		_env.glow_hdr_threshold = float(p["glow_threshold"])
	_env.ssao_enabled = bool(p["ssao"]) and Gfx.supports_advanced
	if _env.ssao_enabled:
		_env.ssao_intensity = float(p["ssao_intensity"]) * 1.1
	_env.ssr_enabled = false
	_env.ssil_enabled = false


func _ensure_built() -> void:
	if _vp != null:
		return
	_vp = SubViewport.new()
	_vp.name = "PreviewViewport"
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_vp.size = Vector2i(600, 400)
	add_child(_vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	# Фон — мягкий тёмно-синий (не чёрный): тёмные воксельные кубики не сливаются с ним и не кажутся «дырами».
	env.background_color = Color(0.065, 0.082, 0.145)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.68, 0.74, 0.86)
	env.ambient_light_energy = 1.3
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.0
	# Контактные тени (SSAO) на витрине — подчёркивают стыки кубиков.
	env.ssao_enabled = true
	env.ssao_radius = 0.22
	env.ssao_intensity = 2.4
	env.ssao_power = 1.5
	env.ssao_detail = 0.6
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 0.95
	_env = env
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	apply_graphics(Gfx.quality)

	_cam = Camera3D.new()
	_cam.fov = 32.0
	_cam.near = 0.03
	_cam.far = 100.0
	_vp.add_child(_cam)
	_cam.position = Vector3(0, 0.1, 3.2)
	_cam.look_at(Vector3.ZERO, Vector3.UP)

	# Мягкий трёхточечный свет в приглушённых тонах (без кислотных цветов): тёплый ключевой,
	# холодный заполняющий, тёплый контровой для блика на металле.
	var key := OmniLight3D.new()
	key.position = Vector3(2.0, 2.6, 3.0)
	key.light_color = Color(1.0, 0.94, 0.86)
	key.light_energy = 6.2
	key.omni_range = 10.0
	key.omni_attenuation = 1.0
	_vp.add_child(key)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-2.4, 1.5, 2.4)
	fill.light_color = Color(0.62, 0.74, 0.94)
	fill.light_energy = 3.4
	fill.omni_range = 9.0
	fill.omni_attenuation = 1.15
	_vp.add_child(fill)
	var rim := OmniLight3D.new()
	rim.position = Vector3(0.6, 2.2, -2.6)
	rim.light_color = Color(1.0, 0.84, 0.68)
	rim.light_energy = 3.0
	rim.omni_range = 9.0
	rim.omni_attenuation = 1.2
	_vp.add_child(rim)
	var top := DirectionalLight3D.new()
	top.rotation_degrees = Vector3(-52.0, 28.0, 0.0)
	top.light_color = Color(0.86, 0.9, 1.0)
	top.light_energy = 0.7
	top.shadow_enabled = false
	_vp.add_child(top)

	# --- Сцена инструмента ---
	_tool_stage = Node3D.new()
	_tool_stage.name = "ToolStage"
	_vp.add_child(_tool_stage)
	_tool_view = ToolView.new()
	_tool_view.name = "PreviewToolView"
	_tool_stage.add_child(_tool_view)
	_tool_view.process_mode = Node.PROCESS_MODE_DISABLED
	_tool_view.position = Vector3.ZERO
	_tool_view.rotation = Vector3.ZERO
	# Модель джетпака для витрины (в руках его нет, но в магазине показываем рюкзак).
	_jetpack_model = _make_jetpack_model()
	_jetpack_model.visible = false
	_tool_stage.add_child(_jetpack_model)

	# --- Сцена стримера ---
	_streamer_stage = Node3D.new()
	_streamer_stage.name = "StreamerStage"
	_streamer_stage.visible = false
	_vp.add_child(_streamer_stage)
	_streamer = MenuStreamer.new()
	_streamer.name = "PreviewStreamer"
	_streamer_stage.add_child(_streamer)
	_streamer.set_showcase(true)


func _make_jetpack_model() -> Node3D:
	# Воксельный джетпак для витрины (в руках он не показывается): приглушённая сталь, оливковый корпус,
	# два баллона с потёртостями и тусклыми бандажами, тёмные шланги, ремни и крошечные индикаторы.
	var root := Node3D.new()
	root.name = "JetpackPreview"
	var v := ToolVox.new(0.035, 131)
	# Корпус рюкзака.
	for ix in range(-6, 6):
		for iy in range(0, 17):
			for iz in range(-3, 3):
				if (ix == -6 or ix == 5) and (iz == -3 or iz == 2):
					continue
				v.put(ix, iy, iz, ToolVox.PAINT_OLIVE)
	# Верхний валик и нижняя рама.
	v.box(-6, 5, 16, 17, -2, 1, ToolVox.CLOTH)
	v.box(-6, 5, -1, 0, -2, 2, ToolVox.STEEL_DARK)
	v.box(-6, 5, 7, 7, -3, 2, ToolVox.STEEL)
	# Панель управления на «спинной» стороне (к камере витрины).
	v.box(-2, 2, 8, 12, 2, 2, ToolVox.PLASTIC)
	v.paint(-1, 1, 10, 11, 2, 2, ToolVox.GLASS_DARK)
	v.put(-2, 11, 2, ToolVox.GLOW_AMBER)
	v.put(2, 11, 2, ToolVox.GLOW_CYAN)
	v.paint(-2, 2, 8, 8, 2, 2, ToolVox.STEEL_DARK)
	v.paint(-4, -3, 2, 13, 2, 2, ToolVox.STEEL_DARK)
	v.paint(2, 3, 2, 13, 2, 2, ToolVox.STEEL_DARK)
	# Ремни.
	v.paint(-6, -4, 1, 15, -3, -3, ToolVox.CLOTH)
	v.paint(3, 5, 1, 15, -3, -3, ToolVox.CLOTH)
	v.box(-5, -4, 13, 15, -4, -4, ToolVox.PAINT_OCHRE)
	v.box(3, 4, 13, 15, -4, -4, ToolVox.PAINT_OCHRE)
	# Баллоны по бокам: сталь, тусклые бандажи, сопла.
	for sx in [-9, 6]:
		v.round_tube_y(float(sx) + 1.5, -0.5, 1.7, -2, 17, ToolVox.STEEL)
		v.round_tube_y(float(sx) + 1.5, -0.5, 1.9, 12, 12, ToolVox.PAINT_OCHRE)
		v.round_tube_y(float(sx) + 1.5, -0.5, 1.9, 4, 4, ToolVox.PAINT_OCHRE)
		v.round_tube_y(float(sx) + 1.5, -0.5, 1.9, 16, 16, ToolVox.STEEL_DARK)
		v.round_tube_y(float(sx) + 1.5, -0.5, 2.0, -4, -3, ToolVox.STEEL_DARK)
		v.put(sx + 1, -5, -1, ToolVox.GLOW_HOT)
		v.put(sx + 2, -5, -1, ToolVox.GLOW_HOT)
	# Шланги от баллонов к корпусу.
	for k in 4:
		v.put(-7 + (k >> 1), 17 + (k % 2), -1 + k * 0, ToolVox.RUBBER)
		v.put(7 - (k >> 1), 17 + (k % 2), -1, ToolVox.RUBBER)
	for k in range(-6, 0):
		v.put(k, 18, 0, ToolVox.RUBBER)
	for k in range(1, 7):
		v.put(k, 18, 0, ToolVox.RUBBER)
	# Рукоятка сверху.
	v.box(-1, 0, 18, 18, -2, 1, ToolVox.PLASTIC)
	_jetpack_mats = v.build(root, "JetpackVox")
	return root


## Скин джетпака на витрине (в руках модели нет, поэтому скин показывается только здесь):
## перекраска материалов, воксельные накладки и эффекты эпического/легендарного скинов.
func _apply_jetpack_skin(skin_id: String) -> void:
	if _jetpack_model == null:
		return
	var sid := skin_id
	if not ToolSkins.is_valid(sid) or str(ToolSkins.skin(sid).get("tool", "")) != "jetpack":
		sid = ToolSkins.starter_id("jetpack")
	var sd: Dictionary = ToolSkins.skin(sid)
	ToolSkins.recolor_materials(_jetpack_mats, sd)
	for n in _jetpack_skin_nodes:
		if n != null and is_instance_valid(n):
			(n as Node).queue_free()
	_jetpack_skin_nodes.clear()
	var addon := ToolSkins.build_addon_node(sd, _jetpack_model)
	if addon != null:
		_jetpack_skin_nodes.append(addon)
	if bool(sd.get("fx", false)):
		var glow: Color = sd.get("glow_color", Color.WHITE)
		var rarity := int(sd.get("rarity", 0))
		var fx_root := Node3D.new()
		fx_root.name = "JetpackSkinFx"
		_jetpack_model.add_child(fx_root)
		_jetpack_skin_nodes.append(fx_root)
		var light := OmniLight3D.new()
		light.light_color = glow
		light.light_energy = 1.6 if rarity >= 3 else 1.1
		light.omni_range = 2.6
		light.omni_attenuation = 1.3
		light.position = Vector3(0.0, 0.28, 0.03)
		fx_root.add_child(light)
		var count := 3 if rarity >= 3 else 2
		for i in count:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			var sz := 0.022 if i % 2 == 0 else 0.016
			bm.size = Vector3(sz, sz, sz)
			var sm := StandardMaterial3D.new()
			sm.albedo_color = glow
			sm.emission_enabled = true
			sm.emission = glow
			sm.emission_energy_multiplier = 3.0
			sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			bm.material = sm
			mi.mesh = bm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var ang := TAU * float(i) / float(count) + 0.6
			mi.position = Vector3(cos(ang) * 0.46, 0.18 + sin(ang * 2.0) * 0.12, sin(ang) * 0.3 + 0.12)
			fx_root.add_child(mi)


func show_tool(tool_id: String, skin_id: String = "") -> void:
	_ensure_built()
	_mode = "tool"
	_tool_id = tool_id
	_skin_id = skin_id
	_streamer_stage.visible = false
	_tool_stage.visible = true
	for k in _tool_view._roots.keys():
		(_tool_view._roots[k] as Node3D).visible = false
	_jetpack_model.visible = false
	_current_root = null
	if tool_id == "jetpack":
		_apply_jetpack_skin(skin_id)
		_jetpack_model.visible = true
		_current_root = _jetpack_model
		_base_basis = _jetpack_model.transform.basis
	else:
		_tool_view.set_skins({tool_id: skin_id})
		var root := _tool_view._roots.get(tool_id) as Node3D
		if root == null:
			return
		root.visible = true
		root.process_mode = Node.PROCESS_MODE_DISABLED
		_current_root = root
		# Запоминаем исходный поворот/масштаб корня (модели ToolView лежат под углом и в масштабе 0.8).
		_base_basis = root.transform.basis
	# Локальные габариты модели (относительно её корня) → центрируем и подбираем дистанцию камеры.
	var bounds := AABB()
	var has_bounds := false
	var inv := _current_root.global_transform.affine_inverse()
	for ch in _current_root.find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var rel := inv * mi.global_transform
		var b: AABB = rel * mi.get_aabb()
		if not has_bounds:
			bounds = b
			has_bounds = true
		else:
			bounds = bounds.merge(b)
	_center = bounds.get_center() if has_bounds else Vector3.ZERO
	_radius = maxf(0.18, bounds.size.length() * 0.5) if has_bounds else 0.5
	# Подбираем дистанцию так, чтобы модель крупным планом занимала почти всю высоту витрины:
	# высота модели не меняется при вращении вокруг Y, а ширина «гуляет» по диаметру XZ-проекции.
	_cam.fov = 30.0
	var half_h := maxf(0.12, bounds.size.y * _base_basis.get_scale().y * 0.5) if has_bounds else 0.3
	var half_w := maxf(0.12, Vector2(bounds.size.x, bounds.size.z).length() * _base_basis.get_scale().x * 0.5) if has_bounds else 0.3
	var tan_h := tan(deg_to_rad(_cam.fov * 0.5))
	var aspect := 2.0
	var dist := maxf(half_h / tan_h, half_w / (tan_h * aspect)) * 1.04 + _radius * 0.25
	_cam.position = Vector3(0.0, 0.0, dist)
	_cam.look_at(Vector3.ZERO, Vector3.UP)
	_angle = 0.55
	_spin_speed = 1.05
	_apply_tool_spin()


func show_streamer(streamer_id: String) -> void:
	_ensure_built()
	_mode = "streamer"
	_tool_stage.visible = false
	_streamer_stage.visible = true
	_streamer.set_streamer(streamer_id)
	_streamer.set_showcase(true)
	_cam.fov = 34.0
	_cam.position = Vector3(0.0, 1.48, 4.05)
	_cam.look_at(Vector3(0.0, 1.12, 0.0), Vector3.UP)


func _apply_tool_spin() -> void:
	if _current_root == null:
		return
	var b := Basis(Vector3.UP, _angle) * _base_basis
	_current_root.basis = b
	_current_root.position = -(b * _center)


func _process(delta: float) -> void:
	if _vp == null:
		return
	if _mode == "tool" and _current_root != null:
		_angle += delta * _spin_speed
		_apply_tool_spin()
