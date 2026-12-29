class_name PropKit
extends RefCounted
## Материалы и примитивы для мебели и реквизита.
## Текстуры 32×32 — мягкий процедурный шум (дерево, ткань, металл, экран) с
## линейной фильтрацией: без крупных «пикселей» и без эффекта Minecraft.

static var _mat_cache: Dictionary = {}


static func _hash01(x: int, y: int, seed: int) -> float:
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
	return lerpf(lerpf(_hash01(x0, y0, seed), _hash01(x1, y0, seed), tx), lerpf(_hash01(x0, y1, seed), _hash01(x1, y1, seed), tx), ty)


static func _make_pixels(base: Color, pattern: String) -> Image:
	var size := 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var s := 0
	for ch in pattern:
		s = (s * 31 + ch.unicode_at(0)) & 0xffff
	for y in size:
		for x in size:
			var u := float(x) / float(size)
			var v := float(y) / float(size)
			var fine := _hash01(x, y, s) - 0.5
			var c := base
			match pattern:
				"wood":
					var n := _vnoise(u * 3.0, v * 12.0, 64, s) * 0.6 + _vnoise(u * 6.0, v * 24.0, 64, s + 3) * 0.4
					var k := 0.86 + n * 0.24 + fine * 0.06
					var seam := 0.22 if (y % 8 == 7) else 0.0
					c = Color(base.r * k, base.g * k, base.b * k).darkened(seam)
				"wood_v":
					var n2 := _vnoise(u * 12.0, v * 3.0, 64, s) * 0.6 + _vnoise(u * 24.0, v * 6.0, 64, s + 3) * 0.4
					var k2 := 0.86 + n2 * 0.24 + fine * 0.06
					var seam2 := 0.22 if (x % 8 == 7) else 0.0
					c = Color(base.r * k2, base.g * k2, base.b * k2).darkened(seam2)
				"fabric":
					var weave := _vnoise(u * 16.0, v * 16.0, 32, s) * 0.65 + _vnoise(u * 4.0, v * 4.0, 32, s + 5) * 0.35
					var kf := 0.86 + weave * 0.22 + (0.015 if (x + y) % 2 == 0 else -0.015) + fine * 0.03
					c = Color(base.r * kf, base.g * kf, base.b * kf)
				"metal":
					var brush := _vnoise(u * 2.0, v * 16.0, 64, s) * 0.7 + _vnoise(u * 4.0, v * 32.0, 64, s + 3) * 0.3
					var km := 0.86 + brush * 0.26 + fine * 0.04
					c = Color(base.r * km, base.g * km, base.b * km)
				"screen":
					# Тёмный экран с мягкими цветными блоками трансляции.
					var bg := Color(0.025, 0.04, 0.065).lerp(Color(0.05, 0.09, 0.14), v)
					c = bg
					if x >= 2 and x <= 29 and y >= 3 and y <= 28:
						c = Color(0.07, 0.17, 0.24).lerp(Color(0.1, 0.26, 0.34), 1.0 - v)
						if y >= 8 and y <= 15 and x >= 5 and x <= 26:
							var pk := 0.82 + 0.18 * sin(u * 9.0 + v * 4.0)
							c = Color(0.82 * pk, 0.32 * pk, 0.5 * pk)
						if y >= 17 and y <= 20 and x >= 5 and x <= 21:
							c = Color(0.84, 0.72, 0.36)
						if y >= 22 and y <= 25 and x >= 5 and x <= 15:
							c = Color(0.28, 0.62, 0.68)
						# блик
						if x >= 23 and x <= 25 and y >= 6 and y <= 12:
							c = c.lightened(0.32)
				"glow":
					var kg := 0.88 + _vnoise(u * 8.0, v * 8.0, 32, s) * 0.2 + fine * 0.05
					c = Color(base.r * kg, base.g * kg, base.b * kg)
				"tile":
					var kt := 0.9 + _vnoise(u * 8.0, v * 8.0, 32, s) * 0.16 + fine * 0.04
					c = Color(base.r * kt, base.g * kt, base.b * kt).darkened(0.2 if (x % 16 == 15 or y % 16 == 15) else 0.0)
				"crate":
					var n3 := _vnoise(u * 4.0, v * 12.0, 64, s) * 0.65 + fine * 0.35
					var kc := 0.85 + n3 * 0.26
					c = Color(base.r * kc, base.g * kc, base.b * kc).darkened(0.24 if (y % 8 == 7 or x % 16 == 15) else 0.0)
				_:
					var kn := 0.88 + _vnoise(u * 8.0, v * 8.0, 32, s) * 0.18 + fine * 0.07
					c = Color(base.r * kn, base.g * kn, base.b * kn)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return img


static func mat(color: Color, pattern: String = "noise") -> StandardMaterial3D:
	var key := "%s_%s" % [pattern, color.to_html(true)]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(_make_pixels(color, pattern))
	m.roughness = 0.86
	m.metallic = 0.0
	m.metallic_specular = 0.4
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.texture_repeat = true
	m.uv1_scale = Vector3(1, 1, 1)
	match pattern:
		"metal":
			m.roughness = 0.34
			m.metallic = 0.72
			m.metallic_specular = 0.6
			m.uv1_scale = Vector3(1.5, 1.5, 1.0)
		"screen":
			m.roughness = 0.2
			m.emission_enabled = true
			m.emission_texture = m.albedo_texture
			m.emission = Color(0.85, 0.85, 0.85)
			m.emission_energy_multiplier = 0.36
		"glow":
			# Светящиеся детали (лампы, LED, подсветка) чуть выше порога Bloom — дают мягкий тёплый ореол.
			m.roughness = 0.5
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = 1.35
		"wood", "wood_v", "fabric", "crate":
			m.roughness = 0.82 if pattern != "fabric" else 0.95
			m.uv1_scale = Vector3(1.8, 1.8, 1.0)
		"tile":
			m.roughness = 0.5
		_:
			m.roughness = 0.88
	_mat_cache[key] = m
	return m


static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, pattern: String = "noise", rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat(color, pattern)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func cyl(parent: Node3D, radius_top: float, radius_bottom: float, height: float, pos: Vector3, color: Color, pattern: String = "metal", rot: Vector3 = Vector3.ZERO, segments: int = 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius_top
	mesh.bottom_radius = radius_bottom
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 0
	mi.mesh = mesh
	mi.material_override = mat(color, pattern)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func sphere(parent: Node3D, radius: float, pos: Vector3, color: Color, pattern: String = "noise", scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 14
	mesh.rings = 7
	mi.mesh = mesh
	mi.material_override = mat(color, pattern)
	mi.position = pos
	mi.scale = scale
	parent.add_child(mi)
	return mi
