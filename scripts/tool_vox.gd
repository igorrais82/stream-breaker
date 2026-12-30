class_name ToolVox
extends RefCounted
## Воксельный конструктор для моделей инструментов от первого лица.
## Кубики одного размера cell; на каждый материал — один ArrayMesh с вершинными цветами:
## лёгкий шум по кубику, запечённое AO в углах и износ (потёртости, царапины, грязь, ржавчина,
## сколы краски на выступах). На физику и геймплей не влияет — только визуал.

const FACE_N := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
const FACE_O := [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)]
const FACE_U := [Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(-1, 0, 0)]
const FACE_V := [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(0, 1, 0)]
# Мягкое AO: углы и стыки заметно темнее, но кубики никогда не проваливаются в чёрноту (не выглядят «дырами»).
const AO := [0.56, 0.72, 0.88, 1.0]

# Приглушённая палитра «железа и мастерской»: воронёная сталь, дерево, резина, тусклые промышленные краски.
# Нижняя граница яркости поднята: даже тёмные материалы (резина, пластик, грязь) читаются как объём, а не как
# прозрачные/чёрные кубики. Яркие цвета — только у крошечных функциональных индикаторов.
const STEEL_DARK := 0
const STEEL := 1
const STEEL_POLISHED := 2
const RUST := 3
const DIRT := 4
const WOOD := 5
const WOOD_DARK := 6
const RUBBER := 7
const PLASTIC := 8
const PAINT_OLIVE := 9
const PAINT_OCHRE := 10
const PAINT_RED := 11
const PAINT_GREY := 12
const BRASS := 13
const CLOTH := 14
const LABEL := 15
const GLASS_DARK := 16
const GLOW_AMBER := 17
const GLOW_RED := 18
const GLOW_CYAN := 19
const GLOW_HOT := 20
const EXPLOSIVE := 21
# Материалы новых инструментов (грави-пушка, портальная пушка, глушилка и т. д.).
const PAINT_BLUE := 22
const GLOW_BLUE := 23
const PAINT_WHITE := 24
const GLOW_ORANGE := 25

# color, metallic, roughness, specular, emission, energy
const MAT_DEF := [
	[Color(0.24, 0.25, 0.285), 0.7, 0.46, 0.55, Color.BLACK, 0.0],      # STEEL_DARK
	[Color(0.39, 0.4, 0.43), 0.8, 0.36, 0.62, Color.BLACK, 0.0],        # STEEL
	[Color(0.62, 0.64, 0.67), 0.92, 0.2, 0.72, Color.BLACK, 0.0],       # STEEL_POLISHED
	[Color(0.41, 0.27, 0.19), 0.05, 0.9, 0.2, Color.BLACK, 0.0],        # RUST
	[Color(0.3, 0.26, 0.22), 0.0, 0.96, 0.15, Color.BLACK, 0.0],        # DIRT
	[Color(0.54, 0.43, 0.34), 0.0, 0.72, 0.28, Color.BLACK, 0.0],       # WOOD
	[Color(0.37, 0.29, 0.22), 0.0, 0.7, 0.28, Color.BLACK, 0.0],        # WOOD_DARK
	[Color(0.2, 0.205, 0.215), 0.0, 0.93, 0.18, Color.BLACK, 0.0],      # RUBBER
	[Color(0.23, 0.24, 0.265), 0.05, 0.56, 0.4, Color.BLACK, 0.0],      # PLASTIC
	[Color(0.35, 0.38, 0.29), 0.15, 0.62, 0.42, Color.BLACK, 0.0],      # PAINT_OLIVE
	[Color(0.64, 0.5, 0.23), 0.15, 0.6, 0.42, Color.BLACK, 0.0],        # PAINT_OCHRE
	[Color(0.5, 0.21, 0.18), 0.15, 0.6, 0.42, Color.BLACK, 0.0],        # PAINT_RED
	[Color(0.42, 0.45, 0.48), 0.22, 0.58, 0.42, Color.BLACK, 0.0],      # PAINT_GREY
	[Color(0.62, 0.48, 0.25), 0.85, 0.34, 0.6, Color.BLACK, 0.0],       # BRASS
	[Color(0.31, 0.3, 0.27), 0.0, 0.95, 0.15, Color.BLACK, 0.0],        # CLOTH
	[Color(0.6, 0.58, 0.5), 0.0, 0.8, 0.2, Color.BLACK, 0.0],           # LABEL
	[Color(0.17, 0.25, 0.28), 0.4, 0.15, 0.7, Color.BLACK, 0.0],        # GLASS_DARK
	[Color(0.66, 0.46, 0.2), 0.0, 0.4, 0.3, Color(1.0, 0.62, 0.24), 1.8],   # GLOW_AMBER
	[Color(0.56, 0.14, 0.11), 0.0, 0.4, 0.3, Color(1.0, 0.25, 0.16), 2.0],   # GLOW_RED
	[Color(0.24, 0.48, 0.54), 0.1, 0.35, 0.35, Color(0.32, 0.78, 0.9), 1.5], # GLOW_CYAN
	[Color(0.8, 0.52, 0.26), 0.0, 0.4, 0.3, Color(1.0, 0.58, 0.24), 2.4],    # GLOW_HOT
	[Color(0.35, 0.36, 0.28), 0.0, 0.86, 0.2, Color.BLACK, 0.0],        # EXPLOSIVE
	[Color(0.2, 0.34, 0.52), 0.25, 0.52, 0.45, Color.BLACK, 0.0],       # PAINT_BLUE
	[Color(0.2, 0.46, 0.66), 0.1, 0.35, 0.35, Color(0.25, 0.62, 0.95), 2.2], # GLOW_BLUE
	[Color(0.68, 0.7, 0.72), 0.2, 0.5, 0.45, Color.BLACK, 0.0],          # PAINT_WHITE
	[Color(0.7, 0.42, 0.16), 0.0, 0.4, 0.3, Color(1.0, 0.5, 0.16), 2.2], # GLOW_ORANGE
]

