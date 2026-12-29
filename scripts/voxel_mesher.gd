class_name VoxelMesher
extends RefCounted
## Строит сетку по видимым граням мелких вокселей (0.125 м):
## плоский цвет материала + лёгкий шум + ambient occlusion в вершинных цветах.
## Два пути:
##  - build_chunk(): быстрый путь для чанков 16×16×16 по PackedByteArray (материалы + занятость с рамкой);
##  - build(): словарный путь для динамических кластеров и мелких перестроений.

const CELL := 0.125
const CHUNK := 16
const OCC := 18
# Чуть более глубокое запечённое AO: мягкие контактные тени в стыках блоков и углах.
const AO_LEVELS := [0.34, 0.58, 0.8, 1.0]

# Грани: нормаль, угол-начало, касательные u/v (u x v = n).
const FN := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
const FO := [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)]
const FU := [Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(-1, 0, 0)]
const FV := [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(0, 1, 0)]
# Линейные смещения в массиве занятости 18×18×18 (idx = x + 18*z + 324*y).
const FN_I := [1, -1, 324, -324, 18, -18]
const FU_I := [324, 324, 1, 1, 1, -1]
const FV_I := [18, -18, -18, 18, 324, 324]


class Surf:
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
		# Godot: лицевые треугольники — по часовой стрелке.
		indices.append(b)
		indices.append(b + 2)
		indices.append(b + 1)
		indices.append(b)
		indices.append(b + 3)
		indices.append(b + 2)

	func is_empty() -> bool:
		return verts.is_empty()

	func make_mesh() -> ArrayMesh:
		if verts.is_empty():
			return null
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh


static func _hash01(x: int, y: int, z: int, seed: int = 0) -> float:
	var n := ((x * 374761393) ^ (y * 668265263) ^ (z * 2147483647) ^ (seed * 144665 + 1013904223)) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


