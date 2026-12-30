class_name CarVehicle
extends CharacterBody3D
## Воксельная машина «ВЕКТОР S4» (вымышленная марка, без реальных логотипов): полностью собрана из
## кубиков 0,05 м, как мебель и окружение. Цвет кузова выбирается случайно при загрузке мира.
## Игрок садится по E (вид переключается на третье лицо), едет WASD, переключает передачи
## SHIFT/CTRL, ручник SPACE, фары F, выходит E.
## Столкновения: с непрочным материалом машина проламывает проём и едет дальше, почти не теряя
## кубиков; с прочным (бетон, камень, кирпич, тёмный металл ROOF, черепица, кора) — получает
## вмятину и оставляет воронку. Машина очень живучая: даже на быстрой скорости теряет лишь
## малую часть кубиков, а двигатель не ломается — ехать можно после любого удара.
## Салон наполнен (сиденья, торпедо, руль, консоль, дверные карты) и виден сквозь полупрозрачные стёкла.

const VS := 0.05
const GEAR_NAMES := ["R", "N", "1", "2", "3", "4", "5"]
# Максимальная скорость (м/с) и ускорение (м/с²) для передач R, N, 1..5.
const GEAR_MAX := [4.8, 0.0, 5.5, 9.0, 13.5, 18.0, 23.5]
const GEAR_ACCEL := [3.8, 0.0, 6.6, 6.0, 5.4, 4.8, 4.2]
const BRAKE_DECEL := 13.0
const HANDBRAKE_DECEL := 16.0
const ENGINE_BRAKE := 2.2
const WHEELBASE := 2.7
const WHEEL_RADIUS := 0.35
const STEER_RATE := 3.3
const STEER_LOW := 0.62
const STEER_HIGH := 0.17
const GRAVITY := 20.0
const IMPACT_COOLDOWN := 0.24
const MIN_IMPACT_SPEED := 0.6
const CAR_HALF_W := 0.95
const CAR_HALF_L := 2.2
const VOL_SCALE := 0.064
const MALLET_RADIUS := 0.27
const CHAINSAW_RADIUS := 0.24
const JACK_RADIUS := 0.62
const THERMITE_RADIUS := 0.4
const PISTOL_REACH := 32.0
const AK_REACH := 32.0
const WHEEL_DETACH_SPEED := 10.0
## Внедорожник: максимальный уступ, на который машина забирается сама (воксельные кочки до 0.625 м).
const MAX_STEP_UP := 0.78

## Краска постаревшая, выцветшая и пыльная: приглушённые, чуть землистые оттенки (не «глянцевый шоурум»).
const PAINTS := [
	{"name": "ВЫЦВЕТШИЙ СИНИЙ", "c": Color(0.20, 0.27, 0.37)},
	{"name": "СТАРЫЙ БУРГУНДИ", "c": Color(0.39, 0.20, 0.19)},
	{"name": "ГРЯЗНЫЙ ГРАФИТ", "c": Color(0.16, 0.17, 0.18)},
	{"name": "ТУСКЛОЕ СЕРЕБРО", "c": Color(0.44, 0.45, 0.43)},
	{"name": "ПЫЛЬНЫЙ БЕЖЕВЫЙ", "c": Color(0.55, 0.52, 0.44)},
	{"name": "ВЫГОРЕВШИЙ ЗЕЛЁНЫЙ", "c": Color(0.22, 0.29, 0.23)},
	{"name": "РЖАВАЯ ОХРА", "c": Color(0.50, 0.34, 0.18)},
	{"name": "ТУСКЛЫЙ СЛИВОВЫЙ", "c": Color(0.31, 0.24, 0.32)},
	{"name": "СТАРАЯ БИРЮЗА", "c": Color(0.20, 0.33, 0.35)},
	{"name": "ПОЖУХЛАЯ ГОРЧИЦА", "c": Color(0.52, 0.46, 0.24)},
]

# Геометрия куба (как в VoxelMesher / DestructibleProp).
const FN := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
const FNV := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
const FO := [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)]
const FU := [Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(-1, 0, 0)]
const FV := [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(0, 1, 0)]
const FACE_SHADE := [0.88, 0.88, 1.0, 0.7, 0.95, 0.9]
const AO_LEVELS := [0.5, 0.68, 0.85, 1.0]
const GROUND_PROBES := [Vector2(0.0, 0.0), Vector2(0.0, -0.8), Vector2(0.0, 0.8), Vector2(-0.68, 0.0), Vector2(0.68, 0.0), Vector2(0.0, -1.72), Vector2(0.0, 1.72), Vector2(-0.68, -1.72), Vector2(0.68, -1.72), Vector2(-0.68, 1.72), Vector2(0.68, 1.72)]

static var _mat_body: StandardMaterial3D
static var _mat_glow: StandardMaterial3D
static var _mat_glass: StandardMaterial3D

# --- Состояние машины ---
var driver: PlayerController = null
var paint_index := 0
var paint_name := ""
var paint_color := Color.WHITE

var cells: Dictionary = {}       # Vector3i (индексы вокселей 0.05 м) -> индекс палитры
var palette: Array = []          # [{"c": Color, "m": int, "glow": 0|1|2, "glass": bool}]
var _origin := Vector3.ZERO
var _total_cells := 0
var broken := false
var wheel_attached: Array = [true, true, true, true]
var wheel_initial_counts: Array = [0, 0, 0, 0]
var detached_wheels := 0
var last_tool_removed := 0
var last_tool_name := ""

var gear_idx := 2                # 0=R, 1=N, 2..6 = 1..5
var speed := 0.0                 # м/с вдоль направления машины (вперёд > 0)
var steer := 0.0
var lights_on := false

var _impact_cd := 0.0
var _clock := 0.0
var _vy := 0.0
var _grounded := true
var _pad_l3_prev := false
var _pad_b_prev := false
var _dyn_cd: Dictionary = {}

# --- Захват физ-пушкой: машина висит на луче, гравитация и колёсный привод отключаются ---
var phys_held := false
var phys_frozen := false
var _phys_target := Vector3.ZERO
var _phys_vel := Vector3.ZERO
var _phys_max_speed := 11.0

# Диагностика последнего удара (для тестов и HUD).
var impact_count := 0
var last_impact_speed := 0.0
var last_impact_strong := false
var last_impact_removed_car := 0
var last_impact_removed_target := 0
var last_impact_mat := 0
var last_hit_point := Vector3.ZERO
var last_hit_normal := Vector3.ZERO

# Камера третьего лица.
var cam: Camera3D
var _cam_yaw := 0.0
var _cam_pitch := 0.28
var _cam_idle := 1.0
var _cam_pos := Vector3.ZERO
var _cam_target := Vector3.ZERO

# Визуал.
# Колёса — отдельные воксельные узлы (крутятся по скорости, передние поворачиваются за рулём).
var wheel_sets: Array = [{}, {}, {}, {}]      # 0=ЛП, 1=ПП, 2=ЛЗ, 3=ПЗ: Vector3i (индексы кузова) -> палитра
var wheel_centers: Array = [Vector3(-0.80, 0.35, -1.25), Vector3(0.80, 0.35, -1.25), Vector3(-0.80, 0.35, 1.30), Vector3(0.80, 0.35, 1.30)]
var wheel_pivots: Array = []
var wheel_meshes: Array = []
var _wheel_spin := 0.0
var _wheel_prev_pos := Vector3.ZERO
var _wheel_prev_valid := false

var _col_shape: CollisionShape3D
var _mi_body: MeshInstance3D
var _mi_glow: MeshInstance3D
var _mi_head: MeshInstance3D
var _mi_glass: MeshInstance3D
var _head_spots: Array = []
var _prompt: Label3D

# HUD машины (нижняя панель над слотами инструментов).
var _hud_layer: CanvasLayer
var _hud_panel: PanelContainer
var _hud_title: Label
var _hud_info: Label
var _hud_state: Label
var _hud_hint: RichTextLabel


class MeshBuf:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func add_quad(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, c0: Color, c1: Color, c2: Color, c3: Color) -> void:
		var b := verts.size()
		verts.append(p0)
		verts.append(p1)
		verts.append(p2)
		verts.append(p3)
		normals.append(n)
		normals.append(n)
		normals.append(n)
		normals.append(n)
		colors.append(c0)
		colors.append(c1)
		colors.append(c2)
		colors.append(c3)
		indices.append(b)
		indices.append(b + 2)
		indices.append(b + 1)
		indices.append(b)
		indices.append(b + 3)
		indices.append(b + 2)

	func make_mesh() -> ArrayMesh:
		if verts.is_empty():
			return null
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = normals
		arr[Mesh.ARRAY_COLOR] = colors
		arr[Mesh.ARRAY_INDEX] = indices
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


static func _body_material() -> StandardMaterial3D:
	if _mat_body == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color.WHITE
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.64
		m.metallic = 0.16
		m.metallic_specular = 0.40
		m.rim_enabled = true
		m.rim = 0.07
		m.rim_tint = 0.35
		_mat_body = m
	return _mat_body


static func _glow_material() -> StandardMaterial3D:
	if _mat_glow == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color.WHITE
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_glow = m
	return _mat_glow


## Пыльное полупрозрачное стекло: сквозь него виден салон (сиденья, торпедо, руль).
static func _glass_material() -> StandardMaterial3D:
	if _mat_glass == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 1.0, 1.0, 0.36)
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.20
		m.metallic = 0.15
		m.metallic_specular = 0.55
		m.rim_enabled = true
		m.rim = 0.22
		m.rim_tint = 0.55
		m.cull_mode = BaseMaterial3D.CULL_BACK
		_mat_glass = m
	return _mat_glass


func _ready() -> void:
	add_to_group("vehicle")
	collision_layer = 2
	collision_mask = 1
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.84, 1.0, 4.30)
	var cs := CollisionShape3D.new()
	cs.name = "BodyCol"
	cs.shape = shape
	cs.position = Vector3(0, 0.74, 0)
	add_child(cs)
	_col_shape = cs

	# Случайный цвет кузова (можно зафиксировать SB_CAR_PAINT=0..9 для скриншотов/тестов).
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	paint_index = rng.randi_range(0, PAINTS.size() - 1)
	var env := OS.get_environment("SB_CAR_PAINT")
	if env != "":
		paint_index = clampi(int(env), 0, PAINTS.size() - 1)
	var rec: Dictionary = PAINTS[paint_index]
	paint_name = str(rec["name"])
	paint_color = rec["c"]

	_origin = Vector3(-19.0 * VS, 0.0, -44.0 * VS)
	_build_model()
	_total_cells = remaining_cell_count()
	wheel_initial_counts = []
	for ws in wheel_sets:
		wheel_initial_counts.append((ws as Dictionary).size())
	wheel_attached = [true, true, true, true]
	detached_wheels = 0

	_mi_body = MeshInstance3D.new()
	_mi_body.name = "CarBody"
	_mi_body.material_override = _body_material()
	_mi_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_mi_body)
	_mi_glow = MeshInstance3D.new()
	_mi_glow.name = "CarGlow"
	_mi_glow.material_override = _glow_material()
	_mi_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mi_glow)
	_mi_head = MeshInstance3D.new()
	_mi_head.name = "CarHeadlights"
	_mi_head.material_override = _glow_material()
	_mi_head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mi_head.visible = false
	add_child(_mi_head)
	_mi_glass = MeshInstance3D.new()
	_mi_glass.name = "CarGlass"
	_mi_glass.material_override = _glass_material()
	_mi_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mi_glass)
	wheel_pivots.clear()
	wheel_meshes.clear()
	for i in wheel_sets.size():
		var pv := Node3D.new()
		pv.name = "WheelPivot%d" % i
		pv.position = wheel_centers[i]
		add_child(pv)
		var wm := MeshInstance3D.new()
		wm.name = "WheelMesh"
		wm.material_override = _body_material()
		wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		pv.add_child(wm)
		wheel_pivots.append(pv)
		wheel_meshes.append(wm)
	_rebuild_mesh()

	# Фары: два прожектора, направленные вперёд (локальная -Z).
	for sx in [-0.58, 0.58]:
		var sl := SpotLight3D.new()
		sl.name = "HeadSpot"
		sl.position = Vector3(float(sx), 0.76, -2.06)
		sl.rotation_degrees = Vector3(-7.0, 0.0, 0.0)
		sl.light_color = Color(1.0, 0.94, 0.80)
		sl.light_energy = 4.2
		sl.spot_range = 30.0
		sl.spot_angle = 30.0
		sl.spot_angle_attenuation = 1.1
		sl.spot_attenuation = 0.8
		sl.shadow_enabled = false
		sl.visible = false
		add_child(sl)
		_head_spots.append(sl)

	# Камера третьего лица (не наследует поворот кузова).
	cam = Camera3D.new()
	cam.name = "CarCamera"
	cam.top_level = true
	cam.fov = 70.0
	cam.near = 0.06
	cam.far = 360.0
	cam.current = false
	add_child(cam)

	# Подсказка «сесть в машину».
	_prompt = Label3D.new()
	_prompt.name = "EnterPrompt"
	_prompt.text = "E — сесть в машину"
	_prompt.font = UITheme.body_font()
	_prompt.font_size = 40
	_prompt.pixel_size = 0.0032
	_prompt.position = Vector3(0.0, 1.95, 0.0)
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.no_depth_test = true
	_prompt.modulate = Color(1.0, 0.93, 0.62)
	_prompt.outline_modulate = Color(0.03, 0.04, 0.07, 0.95)
	_prompt.outline_size = 10
	_prompt.visible = false
	add_child(_prompt)

	_build_hud()


