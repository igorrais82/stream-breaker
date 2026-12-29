class_name VoxelPiece
extends RigidBody3D
## Разрушаемый воксельный осколок большого объекта (например, кусок разломавшегося лайнера).
## Хранит собственные воксели 0.125 м (локальный словарь cells), строит меши по чанкам 16³ тем же
## VoxelMesher (те же цвета, AO, стекло), держит выпуклые бокс-коллайдеры и ломается инструментами
## и взрывами так же, как окружение: воронки/каналы по твёрдости и вязкости, выбитые кубики
## разлетаются физическими обломками, отсоединившиеся части отваливаются отдельными осколками.
## При падении с высоты край, которым осколок ударился, дополнительно рассыпается кубиками.

const CELL := 0.125
const CHUNK := 16
const DIRS: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
const HEAVY_TOOLS := ["hammer", "mallet", "jack", "explosion", "c4", "rpg", "barrel", "blast", "impact"]

var cells: Dictionary = {}          # Vector3i локальная клетка -> материал
var origin_cell := Vector3i.ZERO    # глобальная (в клетках исходного объекта) клетка локального (0,0,0)
var center_m := Vector3.ZERO        # центр тела в локальных метрах от начала координат клеток
var radius_m := 1.0                 # половина диагонали габаритов (м) — для оценок радиуса
var total_initial := 0
var glass_override: Material = null
var piece_name := "Piece"
var fx_cb: Callable = Callable()          # (world_pos, color, size, velocity)
var on_created: Callable = Callable()     # регистрация новых осколков (при отделении частей)
var on_destroyed: Callable = Callable()   # осколок уничтожен
var allow_fall_break := false             # разрешить дополнительное разрушение при падении (для крупных частей)

var _chunk_nodes: Dictionary = {}   # Vector3i (локальный чанк) -> Node3D
var _colliders: Array = []
var _dead := false
var _prev_vel := Vector3.ZERO
var _air_ticks := 0
var _peak_y := -1.0e9
var _land_pending := false
var _land_used := false
var _split_children := 0
const MAX_SPLIT_CHILDREN := 3


# ====================================================================== ГЕОМЕТРИЯ / СБОРКА

## Принимает локальные клетки {Vector3i: mat}, начало координат (глобальная клетка) и центр.
## Центр пересчитывается по габаритам, после чего вызывается finish_setup().
func setup(local_cells: Dictionary, p_origin_cell: Vector3i) -> void:
	origin_cell = p_origin_cell
	cells = local_cells
	_recalc_center()
	total_initial = cells.size()


func _recalc_center() -> void:
	var mn := Vector3i(1 << 29, 1 << 29, 1 << 29)
	var mx := Vector3i(-(1 << 29), -(1 << 29), -(1 << 29))
	for ck in cells.keys():
		var c: Vector3i = ck
		mn.x = mini(mn.x, c.x)
		mn.y = mini(mn.y, c.y)
		mn.z = mini(mn.z, c.z)
		mx.x = maxi(mx.x, c.x)
		mx.y = maxi(mx.y, c.y)
		mx.z = maxi(mx.z, c.z)
	center_m = (Vector3(mn) + Vector3(mx) + Vector3(1.0, 1.0, 1.0)) * 0.5 * CELL
	radius_m = maxf(0.4, (Vector3(mx - mn + Vector3i(1, 1, 1)).length()) * 0.5 * CELL)


## Достраивает меши по чанкам и коллайдеры. reuse: локальный чанк -> {"opaque": Mesh, "glass": Mesh}
## (готовые меши исходного объекта для чанков, которые не менялись и целиком попали в этот осколок).
func finish_setup(reuse: Dictionary = {}) -> void:
	_build_all_chunks(reuse)
	rebuild_colliders()


func _chunk_of(c: Vector3i) -> Vector3i:
	return Vector3i(floori(c.x / float(CHUNK)), floori(c.y / float(CHUNK)), floori(c.z / float(CHUNK)))