## Базовый цвет вокселя: палитра материала + процедурный рисунок (кирпичная кладка, доски, фальцевая
## кровля, бетонные плиты, каменные блоки, обои, плитка) + грязь и сырость у основания постройки.
## Только визуал: на массу, прочность и разрушение цвет не влияет.
static func _cell_base_col(cell: Vector3i, mat: int) -> Color:
	var base_col := VoxelMaterials.base_color(mat)
	var cx := cell.x
	var cy := cell.y
	var cz := cell.z
	var bx := floori(cx / 4.0)
	var by := floori(cy / 4.0)
	var bz := floori(cz / 4.0)
	var fine := _hash01(cx, cy, cz, 0)
	var patch := _hash01(bx, by, bz, mat)
	var col := base_col
	var tint := 0.94 + fine * 0.09 + (patch - 0.5) * 0.07
	match mat:
		VoxelMaterials.Mat.LEAVES:
			# Листва: приглушённая холодная зелень, разброс тона между пучками.
			col = base_col.lerp(Color(0.28, 0.39, 0.29), fine * 0.55)
			tint = 0.8 + patch * 0.18 + (_hash01(cx, cy, cz, 7) - 0.5) * 0.16
		VoxelMaterials.Mat.ROOF:
			# Фальцевая металлическая кровля: листы по 0.5 м с тёмным швом, разный тон листов, продольные потёки.
			var panel := floori(cx / 4.0)
			tint = 0.88 + _hash01(panel, bz, 3, 21) * 0.17 + (_hash01(panel, floori((cz + cy) / 5.0), 9, 23) - 0.5) * 0.1 + (fine - 0.5) * 0.05
			if posmod(cx, 4) == 0:
				tint *= 0.74
		VoxelMaterials.Mat.BRICK, VoxelMaterials.Mat.BRICK_DARK:
			# Кирпич: ряды по 0.25 м, кирпичи по 0.5 м вразбежку; у каждого кирпича свой оттенок (тёплый/холодный),
			# швы-раствор светлее и холоднее.
			var row := floori(cy / 2.0)
			var u := cx + cz + posmod(row, 2) * 2
			var bcol := floori(u / 4.0)
			var bh := _hash01(bcol, row, bx * 13 + bz * 7, 5)
			var bw := _hash01(bcol, row, 17, 6)
			if mat == VoxelMaterials.Mat.BRICK:
				col = base_col.lerp(Color(0.52, 0.36, 0.34), bw * 0.35).lerp(Color(0.4, 0.39, 0.45), (1.0 - bw) * 0.3)
			else:
				col = base_col.lerp(Color(0.31, 0.33, 0.38), bw * 0.3).lerp(Color(0.18, 0.19, 0.23), (1.0 - bw) * 0.3)
			tint = 0.88 + bh * 0.22 + (fine - 0.5) * 0.08
			if posmod(cy, 2) == 0 or posmod(u, 4) == 0:
				col = col.lerp(Color(0.44, 0.46, 0.51), 0.36 if mat == VoxelMaterials.Mat.BRICK else 0.28)
				tint *= 0.94
		VoxelMaterials.Mat.WOOD:
			# Доски пола и ступеней: планки по 0.5 м вдоль X, волокна и сучки вдоль доски, тёмные стыки.
			var plank := floori(cz / 4.0)
			var pw := _hash01(plank, 3, bx, 33)
			col = base_col.lerp(Color(0.48, 0.4, 0.34), pw * 0.36).lerp(Color(0.33, 0.3, 0.29), (1.0 - pw) * 0.28)
			tint = 0.88 + _hash01(plank, 7, bz, 32) * 0.16 + (_hash01(plank, floori(cx / 3.0), cz + cy * 5, 31) - 0.5) * 0.14 + (fine - 0.5) * 0.06
			if posmod(cz, 4) == 0:
				tint *= 0.72
		VoxelMaterials.Mat.WOOD_DARK:
			# Тёмное дерево (двери, балки, рамы): вертикальные доски, волокна вдоль Y.
			var dpl := floori((cx + cz) / 4.0)
			col = base_col.lerp(Color(0.33, 0.26, 0.23), _hash01(dpl, 2, by, 37) * 0.42)
			tint = 0.86 + _hash01(dpl, 5, by, 36) * 0.2 + (_hash01(dpl, floori(cy / 3.0), (cx - cz) * 3, 35) - 0.5) * 0.16 + (fine - 0.5) * 0.06
			if posmod(cx + cz, 4) == 0:
				tint *= 0.76
		VoxelMaterials.Mat.DECK:
			# Террасная доска: планки вдоль Z, стыки и разный тон досок.
			var kpl := floori(cx / 4.0)
			col = base_col.lerp(Color(0.44, 0.38, 0.34), _hash01(kpl, 4, bz, 43) * 0.36)
			tint = 0.86 + _hash01(kpl, 8, bz, 42) * 0.18 + (_hash01(kpl, floori(cz / 3.0), cx + cy * 5, 41) - 0.5) * 0.14 + (fine - 0.5) * 0.06
			if posmod(cx, 4) == 0:
				tint *= 0.72
		VoxelMaterials.Mat.FENCE:
			# Штакетник: узкие вертикальные дощечки разного тона, тёмные зазоры между ними.
			var picket := floori((cx + cz) / 2.0)
			tint = 0.86 + _hash01(picket, 1, 0, 51) * 0.18 + (_hash01(picket, floori(cy / 3.0), (cx - cz) * 3, 52) - 0.5) * 0.12
			if posmod(cx + cz, 2) == 0:
				tint *= 0.84
		VoxelMaterials.Mat.CONCRETE:
			# Бетон: плиты/захватки по 1 м со швами, пятна и мелкие высолы.
			tint = 0.9 + _hash01(floori(cx / 8.0), floori(cy / 8.0), floori(cz / 8.0), 61) * 0.14 + (fine - 0.5) * 0.08 + (patch - 0.5) * 0.1
			if posmod(cy, 8) == 0 or posmod(cx + cz, 8) == 0:
				tint *= 0.9
		VoxelMaterials.Mat.PLASTER:
			# Штукатурка: мягкие пятна, без жёсткой сетки.
			tint = 0.93 + (patch - 0.5) * 0.1 + (fine - 0.5) * 0.06
		VoxelMaterials.Mat.STONE:
			# Каменные блоки: ряды по 0.5 м, блоки по 1 м вразбежку, тёмный раствор.
			var srow := floori(cy / 4.0)
			var su := cx + cz + posmod(srow, 2) * 4
			tint = 0.88 + _hash01(floori(su / 8.0), srow, bx + bz * 5, 71) * 0.18 + (fine - 0.5) * 0.08
			if posmod(cy, 4) == 0 or posmod(su, 8) == 0:
				tint *= 0.78
		VoxelMaterials.Mat.WALLPAPER:
			# Обои: тонкие вертикальные полосы с чередованием тона.
			var stripe := posmod(cx + cz, 4)
			if stripe == 1:
				tint *= 1.05
			elif stripe == 3:
				tint *= 0.94
			tint += (patch - 0.5) * 0.08
		VoxelMaterials.Mat.TILE:
			# Плитка: швы каждые 0.5 м (и по полу, и по стенам).
			tint = 0.92 + (patch - 0.5) * 0.1 + (fine - 0.5) * 0.05
			if posmod(cy, 4) == 0 or posmod(cx + cz, 4) == 0:
				tint *= 0.86
		VoxelMaterials.Mat.FABRIC_BLUE, VoxelMaterials.Mat.FABRIC_CREAM, VoxelMaterials.Mat.FABRIC_TEAL:
			# Мягкая ткань кресел: мелкое переплетение нитей, ворсистость и лёгкий блик на сгибах.
			var wu := posmod(cx, 2) * 2 - 1
			var wv2 := posmod(cy + cz, 2) * 2 - 1
			tint = 0.92 + patch * 0.12 + (fine - 0.5) * 0.1 + float(wu * wv2) * 0.05
			col = base_col.lerp(base_col.lightened(0.22), clampf((fine - 0.3) * 1.3, 0.0, 0.55))
			if posmod(cx + cz + cy, 8) == 0:
				tint *= 0.9
		VoxelMaterials.Mat.LEATHER_TAN:
			# Натуральная кожа бизнес-кресел: мягкие пятна-неоднородность, лёгкие поры и блик на изгибах.
			tint = 0.9 + patch * 0.14 + (fine - 0.5) * 0.08
			col = base_col.lerp(base_col.lightened(0.2), clampf((_hash01(floori(cx / 3.0), floori(cy / 4.0), floori(cz / 5.0), 91) - 0.35) * 0.7, 0.0, 0.5))
			if posmod(cy + cz * 3, 9) == 0:
				tint *= 0.93
		_:
			pass
	var out_col := Color(col.r * tint, col.g * tint, col.b * tint, 1.0)
	# Грязь, сырость и брызги у основания: сильнее всего в нижних 0.25–0.5 м и сходит на нет к ~1 м.
	if cy <= 8 and mat != VoxelMaterials.Mat.LEAVES and mat != VoxelMaterials.Mat.GLASS and mat != VoxelMaterials.Mat.CHAR:
		var band := clampf(1.0 - float(cy) / 8.0, 0.0, 1.0)
		var blot := _hash01(floori(cx / 3.0), floori(cz / 3.0), cy / 3, 81)
		var trickle := _hash01(floori((cx + cz) / 2.0), floori(cy / 2.0), 5, 83)
		var amt := band * band * (0.3 + 0.6 * blot)
		if trickle > 0.72:
			amt += band * 0.18
		if cy <= 1:
			amt = maxf(amt, 0.45 + 0.3 * blot)
		amt = clampf(amt, 0.0, 0.78)
		var dirt := Color(0.2 + blot * 0.07, 0.2 + blot * 0.06, 0.19 + blot * 0.05)
		out_col = out_col.lerp(dirt, amt)
		out_col.a = 1.0
	return out_col


