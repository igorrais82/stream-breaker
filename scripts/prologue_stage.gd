class_name PrologueStage
extends Node3D
## Живые воксельные диорамы для слайд-шоу пролога (без ИИ-картинок и внешних ассетов):
## каждая сцена целиком собрана кодом из блоков/кубиков — комната стримера, стол с ноутбуком,
## вмятина в стене, завирусившийся клип, график онлайна, решение, робот К.У.Б. и домик на рассвете.
## Камера медленно наезжает/облетает сцену, объекты анимируются.

const FONT_PATH := "res://assets/fonts/PressStart2P.ttf"

var cam: Camera3D
var _scene: Node3D
var _slide := -1
var _t := 0.0
var _cam_from := Vector3(2.4, 2.1, 4.8)
var _cam_to := Vector3(1.6, 1.7, 3.7)
var _look_from := Vector3.ZERO
var _look_to := Vector3.ZERO
var _fov := 46.0
var _hearts: Array = []
var _bubbles: Array = []
var _bars: Array = []
var _rain_drops: Array = []
var _spin_nodes: Array = []
var _bob_nodes: Array = []
var _dust: CPUParticles3D
var _kub: KubRobot
var _env: WorldEnvironment
var _lights: Array = []
var _sun_lights: Array = []


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.035, 0.065)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.78)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.0
	_env = WorldEnvironment.new()
	_env.environment = env
	add_child(_env)
	apply_graphics(Gfx.quality)
	cam = Camera3D.new()
	cam.name = "PrologueCam"
	cam.fov = _fov
	cam.near = 0.05
	cam.far = 200.0
	add_child(cam)
	visible = false
	set_process(true)


## Пресет графики для сцены пролога: Bloom вкл/выкл, тени солнца, число частиц пыли.
func apply_graphics(level: int = -1) -> void:
	var p: Dictionary = Gfx.preset(level)
	var env := _env.environment if _env != null else null
	if env != null:
		env.glow_enabled = bool(p["glow"])
		env.glow_intensity = float(p["glow_intensity"]) * 0.62 + 0.05
		env.glow_bloom = float(p["glow_bloom"]) * 0.5
		env.glow_hdr_threshold = float(p["glow_threshold"])
		env.ssao_enabled = false
		env.ssr_enabled = false
		env.ssil_enabled = false
		env.fog_enabled = bool(p["fog"])
		if env.fog_enabled:
			env.fog_light_color = Color(0.07, 0.09, 0.15)
			env.fog_density = float(p["fog_density"]) * 1.8
			env.fog_sky_affect = 0.0
	if _dust != null and is_instance_valid(_dust):
		_dust.amount = clampi(int(round(26.0 * float(p["particles"]))), 8, 42)
	for l in _sun_lights:
		if l != null and is_instance_valid(l):
			l.shadow_enabled = bool(p["shadows"])
			l.shadow_blur = float(p["blur"])


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, pattern: String = "noise", rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return PropKit.box(parent, size, pos, color, pattern, rot)