func _make_chunk_res(lcc: Vector3i) -> Dictionary:
	var mat_arr := PackedByteArray()
	mat_arr.resize(CHUNK * CHUNK * CHUNK)
	mat_arr.fill(0)
	var occ := PackedByteArray()
	occ.resize(VoxelMesher.OCC * VoxelMesher.OCC * VoxelMesher.OCC)
	occ.fill(0)
	var bx := lcc.x * CHUNK
	var by := lcc.y * CHUNK
	var bz := lcc.z * CHUNK
	for ly in range(-1, CHUNK + 1):
		for lz in range(-1, CHUNK + 1):
			var occ_row := (lz + 1) + VoxelMesher.OCC * (ly + 1)
			var inner_ok := ly >= 0 and ly < CHUNK and lz >= 0 and lz < CHUNK
			for lx in range(-1, CHUNK + 1):
				var m = cells.get(Vector3i(bx + lx, by + ly, bz + lz))
				if m != null:
					occ[(lx + 1) + VoxelMesher.OCC * occ_row] = 1
					if inner_ok and lx >= 0 and lx < CHUNK:
						mat_arr[lx + CHUNK * lz + CHUNK * CHUNK * ly] = int(m)
	return VoxelMesher.build_chunk(mat_arr, occ, Vector3(origin_cell.x + bx, origin_cell.y + by, origin_cell.z + bz))


func _new_chunk_node(lcc: Vector3i) -> Node3D:
	var node := Node3D.new()
	node.name = "Chunk_%d_%d_%d" % [lcc.x, lcc.y, lcc.z]
	node.position = Vector3(lcc.x * CHUNK, lcc.y * CHUNK, lcc.z * CHUNK) * CELL - center_m
	var mi := MeshInstance3D.new()
	mi.name = "Opaque"
	mi.material_override = VoxelMaterials.structure_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	node.add_child(mi)
	var gi := MeshInstance3D.new()
	gi.name = "Glass"
	gi.material_override = glass_override if glass_override != null else VoxelMaterials.glass_material()
	gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(gi)
	add_child(node)
	_chunk_nodes[lcc] = node
	return node


func _apply_chunk_mesh(lcc: Vector3i, node: Node3D, res: Dictionary) -> void:
	var mi := node.get_node("Opaque") as MeshInstance3D
	var gi := node.get_node("Glass") as MeshInstance3D
	if mi != null:
		mi.mesh = res.get("opaque")
	if gi != null:
		gi.mesh = res.get("glass")


func _build_all_chunks(reuse: Dictionary = {}) -> void:
	for node in _chunk_nodes.values():
		if is_instance_valid(node):
			node.queue_free()
	_chunk_nodes.clear()
	var chunks := {}
	for ck in cells.keys():
		chunks[_chunk_of(ck)] = true
	for lcc_key in chunks.keys():
		var lcc: Vector3i = lcc_key
		var node: Node3D = _new_chunk_node(lcc)
		if reuse.has(lcc):
			var src: Dictionary = reuse[lcc]
			var mi := node.get_node("Opaque") as MeshInstance3D
			var gi := node.get_node("Glass") as MeshInstance3D
			if mi != null:
				mi.mesh = src.get("opaque")
			if gi != null:
				gi.mesh = src.get("glass")
		else:
			_apply_chunk_mesh(lcc, node, _make_chunk_res(lcc))


func _chunk_has_cells(lcc: Vector3i) -> bool:
	var bx := lcc.x * CHUNK
	var by := lcc.y * CHUNK
	var bz := lcc.z * CHUNK
	for ly in CHUNK:
		for lz in CHUNK:
			for lx in CHUNK:
				if cells.has(Vector3i(bx + lx, by + ly, bz + lz)):
					return true
	return false


