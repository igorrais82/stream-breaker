class_name VoxelMaterials
extends RefCounted
## Материалы воксельного мира.
## Воксели мелкие (0.125 м), поэтому поверхность строится на плоских цветах
## с лёгким шумом в вершинных цветах (без пиксельной «майнкрафт»-атласной сетки).

const CELL := 0.125
const SUB := 4  # сколько мелких вокселей в одном проектном блоке 0.5 м

enum Mat {
	BRICK = 1,
	PLASTER = 2,
	WOOD = 3,
	ROOF = 4,
	CONCRETE = 5,
	WOOD_DARK = 6,
	LEAVES = 7,
	BARK = 8,
	FENCE = 9,
	WALLPAPER = 10,
	STONE = 11,
	GLASS = 12,
	BRICK_DARK = 13,
	DECK = 14,
	TILE = 15,
	CHAR = 16,
	FABRIC_BLUE = 17,
	FABRIC_CREAM = 18,
	FABRIC_TEAL = 19,
	LEATHER_TAN = 20,
}

# Приглушённая холодная палитра (sRGB): сталь, графит, сине-серый бетон, сдержанная зелень.
# Тёплые акценты (окна, фонари, лампы) дают светящиеся материалы и источники света, а не база.
const BASE_COLOR := {
	Mat.BRICK: Color(0.47, 0.31, 0.29),
	Mat.PLASTER: Color(0.6, 0.63, 0.67),
	Mat.WOOD: Color(0.42, 0.34, 0.29),
	Mat.ROOF: Color(0.18, 0.21, 0.27),
	Mat.CONCRETE: Color(0.47, 0.51, 0.56),
	Mat.WOOD_DARK: Color(0.25, 0.21, 0.19),
	Mat.LEAVES: Color(0.19, 0.28, 0.24),
	Mat.BARK: Color(0.26, 0.22, 0.19),
	Mat.FENCE: Color(0.64, 0.67, 0.7),
	Mat.WALLPAPER: Color(0.25, 0.33, 0.38),
	Mat.STONE: Color(0.44, 0.47, 0.5),
	Mat.GLASS: Color(0.75, 0.66, 0.5),
	Mat.BRICK_DARK: Color(0.21, 0.23, 0.27),
	Mat.DECK: Color(0.37, 0.32, 0.28),
	Mat.TILE: Color(0.55, 0.6, 0.66),
	Mat.CHAR: Color(0.07, 0.066, 0.063),
	Mat.FABRIC_BLUE: Color(0.21, 0.31, 0.45),
	Mat.FABRIC_CREAM: Color(0.62, 0.57, 0.47),
	Mat.FABRIC_TEAL: Color(0.14, 0.36, 0.37),
	Mat.LEATHER_TAN: Color(0.58, 0.41, 0.26),
}

# Масса проектного блока 0.5x0.5x0.5 м (кг); масса мелкого вокселя = /64.
const MASS := {
	Mat.BRICK: 9.0,
	Mat.PLASTER: 5.0,
	Mat.WOOD: 4.5,
	Mat.ROOF: 3.5,
	Mat.CONCRETE: 13.0,
	Mat.WOOD_DARK: 5.0,
	Mat.LEAVES: 0.7,
	Mat.BARK: 4.0,
	Mat.FENCE: 2.0,
	Mat.WALLPAPER: 4.0,
	Mat.STONE: 11.0,
	Mat.GLASS: 2.0,
	Mat.BRICK_DARK: 10.0,
	Mat.DECK: 4.0,
	Mat.TILE: 6.0,
	Mat.CHAR: 1.8,
	Mat.FABRIC_BLUE: 2.6,
	Mat.FABRIC_CREAM: 2.8,
	Mat.FABRIC_TEAL: 2.7,
	Mat.LEATHER_TAN: 3.0,
}

# Во сколько раз материал поддаётся разрушению относительно среднего:
# стекло/штукатурка/листва крошатся легко, бетон/камень/кирпич — намного труднее.
const BREAK_FACTOR := {
	Mat.BRICK: 0.82,
	Mat.PLASTER: 1.2,
	Mat.WOOD: 1.08,
	Mat.ROOF: 0.95,
	Mat.CONCRETE: 0.66,
	Mat.WOOD_DARK: 1.0,
	Mat.LEAVES: 1.5,
	Mat.BARK: 0.95,
	Mat.FENCE: 1.1,
	Mat.WALLPAPER: 1.18,
	Mat.STONE: 0.7,
	Mat.GLASS: 1.55,
	Mat.BRICK_DARK: 0.78,
	Mat.DECK: 1.05,
	Mat.TILE: 0.88,
	Mat.CHAR: 1.25,
	Mat.FABRIC_BLUE: 1.52,
	Mat.FABRIC_CREAM: 1.48,
	Mat.FABRIC_TEAL: 1.5,
	Mat.LEATHER_TAN: 1.42,
}