# Износ: [ржавчина, царапина-блик, грязь, скол краски] — вероятности на кубик.
const WEAR := {
	STEEL_DARK: [0.025, 0.09, 0.05, 0.0],
	STEEL: [0.035, 0.09, 0.05, 0.0],
	STEEL_POLISHED: [0.02, 0.07, 0.03, 0.0],
	RUST: [0.0, 0.12, 0.08, 0.0],
	DIRT: [0.0, 0.0, 0.0, 0.0],
	WOOD: [0.0, 0.1, 0.1, 0.0],
	WOOD_DARK: [0.0, 0.08, 0.08, 0.0],
	RUBBER: [0.0, 0.05, 0.08, 0.0],
	PLASTIC: [0.0, 0.07, 0.06, 0.0],
	PAINT_OLIVE: [0.04, 0.06, 0.06, 0.16],
	PAINT_OCHRE: [0.04, 0.06, 0.08, 0.18],
	PAINT_RED: [0.05, 0.06, 0.08, 0.18],
	PAINT_GREY: [0.05, 0.07, 0.08, 0.16],
	BRASS: [0.0, 0.08, 0.12, 0.0],
	CLOTH: [0.0, 0.05, 0.1, 0.0],
	LABEL: [0.0, 0.04, 0.14, 0.0],
	EXPLOSIVE: [0.0, 0.03, 0.12, 0.0],
	PAINT_BLUE: [0.05, 0.07, 0.07, 0.16],
	PAINT_WHITE: [0.04, 0.06, 0.1, 0.14],
}

var cell := 0.03
var origin := Vector3.ZERO
var seed_i := 1
var solid: Dictionary = {}
## Перекраска материалов скином: {индекс материала: [color, metallic, roughness, specular, emission, energy]}.
## Если пусто — используются заводские MAT_DEF.
var mat_override: Dictionary = {}


func _init(p_cell: float = 0.03, p_seed: int = 1, p_origin: Vector3 = Vector3.ZERO) -> void:
	cell = p_cell
	seed_i = p_seed
	origin = p_origin


func put(ix: int, iy: int, iz: int, mat: int) -> void:
	solid[Vector3i(ix, iy, iz)] = mat


func erase(ix: int, iy: int, iz: int) -> void:
	solid.erase(Vector3i(ix, iy, iz))


## Заливка включительного параллелепипеда клеток.
func box(x0: int, x1: int, y0: int, y1: int, z0: int, z1: int, mat: int) -> void:
	for ix in range(mini(x0, x1), maxi(x0, x1) + 1):
		for iy in range(mini(y0, y1), maxi(y0, y1) + 1):
			for iz in range(mini(z0, z1), maxi(z0, z1) + 1):
				solid[Vector3i(ix, iy, iz)] = mat