func _rebuild_chunks(keys: Array) -> void:
	for k in keys:
		var lcc: Vector3i = k
		if _chunk_has_cells(lcc):
			if not _chunk_nodes.has(lcc) or not is_instance_valid(_chunk_nodes[lcc]):
				_new_chunk_node(lcc)
			_apply_chunk_mesh(lcc, _chunk_nodes[lcc], _make_chunk_res(lcc))
		elif _chunk_nodes.has(lcc):
			var old = _chunk_nodes[lcc]
			if is_instance_valid(old):
				old.queue_free()
			_chunk_nodes.erase(lcc)


# ====================================================================== КОЛЛАЙДЕРЫ

static func _greedy(blocks: Dictionary, max_boxes: int) -> Array:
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


## Выпуклые боксы по вокселям: блоки 1 м → жадное слияние; при переполнении — 2 м, 4 м, затем AABB.
func rebuild_colliders() -> void:
	for cs in _colliders:
		if is_instance_valid(cs):
			cs.queue_free()
	_colliders.clear()
	if cells.is_empty():
		return
	var sizes: Array = [[8, 16], [16, 22], [32, 28]]
	for spec in sizes:
		var bs: int = int(spec[0])
		var inv := 1.0 / float(bs)
		var blocks := {}
		for ck in cells.keys():
			var c: Vector3i = ck
			blocks[Vector3i(floori(c.x * inv), floori(c.y * inv), floori(c.z * inv))] = true
		var merged := _greedy(blocks, int(spec[1]))
		if merged.is_empty():
			continue
		for bx in merged:
			_add_box_shape(bx, bs)
		return
	# Запасной вариант — один общий AABB.
	var mn := Vector3i(1 << 29, 1 << 29, 1 << 29)
	var mx := Vector3i(-(1 << 29), -(1 << 29), -(1 << 29))
	for ck in cells.keys():
		var c2: Vector3i = ck
		mn.x = mini(mn.x, c2.x)
		mn.y = mini(mn.y, c2.y)
		mn.z = mini(mn.z, c2.z)
		mx.x = maxi(mx.x, c2.x)
		mx.y = maxi(mx.y, c2.y)
		mx.z = maxi(mx.z, c2.z)
	_add_box_shape([mn.x, mx.x, mn.y, mx.y, mn.z, mx.z], 1)


func _add_box_shape(bx: Array, bs: int) -> void:
	var a: Array = bx
	var s := Vector3(float(int(a[1]) - int(a[0]) + 1), float(int(a[3]) - int(a[2]) + 1), float(int(a[5]) - int(a[4]) + 1)) * float(bs) * CELL
	var ctr := Vector3(float(int(a[0]) + int(a[1]) + 1), float(int(a[2]) + int(a[3]) + 1), float(int(a[4]) + int(a[5]) + 1)) * 0.5 * float(bs) * CELL - center_m
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = s
	cs.shape = shape
	cs.position = ctr
	add_child(cs)
	_colliders.append(cs)


# ====================================================================== РАЗРУШЕНИЕ (как у окружения)

func _cell_noise(c: Vector3i) -> float:
	var n := ((c.x * 73856093) ^ (c.y * 19349663) ^ (c.z * 83492791)) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 1023) / 1023.0


func _cell_pos(c: Vector3i) -> Vector3:
	return (Vector3(c) + Vector3(0.5, 0.5, 0.5)) * CELL


func _carve_ratio(tool: String, mat: int, p_tool: float) -> float:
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


func _selectivity(tool: String, mat: int, p_tool: float, glass_bonus: float = 1.35) -> float:
	if mat == VoxelMaterials.Mat.GLASS:
		return clampf(glass_bonus, 0.2, 1.6)
	return clampf(_carve_ratio(tool, mat, p_tool), 0.3, 1.6)


func _bore_selectivity(tool: String, mat: int, p_tool: float) -> float:
	return clampf(0.72 + 0.3 * _carve_ratio(tool, mat, p_tool), 0.72, 1.3)