# Твёрдость: сопротивление материала локальному разрушению (резке, удару, контакту).
# Подобрана так, что при «эталонной силе» 2.5 селективность резки (P / твёрдость) совпадает
# с прежним BREAK_FACTOR; инструменты с другой силой сильнее или слабее проявляют разницу материалов.
const HARDNESS := {
	Mat.BRICK: 3.05,
	Mat.PLASTER: 2.08,
	Mat.WOOD: 2.32,
	Mat.ROOF: 2.63,
	Mat.CONCRETE: 3.79,
	Mat.WOOD_DARK: 2.5,
	Mat.LEAVES: 1.67,
	Mat.BARK: 2.63,
	Mat.FENCE: 2.27,
	Mat.WALLPAPER: 2.12,
	Mat.STONE: 3.57,
	Mat.GLASS: 1.85,
	Mat.BRICK_DARK: 3.21,
	Mat.DECK: 2.38,
	Mat.TILE: 2.84,
	Mat.CHAR: 2.0,
	Mat.FABRIC_BLUE: 1.15,
	Mat.FABRIC_CREAM: 1.2,
	Mat.FABRIC_TEAL: 1.16,
	Mat.LEATHER_TAN: 1.28,
}

# Вязкость (энергия разрушения): сколько джоулей нужно, чтобы выбить один мелкий воксель
# ударом или контактным ударом. Стекло и штукатурка крошатся дёшево, бетон и камень — дорого.
const TOUGHNESS := {
	Mat.BRICK: 6.0,
	Mat.PLASTER: 1.3,
	Mat.WOOD: 3.4,
	Mat.ROOF: 4.6,
	Mat.CONCRETE: 11.0,
	Mat.WOOD_DARK: 3.8,
	Mat.LEAVES: 0.4,
	Mat.BARK: 5.0,
	Mat.FENCE: 2.0,
	Mat.WALLPAPER: 1.1,
	Mat.STONE: 13.0,
	Mat.GLASS: 0.7,
	Mat.BRICK_DARK: 8.0,
	Mat.DECK: 3.0,
	Mat.TILE: 5.0,
	Mat.CHAR: 2.2,
	Mat.FABRIC_BLUE: 0.9,
	Mat.FABRIC_CREAM: 0.95,
	Mat.FABRIC_TEAL: 0.92,
	Mat.LEATHER_TAN: 1.05,
}

# Горючие материалы: время горения (сек), шанс распространения за тик, доля времени до обугливания.
const FLAMMABLE := {
	Mat.WOOD: {"time": Vector2(3.2, 5.5), "spread": 0.11, "char_at": 0.34},
	Mat.WOOD_DARK: {"time": Vector2(3.0, 5.0), "spread": 0.1, "char_at": 0.34},
	Mat.DECK: {"time": Vector2(2.8, 4.8), "spread": 0.11, "char_at": 0.34},
	Mat.FENCE: {"time": Vector2(2.4, 4.2), "spread": 0.1, "char_at": 0.34},
	Mat.BARK: {"time": Vector2(3.2, 5.2), "spread": 0.08, "char_at": 0.4},
	Mat.LEAVES: {"time": Vector2(1.4, 2.8), "spread": 0.24, "char_at": 0.42},
	Mat.WALLPAPER: {"time": Vector2(1.8, 3.2), "spread": 0.2, "char_at": 0.4},
	Mat.FABRIC_BLUE: {"time": Vector2(2.0, 3.4), "spread": 0.1, "char_at": 0.3},
	Mat.FABRIC_CREAM: {"time": Vector2(2.0, 3.4), "spread": 0.1, "char_at": 0.3},
	Mat.FABRIC_TEAL: {"time": Vector2(2.0, 3.4), "spread": 0.1, "char_at": 0.3},
	Mat.LEATHER_TAN: {"time": Vector2(2.4, 3.8), "spread": 0.08, "char_at": 0.3},
}