## Только перекраска уже существующих клеток (без добавления новых).
func paint(x0: int, x1: int, y0: int, y1: int, z0: int, z1: int, mat: int) -> void:
	for ix in range(mini(x0, x1), maxi(x0, x1) + 1):
		for iy in range(mini(y0, y1), maxi(y0, y1) + 1):
			for iz in range(mini(z0, z1), maxi(z0, z1) + 1):
				var k := Vector3i(ix, iy, iz)
				if solid.has(k):
					solid[k] = mat


## Осевой «цилиндр» из клеток: квадрат/круг в сечении (x,y) вдоль оси Z от z0 до z1.
func round_tube(cx: float, cy: float, radius: float, z0: int, z1: int, mat: int, hollow: bool = false) -> void:
	for ix in range(int(floor(cx - radius - 1.0)), int(ceil(cx + radius + 1.0))):
		for iy in range(int(floor(cy - radius - 1.0)), int(ceil(cy + radius + 1.0))):
			var dx := (float(ix) + 0.5) - cx
			var dy := (float(iy) + 0.5) - cy
			var d := sqrt(dx * dx + dy * dy)
			if d > radius + 0.01:
				continue
			if hollow and d < radius - 1.05:
				continue
			for iz in range(mini(z0, z1), maxi(z0, z1) + 1):
				solid[Vector3i(ix, iy, iz)] = mat


## Осевой цилиндр вдоль Y: круг в сечении (x,z) от y0 до y1.
func round_tube_y(cx: float, cz: float, radius: float, y0: int, y1: int, mat: int) -> void:
	for ix in range(int(floor(cx - radius - 1.0)), int(ceil(cx + radius + 1.0))):
		for iz in range(int(floor(cz - radius - 1.0)), int(ceil(cz + radius + 1.0))):
			var dx := (float(ix) + 0.5) - cx
			var dz := (float(iz) + 0.5) - cz
			if sqrt(dx * dx + dz * dz) > radius + 0.01:
				continue
			for iy in range(mini(y0, y1), maxi(y0, y1) + 1):
				solid[Vector3i(ix, iy, iz)] = mat


## Осевой цилиндр вдоль X: круг в сечении (y,z) от x0 до x1.
func round_tube_x(x0: int, x1: int, cy: float, cz: float, radius: float, mat: int) -> void:
	for iy in range(int(floor(cy - radius - 1.0)), int(ceil(cy + radius + 1.0))):
		for iz in range(int(floor(cz - radius - 1.0)), int(ceil(cz + radius + 1.0))):
			var dy := (float(iy) + 0.5) - cy
			var dz := (float(iz) + 0.5) - cz
			if sqrt(dy * dy + dz * dz) > radius + 0.01:
				continue
			for ix in range(mini(x0, x1), maxi(x0, x1) + 1):
				solid[Vector3i(ix, iy, iz)] = mat


func _h(x: int, y: int, z: int, s: int) -> float:
	var n := ((x * 374761393) ^ (y * 668265263) ^ (z * 2147483647) ^ ((s + seed_i * 131) * 144665)) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


func _count_neighbors(c: Vector3i) -> int:
	var n := 0
	if solid.has(c + Vector3i(1, 0, 0)): n += 1
	if solid.has(c + Vector3i(-1, 0, 0)): n += 1
	if solid.has(c + Vector3i(0, 1, 0)): n += 1
	if solid.has(c + Vector3i(0, -1, 0)): n += 1
	if solid.has(c + Vector3i(0, 0, 1)): n += 1
	if solid.has(c + Vector3i(0, 0, -1)): n += 1
	return n


## Итоговый материал клетки с учётом износа (сколы краски на выступах, ржавчина, царапины, грязь).
func _worn_mat(c: Vector3i, mat: int, nbrs: int) -> int:
	if mat < 0 or mat >= MAT_DEF.size():
		return mat
	var w: Array = WEAR.get(mat, [])
	if w.is_empty():
		return mat
	var h1 := _h(c.x, c.y, c.z, 1)
	var h2 := _h(c.x, c.y, c.z, 2)
	var h3 := _h(c.x, c.y, c.z, 3)
	var exposed: bool = nbrs <= 4
	# Сколы краски: на выступах и рёбрах краска облезла до металла или ржавчины.
	if float(w[3]) > 0.0 and exposed and h1 < float(w[3]):
		return RUST if h2 < 0.45 else (STEEL if h2 < 0.8 else STEEL_DARK)
	if float(w[0]) > 0.0 and h1 < float(w[0]):
		return RUST
	if float(w[1]) > 0.0 and h1 > 1.0 - float(w[1]):
		match mat:
			WOOD, WOOD_DARK:
				return DIRT
			_:
				return STEEL_POLISHED if h2 < 0.5 else STEEL
	if float(w[2]) > 0.0 and h3 < float(w[2]):
		return DIRT
	return mat