## Удар/взрыв сферой по вокселям осколка — формула carve_impact из VoxelWorld: селективность по
## твёрдости, рваный край (ragged), бюджет энергии (вязкость материала за каждый воксель).
func _carve_sphere(local_p: Vector3, radius: float, tool: String, p_tool: float, budget: float, ragged: float = 0.3, glass_bonus: float = 1.35) -> Dictionary:
	var c_cell := Vector3i(floori(local_p.x / CELL), floori(local_p.y / CELL), floori(local_p.z / CELL))
	var frac := local_p - Vector3(c_cell) * CELL
	var half_cell := Vector3(0.5, 0.5, 0.5) * CELL
	var reach := ceili(radius * 1.6 * (1.0 + 0.5 * ragged) / CELL) + 1
	var limit_budget := budget < 1.0e20
	var budget_left := budget
	var candidates: Array = []
	for dx in range(-reach, reach + 1):
		for dy in range(-reach, reach + 1):
			for dz in range(-reach, reach + 1):
				var c := c_cell + Vector3i(dx, dy, dz)
				var m = cells.get(c)
				if m == null:
					continue
				var mat: int = int(m)
				var r_eff: float = radius * _selectivity(tool, mat, p_tool, glass_bonus)
				var d := (Vector3(dx, dy, dz) * CELL + half_cell - frac).length()
				if d > r_eff * (1.0 + 0.5 * ragged) + 0.0001:
					continue
				if d <= r_eff * (1.0 - ragged * 0.5 + ragged * _cell_noise(c)):
					candidates.append([d / maxf(r_eff, 0.001), c, mat])
	candidates.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var removed := {}
	for item in candidates:
		var mat2: int = int(item[2])
		if limit_budget:
			var cost: float = VoxelMaterials.toughness(mat2)
			if cost > budget_left:
				break
			budget_left -= cost
		var c2: Vector3i = item[1]
		removed[c2] = mat2
		cells.erase(c2)
	return removed


## Канал вдоль луча (дрель, пистолет, лазер, бензопила, терморез) — формула carve_bore из VoxelWorld.
func _carve_bore(local_start: Vector3, local_d: Vector3, length: float, radius: float, tool: String, p_tool: float, budget: float) -> Dictionary:
	var end_l := local_start + local_d * length
	var r_max := radius * 1.3 + CELL
	var pad := Vector3(r_max, r_max, r_max)
	var lo_f := Vector3(minf(local_start.x, end_l.x), minf(local_start.y, end_l.y), minf(local_start.z, end_l.z)) - pad
	var hi_f := Vector3(maxf(local_start.x, end_l.x), maxf(local_start.y, end_l.y), maxf(local_start.z, end_l.z)) + pad
	var lo := Vector3i(floori(lo_f.x / CELL), floori(lo_f.y / CELL), floori(lo_f.z / CELL))
	var hi := Vector3i(floori(hi_f.x / CELL), floori(hi_f.y / CELL), floori(hi_f.z / CELL))
	var t0 := -CELL * 1.5
	var t1 := length + CELL * 0.5
	var budget_left := budget
	var candidates: Array = []
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			for z in range(lo.z, hi.z + 1):
				var c := Vector3i(x, y, z)
				var m = cells.get(c)
				if m == null:
					continue
				var mat: int = int(m)
				var r_eff: float = radius * _bore_selectivity(tool, mat, p_tool)
				var rel := _cell_pos(c) - local_start
				var t_along := rel.dot(local_d)
				if t_along < t0 or t_along > t1:
					continue
				var perp := (rel - local_d * t_along).length()
				if perp > r_eff:
					continue
				candidates.append([t_along + perp * 0.35, c, mat])
	candidates.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var removed := {}
	for item in candidates:
		var mat2: int = int(item[2])
		var cost: float = VoxelMaterials.toughness(mat2)
		if cost > budget_left:
			break
		budget_left -= cost
		var c2: Vector3i = item[1]
		removed[c2] = mat2
		cells.erase(c2)
	return removed