func _glow(parent: Node3D, size: Vector3, pos: Vector3, color: Color, energy: float = 2.2, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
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


func _cyl(parent: Node3D, rt: float, rb: float, h: float, pos: Vector3, color: Color, pattern: String = "metal", rot: Vector3 = Vector3.ZERO, seg: int = 12) -> MeshInstance3D:
	return PropKit.cyl(parent, rt, rb, h, pos, color, pattern, rot, seg)


func _light(parent: Node3D, pos: Vector3, color: Color, energy: float, rng: float, shadow: bool = false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.2
	l.shadow_enabled = shadow
	parent.add_child(l)
	return l


func _label(parent: Node3D, text: String, pos: Vector3, color: Color, font_size: int = 26, pixel: float = 0.0045, billboard: bool = true) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load(FONT_PATH)
	l.font_size = font_size
	l.pixel_size = pixel
	l.outline_size = 10
	l.outline_modulate = Color(0.02, 0.02, 0.05, 0.95)
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	l.no_depth_test = true
	l.position = pos
	parent.add_child(l)
	return l


func _panel(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot_y: float = 0.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	parent.add_child(root)
	_box(root, size, Vector3.ZERO, color, "screen")
	var frame := Color(0.9, 0.9, 0.86)
	_box(root, Vector3(size.x + 0.08, 0.05, 0.05), Vector3(0, size.y * 0.5 + 0.01, 0), frame, "metal")
	_box(root, Vector3(size.x + 0.08, 0.05, 0.05), Vector3(0, -size.y * 0.5 - 0.01, 0), frame, "metal")
	_box(root, Vector3(0.05, size.y + 0.08, 0.05), Vector3(-size.x * 0.5 - 0.01, 0, 0), frame, "metal")
	_box(root, Vector3(0.05, size.y + 0.08, 0.05), Vector3(size.x * 0.5 + 0.01, 0, 0), frame, "metal")
	return root


# ====================================================================== ПЕРЕКЛЮЧЕНИЕ СЛАЙДОВ

func show_slide(idx: int) -> void:
	_slide = idx
	_t = 0.0
	_clear_scene()
	_scene = Node3D.new()
	_scene.name = "Slide%d" % (idx + 1)
	add_child(_scene)
	visible = true
	match idx:
		0:
			_build_slide_room_intro()
		1:
			_build_slide_broke()
		2:
			_build_slide_dent()
		3:
			_build_slide_viral()
		4:
			_build_slide_growth()
		5:
			_build_slide_decision()
		6:
			_build_slide_kub()
		7:
			_build_slide_house()
		_:
			_build_slide_room_intro()
	cam.fov = _fov
	_apply_camera(0.0)


func hide_stage() -> void:
	visible = false
	_clear_scene()
	_slide = -1


func _clear_scene() -> void:
	if _scene != null and is_instance_valid(_scene):
		_scene.queue_free()
	_scene = null
	_hearts.clear()
	_bubbles.clear()
	_bars.clear()
	_rain_drops.clear()
	_spin_nodes.clear()
	_bob_nodes.clear()
	_dust = null
	_kub = null


func _set_cam(from: Vector3, to: Vector3, lf: Vector3, lt: Vector3, fov: float = 46.0) -> void:
	_cam_from = from
	_cam_to = to
	_look_from = lf
	_look_to = lt
	_fov = fov


func _apply_camera(_delta: float) -> void:
	var k := clampf(_t / 16.0, 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k)
	var pos := _cam_from.lerp(_cam_to, e)
	pos += Vector3(sin(_t * 0.35) * 0.08, sin(_t * 0.27 + 1.0) * 0.05, 0.0)
	var look := _look_from.lerp(_look_to, e)
	cam.position = pos
	cam.look_at(look, Vector3.UP)


func _process(delta: float) -> void:
	if _slide < 0 or not visible:
		return
	_t += delta
	_apply_camera(delta)
	# парящие сердечки/иконки/пузыри чата
	for i in _hearts.size():
		var h: Dictionary = _hearts[i]
		var n: Node3D = h["node"]
		var base: Vector3 = h["base"]
		n.position = base + Vector3(sin(_t * float(h["spd"]) + float(i)) * 0.12, sin(_t * float(h["spd"]) * 1.7 + float(i) * 0.7) * 0.16 + fmod(_t * float(h["rise"]), float(h["span"])), cos(_t * float(h["spd"]) * 0.8 + float(i)) * 0.1)
		n.rotation.y += delta * float(h["spin"])
	for b in _bubbles:
		var n2: Node3D = b["node"]
		var base2: Vector3 = b["base"]
		n2.position = base2 + Vector3(sin(_t * 0.9 + float(b["phase"])) * 0.08, fmod(_t * float(b["rise"]) + float(b["phase"]), float(b["span"])), 0)
	for bar in _bars:
		var n3: Node3D = bar["node"]
		var target: float = bar["h"]
		var g := clampf((_t - float(bar["delay"])) / 1.1, 0.0, 1.0)
		var cur: float = target * (1.0 - pow(1.0 - g, 3.0))
		n3.scale.y = maxf(0.02, cur / target)
		n3.position.y = float(bar["base_y"]) + cur * 0.5
	for d in _rain_drops:
		var n4: Node3D = d["node"]
		var y: float = n4.position.y - delta * float(d["spd"])
		if y < -0.4:
			y = 3.6
		n4.position.y = y
	for sp in _spin_nodes:
		var n5: Node3D = sp["node"]
		n5.rotation.y += delta * float(sp["speed"])
	for bb in _bob_nodes:
		var n6: Node3D = bb["node"]
		var base6: Vector3 = bb["base"]
		n6.position = base6 + Vector3(0, sin(_t * float(bb["spd"]) + float(bb["phase"])) * float(bb["amp"]), 0)
	if _kub != null and is_instance_valid(_kub):
		_kub.set_look_target(cam.global_position)
	if _dust != null and is_instance_valid(_dust) and _dust.emitting and _t > 6.0:
		_dust.restart()


# ====================================================================== ПЕРСОНАЖИ И ПРЕДМЕТЫ

## Воксельный герой (тот же узнаваемый образ: бирюзовое худи, наушники, тёмные волосы).
func _hero(parent: Node3D, pos: Vector3, yaw: float, opts: Dictionary = {}) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	parent.add_child(root)
	var sitting: bool = bool(opts.get("sitting", false))
	var arms_up: bool = bool(opts.get("arms_up", false))
	var hoodie: Color = opts.get("hoodie", Color(0.1, 0.42, 0.47))
	var hoodie_d := hoodie.darkened(0.28)
	var jeans := Color(0.18, 0.21, 0.3)
	var skin := Color(0.8, 0.62, 0.5)
	var hair := Color(0.2, 0.13, 0.08)
	var dark := Color(0.08, 0.085, 0.1)
	var shoe := Color(0.86, 0.86, 0.83)
	var yellow := Color(0.94, 0.74, 0.24)
	if sitting:
		# Сидит на стуле: бёдра вперёд, голени вниз, руки к столу.
		for sx in [-1.0, 1.0]:
			_box(root, Vector3(0.18, 0.18, 0.46), Vector3(sx * 0.125, 0.56, 0.18), jeans, "fabric")
			_box(root, Vector3(0.17, 0.48, 0.18), Vector3(sx * 0.125, 0.28, 0.39), jeans, "fabric")
			_box(root, Vector3(0.19, 0.1, 0.3), Vector3(sx * 0.125, 0.05, 0.48), shoe, "noise")
		_box(root, Vector3(0.44, 0.2, 0.28), Vector3(0, 0.64, 0.0), jeans, "fabric")
		var ty := 1.02
		_box(root, Vector3(0.5, 0.58, 0.31), Vector3(0, ty, 0.0), hoodie, "fabric")
		_box(root, Vector3(0.34, 0.16, 0.05), Vector3(0, ty - 0.16, 0.165), hoodie_d, "fabric")
		_box(root, Vector3(0.47, 0.06, 0.02), Vector3(0, ty + 0.17, 0.16), yellow, "fabric")
		_box(root, Vector3(0.38, 0.16, 0.18), Vector3(0, ty + 0.29, -0.13), hoodie_d, "fabric")
		if arms_up:
			for sx in [-1.0, 1.0]:
				_box(root, Vector3(0.15, 0.5, 0.17), Vector3(sx * 0.36, ty + 0.34, 0.04), hoodie, "fabric", Vector3(0.1, 0, sx * -0.55))
				_box(root, Vector3(0.135, 0.135, 0.15), Vector3(sx * 0.5, ty + 0.6, 0.07), skin, "noise")
		else:
			for sx in [-1.0, 1.0]:
				_box(root, Vector3(0.15, 0.48, 0.17), Vector3(sx * 0.32, ty - 0.08, 0.16), hoodie, "fabric", Vector3(-0.85, 0, 0))
				_box(root, Vector3(0.135, 0.135, 0.15), Vector3(sx * 0.32, ty - 0.16, 0.4), skin, "noise")
		var hy := ty + 0.48
		_head(root, hy, skin, hair, dark, opts)
		# Стул.
		_box(root, Vector3(0.46, 0.08, 0.46), Vector3(0, 0.45, -0.05), Color(0.2, 0.16, 0.14), "wood")
		_box(root, Vector3(0.46, 0.6, 0.07), Vector3(0, 0.82, -0.28), Color(0.2, 0.16, 0.14), "wood")
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_box(root, Vector3(0.055, 0.45, 0.055), Vector3(sx * 0.19, 0.225, -0.05 + sz * 0.19), dark, "metal")
		return root

	# Стоячая поза.
	for sx in [-1.0, 1.0]:
		_box(root, Vector3(0.18, 0.72, 0.21), Vector3(sx * 0.125, 0.45, 0), jeans, "fabric")
		_box(root, Vector3(0.2, 0.11, 0.32), Vector3(sx * 0.125, 0.075, 0.045), shoe, "noise")
		_box(root, Vector3(0.205, 0.035, 0.33), Vector3(sx * 0.125, 0.018, 0.045), Color(0.32, 0.32, 0.34), "noise")
	_box(root, Vector3(0.44, 0.22, 0.26), Vector3(0, 0.87, 0), jeans, "fabric")
	_box(root, Vector3(0.46, 0.05, 0.27), Vector3(0, 0.985, 0), Color(0.12, 0.1, 0.09), "noise")
	_box(root, Vector3(0.055, 0.055, 0.03), Vector3(0, 0.985, 0.14), yellow, "metal")
	_box(root, Vector3(0.5, 0.58, 0.31), Vector3(0, 1.26, 0), hoodie, "fabric")
	_box(root, Vector3(0.34, 0.16, 0.05), Vector3(0, 1.1, 0.165), hoodie_d, "fabric")
	_box(root, Vector3(0.47, 0.06, 0.02), Vector3(0, 1.43, 0.16), yellow, "fabric")
	_box(root, Vector3(0.022, 0.26, 0.022), Vector3(-0.06, 1.37, 0.165), Color(0.86, 0.86, 0.82), "fabric")
	_box(root, Vector3(0.022, 0.26, 0.022), Vector3(0.06, 1.37, 0.165), Color(0.86, 0.86, 0.82), "fabric")
	_box(root, Vector3(0.38, 0.16, 0.18), Vector3(0, 1.55, -0.13), hoodie_d, "fabric")
	if arms_up:
		for sx in [-1.0, 1.0]:
			_box(root, Vector3(0.16, 0.52, 0.19), Vector3(sx * 0.34, 1.5, 0.04), hoodie, "fabric", Vector3(0.1, 0, sx * -0.36))
			_box(root, Vector3(0.14, 0.14, 0.16), Vector3(sx * 0.44, 1.82, 0.07), skin, "noise")
	else:
		var hammer_mode: String = str(opts.get("hammer", "none"))
		_box(root, Vector3(0.16, 0.56, 0.19), Vector3(-0.34, 1.22, 0.02), hoodie, "fabric", Vector3(0, 0, -0.07))
		_box(root, Vector3(0.14, 0.14, 0.16), Vector3(-0.38, 0.9, 0.04), skin, "noise")
		if hammer_mode == "shoulder":
			_box(root, Vector3(0.16, 0.5, 0.19), Vector3(0.34, 1.3, 0.04), hoodie, "fabric", Vector3(0.1, 0, 0.45))
			_box(root, Vector3(0.14, 0.14, 0.16), Vector3(0.43, 1.52, 0.1), skin, "noise")
			_big_hammer(root, Vector3(0.28, 1.34, -0.12), Vector3(0.35, 0.0, -0.72), 0.95)
		elif hammer_mode == "swing":
			_box(root, Vector3(0.16, 0.5, 0.19), Vector3(-0.42, 1.42, 0.12), hoodie, "fabric", Vector3(0.45, 0, -0.5))
			_box(root, Vector3(0.14, 0.14, 0.16), Vector3(-0.58, 1.68, 0.24), skin, "noise")
			_box(root, Vector3(0.16, 0.5, 0.19), Vector3(0.42, 1.42, 0.12), hoodie, "fabric", Vector3(0.45, 0, 0.5))
			_box(root, Vector3(0.14, 0.14, 0.16), Vector3(0.58, 1.68, 0.24), skin, "noise")
			_big_hammer(root, Vector3(0.02, 1.72, 0.34), Vector3(1.15, 0.0, 0.25), 1.0)
		elif hammer_mode == "side":
			_box(root, Vector3(0.16, 0.5, 0.19), Vector3(0.36, 1.2, 0.09), hoodie, "fabric", Vector3(0.2, 0, 0.16))
			_box(root, Vector3(0.14, 0.14, 0.16), Vector3(0.45, 0.92, 0.18), skin, "noise")
			_big_hammer(root, Vector3(0.47, 0.28, 0.2), Vector3(0.05, 0.1, -0.06), 1.0)
		else:
			_box(root, Vector3(0.16, 0.52, 0.19), Vector3(0.34, 1.22, 0.03), hoodie, "fabric", Vector3(0, 0, 0.08))
			_box(root, Vector3(0.14, 0.14, 0.16), Vector3(0.38, 0.9, 0.05), skin, "noise")
	_head(root, 1.74, skin, hair, dark, opts)
	return root


func _head(parent: Node3D, cy: float, skin: Color, hair: Color, dark: Color, opts: Dictionary) -> void:
	var happy: bool = bool(opts.get("happy", false))
	_box(parent, Vector3(0.32, 0.31, 0.3), Vector3(0, cy, 0.0), skin, "noise")
	_box(parent, Vector3(0.35, 0.13, 0.33), Vector3(0, cy + 0.16, -0.01), hair, "noise")
	_box(parent, Vector3(0.35, 0.09, 0.06), Vector3(0, cy + 0.1, 0.155), hair, "noise")
	_box(parent, Vector3(0.06, 0.2, 0.3), Vector3(-0.17, cy + 0.02, -0.01), hair, "noise")
	_box(parent, Vector3(0.06, 0.2, 0.3), Vector3(0.17, cy + 0.02, -0.01), hair, "noise")
	for sx in [-1.0, 1.0]:
		_box(parent, Vector3(0.075, 0.17, 0.18), Vector3(sx * 0.2, cy, 0.0), dark, "noise")
		_box(parent, Vector3(0.02, 0.1, 0.1), Vector3(sx * 0.242, cy, 0.0), Color(0.2, 0.75, 0.85), "glow")
	_box(parent, Vector3(0.38, 0.05, 0.09), Vector3(0, cy + 0.185, 0.0), dark, "noise")
	# Глаза (в грустном варианте — прикрыты, в весёлом — дуги-уголки).
	if happy:
		_box(parent, Vector3(0.05, 0.03, 0.02), Vector3(-0.075, cy + 0.025, 0.155), Color(0.08, 0.07, 0.07), "noise")
		_box(parent, Vector3(0.05, 0.03, 0.02), Vector3(0.075, cy + 0.025, 0.155), Color(0.08, 0.07, 0.07), "noise")
		_box(parent, Vector3(0.09, 0.035, 0.02), Vector3(0, cy - 0.085, 0.155), Color(0.95, 0.95, 0.92), "noise")
	else:
		_box(parent, Vector3(0.04, 0.05, 0.02), Vector3(-0.075, cy + 0.015, 0.155), Color(0.08, 0.07, 0.07), "noise")
		_box(parent, Vector3(0.04, 0.05, 0.02), Vector3(0.075, cy + 0.015, 0.155), Color(0.08, 0.07, 0.07), "noise")
		_box(parent, Vector3(0.07, 0.02, 0.02), Vector3(0, cy - 0.085, 0.155), Color(0.42, 0.24, 0.22), "noise")


func _big_hammer(parent: Node3D, pos: Vector3, rot: Vector3, sc: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation = rot
	root.scale = Vector3.ONE * sc
	parent.add_child(root)
	_cyl(root, 0.026, 0.036, 0.86, Vector3(0, 0.0, 0), Color(0.64, 0.5, 0.34), "wood", Vector3.ZERO, 12)
	_cyl(root, 0.034, 0.04, 0.1, Vector3(0, -0.4, 0), Color(0.45, 0.34, 0.22), "wood", Vector3.ZERO, 12)
	_box(root, Vector3(0.38, 0.15, 0.17), Vector3(0, 0.47, 0), Color(0.23, 0.25, 0.29), "metal")
	_box(root, Vector3(0.1, 0.185, 0.195), Vector3(-0.235, 0.47, 0), Color(0.23, 0.25, 0.29), "metal")
	_box(root, Vector3(0.1, 0.18, 0.19), Vector3(0.235, 0.47, 0), Color(0.32, 0.34, 0.38), "metal")
	_box(root, Vector3(0.36, 0.03, 0.13), Vector3(0, 0.545, 0), Color(0.4, 0.42, 0.46), "metal")
	_box(root, Vector3(0.06, 0.06, 0.06), Vector3(0, 0.47, 0.1), Color(0.55, 0.42, 0.28), "wood")
	return root


func _laptop(parent: Node3D, pos: Vector3, yaw: float, screen_col: Color = Color(0.25, 0.75, 0.9), opened: bool = true) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	parent.add_child(root)
	_box(root, Vector3(0.72, 0.035, 0.48), Vector3(0, 0.018, 0), Color(0.16, 0.17, 0.2), "metal")
	_box(root, Vector3(0.62, 0.012, 0.26), Vector3(0, 0.04, -0.05), Color(0.09, 0.1, 0.12), "noise")
	# экран раскрыт в сторону -Z (к сидящему за ноутбуком); подставка.
	var lid := Node3D.new()
	lid.position = Vector3(0, 0.03, -0.23)
	lid.rotation.x = -0.28 if opened else -1.25
	root.add_child(lid)
	_box(lid, Vector3(0.72, 0.46, 0.035), Vector3(0, 0.23, 0), Color(0.16, 0.17, 0.2), "metal")
	var scr := _glow(lid, Vector3(0.64, 0.38, 0.02), Vector3(0, 0.23, -0.024), screen_col, 1.6)
	scr.name = "Screen"
	return root


func _chair(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	parent.add_child(root)
	_box(root, Vector3(0.46, 0.08, 0.46), Vector3(0, 0.45, 0), Color(0.2, 0.16, 0.14), "wood")
	_box(root, Vector3(0.46, 0.56, 0.07), Vector3(0, 0.78, -0.21), Color(0.2, 0.16, 0.14), "wood")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(root, Vector3(0.055, 0.45, 0.055), Vector3(sx * 0.19, 0.225, sz * 0.19), Color(0.09, 0.09, 0.1), "metal")


func _heart(parent: Node3D, pos: Vector3, col: Color, size: float = 0.07, energy: float = 2.2) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var pattern := ["01101", "11111", "11111", "01110", "00100"]
	for ry in 5:
		var row: String = pattern[ry]
		for rx in 5:
			if row[rx] == "1":
				_glow(root, Vector3(size, size, size * 0.7), Vector3((rx - 2) * size * 1.02, (2 - ry) * size * 1.02, 0), col, energy)
	return root


func _mini_house(parent: Node3D, pos: Vector3, sc: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * sc
	parent.add_child(root)
	# основание-газон
	_box(root, Vector3(9.4, 0.3, 7.0), Vector3(0, -0.15, 0), Color(0.24, 0.42, 0.22), "noise")
	# стены дома
	_box(root, Vector3(4.4, 2.5, 3.4), Vector3(0, 1.25, -0.4), Color(0.72, 0.36, 0.26), "crate")
	_box(root, Vector3(4.56, 0.3, 3.56), Vector3(0, 0.15, -0.4), Color(0.62, 0.62, 0.6), "noise")
	# крыша-ступеньки
	_box(root, Vector3(5.0, 0.32, 4.0), Vector3(0, 2.66, -0.4), Color(0.23, 0.25, 0.32), "noise")
	_box(root, Vector3(4.1, 0.32, 3.2), Vector3(0, 2.98, -0.4), Color(0.26, 0.28, 0.36), "noise")
	_box(root, Vector3(3.0, 0.32, 2.3), Vector3(0, 3.3, -0.4), Color(0.29, 0.31, 0.39), "noise")
	_box(root, Vector3(1.8, 0.32, 1.4), Vector3(0, 3.62, -0.4), Color(0.32, 0.34, 0.42), "noise")
	# труба
	_box(root, Vector3(0.5, 1.2, 0.5), Vector3(1.3, 3.6, -0.9), Color(0.5, 0.2, 0.18), "crate")
	# дверь и крыльцо
	_box(root, Vector3(0.76, 1.5, 0.12), Vector3(0, 0.95, 1.34), Color(0.3, 0.2, 0.13), "wood")
	_box(root, Vector3(1.1, 0.12, 0.5), Vector3(0, 0.26, 1.6), Color(0.7, 0.7, 0.68), "noise")
	# окна
	for wx in [-1.4, 1.4]:
		_glow(root, Vector3(0.7, 0.72, 0.06), Vector3(wx, 1.5, 1.31), Color(1.0, 0.82, 0.45), 1.3)
		_box(root, Vector3(0.82, 0.08, 0.1), Vector3(wx, 1.9, 1.32), Color(0.85, 0.82, 0.75), "noise")
		_box(root, Vector3(0.82, 0.08, 0.1), Vector3(wx, 1.1, 1.32), Color(0.85, 0.82, 0.75), "noise")
	# дорожка
	for i in 5:
		_box(root, Vector3(0.7, 0.08, 0.5), Vector3(0.1 - i * 0.1, 0.04, 2.4 + i * 0.62), Color(0.72, 0.72, 0.7), "noise")
	return root


func _tree(parent: Node3D, pos: Vector3, sc: float = 1.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * sc
	parent.add_child(root)
	_cyl(root, 0.16, 0.24, 1.7, Vector3(0, 0.85, 0), Color(0.32, 0.23, 0.16), "wood", Vector3.ZERO, 8)
	_box(root, Vector3(1.7, 1.25, 1.7), Vector3(0, 2.25, 0), Color(0.24, 0.44, 0.22), "noise")
	_box(root, Vector3(1.15, 0.95, 1.15), Vector3(0, 3.1, 0), Color(0.29, 0.5, 0.25), "noise")
	_box(root, Vector3(1.5, 0.8, 1.3), Vector3(0.35, 2.6, 0.25), Color(0.22, 0.4, 0.2), "noise")


func _window_with_rain(parent: Node3D, pos: Vector3, w: float = 1.7, h: float = 1.35) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	_glow(root, Vector3(w, h, 0.04), Vector3.ZERO, Color(0.08, 0.12, 0.26), 0.8)
	var frame := Color(0.82, 0.8, 0.74)
	_box(root, Vector3(w + 0.14, 0.09, 0.12), Vector3(0, h * 0.5 + 0.03, 0), frame, "wood")
	_box(root, Vector3(w + 0.14, 0.09, 0.12), Vector3(0, -h * 0.5 - 0.03, 0), frame, "wood")
	_box(root, Vector3(0.09, h + 0.12, 0.12), Vector3(-w * 0.5 - 0.03, 0, 0), frame, "wood")
	_box(root, Vector3(0.09, h + 0.12, 0.12), Vector3(w * 0.5 + 0.03, 0, 0), frame, "wood")
	_box(root, Vector3(0.055, h, 0.1), Vector3(0, 0, 0), frame, "wood")
	_box(root, Vector3(w, 0.055, 0.1), Vector3(0, 0.06, 0), frame, "wood")
	# Луна в окне.
	var moon := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	sm.radial_segments = 12
	sm.rings = 5
	moon.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.95, 0.93, 0.8)
	mm.emission_enabled = true
	mm.emission = Color(0.9, 0.88, 0.75)
	mm.emission_energy_multiplier = 1.6
	moon.material_override = mm
	moon.position = Vector3(w * 0.24, h * 0.24, 0.06)
	root.add_child(moon)
	# Дождевые капли-полоски.
	for i in 7:
		var drop := _glow(root, Vector3(0.018, 0.16, 0.02), Vector3(-w * 0.42 + i * w * 0.14, h * 0.3 - fmod(i * 0.37, 1.0), 0.08), Color(0.55, 0.7, 1.0), 1.1)
		_rain_drops.append({"node": drop, "spd": 1.5 + (i % 3) * 0.5})


# ====================================================================== СЦЕНА 1: КОМНАТА СТРИМЕРА

func _build_room_shell(parent: Node3D, w: float = 6.8, d: float = 5.6, wall_col: Color = Color(0.27, 0.28, 0.35)) -> void:
	_box(parent, Vector3(w, 0.2, d), Vector3(0, -0.1, -0.3), Color(0.24, 0.17, 0.12), "wood")
	_box(parent, Vector3(w, 3.4, 0.24), Vector3(0, 1.7, -d * 0.5 - 0.3), wall_col, "noise")
	_box(parent, Vector3(0.24, 3.4, d), Vector3(-w * 0.5, 1.7, -0.3), wall_col.darkened(0.08), "noise")
	_box(parent, Vector3(0.24, 3.4, d), Vector3(w * 0.5, 1.7, -0.3), wall_col.darkened(0.08), "noise")
	_box(parent, Vector3(w, 0.16, 0.3), Vector3(0, 0.08, -d * 0.5 + 0.06), Color(0.18, 0.13, 0.1), "wood")


func _build_slide_room_intro() -> void:
	var s := _scene
	_build_room_shell(s)
	# окно с дождём и луной
	_window_with_rain(s, Vector3(-1.15, 1.95, -3.08))
	# постеры на стене
	_box(s, Vector3(0.62, 0.82, 0.05), Vector3(1.15, 2.15, -3.05), Color(0.16, 0.38, 0.42), "screen")
	_box(s, Vector3(0.74, 0.07, 0.06), Vector3(1.15, 2.6, -3.03), Color(0.88, 0.86, 0.8), "noise")
	_box(s, Vector3(0.74, 0.07, 0.06), Vector3(1.15, 1.7, -3.03), Color(0.88, 0.86, 0.8), "noise")
	_box(s, Vector3(0.5, 0.66, 0.05), Vector3(2.05, 2.05, -3.05), Color(0.62, 0.32, 0.42), "noise")
	# кровать слева
	_box(s, Vector3(1.5, 0.36, 2.2), Vector3(-2.55, 0.22, -1.2), Color(0.2, 0.2, 0.26), "wood")
	_box(s, Vector3(1.42, 0.2, 2.1), Vector3(-2.55, 0.48, -1.2), Color(0.32, 0.36, 0.5), "fabric")
	var pillow := _box(s, Vector3(0.85, 0.16, 0.45), Vector3(-2.55, 0.62, -2.0), Color(0.85, 0.85, 0.82), "fabric")
	pillow.rotation.z = 0.04
	# стол
	_box(s, Vector3(2.5, 0.09, 0.95), Vector3(0, 0.78, 1.55), Color(0.4, 0.28, 0.18), "wood")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(s, Vector3(0.09, 0.78, 0.09), Vector3(sx * 1.15, 0.39, 1.55 + sz * 0.4), Color(0.3, 0.21, 0.14), "wood")
	# ноутбук, чашка лапши, лампа, телефон, кошелёк
	_laptop(s, Vector3(0.08, 0.825, 1.32), 0.06, Color(0.2, 0.8, 0.95), true)
	_cyl(s, 0.11, 0.085, 0.18, Vector3(0.86, 0.92, 1.6), Color(0.86, 0.78, 0.62), "noise", Vector3.ZERO, 10)
	_cyl(s, 0.112, 0.112, 0.02, Vector3(0.86, 1.015, 1.6), Color(0.95, 0.72, 0.3), "noise", Vector3.ZERO, 10)
	# настольная лампа
	_cyl(s, 0.15, 0.17, 0.05, Vector3(-0.95, 0.85, 1.72), Color(0.15, 0.16, 0.2), "metal", Vector3.ZERO, 12)
	_cyl(s, 0.022, 0.026, 0.6, Vector3(-0.95, 1.15, 1.72), Color(0.2, 0.2, 0.24), "metal", Vector3.ZERO, 8)
	_cyl(s, 0.1, 0.22, 0.24, Vector3(-0.9, 1.5, 1.52), Color(0.95, 0.72, 0.36), "noise", Vector3(0.55, 0, 0), 12)
	_glow(s, Vector3(0.16, 0.05, 0.16), Vector3(-0.86, 1.42, 1.42), Color(1.0, 0.82, 0.5), 3.0)
	_light(s, Vector3(-0.8, 1.55, 1.45), Color(1.0, 0.72, 0.42), 2.4, 4.6)
	_box(s, Vector3(0.24, 0.02, 0.44), Vector3(0.55, 0.84, 1.88), Color(0.08, 0.08, 0.1), "noise", Vector3(0, 0.3, 0))
	# герой сидит за столом (лицом к камере/ноутбуку)
	_hero(s, Vector3(0.08, 0, 0.28), 0.04, {"sitting": true, "happy": false})
	# тёплый свет и холодная подсветка от экрана
	_light(s, Vector3(0.1, 1.35, 1.1), Color(0.3, 0.8, 1.0), 1.5, 4.2)
	_light(s, Vector3(2.4, 2.3, 2.6), Color(0.65, 0.55, 1.0), 0.9, 7.0)
	# парящая панель VibeStream со счётчиком «2 зрителя»
	var p := _panel(s, Vector3(1.25, 0.74, 0.06), Vector3(1.55, 1.72, 0.95), Color(0.06, 0.08, 0.14), -0.35)
	_label(p, "VIBESTREAM", Vector3(0, 0.24, 0.05), Color(1.0, 0.4, 0.72), 22, 0.0038, false)
	_label(p, "В ЭФИРЕ", Vector3(-0.22, 0.07, 0.05), Color(1.0, 0.3, 0.3), 14, 0.0032, false)
	_glow(p, Vector3(0.08, 0.08, 0.03), Vector3(0.38, 0.07, 0.05), Color(1.0, 0.2, 0.25), 3.0)
	_label(p, "ЗРИТЕЛЕЙ: 2", Vector3(0, -0.12, 0.05), Color(0.5, 0.95, 1.0), 22, 0.0038, false)
	_label(p, "0 / 0", Vector3(0, -0.28, 0.05), Color(0.75, 0.78, 0.86), 14, 0.0032, false)
	_bob_nodes.append({"node": p, "base": p.position, "spd": 1.1, "phase": 0.0, "amp": 0.05})
	_set_cam(Vector3(2.75, 2.25, 5.15), Vector3(1.75, 1.72, 3.95), Vector3(0.1, 1.15, 0.2), Vector3(0.25, 1.22, 0.35), 45.0)


# ====================================================================== СЦЕНА 2: ПУСТОЙ КОШЕЛЁК

func _build_slide_broke() -> void:
	var s := _scene
	_build_room_shell(s)
	_window_with_rain(s, Vector3(-1.2, 2.05, -3.08))
	# стол крупным планом
	_box(s, Vector3(3.4, 0.1, 1.6), Vector3(0, 0.74, 1.5), Color(0.4, 0.28, 0.18), "wood")
	# герой грустит: голова опущена (сидит, без ноутбука перед ним)
	var hero := _hero(s, Vector3(0.0, 0, 0.15), 0.05, {"sitting": true, "happy": false})
	var head_tilt := Node3D.new()
	# кошелёк: раскрытый, с парой монет
	var wallet := Node3D.new()
	wallet.position = Vector3(-0.55, 0.81, 1.42)
	wallet.rotation.y = 0.35
	s.add_child(wallet)
	_box(wallet, Vector3(0.52, 0.045, 0.34), Vector3(0, 0, 0), Color(0.36, 0.22, 0.13), "fabric")
	_box(wallet, Vector3(0.52, 0.045, 0.34), Vector3(0, 0.05, -0.17), Color(0.3, 0.18, 0.11), "fabric", Vector3(0.55, 0, 0))
	_box(wallet, Vector3(0.46, 0.012, 0.05), Vector3(0, 0.03, 0.1), Color(0.16, 0.1, 0.07), "fabric")
	# монеты
	for c in [Vector3(0.78, 0.815, 1.52), Vector3(0.9, 0.815, 1.62), Vector3(0.72, 0.815, 1.68), Vector3(0.86, 0.845, 1.5)]:
		_cyl(s, 0.065, 0.065, 0.022, c, Color(0.96, 0.8, 0.3), "metal", Vector3.ZERO, 14)
	# чашка лапши с паром
	_cyl(s, 0.13, 0.1, 0.2, Vector3(0.18, 0.89, 1.75), Color(0.9, 0.82, 0.66), "noise", Vector3.ZERO, 12)
	_cyl(s, 0.132, 0.132, 0.022, Vector3(0.18, 1.0, 1.75), Color(0.95, 0.66, 0.28), "noise", Vector3.ZERO, 12)
	for i in 2:
		_box(s, Vector3(0.035, 0.09, 0.035), Vector3(0.18 - 0.25 + i * 0.5, 1.06 + i * 0.02, 1.75), Color(0.92, 0.82, 0.6), "wood", Vector3(0, 0, 0.3 - i * 0.6))
	# счета/бумажки
	for i in 3:
		_box(s, Vector3(0.5, 0.012, 0.34), Vector3(-1.02 + i * 0.06, 0.8 + i * 0.014, 1.85 + i * 0.05), Color(0.86, 0.86, 0.8), "noise", Vector3(0, 0.3 - i * 0.25, 0))
		_box(s, Vector3(0.3, 0.013, 0.035), Vector3(-1.02 + i * 0.06, 0.812 + i * 0.014, 1.8 + i * 0.05), Color(0.4, 0.42, 0.46), "noise", Vector3(0, 0.3 - i * 0.25, 0))
	# телефон с нулевой выплатой
	var phone := _panel(s, Vector3(0.62, 0.98, 0.05), Vector3(-1.35, 1.38, 1.2), Color(0.05, 0.07, 0.12), 0.28)
	_label(phone, "ВЫПЛАТА", Vector3(0, 0.32, 0.04), Color(0.7, 0.74, 0.82), 16, 0.0032, false)
	_label(phone, "0 ₽", Vector3(0, 0.08, 0.04), Color(1.0, 0.34, 0.34), 40, 0.0038, false)
	_label(phone, "ЗА МЕСЯЦ СТРИМОВ", Vector3(0, -0.18, 0.04), Color(0.62, 0.66, 0.76), 11, 0.0027, false)
	_box(phone, Vector3(0.46, 0.035, 0.03), Vector3(0, -0.32, 0.04), Color(0.7, 0.2, 0.24), "noise")
	_light(s, Vector3(-1.1, 1.55, 1.6), Color(0.4, 0.65, 1.0), 1.4, 3.6)
	_light(s, Vector3(2.2, 2.4, 2.4), Color(0.5, 0.45, 0.85), 0.8, 7.0)
	_set_cam(Vector3(1.85, 1.75, 4.15), Vector3(1.35, 1.5, 3.35), Vector3(-0.15, 1.08, 0.75), Vector3(-0.3, 1.0, 0.95), 42.0)


# ====================================================================== СЦЕНА 3: СЛУЧАЙНАЯ ВМЯТИНА

func _build_slide_dent() -> void:
	var s := _scene
	_build_room_shell(s, 7.2, 5.6, Color(0.3, 0.28, 0.32))
	# Стена из воксельных блоков штукатурки с вмятиной (сетка кубиков 0.26 м).
	var cell := 0.26
	var wall_z := -2.7
	for gy in 12:
		for gx in 20:
			var x := -2.6 + gx * cell
			var y := 0.3 + gy * cell
			var hole_c := Vector2(0.42, 1.3)
			var d := Vector2(x, y).distance_to(hole_c)
			if d < 0.52:
				continue
			# рваные края вмятины
			if d < 0.78 and ((gx * 7 + gy * 13) % 5 == 0):
				continue
			var col := Color(0.82, 0.78, 0.68).lerp(Color(0.68, 0.64, 0.55), float(((gx * 31 + gy * 17) % 7)) / 9.0)
			_box(s, Vector3(cell * 0.97, cell * 0.97, 0.2), Vector3(x, y, wall_z + (0.04 if (gx + gy) % 2 == 0 else 0.0)), col, "noise")
	# трещины и кирпичи в вмятине
	_box(s, Vector3(0.5, 0.2, 0.1), Vector3(0.34, 1.55, wall_z + 0.1), Color(0.62, 0.33, 0.24), "crate")
	_box(s, Vector3(0.4, 0.2, 0.1), Vector3(0.62, 1.2, wall_z + 0.1), Color(0.58, 0.3, 0.22), "crate")
	_box(s, Vector3(0.3, 0.14, 0.1), Vector3(0.3, 1.02, wall_z + 0.1), Color(0.62, 0.33, 0.24), "crate")
	for cr in [[Vector3(0.08, 1.62, wall_z + 0.14), Vector3(0.05, 0.34, 0.05), 0.5], [Vector3(0.82, 1.52, wall_z + 0.14), Vector3(0.05, 0.3, 0.05), -0.6], [Vector3(0.2, 0.82, wall_z + 0.14), Vector3(0.05, 0.3, 0.05), -0.3], [Vector3(0.72, 0.9, wall_z + 0.14), Vector3(0.05, 0.28, 0.05), 0.35]]:
		_box(s, cr[1], cr[0], Color(0.2, 0.18, 0.18), "noise", Vector3(0, 0, cr[2]))
	# герой в замахе с кувалдой, стоящий спиной-вполоборота к стене
	_hero(s, Vector3(-0.35, 0, -0.95), 2.55, {"hammer": "swing", "happy": false})
	# пыль из вмятины
	_dust = CPUParticles3D.new()
	_dust.amount = clampi(int(round(26.0 * Gfx.particle_mult())), 8, 42)
	_dust.lifetime = 1.2
	_dust.one_shot = false
	_dust.randomness = 0.6
	_dust.direction = Vector3(0.2, -0.1, 1.0)
	_dust.spread = 70.0
	_dust.initial_velocity_min = 0.8
	_dust.initial_velocity_max = 3.0
	_dust.gravity = Vector3(0, -3.2, 0)
	_dust.scale_amount_min = 0.5
	_dust.scale_amount_max = 1.4
	var dust_mesh := BoxMesh.new()
	dust_mesh.size = Vector3(0.07, 0.07, 0.07)
	dust_mesh.material = PropKit.mat(Color(0.86, 0.83, 0.74), "noise")
	_dust.mesh = dust_mesh
	_dust.local_coords = false
	_dust.position = Vector3(0.42, 1.3, wall_z + 0.25)
	s.add_child(_dust)
	_dust.emitting = true
	# обломки на полу
	for i in 9:
		var a := i * 0.9
		_box(s, Vector3(0.1, 0.09, 0.11), Vector3(0.42 + cos(a) * (0.3 + i * 0.07), 0.05, -2.35 + sin(a) * (0.2 + i * 0.05)), Color(0.8, 0.76, 0.67), "noise", Vector3(i * 0.4, i * 0.7, 0))
	# веб-камера на треноге (слева) с красным REC
	_cyl(s, 0.02, 0.025, 1.15, Vector3(-1.75, 0.58, 0.55), Color(0.14, 0.15, 0.18), "metal", Vector3.ZERO, 8)
	for a in 3:
		_cyl(s, 0.016, 0.02, 0.6, Vector3(-1.75 + cos(a * TAU / 3.0) * 0.16, 0.28, 0.55 + sin(a * TAU / 3.0) * 0.16), Color(0.14, 0.15, 0.18), "metal", Vector3(sin(a * TAU / 3.0) * 0.45, 0, -cos(a * TAU / 3.0) * 0.45), 6)
	var webcam := Node3D.new()
	webcam.position = Vector3(-1.75, 1.22, 0.55)
	webcam.rotation.y = 0.5
	s.add_child(webcam)
	_box(webcam, Vector3(0.34, 0.22, 0.24), Vector3.ZERO, Color(0.1, 0.11, 0.14), "noise")
	_cyl(webcam, 0.07, 0.075, 0.08, Vector3(0, 0, 0.15), Color(0.06, 0.07, 0.09), "metal", Vector3(PI * 0.5, 0, 0), 12)
	var rec := _glow(webcam, Vector3(0.06, 0.06, 0.03), Vector3(0.11, 0.07, 0.13), Color(1.0, 0.15, 0.15), 3.2)
	_bob_nodes.append({"node": rec, "base": rec.position, "spd": 5.0, "phase": 0.0, "amp": 0.0})
	var rp := _label(s, "● REC", Vector3(-1.55, 1.6, 0.72), Color(1.0, 0.25, 0.25), 24, 0.004, true)
	_bob_nodes.append({"node": rp, "base": rp.position, "spd": 4.0, "phase": 0.0, "amp": 0.03})
	# ноутбук на тумбе справа
	_box(s, Vector3(1.1, 0.62, 0.7), Vector3(1.85, 0.31, 0.7), Color(0.3, 0.22, 0.15), "wood")
	_laptop(s, Vector3(1.85, 0.63, 0.68), -0.5, Color(0.25, 0.8, 0.95), true)
	_glow(s, Vector3(0.5, 0.16, 0.03), Vector3(1.62, 1.12, 0.52), Color(0.2, 0.65, 0.85), 1.6)
	# свет: тёплый ключевой + холодная подсветка + вспышка удара
	_light(s, Vector3(-1.5, 2.7, 2.8), Color(1.0, 0.8, 0.62), 1.9, 8.0)
	_light(s, Vector3(1.9, 1.6, 0.9), Color(0.3, 0.75, 1.0), 1.3, 4.6)
	_light(s, Vector3(0.42, 1.45, -2.0), Color(1.0, 0.72, 0.45), 1.1, 2.8)
	_set_cam(Vector3(2.55, 2.05, 4.55), Vector3(1.85, 1.75, 3.7), Vector3(0.2, 1.25, -1.2), Vector3(0.15, 1.2, -1.3), 46.0)


# ====================================================================== СЦЕНА 4: КЛИП ЗАВИРУСИЛСЯ

func _build_slide_viral() -> void:
	var s := _scene
	_build_room_shell(s, 6.8, 5.6, Color(0.2, 0.18, 0.3))
	# тёмный фон с неоновой подсветкой
	_box(s, Vector3(3.2, 0.1, 0.1), Vector3(0, 3.05, -3.0), Color(1.0, 0.25, 0.65), "screen")
	_glow(s, Vector3(2.6, 0.07, 0.06), Vector3(0, 3.05, -2.94), Color(1.0, 0.3, 0.7), 3.2)
	_glow(s, Vector3(2.2, 0.07, 0.06), Vector3(0, 0.25, -2.94), Color(0.25, 0.85, 1.0), 2.6)
	# гигантский смартфон в центре (наклонён, экран к камере)
	var phone := Node3D.new()
	phone.position = Vector3(-0.15, 1.55, 0.35)
	phone.rotation = Vector3(-0.08, 0.22, 0.03)
	s.add_child(phone)
	_box(phone, Vector3(1.5, 2.25, 0.16), Vector3.ZERO, Color(0.07, 0.08, 0.11), "metal")
	_box(phone, Vector3(1.62, 2.4, 0.1), Vector3(0, 0, -0.06), Color(0.32, 0.34, 0.4), "metal")
	var screen := _glow(phone, Vector3(1.32, 2.02, 0.03), Vector3(0, 0, 0.09), Color(0.12, 0.1, 0.22), 1.0)
	# на экране — мини-кадр с вмятиной в стене и кнопка Play
	_glow(phone, Vector3(1.04, 0.68, 0.035), Vector3(0, 0.36, 0.105), Color(0.82, 0.76, 0.66), 1.1)
	_box(phone, Vector3(0.24, 0.12, 0.04), Vector3(0.16, 0.42, 0.12), Color(0.42, 0.3, 0.26), "noise")
	_box(phone, Vector3(0.08, 0.08, 0.04), Vector3(0.16, 0.42, 0.125), Color(0.12, 0.1, 0.12), "noise")
	_box(phone, Vector3(0.09, 0.34, 0.045), Vector3(-0.16, 0.34, 0.12), Color(0.2, 0.15, 0.12), "wood", Vector3(0, 0, 0.6))
	_box(phone, Vector3(0.2, 0.1, 0.045), Vector3(-0.26, 0.5, 0.12), Color(0.24, 0.26, 0.3), "metal", Vector3(0, 0, 0.6))
	# кнопка Play (треугольник из кубиков)
	var play := Node3D.new()
	play.position = Vector3(0, -0.18, 0.12)
	phone.add_child(play)
	for i in 3:
		_glow(play, Vector3(0.16 - i * 0.03, 0.12, 0.03), Vector3(-0.2 + i * 0.1, 0, 0), Color(1.0, 0.95, 0.9), 2.6)
	# полоса прогресса и сердечки на экране
	_glow(phone, Vector3(0.95, 0.035, 0.03), Vector3(0, -0.56, 0.12), Color(1.0, 0.3, 0.55), 2.0)
	_glow(phone, Vector3(0.6, 0.035, 0.03), Vector3(-0.17, -0.56, 0.125), Color(0.96, 0.96, 0.94), 2.4)
	_heart(phone, Vector3(0.44, 0.78, 0.13), Color(1.0, 0.25, 0.4), 0.05)
	_label(phone, "1 000 000", Vector3(0, 0.9, 0.12), Color(1.0, 0.92, 0.5), 26, 0.0034, false)
	_label(phone, "ПРОСМОТРОВ", Vector3(0, 0.77, 0.12), Color(0.8, 0.85, 0.95), 12, 0.0026, false)
	# парящие сердца и пузыри лайков вокруг телефона
	var heart_cols := [Color(1.0, 0.25, 0.4), Color(1.0, 0.45, 0.65), Color(1.0, 0.3, 0.3), Color(1.0, 0.6, 0.3)]
	for i in 12:
		var a := i * TAU / 12.0 + 0.3
		var base := Vector3(-0.15 + cos(a) * (1.45 + (i % 3) * 0.32), 1.35 + sin(a) * (0.75 + (i % 2) * 0.25), -0.4 - (i % 4) * 0.3)
		var h := _heart(s, base, heart_cols[i % heart_cols.size()], 0.065 + (i % 3) * 0.012)
		_hearts.append({"node": h, "base": base, "spd": 0.9 + (i % 4) * 0.2, "rise": 0.14 + (i % 3) * 0.04, "span": 0.55, "spin": 0.35 - (i % 2) * 0.7})
	# герой справа, радостный, с поднятой рукой и телефоном
	_hero(s, Vector3(1.75, 0, -0.25), -0.55, {"arms_up": false, "happy": true, "hammer": "none"})
	_box(s, Vector3(0.2, 0.34, 0.06), Vector3(1.58, 1.83, 0.2), Color(0.08, 0.08, 0.12), "screen", Vector3(-0.2, -0.25, 0.2))
	_glow(s, Vector3(0.16, 0.26, 0.03), Vector3(1.59, 1.83, 0.23), Color(0.4, 0.85, 1.0), 1.6, Vector3(-0.2, -0.25, 0.2))
	# стол с ноутбуком на фоне
	_box(s, Vector3(1.8, 0.08, 0.8), Vector3(-1.35, 0.74, 2.15), Color(0.35, 0.25, 0.17), "wood")
	_laptop(s, Vector3(-1.35, 0.79, 2.05), 0.35, Color(0.2, 0.8, 0.95), true)
	_light(s, Vector3(0, 2.4, 2.8), Color(0.55, 0.5, 1.0), 1.3, 8.0)
	_light(s, Vector3(-1.2, 1.7, 1.2), Color(1.0, 0.35, 0.7), 1.5, 5.0)
	_light(s, Vector3(1.6, 1.6, 1.2), Color(0.3, 0.85, 1.0), 1.2, 5.0)
	_spin_nodes.append({"node": _heart(s, Vector3(0, 2.95, 0.0), Color(1.0, 0.3, 0.45), 0.09, 2.8), "speed": 1.2})
	_set_cam(Vector3(1.7, 1.85, 5.2), Vector3(-0.6, 1.75, 4.85), Vector3(-0.1, 1.5, 0.2), Vector3(-0.15, 1.5, 0.25), 46.0)


# ====================================================================== СЦЕНА 5: ОНЛАЙН РАСТЁТ

func _build_slide_growth() -> void:
	var s := _scene
	_build_room_shell(s, 7.0, 5.6, Color(0.22, 0.2, 0.36))
	# неоновая подсветка
	_glow(s, Vector3(2.8, 0.08, 0.06), Vector3(0, 3.05, -3.05), Color(0.35, 0.85, 1.0), 3.0)
	_glow(s, Vector3(2.0, 0.08, 0.06), Vector3(-1.8, 3.05, -3.05), Color(1.0, 0.3, 0.7), 2.8)
	# стол и ноутбук
	_box(s, Vector3(2.6, 0.09, 0.95), Vector3(0, 0.78, 1.55), Color(0.4, 0.28, 0.18), "wood")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(s, Vector3(0.09, 0.78, 0.09), Vector3(sx * 1.15, 0.39, 1.55 + sz * 0.4), Color(0.3, 0.21, 0.14), "wood")
	_laptop(s, Vector3(0.05, 0.825, 1.32), 0.0, Color(0.25, 0.85, 1.0), true)
	# герой в восторге с поднятыми руками
	_hero(s, Vector3(0.05, 0, 0.25), 0.05, {"sitting": true, "arms_up": true, "happy": true})
	# парящая панель с растущим графиком
	var panel := _panel(s, Vector3(2.35, 1.5, 0.08), Vector3(-1.25, 2.08, 0.55), Color(0.05, 0.07, 0.14), 0.28)
	_label(panel, "ОНЛАЙН ×8", Vector3(0, 0.58, 0.06), Color(0.45, 1.0, 0.7), 24, 0.0036, false)
	_label(panel, "VIBESTREAM", Vector3(0, -0.58, 0.06), Color(1.0, 0.42, 0.72), 16, 0.0030, false)
	_box(panel, Vector3(1.9, 0.035, 0.03), Vector3(0, -0.48, 0.06), Color(0.4, 0.44, 0.56), "noise")
	var bar_heights := [0.2, 0.32, 0.46, 0.62, 0.82, 1.0]
	var bar_cols := [Color(0.25, 0.75, 0.9), Color(0.3, 0.85, 0.85), Color(0.5, 0.9, 0.6), Color(0.95, 0.82, 0.3), Color(1.0, 0.5, 0.5), Color(1.0, 0.32, 0.68)]
	for i in bar_heights.size():
		var bh: float = bar_heights[i] * 0.78
		var bar := Node3D.new()
		bar.position = Vector3(-0.74 + i * 0.3, -0.44 + bh * 0.5, 0.075)
		panel.add_child(bar)
		_glow(bar, Vector3(0.2, bh, 0.04), Vector3.ZERO, bar_cols[i], 2.0)
		bar.scale.y = 0.02
		_bars.append({"node": bar, "h": bh, "base_y": -0.44, "delay": 0.12 + i * 0.2})
	# стрелка вверх из кубиков
	var arrow := Node3D.new()
	arrow.position = Vector3(0.52, 0.08, 0.09)
	arrow.rotation.z = 0.5
	panel.add_child(arrow)
	_glow(arrow, Vector3(0.1, 0.72, 0.045), Vector3(0, 0.2, 0), Color(0.45, 1.0, 0.65), 2.6)
	_glow(arrow, Vector3(0.1, 0.1, 0.045), Vector3(-0.12, 0.5, 0), Color(0.45, 1.0, 0.65), 2.6, Vector3(0, 0, -0.78))
	_glow(arrow, Vector3(0.1, 0.1, 0.045), Vector3(0.12, 0.5, 0), Color(0.45, 1.0, 0.65), 2.6, Vector3(0, 0, 0.78))
	_bob_nodes.append({"node": panel, "base": panel.position, "spd": 1.0, "phase": 0.4, "amp": 0.05})
	# пузыри чата, вылетающие лентой
	var bubble_cols := [Color(1.0, 0.35, 0.62), Color(0.3, 0.85, 1.0), Color(0.45, 1.0, 0.65), Color(1.0, 0.85, 0.35), Color(0.72, 0.52, 1.0)]
	for i in 10:
		var b := Node3D.new()
		var base := Vector3(1.15 + (i % 3) * 0.42, 1.25 + (i % 4) * 0.32, 0.4 - (i % 3) * 0.35)
		b.position = base
		s.add_child(b)
		_box(b, Vector3(0.62 + (i % 2) * 0.14, 0.26, 0.06), Vector3.ZERO, Color(0.08, 0.09, 0.15), "noise")
		_box(b, Vector3(0.42 + (i % 2) * 0.1, 0.055, 0.04), Vector3(-0.03, 0.04, 0.04), bubble_cols[i % bubble_cols.size()], "noise")
		_box(b, Vector3(0.28, 0.045, 0.04), Vector3(-0.08, -0.05, 0.04), Color(0.8, 0.82, 0.9), "noise")
		_bubbles.append({"node": b, "base": base, "rise": 0.16 + (i % 3) * 0.05, "span": 1.5, "phase": i * 0.45})
	_label(s, "2 458 ЗРИТЕЛЕЙ", Vector3(0.15, 2.85, 0.8), Color(0.5, 0.95, 1.0), 30, 0.0044, true)
	_light(s, Vector3(-1.2, 2.2, 1.6), Color(0.45, 0.85, 1.0), 1.5, 6.0)
	_light(s, Vector3(1.8, 2.0, 1.8), Color(1.0, 0.4, 0.72), 1.5, 6.0)
	_light(s, Vector3(0.1, 1.3, 1.0), Color(0.35, 0.8, 1.0), 1.1, 3.6)
	_set_cam(Vector3(2.25, 2.05, 5.1), Vector3(1.55, 1.8, 4.1), Vector3(0.05, 1.3, 0.35), Vector3(0.0, 1.35, 0.3), 46.0)


# ====================================================================== СЦЕНА 6: РЕШЕНИЕ

func _build_slide_decision() -> void:
	var s := _scene
	# тёмный «зал» с кирпичной стеной
	_box(s, Vector3(9.0, 0.25, 9.0), Vector3(0, -0.125, 0), Color(0.2, 0.16, 0.14), "noise")
	var bz := -1.8
	var cell := 0.46
	for gy in 9:
		for gx in 14:
			var x := -3.2 + gx * cell + (0.0 if gy % 2 == 0 else cell * 0.5)
			var y := 0.22 + gy * cell
			var hole_c := Vector2(-1.65, 1.65)
			var dd := Vector2(x, y).distance_to(hole_c)
			if dd < 0.62 or (dd < 0.95 and ((gx * 5 + gy * 11) % 4 == 0)):
				continue
			var col := Color(0.62, 0.33, 0.25).lerp(Color(0.48, 0.26, 0.2), float((gx * 13 + gy * 7) % 6) / 8.0)
			_box(s, Vector3(cell * 0.94, cell * 0.9, 0.3), Vector3(x, y, bz), col, "crate")
	# пролом с рваными краями и обломками
	_box(s, Vector3(0.8, 0.4, 0.2), Vector3(-1.65, 1.2, bz + 0.1), Color(0.12, 0.1, 0.1), "noise")
	for i in 12:
		var a := i * 0.83
		_box(s, Vector3(0.16, 0.13, 0.18), Vector3(-1.65 + cos(a) * (0.35 + i * 0.07), 0.07 + (i % 3) * 0.02, -1.55 + sin(a) * (0.3 + i * 0.05)), Color(0.6, 0.34, 0.26), "crate", Vector3(i * 0.5, i * 0.3, 0.2))
	# герой в heroic-позе с кувалдой на плече
	_hero(s, Vector3(0.55, 0, 0.45), -0.18, {"hammer": "shoulder", "happy": true})
	# прожекторы
	_light(s, Vector3(0.6, 3.2, 2.6), Color(1.0, 0.72, 0.42), 2.6, 8.5, true)
	_light(s, Vector3(-2.2, 2.0, 1.8), Color(0.25, 0.8, 1.0), 1.6, 6.0)
	_light(s, Vector3(2.4, 1.8, -1.0), Color(1.0, 0.36, 0.6), 1.3, 5.5)
	# светящиеся искры/шевроны на полу перед героем
	for i in 3:
		_glow(s, Vector3(1.7 - i * 0.35, 0.03, 0.09), Vector3(0.55, 0.03, 1.55 + i * 0.36), Color(1.0, 0.82, 0.3), 2.0, Vector3(0, 0, 0))
	# табличка-слоган
	var board := _panel(s, Vector3(2.3, 0.62, 0.06), Vector3(0.55, 2.75, -1.2), Color(0.07, 0.08, 0.14), 0.0)
	_label(board, "КАНАЛ = РАЗРУШЕНИЕ", Vector3(0, 0.02, 0.05), Color(1.0, 0.84, 0.3), 26, 0.0036, false)
	_bob_nodes.append({"node": board, "base": board.position, "spd": 1.1, "phase": 0.2, "amp": 0.04})
	_set_cam(Vector3(2.6, 2.25, 4.75), Vector3(1.45, 1.7, 4.15), Vector3(0.25, 1.35, -0.2), Vector3(0.4, 1.32, -0.1), 47.0)


# ====================================================================== СЦЕНА 7: К.У.Б.

func _build_slide_kub() -> void:
	var s := _scene
	# уютная комната с тремя дверными проёмами (три комнаты)
	_box(s, Vector3(7.2, 0.22, 6.0), Vector3(0, -0.11, -0.2), Color(0.32, 0.23, 0.15), "wood")
	_box(s, Vector3(7.2, 3.5, 0.24), Vector3(0, 1.75, -3.1), Color(0.85, 0.8, 0.68), "noise")
	_box(s, Vector3(0.24, 3.5, 6.0), Vector3(-3.6, 1.75, -0.2), Color(0.78, 0.73, 0.62), "noise")
	_box(s, Vector3(0.24, 3.5, 6.0), Vector3(3.6, 1.75, -0.2), Color(0.78, 0.73, 0.62), "noise")
	var door_cols := [Color(0.3, 0.52, 0.56), Color(0.72, 0.45, 0.3), Color(0.5, 0.4, 0.62)]
	for i in 3:
		var dx := -2.2 + i * 2.2
		_box(s, Vector3(1.32, 2.3, 0.16), Vector3(dx, 1.15, -2.96), door_cols[i], "wood")
		_box(s, Vector3(1.56, 0.16, 0.24), Vector3(dx, 2.36, -2.94), Color(0.9, 0.86, 0.76), "wood")
		_box(s, Vector3(0.16, 2.4, 0.24), Vector3(dx - 0.72, 1.2, -2.94), Color(0.9, 0.86, 0.76), "wood")
		_box(s, Vector3(0.16, 2.4, 0.24), Vector3(dx + 0.72, 1.2, -2.94), Color(0.9, 0.86, 0.76), "wood")
		_cyl(s, 0.05, 0.05, 0.08, Vector3(dx + 0.45, 1.1, -2.86), Color(0.96, 0.8, 0.3), "metal", Vector3(PI * 0.5, 0, 0), 10)
		_label(s, "КОМНАТА %d" % (i + 1), Vector3(dx, 2.62, -2.9), Color(0.98, 0.95, 0.85), 15, 0.0028, true)
	# инструменты на стене (кувалда и дрель)
	_big_hammer(s, Vector3(2.55, 1.62, -2.86), Vector3(0.0, 0.0, 1.45), 0.8)
	# дрель-декорация
	var dr := Node3D.new()
	dr.position = Vector3(1.55, 1.55, -2.86)
	dr.rotation = Vector3(0, 0, 1.35)
	s.add_child(dr)
	_box(dr, Vector3(0.5, 0.2, 0.2), Vector3.ZERO, Color(0.1, 0.11, 0.14), "noise")
	_box(dr, Vector3(0.1, 0.22, 0.22), Vector3(-0.24, 0, 0), Color(0.9, 0.62, 0.16), "noise")
	_cyl(dr, 0.07, 0.07, 0.2, Vector3(-0.38, 0, 0), Color(0.2, 0.22, 0.26), "metal", Vector3(0, 0, PI * 0.5), 10)
	_cyl(dr, 0.025, 0.025, 0.24, Vector3(-0.58, 0, 0), Color(0.8, 0.84, 0.9), "metal", Vector3(0, 0, PI * 0.5), 8)
	_box(dr, Vector3(0.14, 0.34, 0.16), Vector3(0.1, -0.26, 0), Color(0.1, 0.11, 0.14), "noise")
	_box(dr, Vector3(0.32, 0.14, 0.2), Vector3(0.0, -0.46, 0), Color(0.1, 0.11, 0.14), "noise")
	# маленький диванчик и столик
	_box(s, Vector3(1.9, 0.4, 0.7), Vector3(-1.7, 0.3, -1.6), Color(0.2, 0.45, 0.48), "fabric")
	_box(s, Vector3(1.9, 0.55, 0.22), Vector3(-1.7, 0.65, -1.9), Color(0.16, 0.37, 0.4), "fabric")
	_box(s, Vector3(0.22, 0.5, 0.72), Vector3(-2.75, 0.45, -1.6), Color(0.16, 0.37, 0.4), "fabric")
	_box(s, Vector3(0.22, 0.5, 0.72), Vector3(-0.65, 0.45, -1.6), Color(0.16, 0.37, 0.4), "fabric")
	_box(s, Vector3(0.9, 0.3, 0.3), Vector3(-1.7, 0.2, -1.82), Color(0.9, 0.75, 0.3), "fabric")
	_box(s, Vector3(1.0, 0.09, 0.7), Vector3(-1.4, 0.48, -0.35), Color(0.45, 0.3, 0.2), "wood")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(s, Vector3(0.08, 0.45, 0.08), Vector3(-1.4 + sx * 0.4, 0.225, -0.35 + sz * 0.26), Color(0.32, 0.22, 0.15), "wood")
	# ковёр
	_box(s, Vector3(2.8, 0.03, 2.0), Vector3(0.2, 0.025, -0.4), Color(0.55, 0.3, 0.42), "fabric")
	_box(s, Vector3(2.2, 0.035, 1.4), Vector3(0.2, 0.03, -0.4), Color(0.75, 0.52, 0.4), "fabric")
	# сам К.У.Б. парит в центре
	_kub = KubRobot.new()
	_kub.position = Vector3(0.25, 1.55, 0.15)
	s.add_child(_kub)
	_kub.set_mood("happy")
	_kub.rotation.y = 0.25
	var kl := _label(s, "К.У.Б.", Vector3(0.25, 2.42, 0.15), Color(0.55, 0.95, 1.0), 30, 0.0042, true)
	_bob_nodes.append({"node": kl, "base": kl.position, "spd": 1.6, "phase": 0.0, "amp": 0.04})
	# растение в горшке
	_cyl(s, 0.22, 0.17, 0.34, Vector3(2.95, 0.17, 1.55), Color(0.72, 0.42, 0.28), "noise", Vector3.ZERO, 10)
	_box(s, Vector3(0.55, 0.6, 0.55), Vector3(2.95, 0.72, 1.55), Color(0.26, 0.48, 0.24), "noise")
	_box(s, Vector3(0.4, 0.4, 0.4), Vector3(2.95, 1.14, 1.55), Color(0.3, 0.54, 0.26), "noise")
	# дневной свет из окон (светлые пятна на полу) и общий свет
	_light(s, Vector3(0.4, 2.95, 1.9), Color(1.0, 0.94, 0.82), 2.2, 8.5)
	_light(s, Vector3(-2.4, 2.2, 1.2), Color(1.0, 0.82, 0.6), 1.3, 5.5)
	_light(s, Vector3(2.6, 2.2, 0.8), Color(0.55, 0.9, 1.0), 1.1, 5.5)
	_set_cam(Vector3(2.3, 2.0, 4.95), Vector3(-1.3, 1.72, 4.6), Vector3(-0.15, 1.3, -0.5), Vector3(0.1, 1.35, -0.4), 47.0)


# ====================================================================== СЦЕНА 8: РАССВЕТ, ДОМИК И СТАРТ

func _build_slide_house() -> void:
	var s := _scene
	# тёплый рассветный фон: большой градиентный «забор» из полос + солнце
	for i in 7:
		var k := float(i) / 6.0
		var col := Color(0.98, 0.72, 0.46).lerp(Color(0.22, 0.32, 0.58), k)
		_box(s, Vector3(26.0, 2.2, 0.2), Vector3(0, 9.8 - i * 1.55, -8.5), col, "noise")
	var sun := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.25
	sm.height = 2.5
	sm.radial_segments = 20
	sm.rings = 10
	sun.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.9, 0.62)
	smat.emission_enabled = true
	smat.emission = Color(1.0, 0.82, 0.5)
	smat.emission_energy_multiplier = 3.2
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sun.material_override = smat
	sun.position = Vector3(-3.2, 4.4, -7.6)
	s.add_child(sun)
	# мини-домик с двором
	_mini_house(s, Vector3(0.4, 0.0, -0.6), 1.0)
	_tree(s, Vector3(-3.6, 0.0, 0.6), 1.0)
	_tree(s, Vector3(3.9, 0.0, -1.2), 0.9)
	# герой слева с кувалдой на плече и К.У.Б. справа
	_hero(s, Vector3(-0.85, 0.0, 3.1), 0.15, {"hammer": "shoulder", "happy": true})
	_kub = KubRobot.new()
	_kub.position = Vector3(1.2, 1.5, 3.0)
	s.add_child(_kub)
	_kub.set_mood("happy")
	_kub.rotation.y = -0.3
	# передний план: кустики
	_box(s, Vector3(0.7, 0.5, 0.7), Vector3(-2.4, 0.2, 2.8), Color(0.26, 0.46, 0.24), "noise")
	_box(s, Vector3(0.5, 0.4, 0.5), Vector3(-2.05, 0.46, 2.86), Color(0.3, 0.52, 0.26), "noise")
	# тёплый рассветный свет + мягкая заливка
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-28.0, 155.0, 0.0)
	dl.light_color = Color(1.0, 0.76, 0.52)
	dl.light_energy = 1.55
	dl.shadow_enabled = bool(Gfx.preset()["shadows"])
	dl.directional_shadow_max_distance = 30.0
	dl.shadow_blur = float(Gfx.preset()["blur"])
	s.add_child(dl)
	_sun_lights.append(dl)
	_light(s, Vector3(-3.0, 4.6, -5.2), Color(1.0, 0.72, 0.42), 2.4, 12.0)
	_light(s, Vector3(3.4, 2.6, 3.4), Color(0.55, 0.72, 1.0), 1.1, 9.0)
	_set_cam(Vector3(2.9, 2.1, 8.6), Vector3(1.1, 2.7, 7.4), Vector3(0.2, 1.45, 0.2), Vector3(0.15, 1.55, 0.0), 46.0)
