extends Node
## Процедурный 3D-рендер иконок Stream Breaker: «крупный экшен-кадр» — воксельная стена,
## кувалда, разлёт кубов, 3 варианта. Рендерит через SubViewport 1024x1024 (Forward+, MSAA, glow).
## Запуск:  Godot.exe --path <эта папка>          (все варианты)
##          SB_ICON_VARIANT=a Godot.exe --path <эта папка>   (один вариант)

const OUT_DIR := "C:/Projects/Stream Breaker/docs/icons/candidates/"
const RES := 1024

var rng := RandomNumberGenerator.new()
var _box_mesh: BoxMesh


func _ready() -> void:
	var which := OS.get_environment("SB_ICON_VARIANT")
	var names: Array = ["a", "b", "c"]
	if which != "":
		names = which.split(",")
	for v in names:
		var key := str(v).unicode_at(0)
		rng.seed = 1000 + key * 7
		await _render(str(v))
	get_tree().quit()


func _render(v: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(RES, RES)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var world := Node3D.new()
	world.name = "World"
	vp.add_child(world)
	match v:
		"a":
			_build_a(world)
		"b":
			_build_b(world)
		"c":
			_build_c(world)
		"ha":
			_build_h(world, 0)
		"hb":
			_build_h(world, 1)
		"hc":
			_build_h(world, 2)
		"had":
			_build_h(world, 3)
	for i in 8:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	var path := OUT_DIR + ("3d_house2_" + v.substr(1) + ".png" if v.begins_with("h") else "3d_action_" + v + ".png")
	img.save_png(path)
	print("SAVED ", path, " ", img.get_size())
	vp.queue_free()
	await get_tree().process_frame


# ============================================================================ материалы

func _m(col: Color, rough := 0.85, metal := 0.0, emis: Color = Color.BLACK, e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if e > 0.0:
		m.emission_enabled = true
		m.emission = emis
		m.emission_energy_multiplier = e
	return m


func _simple(cols: Array, rough := 0.85, metal := 0.0) -> Array:
	var out: Array = []
	for c in cols:
		out.append(_m(c, rough, metal))
	return out


func _glow(col: Color, emis: Color, e: float) -> StandardMaterial3D:
	return _m(col, 0.4, 0.0, emis, e)


# ============================================================================ примитивы

func _box_node(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, bas := Basis.IDENTITY) -> MeshInstance3D:
	if _box_mesh == null:
		_box_mesh = BoxMesh.new()
		_box_mesh.size = Vector3.ONE
	var mi := MeshInstance3D.new()
	mi.mesh = _box_mesh
	mi.material_override = mat
	mi.transform = Transform3D(Basis(bas.x * size.x, bas.y * size.y, bas.z * size.z), pos)
	parent.add_child(mi)
	return mi


func _sphere_node(parent: Node3D, pos: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


# ============================================================================ окружение / свет / камера

func _make_env(top: Color, horizon: Color, ground: Color, ambient: Color, ambient_e := 0.45,
		glow_e := 0.5, exposure := 0.9, sat := 1.15, contrast := 1.06) -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = top
	sm.sky_horizon_color = horizon
	sm.sky_curve = 0.1
	sm.ground_bottom_color = ground
	sm.ground_horizon_color = horizon
	sm.sun_angle_max = 2.0
	sm.sky_energy_multiplier = 1.0
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = ambient_e
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = exposure
	env.tonemap_white = 1.0
	env.glow_enabled = true
	env.glow_intensity = glow_e
	env.glow_strength = 1.0
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 0.9
	env.glow_hdr_scale = 1.6
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.ssao_enabled = true
	env.ssao_radius = 0.9
	env.ssao_intensity = 1.8
	env.adjustment_enabled = true
	env.adjustment_saturation = sat
	env.adjustment_contrast = contrast
	env.adjustment_brightness = 1.0
	return env


func _add_env(world: Node3D, env: Environment) -> void:
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)


func _dir_light(parent: Node3D, from: Vector3, to: Vector3, col: Color, energy: float, shadow := false) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	parent.add_child(l)
	var dir := (to - from).normalized()
	var up := Vector3.UP if absf(dir.y) < 0.97 else Vector3.RIGHT
	l.look_at_from_position(from, to, up)
	l.light_color = col
	l.light_energy = energy
	l.shadow_enabled = shadow
	l.directional_shadow_max_distance = 45.0
	l.shadow_blur = 1.4
	return l


func _omni(parent: Node3D, pos: Vector3, col: Color, energy: float, rng_m: float, atten := 1.3) -> OmniLight3D:
	var o := OmniLight3D.new()
	parent.add_child(o)
	o.position = pos
	o.light_color = col
	o.light_energy = energy
	o.omni_range = rng_m
	o.omni_attenuation = atten
	return o


func _camera(parent: Node3D, pos: Vector3, target: Vector3, fov: float, dof_far := 0.0) -> Camera3D:
	var cam := Camera3D.new()
	parent.add_child(cam)
	cam.fov = fov
	cam.near = 0.05
	cam.far = 250.0
	cam.look_at_from_position(pos, target, Vector3.UP)
	if dof_far > 0.0:
		var attr := CameraAttributesPractical.new()
		attr.dof_blur_far_enabled = true
		attr.dof_blur_far_distance = dof_far
		attr.dof_blur_far_transition = dof_far * 0.7
		attr.dof_blur_amount = 0.05
		cam.attributes = attr
	cam.current = true
	return cam


# ============================================================================ стена

func _make_hole(cx: float, cy: float, rx: float, ry: float, phase := 0.0, falloff := 0.72, min_iz := 0) -> Callable:
	return func(lx: float, ly: float, iz: int) -> bool:
		if iz < min_iz:
			return false
		var dx := lx - cx
		var dy := ly - cy
		var th := atan2(dy / ry, dx / rx)
		var k := 1.0 + 0.15 * sin(3.0 * th + phase) + 0.09 * sin(5.0 * th + 1.7 + phase) + 0.05 * sin(9.0 * th + 0.4)
		var rr := sqrt((dx / rx) * (dx / rx) + (dy / ry) * (dy / ry))
		return rr < k * pow(falloff, float(iz))


## basis: x — вдоль стены, y — вверх, z — наружу (к камере). origin — центр нижней грани внешнего слоя.
func _build_wall(parent: Node3D, origin: Vector3, basis: Basis, nx: int, ny: int, nz: int, cell: float,
		mats: Array, hole: Callable, seed_v: int, gap := 0.93, win := {}, win_mats: Array = []) -> void:
	for iz in range(nz):
		for iy in range(ny):
			for ix in range(nx):
				var lx := (ix - (nx - 1) * 0.5) * cell
				var ly := (iy + 0.5) * cell
				if hole.call(lx, ly, iz):
					continue
				var lz := -iz * cell
				var mat: Material
				if not win.is_empty() and iz == 0 and ix >= int(win["x0"]) and ix < int(win["x0"]) + int(win["w"]) \
						and iy >= int(win["y0"]) and iy < int(win["y0"]) + int(win["h"]):
					var wi: int = (ix - int(win["x0"])) + (iy - int(win["y0"])) * 3
					mat = win_mats[wi % win_mats.size()]
				else:
					var h := (ix * 73856093 + iy * 19349663 + iz * 83492791 + seed_v * 2654435761) & 0x7fffffff
					mat = mats[h % mats.size()]
				var s := cell * gap * rng.randf_range(0.95, 1.0)
				var pj := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 0.4)) * cell * 0.012
				var rj := Basis.from_euler(Vector3(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03)))
				_box_node(parent, origin + basis * Vector3(lx, ly, lz) + pj, Vector3(s, s, s), mat, basis * rj)


func _window_frame(parent: Node3D, c: Vector3, zf: float, wc: int, hc: int, cell: float, frame: Material, sill: Material) -> void:
	# c — мировой центр окна (x, y); рама и переплёт выступают из стены
	var w := wc * cell
	var h := hc * cell
	_box_node(parent, Vector3(c.x, c.y, zf), Vector3(0.14, h, 0.12), frame)
	_box_node(parent, Vector3(c.x, c.y, zf), Vector3(w, 0.14, 0.12), frame)
	_box_node(parent, Vector3(c.x, c.y + h * 0.5 + 0.04, zf), Vector3(w + 0.34, 0.16, 0.16), frame)
	_box_node(parent, Vector3(c.x, c.y - h * 0.5 - 0.04, zf), Vector3(w + 0.34, 0.16, 0.16), frame)
	_box_node(parent, Vector3(c.x - w * 0.5 - 0.04, c.y, zf), Vector3(0.16, h + 0.1, 0.16), frame)
	_box_node(parent, Vector3(c.x + w * 0.5 + 0.04, c.y, zf), Vector3(0.16, h + 0.1, 0.16), frame)
	_box_node(parent, Vector3(c.x, c.y - h * 0.5 - 0.2, zf + 0.12), Vector3(w + 0.6, 0.14, 0.38), sill)


# ============================================================================ трещины