## Удар инструментом по осколку. Параметры инструментов — как в ветке стен player._apply_hit
## (те же радиусы, длина/радиус канала, сила и бюджеты энергии). Импульс телу не передаётся (как стенам).
func take_hit(point: Vector3, dir: Vector3, _damage: float, tool: String = "hammer", _impulse: float = 0.0) -> int:
	if _dead or cells.is_empty():
		return 0
	var d_world := dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var inv := global_transform.affine_inverse()
	var lp: Vector3 = inv * point + center_m
	var ld: Vector3 = (global_transform.basis.inverse() * d_world).normalized()
	var em: float = clampf(_damage / 60.0, 0.25, 3.0)
	var removed: Dictionary = _do_carve(lp, ld, tool, em)
	if removed.is_empty():
		# Точка удара могла попасть в пустоту внутри выпуклого коллайдера — привязываем к ближайшему вокселю.
		var nc := _nearest_cell_local(lp)
		if nc.x != 999999:
			removed = _do_carve(_cell_pos(nc), ld, tool, em)
	if removed.is_empty():
		return 0
	_finalize_removal(removed, d_world, 10, 2.2)
	return removed.size()


## Взрыв по осколку — как break_sphere у стен: радиус*0.7, сила 2.5, ragged 0.35, без предела энергии.
func explode_hit(world_pos: Vector3, radius: float, _power: float = 6.0, tool: String = "explosion", dir: Vector3 = Vector3.UP, _falloff: float = 1.0) -> void:
	if _dead or cells.is_empty():
		return
	var lp: Vector3 = global_transform.affine_inverse() * world_pos + center_m
	var removed: Dictionary = _carve_sphere(lp, radius * 0.7, tool, VoxelWorld.LEGACY_POWER, 1.0e30, 0.35, 1.35)
	if removed.is_empty():
		return
	var d_world := dir.normalized() if dir.length() > 0.01 else Vector3.UP
	_finalize_removal(removed, d_world, 8, 2.2)


func _nearest_cell_local(lp: Vector3) -> Vector3i:
	var best := 1.0e18
	var best_c := Vector3i(999999, 999999, 999999)
	for ck in cells.keys():
		var c: Vector3i = ck
		var dd: float = _cell_pos(c).distance_squared_to(lp)
		if dd < best:
			best = dd
			best_c = c
	return best_c


## Мировая позиция центра вокселя куска, ближайшего к заданной мировой точке.
func nearest_cell_world(target_world: Vector3) -> Vector3:
	if cells.is_empty():
		return global_position
	var inv := global_transform.affine_inverse()
	var lt: Vector3 = inv * target_world + center_m
	var best := 1.0e18
	var best_c := Vector3i(999999, 999999, 999999)
	for ck in cells.keys():
		var c: Vector3i = ck
		var dd: float = _cell_pos(c).distance_squared_to(lt)
		if dd < best:
			best = dd
			best_c = c
	if best_c.x == 999999:
		return global_position
	return to_global(_cell_pos(best_c) - center_m)