# ====================================================================== ВОКСЕЛЬНАЯ МОДЕЛЬ «ВЕКТОР S4»

func _pal(c: Color, m: int = VoxelMaterials.Mat.ROOF, glow: int = 0, glass: bool = false) -> int:
	palette.append({"c": c, "m": m, "glow": glow, "glass": glass})
	return palette.size() - 1


func _put(x: int, y: int, z: int, p: int) -> void:
	cells[Vector3i(x, y, z)] = p


func _fill(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, p: int) -> void:
	for x in range(mini(x0, x1), maxi(x0, x1) + 1):
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for z in range(mini(z0, z1), maxi(z0, z1) + 1):
				cells[Vector3i(x, y, z)] = p


func _side_x(side: int, y: int) -> int:
	var xl := 1
	if y <= 5:
		xl = 4
	elif y <= 13:
		xl = 1
	elif y == 14:
		xl = 2
	elif y == 15:
		xl = 3
	else:
		xl = 4
	return xl if side == 0 else 37 - xl


func _side_detail(side: int, y: int, z: int, p: int) -> void:
	var x: int = _side_x(side, y)
	var c := Vector3i(x, y, z)
	if cells.has(c):
		cells[c] = p


func _build_model() -> void:
	cells.clear()
	palette.clear()
	var base := paint_color
	var p_paint := _pal(base)
	var p_dark := _pal(base.darkened(0.26).lerp(Color(0.23, 0.21, 0.18), 0.34))
	var p_light := _pal(base.lightened(0.10).lerp(Color(0.49, 0.48, 0.44), 0.40))
	var p_dust := _pal(base.darkened(0.20).lerp(Color(0.26, 0.23, 0.19), 0.48))
	var p_rust := _pal(Color(0.31, 0.18, 0.10))
	var p_glass := _pal(Color(0.15, 0.19, 0.24), VoxelMaterials.Mat.GLASS, 0, true)
	var p_glass_l := _pal(Color(0.21, 0.26, 0.31), VoxelMaterials.Mat.GLASS, 0, true)
	var p_trim := _pal(Color(0.035, 0.04, 0.05))
	var p_rubber := _pal(Color(0.026, 0.028, 0.032))
	var p_chrome := _pal(Color(0.74, 0.77, 0.82))
	var p_rim := _pal(Color(0.80, 0.82, 0.86))
	var p_head := _pal(Color(1.0, 0.96, 0.84), VoxelMaterials.Mat.ROOF, 2)
	var p_tail := _pal(Color(1.0, 0.10, 0.07), VoxelMaterials.Mat.ROOF, 1)
	var p_badge := _pal(Color(0.35, 0.95, 1.0), VoxelMaterials.Mat.ROOF, 1)
	var p_amber := _pal(Color(1.0, 0.55, 0.10), VoxelMaterials.Mat.ROOF, 1)
	var p_plate := _pal(Color(0.88, 0.88, 0.84))
	var p_plate_d := _pal(Color(0.10, 0.14, 0.30))
	# Салон: потёртая кожа, тёмный пластик, ковёр и дерево.
	var p_seat := _pal(Color(0.42, 0.31, 0.21), VoxelMaterials.Mat.LEATHER_TAN)
	var p_seat_d := _pal(Color(0.19, 0.135, 0.095), VoxelMaterials.Mat.LEATHER_TAN)
	var p_carpet := _pal(Color(0.07, 0.075, 0.08), VoxelMaterials.Mat.FABRIC_BLUE)
	var p_dash := _pal(Color(0.05, 0.055, 0.065), VoxelMaterials.Mat.ROOF)
	var p_wood := _pal(Color(0.30, 0.20, 0.12), VoxelMaterials.Mat.WOOD_DARK)

	# --- Кузов: 38 × 29 × 88 кубиков (1,90 × 1,45 × 4,40 м), перед — z=0 (-Z). ---
	for z in range(0, 88):
		var ins := 0
		if z == 0:
			ins = 8
		elif z == 1:
			ins = 5
		elif z == 2:
			ins = 3
		elif z == 3:
			ins = 1
		elif z == 84:
			ins = 1
		elif z == 85:
			ins = 2
		elif z == 86:
			ins = 3
		elif z == 87:
			ins = 5
		# Днище и порог.
		if z >= 2 and z <= 85:
			_fill(5 + ins, 4, z, 32 - ins, 4, z, p_trim)
			_fill(4 + ins, 5, z, 33 - ins, 5, z, p_trim)
		# Нижняя часть кузова (темнее), основная полоса, скруглённые плечи и верх.
		var x0 := 2 + ins
		var x1 := 35 - ins
		if x0 <= x1:
			_fill(x0, 6, z, x1, 7, z, p_dark)
		x0 = 1 + ins
		x1 = 36 - ins
		if x0 <= x1:
			_fill(x0, 8, z, x1, 13, z, p_paint)
		x0 = 2 + ins
		x1 = 35 - ins
		if x0 <= x1:
			_fill(x0, 14, z, x1, 14, z, p_paint)
		x0 = 3 + ins
		x1 = 34 - ins
		if x0 <= x1:
			_fill(x0, 15, z, x1, 15, z, p_dark)
		x0 = 4 + ins
		x1 = 33 - ins
		if x0 <= x1:
			_fill(x0, 16, z, x1, 16, z, p_paint)

	# --- Колёсные арки: вырезаем ниши в кузове и красим внутреннюю стенку. ---
	for zc_f in [19.0, 70.0]:
		for z in range(int(zc_f) - 10, int(zc_f) + 11):
			for y in range(0, 14):
				var dy: float = float(y) + 0.5 - 7.0
				var dz: float = float(z) + 0.5 - float(zc_f)
				var rr: float = dy * dy + dz * dz
				if rr > 8.35 * 8.35:
					continue
				for x in range(0, 38):
					if x > 9 and x < 28:
						continue
					var c := Vector3i(x, y, z)
					if x <= 7 or x >= 30:
						cells.erase(c)
					elif cells.has(c):
						cells[c] = p_trim

	# --- Крыша и стёкла (трапеция: база шире, крыша уже; лобовое и заднее — наклонные). ---
	for y in range(17, 28):
		var t: float = float(y - 17) / 10.0
		var hw: float = lerpf(16.1, 12.3, t)
		var xl: int = int(round(18.5 - hw))
		var xr: int = 37 - xl
		var zf: int = int(round(lerpf(37.0, 46.0, t)))
		var zr: int = int(round(lerpf(72.0, 65.0, t)))
		_fill(xl, y, zf, xr, y, zr, p_paint)
		if y >= 18 and y <= 26:
			# Лобовое и заднее стёкла с рамкой-стойками по краям.
			_fill(xl + 2, y, zf, xr - 2, y, zf, p_glass)
			_fill(xl + 2, y, zr, xr - 2, y, zr, p_glass)
			_fill(xl, y, zf, xl + 1, y, zf, p_paint)
			_fill(xr - 1, y, zf, xr, y, zf, p_paint)
			_fill(xl, y, zr, xl + 1, y, zr, p_paint)
			_fill(xr - 1, y, zr, xr, y, zr, p_paint)
		if y >= 19 and y <= 25:
			for z in range(zf + 4, zr - 3):
				if z == 54 or z == 55:
					continue  # B-стойка
				_put(xl, y, z, p_glass_l)
				_put(xr, y, z, p_glass_l)
	# Крыша: панорамная тёмная вставка и серебристые рейки.
	for x in range(8, 30):
		for z in range(44, 67):
			var c2 := Vector3i(x, 27, z)
			if not cells.has(c2):
				continue
			if x >= 13 and x <= 24 and z >= 51 and z <= 62:
				cells[c2] = p_glass_l
			else:
				cells[c2] = p_paint
	for side in 2:
		for z in range(47, 65):
			var xr_rail := 8 if side == 0 else 29
			var cr := Vector3i(xr_rail, 27, z)
			if cells.has(cr):
				cells[cr] = p_chrome

	# --- Капот и багажник: рельеф, выштамповка, спойлер. ---
	_fill(11, 17, 5, 26, 17, 36, p_paint)
	_fill(12, 17, 7, 25, 17, 34, p_light)
	for z in range(7, 35):
		_put(11, 17, z, p_dark)
		_put(26, 17, z, p_dark)
	_fill(6, 17, 73, 31, 17, 83, p_paint)
	_fill(8, 18, 82, 29, 18, 86, p_paint)
	_fill(8, 18, 86, 29, 18, 86, p_dark)
	_fill(7, 17, 84, 30, 17, 86, p_dark)

	# Пыль и патина на горизонтальных поверхностях (капот, крыша, крышка багажника).
	for x in range(12, 26):
		for z in range(7, 35):
			if cells.has(Vector3i(x, 17, z)) and _vh(x, 17, z, 37) < 0.10:
				cells[Vector3i(x, 17, z)] = p_dust
	for x in range(8, 30):
		for z in range(44, 67):
			if cells.has(Vector3i(x, 27, z)) and _vh(x, 27, z, 53) < 0.09:
				cells[Vector3i(x, 27, z)] = p_dust
	for x in range(8, 30):
		for z in range(74, 84):
			if cells.has(Vector3i(x, 17, z)) and _vh(x, 17, z, 61) < 0.10:
				cells[Vector3i(x, 17, z)] = p_dust
	# Потёртости и рыжие подтёки по нижней кромке бортов.
	for side in 2:
		for z in range(8, 82):
			var xs0: int = _side_x(side, 8)
			var c_lo := Vector3i(xs0, 8, z)
			if cells.has(c_lo):
				var hv := _vh(xs0, 8, z, 91)
				if hv < 0.16:
					cells[c_lo] = p_dust
				elif hv < 0.23:
					cells[c_lo] = p_rust
			var xs1: int = _side_x(side, 9)
			var c_lo2 := Vector3i(xs1, 9, z)
			if cells.has(c_lo2) and _vh(xs1, 9, z, 97) < 0.12:
				cells[c_lo2] = p_dust

	# --- Зеркала и боковые детали. ---
	for side in 2:
		var mx0 := 0 if side == 0 else 36
		_fill(mx0, 19, 41, mx0 + 1, 21, 43, p_paint)
		_fill(mx0, 19, 42, mx0 + 1, 19, 42, p_trim)
		var arm_x := 2 if side == 0 else 35
		_put(arm_x, 19, 42, p_trim)
		_put(arm_x, 20, 42, p_trim)
		# Молдинг порога.
		for z in range(12, 80):
			if cells.has(Vector3i(_side_x(side, 6), 6, z)):
				_side_detail(side, 6, z, p_trim)
		# Дверные швы.
		for z in [44, 54, 55, 67]:
			for y in range(8, 15):
				_side_detail(side, y, z, p_dark)
		# Ручки дверей.
		for z in [50, 51, 60, 61]:
			_side_detail(side, 14, z, p_chrome)
		# «Жабры» на переднем крыле (вымышленный спортивный обвес).
		for z in range(5, 11):
			_side_detail(side, 11, z, p_trim)
			_side_detail(side, 12, z, p_trim)
		for z in [6, 8, 10]:
			_side_detail(side, 12, z, p_chrome)
		# Янтарный повторитель поворота.
		_side_detail(side, 10, 3, p_amber)
		_side_detail(side, 10, 4, p_amber)

	# --- Передняя часть: двойная решётка, фары, бампер, эмблема. ---
	# Двойная решётка (две «почки») с хромовой рамкой и ламелями.
	for kid in [Vector2i(12, 17), Vector2i(20, 25)]:
		var kx0: int = kid.x
		var kx1: int = kid.y
		_fill(kx0, 8, 0, kx1, 13, 0, p_trim)
		_fill(kx0, 8, 1, kx1, 13, 1, p_trim)
		for x in range(kx0 - 1, kx1 + 2):
			_put(x, 7, 0, p_chrome)
			_put(x, 14, 0, p_chrome)
			_put(x, 7, 1, p_chrome)
		for y in range(8, 14):
			_put(kx0 - 1, y, 0, p_chrome)
			_put(kx1 + 1, y, 0, p_chrome)
			_put(kx0 - 1, y, 1, p_chrome)
			_put(kx1 + 1, y, 1, p_chrome)
		for x in [kx0 + 1, kx0 + 3, kx0 + 5]:
			for y in range(9, 13):
				_put(x, y, 0, p_chrome)
				_put(x, y, 1, p_dark)
	# Центральная вставка с эмблемой-ромбом.
	_fill(18, 7, 0, 19, 14, 0, p_trim)
	_fill(18, 8, 1, 19, 13, 1, p_trim)
	for yy in [10, 11, 12]:
		_put(18, yy, 0, p_badge)
		_put(19, yy, 0, p_badge)
	_put(18, 11, 1, p_badge)
	_put(19, 11, 1, p_badge)

	# Фары: тёмный корпус + светящиеся L-образные ходовые огни и проекторы (тип glow=2 — включаются с фарами).
	for side in 2:
		for z in range(0, 4):
			var lx0 := 3
			var lx1 := 11
			if z == 0:
				lx0 = 6
				lx1 = 11
			elif z == 1:
				lx0 = 4
			var lx0s: int = lx0 if side == 0 else 37 - lx1
			var lx1s: int = lx1 if side == 0 else 37 - lx0
			for x in range(lx0s, lx1s + 1):
				for y in range(11, 15):
					_put(x, y, z, p_trim)
		# L-образный ДХО и два проектора на передней плоскости z=0..1 (левый/правый зеркально).
		for k in 7:
			var gx := 5 + k if side == 0 else 37 - (5 + k) - 1
			_put(gx, 14, 0, p_head)
			_put(gx, 14, 1, p_dark)
		for k in 3:
			var gy := 11 + k
			for side_x in ([5, 6] if side == 0 else [30, 31]):
				_put(side_x, gy, 0, p_head)
		for px in ([8, 9, 10] if side == 0 else [27, 28, 29]):
			for py in [12, 13]:
				_put(px, py, 0, p_head)
				_put(px, py, 1, p_head)
		# Указатель поворота в углу фары.
		var ax := 4 if side == 0 else 33
		_put(ax, 11, 2, p_amber)
		_put(ax, 12, 2, p_amber)
	# Передний бампер: воздухозаборники, сплиттер, номер.
	_fill(9, 6, 0, 13, 7, 0, p_trim)
	_fill(24, 6, 0, 28, 7, 0, p_trim)
	_fill(7, 4, 0, 30, 5, 3, p_trim)
	_fill(9, 4, 4, 28, 4, 6, p_dark)
	_fill(15, 8, 0, 22, 8, 0, p_trim)
	# Эмблема на капоте: тёмная панель и светящийся ромб (вымышленный логотип «ВЕКТОР»).
	_fill(15, 17, 5, 22, 17, 10, p_trim)
	for zz in [7, 8]:
		_put(18, 17, zz, p_badge)
		_put(19, 17, zz, p_badge)
	_put(17, 17, 8, p_badge)
	_put(20, 17, 8, p_badge)

	# --- Задняя часть: фонари, диффузор, патрубки, номер и эмблема-V. ---
	for x in range(3, 35):
		var tail_half: bool = (x <= 12) or (x >= 25)
		if not tail_half:
			continue
		for y in range(11, 15):
			for zz in [85, 86, 87]:
				var ct := Vector3i(x, y, zz)
				if cells.has(ct):
					cells[ct] = p_tail
	for x in range(4, 34):
		for y in range(4, 8):
			for zz in [86, 87]:
				var cb := Vector3i(x, y, zz)
				if cells.has(cb):
					cells[cb] = p_trim
	# Патрубки выхлопа.
	for ex in [8, 9, 10, 27, 28, 29]:
		_put(ex, 4, 87, p_chrome)
		_put(ex, 5, 87, p_trim)
		_put(ex, 4, 88, p_trim)
		_put(ex, 5, 88, p_trim)
	# Задняя панель с эмблемой «V» (вымышленный логотип) и номером.
	_fill(14, 11, 87, 23, 16, 87, p_trim)
	var v_cells := [[15, 15], [22, 15], [16, 14], [21, 14], [17, 13], [20, 13], [18, 12], [19, 12]]
	for vc in v_cells:
		_put(int(vc[0]), int(vc[1]), 87, p_badge)
		_put(int(vc[0]), int(vc[1]), 86, p_badge)
	_fill(15, 8, 87, 22, 10, 87, p_plate)
	_fill(15, 8, 86, 22, 10, 86, p_plate)
	for px2 in [16, 18, 20]:
		for py2 in [9, 10]:
			_put(px2, py2, 87, p_plate_d)
	_put(21, 9, 87, p_plate_d)
	# Задний спойлер-губа.
	_fill(8, 18, 85, 29, 18, 86, p_paint)
	_fill(8, 18, 86, 29, 18, 86, p_dark)

	# --- Колёса: 4 воксельных колеса с 5-спицевыми дисками. ---
	for side in 2:
		for zc_f in [19.0, 70.0]:
			for z in range(int(zc_f) - 8, int(zc_f) + 9):
				for y in range(0, 15):
					var dy: float = float(y) + 0.5 - 7.0
					var dz: float = float(z) + 0.5 - float(zc_f)
					var r: float = sqrt(dy * dy + dz * dz)
					if r > 7.35:
						continue
					for xo in range(0, 6):
						var lim: float = 7.35 - absf(float(xo) - 2.4) * 0.28
						if r > lim:
							continue
						var x: int = xo if side == 0 else 37 - xo
						var pal_w := p_rubber
						if r <= 4.15:
							if xo <= 1:
								if r <= 1.35:
									pal_w = p_chrome
								elif r <= 1.75:
									pal_w = p_trim
								elif r <= 3.60:
									var ang: float = atan2(dy, dz)
									var sector: float = fposmod(ang, TAU / 5.0)
									pal_w = p_rim if sector < 0.30 else p_trim
								else:
									pal_w = p_rim
							elif xo == 2:
								pal_w = p_trim
							else:
								pal_w = p_rubber
						cells[Vector3i(x, y, z)] = pal_w
	# Тормозные суппорты (красные акценты за спицами, видны сбоку).
	for side in 2:
		for zc_f in [19.0, 70.0]:
			var cx: int = 2 if side == 0 else 35
			_put(cx, 6, int(zc_f) + 1, p_tail)
			_put(cx, 6, int(zc_f) + 2, p_tail)
	# Убираем полностью окружённые невидимые кубики (остаётся оболочка в 2 кубика): меш тот же,
	# а кубиков меньше, и вмятины/проценты кузова заметнее.
	_hollow_car()
	_build_interior(p_seat, p_seat_d, p_carpet, p_dash, p_wood, p_trim, p_chrome, p_rubber, p_amber)
	_extract_wheels()