func _add_cracks(parent: Node3D, origin: Vector3, basis: Basis, z_face: float, center: Vector2, hole_r: float,
		count: int, glow_mats: Array, bright: Material, grow := 1.0, bounds := Rect2(-99, -99, 198, 198)) -> void:
	for i in range(count):
		var ang := TAU * (float(i) + rng.randf_range(-0.22, 0.22)) / float(count)
		var len_tot := rng.randf_range(1.1, 2.2) * hole_r * grow
		var pos := center + Vector2(cos(ang), sin(ang)) * hole_r * 0.80
		var cur := ang
		var sz := 0.17 * grow
		var nsteps := int(len_tot / (0.17 * grow))
		for s in range(nsteps):
			cur += rng.randf_range(-0.42, 0.42)
			cur = lerp_angle(cur, ang, 0.22)
			pos += Vector2(cos(cur), sin(cur)) * 0.17 * grow
			if not bounds.has_point(pos) or pos.y < 0.15:
				break
			var ti := float(s) / float(maxi(nsteps - 1, 1))
			var s2 := sz * lerpf(1.0, 0.45, ti)
			var m: Material = bright if (s % 5 == 2) else glow_mats[(i + s) % glow_mats.size()]
			var b := Basis.from_euler(Vector3(0, 0, cur))
			_box_node(parent, origin + basis * Vector3(pos.x, pos.y, z_face), Vector3(s2 * 1.15, s2 * 0.85, 0.08), m, basis * b)
			if s == int(nsteps * 0.4) and rng.randf() < 0.8:
				var bcur := cur + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(0.6, 1.0)
				var bpos := pos
				for k in range(rng.randi_range(2, 4)):
					bcur += rng.randf_range(-0.3, 0.3)
					bpos += Vector2(cos(bcur), sin(bcur)) * 0.17 * grow
					if not bounds.has_point(bpos) or bpos.y < 0.12:
						break
					_box_node(parent, origin + basis * Vector3(bpos.x, bpos.y, z_face), Vector3(sz * 0.8, sz * 0.62, 0.08),
						glow_mats[0], basis * Basis.from_euler(Vector3(0, 0, bcur)))


# ============================================================================ обломки и искры

func _debris(parent: Node3D, origin: Vector3, basis: Basis, impact: Vector3, wall_mats: Array, wall_cols: Array,
		glow_mats: Array, count: int, spread: Vector2, bias: Vector3, dmin: float, dmax: float,
		smin: float, smax: float, trail := true, dark: Material = null) -> void:
	for i in range(count):
		var d := Vector3(rng.randf_range(-spread.x, spread.x), rng.randf_range(-spread.y, spread.y), rng.randf_range(-0.25, 0.45))
		var dir := (bias + d).normalized()
		if dir.z < 0.12:
			dir.z = rng.randf_range(0.15, 0.5)
			dir = dir.normalized()
		var t := pow(rng.randf(), 1.5)
		var dist := lerpf(dmin, dmax, t)
		var pos := impact + dir * dist
		var s := clampf(lerpf(smax, smin, t * rng.randf()), smin, smax)
		var pick := rng.randf()
		var mat: Material
		var col: Color
		if pick < 0.07 and dark != null:
			mat = dark
			col = Color(0.3, 0.33, 0.42)
		elif pick < 0.13:
			mat = glow_mats[rng.randi_range(0, glow_mats.size() - 1)]
			col = Color(0.6, 0.95, 1.0)
			s *= 0.62
		else:
			var k := rng.randi_range(0, wall_mats.size() - 1)
			mat = wall_mats[k]
			col = wall_cols[k]
		var rb := Basis.from_euler(Vector3(rng.randf_range(-PI, PI), rng.randf_range(-PI, PI), rng.randf_range(-PI, PI)))
		var sz := Vector3(s * rng.randf_range(0.85, 1.1), s * rng.randf_range(0.85, 1.1), s * rng.randf_range(0.85, 1.1))
		_box_node(parent, origin + basis * pos, sz, mat, basis * rb)
		if trail and s > smin * 1.25 and rng.randf() < 0.55:
			var tb := Basis(Quaternion(Vector3.RIGHT, dir))
			var tm := StandardMaterial3D.new()
			tm.albedo_color = Color(col.r, col.g, col.b, 0.2)
			tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			var tlen := s * rng.randf_range(2.0, 3.4)
			_box_node(parent, origin + basis * (pos - dir * (tlen * 0.5 + s * 0.3)), Vector3(tlen, s * 0.5, s * 0.5), tm, basis * tb)


func _sparks(parent: Node3D, origin: Vector3, basis: Basis, impact: Vector3, mats: Array, count: int,
		dmin: float, dmax: float, bias: Vector3, spread: float) -> void:
	for i in range(count):
		var d := Vector3(rng.randf_range(-spread, spread), rng.randf_range(-spread, spread), rng.randf_range(-0.2, 0.6))
		var dir := (bias + d).normalized()
		if dir.z < 0.05:
			continue
		var dist := rng.randf_range(dmin, dmax)
		var s := rng.randf_range(0.04, 0.09)
		var p := impact + dir * dist
		var rb := Basis.from_euler(Vector3(rng.randf_range(0, PI), rng.randf_range(0, PI), 0))
		_box_node(parent, origin + basis * p, Vector3(s, s, s), mats[rng.randi_range(0, mats.size() - 1)], basis * rb)


# ============================================================================ кувалда + вспышка

## P — точка удара на внешней грани стены; n — нормаль стены наружу; handle_dir — куда уходит рукоять.
func _build_hammer(world: Node3D, P: Vector3, n: Vector3, handle_dir: Vector3, cfg: Dictionary) -> Node3D:
	var hl: float = cfg.get("head_len", 2.3)
	var hh: float = cfg.get("head_h", 0.85)
	var hd: float = cfg.get("head_d", 0.85)
	var cap: float = cfg.get("cap", 0.38)
	var hlen: float = cfg.get("handle_len", 4.6)
	var hw: float = cfg.get("handle_w", 0.32)
	var steel_m: Material = cfg["steel"]
	var steel_l: Material = cfg["steel_l"]
	var steel_d: Material = cfg["steel_d"]
	var wood: Material = cfg["wood"]
	var wood_l: Material = cfg["wood_l"]
	var wrap: Material = cfg["wrap"]

	var y_ax := (-handle_dir).normalized()
	var x_ax := (n - y_ax * n.dot(y_ax)).normalized()
	var z_ax := x_ax.cross(y_ax).normalized()
	var b := Basis(x_ax, y_ax, z_ax)
	var center := P + n * (hl * 0.5 - 0.06)
	var node := Node3D.new()
	node.name = "Hammer"
	node.transform = Transform3D(b, center)
	world.add_child(node)

	# головка: центральный блок + ударные щёки + тёмные швы
	_box_node(node, Vector3.ZERO, Vector3(hl - cap * 2.0 + 0.08, hh, hd), steel_m)
	for sx in [-1.0, 1.0]:
		_box_node(node, Vector3(sx * (hl * 0.5 - cap * 0.5), 0, 0), Vector3(cap, hh * 1.16, hd * 1.16), steel_l if sx > 0.0 else steel_m)
		_box_node(node, Vector3(sx * (hl * 0.5 - cap - 0.05), 0, 0), Vector3(0.1, hh * 1.08, hd * 1.08), steel_d)
	# светлая полоса-блик и тёмная нижняя кромка (локальная Z)
	_box_node(node, Vector3(-hl * 0.06, 0, hd * 0.5 + 0.02), Vector3(hl * 0.5, hh * 0.2, 0.06), steel_l)
	_box_node(node, Vector3(0, 0, -hd * 0.5 - 0.015), Vector3(hl - cap * 2.0, hh * 0.28, 0.05), steel_d)
	# рукоять + блик + обмотка
	var hy := -(hh * 0.5 + hlen * 0.5 - 0.15)
	_box_node(node, Vector3(0, hy, 0), Vector3(hw, hlen, hw), wood)
	_box_node(node, Vector3(0, hy, hw * 0.5 + 0.012), Vector3(hw * 0.34, hlen * 0.94, 0.04), wood_l)
	_box_node(node, Vector3(0, -(hh * 0.5 + 0.45), 0), Vector3(hw * 1.22, 0.32, hw * 1.22), wrap)
	var endy := hy - hlen * 0.5
	for k in range(3):
		_box_node(node, Vector3(0, endy + 0.5 + k * 0.26, 0), Vector3(hw * 1.2, 0.13, hw * 1.2), wrap)
	_box_node(node, Vector3(0, endy + 0.09, 0), Vector3(hw * 1.5, 0.22, hw * 1.5), steel_d)
	return node


## Вспышка в точке удара: звезда лучей в плоскости стены (из-под головки кувалды) + светящееся ядро.
func _add_flash(world: Node3D, hammer: Node3D, hl: float, hh: float, cyan: Material, white: Material) -> void:
	var bn := hammer.transform.basis
	var P := hammer.transform.origin - bn.x * (hl * 0.5 - 0.06) + bn.x * 0.06
	var fnode := Node3D.new()
	fnode.transform = Transform3D(bn, P)
	world.add_child(fnode)
	_sphere_node(fnode, Vector3.ZERO, hh * 0.4, white)
	var dirs := [0.0, PI * 0.25, PI * 0.5, PI * 0.75]
	for j in range(dirs.size()):
		var a: float = dirs[j]
		var diag: bool = (j % 2) == 1
		for sgn in [-1.0, 1.0]:
			var dv: Vector2 = Vector2(cos(a), sin(a)) * float(sgn)
			var b := Basis(Vector3(1, 0, 0), Vector3(0, dv.x, dv.y), Vector3(0, -dv.y, dv.x))
			var r_in := 0.5 * hh
			var r_out := hh * (1.5 if diag else 1.95)
			var ln := r_out - r_in
			var th := 0.16 if diag else 0.22
			_box_node(fnode, Vector3(0.0, dv.x * (r_in + ln * 0.5), dv.y * (r_in + ln * 0.5)), Vector3(0.08, ln, th), cyan, b)
			_box_node(fnode, Vector3(0.0, dv.x * (r_out + ln * 0.26), dv.y * (r_out + ln * 0.26)), Vector3(0.08, ln * 0.52, th * 0.55), cyan, b)


# ============================================================================ декор

func _stars(parent: Node3D, count: int, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float,
		mats: Array, smin: float, smax: float) -> void:
	for i in range(count):
		var p := Vector3(rng.randf_range(x0, x1), rng.randf_range(y0, y1), rng.randf_range(z0, z1))
		var s := rng.randf_range(smin, smax)
		var rb := Basis.from_euler(Vector3(rng.randf_range(0, 1.0), rng.randf_range(0, 1.0), rng.randf_range(0, 3.0)))
		_box_node(parent, p, Vector3(s, s, s), mats[rng.randi_range(0, mats.size() - 1)], rb)