## Вырезает воронку или канал в вокселях куска (те же параметры, что у стен в player._apply_hit).
## Здесь ld — направление удара/луча, оно входит В осколок, поэтому воронка заглубляется на +ld
## (у стен это -normal), а канал начинается чуть перед поверхностью (-ld), как и у стен.
func _do_carve(lp: Vector3, ld: Vector3, tool: String, em: float = 1.0) -> Dictionary:
	match tool:
		"hammer", "impact":
			return _carve_sphere(lp + ld * 0.16, 0.42, "hammer", float(VoxelWorld.TOOL_POWER.get("hammer", 2.6)), float(VoxelWorld.TOOL_ENERGY.get("hammer", 330.0)) * em, 0.28)
		"mallet":
			return _carve_sphere(lp + ld * 0.12, 0.27, tool, float(VoxelWorld.TOOL_POWER.get("mallet", 2.1)), float(VoxelWorld.TOOL_ENERGY.get("mallet", 110.0)) * em, 0.3)
		"jack":
			return _carve_sphere(lp + ld * 0.2, 0.62, tool, float(VoxelWorld.TOOL_POWER.get("jack", 3.3)), float(VoxelWorld.TOOL_ENERGY.get("jack", 900.0)) * em, 0.2)
		"drill":
			return _carve_bore(lp - ld * 0.04, ld, 0.5, 0.2, tool, float(VoxelWorld.TOOL_POWER.get("drill", 2.5)), float(VoxelWorld.BORE_ENERGY.get("drill", 14.0)) * em)
		"pistol":
			return _carve_bore(lp - ld * 0.03, ld, 32.0, 0.16, tool, float(VoxelWorld.TOOL_POWER.get("pistol", 2.5)), float(VoxelWorld.BORE_ENERGY.get("pistol", 40.0)) * em)
		"laser":
			return _carve_bore(lp - ld * 0.02, ld, 0.6, 0.18, tool, float(VoxelWorld.TOOL_POWER.get("laser", 2.5)), float(VoxelWorld.BORE_ENERGY.get("laser", 12.0)) * em)
		"chainsaw":
			return _carve_bore(lp - ld * 0.06, ld, 0.45, 0.24, tool, float(VoxelWorld.TOOL_POWER.get("chainsaw", 2.5)), float(VoxelWorld.BORE_ENERGY.get("chainsaw", 14.0)) * em)
		"thermite":
			return _carve_bore(lp - ld * 0.03, ld, 0.35, 0.4, tool, float(VoxelWorld.TOOL_POWER.get("thermite", 2.5)), float(VoxelWorld.BORE_ENERGY.get("thermite", 55.0)) * em)
		"c4", "rpg", "barrel", "explosion", "blast":
			return _carve_sphere(lp, 1.4, tool, VoxelWorld.LEGACY_POWER, 1.0e30, 0.35, 1.35)
	return _carve_sphere(lp + ld * 0.16, 0.42, "hammer", 2.6, 330.0, 0.28)


func _detach_components(dir_world: Vector3) -> void:
	var comps := _components()
	if comps.size() <= 1:
		return
	var min_child: int = maxi(80, int(float(total_initial) * 0.06))
	for i in range(1, comps.size()):
		var comp: Array = comps[i]
		if comp.size() >= min_child and _split_children < MAX_SPLIT_CHILDREN:
			_split_off(comp)
			continue
		# Мелкая крошка: в кубики, без нового тела.
		var crumbs := {}
		for ck in comp:
			var c: Vector3i = ck
			if cells.has(c):
				crumbs[c] = int(cells[c])
				cells.erase(c)
		if not crumbs.is_empty():
			_spawn_removed_cubes(crumbs, dir_world, 6, 2.2)


func _components() -> Array:
	var visited := {}
	var comps: Array = []
	for ck in cells.keys():
		var start: Vector3i = ck
		if visited.has(start):
			continue
		visited[start] = true
		var comp: Array = [start]
		var head := 0
		while head < comp.size():
			var cur: Vector3i = comp[head]
			head += 1
			for off in DIRS:
				var nb: Vector3i = cur + off
				if cells.has(nb) and not visited.has(nb):
					visited[nb] = true
					comp.append(nb)
		comps.append(comp)
	comps.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	return comps