class Buf:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()


## Собирает меши (по одному MeshInstance3D на материал) в parent. Возвращает {индекс материала: материал}.
func build(parent: Node3D, node_name: String = "Vox") -> Dictionary:
	var bufs := {}
	var cache := {}
	for key in solid.keys():
		var c: Vector3i = key
		var mat: int = int(solid[c])
		var nbrs := 0
		var faces: Array = []
		for fi in 6:
			var nb: Vector3i = c + (FACE_N[fi] as Vector3i)
			if solid.has(nb):
				nbrs += 1
			else:
				faces.append(fi)
		if faces.is_empty():
			continue
		var worn: int = _worn_mat(c, mat, nbrs)
		var base: Color = MAT_DEF[worn][0]
		var tint := 0.9 + _h(c.x, c.y, c.z, 7 + worn) * 0.2
		if nbrs <= 2 and worn != RUBBER and worn != DIRT:
			tint *= 1.07   # затёртые рёбра чуть светлее
		if not bufs.has(worn):
			bufs[worn] = Buf.new()
		var b: Buf = bufs[worn]
		for fi in faces:
			var n: Vector3i = FACE_N[fi]
			var o: Vector3 = FACE_O[fi]
			var fu: Vector3 = FACE_U[fi]
			var fv: Vector3 = FACE_V[fi]
			var p0 := Vector3(c) + o
			var p1 := p0 + fu
			var p2 := p0 + fu + fv
			var p3 := p0 + fv
			var q := c + n
			var fui := Vector3i(fu)
			var fvi := Vector3i(fv)
			var a := [1.0, 1.0, 1.0, 1.0]
			for k in 4:
				var du: Vector3i = fui * (-1 if (k == 0 or k == 3) else 1)
				var dv: Vector3i = fvi * (-1 if (k < 2) else 1)
				var s1: bool = solid.has(q + du)
				var s2: bool = solid.has(q + dv)
				var lvl := 0 if (s1 and s2) else 3 - int(s1) - int(s2) - int(solid.has(q + du + dv))
				a[k] = float(AO[lvl])
			var idx0 := b.verts.size()
			var nv := Vector3(n)
			b.verts.append((p0 * cell) + origin)
			b.verts.append((p1 * cell) + origin)
			b.verts.append((p2 * cell) + origin)
			b.verts.append((p3 * cell) + origin)
			for k in 4:
				b.normals.append(nv)
				var av: float = float(a[k])
				b.colors.append(Color(base.r * tint * av, base.g * tint * av, base.b * tint * av, 1.0))
			b.indices.append(idx0)
			b.indices.append(idx0 + 2)
			b.indices.append(idx0 + 1)
			b.indices.append(idx0)
			b.indices.append(idx0 + 3)
			b.indices.append(idx0 + 2)
	for mat_any in bufs.keys():
		var mid: int = int(mat_any)
		var b2: Buf = bufs[mid]
		if b2.verts.is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = b2.verts
		arrays[Mesh.ARRAY_NORMAL] = b2.normals
		arrays[Mesh.ARRAY_COLOR] = b2.colors
		arrays[Mesh.ARRAY_INDEX] = b2.indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var m := StandardMaterial3D.new()
		var md: Array = mat_override.get(mid, MAT_DEF[mid])
		m.albedo_color = Color.WHITE
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.metallic = float(md[1])
		m.roughness = float(md[2])
		m.metallic_specular = float(md[3])
		var em: Color = md[4]
		if em != Color.BLACK:
			m.emission_enabled = true
			m.emission = em
			m.emission_energy_multiplier = float(md[5])
		# Мягкий блик на металле при повороте: лёгкий rim ловит свет по краям.
		if float(md[1]) > 0.5:
			m.rim_enabled = true
			m.rim = 0.22
			m.rim_tint = 0.6
		var mi := MeshInstance3D.new()
		mi.name = "%s_%d" % [node_name, mid]
		mi.mesh = mesh
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parent.add_child(mi)
		cache[mid] = m
	return cache