func _ground(parent: Node3D, x0: int, x1: int, z0: int, z1: int, step: float, y: float, thick: float, cols: Array, seed_v: int) -> void:
	var mats := _simple(cols, 0.95)
	for gz in range(z0, z1 + 1):
		for gx in range(x0, x1 + 1):
			var h := (gx * 73856093 + gz * 19349663 + seed_v * 2654435761) & 0x7fffffff
			var mat: Material = mats[h % mats.size()]
			var p := Vector3(gx * step + rng.randf_range(-0.03, 0.03), y + rng.randf_range(-0.025, 0.025), gz * step + rng.randf_range(-0.03, 0.03))
			_box_node(parent, p, Vector3(step * 0.985, thick, step * 0.985), mat)


func _bush(parent: Node3D, center: Vector3, count: int, size: float, cols: Array) -> void:
	var mats := _simple(cols, 0.9)
	for i in range(count):
		var p := center + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0, 0.55), rng.randf_range(-0.6, 0.6)) * size
		var s := size * rng.randf_range(0.5, 0.85)
		var rb := Basis.from_euler(Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(0, 1.0), rng.randf_range(-0.15, 0.15)))
		_box_node(parent, p, Vector3(s, s, s), mats[rng.randi_range(0, mats.size() - 1)], rb)


func _moon(parent: Node3D, center: Vector3, radius: float, cube: float, pink_a: Material, pink_b: Material, pink_c: Material) -> void:
	var n := int(ceil(radius / cube))
	for iy in range(-n, n + 1):
		for ix in range(-n, n + 1):
			var px := ix * cube
			var py := iy * cube
			var d := sqrt(px * px + py * py)
			if d > radius:
				continue
			var mat: Material = pink_a
			if d > radius - cube * 1.15:
				mat = pink_c
			elif ((ix * 7 + iy * 13) & 3) == 0:
				mat = pink_b
			_box_node(parent, center + Vector3(px, py, rng.randf_range(-0.2, 0.2)), Vector3(cube * 0.96, cube * 0.96, cube * 0.5), mat)


# ============================================================================ ВАРИАНТ A — «Ночной разнос» (диорама: угол дома, окно, кувалда, обломки)

func _build_a(world: Node3D) -> void:
	var env := _make_env(Color(0.015, 0.025, 0.085), Color(0.12, 0.075, 0.26), Color(0.02, 0.03, 0.07),
		Color(0.24, 0.30, 0.58), 0.3, 0.5, 0.9, 1.15, 1.06)
	_add_env(world, env)

	var cell := 0.72
	var nx := 13
	var ny := 9
	var nz := 2
	var brick_cols: Array = [Color(0.86, 0.36, 0.22), Color(0.94, 0.46, 0.27), Color(0.74, 0.29, 0.18),
		Color(0.98, 0.53, 0.32), Color(0.68, 0.25, 0.17), Color(0.90, 0.40, 0.23), Color(0.80, 0.33, 0.24)]
	var brick_mats := _simple(brick_cols, 0.82)
	var steel_m := _m(Color(0.55, 0.60, 0.70), 0.32, 0.85)
	var steel_l := _m(Color(0.80, 0.85, 0.92), 0.2, 0.9)
	var steel_d := _m(Color(0.2, 0.23, 0.32), 0.45, 0.8)
	var wood := _m(Color(0.6, 0.34, 0.13), 0.72)
	var wood_l := _m(Color(0.82, 0.52, 0.22), 0.65)
	var wrap := _m(Color(0.13, 0.1, 0.1), 0.92)
	var cyan := _glow(Color(0.55, 0.95, 1.0), Color(0.2, 0.85, 1.0), 1.8)
	var white := _glow(Color(0.95, 0.99, 1.0), Color(0.8, 0.96, 1.0), 3.0)
	var gold := _glow(Color(1.0, 0.85, 0.4), Color(1.0, 0.7, 0.2), 2.4)
	var pink := _glow(Color(1.0, 0.5, 0.7), Color(1.0, 0.22, 0.55), 1.9)
	var warm := _glow(Color(1.0, 0.74, 0.38), Color(1.0, 0.62, 0.26), 1.9)
	var warm_d := _glow(Color(0.95, 0.58, 0.26), Color(1.0, 0.5, 0.18), 1.3)
	var roof_m := _m(Color(0.14, 0.15, 0.24), 0.7)
	var roof_l := _m(Color(0.2, 0.22, 0.34), 0.6)
	var frame_m := _m(Color(0.08, 0.07, 0.09), 0.6)

	var house := Node3D.new()
	house.name = "House"
	world.add_child(house)

	var hx := 2.2
	var hy := 2.35
	var front_hole := _make_hole(hx, hy, 1.28, 1.18, 0.7, 0.62)
	var win := {"x0": 1, "y0": 3, "w": 3, "h": 3}
	_build_wall(house, Vector3.ZERO, Basis.IDENTITY, nx, ny, nz, cell, brick_mats, front_hole, 7, 0.93, win, [warm, warm_d])

	# окно: рама, переплёт, подоконник
	var win_cx := (1 + 1 - (nx - 1) * 0.5) * cell
	var win_cy := (3 + 1.5) * cell
	_window_frame(house, Vector3(win_cx, win_cy, 0), cell * 0.5 + 0.03, 3, 3, cell, frame_m, roof_l)

	# боковая стена (уходит вглубь вправо-назад), угол — в правой части передней стены
	var side_basis := Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
	var nxs := 9
	var side_origin := Vector3(6.0 * cell, 0.0, -1.44 - (nxs - 1) * 0.5 * cell)
	var side_hole := _make_hole(-1.85, 2.35, 1.15, 1.05, 1.9, 0.66)
	_build_wall(house, side_origin, side_basis, nxs, ny, nz, cell, brick_mats, side_hole, 23, 0.93)

	# карниз крыши: передний ряд и боковой
	for ix in range(-1, nx + 1):
		var x := (ix - (nx - 1) * 0.5) * cell
		_box_node(house, Vector3(x, ny * cell + 0.1, 0.1), Vector3(cell * 1.06, 0.3, cell * 2.5), roof_m,
			Basis.from_euler(Vector3(rng.randf_range(-0.02, 0.02), 0, rng.randf_range(-0.02, 0.02))))
	for iu in range(0, nxs):
		var z := -1.44 - 0.72 - iu * cell
		_box_node(house, Vector3(6.0 * cell - 0.04, ny * cell + 0.1, z), Vector3(cell * 2.5, 0.3, cell * 1.06), roof_m,
			Basis.from_euler(Vector3(rng.randf_range(-0.02, 0.02), 0, rng.randf_range(-0.02, 0.02))))
	# второй ярус крыши (чуть выше и глубже) — намёк на скат
	for ix in range(-1, nx + 1):
		var x2 := (ix - (nx - 1) * 0.5) * cell
		_box_node(house, Vector3(x2, ny * cell + 0.44, -0.42), Vector3(cell * 1.06, 0.3, cell * 1.9), roof_l)
	for iu in range(0, nxs - 1):
		var z2 := -1.8 - 0.72 - iu * cell
		_box_node(house, Vector3(6.0 * cell - 0.42, ny * cell + 0.44, z2), Vector3(cell * 1.9, 0.3, cell * 1.06), roof_l)

	# земля и кусты
	var grass_cols: Array = [Color(0.07, 0.17, 0.13), Color(0.09, 0.21, 0.15), Color(0.06, 0.14, 0.12), Color(0.11, 0.25, 0.17)]
	_ground(world, -8, 8, -8, 5, 1.08, -0.35, 0.66, grass_cols, 5)
	_bush(world, Vector3(-3.9, 0.32, 1.5), 10, 0.72, [Color(0.09, 0.26, 0.17), Color(0.12, 0.33, 0.2), Color(0.07, 0.2, 0.15)])
	_bush(world, Vector3(0.9, 0.26, 2.3), 7, 0.55, [Color(0.09, 0.26, 0.17), Color(0.12, 0.33, 0.2)])

	# звёзды на фоне
	_stars(world, 90, -34.0, 16.0, 3.0, 26.0, -52.0, -30.0, [white, cyan, pink], 0.1, 0.32)

	# удар
	var zf := cell * 0.5 * 0.93 + 0.03
	var impact_l := Vector3(hx, hy, cell * 0.5 - 0.02)
	var P := impact_l
	var nrm := Vector3(0, 0, 1)

	# трещины по передней и боковой стенам
	_add_cracks(house, Vector3.ZERO, Basis.IDENTITY, zf, Vector2(hx, hy), 1.2, 9, [cyan], white, 1.0, Rect2(-4.6, 0.3, 9.1, 6.0))
	_add_cracks(house, side_origin, side_basis, zf, Vector2(-1.85, 2.35), 1.1, 7, [cyan], white, 1.0, Rect2(-4.2, 0.3, 8.4, 6.0))

	# обломки и искры
	_debris(world, Vector3.ZERO, Basis.IDENTITY, Vector3(hx, hy, cell * 0.5 + 0.05), brick_mats, brick_cols,
		[cyan, gold, white], 66, Vector2(0.78, 0.78), Vector3(-0.62, 0.16, 1.0), 0.75, 3.5, 0.14, 0.5, false, steel_d)
	_sparks(world, Vector3.ZERO, Basis.IDENTITY, Vector3(hx, hy, cell * 0.5 + 0.1), [cyan, gold, white, pink], 46,
		0.4, 3.0, Vector3(-0.35, 0.2, 1.0), 1.0)

	# кувалда: удар в стену, рукоять уходит вправо-вниз-к камере
	var hcfg := {"head_len": 2.4, "head_h": 0.9, "head_d": 0.9, "cap": 0.4, "handle_len": 4.7, "handle_w": 0.32,
		"steel": steel_m, "steel_l": steel_l, "steel_d": steel_d, "wood": wood, "wood_l": wood_l, "wrap": wrap}
	var hdir := Vector3(0.62, -0.5, 0.6).normalized()
	var hammer := _build_hammer(world, P, nrm, hdir, hcfg)
	_add_flash(world, hammer, 2.4, 0.9, cyan, white)

	# свет
	_dir_light(world, Vector3(-7, 10, 9), Vector3(0.5, 2, 0), Color(0.68, 0.8, 1.0), 1.05, true)
	_dir_light(world, Vector3(8, 5, -7), Vector3(0.5, 2.2, 0), Color(1.0, 0.28, 0.6), 1.3, false)
	_dir_light(world, Vector3(-8, 3, 2), Vector3(0.5, 2.0, 0), Color(0.4, 0.5, 1.0), 0.25, false)
	_omni(world, Vector3(hx, hy, 2.3), Color(0.4, 0.88, 1.0), 3.2, 8.0, 1.4)
	_omni(world, Vector3(win_cx, win_cy, 1.35), Color(1.0, 0.62, 0.28), 1.6, 4.5, 1.4)
	_omni(world, Vector3(4.6, 2.6, 1.6), Color(1.0, 0.35, 0.65), 0.7, 4.0, 1.5)

	_camera(world, Vector3(8.6, 6.1, 13.6), Vector3(0.55, 2.7, -1.0), 35.0)