func _in_wheel_zone(c: Vector3i, zc: float) -> bool:
	if c.y > 14:
		return false
	var dy: float = float(c.y) + 0.5 - 7.0
	var dz: float = float(c.z) + 0.5 - zc
	return dy * dy + dz * dz <= 7.8 * 7.8


## Наполнение салона (строится после полой оболочки, до выноса колёс): пол, торпедо с деревом и приборами,
## руль слева, два передних сиденья с подголовниками, задний диван, центральная консоль с рычагом КПП и дверные карты.
func _build_interior(seat: int, seat_d: int, carpet: int, dash: int, wood: int, trim: int, chrome: int, rubber: int, amber: int) -> void:
	# Пол салона и центральный туннель.
	for x in range(7, 31):
		for z in range(44, 68):
			_put(x, 17, z, carpet)
	for x in range(17, 21):
		for z in range(45, 62):
			_put(x, 18, z, carpet)
	# Торпедо: тёмная панель, деревянная накладка, приборы водителя и магнитола.
	_fill(6, 17, 43, 31, 19, 45, dash)
	_fill(8, 19, 43, 29, 19, 44, wood)
	for gx in [10, 11, 13, 14]:
		_put(gx, 18, 45, amber)
		_put(gx, 19, 45, amber)
	for rx in [17, 18, 20, 21]:
		_put(rx, 18, 45, trim)
		_put(rx, 19, 45, chrome if rx == 17 or rx == 21 else trim)
	# Руль слева: кольцо, спицы, ступица и колонка.
	for dx in range(-3, 4):
		for dy in range(-3, 4):
			var r: float = sqrt(float(dx * dx + dy * dy))
			if r >= 1.9 and r <= 2.8:
				_put(11 + dx, 21 + dy, 47, rubber)
	_put(11, 21, 47, chrome)
	_put(10, 21, 47, trim)
	_put(12, 21, 47, trim)
	_put(11, 21, 48, trim)
	_put(11, 21, 49, trim)
	# Передние сиденья (водительское и пассажирское): подушки, валики, спинки и подголовники.
	for spec in [[9, 15], [23, 29]]:
		var x0: int = int(spec[0])
		var x1: int = int(spec[1])
		_fill(x0, 18, 50, x1, 18, 56, seat_d)
		_fill(x0 + 1, 19, 50, x1 - 1, 19, 56, seat)
		_fill(x0, 19, 50, x0, 20, 56, seat_d)
		_fill(x1, 19, 50, x1, 20, 56, seat_d)
		_fill(x0, 19, 57, x1, 23, 58, seat_d)
		_fill(x0 + 1, 20, 57, x1 - 1, 23, 57, seat)
		_fill(x0 + 2, 24, 57, x1 - 2, 25, 58, seat)
		_fill(x0 + 2, 25, 58, x1 - 2, 25, 58, seat_d)
	# Задний диван с тремя подголовниками.
	_fill(8, 18, 61, 29, 18, 65, seat_d)
	_fill(9, 19, 61, 28, 19, 65, seat)
	_fill(8, 19, 61, 8, 20, 65, seat_d)
	_fill(29, 19, 61, 29, 20, 65, seat_d)
	_fill(8, 19, 66, 29, 22, 66, seat_d)
	for hx in [10, 17, 24]:
		_fill(hx, 23, 66, hx + 2, 24, 66, seat)
	# Центральная консоль с деревом, подлокотником и рычагом КПП.
	_fill(16, 18, 46, 22, 19, 60, dash)
	_fill(17, 20, 47, 21, 20, 59, wood)
	_fill(17, 21, 54, 21, 21, 58, seat_d)
	_put(19, 20, 51, trim)
	_put(19, 21, 51, trim)
	_put(19, 22, 51, chrome)
	_put(19, 22, 52, chrome)
	# Дверные карты с подлокотниками и деревянной вставкой.
	for side in 2:
		var xd0 := 5 if side == 0 else 31
		var xd1 := 6 if side == 0 else 32
		_fill(xd0, 18, 48, xd1, 20, 62, seat_d)
		if side == 0:
			_fill(5, 20, 50, 5, 20, 60, wood)
			_fill(6, 21, 51, 6, 21, 58, seat_d)
		else:
			_fill(32, 20, 50, 32, 20, 60, wood)
			_fill(31, 21, 51, 31, 21, 58, seat_d)


## Колёса выносятся в отдельные словари (с теми же индексами клеток), чтобы строить их отдельными
## мешами и вращать: кузов остаётся в cells.
func _extract_wheels() -> void:
	wheel_sets = [{}, {}, {}, {}]
	var remove: Array = []
	for ck in cells.keys():
		var c: Vector3i = ck
		if c.x <= 5:
			if _in_wheel_zone(c, 19.0):
				(wheel_sets[0] as Dictionary)[c] = cells[c]
				remove.append(c)
			elif _in_wheel_zone(c, 70.0):
				(wheel_sets[2] as Dictionary)[c] = cells[c]
				remove.append(c)
		elif c.x >= 32:
			if _in_wheel_zone(c, 19.0):
				(wheel_sets[1] as Dictionary)[c] = cells[c]
				remove.append(c)
			elif _in_wheel_zone(c, 70.0):
				(wheel_sets[3] as Dictionary)[c] = cells[c]
				remove.append(c)
	for c2 in remove:
		cells.erase(c2)


func remaining_cell_count() -> int:
	var n: int = cells.size()
	for w in wheel_sets:
		n += (w as Dictionary).size()
	return n


func _hollow_car() -> void:
	var remove: Array = []
	for ck in cells.keys():
		var c: Vector3i = ck
		var keep := false
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				for dz in range(-1, 2):
					if dx == 0 and dy == 0 and dz == 0:
						continue
					if not cells.has(c + Vector3i(dx, dy, dz)):
						keep = true
						break
				if keep:
					break
			if keep:
				break
		if not keep:
			remove.append(c)
	for c2 in remove:
		cells.erase(c2)


