class_name GroundTerrain
extends Node3D
## Воксельная земля локаций: кубики 0.25 м, ступени высоты 0.125 м (воксель), чанки 16×16 м.
## Рельеф детерминированно строится из мировых координат: вокруг построек, плит, бустов, спавна и
## опор самолёта — ровные площадки, дальше — пологие воксельные неровности-кочки.
## Каждый чанк — один ArrayMesh с двумя поверхностями (трава сверху, грунт на срезах) и
## CollisionShape3D (ConcavePolygonShape3D) для физики. Чанки окна вокруг фокуса строятся сразу,
## остальные — по одному в кадре; воронки от крушения «выгрызают» уровни клеток (overrides) и
## перестраивают только задетые чанки.

const CELL := 0.25
const STEP := 0.125
const CHUNK_CELLS := 48
const CHUNK_M := 12.0
const MAX_LEVEL := 5          # +0.625 м
const MIN_LEVEL := -9         # -1.125 м (воронки)
const FLAT_NEAR := 0.85       # м: вплотную к постройкам/плитам — строго ровно
const FLAT_FAR := 2.9         # м: дальше — полная амплитуда неровностей
const GRID_PAD := 2.0         # запас грубой карты расстояний вокруг чанка, м
const GRID_N := 18            # 1-м отсчётов на чанк с запасом (2 + 12 + 4)
const TEX_WORLD := 2.0        # метров на повтор пиксельной текстуры травы (8 кубиков по 0.25 м)
const TEX_WORLD_SIDE := 2.0

static var _grass_tex: ImageTexture
static var _grass_normal: ImageTexture
static var _soil_tex: ImageTexture
static var _soil_normal: ImageTexture
static var _mat_top: StandardMaterial3D
static var _mat_side: StandardMaterial3D
static var _far_shader: Shader

var radius := 2
var amp := 1.0
var seed_val := 1337
var occ: Dictionary = {}          # Vector2i (бины 1 м) -> true: зоны, где земля ровная
var overrides: Dictionary = {}    # Vector2i (глобальные клетки 0.25 м) -> int уровень
var chunks: Dictionary = {}       # Vector2i (чанк) -> {"root": Node3D, "body": StaticBody3D}
var _pending: Array = []
var _center := Vector2i(1 << 20, 1 << 20)
var _builds_per_frame := 1
var _extra_center := Vector2i(1 << 19, 1 << 19)
var _extra_radius := 2
var _want_dirty := false


# ====================================================================== Ассеты (процедурные текстуры)

static func _th(x: int, y: int, s: int) -> float:
	var n := ((x * 374761393) ^ (y * 668265263) ^ (s * 144665)) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


## Бесшовный value-noise с периодом period (в клетках) по координатам [0, period).
static func _tnoise(x: float, y: float, period: int, s: int) -> float:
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
	return lerpf(lerpf(_th(x0, y0, s), _th(x1, y0, s), tx), lerpf(_th(x0, y1, s), _th(x1, y1, s), tx), ty)


static func _hash01(x: int, y: int, s: int) -> float:
	var n := ((x * 374761393) ^ (y * 668265263) ^ (s * 144665 + 1013904223)) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


## Быстрый непериодический value-noise (без posmod): для рельефа и пятен травы.
static func _vnoise_np(x: float, z: float, s: int) -> float:
	var fx := floorf(x)
	var fz := floorf(z)
	var ix := int(fx)
	var iz := int(fz)
	var tx := x - fx
	var tz := z - fz
	tx = tx * tx * (3.0 - 2.0 * tx)
	tz = tz * tz * (3.0 - 2.0 * tz)
	var a := _th(ix, iz, s)
	var b := _th(ix + 1, iz, s)
	var c := _th(ix, iz + 1, s)
	var d := _th(ix + 1, iz + 1, s)
	return a + (b - a) * tx + (c - a) * tz + (a - b - c + d) * tx * tz


## Нормаль-карта из яркости альбедо (собель): даёт рельеф травинок/комьев под направленным светом.
static func _normal_from_image(img: Image, strength: float) -> ImageTexture:
	var w := img.get_width()
	var h := img.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGB8)
	var lum := PackedFloat32Array()
	lum.resize(w * h)
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			lum[x + y * w] = c.r * 0.30 + c.g * 0.59 + c.b * 0.11
	for y in h:
		var ym := posmod(y - 1, h)
		var yp := posmod(y + 1, h)
		for x in w:
			var xm := posmod(x - 1, w)
			var xp := posmod(x + 1, w)
			var tl := lum[xm + ym * w]
			var tc := lum[x + ym * w]
			var tr := lum[xp + ym * w]
			var ml := lum[xm + y * w]
			var mr := lum[xp + y * w]
			var bl := lum[xm + yp * w]
			var bc := lum[x + yp * w]
			var br := lum[xp + yp * w]
			var gx := (tr + 2.0 * mr + br) - (tl + 2.0 * ml + bl)
			var gy := (bl + 2.0 * bc + br) - (tl + 2.0 * tc + tr)
			var nx := -gx * strength
			var ny := gy * strength
			var nz := 1.0
			var il := 1.0 / sqrt(nx * nx + ny * ny + nz * nz)
			out.set_pixel(x, y, Color(nx * il * 0.5 + 0.5, ny * il * 0.5 + 0.5, nz * il * 0.5 + 0.5))
	out.generate_mipmaps()
	return ImageTexture.create_from_image(out)