# ============================================================================ ВАРИАНТ B — «В лоб» (стена во весь кадр, удар навстречу камере)

func _build_b(world: Node3D) -> void:
	var env := _make_env(Color(0.02, 0.02, 0.09), Color(0.16, 0.06, 0.28), Color(0.02, 0.02, 0.06),
		Color(0.24, 0.28, 0.56), 0.3, 0.5, 0.9, 1.15, 1.06)
	_add_env(world, env)

	var cell := 0.8
	var nx := 14
	var ny := 12
	var nz := 2
	var cols: Array = [Color(0.74, 0.25, 0.26), Color(0.82, 0.31, 0.30), Color(0.62, 0.2, 0.22),
		Color(0.88, 0.37, 0.32), Color(0.56, 0.17, 0.2), Color(0.78, 0.29, 0.24)]
	var mats := _simple(cols, 0.8)
	var steel_m := _m(Color(0.58, 0.61, 0.68), 0.34, 0.68)
	var steel_l := _m(Color(0.82, 0.85, 0.9), 0.24, 0.7)
	var steel_d := _m(Color(0.2, 0.23, 0.32), 0.45, 0.8)
	var wood := _m(Color(0.6, 0.28, 0.1), 0.72)
	var wood_l := _m(Color(0.84, 0.46, 0.16), 0.65)
	var wrap := _m(Color(0.13, 0.1, 0.1), 0.92)
	var cyan := _glow(Color(0.55, 0.95, 1.0), Color(0.2, 0.85, 1.0), 1.8)
	var white := _glow(Color(0.95, 0.99, 1.0), Color(0.82, 0.96, 1.0), 3.2)
	var gold := _glow(Color(1.0, 0.85, 0.4), Color(1.0, 0.7, 0.2), 2.4)
	var pink := _glow(Color(1.0, 0.5, 0.7), Color(1.0, 0.22, 0.55), 1.9)
	var warm := _glow(Color(1.0, 0.74, 0.38), Color(1.0, 0.62, 0.26), 1.9)
	var warm_d := _glow(Color(0.95, 0.58, 0.26), Color(1.0, 0.5, 0.18), 1.3)
	var frame_m := _m(Color(0.08, 0.07, 0.09), 0.6)

	var house := Node3D.new()
	world.add_child(house)

	var hx := 0.7
	var hy := 3.35
	var hole := _make_hole(hx, hy, 1.2, 1.12, 2.2, 0.72)
	var win := {"x0": 1, "y0": 6, "w": 3, "h": 3}
	_build_wall(house, Vector3.ZERO, Basis.IDENTITY, nx, ny, nz, cell, mats, hole, 41, 0.93, win, [warm, warm_d])

	var win_cx := (1 + 1 - (nx - 1) * 0.5) * cell
	var win_cy := (6 + 1.5) * cell
	_window_frame(house, Vector3(win_cx, win_cy, 0), cell * 0.5 + 0.03, 3, 3, cell, frame_m, steel_d)

	# звёзды за стеной (видны сквозь пролом)
	_stars(world, 34, -4.0, 6.0, 1.6, 6.2, -30.0, -16.0, [white, cyan, pink], 0.09, 0.24)

	var zf := cell * 0.5 * 0.93 + 0.03
	var P := Vector3(hx, hy, cell * 0.5 - 0.02)
	var nrm := Vector3(0, 0, 1)
	_add_cracks(house, Vector3.ZERO, Basis.IDENTITY, zf, Vector2(hx, hy), 1.12, 10, [cyan], white, 1.0, Rect2(-5.1, 0.3, 10.2, 8.4))

	# обломки летят на камеру (до z ~ 5.4 при камере на z ~ 10.4)
	_debris(world, Vector3.ZERO, Basis.IDENTITY, Vector3(hx, hy, cell * 0.5 + 0.06), mats, cols,
		[cyan, gold, pink], 62, Vector2(0.85, 0.85), Vector3(-0.78, -0.18, 1.0), 1.0, 4.6, 0.14, 0.5, false, steel_d)
	_sparks(world, Vector3.ZERO, Basis.IDENTITY, Vector3(hx, hy, cell * 0.5 + 0.12), [cyan, gold, white, pink], 54,
		0.4, 3.4, Vector3(-0.4, 0.1, 1.0), 1.1)

	var hcfg := {"head_len": 2.35, "head_h": 0.86, "head_d": 0.86, "cap": 0.38, "handle_len": 4.9, "handle_w": 0.32,
		"steel": steel_m, "steel_l": steel_l, "steel_d": steel_d, "wood": wood, "wood_l": wood_l, "wrap": wrap}
	var hdir := Vector3(0.56, 0.6, 0.42).normalized()
	var hammer := _build_hammer(world, P, nrm, hdir, hcfg)
	_add_flash(world, hammer, 2.5, 0.95, cyan, white)

	_dir_light(world, Vector3(-8, 9, 10), Vector3(0.5, 3.5, 0), Color(0.72, 0.8, 1.0), 1.0, true)
	_dir_light(world, Vector3(9, 6, -6), Vector3(0.5, 3.5, 0), Color(1.0, 0.28, 0.6), 1.25, false)
	_dir_light(world, Vector3(-7, 1, 6), Vector3(0.5, 3.5, 0), Color(0.4, 0.5, 1.0), 0.25, false)
	_omni(world, Vector3(hx, hy, 2.6), Color(0.42, 0.9, 1.0), 2.6, 8.0, 1.4)
	_omni(world, Vector3(win_cx, win_cy, 1.4), Color(1.0, 0.62, 0.28), 1.7, 5.0, 1.4)
	_omni(world, Vector3(-2.5, 2.2, 4.5), Color(1.0, 0.35, 0.65), 0.6, 5.0, 1.5)

	_camera(world, Vector3(0.45, 3.0, 10.6), Vector3(0.2, 3.8, 0.0), 43.0)


# ============================================================================ ВАРИАНТ C — «Макро-удар» (бетон, розовая луна в проломе, глубокий тоннель)