static func _ao(lookup: Dictionary, cell: Vector3i, n: Vector3i, du: Vector3i, dv: Vector3i) -> float:
	var s1 := lookup.has(cell + n + du)
	var s2 := lookup.has(cell + n + dv)
	if s1 and s2:
		return AO_LEVELS[0]
	var co := lookup.has(cell + n + du + dv)
	return AO_LEVELS[3 - int(s1) - int(s2) - int(co)]


## Быстрый меш чанка 16×16×16.
## mat_arr: 4096 байт (x + 16*z + 256*y), occ: 5832 байта занятости с рамкой 1 (x + 18*z + 324*y).
static func build_chunk(mat_arr: PackedByteArray, occ: PackedByteArray, origin: Vector3) -> Dictionary:
	var opaque := Surf.new()
	var glass := Surf.new()
	var cols := PackedVector3Array()
	var ox := int(origin.x)
	var oy := int(origin.y)
	var oz := int(origin.z)

	for y in CHUNK:
		for z in CHUNK:
			var inner_base := z * CHUNK + y * CHUNK * CHUNK
			for x in CHUNK:
				var mat: int = mat_arr[x + inner_base]
				if mat == 0:
					continue
				var base_occ: int = (x + 1) + OCC * ((z + 1) + OCC * (y + 1))
				# Полностью скрытые воксели (со всех 6 сторон занято) не дают граней — не тратим время на их цвет.
				if occ[base_occ + 1] != 0 and occ[base_occ - 1] != 0 and occ[base_occ + OCC] != 0 and occ[base_occ - OCC] != 0 and occ[base_occ + OCC * OCC] != 0 and occ[base_occ - OCC * OCC] != 0:
					continue
				var cell := Vector3i(ox + x, oy + y, oz + z)
				var cc := _cell_base_col(cell, mat)
				var br := cc.r
				var bg := cc.g
				var bb := cc.b
				var is_glass := mat == VoxelMaterials.Mat.GLASS
				# Вершины локальны относительно чанка (origin используется только для шума и global-координат).
				var base := Vector3(x, y, z)

				for f in 6:
					var q: int = base_occ + int(FN_I[f])
					if occ[q] != 0:
						continue
					var fu: Vector3 = FU[f]
					var fv: Vector3 = FV[f]
					var o: Vector3 = FO[f]
					var p0 := (base + o) * CELL
					var p1 := (base + o + fu) * CELL
					var p2 := (base + o + fu + fv) * CELL
					var p3 := (base + o + fv) * CELL
					cols.append(p0)
					cols.append(p1)
					cols.append(p2)
					cols.append(p0)
					cols.append(p2)
					cols.append(p3)

					if is_glass:
						var w := Color(1, 1, 1, 1)
						glass.add_quad(p0, p1, p2, p3, Vector3(FN[f]), w, w, w, w)
						continue

					var tu: int = FU_I[f]
					var tv: int = FV_I[f]
					var mtu := occ[q - tu] != 0
					var ptu := occ[q + tu] != 0
					var mtv := occ[q - tv] != 0
					var ptv := occ[q + tv] != 0
					var a0: float
					if mtu and mtv:
						a0 = AO_LEVELS[0]
					else:
						a0 = AO_LEVELS[3 - int(mtu) - int(mtv) - int(occ[q - tu - tv] != 0)]
					var a1: float
					if ptu and mtv:
						a1 = AO_LEVELS[0]
					else:
						a1 = AO_LEVELS[3 - int(ptu) - int(mtv) - int(occ[q + tu - tv] != 0)]
					var a2: float
					if ptu and ptv:
						a2 = AO_LEVELS[0]
					else:
						a2 = AO_LEVELS[3 - int(ptu) - int(ptv) - int(occ[q + tu + tv] != 0)]
					var a3: float
					if mtu and ptv:
						a3 = AO_LEVELS[0]
					else:
						a3 = AO_LEVELS[3 - int(mtu) - int(ptv) - int(occ[q - tu + tv] != 0)]
					opaque.add_quad(p0, p1, p2, p3, Vector3(FN[f]),
						Color(br * a0, bg * a0, bb * a0, 1.0),
						Color(br * a1, bg * a1, bb * a1, 1.0),
						Color(br * a2, bg * a2, bb * a2, 1.0),
						Color(br * a3, bg * a3, bb * a3, 1.0))

	return {
		"opaque": opaque.make_mesh() if not opaque.is_empty() else null,
		"glass": glass.make_mesh() if not glass.is_empty() else null,
		"faces": cols,
	}


