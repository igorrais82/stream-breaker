class_name DestructibleProp
extends RigidBody3D
## Воксельная мебель и реквизит. Каждый предмет собран из маленьких кубиков 0.05 м — как всё окружение
## в игре — и разрушается по тем же правилам: у каждого материала палитры своя твёрдость и вязкость
## (таблицы VoxelMaterials), инструменты режут воронками/каналами с бюджетом энергии, выбитые кубики
## отваливаются физическими кусками-обломками, а отсоединившиеся части предмета падают сами.

const VS := 0.05
# Воксель мебели (0.05 м) в (0.125/0.05)^3 = 15.625 раз меньше по объёму вокселя окружения (0.125 м),
# поэтому стоимость разрушения кубика = вязкость материала * VOL_SCALE: за один джоуль выбивается
# ровно тот же объём материала, что и у стены (одна и та же физика ломания, что у VoxelWorld).
const VOL_SCALE := 0.064
const MALLET_RADIUS := 0.27
const CHAINSAW_RADIUS := 0.24
const JACK_RADIUS := 0.62
const THERMITE_RADIUS := 0.4
const PISTOL_REACH := 32.0
const AO_LEVELS := [0.5, 0.68, 0.85, 1.0]

const C_WOOD := Color(0.53, 0.38, 0.25)
const C_WOOD_DARK := Color(0.28, 0.2, 0.14)
const C_WOOD_LIGHT := Color(0.67, 0.55, 0.4)
const C_METAL := Color(0.62, 0.65, 0.69)
const C_DARK := Color(0.11, 0.12, 0.14)
const C_METAL_DARK := Color(0.24, 0.26, 0.3)
const C_WHITE := Color(0.82, 0.82, 0.8)
const C_CREAM := Color(0.83, 0.79, 0.7)
const C_TEAL := Color(0.2, 0.36, 0.39)
const C_BLUE := Color(0.24, 0.34, 0.5)
const C_PINK := Color(0.72, 0.32, 0.41)
const C_YELLOW := Color(0.78, 0.66, 0.36)
const C_GREEN := Color(0.25, 0.41, 0.3)
const C_RED := Color(0.62, 0.21, 0.19)
const C_ORANGE := Color(0.72, 0.41, 0.21)

# Геометрия куба: нормаль, угол-начало, касательные u/v (u × v = нормаль). Как в VoxelMesher.
const FN := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
const FNV := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
const FO := [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)]
const FU := [Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(-1, 0, 0)]
const FV := [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(0, 1, 0)]
const FACE_SHADE := [0.88, 0.88, 1.0, 0.7, 0.95, 0.9]

static var _mat_opaque: StandardMaterial3D
static var _mat_glow: StandardMaterial3D

var kind := "prop"
var display_name := "Предмет"
var health := 100.0
var max_health := 100.0
var broken := false
var debris_colors: Array = [C_WOOD]
var explosive := false
var explosion_radius := 3.4
var body_size := Vector3(0.6, 0.6, 0.6)

var cells: Dictionary = {}        # Vector3i (индексы вокселей) -> индекс палитры
var palette: Array = []           # [{"c": Color, "m": int (VoxelMaterials.Mat), "glow": bool}]
var grid_n := Vector3i.ZERO
var _total_cells := 0
var _mi_opaque: MeshInstance3D
var _mi_glow: MeshInstance3D
var _col_shapes: Array = []
var _explosion_queued := false
var _origin := Vector3.ZERO
var _chunk_dir := Vector3.UP
var _chunk_push := 2.0
var _chunk_origin_local := Vector3.INF
var _prev_vel := Vector3.ZERO
var _peak_y := -1.0e9
var _fall_pending := false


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


static func _opaque_material() -> StandardMaterial3D:
	if _mat_opaque == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color.WHITE
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.82
		m.metallic = 0.0
		m.metallic_specular = 0.35
		m.rim_enabled = true
		m.rim = 0.05
		m.rim_tint = 0.3
		_mat_opaque = m
	return _mat_opaque


static func _glow_material() -> StandardMaterial3D:
	if _mat_glow == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color.WHITE
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_glow = m
	return _mat_glow


static func _vh(x: int, y: int, z: int, s: int) -> float:
	var n := ((x * 374761393) ^ (y * 668265263) ^ (z * 2147483647) ^ (s * 144665)) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


# ====================================================================== ПОСТРОЕНИЕ МОДЕЛИ

static func _blank(p_kind: String, p_name: String, nx: int, ny: int, nz: int) -> DestructibleProp:
	var p := DestructibleProp.new()
	p.kind = p_kind
	p.display_name = p_name
	p.grid_n = Vector3i(nx, ny, nz)
	p.body_size = Vector3(p.grid_n) * VS
	p.collision_layer = 2
	p.collision_mask = 11
	p.angular_damp = 0.12
	p.linear_damp = 0.04
	return p


func pal(color: Color, vmat: int = VoxelMaterials.Mat.WOOD, glow: bool = false) -> int:
	palette.append({"c": color, "m": vmat, "glow": glow})
	return palette.size() - 1


static func _vs(p: DestructibleProp, x: int, y: int, z: int, pi: int) -> void:
	if x < 0 or y < 0 or z < 0 or x >= p.grid_n.x or y >= p.grid_n.y or z >= p.grid_n.z:
		return
	if pi < 0:
		p.cells.erase(Vector3i(x, y, z))
	else:
		p.cells[Vector3i(x, y, z)] = pi


static func _fill(p: DestructibleProp, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, pi: int) -> void:
	for x in range(mini(x0, x1), maxi(x0, x1) + 1):
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for z in range(mini(z0, z1), maxi(z0, z1) + 1):
				_vs(p, x, y, z, pi)