func _build_c(world: Node3D) -> void:
	var env := _make_env(Color(0.012, 0.018, 0.07), Color(0.10, 0.06, 0.24), Color(0.02, 0.03, 0.07),
		Color(0.22, 0.26, 0.55), 0.3, 0.5, 0.9, 1.15, 1.06)
	_add_env(world, env)

	var cell := 0.8
	var nx := 13
	var ny := 12
	var nz := 3
	var cols: Array = [Color(0.42, 0.45, 0.55), Color(0.34, 0.37, 0.48), Color(0.5, 0.53, 0.62),
		Color(0.3, 0.33, 0.44), Color(0.46, 0.48, 0.55), Color(0.38, 0.4, 0.5)]
	var mats := _simple(cols, 0.82)
	var steel_m := _m(Color(0.5, 0.56, 0.68), 0.3, 0.88)
	var steel_l := _m(Color(0.84, 0.89, 0.96), 0.2, 0.9)
	var steel_d := _m(Color(0.18, 0.21, 0.31), 0.45, 0.8)
	var wood := _m(Color(0.56, 0.32, 0.13), 0.72)
	var wood_l := _m(Color(0.8, 0.5, 0.22), 0.65)
	var wrap := _m(Color(0.12, 0.1, 0.11), 0.92)
	var cyan := _glow(Color(0.55, 0.95, 1.0), Color(0.2, 0.85, 1.0), 1.8)
	var white := _glow(Color(0.95, 0.99, 1.0), Color(0.82, 0.96, 1.0), 3.2)
	var gold := _glow(Color(1.0, 0.85, 0.4), Color(1.0, 0.7, 0.2), 2.4)
	var pink := _glow(Color(1.0, 0.5, 0.7), Color(1.0, 0.22, 0.55), 1.9)
	var moon_a := _glow(Color(1.0, 0.55, 0.72), Color(1.0, 0.3, 0.58), 1.25)
	var moon_b := _glow(Color(1.0, 0.42, 0.62), Color(0.95, 0.2, 0.48), 0.95)
	var moon_c := _glow(Color(1.0, 0.7, 0.84), Color(1.0, 0.45, 0.7), 1.6)

	var house := Node3D.new()
	world.add_child(house)

	var hx := -0.45
	var hy := 2.6
	var hole_x := 2.05
	var hole_y := 3.95
	var hole := _make_hole(hole_x, hole_y, 1.75, 1.6, 2.2, 0.84)
	_build_wall(house, Vector3.ZERO, Basis.IDENTITY, nx, ny, nz, cell, mats, hole, 77, 0.96)

	var cam_pos := Vector3(-3.4, 2.6, 11.2)
	var cam_tgt := Vector3(0.35, 3.3, 0.0)

	# луна и звёзды в глубине (за стеной), выравниваем по лучу от камеры через центр пролома
	var hole_w := Vector3(hole_x, hole_y, 0.4)
	var z_moon := -26.0
	var k := (cam_pos.z - z_moon) / (cam_pos.z - hole_w.z)
	var moon_pos := cam_pos + (hole_w - cam_pos) * k
	_moon(world, moon_pos, 2.7, 0.7, moon_a, moon_b, moon_c)
	_stars(world, 46, moon_pos.x - 14.0, moon_pos.x + 14.0, moon_pos.y - 10.0, moon_pos.y + 10.0, z_moon - 6.0, z_moon - 1.0,
		[white, cyan, pink], 0.14, 0.42)

	var zf := cell * 0.5 * 0.96 + 0.03
	var P := Vector3(hx, hy, cell * 0.5 - 0.02)
	var nrm := Vector3(0, 0, 1)
	_add_cracks(house, Vector3.ZERO, Basis.IDENTITY, zf, Vector2(hx, hy), 1.05, 9, [cyan, pink], white, 1.0, Rect2(-5.0, 0.3, 10.0, 8.8))

	_debris(world, Vector3.ZERO, Basis.IDENTITY, Vector3(hx, hy, cell * 0.5 + 0.05), mats, cols,
		[cyan, gold, white, pink], 54, Vector2(0.8, 0.8), Vector3(-0.82, 0.08, 1.0), 0.8, 3.6, 0.15, 0.52, false, steel_d)
	_sparks(world, Vector3.ZERO, Basis.IDENTITY, Vector3(hx, hy, cell * 0.5 + 0.12), [cyan, gold, white, pink], 48,
		0.4, 3.2, Vector3(-0.6, 0.1, 1.0), 1.1)

	var hcfg := {"head_len": 2.9, "head_h": 1.14, "head_d": 1.14, "cap": 0.5, "handle_len": 4.9, "handle_w": 0.42,
		"steel": steel_m, "steel_l": steel_l, "steel_d": steel_d, "wood": wood, "wood_l": wood_l, "wrap": wrap}
	var hdir := Vector3(0.36, -0.7, 0.62).normalized()
	var hammer := _build_hammer(world, P, nrm, hdir, hcfg)
	_add_flash(world, hammer, 2.9, 1.14, cyan, white)

	_dir_light(world, Vector3(-9, 9, 8), Vector3(0.6, 3.2, 0), Color(0.74, 0.82, 1.0), 1.05, true)
	_dir_light(world, Vector3(9, 6, -6), Vector3(0.6, 3.2, 0), Color(1.0, 0.28, 0.6), 1.5, false)
	_dir_light(world, Vector3(-8, 0.5, 5), Vector3(0.6, 3.2, 0), Color(1.0, 0.35, 0.62), 0.3, false)
	_omni(world, Vector3(hx, hy, 3.4), Color(0.42, 0.9, 1.0), 2.8, 7.5, 1.4)
	_omni(world, Vector3(hole_x, hole_y, -1.4), Color(1.0, 0.35, 0.62), 2.8, 7.0, 1.4)
	_omni(world, Vector3(-2.8, 1.2, 4.2), Color(1.0, 0.35, 0.65), 0.9, 5.0, 1.5)

	_camera(world, cam_pos, cam_tgt, 36.0, 15.0)

# ============================================================================ ВАРИАНТ H — дом 2 (house2): правая часть взрывается и горит

func _h_flame(parent: Node3D, base: Vector3, lean: Vector2, height: float, w0: float, mats: Array, r: RandomNumberGenerator) -> void:
	# mats: [бело-жёлтое ядро, золото, оранжевый, красный]
	var n := maxi(int(height / 0.3), 3)
	for i in range(n):
		var t := float(i) / float(n - 1)
		var c := base + Vector3(lean.x * t * t, t * height, lean.y * t * t * 0.5)
		var w := w0 * (1.0 - 0.74 * t) + 0.1
		var cnt := 3 if t < 0.25 else (2 if t < 0.65 else 1)
		for j in range(cnt):
			var off := Vector3(r.randf_range(-1, 1), r.randf_range(-0.3, 0.3), r.randf_range(-1, 1)) * w * 0.42
			var s := w * r.randf_range(0.6, 1.0) * (1.0 - 0.25 * t)
			var pick := r.randf()
			var mat: Material
			if t < 0.16:
				mat = mats[0] if pick < 0.7 else mats[1]
			elif t < 0.42:
				mat = mats[1] if pick < 0.55 else mats[2]
			elif t < 0.72:
				mat = mats[2] if pick < 0.6 else (mats[1] if pick < 0.78 else mats[3])
			else:
				mat = mats[3] if pick < 0.6 else mats[2]
			var rb := Basis.from_euler(Vector3(r.randf_range(-0.4, 0.4), r.randf_range(0, PI), r.randf_range(-0.4, 0.4)))
			_box_node(parent, c + off, Vector3(s, s * r.randf_range(1.0, 1.5), s * 0.85), mat, rb)
	for j in range(2):
		var p := base + Vector3(lean.x + r.randf_range(-0.3, 0.3), height + r.randf_range(0.05, 0.45), lean.y * 0.5 + r.randf_range(-0.25, 0.25))
		var s2 := w0 * r.randf_range(0.2, 0.36)
		var mat2: Material = mats[2] if r.randf() < 0.55 else mats[3]
		_box_node(parent, p, Vector3(s2, s2 * 1.4, s2 * 0.85), mat2, Basis.from_euler(Vector3(0.25, r.randf_range(0, PI), 0.2)))


func _h_smoke(parent: Node3D, base: Vector3, drift: Vector3, count: int, s0: float, s1: float, mats: Array, ember_mats: Array, r: RandomNumberGenerator) -> void:
	for i in range(count):
		var t := float(i) / float(maxi(count - 1, 1))
		var c := base + Vector3(drift.x * t + r.randf_range(-0.26, 0.26) * (0.4 + t), drift.y * t * (0.7 + 0.3 * t) + r.randf_range(-0.22, 0.22), drift.z * t + r.randf_range(-0.3, 0.3))
		var s := lerpf(s0, s1, pow(t, 0.85)) * r.randf_range(0.8, 1.15)
		var mi: Material = mats[mini(int(t * mats.size()), mats.size() - 1)]
		_box_node(parent, c, Vector3(s, s * r.randf_range(0.85, 1.1), s * r.randf_range(0.8, 1.0)), mi, Basis.from_euler(Vector3(r.randf_range(-0.5, 0.5), r.randf_range(0, PI), r.randf_range(-0.5, 0.5))))
		# тёплый «подпал» снизу у ранних клубов дыма
		if t < 0.55 and r.randf() < 0.8:
			var es := s * r.randf_range(0.28, 0.42)
			_box_node(parent, c + Vector3(r.randf_range(-0.2, 0.2) * s, -s * 0.42, r.randf_range(0.1, 0.35) * s), Vector3(es, es * 0.7, es), ember_mats[r.randi_range(0, ember_mats.size() - 1)], Basis.from_euler(Vector3(r.randf_range(-0.3, 0.3), r.randf_range(0, PI), 0)))
		if r.randf() < 0.45:
			var ep := c + Vector3(r.randf_range(-0.6, 0.6) * s, r.randf_range(-0.5, 0.5) * s, r.randf_range(0.1, 0.5) * s)
			var es2 := r.randf_range(0.06, 0.13)
			_box_node(parent, ep, Vector3(es2, es2, es2), ember_mats[r.randi_range(0, ember_mats.size() - 1)], Basis.from_euler(Vector3(r.randf_range(0, 1), r.randf_range(0, 1), 0)))


func _h_fire_blob(parent: Node3D, center: Vector3, spread: Vector3, count: int, smin: float, smax: float, mats: Array, r: RandomNumberGenerator) -> void:
	for i in range(count):
		var q := Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)) * r.randf_range(0.25, 1.0)
		var p := center + q * spread
		var d := q.length()
		var s := r.randf_range(smin, smax) * (1.15 - 0.3 * d)
		var pick := r.randf()
		var mat: Material
		if d < 0.45:
			mat = mats[0] if pick < 0.55 else mats[1]
		elif d < 0.8:
			mat = mats[1] if pick < 0.5 else (mats[0] if pick < 0.62 else mats[2])
		else:
			mat = mats[2] if pick < 0.5 else mats[3]
		var rb := Basis.from_euler(Vector3(r.randf_range(-0.5, 0.5), r.randf_range(0, PI), r.randf_range(-0.5, 0.5)))
		_box_node(parent, p, Vector3(s, s * r.randf_range(0.9, 1.15), s), mat, rb)


## Точка в небе, гарантированно попадающая в кадр: ndc_x/ndc_y — координаты на экране (-1..1), depth — расстояние от камеры.
func _h_sky_point(cam_pos: Vector3, cam_tgt: Vector3, fov: float, ndc_x: float, ndc_y: float, depth: float) -> Vector3:
	var f := (cam_tgt - cam_pos).normalized()
	var rr := f.cross(Vector3.UP).normalized()
	var uu := rr.cross(f).normalized()
	var t := tan(deg_to_rad(fov * 0.5))
	return cam_pos + f * depth + rr * (ndc_x * depth * t) + uu * (ndc_y * depth * t)