func cell_local(c: Vector3i) -> Vector3:
	return (Vector3(c) + Vector3(0.5, 0.5, 0.5)) * VS + _origin


func _vh(x: int, y: int, z: int, seed: int) -> float:
	var n: int = (x * 73856093) ^ (y * 19349663) ^ (z * 83492791) ^ (seed * 2654435761)
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 1023) / 1023.0


func _ao(source: Dictionary, c: Vector3i, n: Vector3i, du: Vector3i, dv: Vector3i) -> float:
	var s1 := source.has(c + n + du)
	var s2 := source.has(c + n + dv)
	if s1 and s2:
		return AO_LEVELS[0]
	var co := source.has(c + n + du + dv)
	return AO_LEVELS[3 - int(s1) - int(s2) - int(co)]


func _build_buffers(source: Dictionary, offset: Vector3, ob: MeshBuf, gb: MeshBuf, hb: MeshBuf, sb: MeshBuf) -> void:
	for ck in source.keys():
		var c: Vector3i = ck
		var pe: Dictionary = palette[int(source[c])]
		var base_col: Color = pe["c"]
		var glow_type: int = int(pe.get("glow", 0))
		var is_glass: bool = bool(pe.get("glass", false))
		var jit := 0.94 + _vh(c.x, c.y, c.z, 5) * 0.10
		var cr := base_col.r * jit
		var cg := base_col.g * jit
		var cb := base_col.b * jit
		for f in 6:
			var n: Vector3i = FN[f]
			if source.has(c + n):
				continue
			var fu: Vector3 = FU[f]
			var fv: Vector3 = FV[f]
			var o: Vector3 = FO[f]
			var p0 := (Vector3(c) + o) * VS + offset
			var p1 := (Vector3(c) + o + fu) * VS + offset
			var p2 := (Vector3(c) + o + fu + fv) * VS + offset
			var p3 := (Vector3(c) + o + fv) * VS + offset
			var nrm: Vector3 = FNV[f]
			var fs: float = FACE_SHADE[f]
			if is_glass:
				var gw := Color(minf(1.0, cr * fs * 1.06), minf(1.0, cg * fs * 1.06), minf(1.0, cb * fs * 1.06), 1.0)
				sb.add_quad(p0, p1, p2, p3, nrm, gw, gw, gw, gw)
			elif glow_type == 1:
				var w := Color(minf(1.0, cr * fs * 1.15), minf(1.0, cg * fs * 1.15), minf(1.0, cb * fs * 1.15), 1.0)
				gb.add_quad(p0 + nrm * 0.001, p1 + nrm * 0.001, p2 + nrm * 0.001, p3 + nrm * 0.001, nrm, w, w, w, w)
			elif glow_type == 2:
				# Тёмная линза (видна при выключенных фарах) + светящаяся накладка (включается с фарами).
				var dim := Color(cr * 0.16 + 0.03, cg * 0.16 + 0.03, cb * 0.16 + 0.04, 1.0)
				ob.add_quad(p0, p1, p2, p3, nrm, dim * fs, dim * fs, dim * fs, dim * fs)
				var w2 := Color(minf(1.0, cr * fs * 1.15), minf(1.0, cg * fs * 1.15), minf(1.0, cb * fs * 1.15), 1.0)
				hb.add_quad(p0 + nrm * 0.003, p1 + nrm * 0.003, p2 + nrm * 0.003, p3 + nrm * 0.003, nrm, w2, w2, w2, w2)
			else:
				var tu := Vector3i(fu)
				var tv := Vector3i(fv)
				var a0 := _ao(source, c, n, -tu, -tv)
				var a1 := _ao(source, c, n, tu, -tv)
				var a2 := _ao(source, c, n, tu, tv)
				var a3 := _ao(source, c, n, -tu, tv)
				ob.add_quad(p0, p1, p2, p3, nrm,
					Color(cr * fs * a0, cg * fs * a0, cb * fs * a0, 1.0),
					Color(cr * fs * a1, cg * fs * a1, cb * fs * a1, 1.0),
					Color(cr * fs * a2, cg * fs * a2, cb * fs * a2, 1.0),
					Color(cr * fs * a3, cg * fs * a3, cb * fs * a3, 1.0))


func _rebuild_mesh() -> void:
	var ob := MeshBuf.new()
	var gb := MeshBuf.new()
	var hb := MeshBuf.new()
	var sb := MeshBuf.new()
	if not cells.is_empty():
		_build_buffers(cells, _origin, ob, gb, hb, sb)
	if _mi_body != null:
		_mi_body.mesh = ob.make_mesh()
	if _mi_glow != null:
		_mi_glow.mesh = gb.make_mesh()
	if _mi_head != null:
		_mi_head.mesh = hb.make_mesh()
		_mi_head.visible = lights_on
	if _mi_glass != null:
		_mi_glass.mesh = sb.make_mesh()
	for i in wheel_meshes.size():
		var wm = wheel_meshes[i]
		if wm == null or not is_instance_valid(wm) or i >= wheel_sets.size():
			continue
		var wset: Dictionary = wheel_sets[i]
		var wob := MeshBuf.new()
		var wgb := MeshBuf.new()
		var whb := MeshBuf.new()
		var wsb := MeshBuf.new()
		if not wset.is_empty():
			_build_buffers(wset, _origin - (wheel_centers[i] as Vector3), wob, wgb, whb, wsb)
		(wm as MeshInstance3D).mesh = wob.make_mesh()


# ====================================================================== ВЗАИМОДЕЙСТВИЕ С ИГРОКОМ

func _get_world() -> GameWorld:
	var p := get_parent()
	if p is GameWorld:
		return p as GameWorld
	return null


func _get_player() -> PlayerController:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("player") as PlayerController


func can_enter(p: PlayerController) -> bool:
	if broken or phys_held or driver != null or p == null or not is_instance_valid(p) or p.dead:
		return false
	if p.vehicle != null or cells.size() < 24:
		return false
	var d := p.global_position - global_position
	var horiz := Vector2(d.x, d.z).length()
	return horiz <= 4.8 and absf(d.y) <= 2.6


func enter_driver(p: PlayerController) -> void:
	driver = p
	_cam_yaw = 0.0
	_cam_pitch = 0.28
	_cam_idle = 1.0
	steer = 0.0
	if _prompt != null:
		_prompt.visible = false
	if cam != null:
		cam.current = true
		snap_camera()
	if _hud_layer != null:
		_hud_layer.visible = true
	_refresh_hud()


func release_driver() -> Vector3:
	driver = null
	speed = 0.0
	steer = 0.0
	if cam != null:
		cam.current = false
	if _hud_layer != null:
		_hud_layer.visible = false
	return _find_exit_pos()


func _find_exit_pos() -> Vector3:
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	var cands := [Vector3(-1.55, 0.0, 0.25), Vector3(1.55, 0.0, 0.25), Vector3(0.0, 0.0, 2.75), Vector3(0.0, 0.0, -2.85)]
	var cap := CapsuleShape3D.new()
	cap.radius = 0.33
	cap.height = 1.75
	for c in cands:
		var cw: Vector3 = to_global(c as Vector3)
		var gy := _ground_at(cw.x, cw.z)
		var base := Vector3(cw.x, gy + 0.08, cw.z)
		if space != null:
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = cap
			q.transform = Transform3D(Basis(), base + Vector3(0.0, 0.9, 0.0))
			q.collision_mask = 1 | 2 | 8
			q.exclude = [get_rid()]
			if not space.intersect_shape(q, 1).is_empty():
				continue
		return base
	return global_position + Vector3(0.0, 0.7, 0.0)


func _ground_at(wx: float, wz: float) -> float:
	if not is_inside_tree():
		return global_position.y
	var space := get_world_3d().direct_space_state
	if space == null:
		return global_position.y
	var q := PhysicsRayQueryParameters3D.create(Vector3(wx, global_position.y + 2.2, wz), Vector3(wx, global_position.y - 4.0, wz), 1)
	q.exclude = [get_rid()]
	var res := space.intersect_ray(q)
	if res.is_empty():
		return global_position.y
	var pos: Vector3 = res["position"]
	return pos.y


func shift_up() -> void:
	if gear_idx < GEAR_NAMES.size() - 1:
		gear_idx += 1
		Sfx.play("ui_click", -9.0, 1.15, 0.02, 0.08)


func shift_down() -> void:
	if gear_idx > 0:
		gear_idx -= 1
		Sfx.play("ui_click", -9.0, 0.85, 0.02, 0.08)


func gear_name() -> String:
	return str(GEAR_NAMES[clampi(gear_idx, 0, GEAR_NAMES.size() - 1)])


func toggle_lights() -> void:
	lights_on = not lights_on
	if _mi_head != null:
		_mi_head.visible = lights_on
	for sl in _head_spots:
		if sl != null and is_instance_valid(sl):
			(sl as SpotLight3D).visible = lights_on
	Sfx.play("ui_click", -8.0, 1.3 if lights_on else 0.9, 0.02, 0.06)
	_refresh_hud()


func _unhandled_input(event: InputEvent) -> void:
	if driver == null:
		return
	# На сенсорном экране обзор камеры вокруг машины идёт свайпом (touch_look), а не эмулированной мышью.
	if Touch.using_touch and event is InputEventMouseMotion:
		return
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless":
			var mm := event as InputEventMouseMotion
			_cam_yaw = wrapf(_cam_yaw - mm.relative.x * driver.mouse_sens, -PI, PI)
			var pitch_dir: float = 1.0 if driver.invert_y else -1.0
			_cam_pitch = clampf(_cam_pitch - mm.relative.y * driver.mouse_sens * pitch_dir, 0.06, 0.88)
			_cam_idle = 0.0
			get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and (ke.keycode == KEY_F or ke.physical_keycode == KEY_F):
			toggle_lights()
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton:
		# Геймпад в машине: X / □ — фары, Y / △ — выйти (игрок), A — ручник, B — передача вниз, L3 — вверх.
		var jb := event as InputEventJoypadButton
		if jb.pressed and jb.button_index == JOY_BUTTON_X:
			toggle_lights()
			get_viewport().set_input_as_handled()


# ====================================================================== ФИЗИКА И ВОЖДЕНИЕ

func _physics_process(delta: float) -> void:
	_clock += delta
	_impact_cd = maxf(0.0, _impact_cd - delta)
	if phys_held:
		_phys_process_held(delta)
		_update_wheels(delta)
		return
	_update_ground(delta)

	var fwd_in := 0.0
	var steer_in := 0.0
	var handbrake := true
	if driver != null and driver.controls_enabled and not driver.dead:
		fwd_in = Input.get_axis("move_back", "move_forward")
		steer_in = Input.get_axis("move_left", "move_right")
		# Геймпад: R2/RT — газ, L2/LT — тормоз/задний ход (аналоговые триггеры), левый стик — руль.
		var rt := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT)
		var lt := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT)
		if rt > 0.06:
			fwd_in = clampf(fwd_in + rt, -1.0, 1.0)
		if lt > 0.06:
			fwd_in = clampf(fwd_in - lt, -1.0, 1.0)
		var jx := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
		if absf(jx) > 0.12:
			steer_in = clampf(steer_in + jx, -1.0, 1.0)
		handbrake = Input.is_action_pressed("jump")
		# Геймпад: L3 — передача вверх, B/○ — вниз (по нажатию; sprint/crouch на геймпаде — переключатели игрока).
		var l3 := Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_STICK)
		if l3 and not _pad_l3_prev:
			shift_up()
		_pad_l3_prev = l3
		var pb := Input.is_joy_button_pressed(0, JOY_BUTTON_B)
		if pb and not _pad_b_prev:
			shift_down()
		_pad_b_prev = pb
		# Сенсорная раскладка машины: педали газа/тормоза, руль-джойстик и ручник с экранных кнопок.
		if Touch.using_touch:
			if absf(Touch.car_fwd) > 0.01:
				fwd_in = clampf(fwd_in + Touch.car_fwd, -1.0, 1.0)
			if absf(Touch.car_steer) > 0.01:
				steer_in = clampf(steer_in + Touch.car_steer, -1.0, 1.0)
			if Touch.car_handbrake:
				handbrake = true
	_drive(delta, fwd_in, steer_in, handbrake)
	_move_car(delta)
	_update_wheels(delta)
	if absf(speed) > 0.6:
		_check_dynamic_hits(delta)


## --- Захват машины физ-пушкой ---