static func _clear(p: DestructibleProp, x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
	_fill(p, x0, y0, z0, x1, y1, z1, -1)


## Цилиндр вдоль Y: центр (cx, cz) в координатах вокселей, радиусы r_bot..r_top (в вокселях).
static func _cyl_y(p: DestructibleProp, y0: int, y1: int, cx: float, cz: float, r_bot: float, r_top: float, pi: int, shell: float = -1.0) -> void:
	for y in range(y0, y1 + 1):
		var t := 0.0 if y1 == y0 else float(y - y0) / float(y1 - y0)
		var r := lerpf(r_bot, r_top, t)
		for x in p.grid_n.x:
			for z in p.grid_n.z:
				var d := Vector2(float(x) - cx, float(z) - cz).length()
				if d <= r and (shell <= 0.0 or d >= r - shell):
					_vs(p, x, y, z, pi)


static func _sphere(p: DestructibleProp, cx: float, cy: float, cz: float, rx: float, ry: float, rz: float, pi: int) -> void:
	for x in p.grid_n.x:
		for y in p.grid_n.y:
			for z in p.grid_n.z:
				var dx := (float(x) - cx) / maxf(0.05, rx)
				var dy := (float(y) - cy) / maxf(0.05, ry)
				var dz := (float(z) - cz) / maxf(0.05, rz)
				if dx * dx + dy * dy + dz * dz <= 1.0:
					_vs(p, x, y, z, pi)


static func _done(p: DestructibleProp, p_mass: float, p_colors: Array, p_explosive: bool = false, p_expl_radius: float = 3.4) -> void:
	p.debris_colors = p_colors
	p.explosive = p_explosive
	p.explosion_radius = p_expl_radius
	p.mass = p_mass
	# Точные габариты по занятым вокселям и центрирование сетки в начале координат тела.
	var mn := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var mx := Vector3i(-(1 << 20), -(1 << 20), -(1 << 20))
	for ck in p.cells.keys():
		var c: Vector3i = ck
		mn.x = mini(mn.x, c.x)
		mn.y = mini(mn.y, c.y)
		mn.z = mini(mn.z, c.z)
		mx.x = maxi(mx.x, c.x)
		mx.y = maxi(mx.y, c.y)
		mx.z = maxi(mx.z, c.z)
	var shift_c := Vector3i((mn.x + mx.x + 1) / 2, (mn.y + mx.y + 1) / 2, (mn.z + mx.z + 1) / 2)
	if shift_c != Vector3i.ZERO:
		var shifted := {}
		for ck2 in p.cells.keys():
			var c2: Vector3i = ck2
			shifted[c2 - shift_c] = p.cells[c2]
		p.cells = shifted
		mn -= shift_c
		mx -= shift_c
	p.body_size = Vector3(mx.x - mn.x + 1, mx.y - mn.y + 1, mx.z - mn.z + 1) * VS
	# Начало координат сетки в локальных метрах тела (центр габаритов вокселей = 0).
	p._origin = -(Vector3(mn) + Vector3(mx) + Vector3(1, 1, 1)) * 0.5 * VS
	p._total_cells = p.cells.size()
	p.max_health = float(maxi(1, p._total_cells))
	p.health = p.max_health
	p._mi_opaque = MeshInstance3D.new()
	p._mi_opaque.name = "VoxOpaque"
	p._mi_opaque.material_override = _opaque_material()
	p._mi_opaque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	p.add_child(p._mi_opaque)
	p._mi_glow = MeshInstance3D.new()
	p._mi_glow.name = "VoxGlow"
	p._mi_glow.material_override = _glow_material()
	p._mi_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(p._mi_glow)
	p._rebuild_mesh()


func cell_local(c: Vector3i) -> Vector3:
	return (Vector3(c) + Vector3(0.5, 0.5, 0.5)) * VS + _origin


# ====================================================================== МЕШ ВОКСЕЛЕЙ (палитра, AO, свечение)

func _build_buffers(subset: Dictionary, shift: Vector3, ob: MeshBuf, gb: MeshBuf) -> void:
	for ck in subset.keys():
		var c: Vector3i = ck
		var pi: int = int(subset[c])
		var pal_e: Dictionary = palette[pi]
		var base_col: Color = pal_e["c"]
		var glow: bool = bool(pal_e.get("glow", false))
		var jit := 0.93 + _vh(c.x, c.y, c.z, 7) * 0.11
		var cr := base_col.r * jit
		var cg := base_col.g * jit
		var cb := base_col.b * jit
		for f in 6:
			var n: Vector3i = FN[f]
			if subset.has(c + n):
				continue
			var fu: Vector3 = FU[f]
			var fv: Vector3 = FV[f]
			var o: Vector3 = FO[f]
			var p0 := (Vector3(c) + o) * VS + shift
			var p1 := (Vector3(c) + o + fu) * VS + shift
			var p2 := (Vector3(c) + o + fu + fv) * VS + shift
			var p3 := (Vector3(c) + o + fv) * VS + shift
			var nrm: Vector3 = FNV[f]
			var fs: float = FACE_SHADE[f]
			if glow:
				var w := Color(minf(1.0, cr * fs * 1.12), minf(1.0, cg * fs * 1.12), minf(1.0, cb * fs * 1.12), 1.0)
				gb.add_quad(p0, p1, p2, p3, nrm, w, w, w, w)
				continue
			var tu := Vector3i(fu)
			var tv := Vector3i(fv)
			var a0 := _ao(subset, c, n, -tu, -tv)
			var a1 := _ao(subset, c, n, tu, -tv)
			var a2 := _ao(subset, c, n, tu, tv)
			var a3 := _ao(subset, c, n, -tu, tv)
			ob.add_quad(p0, p1, p2, p3, nrm,
				Color(cr * fs * a0, cg * fs * a0, cb * fs * a0, 1.0),
				Color(cr * fs * a1, cg * fs * a1, cb * fs * a1, 1.0),
				Color(cr * fs * a2, cg * fs * a2, cb * fs * a2, 1.0),
				Color(cr * fs * a3, cg * fs * a3, cb * fs * a3, 1.0))


static func _ao(lookup: Dictionary, c: Vector3i, n: Vector3i, du: Vector3i, dv: Vector3i) -> float:
	var s1 := lookup.has(c + n + du)
	var s2 := lookup.has(c + n + dv)
	if s1 and s2:
		return AO_LEVELS[0]
	var co := lookup.has(c + n + du + dv)
	return AO_LEVELS[3 - int(s1) - int(s2) - int(co)]


func _rebuild_mesh() -> void:
	if cells.is_empty():
		if _mi_opaque != null:
			_mi_opaque.mesh = null
		if _mi_glow != null:
			_mi_glow.mesh = null
		return
	var ob := MeshBuf.new()
	var gb := MeshBuf.new()
	_build_buffers(cells, _origin, ob, gb)
	if _mi_opaque != null:
		_mi_opaque.mesh = ob.make_mesh()
	if _mi_glow != null:
		_mi_glow.mesh = gb.make_mesh()
	_rebuild_colliders()


## Коллизия — как у воксельных стен: набор выпуклых боксов по реально занятым вокселям (блоки 0.2 м,
## при необходимости 0.4 м, в крайнем случае общий AABB), а не один бокс на весь габарит. Выбитые
## воронки и каналы становятся реально проходимыми: луч/игрок проходят в дыру, как сквозь пролом стены.
func _rebuild_colliders() -> void:
	for cs in _col_shapes:
		if is_instance_valid(cs):
			cs.queue_free()
	_col_shapes.clear()
	if cells.is_empty():
		return
	for spec in [[4, 14], [8, 12]]:
		var bs: int = int(spec[0])
		var blocks := {}
		for ck in cells.keys():
			var c: Vector3i = ck
			blocks[Vector3i(floori(c.x / float(bs)), floori(c.y / float(bs)), floori(c.z / float(bs)))] = true
		var merged := _greedy_boxes(blocks, int(spec[1]))
		if merged.is_empty():
			continue
		for bx in merged:
			var a: Array = bx
			var size := Vector3(float(int(a[1]) - int(a[0]) + 1), float(int(a[3]) - int(a[2]) + 1), float(int(a[5]) - int(a[4]) + 1)) * float(bs) * VS
			var ctr := Vector3(float(int(a[0]) + int(a[1]) + 1), float(int(a[2]) + int(a[3]) + 1), float(int(a[4]) + int(a[5]) + 1)) * 0.5 * float(bs) * VS + _origin
			_add_col_box(size, ctr)
		return
	# Запасной вариант — один общий AABB.
	var mn := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var mx := Vector3i(-(1 << 20), -(1 << 20), -(1 << 20))
	for ck2 in cells.keys():
		var c2: Vector3i = ck2
		mn.x = mini(mn.x, c2.x)
		mn.y = mini(mn.y, c2.y)
		mn.z = mini(mn.z, c2.z)
		mx.x = maxi(mx.x, c2.x)
		mx.y = maxi(mx.y, c2.y)
		mx.z = maxi(mx.z, c2.z)
	var sz := Vector3(mx.x - mn.x + 1, mx.y - mn.y + 1, mx.z - mn.z + 1) * VS
	_add_col_box(sz, (Vector3(mn) + Vector3(mx) + Vector3(1, 1, 1)) * 0.5 * VS + _origin)


func _add_col_box(size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	cs.name = "Col"
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = pos
	add_child(cs)
	_col_shapes.append(cs)


static func _greedy_boxes(blocks: Dictionary, max_boxes: int) -> Array:
	var remaining := blocks.duplicate()
	var out: Array = []
	for key in blocks.keys():
		var b: Vector3i = key
		if not remaining.has(b):
			continue
		var x0 := b.x
		var y0 := b.y
		var z0 := b.z
		var x1 := x0
		while remaining.has(Vector3i(x1 + 1, y0, z0)):
			x1 += 1
		var z1 := z0
		while true:
			var ok_z := true
			for x in range(x0, x1 + 1):
				if not remaining.has(Vector3i(x, y0, z1 + 1)):
					ok_z = false
					break
			if not ok_z:
				break
			z1 += 1
		var y1 := y0
		while true:
			var ok_y := true
			for x in range(x0, x1 + 1):
				for z in range(z0, z1 + 1):
					if not remaining.has(Vector3i(x, y1 + 1, z)):
						ok_y = false
						break
				if not ok_y:
					break
			if not ok_y:
				break
			y1 += 1
		for x in range(x0, x1 + 1):
			for y in range(y0, y1 + 1):
				for z in range(z0, z1 + 1):
					remaining.erase(Vector3i(x, y, z))
		out.append([x0, x1, y0, y1, z0, z1])
		if out.size() > max_boxes:
			return []
	return out


# ====================================================================== РАЗРУШЕНИЕ (КАК У СТЕН И ОКРУЖЕНИЯ)

## Физика ломания мебели повторяет VoxelWorld ровно: те же радиусы и смещения от поверхности, те же
## сила (TOOL_POWER) и бюджеты энергии (TOOL_ENERGY / BORE_ENERGY), та же селективность по твёрдости
## и рваный край (carve_impact), тот же канал вдоль луча (carve_bore), та же воронка взрыва
## (break_sphere: radius*0.7, сила 2.5, ragged 0.35, без предела энергии). Воксель мебели 0.05 м в
## (0.05/0.125)^3 = 0.064 раза меньше по объёму, поэтому вязкость на кубик = toughness * VOL_SCALE —
## за один и тот же джоуль выбивается тот же объём материала, что и у стены. Удар не толкает предмет
## (стены тоже не отлетают): выбитые кубики становятся физическими обломками, отсоединившиеся части
## отваливаются сами, остальное стоит на месте и крошится дальше.

func _wall_carve_ratio(tool: String, mat: int, p_tool: float) -> float:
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
	elif tool == "crowbar":
		if mat == VoxelMaterials.Mat.WOOD or mat == VoxelMaterials.Mat.WOOD_DARK or mat == VoxelMaterials.Mat.DECK or mat == VoxelMaterials.Mat.FENCE:
			p *= 1.25
		elif mat == VoxelMaterials.Mat.CONCRETE or mat == VoxelMaterials.Mat.STONE or mat == VoxelMaterials.Mat.BRICK_DARK:
			p *= 0.8
	return p / VoxelMaterials.hardness(mat)


func _wall_carve_sel(tool: String, mat: int, p_tool: float, glass_bonus: float = 1.35) -> float:
	if mat == VoxelMaterials.Mat.GLASS:
		return clampf(glass_bonus, 0.2, 1.6)
	return clampf(_wall_carve_ratio(tool, mat, p_tool), 0.3, 1.6)


func _wall_bore_sel(tool: String, mat: int, p_tool: float) -> float:
	return clampf(0.72 + 0.3 * _wall_carve_ratio(tool, mat, p_tool), 0.72, 1.3)


func _mat_of(c: Vector3i) -> int:
	return int((palette[int(cells[c])] as Dictionary)["m"])


## Центр ближайшего к точке вокселя модели (в локальных метрах тела).
func _nearest_cell_center(local_p: Vector3) -> Vector3:
	var best_d := 1.0e18
	var best := Vector3.ZERO
	for ck in cells.keys():
		var cc := cell_local(ck)
		var dd := cc.distance_squared_to(local_p)
		if dd < best_d:
			best_d = dd
			best = cc
	return best


## Сферическая резка — формула carve_impact из VoxelWorld: кандидат попадает в воронку, если
## расстояние <= radius * селективность(твёрдость) * (1 - ragged/2 + ragged * шум), затем бюджет
## энергии списывает toughness * VOL_SCALE за каждый кубик (от центра к краю).
func _carve_wall_sphere(local_p: Vector3, radius: float, tool: String, p_tool: float, budget: float, ragged: float = 0.3, glass_bonus: float = 1.35) -> Dictionary:
	var max_reach: float = radius * 1.6 * (1.0 + 0.5 * ragged) + VS
	var cand: Array = []
	for ck in cells.keys():
		var c: Vector3i = ck
		var d: float = cell_local(c).distance_to(local_p)
		if d > max_reach:
			continue
		var vmat: int = _mat_of(c)
		var r_eff: float = radius * _wall_carve_sel(tool, vmat, p_tool, glass_bonus)
		if d <= r_eff * (1.0 - ragged * 0.5 + ragged * _vh(c.x, c.y, c.z, 17)):
			cand.append([d / maxf(r_eff, 0.0001), c, vmat])
	cand.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var removed: Dictionary = {}
	var limit_budget: bool = budget < 1.0e20
	var left: float = budget
	for e in cand:
		if limit_budget:
			var cost: float = VoxelMaterials.toughness(int(e[2])) * VOL_SCALE
			if cost > left:
				break
			left -= cost
		var cc: Vector3i = e[1]
		removed[cc] = int(cells[cc])
		cells.erase(cc)
	return removed


## Канал вдоль луча — формула carve_bore из VoxelWorld: цилиндр (радиус * селективность по вязкости),
## кандидаты сортируются по глубине вдоль луча, каждый стоит toughness * VOL_SCALE джоулей.
func _carve_wall_bore(local_start: Vector3, local_d: Vector3, length: float, radius: float, tool: String, p_tool: float, budget: float) -> Dictionary:
	var t0: float = -VS * 1.5
	var t1: float = length + VS * 0.5
	var r_max: float = radius * 1.3 + VS
	var end_l := local_start + local_d * length
	var pad := Vector3(r_max, r_max, r_max)
	var lo_f: Vector3 = Vector3(minf(local_start.x, end_l.x), minf(local_start.y, end_l.y), minf(local_start.z, end_l.z)) - pad
	var hi_f: Vector3 = Vector3(maxf(local_start.x, end_l.x), maxf(local_start.y, end_l.y), maxf(local_start.z, end_l.z)) + pad
	var lo := Vector3i(floori(lo_f.x / VS), floori(lo_f.y / VS), floori(lo_f.z / VS))
	var hi := Vector3i(floori(hi_f.x / VS), floori(hi_f.y / VS), floori(hi_f.z / VS))
	var cand: Array = []
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			for z in range(lo.z, hi.z + 1):
				var c := Vector3i(x, y, z)
				if not cells.has(c):
					continue
				var vmat: int = _mat_of(c)
				var r_eff: float = radius * _wall_bore_sel(tool, vmat, p_tool)
				var rel: Vector3 = cell_local(c) - local_start
				var t: float = rel.dot(local_d)
				if t < t0 or t > t1:
					continue
				var perp: float = (rel - local_d * t).length()
				if perp > r_eff:
					continue
				cand.append([t + perp * 0.35, c, vmat])
	cand.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var removed: Dictionary = {}
	var left: float = budget
	for e in cand:
		var cost: float = VoxelMaterials.toughness(int(e[2])) * VOL_SCALE
		if cost > left:
			break
		left -= cost
		var cc: Vector3i = e[1]
		removed[cc] = int(cells[cc])
		cells.erase(cc)
	return removed


## Один инструмент по мебели — параметры ровно как в ветке стен player._apply_hit
## (радиус с множителем уровня, смещение от поверхности, сила и энергия из таблиц VoxelWorld).
func _carve_tool_at(ip: Vector3, ld: Vector3, ln: Vector3, tool: String, p_mult: float, e_mult: float) -> Dictionary:
	match tool:
		"hammer":
			return _carve_wall_sphere(ip - ln * 0.16, 0.42 * p_mult, tool, float(VoxelWorld.TOOL_POWER.get("hammer", 2.6)) * p_mult, float(VoxelWorld.TOOL_ENERGY.get("hammer", 330.0)) * e_mult, 0.28)
		"mallet":
			return _carve_wall_sphere(ip - ln * 0.12, MALLET_RADIUS * p_mult, tool, float(VoxelWorld.TOOL_POWER.get("mallet", 2.1)) * p_mult, float(VoxelWorld.TOOL_ENERGY.get("mallet", 110.0)) * e_mult, 0.3)
		"jack":
			return _carve_wall_sphere(ip - ln * 0.2, JACK_RADIUS * p_mult, tool, float(VoxelWorld.TOOL_POWER.get("jack", 3.3)) * p_mult, float(VoxelWorld.TOOL_ENERGY.get("jack", 900.0)) * e_mult, 0.2)
		"drill":
			return _carve_wall_bore(ip - ld * 0.04, ld, 0.5, 0.2 * p_mult, tool, float(VoxelWorld.TOOL_POWER.get("drill", 2.5)) * p_mult, float(VoxelWorld.BORE_ENERGY.get("drill", 14.0)) * e_mult)
		"pistol":
			return _carve_wall_bore(ip - ld * 0.03, ld, PISTOL_REACH, 0.16 * p_mult, tool, float(VoxelWorld.TOOL_POWER.get("pistol", 2.5)) * p_mult, float(VoxelWorld.BORE_ENERGY.get("pistol", 40.0)) * e_mult)
		"laser":
			return _carve_wall_bore(ip - ld * 0.02, ld, 0.6, 0.18 * p_mult, tool, float(VoxelWorld.TOOL_POWER.get("laser", 2.5)) * p_mult, float(VoxelWorld.BORE_ENERGY.get("laser", 12.0)) * e_mult)
		"chainsaw":
			return _carve_wall_bore(ip - ld * 0.06, ld, 0.45, CHAINSAW_RADIUS * p_mult, tool, float(VoxelWorld.TOOL_POWER.get("chainsaw", 2.5)) * p_mult, float(VoxelWorld.BORE_ENERGY.get("chainsaw", 14.0)) * e_mult)
		"thermite":
			return _carve_wall_bore(ip - ld * 0.03, ld, 0.35, THERMITE_RADIUS * p_mult, tool, float(VoxelWorld.TOOL_POWER.get("thermite", 2.5)) * p_mult, float(VoxelWorld.BORE_ENERGY.get("thermite", 55.0)) * e_mult)
		"crowbar":
			return _carve_wall_sphere(ip - ln * 0.12, 0.3 * p_mult, tool, float(VoxelWorld.TOOL_POWER.get("crowbar", 2.2)) * p_mult, float(VoxelWorld.TOOL_ENERGY.get("crowbar", 150.0)) * e_mult, 0.26)
		"ak":
			return _carve_wall_bore(ip - ld * 0.03, ld, 0.7, 0.13 * p_mult, tool, float(VoxelWorld.TOOL_POWER.get("ak", 2.5)) * p_mult, float(VoxelWorld.BORE_ENERGY.get("ak", 26.0)) * e_mult)
	return _carve_wall_sphere(ip, 0.42, tool, 2.5, 330.0, 0.3)


## Удар инструментом игрока по мебели (вызывается из player._apply_hit). Возвращает число выбитых кубиков.
func take_tool_hit(point: Vector3, normal: Vector3, fwd: Vector3, tool: String, p_mult: float = 1.0, e_mult: float = 1.0) -> int:
	if broken or _explosion_queued or cells.is_empty():
		return 0
	var inv := global_transform.affine_inverse()
	var ip: Vector3 = inv * point
	var ld: Vector3 = (global_transform.basis.inverse() * fwd).normalized()
	var ln: Vector3 = (global_transform.basis.inverse() * normal).normalized()
	var removed: Dictionary = _carve_tool_at(ip, ld, ln, tool, p_mult, e_mult)
	if removed.is_empty():
		# Точка касания могла прийтись на пустоту внутри габарита (между ножками, за экраном) —
		# привязываем воронку/канал к ближайшему реальному вокселю.
		var nc := _nearest_cell_center(ip)
		if not cells.is_empty():
			removed = _carve_tool_at(nc, ld, ln, tool, p_mult, e_mult)
	if removed.is_empty():
		return 0
	var carve_origin: Vector3 = ip
	if tool == "drill" or tool == "pistol" or tool == "laser" or tool == "chainsaw" or tool == "thermite" or tool == "ak":
		carve_origin = ip - ld * 0.04
	_finalize_hit(removed, fwd, tool, carve_origin)
	return removed.size()


## Взрыв: воксели мебели в радиусе воронки взрываются ровно как стены (VoxelWorld.explode -> break_sphere:
## radius*0.7, сила 2.5, ragged 0.35, без предела энергии). Импульса телу нет — только воронка и кубики.
func explode_hit(world_pos: Vector3, radius: float, _power: float = 6.0, tool: String = "explosion", dir: Vector3 = Vector3.UP, _falloff: float = 1.0) -> void:
	if broken or _explosion_queued or cells.is_empty():
		return
	var lp: Vector3 = global_transform.affine_inverse() * world_pos
	var removed: Dictionary = _carve_wall_sphere(lp, radius * 0.7, tool, VoxelWorld.LEGACY_POWER, 1.0e30, 0.35, 1.35)
	if removed.is_empty():
		return
	var d: Vector3 = dir.normalized() if dir.length() > 0.01 else Vector3.UP
	_finalize_hit(removed, d, tool, lp, 2.2)


## Совместимая обёртка take_hit(point, dir, damage, tool, impulse) для тестов и старого кода:
## параметры инструмента — как у стены с инструментом 1 уровня, импульс игнорируется.
func take_hit(point: Vector3, dir: Vector3, damage: float, tool: String = "hammer", _impulse: float = 0.0) -> void:
	if broken or _explosion_queued or cells.is_empty():
		return
	if tool == "explosion" or tool == "c4" or tool == "rpg" or tool == "barrel" or tool == "blast":
		explode_hit(point, maxf(1.2, 2.0 * clampf(damage / 60.0, 0.6, 2.4)), damage / 60.0, tool, dir, 1.0)
		return
	var d: Vector3 = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	take_tool_hit(point, -d, d, tool, 1.0, 1.0)


func _components() -> Array:
	var visited := {}
	var comps: Array = []
	for ck in cells.keys():
		var start: Vector3i = ck
		if visited.has(start):
			continue
		visited[start] = true
		var comp: Array = [start]
		var qh := 0
		while qh < comp.size():
			var cur: Vector3i = comp[qh]
			qh += 1
			for n in FN:
				var nb: Vector3i = cur + n
				if cells.has(nb) and not visited.has(nb):
					visited[nb] = true
					comp.append(nb)
		comps.append(comp)
	comps.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	return comps


## Итог любого воздействия: выбитые кубики — физическими обломками, отсоединившиеся части падают сами,
## остаток остаётся стоять (без «мгновенного рассыпания всего предмета»); предмет исчезает,
## только когда вокселей почти не осталось или взрывной бак детонирует.
func _finalize_hit(removed: Dictionary, dir_world: Vector3, tool: String, origin_local: Vector3, push_override: float = -1.0) -> void:
	var push: float = push_override
	if push < 0.0:
		match tool:
			"hammer": push = 1.5
			"mallet", "drill", "pistol", "laser", "chainsaw", "thermite", "ak", "crowbar": push = 1.0
			"jack": push = 2.2
			_: push = 1.6
	_chunk_origin_local = origin_local
	_spawn_cells_as_chunks(removed, dir_world, push, false)
	if cells.is_empty():
		_chunk_origin_local = Vector3.INF
		_finish_destroy(tool, dir_world, push, false)
		return
	var comps := _components()
	if comps.size() > 1:
		for i in range(1, comps.size()):
			var extra: Array = comps[i]
			var extra_map := {}
			for c in extra:
				var cv: Vector3i = c
				extra_map[cv] = cells[cv]
			_spawn_cells_as_chunks(extra_map, dir_world, push * 0.55, false)
			for c2 in extra:
				cells.erase(c2)
	_chunk_origin_local = Vector3.INF
	var main_size: int = (comps[0] as Array).size()
	var remain := cells.size()
	var removed_total: int = _total_cells - remain
	# Взрывной бак детонирует, когда выбито ≥10% его вокселей (один удар кувалдой выбивает ~половину).
	if explosive and float(removed_total) >= float(_total_cells) * 0.10:
		_finish_destroy(tool, dir_world, push, true)
		return
	if main_size <= 3 or remain <= 3:
		_finish_destroy(tool, dir_world, push, false)
		return
	_rebuild_mesh()
	health = max_health * float(remain) / float(maxi(1, _total_cells))
	if explosive:
		Events.debris_burst.emit(global_position, debris_colors, 3, 2.2)


func _finish_destroy(tool: String, dir_world: Vector3, push: float, boom: bool) -> void:
	if broken:
		return
	broken = true
	collision_layer = 0
	collision_mask = 0
	var remaining_map: Dictionary = cells.duplicate()
	cells.clear()
	for cs in _col_shapes:
		if is_instance_valid(cs):
			cs.queue_free()
	_col_shapes.clear()
	if not remaining_map.is_empty():
		_chunk_origin_local = Vector3.INF
		_spawn_cells_as_chunks(remaining_map, dir_world, maxf(push, 1.4), true)
	if _mi_opaque != null:
		_mi_opaque.mesh = null
	if _mi_glow != null:
		_mi_glow.mesh = null
	if boom:
		_explosion_queued = true
		Events.debris_burst.emit(global_position, debris_colors, 8, 5.0)
		Events.prop_destroyed.emit(kind, tool, global_position)
		Events.explosion_requested.emit(global_position, explosion_radius, 8.5, "barrel")
	else:
		Sfx.play("prop_break", -4.0, 1.0, 0.12, 0.04)
		Events.debris_burst.emit(global_position, debris_colors, 4, 3.2)
		Events.prop_destroyed.emit(kind, tool, global_position)
	queue_free()


## Режет воксели {клетка: палитра} на физические куски-обломки (связные кластеры). Крупный связный
## массив делится на связные же куски не больше max_chunk (обход в ширину), а не на срезы по оси.
func _spawn_cells_as_chunks(cell_map: Dictionary, dir_world: Vector3, push: float, final_break: bool) -> void:
	if cell_map.is_empty():
		return
	_chunk_dir = dir_world
	_chunk_push = push
	var seen := {}
	var max_chunk: int = 70 if final_break else 44
	for ck in cell_map.keys():
		var start: Vector3i = ck
		if seen.has(start):
			continue
		seen[start] = true
		var comp: Array = [start]
		var qh := 0
		while qh < comp.size():
			var cur: Vector3i = comp[qh]
			qh += 1
			for n in FN:
				var nb: Vector3i = cur + n
				if cell_map.has(nb) and not seen.has(nb):
					seen[nb] = true
					comp.append(nb)
		if comp.size() <= max_chunk:
			_spawn_chunk(comp, cell_map)
			continue
		var remaining := {}
		for c3 in comp:
			remaining[c3] = true
		while not remaining.is_empty():
			var seed_c: Vector3i = remaining.keys()[0]
			remaining.erase(seed_c)
			var part: Array = [seed_c]
			var ph := 0
			while ph < part.size() and part.size() < max_chunk:
				var cur2: Vector3i = part[ph]
				ph += 1
				for n2 in FN:
					if part.size() >= max_chunk:
						break
					var nb2: Vector3i = cur2 + n2
					if remaining.has(nb2):
						remaining.erase(nb2)
						part.append(nb2)
			_spawn_chunk(part, cell_map)


func _spawn_chunk(part: Array, cell_map: Dictionary) -> void:
	if part.is_empty():
		return
	var par := get_parent()
	if par == null or not is_inside_tree():
		return
	var subset := {}
	var csum := Vector3.ZERO
	var mn: Vector3i = part[0]
	var mx: Vector3i = part[0]
	for ck in part:
		var c: Vector3i = ck
		subset[c] = cell_map[c]
		csum += Vector3(c)
		mn.x = mini(mn.x, c.x)
		mn.y = mini(mn.y, c.y)
		mn.z = mini(mn.z, c.z)
		mx.x = maxi(mx.x, c.x)
		mx.y = maxi(mx.y, c.y)
		mx.z = maxi(mx.z, c.z)
	var cnt := subset.size()
	var center_off := csum / float(cnt) + Vector3(0.5, 0.5, 0.5)
	var shift := -center_off * VS
	var ob := MeshBuf.new()
	var gb := MeshBuf.new()
	_build_buffers(subset, shift, ob, gb)
	var rb := RigidBody3D.new()
	rb.name = "PropDebris"
	rb.mass = clampf(float(cnt) * 0.022, 0.12, 3.2)
	rb.collision_layer = 2
	rb.collision_mask = 11
	var pm := PhysicsMaterial.new()
	pm.friction = 0.8
	pm.bounce = 0.05
	rb.physics_material_override = pm
	rb.angular_damp = 0.35
	rb.linear_damp = 0.05
	var mi := MeshInstance3D.new()
	mi.name = "VoxOpaque"
	mi.mesh = ob.make_mesh()
	mi.material_override = _opaque_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	rb.add_child(mi)
	if gb.verts.size() > 0:
		var gi := MeshInstance3D.new()
		gi.name = "VoxGlow"
		gi.mesh = gb.make_mesh()
		gi.material_override = _glow_material()
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rb.add_child(gi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(mx.x - mn.x + 1, mx.y - mn.y + 1, mx.z - mn.z + 1) * VS
	cs.shape = shape
	cs.position = ((Vector3(mn) + Vector3(mx) + Vector3(1, 1, 1)) * 0.5 - center_off) * VS
	rb.add_child(cs)
	var local_center := center_off * VS + _origin
	par.add_child(rb)
	# Обломки не толкают собственный предмет (иначе выбитая воронка сдвигала бы мебель, как отдачей).
	if rb is PhysicsBody3D and self is PhysicsBody3D:
		rb.add_collision_exception_with(self)
	rb.global_transform = Transform3D(global_transform.basis, global_transform * local_center)
	# Направление разлёта: радиально из центра воронки и чуть вверх (или вдоль удара).
	var dir_b: Vector3 = global_transform.basis * _chunk_dir
	if _chunk_origin_local.x < 1.0e20:
		var radial: Vector3 = local_center - _chunk_origin_local
		if radial.length() > 0.001:
			radial = radial.normalized()
			radial.y = maxf(radial.y, 0.0) + 0.35
			dir_b = global_transform.basis * radial.normalized()
	var rv := dir_b * _chunk_push * randf_range(0.55, 1.0)
	rb.linear_velocity = linear_velocity * 0.5 + rv + Vector3(randf_range(-0.2, 0.2), randf_range(0.15, 0.55), randf_range(-0.2, 0.2))
	rb.angular_velocity = Vector3(randf_range(-3.0, 3.0), randf_range(-3.0, 3.0), randf_range(-3.0, 3.0))
	if par.has_method("track_fx_body"):
		par.track_fx_body(rb, 16.0)
	else:
		get_tree().create_timer(16.0).timeout.connect(func() -> void:
			if is_instance_valid(rb):
				rb.queue_free())


# ====================================================================== ПАДЕНИЕ С ВЫСОТЫ

## Физический интегратор: следим за вертикальной скоростью и ловим приземление после падения
## (резкий скачок скорости вверх при контакте). Небольшая высота — почти незаметно, с 8+ м — четверть.
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if broken or cells.is_empty() or _explosion_queued:
		return
	var pos: Vector3 = state.transform.origin
	var v: Vector3 = state.linear_velocity
	if not is_finite(pos.y) or not is_finite(v.y):
		return
	if _peak_y < -1.0e8:
		_peak_y = pos.y
	else:
		_peak_y = maxf(_peak_y, pos.y)
	var dv_up: float = v.y - _prev_vel.y
	if not _fall_pending and _prev_vel.y < -2.5 and dv_up > 2.0 and (_peak_y - pos.y) > 0.4:
		var fall_h: float = _peak_y - pos.y
		if fall_h >= 0.45:
			_fall_pending = true
			var down_local := Vector3.DOWN
			if state.get_contact_count() > 0:
				var n_loc: Vector3 = state.get_contact_local_normal(0)
				if n_loc.length() > 0.05:
					down_local = (-n_loc).normalized()
			call_deferred("_apply_fall_damage", fall_h, down_local)
	_prev_vel = v


## Удар предмета о поверхность после падения: край, которым он упал (нижние воксели в локальных осях),
## рассыпается физическими кубиками. Доля зависит от высоты: 0.45 м — почти ничего, 8+ м — ~25%.
func _apply_fall_damage(fall_h: float, down_local: Vector3) -> void:
	_fall_pending = false
	if broken or cells.is_empty() or _explosion_queued:
		return
	var frac: float = 0.25 * smoothstep(0.35, 8.0, fall_h)
	var total := cells.size()
	var want: int = int(round(float(total) * frac))
	if want <= 0:
		return
	# Взрывной бак, упавший с высоты, детонирует.
	if explosive and frac >= 0.12:
		_finish_destroy("fall", -down_local, 2.5, true)
		return
	# Считаем «низину» по направлению к земле: край с максимальной проекцией + шум для рваного края.
	var scored: Array = []
	for ck in cells.keys():
		var c: Vector3i = ck
		var sc: float = cell_local(c).dot(down_local) + (_vh(c.x, c.y, c.z, 23) - 0.5) * 0.07
		scored.append([sc, c])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var removed := {}
	for i in mini(want, scored.size()):
		var c2: Vector3i = scored[i][1]
		if cells.has(c2):
			removed[c2] = cells[c2]
			cells.erase(c2)
	if removed.is_empty():
		return
	# Отломленный край разлетается кубиками-обломками вверх и в стороны от удара.
	_chunk_origin_local = Vector3.INF
	_spawn_cells_as_chunks(removed, -down_local, 1.8, false)
	if cells.is_empty():
		_finish_destroy("fall", -down_local, 2.2, false)
		return
	# Отсоединившиеся части падают сами (отдельные куски-обломки).
	var comps := _components()
	if comps.size() > 1:
		for i in range(1, comps.size()):
			var extra: Array = comps[i]
			var extra_map := {}
			for c in extra:
				var cv: Vector3i = c
				extra_map[cv] = cells[cv]
			_spawn_cells_as_chunks(extra_map, -down_local, 1.5, false)
			for c2 in extra:
				cells.erase(c2)
	var main_size: int = (comps[0] as Array).size()
	var remain := cells.size()
	# При падении предмет не исчезает от того, что отломилась четверть: он остаётся, пока воксели не кончатся.
	if main_size <= 3 or remain <= 3:
		_finish_destroy("fall", -down_local, 2.2, false)
		return
	_rebuild_mesh()
	health = max_health * float(remain) / float(maxi(1, _total_cells))
	Events.debris_burst.emit(global_position, debris_colors, 3, 2.4)


# ====================================================================== ФАБРИКИ МОДЕЛЕЙ (полностью новые, воксельные)

static func _wood_tones(p: DestructibleProp, color: Color) -> Dictionary:
	var wood := p.pal(color, VoxelMaterials.Mat.WOOD)
	var wood_l := p.pal(color.lightened(0.14), VoxelMaterials.Mat.WOOD)
	var wood_d := p.pal(color.darkened(0.28), VoxelMaterials.Mat.WOOD_DARK)
	return {"w": wood, "l": wood_l, "d": wood_d}


static func _oak() -> Color:
	return Color(0.56, 0.42, 0.28)


static func make_table(w: float = 1.7, d: float = 0.9, color: Color = C_WOOD, runner: Color = C_PINK) -> DestructibleProp:
	var nx := maxi(12, int(round(w / VS)))
	var nz := maxi(8, int(round(d / VS)))
	var ny := 16
	var p := _blank("table", "Стол", nx, ny, nz)
	var wt := _wood_tones(p, color)
	var pw: int = wt["w"]
	var wl: int = wt["l"]
	var wd: int = wt["d"]
	var run_c := p.pal(runner, VoxelMaterials.Mat.FABRIC_BLUE)
	var run_l := p.pal(runner.lightened(0.18), VoxelMaterials.Mat.FABRIC_CREAM)
	# Столешница 3 вокселя толщиной, со скруглёнными углами и рисунком досок.
	_fill(p, 0, 13, 0, nx - 1, 15, nz - 1, pw)
	for x in nx:
		for z in nz:
			var corner := (x == 0 or x == nx - 1) and (z == 0 or z == nz - 1)
			if corner:
				_clear(p, x, 15, z, x, 15, z)
				if (x == 0 and z == 0) or (x == nx - 1 and z == nz - 1):
					_clear(p, x, 14, z, x, 14, z)
			elif posmod(z, 5) == 0 and x > 0 and x < nx - 1:
				_vs(p, x, 15, z, wd)
			elif posmod(x, 6) == 2:
				_vs(p, x, 15, z, wl)
	# Юбка-царга под столешницей.
	_fill(p, 1, 11, 1, nx - 2, 12, nz - 2, wd)
	_clear(p, 2, 11, 2, nx - 3, 12, nz - 3)
	# Дорожка-раннер поверх столешницы (ткань с каймой).
	var cx := nx / 2
	var half := clampi(nx / 7, 2, 4)
	for x in range(cx - half, cx + half + 1):
		for z in range(1, nz - 1):
			if x >= 1 and x <= nx - 2:
				var edge := x == cx - half or x == cx + half
				_vs(p, x, 15, z, run_l if edge else run_c)
	# Ножки 2×2 вокселя с фигурной пяткой и проножками.
	for sx in [1, nx - 3]:
		for sz in [1, nz - 3]:
			_fill(p, sx, 0, sz, sx + 1, 10, sz + 1, wd)
			_vs(p, sx, 9, sz, pw)
			_vs(p, sx + 1, 9, sz + 1, pw)
			_fill(p, sx, 2, sz, sx + 1, 3, sz + 1, wl)
	_fill(p, 2, 4, 1, nx - 3, 4, 1, wd)
	_fill(p, 2, 4, nz - 2, nx - 3, 4, nz - 2, wd)
	_fill(p, 1, 4, 2, 1, 4, nz - 3, wd)
	_fill(p, nx - 2, 4, 2, nx - 2, 4, nz - 3, wd)
	_fill(p, 2, 9, 1, nx - 3, 9, 1, pw)
	_fill(p, 2, 9, nz - 2, nx - 3, 9, nz - 2, pw)
	_done(p, 9.0, [color, C_WOOD_DARK, runner])
	return p


static func make_chair(color: Color = C_BLUE, frame: Color = C_WOOD) -> DestructibleProp:
	var p := _blank("chair", "Стул", 11, 18, 11)
	var fab := p.pal(color, VoxelMaterials.Mat.FABRIC_BLUE)
	var fab_l := p.pal(color.lightened(0.16), VoxelMaterials.Mat.FABRIC_CREAM)
	var fab_d := p.pal(color.darkened(0.22), VoxelMaterials.Mat.FABRIC_BLUE)
	var wt := _wood_tones(p, frame)
	var w: int = wt["w"]
	var wd: int = wt["d"]
	# Задние стойки-ножки (z=1) от пола до верха спинки, передние ножки (z=8).
	for sx in [1, 9]:
		_fill(p, sx, 0, 1, sx, 16, 1, w)
		_fill(p, sx, 0, 8, sx, 7, 8, wd)
		_fill(p, sx, 8, 8, sx, 8, 8, w)
		_fill(p, sx, 4, 2, sx, 4, 7, wd)
	# Царга сиденья и мягкая подушка с округлым передом.
	_fill(p, 1, 7, 2, 9, 7, 8, wd)
	_fill(p, 1, 8, 2, 9, 9, 8, fab)
	_fill(p, 2, 9, 3, 8, 9, 8, fab)
	_clear(p, 1, 9, 8, 1, 9, 8)
	_clear(p, 9, 9, 8, 9, 9, 8)
	_vs(p, 5, 9, 5, fab_d)
	_vs(p, 3, 9, 4, fab_l)
	_vs(p, 7, 9, 4, fab_l)
	# Мягкая спинка с утяжкой и деревянной верхней перекладиной.
	_fill(p, 2, 10, 1, 8, 15, 2, fab)
	_fill(p, 3, 15, 1, 7, 15, 2, fab_l)
	for y in [11, 13]:
		for x in [3, 5, 7]:
			_vs(p, x, y, 2, fab_d)
	_fill(p, 1, 16, 1, 9, 16, 2, w)
	_fill(p, 2, 16, 2, 8, 16, 2, fab)
	_fill(p, 2, 17, 1, 8, 17, 1, w)
	_done(p, 4.5, [color, frame])
	return p


static func make_sofa(color: Color = C_TEAL, accent: Color = C_YELLOW) -> DestructibleProp:
	var nx := 46
	var ny := 19
	var nz := 19
	var p := _blank("sofa", "Диван", nx, ny, nz)
	var fab := p.pal(color, VoxelMaterials.Mat.FABRIC_BLUE)
	var fab_l := p.pal(color.lightened(0.14), VoxelMaterials.Mat.FABRIC_CREAM)
	var fab_d := p.pal(color.darkened(0.22), VoxelMaterials.Mat.FABRIC_BLUE)
	var seam := p.pal(color.darkened(0.34), VoxelMaterials.Mat.FABRIC_BLUE)
	var acc := p.pal(accent, VoxelMaterials.Mat.FABRIC_CREAM)
	var acc_d := p.pal(accent.darkened(0.14), VoxelMaterials.Mat.FABRIC_CREAM)
	var leg := p.pal(C_WOOD_DARK, VoxelMaterials.Mat.WOOD_DARK)
	# Ножки и основание.
	for lx in [3, nx - 7]:
		for lz in [3, nz - 6]:
			_fill(p, lx, 0, lz, lx + 1, 1, lz + 1, leg)
	_fill(p, 1, 2, 1, nx - 2, 4, nz - 2, fab_d)
	# Два пышных сиденья с округлыми краями.
	for side in 2:
		var x0 := 3 if side == 0 else nx / 2 + 1
		var x1 := nx / 2 - 2 if side == 0 else nx - 4
		_fill(p, x0, 5, 3, x1, 7, nz - 3, fab)
		_fill(p, x0 + 1, 8, 4, x1 - 1, 8, nz - 4, fab_l)
		for z in range(4, nz - 4):
			if posmod(z, 5) == 0:
				_vs(p, (x0 + x1) / 2, 8, z, seam)
	# Спинка: внешняя оболочка + две мягкие подушки.
	_fill(p, 1, 5, 1, nx - 2, 14, 2, fab_d)
	_fill(p, 3, 15, 2, nx - 4, 15, 2, fab_d)
	for side in 2:
		var bx0 := 4 if side == 0 else nx / 2 + 1
		var bx1 := nx / 2 - 2 if side == 0 else nx - 5
		_fill(p, bx0, 8, 3, bx1, 14, 4, fab)
		_fill(p, bx0 + 1, 15, 3, bx1 - 1, 15, 4, fab_l)
		for tx in [bx0 + 4, (bx0 + bx1) / 2, bx1 - 4]:
			_vs(p, tx, 11, 4, fab_d)
			_vs(p, tx, 13, 4, seam)
	# Подлокотники-валики.
	for sx in [0, nx - 3]:
		_fill(p, sx, 4, 1, sx + 2, 8, nz - 2, fab)
		_fill(p, sx, 9, 3, sx + 2, 9, nz - 4, fab)
		_fill(p, sx + 1, 10, 5, sx + 1, 10, nz - 6, fab_l)
	# Декоративные подушки-думки.
	for k in 2:
		var px := 6 if k == 0 else nx - 12
		var pz := 7
		var pc := acc if k == 0 else acc_d
		_fill(p, px, 8, pz, px + 5, 11, pz + 2, pc)
		_fill(p, px + 1, 12, pz, px + 4, 12, pz + 2, pc)
		_fill(p, px + 2, 13, pz, px + 3, 13, pz + 1, pc)
		_clear(p, px, 8, pz, px, 8, pz)
		_clear(p, px + 5, 8, pz, px + 5, 8, pz)
	_done(p, 22.0, [color, accent, C_WOOD_DARK])
	return p


static func make_bed(blanket: Color = C_BLUE, frame: Color = C_WOOD_DARK) -> DestructibleProp:
	var nx := 33
	var ny := 16
	var nz := 44
	var p := _blank("bed", "Кровать", nx, ny, nz)
	var wt := _wood_tones(p, frame)
	var w: int = wt["w"]
	var wl: int = wt["l"]
	var wd: int = wt["d"]
	var sheet := p.pal(C_CREAM, VoxelMaterials.Mat.FABRIC_CREAM)
	var sheet_l := p.pal(C_WHITE, VoxelMaterials.Mat.FABRIC_CREAM)
	var blanket_c := p.pal(blanket, VoxelMaterials.Mat.FABRIC_BLUE)
	var blanket_l := p.pal(blanket.lightened(0.18), VoxelMaterials.Mat.FABRIC_CREAM)
	var blanket_d := p.pal(blanket.darkened(0.18), VoxelMaterials.Mat.FABRIC_BLUE)
	# Каркас: боковые царги, изголовье с аркой, изножье.
	_fill(p, 0, 2, 0, 0, 4, nz - 2, w)
	_fill(p, nx - 1, 2, 0, nx - 1, 4, nz - 2, w)
	_fill(p, 0, 2, nz - 2, nx - 1, 5, nz - 1, w)
	for x in range(0, nx, 3):
		_vs(p, x, 5, nz - 1, wl)
	_fill(p, 0, 0, 0, nx - 1, 3, 1, wd)
	for y in range(4, 13):
		var inset := 0
		if y >= 10:
			inset = (y - 9) * 2
		if inset * 2 < nx:
			_fill(p, inset, y, 0, nx - 1 - inset, y, 1, w if y < 12 else wl)
	for sx in [0, nx - 2]:
		_fill(p, sx, 0, 0, sx + 1, 3, 2, wd)
	# Матрас.
	_fill(p, 2, 4, 3, nx - 3, 7, nz - 3, sheet)
	_fill(p, 3, 8, 4, nx - 4, 8, nz - 4, sheet)
	# Одеяло с подгибом, стёжкой и свисающими краями.
	_fill(p, 1, 5, 14, nx - 2, 8, nz - 3, blanket_c)
	_fill(p, 2, 9, 15, nx - 3, 9, nz - 4, blanket_c)
	_fill(p, 2, 8, 13, nx - 3, 9, 14, blanket_l)
	for x in range(3, nx - 3):
		for z in range(15, nz - 4):
			if posmod(x + z, 5) == 0:
				_vs(p, x, 9, z, blanket_d)
			elif posmod(x + z, 7) == 1:
				_vs(p, x, 9, z, blanket_l)
	_fill(p, 1, 9, 13, 1, 9, nz - 3, blanket_l)
	_fill(p, 1, 5, nz - 3, 1, 8, nz - 3, blanket_c)
	_fill(p, nx - 2, 5, nz - 3, nx - 2, 8, nz - 3, blanket_c)
	# Две подушки у изголовья.
	for px in [5, 18]:
		_fill(p, px, 9, 4, px + 10, 10, 11, sheet_l)
		_fill(p, px + 1, 11, 5, px + 9, 11, 10, sheet_l)
		_clear(p, px, 10, 4, px, 10, 4)
		_clear(p, px + 10, 10, 4, px + 10, 10, 4)
	_done(p, 24.0, [blanket, C_WHITE, frame])
	return p


static func make_wardrobe(color: Color = C_WOOD_DARK, accent: Color = C_WOOD) -> DestructibleProp:
	var nx := 25
	var ny := 42
	var nz := 13
	var p := _blank("wardrobe", "Шкаф", nx, ny, nz)
	var body := p.pal(color, VoxelMaterials.Mat.WOOD_DARK)
	var body_l := p.pal(color.lightened(0.14), VoxelMaterials.Mat.WOOD)
	var door := p.pal(accent, VoxelMaterials.Mat.WOOD)
	var door_l := p.pal(accent.lightened(0.14), VoxelMaterials.Mat.WOOD)
	var panel := p.pal(accent.darkened(0.2), VoxelMaterials.Mat.WOOD_DARK)
	var metal := p.pal(C_METAL, VoxelMaterials.Mat.ROOF)
	# Корпус, цоколь и карниз.
	_fill(p, 1, 2, 1, nx - 2, 38, nz - 2, body)
	_fill(p, 0, 0, 2, nx - 1, 1, nz - 1, body_l)
	_fill(p, 0, 39, 1, nx - 1, 39, nz - 1, body_l)
	_fill(p, 0, 40, 1, nx - 1, 41, nz - 1, body)
	_clear(p, 0, 41, 1, 0, 41, 1)
	_clear(p, nx - 1, 41, 1, nx - 1, 41, 1)
	# Две створки с филёнками.
	for side in 2:
		var x0 := 2 if side == 0 else nx / 2 + 1
		var x1 := nx / 2 - 2 if side == 0 else nx - 3
		_fill(p, x0, 3, nz - 1, x1, 37, nz - 1, door)
		var ix0 := x0 + 2
		var ix1 := x1 - 2
		_fill(p, ix0, 7, nz - 1, ix1, 21, nz - 1, door_l)
		_fill(p, ix0, 24, nz - 1, ix1, 34, nz - 1, door_l)
		_fill(p, ix0, 7, nz - 1, ix1, 7, nz - 1, panel)
		_fill(p, ix0, 21, nz - 1, ix1, 21, nz - 1, panel)
		_fill(p, ix0, 24, nz - 1, ix1, 24, nz - 1, panel)
		_fill(p, ix0, 34, nz - 1, ix1, 34, nz - 1, panel)
		_fill(p, ix0, 7, nz - 1, ix0, 21, nz - 1, panel)
		_fill(p, ix1, 7, nz - 1, ix1, 21, nz - 1, panel)
		_fill(p, ix0, 24, nz - 1, ix0, 34, nz - 1, panel)
		_fill(p, ix1, 24, nz - 1, ix1, 34, nz - 1, panel)
		var hx := x1 - 1 if side == 0 else x0 + 1
		_fill(p, hx, 17, nz - 1, hx, 22, nz - 1, metal)
		_fill(p, hx, 17, nz - 2, hx, 17, nz - 2, metal)
		_fill(p, hx, 22, nz - 2, hx, 22, nz - 2, metal)
	# Нижние ящики.
	for side in 2:
		var dx0 := 3 if side == 0 else nx / 2 + 1
		var dx1 := nx / 2 - 3 if side == 0 else nx - 4
		_fill(p, dx0, 3, nz - 1, dx1, 5, nz - 1, door_l)
		_fill(p, (dx0 + dx1) / 2 - 1, 4, nz - 1, (dx0 + dx1) / 2 + 1, 4, nz - 1, metal)
	_done(p, 32.0, [accent, color, C_METAL])
	return p


static func make_shelf(seed: int = 1) -> DestructibleProp:
	var nx := 24
	var ny := 38
	var nz := 8
	var p := _blank("shelf", "Стеллаж с книгами", nx, ny, nz)
	var wt := _wood_tones(p, C_WOOD)
	var w: int = wt["w"]
	var wl: int = wt["l"]
	var wd: int = wt["d"]
	var back := p.pal(C_WOOD_DARK.darkened(0.12), VoxelMaterials.Mat.WOOD_DARK)
	for sx in [0, nx - 2]:
		_fill(p, sx, 0, 0, sx + 1, ny - 2, nz - 1, wd)
		_fill(p, sx, ny - 3, 0, sx + 1, ny - 3, nz - 1, w)
	_fill(p, 0, 0, 0, nx - 1, 1, nz - 1, wd)
	_fill(p, 2, 0, 0, nx - 3, ny - 4, 0, back)
	_fill(p, 0, ny - 2, 0, nx - 1, ny - 1, nz - 1, w)
	_fill(p, 1, ny - 3, nz - 1, nx - 2, ny - 3, nz - 1, wl)
	var shelf_ys := [2, 9, 16, 23, 30]
	for sy in shelf_ys:
		_fill(p, 1, sy, 1, nx - 2, sy, nz - 2, w)
		_fill(p, 1, sy, nz - 1, nx - 2, sy, nz - 1, wl)
	# Книги на четырёх нижних полках.
	var book_cols := [
		[C_PINK, VoxelMaterials.Mat.FABRIC_BLUE], [C_TEAL, VoxelMaterials.Mat.FABRIC_BLUE], [C_YELLOW, VoxelMaterials.Mat.FABRIC_CREAM],
		[C_BLUE, VoxelMaterials.Mat.FABRIC_BLUE], [C_RED, VoxelMaterials.Mat.FABRIC_CREAM], [C_ORANGE, VoxelMaterials.Mat.FABRIC_CREAM],
		[Color(0.55, 0.38, 0.7), VoxelMaterials.Mat.FABRIC_BLUE], [Color(0.75, 0.8, 0.72), VoxelMaterials.Mat.FABRIC_CREAM],
		[Color(0.32, 0.48, 0.36), VoxelMaterials.Mat.FABRIC_BLUE],
	]
	var book_pals: Array = []
	for bc in book_cols:
		book_pals.append(p.pal((bc[0] as Color), int(bc[1])))
	var paper := p.pal(C_CREAM.lightened(0.12), VoxelMaterials.Mat.FABRIC_CREAM)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7919 + 17
	for si in 4:
		var y0: int = int(shelf_ys[si]) + 1
		var max_h: int = int(shelf_ys[si + 1]) - y0
		var cursor := 2
		while cursor < nx - 3:
			if rng.randf() < 0.12:
				cursor += rng.randi_range(1, 2)
				continue
			var bw := 1 if rng.randf() < 0.7 else 2
			if cursor + bw > nx - 2:
				break
			var bh := clampi(rng.randi_range(maxi(2, max_h - 3), max_h), 2, max_h)
			var bp: int = int(book_pals[rng.randi() % book_pals.size()])
			for x in range(cursor, cursor + bw):
				for y in range(y0, y0 + bh):
					_vs(p, x, y, 3, bp)
					_vs(p, x, y, 4, bp)
					_vs(p, x, y, 5, bp)
					if y == y0 + bh - 2 or y == y0 + 1:
						_vs(p, x, y, nz - 2, paper if rng.randf() < 0.35 else bp)
				if y0 + bh < ny:
					_vs(p, x, y0 + bh, 4, paper)
			cursor += bw + (1 if rng.randf() < 0.35 else 0)
	# На верхней полке — глобус на подставке и стопка книг.
	var globe_sea := p.pal(Color(0.24, 0.45, 0.62), VoxelMaterials.Mat.TILE)
	var globe_land := p.pal(Color(0.32, 0.5, 0.32), VoxelMaterials.Mat.TILE)
	var stand := p.pal(C_WOOD_DARK, VoxelMaterials.Mat.ROOF)
	_fill(p, 5, 31, 3, 7, 31, 5, stand)
	_sphere(p, 6.0, 34.0, 4.0, 2.4, 2.6, 2.4, globe_sea)
	_sphere(p, 5.4, 34.6, 4.8, 1.3, 1.4, 1.2, globe_land)
	_sphere(p, 6.8, 33.2, 3.4, 1.1, 1.2, 1.4, globe_land)
	_fill(p, 15, 31, 3, 19, 31, 5, int(book_pals[2]))
	_fill(p, 16, 32, 3, 19, 32, 5, int(book_pals[0]))
	_fill(p, 15, 33, 3, 18, 33, 5, int(book_pals[3]))
	_done(p, 16.0, [C_WOOD, C_WOOD_DARK, C_PINK, C_TEAL, C_YELLOW, C_BLUE])
	return p


static func make_tv() -> DestructibleProp:
	var nx := 30
	var ny := 22
	var nz := 9
	var p := _blank("tv", "Телевизор", nx, ny, nz)
	var wt := _wood_tones(p, C_WOOD_DARK)
	var w: int = wt["w"]
	var wl: int = wt["l"]
	var tv_body := p.pal(C_DARK, VoxelMaterials.Mat.ROOF)
	var tv_edge := p.pal(C_METAL_DARK, VoxelMaterials.Mat.ROOF)
	var metal := p.pal(C_METAL, VoxelMaterials.Mat.ROOF)
	var s_bg := p.pal(Color(0.05, 0.08, 0.14), VoxelMaterials.Mat.GLASS, true)
	var s_blue := p.pal(Color(0.1, 0.25, 0.4), VoxelMaterials.Mat.GLASS, true)
	var s_pink := p.pal(Color(0.9, 0.32, 0.55), VoxelMaterials.Mat.GLASS, true)
	var s_yel := p.pal(Color(0.95, 0.8, 0.35), VoxelMaterials.Mat.GLASS, true)
	var s_cyan := p.pal(Color(0.25, 0.78, 0.82), VoxelMaterials.Mat.GLASS, true)
	var s_white := p.pal(Color(0.92, 0.93, 0.9), VoxelMaterials.Mat.GLASS, true)
	# Тумба: столешница, корпус, два ящика с ручками, ножки.
	_fill(p, 0, 7, 1, nx - 1, 8, nz - 2, w)
	_fill(p, 1, 2, 1, nx - 2, 6, nz - 2, wl)
	_fill(p, 2, 3, nz - 2, 13, 5, nz - 2, w)
	_fill(p, nx - 14, 3, nz - 2, nx - 3, 5, nz - 2, w)
	_fill(p, 6, 4, nz - 1, 9, 4, nz - 1, metal)
	_fill(p, nx - 10, 4, nz - 1, nx - 7, 4, nz - 1, metal)
	for lx in [2, nx - 4]:
		for lz in [2, nz - 4]:
			_fill(p, lx, 0, lz, lx + 1, 1, lz + 1, tv_edge)
	# Подставка ТВ и панель.
	_fill(p, 11, 9, 3, 18, 9, 5, tv_edge)
	_fill(p, 14, 9, 3, 15, 10, 4, metal)
	_fill(p, 4, 11, 3, 25, 21, 4, tv_body)
	_fill(p, 4, 11, 2, 25, 11, 2, tv_edge)
	_fill(p, 4, 21, 2, 25, 21, 2, tv_edge)
	# Экран 20×8 вокселей: «трансляция» — силуэт стримера, донат-полоса, чат и прогресс.
	for sx in 20:
		for sy in 8:
			var sp := s_bg
			if sy > 4 and sx > 2 and sx < 17:
				sp = s_blue
			if sx >= 7 and sx <= 11 and sy >= 2 and sy <= 6:
				sp = s_pink if (sx + sy) % 2 == 0 else s_white
			if sx >= 8 and sx <= 9 and sy == 4:
				sp = s_white
			if sy == 1 and sx >= 2 and sx <= 16:
				sp = s_yel if sx <= 11 else s_blue
			if sy == 6 and sx >= 13 and sx <= 18:
				sp = s_cyan
			if sy == 0 and sx >= 1 and sx <= 18 and sx % 3 != 0:
				sp = s_white if sx % 3 == 1 else s_cyan
			_vs(p, 5 + sx, 12 + sy, 4, sp)
	_vs(p, 24, 20, 4, s_cyan)
	_done(p, 13.0, [C_DARK, C_METAL_DARK, Color(0.16, 0.62, 0.78)])
	return p


static func make_fridge() -> DestructibleProp:
	var nx := 16
	var ny := 38
	var nz := 16
	var p := _blank("fridge", "Холодильник", nx, ny, nz)
	var body := p.pal(C_WHITE, VoxelMaterials.Mat.ROOF)
	var body_l := p.pal(C_WHITE.lightened(0.08), VoxelMaterials.Mat.ROOF)
	var body_d := p.pal(C_WHITE.darkened(0.2), VoxelMaterials.Mat.ROOF)
	var seal := p.pal(C_DARK, VoxelMaterials.Mat.DECK)
	var metal := p.pal(C_METAL, VoxelMaterials.Mat.ROOF)
	var mag_pink := p.pal(C_PINK, VoxelMaterials.Mat.FABRIC_BLUE)
	var mag_yel := p.pal(C_YELLOW, VoxelMaterials.Mat.FABRIC_CREAM)
	var mag_teal := p.pal(C_TEAL, VoxelMaterials.Mat.FABRIC_BLUE)
	var mag_or := p.pal(C_ORANGE, VoxelMaterials.Mat.FABRIC_CREAM)
	var note := p.pal(C_CREAM.lightened(0.1), VoxelMaterials.Mat.FABRIC_CREAM)
	# Скруглённый корпус.
	_fill(p, 0, 1, 1, nx - 1, ny - 2, nz - 3, body)
	for y in range(2, ny - 1):
		_clear(p, 0, y, 1, 0, y, 1)
		_clear(p, nx - 1, y, 1, nx - 1, y, 1)
		_clear(p, 0, y, nz - 3, 0, y, nz - 3)
		_clear(p, nx - 1, y, nz - 3, nx - 1, y, nz - 3)
	_fill(p, 1, ny - 1, 2, nx - 2, ny - 1, nz - 4, body_l)
	_fill(p, 1, 1, 2, nx - 2, 1, nz - 4, body_d)
	for lx in [1, nx - 3]:
		for lz in [2, nz - 4]:
			_fill(p, lx, 0, lz, lx + 1, 0, lz + 1, seal)
	# Двери (морозилка сверху, холодильник снизу) с зазором-уплотнителем.
	_fill(p, 1, 25, nz - 2, nx - 2, ny - 2, nz - 2, body_l)
	_fill(p, 1, 2, nz - 2, nx - 2, 23, nz - 2, body_l)
	_fill(p, 1, 24, nz - 2, nx - 2, 24, nz - 2, seal)
	# Ручки-скобы.
	_fill(p, nx - 4, 27, nz - 1, nx - 4, 34, nz - 1, metal)
	_fill(p, nx - 4, 27, nz - 2, nx - 4, 27, nz - 2, metal)
	_fill(p, nx - 4, 34, nz - 2, nx - 4, 34, nz - 2, metal)
	_fill(p, nx - 4, 6, nz - 1, nx - 4, 20, nz - 1, metal)
	_fill(p, nx - 4, 6, nz - 2, nx - 4, 6, nz - 2, metal)
	_fill(p, nx - 4, 20, nz - 2, nx - 4, 20, nz - 2, metal)
	# Магнитики и записка на дверце.
	_fill(p, 4, 16, nz - 2, 5, 17, nz - 2, mag_pink)
	_fill(p, 8, 18, nz - 2, 8, 19, nz - 2, mag_yel)
	_fill(p, 3, 11, nz - 2, 7, 14, nz - 2, note)
	_fill(p, 9, 15, nz - 2, 10, 15, nz - 2, mag_teal)
	_fill(p, 11, 10, nz - 2, 12, 11, nz - 2, mag_or)
	_fill(p, 6, 8, nz - 2, 6, 9, nz - 2, mag_yel)
	for x in range(3, nx - 3, 2):
		_fill(p, x, 3, nz - 2, x, 4, nz - 2, body_d)
	_done(p, 40.0, [C_WHITE, C_METAL_DARK, C_PINK, C_YELLOW])
	return p


static func make_counter(counter_kind: String = "counter", accent: Color = C_TEAL) -> DestructibleProp:
	var nm := "Кухонная тумба"
	if counter_kind == "sink":
		nm = "Тумба с раковиной"
	elif counter_kind == "stove":
		nm = "Плита с тумбой"
	var nx := 40
	var ny := 22 if counter_kind == "sink" else 19
	var nz := 13
	var p := _blank("counter", nm, nx, ny, nz)
	var cab := p.pal(accent, VoxelMaterials.Mat.WOOD)
	var cab_l := p.pal(accent.lightened(0.12), VoxelMaterials.Mat.WOOD)
	var cab_d := p.pal(accent.darkened(0.24), VoxelMaterials.Mat.WOOD_DARK)
	var plinth := p.pal(C_DARK, VoxelMaterials.Mat.DECK)
	var top := p.pal(Color(0.17, 0.19, 0.22), VoxelMaterials.Mat.CONCRETE)
	var top_l := p.pal(Color(0.24, 0.26, 0.3), VoxelMaterials.Mat.CONCRETE)
	var metal := p.pal(C_METAL, VoxelMaterials.Mat.ROOF)
	var metal_d := p.pal(C_METAL_DARK, VoxelMaterials.Mat.ROOF)
	var dark := p.pal(C_DARK, VoxelMaterials.Mat.ROOF)
	# Корпус, цоколь, столешница.
	_fill(p, 1, 2, 1, nx - 2, 15, nz - 2, cab)
	_fill(p, 2, 0, 2, nx - 3, 1, nz - 3, plinth)
	_fill(p, 0, 16, 0, nx - 1, 17, nz - 1, top)
	for x in range(0, nx, 2):
		for z in range(nz):
			if _vh(x, 17, z, 41) > 0.78:
				_vs(p, x, 17, z, top_l)
	# Фасады: 4 створки с филёнками и ручками, сверху ряд ящиков.
	var door_w := (nx - 4) / 4
	for i in 4:
		var x0 := 2 + i * door_w
		var x1 := x0 + door_w - 2
		_fill(p, x0, 3, nz - 1, x1, 8, nz - 1, cab_l)
		_fill(p, x0 + 1, 4, nz - 1, x1 - 1, 7, nz - 1, cab)
		_fill(p, x0, 10, nz - 1, x1, 14, nz - 1, cab_l)
		var hx := x1 if i % 2 == 0 else x0
		_fill(p, hx, 11, nz - 1, hx, 13, nz - 1, metal)
		_fill(p, x0 + 1, 5, nz - 1, x1 - 2, 5, nz - 1, cab_d)
	_fill(p, 0, 17, nz - 1, nx - 1, 17, nz - 1, top_l)
	if counter_kind == "sink":
		# Раковина: чаша в столешнице, слив, смеситель с изливом, вентили.
		_clear(p, 21, 17, 3, 32, 17, 9)
		_fill(p, 21, 16, 3, 32, 16, 9, metal_d)
		_fill(p, 23, 16, 4, 30, 16, 8, metal)
		_fill(p, 26, 16, 6, 27, 16, 6, dark)
		for z in [3, 9]:
			_fill(p, 21, 16, z, 32, 16, z, metal_d)
		for z in range(3, 10):
			_vs(p, 21, 17, z, metal_d)
			_vs(p, 32, 17, z, metal_d)
		_fill(p, 26, 17, 1, 27, 20, 1, metal)
		_fill(p, 26, 20, 2, 27, 20, 6, metal)
		_fill(p, 26, 19, 6, 27, 19, 6, metal)
		_vs(p, 22, 18, 1, metal)
		_vs(p, 23, 18, 1, metal_d)
		_vs(p, 30, 18, 1, metal)
		_vs(p, 31, 18, 1, metal_d)
		var soap := p.pal(C_YELLOW.lightened(0.15), VoxelMaterials.Mat.FABRIC_CREAM)
		_fill(p, 11, 18, 3, 12, 18, 4, soap)
	elif counter_kind == "stove":
		# Варочная панель: тёмное стекло, 4 конфорки с раскалёнными кольцами, ручки на передней панели.
		_fill(p, 2, 17, 2, 19, 17, 10, dark)
		var glow_r := p.pal(Color(0.95, 0.32, 0.16), VoxelMaterials.Mat.GLASS, true)
		var glow_o := p.pal(Color(0.95, 0.55, 0.2), VoxelMaterials.Mat.GLASS, true)
		for cc in [[6.0, 4.0, glow_r], [6.0, 8.0, glow_o], [15.0, 4.0, glow_o], [15.0, 8.0, glow_r]]:
			var bx: float = float(cc[0])
			var bz: float = float(cc[1])
			for x in range(int(bx) - 3, int(bx) + 4):
				for z in range(int(bz) - 3, int(bz) + 4):
					var dd := Vector2(float(x) - bx, float(z) - bz).length()
					if dd <= 1.3:
						_vs(p, x, 17, z, int(cc[2]))
					elif dd <= 2.7:
						_vs(p, x, 17, z, metal_d)
		for kx in [4, 8, 12, 16]:
			_fill(p, kx, 13, nz - 1, kx + 1, 14, nz - 1, metal)
			_vs(p, kx, 14, nz - 1, dark)
	_done(p, 34.0, [accent, C_METAL_DARK, C_METAL, C_DARK])
	return p


static func make_washer() -> DestructibleProp:
	var nx := 14
	var ny := 18
	var nz := 14
	var p := _blank("washer", "Стиральная машина", nx, ny, nz)
	var body := p.pal(C_WHITE, VoxelMaterials.Mat.ROOF)
	var body_d := p.pal(C_WHITE.darkened(0.2), VoxelMaterials.Mat.ROOF)
	var panel := p.pal(C_METAL_DARK, VoxelMaterials.Mat.ROOF)
	var metal := p.pal(C_METAL, VoxelMaterials.Mat.ROOF)
	var rim := p.pal(Color(0.38, 0.41, 0.45), VoxelMaterials.Mat.ROOF)
	var glass_d := p.pal(Color(0.05, 0.1, 0.17), VoxelMaterials.Mat.GLASS, true)
	var glass_b := p.pal(Color(0.16, 0.36, 0.55), VoxelMaterials.Mat.GLASS, true)
	var glow_c := p.pal(Color(0.25, 0.85, 0.95), VoxelMaterials.Mat.GLASS, true)
	var glow_g := p.pal(Color(0.35, 0.95, 0.6), VoxelMaterials.Mat.GLASS, true)
	# Скруглённый корпус.
	_fill(p, 0, 1, 1, nx - 1, ny - 1, nz - 2, body)
	for y in range(2, ny - 1):
		_clear(p, 0, y, 1, 0, y, 1)
		_clear(p, nx - 1, y, 1, nx - 1, y, 1)
		_clear(p, 0, y, nz - 2, 0, y, nz - 2)
		_clear(p, nx - 1, y, nz - 2, nx - 1, y, nz - 2)
	_fill(p, 1, ny - 1, 2, nx - 2, ny - 1, nz - 3, body)
	_fill(p, 1, 1, 2, nx - 2, 1, nz - 3, body_d)
	for lx in [1, nx - 3]:
		for lz in [2, nz - 4]:
			_fill(p, lx, 0, lz, lx + 1, 0, lz + 1, panel)
	# Панель управления: экран, программатор, индикаторы.
	_fill(p, 1, 14, nz - 2, nx - 2, 16, nz - 2, panel)
	_fill(p, 8, 15, nz - 2, 11, 15, nz - 2, glow_c)
	_vs(p, 9, 15, nz - 2, glass_d)
	_fill(p, 2, 15, nz - 2, 4, 15, nz - 2, metal)
	_vs(p, 3, 15, nz - 2, panel)
	_vs(p, 5, 14, nz - 2, glow_g)
	_vs(p, 2, 14, nz - 2, glow_g)
	_vs(p, 11, 14, nz - 2, metal)
	# Люк-барабан: металлическое кольцо, стекло с бликом и светящимся барабаном.
	var cx := 6.5
	var cy := 7.5
	for x in nx:
		for y in range(2, 14):
			var d := Vector2(float(x) - cx, float(y) - cy).length()
			if d > 4.9:
				continue
			if d > 3.7:
				_vs(p, x, y, nz - 2, rim)
			elif d > 3.2:
				_vs(p, x, y, nz - 2, metal)
			else:
				var sp := glass_d
				if d > 1.9 and (float(x) - cx) + (float(y) - cy) < -1.2:
					sp = glass_b
				if absf(float(x) - cx) < 0.8 and absf(float(y) - cy) < 0.9:
					sp = glow_c
				if d < 1.1:
					sp = glass_b
				_vs(p, x, y, nz - 2, sp)
	_fill(p, 11, 8, nz - 1, 11, 8, nz - 1, metal)
	_done(p, 32.0, [C_WHITE, C_DARK, Color(0.3, 0.7, 0.85)])
	return p


static func make_crate(size: float = 0.72, seed: int = 0) -> DestructibleProp:
	var n := maxi(10, int(round(size / VS)))
	var p := _blank("crate", "Деревянный ящик", n, n, n)
	var wt := _wood_tones(p, C_WOOD)
	var w: int = wt["w"]
	var wl: int = wt["l"]
	var wd: int = wt["d"]
	var wd2 := p.pal(C_WOOD_DARK.darkened(0.15), VoxelMaterials.Mat.WOOD_DARK)
	var nail := p.pal(C_METAL, VoxelMaterials.Mat.ROOF)
	# Внутренний массив (сплошной, чтобы при разрушении открывалось дерево).
	_fill(p, 1, 1, 1, n - 2, n - 2, n - 2, wd)
	var dir_sign := 1 if seed % 2 == 0 else -1
	for axis in 3:
		for side in 2:
			for a in n:
				for b in n:
					var border := a == 0 or b == 0 or a == n - 1 or b == n - 1
					var pi := w
					var diag_off := absi(a - b) if dir_sign > 0 else absi(a - (n - 1 - b))
					if border:
						pi = wd2 if (a + b) % 2 == 0 else wd
					elif diag_off <= 1:
						pi = wl if diag_off == 0 else wd
					elif posmod(b, 3) == 0:
						pi = wd
					elif _vh(a, b, axis * 2 + side, seed + 3) > 0.62:
						pi = wl
					var x := 0
					var y := 0
					var z := 0
					if axis == 0:
						x = 0 if side == 0 else n - 1
						y = a
						z = b
					elif axis == 1:
						y = 0 if side == 0 else n - 1
						x = a
						z = b
					else:
						z = 0 if side == 0 else n - 1
						x = a
						y = b
					_vs(p, x, y, z, pi)
	for sx in [0, n - 1]:
		for sy in [0, n - 1]:
			_vs(p, sx, sy, 0, nail)
			_vs(p, sx, sy, n - 1, nail)
			_vs(p, sx, 0, sy, nail)
			_vs(p, sx, n - 1, sy, nail)
			_vs(p, 0, sx, sy, nail)
			_vs(p, n - 1, sx, sy, nail)
	_done(p, 6.0, [C_WOOD, C_WOOD_DARK, C_WOOD_LIGHT])
	return p


static func make_barrel() -> DestructibleProp:
	var nx := 14
	var ny := 18
	var nz := 14
	var p := _blank("barrel", "Взрывной бак", nx, ny, nz)
	var red := p.pal(C_RED, VoxelMaterials.Mat.ROOF)
	var red_l := p.pal(C_RED.lightened(0.18), VoxelMaterials.Mat.ROOF)
	var red_d := p.pal(C_RED.darkened(0.25), VoxelMaterials.Mat.ROOF)
	var yel := p.pal(C_YELLOW, VoxelMaterials.Mat.ROOF)
	var dark := p.pal(C_DARK, VoxelMaterials.Mat.ROOF)
	var metal := p.pal(C_METAL_DARK, VoxelMaterials.Mat.ROOF)
	var lab := p.pal(C_YELLOW.lightened(0.22), VoxelMaterials.Mat.FABRIC_CREAM)
	var cx := 6.5
	var cz := 6.5
	# Пузатый стальной бак: рёбра жёсткости, жёлтая предупреждающая полоса с косой штриховкой.
	for y in ny:
		var t := float(y) / float(ny - 1)
		var r := 5.6 + 0.75 * sin(t * PI)
		for x in nx:
			for z in nz:
				var d := Vector2(float(x) - cx, float(z) - cz).length()
				if d > r:
					continue
				var pi := red
				var ang := atan2(float(z) - cz, float(x) - cx)
				if d > r - 1.1:
					if y == 4 or y == 5 or y == 12 or y == 13:
						pi = red_d if y % 2 == 0 else metal
					elif y >= 7 and y <= 9:
						pi = yel if posmod(int(floor((ang + PI) / (PI / 7.0))) + y, 2) == 0 else dark
					elif absf(absf(ang) - PI * 0.5) < 0.35:
						pi = red_l
					if _vh(x, y, z, 5) > 0.86:
						pi = red_d
				elif y == 0 or y == ny - 1:
					pi = metal if d > r - 1.4 else red_d
				_vs(p, x, y, z, pi)
	# Крышка с ободком и горловиной.
	_fill(p, 3, 17, 5, 10, 17, 8, metal)
	_fill(p, 4, 17, 6, 9, 17, 7, red_d)
	_fill(p, 8, 17, 4, 9, 17, 5, dark)
	_fill(p, 8, 18, 4, 9, 18, 5, metal)
	# Предупреждающий ромб на боку (поверх обшивки).
	for x in range(4, 10):
		for y in range(5, 12):
			var dd := absf(float(x) - 6.5) + absf(float(y) - 8.0)
			if dd <= 2.6:
				for z in [12, 13]:
					if p.cells.has(Vector3i(x, y, z)):
						_vs(p, x, y, z, dark if dd <= 0.9 else lab)
	_done(p, 15.0, [C_RED, C_YELLOW, C_DARK, C_ORANGE], true, 3.5)
	return p


static func make_bin(color: Color = C_GREEN) -> DestructibleProp:
	var nx := 13
	var ny := 18
	var nz := 13
	var p := _blank("bin", "Мусорный бак", nx, ny, nz)
	var body := p.pal(color, VoxelMaterials.Mat.ROOF)
	var body_l := p.pal(color.lightened(0.18), VoxelMaterials.Mat.ROOF)
	var body_d := p.pal(color.darkened(0.26), VoxelMaterials.Mat.ROOF)
	var metal := p.pal(C_METAL, VoxelMaterials.Mat.ROOF)
	var dark := p.pal(C_DARK, VoxelMaterials.Mat.ROOF)
	var cx := 6.0
	var cz := 6.0
	# Конусное ведро с рёбрами и обручами.
	for y in range(0, 13):
		var r := 5.0 + float(y) * 0.085
		for x in nx:
			for z in nz:
				var d := Vector2(float(x) - cx, float(z) - cz).length()
				if d > r:
					continue
				var pi := body
				var ang := atan2(float(z) - cz, float(x) - cx)
				if y == 5 or y == 6:
					pi = body_l
				elif y == 0 or y == 2:
					pi = body_d
				elif d > r - 1.1 and absf(sin(ang * 9.0)) > 0.86:
					pi = body_d
				elif d > r - 1.1 and absf(sin(ang * 9.0)) < 0.2:
					pi = body_l
				_vs(p, x, y, z, pi)
	# Крышка-купол с ободком и ручкой.
	for y in range(13, 17):
		var t := float(y - 13) / 3.0
		var r2 := lerpf(6.1, 4.3, t)
		for x in nx:
			for z in nz:
				var d2 := Vector2(float(x) - cx, float(z) - cz).length()
				if d2 > r2:
					continue
				var pi2 := body_l if y <= 14 else body
				if y == 13 and d2 > r2 - 1.2:
					pi2 = metal
				_vs(p, x, y, z, pi2)
	_fill(p, 5, 17, 6, 7, 17, 6, metal)
	_vs(p, 5, 16, 6, dark)
	_vs(p, 7, 16, 6, dark)
	_done(p, 5.5, [color, C_METAL_DARK, C_METAL])
	return p


static func make_lamp() -> DestructibleProp:
	var nx := 10
	var ny := 33
	var nz := 10
	var p := _blank("lamp", "Торшер", nx, ny, nz)
	var base := p.pal(C_WOOD_DARK, VoxelMaterials.Mat.ROOF)
	var base_l := p.pal(C_WOOD_DARK.lightened(0.2), VoxelMaterials.Mat.ROOF)
	var pole := p.pal(C_METAL_DARK, VoxelMaterials.Mat.ROOF)
	var pole_l := p.pal(C_METAL, VoxelMaterials.Mat.ROOF)
	var shade := p.pal(Color(1.0, 0.82, 0.52), VoxelMaterials.Mat.FABRIC_CREAM, true)
	var shade_l := p.pal(Color(1.0, 0.9, 0.68), VoxelMaterials.Mat.FABRIC_CREAM, true)
	var shade_d := p.pal(Color(0.88, 0.68, 0.4), VoxelMaterials.Mat.FABRIC_CREAM, true)
	var bulb := p.pal(Color(1.0, 0.95, 0.78), VoxelMaterials.Mat.GLASS, true)
	var cx := 4.5
	var cz := 4.5
	# Основание-диск со ступенькой, стойка с декоративными кольцами.
	_cyl_y(p, 0, 1, cx, cz, 4.4, 3.9, base)
	_cyl_y(p, 1, 1, cx, cz, 3.9, 3.9, base_l, 1.0)
	_fill(p, 4, 2, 4, 5, 22, 5, pole)
	for y in [7, 12, 17]:
		_fill(p, 3, y, 4, 6, y, 5, pole_l)
		_fill(p, 4, y, 3, 5, y, 6, pole_l)
	# Абажур-конус со складками; внутри светящаяся лампа, сверху кольцо.
	for y in range(19, 29):
		var t := float(y - 19) / 9.0
		var r := lerpf(4.9, 2.5, t)
		for x in nx:
			for z in nz:
				var d := Vector2(float(x) - cx, float(z) - cz).length()
				if d > r or d < r - 1.15:
					continue
				var ang := atan2(float(z) - cz, float(x) - cx)
				var pi := shade
				if posmod(int(floor((ang + PI) * 5.0)), 2) == 0:
					pi = shade_l
				if y <= 21:
					pi = shade_l
				elif y >= 27:
					pi = shade_d
				_vs(p, x, y, z, pi)
	_cyl_y(p, 28, 28, cx, cz, 2.6, 2.6, base, 1.3)
	_sphere(p, cx, 22.5, cz, 1.6, 2.2, 1.6, bulb)
	var light := OmniLight3D.new()
	light.name = "LampGlow"
	light.light_color = Color(1.0, 0.68, 0.38)
	light.light_energy = 1.55
	light.omni_range = 6.2
	light.omni_attenuation = 1.1
	_done(p, 3.5, [C_CREAM, C_WOOD_DARK, C_YELLOW])
	light.position = Vector3(0.0, 0.3, 0.0)
	p.add_child(light)
	return p


static func make_bench() -> DestructibleProp:
	var nx := 36
	var ny := 18
	var nz := 13
	var p := _blank("bench", "Садовая скамейка", nx, ny, nz)
	var wt := _wood_tones(p, C_WOOD)
	var w: int = wt["w"]
	var wl: int = wt["l"]
	var wd: int = wt["d"]
	var iron := p.pal(C_DARK, VoxelMaterials.Mat.ROOF)
	var iron_l := p.pal(C_METAL_DARK, VoxelMaterials.Mat.ROOF)
	# Сиденье из четырёх реек со скруглёнными краями.
	var slat_z := [[2, 3], [5, 6], [8, 9], [11, 12]]
	for si in slat_z.size():
		var sz0: int = int(slat_z[si][0])
		var sz1: int = int(slat_z[si][1])
		_fill(p, 0, 8, sz0, nx - 1, 9, sz1, w)
		_fill(p, 1, 9, sz0, nx - 2, 9, sz1, wl if si % 2 == 0 else w)
		for x in range(1, nx - 1):
			if _vh(x, si, 3, 9) > 0.72:
				_vs(p, x, 9, sz0, wd)
	# Боковины: ножки, подлокотники-завитки и опоры спинки.
	for sx in [2, nx - 4]:
		_fill(p, sx, 0, 2, sx + 1, 7, 3, iron)
		_fill(p, sx, 0, 10, sx + 1, 7, 11, iron)
		_fill(p, sx, 7, 2, sx + 1, 7, 11, iron_l)
		_fill(p, sx, 8, 2, sx + 1, 11, 3, iron)
		_fill(p, sx, 8, 10, sx + 1, 11, 11, iron)
		_fill(p, sx, 12, 2, sx + 1, 12, 10, iron_l)
		_fill(p, sx, 12, 3, sx + 1, 12, 9, iron)
		_fill(p, sx, 11, 4, sx + 1, 11, 4, iron_l)
		_fill(p, sx, 13, 2, sx + 1, 15, 2, iron)
		_fill(p, sx, 13, 8, sx + 1, 13, 9, iron_l)
	# Спинка из трёх изогнутых реек.
	var back_ys := [[13, 14], [15, 15], [16, 17]]
	for bi in back_ys.size():
		var by0: int = int(back_ys[bi][0])
		var by1: int = int(back_ys[bi][1])
		_fill(p, 3, by0, 1, nx - 4, by1, 2, w if bi != 1 else wl)
		for x in range(4, nx - 4):
			if _vh(x, bi, 7, 11) > 0.76:
				_vs(p, x, by1, 2, wd)
	# Подушка на сиденье.
	var cush := p.pal(Color(0.62, 0.52, 0.38), VoxelMaterials.Mat.FABRIC_CREAM)
	var cush_l := p.pal(Color(0.68, 0.58, 0.44), VoxelMaterials.Mat.FABRIC_CREAM)
	_fill(p, 7, 10, 4, 28, 10, 8, cush)
	_fill(p, 8, 10, 5, 27, 10, 7, cush_l)
	_clear(p, 7, 10, 4, 7, 10, 4)
	_clear(p, 28, 10, 4, 28, 10, 4)
	_done(p, 12.0, [C_WOOD, C_WOOD_DARK, C_DARK])
	return p


static func make_mailbox() -> DestructibleProp:
	var nx := 8
	var ny := 25
	var nz := 11
	var p := _blank("mailbox", "Почтовый ящик", nx, ny, nz)
	var blue := p.pal(C_BLUE.darkened(0.08), VoxelMaterials.Mat.ROOF)
	var blue_l := p.pal(C_BLUE.lightened(0.18), VoxelMaterials.Mat.ROOF)
	var blue_d := p.pal(C_BLUE.darkened(0.28), VoxelMaterials.Mat.ROOF)
	var post := p.pal(C_METAL, VoxelMaterials.Mat.ROOF)
	var post_d := p.pal(C_METAL_DARK, VoxelMaterials.Mat.ROOF)
	var red := p.pal(C_RED.lightened(0.06), VoxelMaterials.Mat.ROOF)
	var yel := p.pal(C_YELLOW, VoxelMaterials.Mat.FABRIC_CREAM)
	var dark := p.pal(C_DARK, VoxelMaterials.Mat.ROOF)
	# Столб с основанием.
	_fill(p, 2, 0, 3, 5, 0, 6, post_d)
	_fill(p, 3, 1, 4, 4, 13, 5, post)
	_fill(p, 3, 3, 4, 4, 3, 5, post_d)
	_fill(p, 3, 11, 4, 4, 11, 5, post_d)
	# Классический ящик с арочной крышей.
	_fill(p, 0, 14, 1, nx - 1, 18, nz - 2, blue)
	_fill(p, 1, 19, 1, nx - 2, 19, nz - 2, blue)
	_fill(p, 2, 20, 1, nx - 3, 20, nz - 2, blue_l)
	_fill(p, 0, 18, nz - 1, nx - 1, 18, nz - 1, blue_l)
	_fill(p, 1, 19, nz - 1, nx - 2, 19, nz - 1, blue_l)
	for y in range(14, 19):
		_vs(p, 0, y, 1, blue_d)
		_vs(p, nx - 1, y, 1, blue_d)
		_vs(p, 0, y, nz - 2, blue_d)
		_vs(p, nx - 1, y, nz - 2, blue_d)
	_fill(p, 0, 14, 1, nx - 1, 14, nz - 2, blue_d)
	# Дверца спереди: филёнка, ручка, жёлтая табличка и конверт-прорезь.
	_fill(p, 1, 15, nz - 1, nx - 2, 17, nz - 1, blue_l)
	_fill(p, 1, 15, nz - 1, nx - 2, 15, nz - 1, blue_d)
	_fill(p, 3, 16, nz - 1, 4, 16, nz - 1, post)
	_fill(p, 2, 16, nz - 1, 5, 17, nz - 1, yel)
	_vs(p, 3, 17, nz - 1, dark)
	_vs(p, 4, 17, nz - 1, dark)
	# Красный флажок на боку.
	_fill(p, 0, 15, 5, 0, 21, 5, post_d)
	_fill(p, 1, 19, 5, 1, 21, 7, red)
	_fill(p, 0, 21, 5, 0, 21, 8, red)
	_done(p, 3.0, [C_RED, C_METAL, C_YELLOW])
	return p