## Взрывная «звезда», развёрнутая плоскостью к камере. scale_k — масштаб.
func _h_burst(parent: Node3D, c: Vector3, scale_k: float, cam_pos: Vector3, mats: Array, r: RandomNumberGenerator) -> void:
	# mats: [бело-жёлтое ядро, золото, оранжевый, тлеющий]
	var to_cam := (cam_pos - c).normalized()
	var right := Vector3.UP.cross(to_cam).normalized()
	var up := to_cam.cross(right).normalized()
	var n := to_cam
	# ядро: сфера + воксельные кубы вокруг
	_sphere_node(parent, c + n * 0.12, 0.6 * scale_k, mats[0])
	for i in range(9):
		var off := Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-0.15, 0.2))
		if off.length() < 0.15:
			off = Vector3(0.6, 0.3, 0.1)
		off = off.normalized() * r.randf_range(0.55, 1.0) * scale_k
		var s := r.randf_range(0.32, 0.54) * scale_k
		var mm: Material = mats[0] if r.randf() < 0.65 else mats[1]
		_box_node(parent, c + right * off.x + up * off.y + n * off.z + n * 0.1, Vector3(s, s, s * 0.6), mm, Basis.from_euler(Vector3(r.randf_range(-0.4, 0.4), r.randf_range(0, PI), r.randf_range(0, PI))))
	# лучи: в плоскости, перпендикулярной взгляду
	var angles := [-0.62, -0.2, 0.2, 0.58, 0.98, 1.42, 1.9, 2.42]
	var lens := [2.55, 3.45, 2.35, 3.15, 2.3, 2.0, 1.55, 1.18]
	var wid := [0.5, 0.58, 0.46, 0.54, 0.44, 0.4, 0.34, 0.3]
	for i in range(angles.size()):
		var a: float = angles[i]
		var d: Vector3 = (right * cos(a) + up * sin(a)).normalized()
		var side: Vector3 = n.cross(d).normalized()
		var rb := Basis(d, side, n)
		var r0 := 0.62 * scale_k
		var r1 := float(lens[i]) * scale_k
		var w: float = float(wid[i]) * scale_k
		var span := r1 - r0
		var segs := [0.44, 0.33, 0.23]
		var seg_m: Array = [mats[0], mats[1], mats[1]]
		var seg_w: Array = [1.0, 0.62, 0.34]
		var cur := r0
		for sgi in range(3):
			var ln: float = span * float(segs[sgi])
			var sm: Material = seg_m[sgi] if not (sgi == 2 and i % 2 == 0) else mats[2]
			_box_node(parent, c + d * (cur + ln * 0.5) + n * 0.06, Vector3(ln + 0.04, w * float(seg_w[sgi]), 0.16 * scale_k), sm, Basis(d, side, n))
			cur += ln
	# короткие боковые «искры»-ромбы
	for i in range(6):
		var a2 := r.randf_range(-0.9, 2.9)
		var d2: Vector3 = (right * cos(a2) + up * sin(a2)).normalized()
		var rr := r.randf_range(2.3, 3.7) * scale_k
		var s2 := r.randf_range(0.16, 0.3) * scale_k
		_box_node(parent, c + d2 * rr + n * 0.05, Vector3(s2, s2, s2 * 0.6), mats[1] if r.randf() < 0.6 else mats[2], Basis.from_euler(Vector3(0, 0, a2 + PI * 0.25)))


## Белый штакетник вдоль отрезка a→b (по x-z), высота ~1.0
func _h_fence(parent: Node3D, a: Vector3, b: Vector3, pickets: int, mat: Material, r: RandomNumberGenerator) -> void:
	var delta := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var length := delta.length()
	var along := delta / length
	var basis := Basis(along, Vector3.UP, along.cross(Vector3.UP))
	var mid := (a + b) * 0.5
	_box_node(parent, Vector3(mid.x, 0.34, mid.z), Vector3(length, 0.09, 0.07), mat, basis)
	_box_node(parent, Vector3(mid.x, 0.72, mid.z), Vector3(length, 0.09, 0.07), mat, basis)
	for i in range(pickets):
		var t := (float(i) + 0.5) / float(pickets)
		var p := a + delta * t
		var hh := r.randf_range(0.78, 0.9)
		_box_node(parent, Vector3(p.x, 0.08 + hh * 0.5, p.z), Vector3(0.17, hh, 0.09), mat, basis * Basis.from_euler(Vector3(0, 0, r.randf_range(-0.04, 0.04))))
		_box_node(parent, Vector3(p.x, 0.08 + hh + 0.045, p.z), Vector3(0.11, 0.11, 0.085), mat, basis * Basis.from_euler(Vector3(0, 0, PI * 0.25)))
	for k in range(3):
		var tp := a + delta * (float(k) / 2.0)
		_box_node(parent, Vector3(tp.x, 0.62, tp.z), Vector3(0.2, 1.24, 0.2), mat, basis)
		_box_node(parent, Vector3(tp.x, 1.29, tp.z), Vector3(0.27, 0.09, 0.27), mat, basis)