static func _make_grass_image() -> Image:
	# Пиксельная «воксельная» плитка травы 32×32: 8×8 кубиков по 4×4 px (0.25 м каждый при повторе 2 м).
	# Сверху-слева у каждого кубика светлая грань, снизу-справа — тень: земля читается как кубики вокселей.
	var size := 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var pal := [
		Color(0.14, 0.20, 0.16), Color(0.19, 0.265, 0.205), Color(0.245, 0.32, 0.245),
		Color(0.30, 0.37, 0.275), Color(0.375, 0.36, 0.285), Color(0.155, 0.225, 0.17),
	]
	for by in 8:
		for bx in 8:
			var n := _hash01(bx, by, 4101) * 0.55 + _hash01(bx / 2, by / 2, 4107) * 0.45
			var idx := 1
			if n > 0.72:
				idx = 3
			elif n > 0.52:
				idx = 2
			elif n < 0.28:
				idx = 0
			elif n < 0.36:
				idx = 5
			if _hash01(bx, by, 4111) > 0.9:
				idx = 4
			var base: Color = pal[idx]
			var hi := base.lightened(0.11)
			var lo := base.darkened(0.14)
			var px0 := bx * 4
			var py0 := by * 4
			for ly in 4:
				for lx in 4:
					var c := base
					if lx == 0 or ly == 0:
						c = hi
					elif lx == 3 or ly == 3:
						c = lo
					else:
						c = base.lerp(hi if (lx + ly) < 3 else lo, 0.12)
					# Редкие травинки-пиксели внутри кубика.
					var h := _hash01(px0 + lx, py0 + ly, 4121)
					if h > 0.86:
						c = c.lerp(Color(0.37, 0.47, 0.32), 0.55)
					elif h < 0.09:
						c = c.lerp(Color(0.09, 0.135, 0.105), 0.55)
					img.set_pixel(px0 + lx, py0 + ly, Color(c.r, c.g, c.b, 1.0))
	return img


static func _make_soil_image() -> Image:
	# Пиксельная плитка грунта/срезов 32×32: те же кубики 4×4 px с фаской, земляные слои и камушки.
	var size := 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var pal := [
		Color(0.135, 0.105, 0.08), Color(0.185, 0.15, 0.115), Color(0.235, 0.19, 0.145),
		Color(0.285, 0.235, 0.175), Color(0.335, 0.275, 0.205), Color(0.155, 0.135, 0.125),
	]
	for by in 8:
		for bx in 8:
			var n := _hash01(bx, by, 5101) * 0.5 + _hash01(bx / 2, by / 2, 5107) * 0.3 + _hash01(bx, by / 3, 5111) * 0.2
			var idx := 1
			if n > 0.7:
				idx = 3
			elif n > 0.52:
				idx = 2
			elif n < 0.26:
				idx = 0
			elif n < 0.33:
				idx = 5
			if _hash01(bx, by, 5113) > 0.9:
				idx = 4
			var base: Color = pal[idx]
			var hi := base.lightened(0.1)
			var lo := base.darkened(0.15)
			var px0 := bx * 4
			var py0 := by * 4
			for ly in 4:
				for lx in 4:
					var c := base
					if lx == 0 or ly == 0:
						c = hi
					elif lx == 3 or ly == 3:
						c = lo
					else:
						c = base.lerp(hi if (lx + ly) < 3 else lo, 0.1)
					var h := _hash01(px0 + lx, py0 + ly, 5121)
					if h > 0.9:
						c = Color(0.4, 0.42, 0.44)
					elif h < 0.08:
						c = c.darkened(0.25)
					img.set_pixel(px0 + lx, py0 + ly, Color(c.r, c.g, c.b, 1.0))
	return img


static func ensure_assets() -> void:
	if _mat_top != null:
		return
	var gimg := _make_grass_image()
	_grass_normal = _normal_from_image(gimg, 2.6)
	gimg.generate_mipmaps()
	_grass_tex = ImageTexture.create_from_image(gimg)
	var simg := _make_soil_image()
	_soil_normal = _normal_from_image(simg, 2.2)
	simg.generate_mipmaps()
	_soil_tex = ImageTexture.create_from_image(simg)

	var mt := StandardMaterial3D.new()
	mt.albedo_texture = _grass_tex
	mt.albedo_color = Color(1.0, 1.0, 1.0)
	mt.vertex_color_use_as_albedo = true
	mt.vertex_color_is_srgb = true
	mt.roughness = 0.92
	mt.metallic = 0.0
	mt.metallic_specular = 0.2
	# Чёткие пиксельные кубики без размытия (nearest) — земля в одном стиле с вокселями построек.
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mt.normal_enabled = false
	_mat_top = mt

	var ms := StandardMaterial3D.new()
	ms.albedo_texture = _soil_tex
	ms.albedo_color = Color(1.0, 1.0, 1.0)
	ms.vertex_color_use_as_albedo = true
	ms.vertex_color_is_srgb = true
	ms.roughness = 0.96
	ms.metallic = 0.0
	ms.metallic_specular = 0.15
	ms.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	ms.normal_enabled = false
	_mat_side = ms

	_far_shader = Shader.new()
	_far_shader.code = """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D ground_tex : source_color, filter_nearest, repeat_enable;
uniform float tex_scale = 0.5;
uniform float cell_scale = 4.0;
uniform vec4 window_rect = vec4(0.0, 0.0, 100000.0, 100000.0);
uniform vec4 window_rect2 = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec3 tint : source_color = vec3(1.0, 1.0, 1.0);
varying vec3 wpos;
float fhash(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = wpos.xz;
	if (abs(p.x - window_rect.x) < window_rect.z && abs(p.y - window_rect.y) < window_rect.w) {
		discard;
	}
	if (window_rect2.z > 0.5 && abs(p.x - window_rect2.x) < window_rect2.z && abs(p.y - window_rect2.y) < window_rect2.w) {
		discard;
	}
	// Дальняя земля — та же воксельная плитка: пиксельная текстура + шахматные кубики 0.5 м с фаской.
	vec2 uv = p * tex_scale;
	vec3 tex = texture(ground_tex, uv).rgb;
	float h = fhash(floor(p * cell_scale));
	float h2 = fhash(floor(p * cell_scale * 0.25) + 17.0);
	vec2 f = fract(p * cell_scale);
	float bevel = 0.0;
	if (f.x < 0.08 || f.y < 0.08) { bevel = 0.12; }
	else if (f.x > 0.92 || f.y > 0.92) { bevel = -0.12; }
	vec3 col = tex * (0.86 + 0.26 * h) * mix(vec3(1.0), vec3(0.93, 1.02, 0.92), h2);
	col *= (1.0 + bevel);
	ALBEDO = col * tint;
	ROUGHNESS = 0.93;
	SPECULAR = 0.2;
}
"""
	# Материалы чанков (трава/грунт) — общие для всех локаций.