## Можно ли взять машину лучом: только целую и без водителя.
func phys_can_grab() -> bool:
	return not broken and driver == null


## Захват: машина переходит в режим переноса лучом (без гравитации, проб земли и привода).
func phys_grab(target: Vector3, max_speed: float = 11.0) -> void:
	if not phys_can_grab():
		return
	phys_held = true
	phys_frozen = false
	_phys_target = target
	_phys_vel = Vector3.ZERO
	_phys_max_speed = maxf(3.0, max_speed)
	speed = 0.0
	steer = 0.0
	_vy = 0.0
	_grounded = false
	if _prompt != null:
		_prompt.visible = false


## Новая точка, куда физ-пушка тянет машину; frozen — удерживать на месте (ПКМ).
func phys_set_target(target: Vector3, frozen: bool = false) -> void:
	_phys_target = target
	if frozen and not phys_frozen:
		_phys_vel = Vector3.ZERO
	phys_frozen = frozen


## Переключить заморозку на весу; возвращает новое состояние.
func phys_toggle_freeze() -> bool:
	phys_frozen = not phys_frozen
	if phys_frozen:
		_phys_vel = Vector3.ZERO
	return phys_frozen


## Отпускание: машина падает; вертикальный импульс и продольная скорость от броска сохраняются.
func phys_release(throw_velocity: Vector3 = Vector3.ZERO) -> void:
	if not phys_held:
		return
	phys_held = false
	phys_frozen = false
	var rel := _phys_vel + throw_velocity
	_phys_vel = Vector3.ZERO
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() > 0.0001:
		fwd = fwd.normalized()
		speed = clampf(rel.dot(fwd) * 0.55, -14.0, 16.0)
	else:
		speed = 0.0
	_vy = clampf(rel.y * 0.6, -14.0, 10.0)
	_grounded = false
	rotation.x = 0.0
	rotation.z = 0.0


func _phys_process_held(delta: float) -> void:
	speed = 0.0
	steer = 0.0
	if phys_frozen:
		_phys_vel = Vector3.ZERO
		rotation.x = lerpf(rotation.x, 0.0, clampf(delta * 8.0, 0.0, 1.0))
		rotation.z = lerpf(rotation.z, 0.0, clampf(delta * 8.0, 0.0, 1.0))
		return
	var to_target := _phys_target - global_position
	var want := to_target * 9.0
	if want.length() > _phys_max_speed:
		want = want.normalized() * _phys_max_speed
	_phys_vel = _phys_vel.lerp(want, clampf(delta * 11.0, 0.0, 1.0))
	var motion := _phys_vel * delta
	if motion.length_squared() > 0.0000000001:
		var col := move_and_collide(motion)
		if col != null:
			_phys_vel = _phys_vel.slide(col.get_normal()) * 0.55
	# Лёгкий крен и тангаж от скорости переноса: машина ощущается тяжёлой и «болтается» на луче.
	var lv := global_transform.basis.inverse() * _phys_vel
	rotation.x = lerpf(rotation.x, clampf(-lv.z * 0.02, -0.13, 0.13), clampf(delta * 5.0, 0.0, 1.0))
	rotation.z = lerpf(rotation.z, clampf(lv.x * 0.022, -0.11, 0.11), clampf(delta * 5.0, 0.0, 1.0))


## Шины крутятся по реально пройденному пути (угол = путь / радиус), передние колёса поворачиваются
## за рулём. Если машина стоит (в т.ч. упёрлась в стену) — колёса не крутятся; при телепорте
## (сброс позиции больше 1,5 м за кадр) прокрутка не начисляется.
func _update_wheels(_delta: float) -> void:
	var cur := global_position
	if _wheel_prev_valid:
		var moved := cur - _wheel_prev_pos
		if moved.length() < 1.5:
			var fwd := -global_transform.basis.z
			fwd.y = 0.0
			if fwd.length_squared() > 0.0001:
				_wheel_spin -= moved.dot(fwd.normalized()) / WHEEL_RADIUS
	_wheel_prev_pos = cur
	_wheel_prev_valid = true
	for i in wheel_meshes.size():
		if i >= wheel_attached.size() or not bool(wheel_attached[i]):
			continue
		var wm = wheel_meshes[i]
		if wm != null and is_instance_valid(wm):
			(wm as Node3D).rotation.x = _wheel_spin
		if i < 2 and i < wheel_pivots.size():
			var pv = wheel_pivots[i]
			if pv != null and is_instance_valid(pv):
				(pv as Node3D).rotation.y = -steer


func _update_ground(delta: float) -> void:
	var gy := _sample_ground_y()
	if gy < -900.0:
		_vy -= GRAVITY * delta
		global_position.y += _vy * delta
		_grounded = false
		return
	var cur := global_position.y
	if gy > cur + MAX_STEP_UP:
		# Слишком высокий уступ: не телепортируем машину наверх (стена).
		_grounded = true
		_vy = 0.0
		return
	_vy = 0.0
	_grounded = true
	if gy >= cur:
		global_position.y = gy
	else:
		global_position.y = lerpf(cur, gy, clampf(delta * 17.0, 0.0, 1.0))
		if absf(global_position.y - gy) < 0.002:
			global_position.y = gy


func _sample_ground_y() -> float:
	if not is_inside_tree():
		return -9999.0
	var space := get_world_3d().direct_space_state
	if space == null:
		return -9999.0
	var best := -9999.0
	var b := global_transform.basis
	for off in GROUND_PROBES:
		var o: Vector2 = off
		var wp: Vector3 = global_position + b * Vector3(o.x, 0.0, o.y)
		var q := PhysicsRayQueryParameters3D.create(Vector3(wp.x, global_position.y + 1.6, wp.z), Vector3(wp.x, global_position.y - 3.5, wp.z), 1)
		q.exclude = [get_rid()]
		var res := space.intersect_ray(q)
		if res.is_empty():
			continue
		var n: Vector3 = res["normal"]
		if n.y < 0.45:
			continue
		var hp: Vector3 = res["position"]
		if hp.y > best:
			best = hp.y
	return best


func _drive(delta: float, fwd_in: float, steer_in: float, handbrake: bool) -> void:
	var gas_fwd := 0.0
	var gas_rev := 0.0
	var braking := handbrake
	if gear_idx >= 2:
		if fwd_in > 0.08:
			gas_fwd = clampf(fwd_in, 0.0, 1.0)
		elif fwd_in < -0.08:
			if speed > 0.55:
				braking = true
			else:
				gear_idx = 0
				gas_rev = clampf(-fwd_in, 0.0, 1.0)
	elif gear_idx == 0:
		if fwd_in < -0.08:
			gas_rev = clampf(-fwd_in, 0.0, 1.0)
		elif fwd_in > 0.08:
			if speed < -0.55:
				braking = true
			else:
				gear_idx = 2
				gas_fwd = clampf(fwd_in, 0.0, 1.0)
	else:
		# Нейтраль: только накат.
		gas_fwd = 0.0
		gas_rev = 0.0

	# Отвалившиеся колёса снижают тягу и (если нет передних) рулевое управление.
	var missing: int = 0
	for wa in wheel_attached:
		if not bool(wa):
			missing += 1
	var traction: float = clampf(1.0 - 0.24 * float(missing), 0.0, 1.0)
	if braking:
		var decel: float = HANDBRAKE_DECEL if handbrake else BRAKE_DECEL
		speed = move_toward(speed, 0.0, decel * delta)
	elif gas_fwd > 0.01 and gear_idx >= 2 and traction > 0.01:
		var gm: float = float(GEAR_MAX[gear_idx]) * traction
		if speed < -0.3:
			speed = move_toward(speed, 0.0, BRAKE_DECEL * delta)
		else:
			var v := maxf(speed, 0.0)
			if v < gm:
				var ratio: float = clampf(v / gm, 0.0, 1.0)
				var acc: float = float(GEAR_ACCEL[gear_idx]) * lerpf(1.0, 0.52, ratio) * traction
				speed = minf(gm, v + acc * gas_fwd * delta)
	elif gas_rev > 0.01 and gear_idx == 0 and traction > 0.01:
		var gm2: float = float(GEAR_MAX[0]) * traction
		if speed > 0.3:
			speed = move_toward(speed, 0.0, BRAKE_DECEL * delta)
		else:
			var v2 := maxf(-speed, 0.0)
			if v2 < gm2:
				var acc2: float = float(GEAR_ACCEL[0]) * traction
				speed = maxf(-gm2, -(v2 + acc2 * gas_rev * delta))
	else:
		speed = move_toward(speed, 0.0, ENGINE_BRAKE * delta)
	# Ограничитель оборотов: на передаче выше максимальной скорости двигатель тормозит.
	if gear_idx >= 2:
		var max_gm: float = float(GEAR_MAX[gear_idx]) * traction
		if speed > max_gm:
			speed = move_toward(speed, max_gm, 5.5 * delta)
	if gear_idx == 0:
		var max_rm: float = float(GEAR_MAX[0]) * traction
		if speed < -max_rm:
			speed = move_toward(speed, -max_rm, 5.5 * delta)

	# Руль: угол уменьшается с ростом скорости; без передних колёс машина почти не рулится.
	var steer_traction := 1.0
	if not bool(wheel_attached[0]) and not bool(wheel_attached[1]):
		steer_traction = 0.15
	elif not bool(wheel_attached[0]) or not bool(wheel_attached[1]):
		steer_traction = 0.55
	var max_steer: float = lerpf(STEER_LOW, STEER_HIGH, clampf(absf(speed) / 18.0, 0.0, 1.0)) * steer_traction
	if _grounded:
		steer = move_toward(steer, steer_in * max_steer, STEER_RATE * delta)
	else:
		steer = move_toward(steer, 0.0, STEER_RATE * delta)
	if absf(speed) > 0.04:
		var yaw_rate: float = (speed / WHEELBASE) * tan(steer)
		rotation.y -= yaw_rate * delta * (1.0 if _grounded else 0.25)
	velocity = -global_transform.basis.z * speed


func _move_car(delta: float) -> void:
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.0001:
		return
	fwd = fwd.normalized()
	var motion := fwd * speed * delta
	if motion.length_squared() < 0.0000000001:
		return
	var col := move_and_collide(motion)
	if col != null:
		_on_static_hit(col, motion)


func _on_static_hit(col: KinematicCollision3D, _motion: Vector3) -> void:
	var v_hit := absf(speed)
	if _impact_cd > 0.0:
		# Пауза после удара: не копим скорость, но и не обнуляем её — иначе застрявшая в остатках
		# проёма машина не сможет набрать минимальную скорость для следующего удара.
		speed = clampf(speed, -0.7, 0.7)
		return
	if v_hit < MIN_IMPACT_SPEED:
		speed = clampf(speed, -0.5, 0.5)
		return
	var col_obj = col.get_collider()
	var point: Vector3 = col.get_position()
	var normal: Vector3 = col.get_normal()
	var vw: VoxelWorld = null
	if col_obj is VoxelWorld:
		vw = col_obj as VoxelWorld
	elif col_obj is Node:
		var par := (col_obj as Node).get_parent()
		if par is VoxelWorld:
			vw = par as VoxelWorld
	if vw != null:
		_impact_voxel(vw, point, normal, v_hit)
		_impact_cd = IMPACT_COOLDOWN
	else:
		# Земля/прочие статические тела: короткий отскок без разрушения.
		speed = -speed * 0.06
		_impact_cd = IMPACT_COOLDOWN * 0.5


static func _is_strong_mat(mat: int) -> bool:
	# Прочные: бетон, камень, кирпич (в т.ч. тёмный), черепица, тёмный металл (ROOF), кора дерева.
	return VoxelMaterials.toughness(mat) >= 4.5


func _vw_probe_material(vw: VoxelWorld, point: Vector3, normal: Vector3) -> int:
	var probe := point - normal * 0.12
	var c0 := vw.world_to_cell(probe)
	var best := -1
	var bd := 1.0e18
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			for dz in range(-2, 3):
				var c := c0 + Vector3i(dx, dy, dz)
				if not vw.cells.has(c):
					continue
				var dist: float = vw.cell_world_center(c).distance_squared_to(probe)
				if dist < bd:
					bd = dist
					best = int(vw.cells[c])
	return best if best > 0 else VoxelMaterials.Mat.PLASTER