# Полная таблица свойств материала (этап 1). Кроме массы, твёрдости, вязкости и горючести:
#  - FRICTION / BOUNCE: трение и упругость обломков (физический материал тела-обломка собирается
#    как средневзвешенное по его вокселям — стекло скользит и отскакивает, бетон и камень цепляются);
#  - CRACK_RESIST: сопротивление распространению трещины (множитель к вязкости): хрупкие стекло,
#    штукатурка, плитка и кирпич трескаются легко, вязкое дерево тормозит трещину, бетон и камень держат;
#  - NAMES: человекочитаемые названия для UI/отладки/автотестов.
const FRICTION := {
	Mat.BRICK: 0.78, Mat.PLASTER: 0.72, Mat.WOOD: 0.62, Mat.ROOF: 0.70,
	Mat.CONCRETE: 0.82, Mat.WOOD_DARK: 0.62, Mat.LEAVES: 0.85, Mat.BARK: 0.72,
	Mat.FENCE: 0.65, Mat.WALLPAPER: 0.70, Mat.STONE: 0.85, Mat.GLASS: 0.40,
	Mat.BRICK_DARK: 0.80, Mat.DECK: 0.66, Mat.TILE: 0.55, Mat.CHAR: 0.75,
	Mat.FABRIC_BLUE: 0.92, Mat.FABRIC_CREAM: 0.92, Mat.FABRIC_TEAL: 0.92, Mat.LEATHER_TAN: 0.86,
}
const BOUNCE := {
	Mat.BRICK: 0.04, Mat.PLASTER: 0.03, Mat.WOOD: 0.12, Mat.ROOF: 0.08,
	Mat.CONCRETE: 0.05, Mat.WOOD_DARK: 0.10, Mat.LEAVES: 0.02, Mat.BARK: 0.06,
	Mat.FENCE: 0.10, Mat.WALLPAPER: 0.03, Mat.STONE: 0.06, Mat.GLASS: 0.22,
	Mat.BRICK_DARK: 0.04, Mat.DECK: 0.10, Mat.TILE: 0.12, Mat.CHAR: 0.05,
	Mat.FABRIC_BLUE: 0.02, Mat.FABRIC_CREAM: 0.02, Mat.FABRIC_TEAL: 0.02, Mat.LEATHER_TAN: 0.05,
}
const CRACK_RESIST := {
	Mat.BRICK: 0.85, Mat.PLASTER: 0.55, Mat.WOOD: 1.25, Mat.ROOF: 1.0,
	Mat.CONCRETE: 1.15, Mat.WOOD_DARK: 1.25, Mat.LEAVES: 0.35, Mat.BARK: 1.3,
	Mat.FENCE: 1.0, Mat.WALLPAPER: 0.5, Mat.STONE: 1.25, Mat.GLASS: 0.35,
	Mat.BRICK_DARK: 1.0, Mat.DECK: 1.2, Mat.TILE: 0.9, Mat.CHAR: 0.6,
	Mat.FABRIC_BLUE: 0.55, Mat.FABRIC_CREAM: 0.58, Mat.FABRIC_TEAL: 0.56, Mat.LEATHER_TAN: 0.85,
}
const NAMES := {
	Mat.BRICK: "КИРПИЧ", Mat.PLASTER: "ШТУКАТУРКА", Mat.WOOD: "ДЕРЕВО", Mat.ROOF: "КРОВЛЯ",
	Mat.CONCRETE: "БЕТОН", Mat.WOOD_DARK: "ТЁМНОЕ ДЕРЕВО", Mat.LEAVES: "ЛИСТВА", Mat.BARK: "КОРА",
	Mat.FENCE: "ЗАБОР", Mat.WALLPAPER: "ОБОИ", Mat.STONE: "КАМЕНЬ", Mat.GLASS: "СТЕКЛО",
	Mat.BRICK_DARK: "ТЁМНЫЙ КИРПИЧ", Mat.DECK: "НАСТИЛ", Mat.TILE: "ПЛИТКА", Mat.CHAR: "УГОЛЬ",
	Mat.FABRIC_BLUE: "ТКАНЬ · СИНЯЯ", Mat.FABRIC_CREAM: "ТКАНЬ · СЛОН. КОСТЬ",
	Mat.FABRIC_TEAL: "ТКАНЬ · БИРЮЗОВАЯ", Mat.LEATHER_TAN: "КОЖА · МЕДНАЯ",
}