func _build_h(world: Node3D, v: int) -> void:
	rng.seed = 4200 + v * 13
	var r := rng
	var cam_pos: Vector3
	var cam_tgt: Vector3
	var cam_fov: float
	if v == 0:
		cam_pos = Vector3(-9.6, 6.4, 22.6)
		cam_tgt = Vector3(1.15, 4.5, 0.0)
		cam_fov = 36.0
	elif v == 1:
		cam_pos = Vector3(-3.6, 6.0, 25.2)
		cam_tgt = Vector3(0.95, 4.4, 0.0)
		cam_fov = 36.0
	elif v == 2:
		cam_pos = Vector3(-7.4, 3.4, 18.2)
		cam_tgt = Vector3(1.5, 4.8, -0.3)
		cam_fov = 42.0
	else:
		cam_pos = Vector3(-17.66, 7.83, 39.55)
		cam_tgt = Vector3(1.15, 4.5, 0.0)
		cam_fov = 36.0

	var env := _make_env(Color(0.02, 0.028, 0.105), Color(0.1, 0.06, 0.23), Color(0.015, 0.02, 0.06),
		Color(0.22, 0.28, 0.62), 0.42, 0.6, 0.95, 1.12, 1.05)
	_add_env(world, env)

	var cell := 0.5
	var nx := 24
	var ny := 12
	var nz := 10
	var x0 := -(nx - 1) * 0.5 * cell

	var brick_cols: Array = [Color(0.80, 0.35, 0.22), Color(0.72, 0.30, 0.19), Color(0.88, 0.43, 0.27),
		Color(0.63, 0.26, 0.19), Color(0.84, 0.39, 0.25), Color(0.70, 0.31, 0.25), Color(0.78, 0.36, 0.23)]
	var brick_mats := _simple(brick_cols, 0.86)
	var stone_mats := _simple([Color(0.36, 0.39, 0.48), Color(0.3, 0.33, 0.42), Color(0.42, 0.45, 0.54)], 0.9)
	var roof_mats := _simple([Color(0.12, 0.15, 0.27), Color(0.16, 0.19, 0.33), Color(0.09, 0.11, 0.2),
		Color(0.19, 0.23, 0.38), Color(0.14, 0.17, 0.29), Color(0.11, 0.13, 0.24)], 0.62)
	var frame_m := _m(Color(0.13, 0.085, 0.075), 0.72)
	var sill_m := _m(Color(0.24, 0.15, 0.11), 0.7)
	var door_m := _m(Color(0.32, 0.17, 0.1), 0.72)
	var door_d := _m(Color(0.19, 0.1, 0.07), 0.75)
	var belt_m := _m(Color(0.2, 0.12, 0.09), 0.75)
	var conc_mats := _simple([Color(0.5, 0.53, 0.63), Color(0.44, 0.47, 0.58), Color(0.56, 0.59, 0.68)], 0.92)
	var chim_mats := _simple([Color(0.2, 0.21, 0.28), Color(0.26, 0.27, 0.35), Color(0.16, 0.17, 0.24)], 0.85)
	var fence_m := _m(Color(0.76, 0.8, 0.9), 0.86)
	var grass_cols: Array = [Color(0.06, 0.16, 0.13), Color(0.08, 0.2, 0.15), Color(0.05, 0.13, 0.12), Color(0.1, 0.24, 0.17)]
	var leaf_cols: Array = [Color(0.07, 0.22, 0.16), Color(0.1, 0.29, 0.2), Color(0.06, 0.18, 0.15), Color(0.12, 0.33, 0.23)]
	var bar_cols: Array = [Color(0.62, 0.2, 0.14), Color(0.52, 0.16, 0.12)]
	# стекло окон (тёплый свет изнутри)
	var win_hi := _glow(Color(1.0, 0.93, 0.68), Color(1.0, 0.82, 0.48), 2.0)
	var win_mid := _glow(Color(1.0, 0.8, 0.44), Color(1.0, 0.64, 0.26), 1.65)
	var win_low := _glow(Color(0.95, 0.66, 0.32), Color(1.0, 0.52, 0.19), 1.3)
	# огонь
	var fire_w := _glow(Color(1.0, 0.97, 0.85), Color(1.0, 0.86, 0.55), 3.6)
	var fire_y := _glow(Color(1.0, 0.86, 0.45), Color(1.0, 0.72, 0.24), 2.6)
	var fire_o := _glow(Color(1.0, 0.56, 0.2), Color(1.0, 0.42, 0.11), 2.0)
	var fire_r := _glow(Color(0.95, 0.3, 0.12), Color(1.0, 0.24, 0.07), 1.35)
	var ember_d := _glow(Color(1.0, 0.5, 0.18), Color(1.0, 0.34, 0.08), 1.2)
	var cyan := _glow(Color(0.55, 0.95, 1.0), Color(0.2, 0.85, 1.0), 1.9)
	var pink := _glow(Color(1.0, 0.5, 0.72), Color(1.0, 0.24, 0.58), 1.9)
	var white := _glow(Color(0.95, 0.98, 1.0), Color(0.8, 0.94, 1.0), 2.6)
	var moon_a := _glow(Color(1.0, 0.55, 0.72), Color(1.0, 0.3, 0.58), 1.15)
	var moon_b := _glow(Color(1.0, 0.42, 0.62), Color(0.95, 0.2, 0.48), 0.9)
	var moon_c := _glow(Color(1.0, 0.7, 0.84), Color(1.0, 0.45, 0.7), 1.45)

	var house := Node3D.new()
	house.name = "House2"
	world.add_child(house)

	# окна: 2 клетки в ширину, 3 в высоту; ряды iy 2..4 и 8..10; дверь ix 11..12, iy 0..4.
	# Правая часть (правее рваной границы ~ix 16-18) снесена взрывом.
	var win_xs := [4, 8, 14, 18]
	var cut_front := func(iy: int) -> float:
		var c0 := 17.1 + 1.0 * sin(iy * 0.72 + 0.5) - (0.45 if iy > 8 else 0.0)
		return minf(c0, 17.4)

	for iy in range(ny):
		var cx_cut: float = float(cut_front.call(iy))
		for ix in range(nx):
			var x := x0 + ix * cell
			var y := (iy + 0.5) * cell
			if float(ix) + r.randf_range(-0.45, 0.45) > cx_cut:
				continue
			# дверь
			if ix >= 11 and ix <= 12 and iy <= 4:
				if iy == 4:
					_box_node(house, Vector3(x, y, -0.28), Vector3(cell * 0.9, cell * 0.9, 0.14), win_mid)
				elif ix == 12:
					_box_node(house, Vector3(x + 0.07, y, -0.3), Vector3(cell * 0.82, cell * 0.96, 0.16), door_m if iy >= 1 else door_d)
				elif iy == 1 or iy == 2:
					_box_node(house, Vector3(x - 0.14, y, -0.34), Vector3(cell * 0.56, cell * 0.96, 0.16), door_m)
					_box_node(house, Vector3(x + 0.17, y, -0.4), Vector3(cell * 0.22, cell * 0.96, 0.1), win_low)
				else:
					_box_node(house, Vector3(x, y, -0.3), Vector3(cell * 0.92, cell * 0.96, 0.16), door_d)
				continue
			# окна
			var wy := -1
			for k in range(win_xs.size()):
				var wx: int = win_xs[k]
				if ix == wx or ix == wx + 1:
					if iy >= 2 and iy <= 4:
						wy = 0
					elif iy >= 8 and iy <= 10:
						wy = 1
			if wy >= 0:
				var gy := (iy - 2) if wy == 0 else (iy - 8)
				var mat_w: Material = win_low
				if gy == 2:
					mat_w = win_hi if ix % 2 == 0 else win_mid
				elif gy == 1:
					mat_w = win_mid if ix % 2 == 0 else win_hi
				else:
					mat_w = win_low if ix % 2 == 0 else win_mid
				_box_node(house, Vector3(x, y, -0.2), Vector3(cell * 0.92, cell * 0.92, 0.14), mat_w)
				continue
			# пояс-брус между этажами, цоколь, кирпич (2 слоя в глубину)
			for iz in range(2):
				var z := -(iz + 0.5) * cell
				var hsh := ((ix * 73856093 + iy * 19349663 + iz * 83492791 + 777 * 2654435761) & 0x7fffffff)
				var mat: Material
				if iy == 6:
					mat = belt_m
				elif iy == 0:
					mat = stone_mats[hsh % stone_mats.size()]
				else:
					mat = brick_mats[hsh % brick_mats.size()]
				var s := cell * 0.95 * r.randf_range(0.96, 1.0)
				_box_node(house, Vector3(x + r.randf_range(-1, 1) * 0.006, y + r.randf_range(-1, 1) * 0.006, z + r.randf_range(-0.006, 0.006)),
					Vector3(s, s, s), mat, Basis.from_euler(Vector3(r.randf_range(-0.025, 0.025), r.randf_range(-0.025, 0.025), r.randf_range(-0.025, 0.025))))

	# рамы, переплёты и подоконники целых окон переднего фасада
	for wy in range(2):
		var y0w := 2 if wy == 0 else 8
		for wx in [4, 8, 14]:
			var xc := x0 + (float(wx) + 0.5) * cell
			_window_frame(house, Vector3(xc, (float(y0w) + 1.5) * cell, 0.0), 0.03, 2, 3, cell, frame_m, sill_m)
	# наличник двери
	_box_node(house, Vector3(-0.6, 1.25, 0.04), Vector3(0.17, 2.6, 0.17), frame_m)
	_box_node(house, Vector3(0.6, 1.25, 0.04), Vector3(0.17, 2.6, 0.17), frame_m)
	_box_node(house, Vector3(0.0, 2.6, 0.05), Vector3(1.42, 0.19, 0.19), frame_m)
	_box_node(house, Vector3(-0.16, 1.02, -0.22), Vector3(0.09, 0.13, 0.09), _glow(Color(1.0, 0.86, 0.45), Color(1.0, 0.7, 0.3), 1.8))

	# левая боковая стена (в неё смотрит камера слева-спереди)
	var win_z := [2, 3, 6, 7]
	for iz in range(1, nz):
		var z := -(iz + 0.5) * cell
		for iy in range(ny):
			var y := (iy + 0.5) * cell
			var is_win := false
			for wz in win_z:
				if iz == wz and iy >= 2 and iy <= 4:
					is_win = true
				if iz == wz and iy >= 8 and iy <= 10:
					is_win = true
			if is_win:
				var gy2 := ((iy - 2) % 6) if iy < 6 else (iy - 8)
				if iy > 4 and iy < 8:
					gy2 = 0
				var mw: Material = win_low
				if gy2 == 2:
					mw = win_hi if iz % 2 == 0 else win_mid
				elif gy2 == 1:
					mw = win_mid if iz % 2 == 0 else win_hi
				else:
					mw = win_low if iz % 2 == 0 else win_mid
				if iz % 4 == 2 or iz % 4 == 3:
					_box_node(house, Vector3(x0 - 0.03, y, z), Vector3(0.14, cell * 0.92, cell * 0.92), mw)
				continue
			for ix in range(0, 2):
				if ix == 0 and iz < 2:
					continue
				var hsh := ((ix * 73856093 + iy * 19349663 + iz * 83492791 + 555 * 2654435761) & 0x7fffffff)
				var mat: Material
				if iy == 6:
					mat = belt_m
				elif iy == 0:
					mat = stone_mats[hsh % stone_mats.size()]
				else:
					mat = brick_mats[hsh % brick_mats.size()]
				var s := cell * 0.95 * r.randf_range(0.96, 1.0)
				_box_node(house, Vector3(x0 + ix * cell + r.randf_range(-0.006, 0.006), y + r.randf_range(-1, 1) * 0.006, z + r.randf_range(-0.006, 0.006)),
					Vector3(s, s, s), mat, Basis.from_euler(Vector3(r.randf_range(-0.025, 0.025), r.randf_range(-0.025, 0.025), r.randf_range(-0.025, 0.025))))
	# подоконники боковых окон
	for wy in range(2):
		var y0w := 2 if wy == 0 else 8
		for wz0 in [2, 6]:
			var zc := -((float(wz0) + 1.0)) * cell
			_box_node(house, Vector3(x0 - 0.11, y0w * cell - 0.07, zc), Vector3(0.34, 0.1, 1.3), sill_m)

	# --- крыша: шатровая воксельная, правая часть снесена взрывом
	var ry0 := 6.02
	var rstep := 0.42
	for k in range(5):
		var cutr := 1.55 - 0.18 * k + 0.45 * sin(k * 1.9 + 0.4)
		var yk := ry0 + (k + 0.5) * rstep
		for ix in range(-1 + k, nx - k):
			var cx := x0 + ix * cell
			if cx > cutr + rng.randf_range(-0.32, 0.32):
				continue
			for iz in range(-1 + k, nz - k):
				var cz := -(iz + 0.5) * cell
				var hsh := ((ix * 73856093 + iz * 19349663 + k * 83492791 + 333 * 2654435761) & 0x7fffffff)
				var mat: Material = roof_mats[hsh % roof_mats.size()]
				if cx > cutr - 0.62 and rng.randf() < 0.5:
					mat = ember_d if rng.randf() < 0.55 else fire_o
				_box_node(house, Vector3(cx + rng.randf_range(-0.02, 0.02), yk + rng.randf_range(-0.015, 0.015), cz + rng.randf_range(-0.02, 0.02)),
					Vector3(cell * 0.97, rstep + 0.05, cell * 0.97), mat,
					Basis.from_euler(Vector3(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.03, 0.03), rng.randf_range(-0.02, 0.02))))

	# --- труба на коньке (целая, слева от взрыва)
	var chx := -1.45
	var chz := -2.55
	for iy in range(4):
		for dx in [-0.27, 0.27]:
			for dz in [-0.27, 0.27]:
				var hsh := ((iy * 73856093 + int((dx + 1.0) * 100.0) * 19349663 + int((dz + 1.0) * 100.0) * 83492791 + 99) & 0x7fffffff)
				_box_node(house, Vector3(chx + dx, 7.72 + iy * 0.5, chz + dz), Vector3(0.48, 0.48, 0.48), chim_mats[hsh % chim_mats.size()],
					Basis.from_euler(Vector3(rng.randf_range(-0.02, 0.02), 0, rng.randf_range(-0.02, 0.02))))
	_box_node(house, Vector3(chx, 9.5, chz), Vector3(1.36, 0.17, 1.36), chim_mats[2])
	_box_node(house, Vector3(chx, 9.62, chz), Vector3(1.0, 0.1, 1.0), _m(Color(0.06, 0.06, 0.09), 0.9))

	# --- двор: газон, дорожка, крыльцо, кусты, дерево, штакетник
	if v == 3:
		_box_node(world, Vector3(0, -0.5, 6.0), Vector3(76, 0.2, 76), _m(Color(0.025, 0.04, 0.06), 0.95))
		_ground(world, -23, 25, -6, 30, 0.9, -0.3, 0.6, grass_cols, 5)
	else:
		_box_node(world, Vector3(0, -0.5, 2.0), Vector3(44, 0.2, 44), _m(Color(0.025, 0.04, 0.06), 0.95))
		_ground(world, -11, 11, -5, 10, 0.9, -0.3, 0.6, grass_cols, 5)
	for j in range(9):
		var zz := 2.15 + j * 0.95
		var cm: Material = conc_mats[j % conc_mats.size()]
		_box_node(world, Vector3(rng.randf_range(-0.05, 0.05), 0.035, zz), Vector3(0.84, 0.09, 0.8), cm, Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)))
	_box_node(world, Vector3(0.0, 0.14, 0.78), Vector3(2.35, 0.28, 1.4), conc_mats[0])
	_box_node(world, Vector3(0.0, 0.07, 1.68), Vector3(1.95, 0.14, 0.6), conc_mats[2])
	_bush(house, Vector3(-4.5, 0.36, 0.85), 13, 1.0, leaf_cols)
	_bush(house, Vector3(-2.9, 0.26, 0.9), 8, 0.72, leaf_cols)
	_bush(world, Vector3(-7.3, 0.32, 4.4), 12, 1.0, leaf_cols)
	# дерево слева за домом
	var leaf_mats := _simple(leaf_cols, 0.9)
	var trunk_m := _m(Color(0.24, 0.16, 0.14), 0.9)
	for k in range(4):
		_box_node(world, Vector3(-8.35 + k * 0.04, 0.45 + k * 0.9, 0.2 + k * 0.03), Vector3(0.36, 0.95, 0.36), trunk_m)
	for k in range(12):
		var p := Vector3(-8.1 + rng.randf_range(-1, 1) * 1.15, 4.2 + rng.randf_range(-1, 1) * 0.95, 0.1 + rng.randf_range(-1, 1) * 0.95)
		var s := rng.randf_range(0.7, 1.15)
		var lm: Material = leaf_mats[rng.randi_range(0, leaf_mats.size() - 1)]
		_box_node(world, p, Vector3(s, s, s), lm, Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0, 1.0), rng.randf_range(-0.2, 0.2))))
	_h_fence(world, Vector3(-8.4, 0.0, 5.4), Vector3(-2.8, 0.0, 6.9), 16, fence_m, rng)
	_h_fence(world, Vector3(2.4, 0.0, 7.2), Vector3(8.6, 0.0, 5.6), 17, fence_m, rng)
	# бочки у дорожки (как во дворе дома 2)
	for bp in [Vector3(2.35, 0.34, 2.35), Vector3(3.05, 0.34, 1.85)]:
		_box_node(world, bp, Vector3(0.56, 0.68, 0.56), _m(Color(0.56, 0.17, 0.12), 0.6))
		_box_node(world, bp + Vector3(0, 0.18, 0), Vector3(0.6, 0.1, 0.6), _m(Color(0.32, 0.1, 0.08), 0.6))
		_box_node(world, bp + Vector3(0, -0.2, 0), Vector3(0.6, 0.1, 0.6), _m(Color(0.32, 0.1, 0.08), 0.6))

	# --- небо: звёзды и розовая воксельная луна
	if v == 3:
		_stars(world, 240, -34.0, 48.0, -2.0, 32.0, -64.0, -32.0, [white, cyan, pink, fire_y], 0.12, 0.42)
		_moon(world, _h_sky_point(cam_pos, cam_tgt, cam_fov, -0.417, 0.36, 94.5), 1.8, 0.5, moon_a, moon_b, moon_c)
	else:
		_stars(world, 150, -18.0, 36.0, 2.0, 27.0, -54.0, -29.0, [white, cyan, pink, fire_y], 0.12, 0.4)
		_moon(world, _h_sky_point(cam_pos, cam_tgt, cam_fov, -0.8, 0.74, 54.0), 1.8, 0.5, moon_a, moon_b, moon_c)

	# --- внутренняя «топка» за проломом: воксельная стена, освещённая огнём изнутри
	var back_mats: Array = [
		_glow(Color(0.24, 0.08, 0.05), Color(0.85, 0.25, 0.06), 0.45),
		_glow(Color(0.36, 0.11, 0.06), Color(0.95, 0.32, 0.07), 0.7),
		_glow(Color(0.5, 0.17, 0.07), Color(1.0, 0.4, 0.1), 1.0),
		_glow(Color(0.72, 0.28, 0.1), Color(1.0, 0.5, 0.15), 1.35),
		_m(Color(0.07, 0.05, 0.07), 0.95),
	]
	for by in range(10):
		for bx in range(11):
			var bp := Vector3(0.28 + bx * 0.56 + rng.randf_range(-0.03, 0.03), 0.18 + by * 0.6 + rng.randf_range(-0.03, 0.03), -2.95)
			var bi := (bx * 31 + by * 17 + 5) % 5
			if bp.y < 2.2 and bp.x < 1.5:
				bi = mini(bi, 1)
			if bi == 3 and rng.randf() < 0.6:
				bi = 2
			_box_node(house, bp, Vector3(0.55, 0.59, 0.26), back_mats[bi])

	# --- огонь внутри и наружу
	_h_fire_blob(house, Vector3(3.05, 1.55, -1.75), Vector3(1.9, 1.35, 0.75), 30, 0.34, 0.82, [fire_w, fire_y, fire_o, fire_r], rng)
	_h_fire_blob(house, Vector3(2.6, 4.4, -2.0), Vector3(1.5, 1.05, 0.6), 18, 0.3, 0.66, [fire_w, fire_y, fire_o, fire_r], rng)
	_h_fire_blob(house, Vector3(3.7, 2.6, -0.2), Vector3(1.4, 1.0, 0.75), 14, 0.26, 0.56, [fire_w, fire_y, fire_o, fire_r], rng)
	_h_fire_blob(house, Vector3(3.0, 0.55, 0.3), Vector3(1.7, 0.35, 0.7), 10, 0.26, 0.5, [fire_y, fire_o, fire_r, fire_r], rng)

	# --- языки пламени (основание, наклон, высота, ширина)
	var fm: Array = [fire_w, fire_y, fire_o, fire_r]
	_h_flame(house, Vector3(2.45, 0.7, -0.6), Vector2(0.7, 0.15), 4.4, 1.05, fm, rng)
	_h_flame(house, Vector3(3.95, 0.5, 0.1), Vector2(1.25, 0.25), 3.9, 1.0, fm, rng)
	_h_flame(house, Vector3(1.75, 4.6, -1.7), Vector2(0.55, 0.1), 3.6, 0.9, fm, rng)
	_h_flame(house, Vector3(4.9, 2.7, -0.9), Vector2(0.9, 0.2), 3.2, 0.85, fm, rng)
	_h_flame(house, Vector3(2.0, 7.0, -2.0), Vector2(0.45, 0.0), 2.3, 0.75, fm, rng)
	_h_flame(house, Vector3(1.25, 5.9, -0.8), Vector2(0.35, 0.1), 1.7, 0.55, fm, rng)

	# --- вспышка взрыва
	_h_burst(world, Vector3(3.55, 3.9, 0.85), 1.0, cam_pos, [fire_w, fire_y, fire_o, ember_d], rng)

	# --- обломки, искры, дым
	var dark_m := _m(Color(0.1, 0.09, 0.12), 0.8)
	_debris(world, Vector3.ZERO, Basis.IDENTITY, Vector3(3.3, 3.3, 0.55), brick_mats, brick_cols, [fire_y, fire_o, pink, cyan],
		58, Vector2(0.95, 0.9), Vector3(0.95, 0.42, 0.6), 0.75, 5.3, 0.13, 0.46, false, dark_m)
	_debris(world, Vector3.ZERO, Basis.IDENTITY, Vector3(3.6, 6.2, -0.5), roof_mats, brick_cols, [fire_y, fire_o, pink],
		26, Vector2(0.8, 0.55), Vector3(0.9, 0.72, 0.5), 0.6, 4.4, 0.13, 0.42, false, dark_m)
	_sparks(world, Vector3.ZERO, Basis.IDENTITY, Vector3(3.6, 3.6, 0.95), [fire_y, fire_w, pink, cyan, fire_o], 64,
		0.6, 4.8, Vector3(0.9, 0.5, 0.55), 1.15)
	var smoke_m: Array = [
		_m(Color(0.22, 0.11, 0.1), 0.95, 0.0, Color(1.0, 0.36, 0.12), 0.16),
		_m(Color(0.13, 0.1, 0.14), 0.95, 0.0, Color(0.9, 0.32, 0.2), 0.07),
		_m(Color(0.135, 0.125, 0.21), 0.96),
		_m(Color(0.115, 0.115, 0.2), 0.96),
	]
	_h_smoke(world, Vector3(3.2, 7.4, -2.4), Vector3(3.6, 8.0, -0.8), 22, 0.46, 1.32, smoke_m, [fire_o, ember_d, fire_r], rng)
	_h_smoke(world, Vector3(-1.45, 10.05, -2.55), Vector3(1.5, 2.6, -0.3), 5, 0.24, 0.62, [smoke_m[2], smoke_m[2], smoke_m[3], smoke_m[3]], [smoke_m[3]], rng)

	# --- свет: холодная луна слева, маджента-контровой, тёплый огонь справа
	_dir_light(world, Vector3(-11, 15, 13), Vector3(0.5, 3.0, 0.0), Color(0.5, 0.64, 1.0), 1.0, true)
	_dir_light(world, Vector3(13, 9, -9), Vector3(1.0, 3.5, 0.0), Color(1.0, 0.3, 0.62), 0.9, false)
	_dir_light(world, Vector3(-13, 4, 7), Vector3(0.0, 3.0, 0.0), Color(0.35, 0.82, 1.0), 0.3, false)
	_omni(world, Vector3(3.7, 2.7, 2.5), Color(1.0, 0.55, 0.2), 2.7, 9.0, 1.55)
	_omni(world, Vector3(3.7, 4.0, 1.3), Color(1.0, 0.78, 0.36), 1.7, 6.0, 1.5)
	_omni(world, Vector3(3.4, 6.6, -0.8), Color(1.0, 0.5, 0.18), 1.3, 6.0, 1.5)
	_omni(world, Vector3(-1.6, 2.2, 1.4), Color(1.0, 0.62, 0.3), 0.45, 4.5, 1.6)
	_omni(world, Vector3(0.0, 1.3, 1.2), Color(1.0, 0.68, 0.35), 0.5, 3.2, 1.6)
	_camera(world, cam_pos, cam_tgt, cam_fov)