static func top_material() -> StandardMaterial3D:
	ensure_assets()
	return _mat_top


static func side_material() -> StandardMaterial3D:
	ensure_assets()
	return _mat_side


static func far_grass_texture() -> ImageTexture:
	ensure_assets()
	return _grass_tex


func make_far_material() -> ShaderMaterial:
	ensure_assets()
	var m := ShaderMaterial.new()
	m.shader = _far_shader
	m.set_shader_parameter("ground_tex", _grass_tex)
	m.set_shader_parameter("tex_scale", 1.0 / TEX_WORLD)
	m.set_shader_parameter("tint", Color(0.93, 0.95, 0.93))
	return m


# ====================================================================== Зоны ровной земли

## Помечает бины 1 м как «здесь земля ровная» (постройки, плиты, бусты, спавн).
func mark_flat_rect(wx: float, wz: float, sx: float, sz: float, pad: float = 0.6) -> void:
	var x0 := int(floorf(wx - sx * 0.5 - pad))
	var x1 := int(floorf(wx + sx * 0.5 + pad))
	var z0 := int(floorf(wz - sz * 0.5 - pad))
	var z1 := int(floorf(wz + sz * 0.5 + pad))
	for bz in range(z0, z1 + 1):
		for bx in range(x0, x1 + 1):
			occ[Vector2i(bx, bz)] = true


func mark_flat_circle(wx: float, wz: float, r: float) -> void:
	mark_flat_rect(wx, wz, r * 2.0, r * 2.0, 0.0)


# ====================================================================== Рельеф

static func _smooth01(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


## Уровень (в шагах 0.125 м) по мировым координатам и маске ровности (0 — плоско, 1 — полные неровности).
func _natural_level(wx: float, wz: float, mask: float) -> int:
	if mask <= 0.03:
		return 0
	var n1 := _vnoise_np(wx * 0.065 + 11.3, wz * 0.065 + 3.7, seed_val)
	var n2 := _vnoise_np(wx * 0.165 + 4.1, wz * 0.165 + 17.9, seed_val + 3)
	var n3 := _vnoise_np(wx * 0.43 + 8.6, wz * 0.43 + 1.2, seed_val + 7)
	var n := n1 * 0.56 + n2 * 0.29 + n3 * 0.15
	var h := (n - 0.375) * 1.72 * amp * mask
	var ix := int(floorf(wx * 4.0))
	var iz := int(floorf(wz * 4.0))
	if h <= 0.0:
		if mask > 0.45 and _hash01(ix, iz, seed_val + 13) > 0.84:
			return 1
		return 0
	var lvl := clampi(int(round(h / STEP)), 0, MAX_LEVEL)
	if lvl == 0 and mask > 0.4 and _hash01(ix, iz, seed_val + 13) > 0.84:
		lvl = 1
	return lvl


## Расстояние от точки до ближайшей занятой зоны (для точечных запросов height_at и т.п.).
func _occ_dist_world(wx: float, wz: float) -> float:
	var bx0 := int(floorf(wx))
	var bz0 := int(floorf(wz))
	var rr := int(ceilf(FLAT_FAR)) + 1
	var best := FLAT_FAR + 1.0
	for dz in range(-rr, rr + 1):
		for dx in range(-rr, rr + 1):
			if occ.has(Vector2i(bx0 + dx, bz0 + dz)):
				var cx := float(bx0 + dx) + 0.5
				var cz := float(bz0 + dz) + 0.5
				var ddx := maxf(0.0, absf(wx - cx) - 0.5)
				var ddz := maxf(0.0, absf(wz - cz) - 0.5)
				var d := sqrt(ddx * ddx + ddz * ddz)
				if d < best:
					best = d
					if best <= 0.0:
						return 0.0
	return best


func mask_at_world(wx: float, wz: float) -> float:
	var d := _occ_dist_world(wx, wz)
	return _smooth01((d - FLAT_NEAR) / (FLAT_FAR - FLAT_NEAR))


## Уровень клетки по глобальным координатам клетки 0.25 м (с учётом воронок).
func level_at_cell(ix: int, iz: int) -> int:
	var key := Vector2i(ix, iz)
	if overrides.has(key):
		return int(overrides[key])
	var wx := (float(ix) + 0.5) * CELL
	var wz := (float(iz) + 0.5) * CELL
	return _natural_level(wx, wz, mask_at_world(wx, wz))


## Высота поверхности земли (м) в точке мира.
func height_at(wx: float, wz: float) -> float:
	var ix := int(floorf(wx / CELL))
	var iz := int(floorf(wz / CELL))
	return float(level_at_cell(ix, iz)) * STEP


# ====================================================================== Чанки

func _desired_set(cc: Vector2i, rad: int = -1) -> Dictionary:
	var want := {}
	var r: int = radius if rad < 0 else rad
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			want[Vector2i(cc.x + dx, cc.y + dz)] = true
	return want


## Чанки дополнительного закреплённого фокуса (например, место крушения, пока игрок в другом месте).
func _extra_desired() -> Dictionary:
	if _extra_center.x >= (1 << 18):
		return {}
	return _desired_set(_extra_center, _extra_radius)


## Закрепляет второй фокус окна (active=true) или снимает его (active=false).
func set_extra_focus(wx: float, wz: float, active: bool = true, radius_chunks: int = 2) -> void:
	var cc := Vector2i(1 << 19, 1 << 19)
	if active:
		cc = Vector2i(int(floorf(wx / CHUNK_M)), int(floorf(wz / CHUNK_M)))
	if cc != _extra_center or radius_chunks != _extra_radius:
		_extra_center = cc
		_extra_radius = radius_chunks
		_want_dirty = true


## Прямоугольник дополнительного фокуса (или пустой Rect2, если его нет).
func window_rect_extra() -> Rect2:
	if _extra_center.x >= (1 << 18):
		return Rect2(0.0, 0.0, 0.0, 0.0)
	var x0 := float(_extra_center.x - _extra_radius) * CHUNK_M
	var z0 := float(_extra_center.y - _extra_radius) * CHUNK_M
	var s := float(_extra_radius * 2 + 1) * CHUNK_M
	return Rect2(x0, z0, s, s)


## Есть ли уже построенный чанк земли под точкой (x, z)?
func has_chunk_at(wx: float, wz: float) -> bool:
	return chunks.has(Vector2i(int(floorf(wx / CHUNK_M)), int(floorf(wz / CHUNK_M))))


func _free_chunk(cc: Vector2i) -> void:
	if not chunks.has(cc):
		return
	var rec: Dictionary = chunks[cc]
	chunks.erase(cc)
	var body = rec.get("body")
	if body != null and is_instance_valid(body):
		body.queue_free()
	var root = rec.get("root")
	if root != null and is_instance_valid(root):
		root.queue_free()


func _rebuild_chunk(cc: Vector2i) -> void:
	_free_chunk(cc)
	_build_chunk(cc)


## Перестраивает окно чанков вокруг точки. sync=true — сразу все; иначе недостающие строятся по одному в кадре.
func update_focus(wx: float, wz: float, sync: bool = false, force: bool = false) -> void:
	var cx := int(floorf(wx / CHUNK_M))
	var cz := int(floorf(wz / CHUNK_M))
	var cc := Vector2i(cx, cz)
	if cc != _center or force or _want_dirty:
		# Гистерезис 3 м у границ чанка, чтобы не дёргать окно при ходьбе вдоль края.
		if not force and _center.x < (1 << 19) and cc != _center:
			var bx := float(_center.x) * CHUNK_M
			var bz := float(_center.y) * CHUNK_M
			if cc.x > _center.x and wx < (bx + CHUNK_M) + 3.0:
				cc.x = _center.x
			elif cc.x < _center.x and wx > bx - 3.0:
				cc.x = _center.x
			if cc.y > _center.y and wz < (bz + CHUNK_M) + 3.0:
				cc.y = _center.y
			elif cc.y < _center.y and wz > bz - 3.0:
				cc.y = _center.y
		if cc != _center or force or _want_dirty:
			_center = cc
			_want_dirty = false
			var want := _desired_set(cc)
			for key_e in _extra_desired().keys():
				want[key_e] = true
			for key in chunks.keys():
				if not want.has(key):
					_free_chunk(key)
			_pending.clear()
			for key in want.keys():
				if not chunks.has(key):
					_pending.append(key)
			_pending.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
				return (a - cc).length_squared() < (b - cc).length_squared())
			if sync:
				_build_pending_all()