# Цвета пыли и обломков — в тон новой приглушённой палитре (физика и масса не меняются).
const DUST_COLOR := {
	Mat.BRICK: Color(0.47, 0.31, 0.29),
	Mat.PLASTER: Color(0.58, 0.61, 0.65),
	Mat.WOOD: Color(0.42, 0.34, 0.29),
	Mat.ROOF: Color(0.19, 0.22, 0.28),
	Mat.CONCRETE: Color(0.46, 0.5, 0.55),
	Mat.WOOD_DARK: Color(0.25, 0.21, 0.19),
	Mat.LEAVES: Color(0.2, 0.29, 0.25),
	Mat.BARK: Color(0.26, 0.22, 0.19),
	Mat.FENCE: Color(0.62, 0.65, 0.68),
	Mat.WALLPAPER: Color(0.25, 0.33, 0.38),
	Mat.STONE: Color(0.44, 0.47, 0.5),
	Mat.GLASS: Color(0.92, 0.76, 0.48),
	Mat.BRICK_DARK: Color(0.21, 0.23, 0.27),
	Mat.DECK: Color(0.37, 0.32, 0.28),
	Mat.TILE: Color(0.55, 0.6, 0.66),
	Mat.CHAR: Color(0.07, 0.066, 0.063),
	Mat.FABRIC_BLUE: Color(0.21, 0.31, 0.45),
	Mat.FABRIC_CREAM: Color(0.62, 0.57, 0.47),
	Mat.FABRIC_TEAL: Color(0.14, 0.36, 0.37),
	Mat.LEATHER_TAN: Color(0.58, 0.41, 0.26),
}

const WALL_MATERIALS := [Mat.BRICK, Mat.PLASTER, Mat.CONCRETE, Mat.WALLPAPER, Mat.BRICK_DARK]

static var _structure_mat: StandardMaterial3D
static var _glass_mat: StandardMaterial3D
static var _tile_tex_cache: Dictionary = {}


static func base_color(mat: int) -> Color:
	return BASE_COLOR.get(mat, Color(0.5, 0.5, 0.5))


static func structure_material() -> StandardMaterial3D:
	if _structure_mat == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color.WHITE
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.9
		m.metallic = 0.0
		m.metallic_specular = 0.32
		m.rim_enabled = true
		m.rim = 0.05
		m.rim_tint = 0.3
		_structure_mat = m
	return _structure_mat


## Окна: тёплый свет изнутри (вечер). Непрозрачность повыше, чтобы плафон читался как светящееся окно;
## эмиссия чуть выше порога Bloom — окна и витрины дают мягкое тёплое свечение.
static func glass_material() -> StandardMaterial3D:
	if _glass_mat == null:
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.9, 0.62, 0.34, 0.58)
		m.roughness = 0.12
		m.metallic = 0.0
		m.metallic_specular = 0.7
		m.rim_enabled = true
		m.rim = 0.35
		m.cull_mode = BaseMaterial3D.CULL_BACK
		m.emission_enabled = true
		m.emission = Color(1.0, 0.58, 0.25)
		m.emission_energy_multiplier = 1.05
		_glass_mat = m
	return _glass_mat


## Авиационное стекло самолёта: по-настоящему прозрачное, холодный голубовато-серый оттенок,
## глянцевый блик и лёгкий контур по краю. Сквозь иллюминаторы видно салон и небо.
static func plane_glass_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.42, 0.63, 0.82, 0.34)
	m.roughness = 0.06
	m.metallic = 0.25
	m.metallic_specular = 0.95
	m.rim_enabled = true
	m.rim = 0.6
	m.rim_tint = 0.35
	m.cull_mode = BaseMaterial3D.CULL_BACK
	m.emission_enabled = true
	m.emission = Color(0.34, 0.52, 0.68)
	m.emission_energy_multiplier = 0.2
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	return m


static func cell_mass(mat: int) -> float:
	return float(MASS.get(mat, 4.0))


static func fine_mass(mat: int) -> float:
	return float(MASS.get(mat, 4.0)) / float(SUB * SUB * SUB)


static func break_factor(mat: int) -> float:
	return float(BREAK_FACTOR.get(mat, 1.0))


## Сопротивление материала локальному разрушению (чем больше — тем уже воронка/царапина).
static func hardness(mat: int) -> float:
	return float(HARDNESS.get(mat, 2.5))