## Спавнит физические кубики-обломки для части выбитых вокселей (не более cube_max штук).
func _spawn_removed_cubes(removed: Dictionary, dir_world: Vector3, cube_max: int, speed: float) -> void:
	if not fx_cb.is_valid() or removed.is_empty() or cube_max <= 0:
		return
	var keys: Array = removed.keys()
	var n := keys.size()
	var cnt: int = mini(cube_max, n)
	var step: float = float(n) / float(maxi(1, cnt))
	var fi := 0.0
	var made := 0
	while made < cnt and int(fi) < n:
		var c: Vector3i = keys[int(fi)]
		fi += step
		made += 1
		var mat: int = int(removed[c])
		var wpos: Vector3 = to_global(_cell_pos(c) - center_m)
		var col: Color = VoxelMaterials.dust_color(mat)
		var size: float = randf_range(0.12, 0.24)
		var vel: Vector3 = linear_velocity * 0.72 + dir_world * randf_range(0.6, 1.4) * speed + Vector3(randf_range(-1.0, 1.0), randf_range(0.3, 1.7), randf_range(-1.0, 1.0))
		fx_cb.call(wpos, col, size, vel)


## Убирает выбитые воксели из осколка: кубики-обломки, отделение связных частей, перестройка
## затронутых чанков и коллайдеров; слишком маленький остаток рассыпается полностью.
func _finalize_removal(removed: Dictionary, dir_world: Vector3, cube_max: int, speed: float) -> void:
	_spawn_removed_cubes(removed, dir_world, cube_max, speed)
	if cells.is_empty():
		_die()
		return
	# Перестройка затронутых чанков (сам чанк и соседи — границы граней и AO).
	var dirty := {}
	for ck in removed.keys():
		var cc := _chunk_of(ck)
		dirty[cc] = true
		for off in DIRS:
			dirty[cc + off] = true
	# Отсоединившиеся части падают отдельными осколками, мелкие крошки — кубиками.
	if removed.size() >= 3:
		_detach_components(dir_world)
	var remain := cells.size()
	if remain <= maxi(6, int(total_initial * 0.05)):
		_scatter_remaining(dir_world)
		_die()
		return
	_rebuild_chunks(dirty.keys())
	rebuild_colliders()


## Отделяет связную часть comp (локальные клетки) в новый осколок-твёрдое тело.
func _split_off(comp: Array) -> void:
	if comp.is_empty() or get_parent() == null:
		return
	var sub := {}
	var mn := Vector3i(1 << 29, 1 << 29, 1 << 29)
	var mx := Vector3i(-(1 << 29), -(1 << 29), -(1 << 29))
	for ck in comp:
		var c: Vector3i = ck
		if not cells.has(c):
			continue
		sub[c] = cells[c]
		cells.erase(c)
		mn.x = mini(mn.x, c.x)
		mn.y = mini(mn.y, c.y)
		mn.z = mini(mn.z, c.z)
		mx.x = maxi(mx.x, c.x)
		mx.y = maxi(mx.y, c.y)
		mx.z = maxi(mx.z, c.z)
	if sub.is_empty():
		return
	var sub_center := (Vector3(mn) + Vector3(mx) + Vector3(1.0, 1.0, 1.0)) * 0.5 * CELL
	var world_center: Vector3 = to_global(sub_center - center_m)
	var np := VoxelPiece.new()
	np.name = "VoxelPiece_part"
	np.piece_name = piece_name
	np.glass_override = glass_override
	np.fx_cb = fx_cb
	np.on_created = on_created
	np.on_destroyed = on_destroyed
	np.collision_layer = collision_layer
	np.collision_mask = collision_mask
	np.mass = clampf(float(sub.size()) * 0.02, 4.0, 2800.0)
	np.linear_damp = linear_damp
	np.angular_damp = angular_damp
	np.continuous_cd = false
	np.can_sleep = true
	np.setup(sub, origin_cell)
	get_parent().add_child(np)
	np.global_transform = Transform3D(global_transform.basis, world_center)
	np.linear_velocity = linear_velocity + Vector3(randf_range(-0.7, 0.7), randf_range(0.0, 0.9), randf_range(-0.7, 0.7))
	np.angular_velocity = angular_velocity + Vector3(randf_range(-1.2, 1.2), randf_range(-1.2, 1.2), randf_range(-1.2, 1.2))
	np.finish_setup()
	_split_children += 1
	if on_created.is_valid():
		on_created.call(np)