## Срочно достраивает недостающие чанки в радиусе (м) вокруг точки (например, перед ударом самолёта),
## не трогая остальное окно.
func ensure_around(world_pos: Vector3, radius_m: float) -> void:
	var x0 := int(floorf((world_pos.x - radius_m) / CHUNK_M))
	var x1 := int(floorf((world_pos.x + radius_m) / CHUNK_M))
	var z0 := int(floorf((world_pos.z - radius_m) / CHUNK_M))
	var z1 := int(floorf((world_pos.z + radius_m) / CHUNK_M))
	for cz in range(z0, z1 + 1):
		for cx in range(x0, x1 + 1):
			var cc := Vector2i(cx, cz)
			if not chunks.has(cc):
				_build_chunk(cc)


func _build_pending_all() -> void:
	var guard := 0
	while not _pending.is_empty() and guard < 256:
		guard += 1
		var cc: Vector2i = _pending.pop_front()
		if chunks.has(cc):
			continue
		_build_chunk(cc)


func _process(_delta: float) -> void:
	if _pending.is_empty():
		return
	for i in _builds_per_frame:
		if _pending.is_empty():
			break
		var cc: Vector2i = _pending.pop_front()
		if chunks.has(cc):
			continue
		_build_chunk(cc)


## Прямоугольник окна (мировые x,z): позиция левого-верхнего угла и размер.
func window_rect() -> Rect2:
	var x0 := float(_center.x - radius) * CHUNK_M
	var z0 := float(_center.y - radius) * CHUNK_M
	var s := float(radius * 2 + 1) * CHUNK_M
	return Rect2(x0, z0, s, s)


func _local_mask_fn(mask_fn: Callable, wx: float, wz: float) -> float:
	return float(mask_fn.call(wx, wz))