func _impact_voxel(vw: VoxelWorld, point: Vector3, normal: Vector3, v_hit: float) -> void:
	last_hit_point = point
	last_hit_normal = normal
	var mat := _vw_probe_material(vw, point, normal)
	var strong := _is_strong_mat(mat)
	var nrm := Vector3(normal.x, 0.0, normal.z)
	if nrm.length_squared() < 0.0001:
		nrm = global_transform.basis.z
	nrm = nrm.normalized()
	var removed_target := 0
	if strong:
		# Прочный материал: небольшая воронка, растущая со скоростью (энергия и радиус ограничены).
		var v_cap: float = minf(v_hit, 22.0)
		var r: float = 0.16 + 0.085 * v_cap
		var energy: float = 35.0 + 38.0 * v_cap
		removed_target = vw.carve_impact(point - nrm * 0.10, r, "car", 0.35, 3.2, energy, 1.35, true, false)
		vw.queue_support_check()
	else:
		# Непрочный материал: проламываем проём по ширине и высоте машины (6 сфер), чтобы проехать.
		var v_cap2: float = minf(v_hit, 22.0)
		var r2: float = 0.60 + 0.015 * v_cap2
		var energy2: float = 560.0 + 70.0 * v_cap2
		var right := Vector3.UP.cross(nrm).normalized()
		if right.length_squared() < 0.01:
			right = Vector3.RIGHT
		var base_y := global_position.y
		# 4 колонки × 2 ряда сфер: гарантированный проём по ширине (≈2,2 м) и высоте (≈1,7 м) кузова
		# даже с рваным краем и для самых вязких из непрочных материалов.
		for dy in [0.45, 1.05]:
			for dx in [-0.78, -0.26, 0.26, 0.78]:
				var ctr := Vector3(point.x, base_y + float(dy), point.z) - nrm * 0.12 + right * float(dx)
				removed_target += vw.carve_impact(ctr, r2, "car", 0.35, 3.4, energy2, 1.35, true, false)
		vw.queue_support_check()

	var local_pt: Vector3 = to_local(point)
	var removed_car := _erode_car(local_pt, strong, v_hit, nrm)
	if strong:
		speed = -signf(speed) * minf(absf(speed) * 0.10, 1.3)
		# Колёса отваливаются, если прямо ими (передним/задним углом или боком) очень сильно
		# ударить о прочный материал: скорость >= 10 м/с и контакт в пределах ~1 м от колеса.
		if v_hit >= WHEEL_DETACH_SPEED and not broken:
			for wi in 4:
				if not bool(wheel_attached[wi]):
					continue
				var wc: Vector3 = wheel_centers[wi]
				var dxw: float = local_pt.x - wc.x
				var dzw: float = local_pt.z - wc.z
				if dxw * dxw + dzw * dzw <= 1.05 * 1.05:
					_detach_wheel(wi, nrm, v_hit)
		_after_car_loss(nrm, v_hit)
	else:
		speed *= 0.78
		_after_car_loss(nrm, v_hit)
	last_impact_speed = v_hit
	last_impact_strong = strong
	last_impact_removed_car = removed_car
	last_impact_removed_target = removed_target
	last_impact_mat = mat
	impact_count += 1

	var dust := VoxelMaterials.dust_color(mat)
	Events.impact_fx.emit(point, normal, "hammer", dust, strong)
	Events.debris_burst.emit(point, [dust, paint_color], 8 if strong else 5, 3.4 if strong else 2.4)
	if driver != null and not driver.dead:
		Events.camera_shake.emit(clampf(v_hit * 0.035, 0.08, 0.9))
	Sfx.play("hammer_hit" if strong else "prop_break", -4.0 if strong else -9.0, 0.72 if strong else 1.08, 0.08, 0.06)
	_refresh_hud()


func _erode_car(local_pt: Vector3, strong: bool, v_hit: float, normal: Vector3) -> int:
	var total_now := remaining_cell_count()
	if total_now <= 80:
		return 0
	var want := 0
	if strong:
		want = int(round(8.0 + 9.0 * v_hit + 1.7 * v_hit * v_hit))
	else:
		want = int(round(2.0 + 0.8 * v_hit))
	want = clampi(want, 1, maxi(0, total_now - 80))
	if want <= 0:
		return 0
	# Ближайшие к точке контакта кубики кузова и колёс (касание передом/задом/боком — та сторона и стирается).
	var scored: Array = []
	for ck in cells.keys():
		var c: Vector3i = ck
		scored.append([cell_local(c).distance_squared_to(local_pt), c, -1])
	for wi in wheel_sets.size():
		var wd: Dictionary = wheel_sets[wi]
		for ckw in wd.keys():
			var cw: Vector3i = ckw
			scored.append([cell_local(cw).distance_squared_to(local_pt), cw, wi])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var removed: Array = []
	for i in mini(want, scored.size()):
		var ent: Array = scored[i]
		var c2: Vector3i = ent[1]
		var src: int = int(ent[2])
		if src < 0:
			if cells.has(c2):
				removed.append([c2, -1, int(cells[c2])])
				cells.erase(c2)
		else:
			var wd2: Dictionary = wheel_sets[src]
			if wd2.has(c2):
				removed.append([c2, src, int(wd2[c2])])
				wd2.erase(c2)
	if removed.is_empty():
		return 0
	var wld := _get_world()
	var spawned := 0
	var max_spawn: int = clampi(want / 8, 3, 18)
	for ent2 in removed:
		var c3: Vector3i = ent2[0]
		var idx: int = int(ent2[2])
		if wld != null and spawned < max_spawn:
			var pe: Dictionary = palette[idx]
			var wp: Vector3 = to_global(cell_local(c3))
			var vel := normal * randf_range(0.8, 2.6) + Vector3(randf_range(-1.6, 1.6), randf_range(0.8, 2.8), randf_range(-1.6, 1.6))
			wld._spawn_cube_debris(wp, vel, VS, pe["c"], 10.0)
			spawned += 1
	_rebuild_mesh()
	return removed.size()


# ====================================================================== РАЗРУШЕНИЕ ИНСТРУМЕНТАМИ И ВЗРЫВАМИ (КАК ОСТАЛЬНЫЕ ПРЕДМЕТЫ)

func _pal_mat(pi: int) -> int:
	return int((palette[pi] as Dictionary).get("m", VoxelMaterials.Mat.ROOF))


func _tool_ratio(tool: String, mat: int, p_tool: float) -> float:
	var p := p_tool
	if tool == "c4" or tool == "rpg" or tool == "barrel" or tool == "explosion" or tool == "blast":
		if mat == VoxelMaterials.Mat.LEAVES:
			p *= 0.92
		elif mat == VoxelMaterials.Mat.FENCE:
			p *= 0.85
	elif tool == "chainsaw":
		if mat == VoxelMaterials.Mat.WOOD or mat == VoxelMaterials.Mat.WOOD_DARK or mat == VoxelMaterials.Mat.DECK or mat == VoxelMaterials.Mat.FENCE:
			p *= 1.35
		elif mat == VoxelMaterials.Mat.CONCRETE or mat == VoxelMaterials.Mat.STONE or mat == VoxelMaterials.Mat.BRICK_DARK:
			p *= 0.55
	elif tool == "thermite":
		if mat == VoxelMaterials.Mat.CONCRETE or mat == VoxelMaterials.Mat.STONE or mat == VoxelMaterials.Mat.BRICK_DARK:
			p *= 1.25
	return p / VoxelMaterials.hardness(mat)


func _tool_sel(tool: String, mat: int, p_tool: float, glass_bonus: float = 1.35) -> float:
	if mat == VoxelMaterials.Mat.GLASS:
		return clampf(glass_bonus, 0.2, 1.6)
	return clampf(_tool_ratio(tool, mat, p_tool), 0.3, 1.6)


func _tool_bore_sel(tool: String, mat: int, p_tool: float) -> float:
	return clampf(0.72 + 0.3 * _tool_ratio(tool, mat, p_tool), 0.72, 1.3)


func _source_dict(src: int) -> Dictionary:
	return cells if src < 0 else (wheel_sets[src] as Dictionary)


func _nearest_car_cell(lp: Vector3) -> Vector3i:
	var best := 1.0e18
	var bc := Vector3i(999999, 999999, 999999)
	for si in range(-1, 4):
		if si >= 0 and not bool(wheel_attached[si]):
			continue
		var source: Dictionary = _source_dict(si)
		for ck in source.keys():
			var c: Vector3i = ck
			var d: float = cell_local(c).distance_squared_to(lp)
			if d < best:
				best = d
				bc = c
	return bc


## Сферическая резка кузова/салона/колёс — формулы VoxelWorld.carve_impact с вокселем 0,05 м
## (стоимость кубика toughness(mat) * 0,064; тот же объём материала за джоуль, что у стен/мебели).
func _carve_sphere_cells(local_p: Vector3, radius: float, tool: String, p_tool: float, budget: float, ragged: float = 0.3, glass_bonus: float = 1.35) -> Array:
	var max_reach: float = radius * 1.6 * (1.0 + 0.5 * ragged) + VS
	var cand: Array = []
	for si in range(-1, 4):
		if si >= 0 and not bool(wheel_attached[si]):
			continue
		var source: Dictionary = _source_dict(si)
		for ck in source.keys():
			var c: Vector3i = ck
			var d: float = cell_local(c).distance_to(local_p)
			if d > max_reach:
				continue
			var pi: int = int(source[c])
			var vmat: int = _pal_mat(pi)
			var r_eff: float = radius * _tool_sel(tool, vmat, p_tool, glass_bonus)
			if d <= r_eff * (1.0 - ragged * 0.5 + ragged * _vh(c.x, c.y, c.z, 17)):
				cand.append([d / maxf(r_eff, 0.0001), c, si, pi, vmat])
	cand.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var removed: Array = []
	var limit_budget: bool = budget < 1.0e20
	var left: float = budget
	for e in cand:
		var cost: float = VoxelMaterials.toughness(int(e[4])) * VOL_SCALE
		if limit_budget:
			if cost > left:
				break
			left -= cost
		var cc: Vector3i = e[1]
		var src: int = int(e[2])
		var pi2: int = int(e[3])
		(_source_dict(src) as Dictionary).erase(cc)
		removed.append([cc, src, pi2])
	return removed


## Канал вдоль луча (дрель/пистолет/лазер/бензопила/терморез/автомат) — формулы carve_bore.
func _carve_bore_cells(local_start: Vector3, local_d: Vector3, length: float, radius: float, tool: String, p_tool: float, budget: float) -> Array:
	var t0: float = -VS * 1.5
	var t1: float = length + VS * 0.5
	var cand: Array = []
	for si in range(-1, 4):
		if si >= 0 and not bool(wheel_attached[si]):
			continue
		var source: Dictionary = _source_dict(si)
		for ck in source.keys():
			var c: Vector3i = ck
			var pi: int = int(source[c])
			var vmat: int = _pal_mat(pi)
			var r_eff: float = radius * _tool_bore_sel(tool, vmat, p_tool)
			var rel: Vector3 = cell_local(c) - local_start
			var t_along: float = rel.dot(local_d)
			if t_along < t0 or t_along > t1:
				continue
			var perp: float = (rel - local_d * t_along).length()
			if perp > r_eff:
				continue
			cand.append([t_along + perp * 0.35, c, si, pi, vmat])
	cand.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var removed: Array = []
	var left: float = budget
	for e in cand:
		var cost: float = VoxelMaterials.toughness(int(e[4])) * VOL_SCALE
		if cost > left:
			break
		left -= cost
		var cc: Vector3i = e[1]
		var src: int = int(e[2])
		var pi2: int = int(e[3])
		(_source_dict(src) as Dictionary).erase(cc)
		removed.append([cc, src, pi2])
	return removed