## Словарный путь (динамические кластеры, небольшие перестроения).
static func build(subset: Dictionary, lookup: Dictionary, origin: Vector3) -> Dictionary:
	var opaque := Surf.new()
	var glass := Surf.new()
	var cols := PackedVector3Array()

	for cell_key in subset:
		var cell: Vector3i = cell_key
		var mat: int = int(subset[cell])
		var is_glass := mat == VoxelMaterials.Mat.GLASS
		var cc := _cell_base_col(cell, mat)
		var br := cc.r
		var bg := cc.g
		var bb := cc.b
		var base := Vector3(cell.x, cell.y, cell.z) - origin

		for f in 6:
			var n: Vector3i = FN[f]
			if lookup.has(cell + n):
				continue
			var fu: Vector3 = FU[f]
			var fv: Vector3 = FV[f]
			var o: Vector3 = FO[f]
			var p0 := (base + o) * CELL
			var p1 := (base + o + fu) * CELL
			var p2 := (base + o + fu + fv) * CELL
			var p3 := (base + o + fv) * CELL
			cols.append(p0)
			cols.append(p1)
			cols.append(p2)
			cols.append(p0)
			cols.append(p2)
			cols.append(p3)

			if is_glass:
				var w := Color(1, 1, 1, 1)
				glass.add_quad(p0, p1, p2, p3, Vector3(n), w, w, w, w)
				continue

			var tu := Vector3i(FU[f])
			var tv := Vector3i(FV[f])
			var a0 := _ao(lookup, cell, n, -tu, -tv)
			var a1 := _ao(lookup, cell, n, tu, -tv)
			var a2 := _ao(lookup, cell, n, tu, tv)
			var a3 := _ao(lookup, cell, n, -tu, tv)
			opaque.add_quad(p0, p1, p2, p3, Vector3(n),
				Color(br * a0, bg * a0, bb * a0, 1.0),
				Color(br * a1, bg * a1, bb * a1, 1.0),
				Color(br * a2, bg * a2, bb * a2, 1.0),
				Color(br * a3, bg * a3, bb * a3, 1.0))

	return {
		"opaque": opaque.make_mesh() if not opaque.is_empty() else null,
		"glass": glass.make_mesh() if not glass.is_empty() else null,
		"faces": cols,
	}