## Энергия (Дж), нужная, чтобы выбить один мелкий воксель этого материала.
static func toughness(mat: int) -> float:
	return float(TOUGHNESS.get(mat, 5.0))


static func is_flammable(mat: int) -> bool:
	return FLAMMABLE.has(mat)


static func flammable_data(mat: int) -> Dictionary:
	return FLAMMABLE.get(mat, {})


static func dust_color(mat: int) -> Color:
	return DUST_COLOR.get(mat, Color(0.6, 0.6, 0.6))


static func friction(mat: int) -> float:
	return float(FRICTION.get(mat, 0.75))


static func bounce(mat: int) -> float:
	return float(BOUNCE.get(mat, 0.05))


## Сопротивление распространению трещины (множитель к вязкости): меньше — трескается легче.
static func crack_resist(mat: int) -> float:
	return float(CRACK_RESIST.get(mat, 1.0))


## Энергия (Дж) на один воксель при распространении трещины в теле-обломке.
static func crack_cost(mat: int) -> float:
	return toughness(mat) * crack_resist(mat)


static func material_name(mat: int) -> String:
	return str(NAMES.get(mat, "МАТЕРИАЛ"))


## Полная таблица свойств одного материала одним словарём (для отладки, UI и автотестов).
static func props(mat: int) -> Dictionary:
	return {
		"id": mat,
		"name": material_name(mat),
		"mass": cell_mass(mat),
		"break_factor": break_factor(mat),
		"hardness": hardness(mat),
		"toughness": toughness(mat),
		"crack": crack_resist(mat),
		"friction": friction(mat),
		"bounce": bounce(mat),
		"flammable": is_flammable(mat),
		"burn": flammable_data(mat).duplicate(true),
		"base": base_color(mat),
		"dust": dust_color(mat),
	}


# ------------------------------------------------------------------ Текстуры покрытий

static func _hash2(x: int, y: int, seed: int) -> float:
	var n := ((x * 374761393) ^ (y * 668265263) ^ (seed * 144665)) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


static func _vnoise(x: float, y: float, period: int, seed: int) -> float:
	var fx := floorf(x)
	var fy := floorf(y)
	var tx := x - fx
	var ty := y - fy
	tx = tx * tx * (3.0 - 2.0 * tx)
	ty = ty * ty * (3.0 - 2.0 * ty)
	var x0 := posmod(int(fx), period)
	var x1 := posmod(x0 + 1, period)
	var y0 := posmod(int(fy), period)
	var y1 := posmod(y0 + 1, period)
	var a := _hash2(x0, y0, seed)
	var b := _hash2(x1, y0, seed)
	var c := _hash2(x0, y1, seed)
	var d := _hash2(x1, y1, seed)
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)


static func _tile_noise(u: float, v: float, seed: int) -> float:
	# Бесшовный многооктавный шум по тайлу [0,1)².
	return _vnoise(u * 4.0, v * 4.0, 4, seed) * 0.5 + _vnoise(u * 8.0, v * 8.0, 8, seed + 7) * 0.3 + _vnoise(u * 16.0, v * 16.0, 16, seed + 13) * 0.2


static func get_tile_texture(mat_id: int) -> ImageTexture:
	if _tile_tex_cache.has(mat_id):
		return _tile_tex_cache[mat_id]
	var base := base_color(mat_id)
	var seed := 31 + mat_id * 17
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var u := float(x) / float(size)
			var v := float(y) / float(size)
			var n := _tile_noise(u, v, seed)
			var fine := _hash2(x, y, seed + 3) - 0.5
			var k := 0.86 + n * 0.26 + fine * 0.07
			var c := Color(base.r * k, base.g * k, base.b * k, 1.0)
			if mat_id == Mat.STONE:
				# Едва заметные швы каменных плит.
				if x <= 1 or y <= 1 or x >= size - 2 or y >= size - 2:
					c = c.darkened(0.22)
				elif (x <= 3 or y <= 3):
					c = c.lightened(0.05)
			elif mat_id == Mat.CONCRETE:
				if fine > 0.42:
					c = c.lightened(0.06)
				elif fine < -0.44:
					c = c.darkened(0.07)
			elif mat_id == Mat.TILE:
				if x % 16 == 0 or y % 16 == 0:
					c = c.darkened(0.16)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tile_tex_cache[mat_id] = tex
	return tex