## Рассыпает остаток осколка кубиками (без нового тела).
func _scatter_remaining(dir_world: Vector3) -> void:
	if cells.is_empty():
		return
	_spawn_removed_cubes(cells.duplicate(), dir_world, 14, 2.4)
	cells.clear()


func _die() -> void:
	if _dead:
		return
	_dead = true
	collision_layer = 0
	collision_mask = 0
	for node in _chunk_nodes.values():
		if is_instance_valid(node):
			node.queue_free()
	_chunk_nodes.clear()
	if on_destroyed.is_valid():
		on_destroyed.call(self)
	queue_free()


func is_dead() -> bool:
	return _dead


# ====================================================================== ПАДЕНИЕ С ВЫСОТЫ

## Интегратор физики: следим за скоростью и ловим жёсткое приземление (резкий скачок вертикальной
## скорости вверх после падения) — тогда край, которым осколок ударился, крошится кубиками.
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if _dead or not is_instance_valid(self):
		return
	var pos: Vector3 = state.transform.origin
	var v: Vector3 = state.linear_velocity
	if not is_finite(v.x) or not is_finite(v.y) or not is_finite(v.z) or not is_finite(pos.y):
		return
	if _peak_y < -1.0e8:
		_peak_y = pos.y
	else:
		_peak_y = maxf(_peak_y, pos.y)
	var dv_up: float = v.y - _prev_vel.y
	if not _land_used and allow_fall_break and _prev_vel.y < -4.2 and dv_up > 3.6 and (_peak_y - pos.y) > 1.0 and not _land_pending:
		_land_used = true
		_land_pending = true
		var fall_h: float = _peak_y - pos.y
		var impact_vy: float = -_prev_vel.y
		var down_local := Vector3.DOWN
		if state.get_contact_count() > 0:
			var n_local: Vector3 = state.get_contact_local_normal(0)
			if n_local.length() > 0.05:
				down_local = (-n_local).normalized()
		var frac: float = 0.06 * smoothstep(4.0, 12.0, maxf(impact_vy, sqrt(maxf(0.0, 2.0 * 9.8 * fall_h))))
		call_deferred("_apply_fall_shatter", down_local, frac, impact_vy)
	_prev_vel = v


func _apply_fall_shatter(down_local: Vector3, frac: float, impact_speed: float) -> void:
	_land_pending = false
	if _dead or cells.is_empty() or frac <= 0.001:
		return
	var total := cells.size()
	var want: int = clampi(int(round(float(total) * frac)), 1, total / 3)
	if want <= 0:
		return
	var scored: Array = []
	for ck in cells.keys():
		var c: Vector3i = ck
		var s: float = _cell_pos(c).dot(down_local) + (_cell_noise(c) - 0.5) * 0.35
		scored.append([s, c])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var removed := {}
	for i in mini(want, scored.size()):
		var c2: Vector3i = scored[i][1]
		if cells.has(c2):
			removed[c2] = int(cells[c2])
			cells.erase(c2)
	if removed.is_empty():
		return
	var dir_world: Vector3 = (global_transform.basis * down_local).normalized()
	# Кубики летят вверх и в стороны от места удара.
	_spawn_removed_cubes(removed, -dir_world, 18, 2.6)
	var dirty := {}
	for ck2 in removed.keys():
		var cc := _chunk_of(ck2)
		dirty[cc] = true
		for off in DIRS:
			dirty[cc + off] = true
	if cells.is_empty():
		_die()
		return
	_detach_components(dir_world)
	if cells.size() <= maxi(6, int(total_initial * 0.05)):
		_scatter_remaining(dir_world)
		_die()
		return
	_rebuild_chunks(dirty.keys())
	rebuild_colliders()