func _carve_tool_at(ip: Vector3, ld: Vector3, ln: Vector3, tool: String, p_mult: float, e_mult: float) -> Array:
	match tool:
		"hammer":
			return _carve_sphere_cells(ip - ln * 0.16, 0.42 * e_mult, tool, float(VoxelWorld.TOOL_POWER.get(tool, 2.6)) * p_mult, float(VoxelWorld.TOOL_ENERGY.get(tool, 330.0)) * e_mult, 0.28)
		"mallet":
			return _carve_sphere_cells(ip - ln * 0.12, MALLET_RADIUS * e_mult, tool, float(VoxelWorld.TOOL_POWER.get(tool, 2.1)) * p_mult, float(VoxelWorld.TOOL_ENERGY.get(tool, 110.0)) * e_mult, 0.3)
		"jack":
			return _carve_sphere_cells(ip - ln * 0.2, JACK_RADIUS * e_mult, tool, float(VoxelWorld.TOOL_POWER.get(tool, 3.3)) * p_mult, float(VoxelWorld.TOOL_ENERGY.get(tool, 900.0)) * e_mult, 0.2)
		"crowbar":
			return _carve_sphere_cells(ip - ln * 0.12, 0.30 * e_mult, tool, float(VoxelWorld.TOOL_POWER.get(tool, 2.6)) * p_mult, float(VoxelWorld.TOOL_ENERGY.get(tool, 300.0)) * e_mult, 0.26)
		"drill":
			return _carve_bore_cells(ip - ld * 0.04, ld, 0.5, 0.2 * e_mult, tool, float(VoxelWorld.TOOL_POWER.get(tool, 2.5)) * p_mult, float(VoxelWorld.BORE_ENERGY.get(tool, 14.0)) * e_mult)
		"pistol":
			return _carve_bore_cells(ip - ld * 0.03, ld, PISTOL_REACH, 0.16 * e_mult, tool, float(VoxelWorld.TOOL_POWER.get(tool, 2.5)) * p_mult, float(VoxelWorld.BORE_ENERGY.get(tool, 40.0)) * e_mult)
		"laser":
			return _carve_bore_cells(ip - ld * 0.02, ld, 0.6, 0.18 * e_mult, tool, float(VoxelWorld.TOOL_POWER.get(tool, 2.5)) * p_mult, float(VoxelWorld.BORE_ENERGY.get(tool, 12.0)) * e_mult)
		"chainsaw":
			return _carve_bore_cells(ip - ld * 0.06, ld, 0.45, CHAINSAW_RADIUS * e_mult, tool, float(VoxelWorld.TOOL_POWER.get(tool, 2.5)) * p_mult, float(VoxelWorld.BORE_ENERGY.get(tool, 14.0)) * e_mult)
		"thermite":
			return _carve_bore_cells(ip - ld * 0.03, ld, 0.35, THERMITE_RADIUS * e_mult, tool, float(VoxelWorld.TOOL_POWER.get(tool, 2.5)) * p_mult, float(VoxelWorld.BORE_ENERGY.get(tool, 55.0)) * e_mult)
		"ak":
			return _carve_bore_cells(ip - ld * 0.03, ld, AK_REACH, 0.13 * e_mult, tool, float(VoxelWorld.TOOL_POWER.get(tool, 2.5)) * p_mult, float(VoxelWorld.BORE_ENERGY.get(tool, 16.0)) * e_mult)
		"c4", "rpg", "barrel", "explosion", "blast":
			return _carve_sphere_cells(ip, 1.4, tool, VoxelWorld.LEGACY_POWER, 1.0e30, 0.35, 1.35)
	return _carve_sphere_cells(ip - ln * 0.16, 0.42 * e_mult, tool, float(VoxelWorld.TOOL_POWER.get(tool, 2.6)) * p_mult, float(VoxelWorld.TOOL_ENERGY.get(tool, 330.0)) * e_mult, 0.28)


## Удар инструментом игрока по машине (вызывается из player._apply_hit): кузова, салон и колёса
## режутся теми же формулами, что стены/мебель; выбитые кубики становятся физическими обломками.
func take_tool_hit(point: Vector3, normal: Vector3, fwd: Vector3, tool: String, p_mult: float = 1.0, e_mult: float = 1.0) -> int:
	if broken or cells.is_empty():
		return 0
	var inv := global_transform.affine_inverse()
	var ip: Vector3 = inv * point
	var ld: Vector3 = (global_transform.basis.inverse() * fwd).normalized() if fwd.length() > 0.001 else Vector3.FORWARD
	var ln: Vector3 = (global_transform.basis.inverse() * normal).normalized() if normal.length() > 0.001 else Vector3.UP
	var removed: Array = _carve_tool_at(ip, ld, ln, tool, p_mult, e_mult)
	if removed.is_empty():
		var nc := _nearest_car_cell(ip)
		if nc.x != 999999:
			removed = _carve_tool_at(cell_local(nc), ld, ln, tool, p_mult, e_mult)
	if removed.is_empty():
		return 0
	last_tool_removed = removed.size()
	last_tool_name = tool
	_finalize_carve(removed, fwd if fwd.length() > 0.01 else Vector3.FORWARD, 1.8, tool)
	return removed.size()


## Взрыв по машине — как break_sphere у стен: радиус*0,7, сила 2,5, ragged 0,35, без предела энергии.
func explode_hit(world_pos: Vector3, radius: float, _power: float = 6.0, tool: String = "explosion", dir: Vector3 = Vector3.UP, _falloff: float = 1.0) -> void:
	if broken or cells.is_empty():
		return
	var lp: Vector3 = global_transform.affine_inverse() * world_pos
	var removed: Array = _carve_sphere_cells(lp, radius * 0.7, tool, VoxelWorld.LEGACY_POWER, 1.0e30, 0.35, 1.35)
	if removed.is_empty():
		return
	last_tool_removed = removed.size()
	last_tool_name = tool
	_finalize_carve(removed, dir if dir.length() > 0.01 else Vector3.UP, 2.2, tool)


## Совместимая обёртка для старого кода/взрывов: инструменты — как у стены 1 уровня, взрывы — explode_hit.
func take_hit(point: Vector3, dir: Vector3, damage: float, tool: String = "hammer", _impulse: float = 0.0) -> void:
	if broken:
		return
	var d: Vector3 = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	if tool == "explosion" or tool == "c4" or tool == "rpg" or tool == "barrel" or tool == "blast":
		explode_hit(point, maxf(1.2, 2.0 * clampf(damage / 60.0, 0.6, 2.4)), damage / 60.0, tool, d, 1.0)
		return
	var em: float = clampf(damage / 60.0, 0.25, 3.0)
	take_tool_hit(point, -d, d, tool, 1.0, maxf(1.0, em))


func _finalize_carve(removed: Array, dir_world: Vector3, push: float, tool: String) -> void:
	_spawn_removed_chunks(removed, dir_world, push)
	_after_car_loss(dir_world, 0.0)
	_rebuild_mesh()
	if not broken and (cells.is_empty() or remaining_cell_count() <= 24):
		_break_down(tool, dir_world)
	if driver != null and not broken:
		_refresh_hud()


func _after_car_loss(dir_world: Vector3, speed: float) -> void:
	for i in 4:
		if not bool(wheel_attached[i]):
			continue
		var wd: Dictionary = wheel_sets[i]
		var init_n: int = int(wheel_initial_counts[i]) if i < wheel_initial_counts.size() else 0
		if wd.is_empty():
			wheel_attached[i] = false
			detached_wheels += 1
			if i < wheel_pivots.size() and wheel_pivots[i] != null and is_instance_valid(wheel_pivots[i]):
				(wheel_pivots[i] as Node3D).visible = false
			if i < wheel_meshes.size() and wheel_meshes[i] != null and is_instance_valid(wheel_meshes[i]):
				(wheel_meshes[i] as MeshInstance3D).mesh = null
		elif init_n > 0 and wd.size() <= maxi(8, int(float(init_n) * 0.18)):
			_detach_wheel(i, dir_world, speed)
	if not broken and (cells.is_empty() or remaining_cell_count() <= 24):
		_break_down("crush", dir_world)


## Колесо отваливается: его оставшиеся кубики становятся отдельным физическим телом, у машины
## пропадает колесо (тяга/руль слабее, если не хватает колёс).
func _detach_wheel(wi: int, dir_world: Vector3, speed: float) -> void:
	if wi < 0 or wi >= 4 or not bool(wheel_attached[wi]):
		return
	wheel_attached[wi] = false
	detached_wheels += 1
	var wd: Dictionary = wheel_sets[wi]
	wheel_sets[wi] = {}
	if wi < wheel_pivots.size() and wheel_pivots[wi] != null and is_instance_valid(wheel_pivots[wi]):
		(wheel_pivots[wi] as Node3D).visible = false
	if wi < wheel_meshes.size() and wheel_meshes[wi] != null and is_instance_valid(wheel_meshes[wi]):
		(wheel_meshes[wi] as MeshInstance3D).mesh = null
	if wd.is_empty():
		return
	var rb := _spawn_car_debris_chunk(wd, wi, dir_world, 2.2)
	if rb != null and is_instance_valid(rb):
		var side: float = -1.0 if wi % 2 == 0 else 1.0
		var fwd: Vector3 = -global_transform.basis.z
		var out_vec: Vector3 = global_transform.basis * Vector3(side, 0.35, 0.0)
		rb.linear_velocity = fwd * minf(speed * 0.45, 9.0) + out_vec * randf_range(1.2, 2.6) + Vector3.UP * randf_range(1.0, 2.2)
		rb.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))


func _spawn_removed_chunks(removed: Array, dir_world: Vector3, push: float) -> void:
	if removed.is_empty():
		return
	for si in range(-1, 4):
		var group: Dictionary = {}
		for ent in removed:
			if int(ent[1]) == si:
				group[ent[0]] = int(ent[2])
		if group.is_empty():
			continue
		var seen: Dictionary = {}
		for ck in group.keys():
			var start: Vector3i = ck
			if seen.has(start):
				continue
			seen[start] = true
			var comp: Array = [start]
			var qh := 0
			while qh < comp.size():
				var cur: Vector3i = comp[qh]
				qh += 1
				if comp.size() >= 44:
					continue
				for n in FN:
					var nb: Vector3i = cur + n
					if group.has(nb) and not seen.has(nb):
						seen[nb] = true
						comp.append(nb)
			var comp_map: Dictionary = {}
			for c2 in comp:
				comp_map[c2] = group[c2]
			_spawn_car_debris_chunk(comp_map, si, dir_world, push)


func _spawn_car_debris_chunk(comp: Dictionary, _src: int, dir_world: Vector3, push: float) -> RigidBody3D:
	if comp.is_empty():
		return null
	var wld := _get_world()
	if wld == null:
		return null
	var csum := Vector3.ZERO
	var mn := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var mx := Vector3i(-(1 << 20), -(1 << 20), -(1 << 20))
	for ck in comp.keys():
		var c: Vector3i = ck
		csum += Vector3(c)
		mn.x = mini(mn.x, c.x)
		mn.y = mini(mn.y, c.y)
		mn.z = mini(mn.z, c.z)
		mx.x = maxi(mx.x, c.x)
		mx.y = maxi(mx.y, c.y)
		mx.z = maxi(mx.z, c.z)
	var cnt: int = comp.size()
	var center_local: Vector3 = (csum / float(cnt) + Vector3(0.5, 0.5, 0.5)) * VS + _origin
	var ob := MeshBuf.new()
	var gb := MeshBuf.new()
	var hb := MeshBuf.new()
	var sb := MeshBuf.new()
	_build_buffers(comp, _origin - center_local, ob, gb, hb, sb)
	var rb := RigidBody3D.new()
	rb.name = "CarDebris"
	rb.mass = clampf(float(cnt) * 0.02, 0.1, 2.5)
	rb.collision_layer = 8
	rb.collision_mask = 11
	var pm := PhysicsMaterial.new()
	pm.friction = 0.85
	pm.bounce = 0.08
	rb.physics_material_override = pm
	rb.angular_damp = 0.3
	rb.linear_damp = 0.05
	var omesh := ob.make_mesh()
	if omesh != null:
		var mi := MeshInstance3D.new()
		mi.name = "VoxOpaque"
		mi.mesh = omesh
		mi.material_override = _body_material()
		rb.add_child(mi)
	var gmesh := gb.make_mesh()
	if gmesh != null:
		var gi := MeshInstance3D.new()
		gi.name = "VoxGlow"
		gi.mesh = gmesh
		gi.material_override = _glow_material()
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rb.add_child(gi)
	var smesh := sb.make_mesh()
	if smesh != null:
		var si_m := MeshInstance3D.new()
		si_m.name = "VoxGlass"
		si_m.mesh = smesh
		si_m.material_override = _glass_material()
		si_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rb.add_child(si_m)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(mx.x - mn.x + 1, mx.y - mn.y + 1, mx.z - mn.z + 1) * VS
	cs.shape = shape
	cs.position = ((Vector3(mn) + Vector3(mx) + Vector3(1, 1, 1)) * 0.5) * VS + _origin - center_local
	rb.add_child(cs)
	wld.add_child(rb)
	rb.global_transform = Transform3D(global_transform.basis, to_global(center_local))
	var dirn: Vector3 = dir_world.normalized() if dir_world.length() > 0.01 else Vector3.UP
	var world_dir: Vector3 = global_transform.basis * dirn
	rb.linear_velocity = world_dir * push * randf_range(0.45, 0.9) + global_transform.basis * Vector3(randf_range(-0.9, 0.9), randf_range(0.4, 1.4), randf_range(-0.9, 0.9)) + Vector3.UP * 0.3
	rb.angular_velocity = Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5))
	if wld.has_method("track_fx_body"):
		wld.track_fx_body(rb, 18.0)
	else:
		get_tree().create_timer(18.0).timeout.connect(func() -> void:
			if is_instance_valid(rb):
				rb.queue_free())
	return rb