func _build_chunk(cc: Vector2i) -> void:
	if chunks.has(cc):
		return
	ensure_assets()
	var N := CHUNK_CELLS
	var W := N + 2
	var ox_c := cc.x * N
	var oz_c := cc.y * N
	var oxm := float(cc.x) * CHUNK_M
	var ozm := float(cc.y) * CHUNK_M

	# 1. Грубая карта расстояний до занятых зон: отсчёты 1 м с запасом GRID_PAD вокруг чанка.
	var gx0 := oxm - GRID_PAD
	var gz0 := ozm - GRID_PAD
	var GN := GRID_N
	var gdist := PackedFloat32Array()
	gdist.resize(GN * GN)
	gdist.fill(FLAT_FAR + 1.0)
	var bx_lo := int(floorf(gx0 - FLAT_FAR - 1.0))
	var bx_hi := int(floorf(gx0 + float(GN) + FLAT_FAR + 1.0))
	var bz_lo := int(floorf(gz0 - FLAT_FAR - 1.0))
	var bz_hi := int(floorf(gz0 + float(GN) + FLAT_FAR + 1.0))
	for bz in range(bz_lo, bz_hi + 1):
		for bx in range(bx_lo, bx_hi + 1):
			if not occ.has(Vector2i(bx, bz)):
				continue
			var bcx := float(bx) + 0.5
			var bcz := float(bz) + 0.5
			var igx0 := maxi(0, int(floorf(bcx - FLAT_FAR - 1.0 - gx0)))
			var igx1 := mini(GN - 1, int(ceilf(bcx + FLAT_FAR + 1.0 - gx0)))
			var igz0 := maxi(0, int(floorf(bcz - FLAT_FAR - 1.0 - gz0)))
			var igz1 := mini(GN - 1, int(ceilf(bcz + FLAT_FAR + 1.0 - gz0)))
			for gz in range(igz0, igz1 + 1):
				var sz := gz0 + float(gz) + 0.5
				var ddz := maxf(0.0, absf(sz - bcz) - 0.5)
				if ddz > FLAT_FAR:
					continue
				var row := gz * GN
				for gx in range(igx0, igx1 + 1):
					var sx := gx0 + float(gx) + 0.5
					var ddx := maxf(0.0, absf(sx - bcx) - 0.5)
					var dd := sqrt(ddx * ddx + ddz * ddz)
					if dd < gdist[row + gx]:
						gdist[row + gx] = dd

	# 2. Уровни клеток чанка с рамкой в 1 клетку (для боковых граней и AO на стыках чанков).
	var lv := PackedInt32Array()
	lv.resize(W * W)
	var inv_span := 1.0 / (FLAT_FAR - FLAT_NEAR)
	var lv_flat := true
	for lz in range(-1, N + 1):
		var iz := oz_c + lz
		var wz := (float(iz) + 0.5) * CELL
		var fz := (wz - gz0) - 0.5
		var gz_i := clampi(int(floorf(fz)), 0, GN - 2)
		var tz := clampf(fz - float(gz_i), 0.0, 1.0)
		var row0 := gz_i * GN
		var row1 := row0 + GN
		for lx in range(-1, N + 1):
			var ix := ox_c + lx
			var key := Vector2i(ix, iz)
			if overrides.has(key):
				var ov := int(overrides[key])
				lv[(lx + 1) + (lz + 1) * W] = ov
				if ov != 0:
					lv_flat = false
				continue
			var wx := (float(ix) + 0.5) * CELL
			var fx := (wx - gx0) - 0.5
			var gx_i := clampi(int(floorf(fx)), 0, GN - 2)
			var tx := clampf(fx - float(gx_i), 0.0, 1.0)
			var d00 := gdist[row0 + gx_i]
			var d10 := gdist[row0 + gx_i + 1]
			var d01 := gdist[row1 + gx_i]
			var d11 := gdist[row1 + gx_i + 1]
			var dval := lerpf(lerpf(d00, d10, tx), lerpf(d01, d11, tx), tz)
			var mask := _smooth01((dval - FLAT_NEAR) * inv_span)
			var nl := _natural_level(wx, wz, mask)
			lv[(lx + 1) + (lz + 1) * W] = nl
			if nl != 0:
				lv_flat = false

	# 3. Меши: поверхность 0 — трава (верхние грани, включая пол воронок? нет — воронки в грунт),
	#    поверхность 1 — грунт (боковые срезы ступеней и дно воронок).
	var tv := PackedVector3Array()
	var tn := PackedVector3Array()
	var tc := PackedColorArray()
	var tuv := PackedVector2Array()
	var tt := PackedFloat32Array()
	var ti := PackedInt32Array()
	var sv := PackedVector3Array()
	var sn := PackedVector3Array()
	var sc := PackedColorArray()
	var suv := PackedVector2Array()
	var st := PackedFloat32Array()
	var si := PackedInt32Array()
	var cols := PackedVector3Array()
	var inv_tw := 1.0 / TEX_WORLD
	var inv_ts := 1.0 / TEX_WORLD_SIDE
	# Грубая сетка пятен травы (1 м): сухие/мшистые участки — билинейно на клетку (дёшево).
	var GN_P := 18
	var pgx0 := oxm - 2.0
	var pgz0 := ozm - 2.0
	var pdry := PackedFloat32Array()
	var pdamp := PackedFloat32Array()
	pdry.resize(GN_P * GN_P)
	pdamp.resize(GN_P * GN_P)
	for pz_i in GN_P:
		var pwz := pgz0 + float(pz_i) + 0.5
		for px_i in GN_P:
			var pwx := pgx0 + float(px_i) + 0.5
			var pa := _vnoise_np((pwx + 2.0) * 0.085, (pwz + 5.0) * 0.085, seed_val + 31)
			var pb := _vnoise_np((pwx + 9.0) * 0.21, (pwz + 1.0) * 0.21, seed_val + 37)
			var pk := (pz_i * GN_P) + px_i
			pdry[pk] = _smooth01((pa - 0.52) * 2.6)
			pdamp[pk] = _smooth01((0.44 - pa) * 2.4 + (pb - 0.5) * 0.4)
	for lz in range(N):
		var wz0 := ozm + float(lz) * CELL
		var wz1 := wz0 + CELL
		var iz := oz_c + lz
		for lx in range(N):
			var wx0 := oxm + float(lx) * CELL
			var wx1 := wx0 + CELL
			var ix := ox_c + lx
			var cidx := (lx + 1) + (lz + 1) * W
			var l: int = lv[cidx]
			var y1 := float(l) * STEP
			# Соседи в плоскости (для AO углов)
			var hl: int = lv[cidx - 1]
			var hr: int = lv[cidx + 1]
			var hd: int = lv[cidx - W]
			var hu: int = lv[cidx + W]
			var hdl: int = lv[cidx - W - 1]
			var hdr: int = lv[cidx - W + 1]
			var hul: int = lv[cidx + W - 1]
			var hur: int = lv[cidx + W + 1]
			# --- Тинт клетки: лёгкая вариация + крупные пятна (сухая трава / тёмный мох) из грубой сетки.
			var hv := _hash01(ix, iz, 911)
			var pfz := (wz0 - pgz0) - 0.5
			var pfzi := clampi(int(floorf(pfz)), 0, GN_P - 2)
			var ptz := clampf(pfz - float(pfzi), 0.0, 1.0)
			var pfx := (wx0 - pgx0) - 0.5
			var pfxi := clampi(int(floorf(pfx)), 0, GN_P - 2)
			var ptx := clampf(pfx - float(pfxi), 0.0, 1.0)
			var pk0 := pfzi * GN_P + pfxi
			var pk1 := pk0 + GN_P
			var dryk := lerpf(lerpf(pdry[pk0], pdry[pk0 + 1], ptx), lerpf(pdry[pk1], pdry[pk1 + 1], ptx), ptz)
			var dampk := lerpf(lerpf(pdamp[pk0], pdamp[pk0 + 1], ptx), lerpf(pdamp[pk1], pdamp[pk1 + 1], ptx), ptz)
			var bright := 0.86 + hv * 0.2 + (dampk - 0.5) * 0.12
			var cr := bright * (1.0 + dryk * 0.13 - dampk * 0.06)
			var cg := bright * (1.0 - dryk * 0.02 + dampk * 0.02)
			var cb := bright * (1.0 - dryk * 0.15 - dampk * 0.02)
			if l < 0:
				# Дно воронки — в грунтовую поверхность, с тёмным землистым оттенком.
				var dr := 0.78 + hv * 0.2
				var dg := 0.74 + hv * 0.2
				var db := 0.68 + hv * 0.2
				var nrm := Vector3(0, 1, 0)
				var b0 := sv.size()
				sv.append(Vector3(wx0, y1, wz1))
				sv.append(Vector3(wx1, y1, wz1))
				sv.append(Vector3(wx1, y1, wz0))
				sv.append(Vector3(wx0, y1, wz0))
				for k in 4:
					sn.append(nrm)
					st.append(1.0)
					st.append(0.0)
					st.append(0.0)
					st.append(1.0)
				sc.append(Color(dr, dg, db, 1.0))
				sc.append(Color(dr, dg, db, 1.0))
				sc.append(Color(dr, dg, db, 1.0))
				sc.append(Color(dr, dg, db, 1.0))
				suv.append(Vector2(wx0 * inv_ts, wz1 * inv_ts))
				suv.append(Vector2(wx1 * inv_ts, wz1 * inv_ts))
				suv.append(Vector2(wx1 * inv_ts, wz0 * inv_ts))
				suv.append(Vector2(wx0 * inv_ts, wz0 * inv_ts))
				si.append(b0)
				si.append(b0 + 2)
				si.append(b0 + 1)
				si.append(b0)
				si.append(b0 + 3)
				si.append(b0 + 2)
				cols.append(sv[b0]); cols.append(sv[b0 + 1]); cols.append(sv[b0 + 2])
				cols.append(sv[b0]); cols.append(sv[b0 + 2]); cols.append(sv[b0 + 3])
			else:
				# Угловое AO: сосед выше — угол темнее.
				var ao0 := 1.0
				var ao1 := 1.0
				var ao2 := 1.0
				var ao3 := 1.0
				if hl > l or hu > l:
					ao0 = 0.68 if (hl > l and hu > l) else 0.86
				elif hul > l:
					ao0 = 0.95
				if hr > l or hu > l:
					ao1 = 0.68 if (hr > l and hu > l) else 0.86
				elif hur > l:
					ao1 = 0.95
				if hr > l or hd > l:
					ao2 = 0.68 if (hr > l and hd > l) else 0.86
				elif hdr > l:
					ao2 = 0.95
				if hl > l or hd > l:
					ao3 = 0.68 if (hl > l and hd > l) else 0.86
				elif hdl > l:
					ao3 = 0.95
				var b1 := tv.size()
				tv.append(Vector3(wx0, y1, wz1))
				tv.append(Vector3(wx1, y1, wz1))
				tv.append(Vector3(wx1, y1, wz0))
				tv.append(Vector3(wx0, y1, wz0))
				for k in 4:
					tn.append(Vector3(0, 1, 0))
					tt.append(1.0); tt.append(0.0); tt.append(0.0); tt.append(1.0)
				tc.append(Color(cr * ao0, cg * ao0, cb * ao0, 1.0))
				tc.append(Color(cr * ao1, cg * ao1, cb * ao1, 1.0))
				tc.append(Color(cr * ao2, cg * ao2, cb * ao2, 1.0))
				tc.append(Color(cr * ao3, cg * ao3, cb * ao3, 1.0))
				tuv.append(Vector2(wx0 * inv_tw, wz1 * inv_tw))
				tuv.append(Vector2(wx1 * inv_tw, wz1 * inv_tw))
				tuv.append(Vector2(wx1 * inv_tw, wz0 * inv_tw))
				tuv.append(Vector2(wx0 * inv_tw, wz0 * inv_tw))
				ti.append(b1); ti.append(b1 + 2); ti.append(b1 + 1)
				ti.append(b1); ti.append(b1 + 3); ti.append(b1 + 2)
				cols.append(tv[b1]); cols.append(tv[b1 + 1]); cols.append(tv[b1 + 2])
				cols.append(tv[b1]); cols.append(tv[b1 + 2]); cols.append(tv[b1 + 3])
			# --- Боковые срезы ступеней (где сосед ниже): 4 направления.
			var soil_b := 0.84 + _hash01(ix, iz, 977) * 0.22
			if hl < l:
				var y0 := float(hl) * STEP
				var b := sv.size()
				var nrm := Vector3(-1, 0, 0)
				sv.append(Vector3(wx0, y0, wz0))
				sv.append(Vector3(wx0, y0, wz1))
				sv.append(Vector3(wx0, y1, wz1))
				sv.append(Vector3(wx0, y1, wz0))
				for k in 4:
					sn.append(nrm)
					st.append(0.0); st.append(0.0); st.append(1.0); st.append(1.0)
				sc.append(Color(soil_b * 0.72, soil_b * 0.7, soil_b * 0.68, 1.0))
				sc.append(Color(soil_b * 0.72, soil_b * 0.7, soil_b * 0.68, 1.0))
				sc.append(Color(soil_b * 0.97, soil_b * 0.95, soil_b * 0.92, 1.0))
				sc.append(Color(soil_b * 0.97, soil_b * 0.95, soil_b * 0.92, 1.0))
				suv.append(Vector2(wz0 * inv_ts, y0 * inv_ts))
				suv.append(Vector2(wz1 * inv_ts, y0 * inv_ts))
				suv.append(Vector2(wz1 * inv_ts, y1 * inv_ts))
				suv.append(Vector2(wz0 * inv_ts, y1 * inv_ts))
				si.append(b); si.append(b + 2); si.append(b + 1)
				si.append(b); si.append(b + 3); si.append(b + 2)
				cols.append(sv[b]); cols.append(sv[b + 1]); cols.append(sv[b + 2])
				cols.append(sv[b]); cols.append(sv[b + 2]); cols.append(sv[b + 3])
			if hr < l:
				var y0 := float(hr) * STEP
				var b := sv.size()
				var nrm := Vector3(1, 0, 0)
				sv.append(Vector3(wx1, y0, wz1))
				sv.append(Vector3(wx1, y0, wz0))
				sv.append(Vector3(wx1, y1, wz0))
				sv.append(Vector3(wx1, y1, wz1))
				for k in 4:
					sn.append(nrm)
					st.append(0.0); st.append(0.0); st.append(-1.0); st.append(1.0)
				sc.append(Color(soil_b * 0.72, soil_b * 0.7, soil_b * 0.68, 1.0))
				sc.append(Color(soil_b * 0.72, soil_b * 0.7, soil_b * 0.68, 1.0))
				sc.append(Color(soil_b * 0.97, soil_b * 0.95, soil_b * 0.92, 1.0))
				sc.append(Color(soil_b * 0.97, soil_b * 0.95, soil_b * 0.92, 1.0))
				suv.append(Vector2(wz1 * inv_ts, y0 * inv_ts))
				suv.append(Vector2(wz0 * inv_ts, y0 * inv_ts))
				suv.append(Vector2(wz0 * inv_ts, y1 * inv_ts))
				suv.append(Vector2(wz1 * inv_ts, y1 * inv_ts))
				si.append(b); si.append(b + 2); si.append(b + 1)
				si.append(b); si.append(b + 3); si.append(b + 2)
				cols.append(sv[b]); cols.append(sv[b + 1]); cols.append(sv[b + 2])
				cols.append(sv[b]); cols.append(sv[b + 2]); cols.append(sv[b + 3])
			if hd < l:
				var y0 := float(hd) * STEP
				var b := sv.size()
				var nrm := Vector3(0, 0, -1)
				sv.append(Vector3(wx1, y0, wz0))
				sv.append(Vector3(wx0, y0, wz0))
				sv.append(Vector3(wx0, y1, wz0))
				sv.append(Vector3(wx1, y1, wz0))
				for k in 4:
					sn.append(nrm)
					st.append(0.0); st.append(0.0); st.append(-1.0); st.append(1.0)
				sc.append(Color(soil_b * 0.72, soil_b * 0.7, soil_b * 0.68, 1.0))
				sc.append(Color(soil_b * 0.72, soil_b * 0.7, soil_b * 0.68, 1.0))
				sc.append(Color(soil_b * 0.97, soil_b * 0.95, soil_b * 0.92, 1.0))
				sc.append(Color(soil_b * 0.97, soil_b * 0.95, soil_b * 0.92, 1.0))
				suv.append(Vector2(wx1 * inv_ts, y0 * inv_ts))
				suv.append(Vector2(wx0 * inv_ts, y0 * inv_ts))
				suv.append(Vector2(wx0 * inv_ts, y1 * inv_ts))
				suv.append(Vector2(wx1 * inv_ts, y1 * inv_ts))
				si.append(b); si.append(b + 2); si.append(b + 1)
				si.append(b); si.append(b + 3); si.append(b + 2)
				cols.append(sv[b]); cols.append(sv[b + 1]); cols.append(sv[b + 2])
				cols.append(sv[b]); cols.append(sv[b + 2]); cols.append(sv[b + 3])
			if hu < l:
				var y0 := float(hu) * STEP
				var b := sv.size()
				var nrm := Vector3(0, 0, 1)
				sv.append(Vector3(wx0, y0, wz1))
				sv.append(Vector3(wx1, y0, wz1))
				sv.append(Vector3(wx1, y1, wz1))
				sv.append(Vector3(wx0, y1, wz1))
				for k in 4:
					sn.append(nrm)
					st.append(0.0); st.append(0.0); st.append(1.0); st.append(1.0)
				sc.append(Color(soil_b * 0.72, soil_b * 0.7, soil_b * 0.68, 1.0))
				sc.append(Color(soil_b * 0.72, soil_b * 0.7, soil_b * 0.68, 1.0))
				sc.append(Color(soil_b * 0.97, soil_b * 0.95, soil_b * 0.92, 1.0))
				sc.append(Color(soil_b * 0.97, soil_b * 0.95, soil_b * 0.92, 1.0))
				suv.append(Vector2(wx0 * inv_ts, y0 * inv_ts))
				suv.append(Vector2(wx1 * inv_ts, y0 * inv_ts))
				suv.append(Vector2(wx1 * inv_ts, y1 * inv_ts))
				suv.append(Vector2(wx0 * inv_ts, y1 * inv_ts))
				si.append(b); si.append(b + 2); si.append(b + 1)
				si.append(b); si.append(b + 3); si.append(b + 2)
				cols.append(sv[b]); cols.append(sv[b + 1]); cols.append(sv[b + 2])
				cols.append(sv[b]); cols.append(sv[b + 2]); cols.append(sv[b + 3])

	# 4. Собираем ArrayMesh и узел чанка.
	if tv.is_empty() and sv.is_empty():
		return
	var mesh := ArrayMesh.new()
	if not tv.is_empty():
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = tv
		arr[Mesh.ARRAY_NORMAL] = tn
		arr[Mesh.ARRAY_COLOR] = tc
		arr[Mesh.ARRAY_TEX_UV] = tuv
		arr[Mesh.ARRAY_TANGENT] = tt
		arr[Mesh.ARRAY_INDEX] = ti
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _mat_top)
	if not sv.is_empty():
		var arr2 := []
		arr2.resize(Mesh.ARRAY_MAX)
		arr2[Mesh.ARRAY_VERTEX] = sv
		arr2[Mesh.ARRAY_NORMAL] = sn
		arr2[Mesh.ARRAY_COLOR] = sc
		arr2[Mesh.ARRAY_TEX_UV] = suv
		arr2[Mesh.ARRAY_TANGENT] = st
		arr2[Mesh.ARRAY_INDEX] = si
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr2)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _mat_side)

	var root := Node3D.new()
	root.name = "TerrainChunk_%d_%d" % [cc.x, cc.y]
	# Вершины и коллизия уже в мировых координатах чанка — узлы стоят в начале координат.
	root.position = Vector3.ZERO
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mi)
	add_child(root)

	var cs := CollisionShape3D.new()
	if lv_flat:
		# Полностью ровный чанк — один бокс вместо тримеша (быстрее строится и дешевле для физики).
		var bs := BoxShape3D.new()
		bs.size = Vector3(CHUNK_M, 1.0, CHUNK_M)
		cs.shape = bs
		cs.position = Vector3(oxm + CHUNK_M * 0.5, -0.5, ozm + CHUNK_M * 0.5)
	else:
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(cols)
		cs.shape = shape
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_child(cs)
	body.position = Vector3.ZERO
	add_child(body)
	chunks[cc] = {"root": root, "body": body}