## Полное разрушение машины: остатки кузова, салона и колёс разлетаются обломками, коллайдер и
## меши отключаются, водитель (если был внутри) выходит.
func _break_down(tool: String, dir_world: Vector3) -> void:
	if broken:
		return
	broken = true
	if phys_held:
		phys_release(Vector3.ZERO)
	if driver != null and is_instance_valid(driver):
		driver.exit_vehicle()
	for i in 4:
		if bool(wheel_attached[i]):
			wheel_attached[i] = false
			var wd: Dictionary = wheel_sets[i]
			wheel_sets[i] = {}
			if i < wheel_pivots.size() and wheel_pivots[i] != null and is_instance_valid(wheel_pivots[i]):
				(wheel_pivots[i] as Node3D).visible = false
			if i < wheel_meshes.size() and wheel_meshes[i] != null and is_instance_valid(wheel_meshes[i]):
				(wheel_meshes[i] as MeshInstance3D).mesh = null
			if not wd.is_empty():
				_spawn_car_debris_chunk(wd, i, dir_world, 2.0)
	if not cells.is_empty():
		var rem: Array = []
		for ck in cells.keys():
			rem.append([ck, -1, int(cells[ck])])
		cells.clear()
		_spawn_removed_chunks(rem, dir_world, 1.8)
	collision_layer = 0
	collision_mask = 0
	if _col_shape != null:
		_col_shape.set_deferred("disabled", true)
	if _mi_body != null:
		_mi_body.mesh = null
	if _mi_glow != null:
		_mi_glow.mesh = null
	if _mi_head != null:
		_mi_head.mesh = null
	if _mi_glass != null:
		_mi_glass.mesh = null
	if _prompt != null:
		_prompt.visible = false
	if _hud_layer != null:
		_hud_layer.visible = false
	speed = 0.0
	Events.prop_destroyed.emit("vehicle", tool, global_position)
	Events.debris_burst.emit(global_position, [paint_color, Color(0.12, 0.12, 0.13)], 14, 4.5)
	Sfx.play("prop_break", -2.0, 0.8, 0.08, 0.05)


func _check_dynamic_hits(_delta: float) -> void:
	if not is_inside_tree():
		return
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var dir: float = signf(speed)
	var front_local := Vector3(0.0, 0.72, -2.36 * dir)
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 1.3, 0.7)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(global_transform.basis, global_transform * front_local)
	q.collision_mask = 2 | 8
	q.exclude = [get_rid()]
	var hits := space.intersect_shape(q, 12)
	if hits.is_empty():
		return
	var dir_world: Vector3 = -global_transform.basis.z * dir
	var dir_world_flat := Vector3(dir_world.x, 0.0, dir_world.z).normalized()
	var hit_world: Vector3 = global_transform * Vector3(0.0, 0.72, -2.3 * dir)
	var v_now := absf(speed)
	for h in hits:
		var b = h.get("collider")
		if b == null or not is_instance_valid(b):
			continue
		if not (b is RigidBody3D):
			continue
		if b == self:
			continue
		var id: int = b.get_instance_id()
		if _clock < float(_dyn_cd.get(id, -1.0)):
			continue
		_dyn_cd[id] = _clock + 0.25
		if b is DestructibleProp:
			var prop := b as DestructibleProp
			prop.explode_hit(hit_world, 1.15 + 0.02 * v_now, 3.0, "explosion", -dir_world_flat, 1.0)
			if is_instance_valid(prop) and not prop.broken:
				prop.apply_central_impulse(dir_world_flat * prop.mass * clampf(v_now * 0.4, 0.8, 5.5) + Vector3.UP * prop.mass * 0.35)
			speed *= 0.86
		elif b is VoxelPiece:
			var piece := b as VoxelPiece
			piece.explode_hit(hit_world, 1.0 + 0.02 * v_now, 3.0, "explosion", dir_world_flat, 1.0)
			piece.apply_central_impulse(dir_world_flat * piece.mass * clampf(v_now * 0.3, 0.6, 4.0) + Vector3.UP * piece.mass * 0.3)
			speed *= 0.88
		elif b.is_in_group("debris") or (b.has_meta("is_dynamic_voxel")):
			(b as RigidBody3D).sleeping = false
			(b as RigidBody3D).apply_central_impulse(dir_world_flat * (b as RigidBody3D).mass * clampf(v_now * 0.35, 0.6, 4.5) + Vector3.UP * (b as RigidBody3D).mass * 0.5)
	if _dyn_cd.size() > 96:
		_dyn_cd.clear()


# ====================================================================== КАМЕРА ТРЕТЬЕГО ЛИЦА, HUD, ПОДСКАЗКА

func snap_camera() -> void:
	if cam == null:
		return
	var pose := _camera_pose()
	_cam_target = pose[1]
	_cam_pos = pose[0]
	cam.global_position = _cam_pos
	cam.look_at(_cam_target, Vector3.UP)


func _camera_pose() -> Array:
	var heading: float = global_rotation.y + _cam_yaw
	var elev: float = _cam_pitch
	var dist: float = 6.3 + clampf(absf(speed) * 0.055, 0.0, 1.4)
	var target: Vector3 = global_position + Vector3(0.0, 1.05, 0.0) + (-global_transform.basis.z) * 0.35
	var off := Vector3(sin(heading) * cos(elev), sin(elev), cos(heading) * cos(elev)) * dist
	var desired := target + off
	if is_inside_tree():
		var space := get_world_3d().direct_space_state
		if space != null:
			var q := PhysicsRayQueryParameters3D.create(target, desired, 1)
			q.exclude = [get_rid()]
			var res := space.intersect_ray(q)
			if not res.is_empty():
				var hp: Vector3 = res["position"]
				var d: float = target.distance_to(hp)
				desired = target + off.normalized() * maxf(1.2, d - 0.25)
	return [desired, target]


func _update_camera(delta: float) -> void:
	if cam == null:
		return
	# Плавное возвращение камеры за корму, если мышь не двигали.
	_cam_idle += delta
	if _cam_idle > 1.4 and absf(speed) > 1.2:
		_cam_yaw = lerp_angle(_cam_yaw, 0.0, clampf(delta * 1.8, 0.0, 1.0))
	# Обзор правым стиком геймпада.
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless":
		var rx := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
		var ry := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
		if absf(rx) > 0.16:
			_cam_yaw = wrapf(_cam_yaw - rx * 2.4 * delta, -PI, PI)
			_cam_idle = 0.0
		if absf(ry) > 0.16:
			_cam_pitch = clampf(_cam_pitch + ry * 1.6 * delta, 0.06, 0.88)
			_cam_idle = 0.0
	var pose := _camera_pose()
	_cam_target = _cam_target.lerp(pose[1], clampf(delta * 12.0, 0.0, 1.0))
	_cam_pos = _cam_pos.lerp(pose[0], clampf(delta * 10.0, 0.0, 1.0))
	cam.global_position = _cam_pos
	if _cam_pos.distance_to(_cam_target) > 0.05:
		cam.look_at(_cam_target, Vector3.UP)
	cam.fov = lerpf(cam.fov, 70.0 + clampf(absf(speed) / 23.0, 0.0, 1.0) * 8.0, clampf(delta * 4.0, 0.0, 1.0))


func _process(delta: float) -> void:
	if driver != null:
		_update_camera(delta)
		_refresh_hud()
		if _prompt != null:
			_prompt.visible = false
	else:
		_update_prompt()


func _update_prompt() -> void:
	if _prompt == null:
		return
	var p := _get_player()
	var show := p != null and not p.dead and p.vehicle == null and can_enter(p)
	_prompt.visible = show


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "CarHud"
	_hud_layer.layer = 9
	_hud_layer.visible = false
	add_child(_hud_layer)
	_hud_panel = PanelContainer.new()
	_hud_panel.anchor_left = 0.5
	_hud_panel.anchor_right = 0.5
	_hud_panel.anchor_top = 1.0
	_hud_panel.anchor_bottom = 1.0
	_hud_panel.offset_left = -320.0
	_hud_panel.offset_right = 320.0
	_hud_panel.offset_top = -218.0
	_hud_panel.offset_bottom = -98.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.045, 0.075, 0.88)
	sb.border_color = Color(0.25, 0.86, 0.98, 0.75)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	_hud_panel.add_theme_stylebox_override("panel", sb)
	_hud_layer.add_child(_hud_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	_hud_panel.add_child(vb)
	_hud_title = Label.new()
	_hud_title.add_theme_font_override("font", UITheme.body_font())
	_hud_title.add_theme_font_size_override("font_size", UITheme.fs(10))
	_hud_title.add_theme_color_override("font_color", UITheme.CYAN)
	vb.add_child(_hud_title)
	_hud_info = Label.new()
	_hud_info.add_theme_font_override("font", UITheme.body_font())
	_hud_info.add_theme_font_size_override("font_size", UITheme.fs(11))
	_hud_info.add_theme_color_override("font_color", UITheme.WHITE)
	vb.add_child(_hud_info)
	_hud_state = Label.new()
	_hud_state.add_theme_font_override("font", UITheme.body_font())
	_hud_state.add_theme_font_size_override("font_size", UITheme.fs(10))
	_hud_state.add_theme_color_override("font_color", UITheme.GREEN)
	vb.add_child(_hud_state)
	_hud_hint = PadHint.make_rich(8, UITheme.MUTED, 0)
	vb.add_child(_hud_hint)
	_hud_title.text = "ВЕКТОР S4 · " + paint_name
	_hud_info.text = "0 км/ч · ПЕРЕДАЧА 1 · ФАРЫ ВЫКЛ"
	_hud_state.text = "КУЗОВ 100.0% · В ХОРОШЕМ СОСТОЯНИИ"
	if not Pad.device_changed.is_connected(_on_pad_changed):
		Pad.device_changed.connect(_on_pad_changed)
	if not Pad.family_changed.is_connected(_on_pad_family_changed):
		Pad.family_changed.connect(_on_pad_family_changed)
	_refresh_hud_hint()


func _on_pad_changed(_using: bool) -> void:
	_refresh_hud_hint()


func _on_pad_family_changed(_fam: String) -> void:
	_refresh_hud_hint()


## Подсказка под спидометром: клавиатура или иконки геймпада (R2/RT — газ, L2/LT — тормоз/назад).
func touch_look(rel: Vector2) -> void:
	if driver == null:
		return
	_cam_yaw = wrapf(_cam_yaw - rel.x * driver.mouse_sens * 1.35, -PI, PI)
	var pitch_dir: float = 1.0 if driver.invert_y else -1.0
	_cam_pitch = clampf(_cam_pitch - rel.y * driver.mouse_sens * 1.35 * pitch_dir, 0.06, 0.88)
	_cam_idle = 0.0


func touch_shift_up() -> void:
	if driver != null and driver.controls_enabled and not driver.dead:
		shift_up()


func touch_shift_down() -> void:
	if driver != null and driver.controls_enabled and not driver.dead:
		shift_down()


func touch_toggle_lights() -> void:
	if driver != null and driver.controls_enabled and not driver.dead:
		toggle_lights()


func _refresh_hud_hint() -> void:
	if _hud_hint == null:
		return
	if Touch.using_touch:
		_hud_hint.text = ""
		return
	PadHint.apply(_hud_hint,
		"W/S — газ/тормоз-назад · A/D — руль · SHIFT/CTRL — передачи · SPACE — ручник · F — фары · E — выйти",
		"{rt} — газ · {lt} — тормоз/назад · {ls} — руль · {a} — ручник · {b} / {l3} — передачи · {x} — фары · {y} — выйти")


func _refresh_hud() -> void:
	if _hud_title == null:
		return
	_hud_title.text = "ВЕКТОР S4 · " + paint_name
	var kmh: int = int(round(absf(speed) * 3.6))
	var ltxt: String = "ВКЛ" if lights_on else "ВЫКЛ"
	_hud_info.text = "%d км/ч · ПЕРЕДАЧА %s · ФАРЫ %s" % [kmh, gear_name(), ltxt]
	var body_rem: int = remaining_cell_count()
	var body_pct: float = 100.0 * float(body_rem) / float(maxi(1, _total_cells))
	var st := "КУЗОВ %.1f%% · " % body_pct
	if body_pct > 90.0:
		st += "В ХОРОШЕМ СОСТОЯНИИ"
		_hud_state.add_theme_color_override("font_color", UITheme.GREEN)
	elif body_pct > 70.0:
		st += "ПОМЯТА"
		_hud_state.add_theme_color_override("font_color", UITheme.YELLOW)
	else:
		st += "СИЛЬНО РАЗБИТА, НО ЕДЕТ"
		_hud_state.add_theme_color_override("font_color", UITheme.ORANGE)
	_hud_state.text = st