# ====================================================================== Разрушение земли (крушение самолёта)

## Выгрызает воронку в земле: опускает уровни клеток, приподнимает бровку и перестраивает задетые чанки.
## Возвращает {"cells": сколько клеток изменено, "samples": [{pos: Vector3, depth: int, lvl: int}]}.
func shatter_world(world_pos: Vector3, radius: float, depth_levels: int = 4, seed_i: int = 1, ensure := true, rebuild := true) -> Dictionary:
	# Гарантируем, что земля вокруг точки уже построена (иначе воронка будет в пустоте).
	if ensure:
		ensure_around(world_pos, radius + 1.5)
	var ccx := int(floorf(world_pos.x / CELL))
	var ccz := int(floorf(world_pos.z / CELL))
	var rc := int(ceilf(radius / CELL * 1.14))
	var r2 := radius * radius
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i * 7919 + 13
	var touched := {}
	var changed := 0
	var samples: Array = []
	for dz in range(-rc, rc + 1):
		for dx in range(-rc, rc + 1):
			var wx := (float(ccx + dx) + 0.5) * CELL
			var wz := (float(ccz + dz) + 0.5) * CELL
			var ddx := wx - world_pos.x
			var ddz := wz - world_pos.z
			var d2 := ddx * ddx + ddz * ddz
			var lim := radius * 1.13
			if d2 > lim * lim:
				continue
			var ix := ccx + dx
			var iz := ccz + dz
			var key := Vector2i(ix, iz)
			var base: int = level_at_cell(ix, iz)
			var dn := sqrt(d2) / radius
			var newl := base
			if dn <= 1.0:
				var fall := 1.0 - dn * dn
				var nz := _hash01(ix, iz, 3300 + seed_i)
				var dl := int(round(float(depth_levels) * fall * (0.55 + 0.45 * fall) + (nz - 0.5) * 1.2))
				if dl < 1:
					dl = 1 if dn < 0.55 else 0
				newl = maxi(MIN_LEVEL, base - dl)
			else:
				# Бровка: часть грунта выброшена наружу и приподнята.
				if _hash01(ix, iz, 3400 + seed_i) > 0.45:
					newl = mini(MAX_LEVEL + 1, base + 1)
			if newl != base:
				overrides[key] = newl
				changed += 1
				touched[Vector2i(floori(float(ix) / float(CHUNK_CELLS)), floori(float(iz) / float(CHUNK_CELLS)))] = true
				if newl < base and dn < 0.95:
					samples.append({"pos": Vector3(wx, (float(maxi(base, 0)) + 0.3) * STEP, wz), "depth": base - newl, "lvl": newl, "d": dn})
	if rebuild:
		for ck in touched.keys():
			_rebuild_chunk(ck)
	return {"cells": changed, "samples": samples, "touched": touched.keys()}


## Перестраивает список задетых чанков (после серии воронок с rebuild = false).
func rebuild_chunks(list: Array) -> void:
	var seen := {}
	for ck in list:
		var c2: Vector2i = ck
		if seen.has(c2):
			continue
		seen[c2] = true
		_rebuild_chunk(c2)
