class_name DestructionFx
extends Node3D
## Визуальные эффекты разрушения (в духе Teardown): дым, пыль, сыплющаяся крошка, угли и искры.
## Всё живёт в трёх пулах MultiMesh (клубы дыма/пыли, твёрдая крошка, светящиеся угли/искры),
## которые симулируются вручную в _process: слоты переиспользуются по кругу, узлы в рантайме
## не создаются и не удаляются. Эффекты чисто декоративные: не трогают воксели, тела, урон и
## счётчики прогресса, а нагрузки на графику масштабируются пресетом Gfx (particle_mult).
##
## Источники событий:
##  - Events.carve_fx   — после каждого удара/выстрела по воксельному миру (пыль в проломе + осыпание);
##  - Events.contact_fx — контактные удары обломков, крошка и трещина (пыль в точке удара и вдоль трещины);
##  - Events.impact_fx  — удары по мебели/плитам/обломкам (лёгкий пыльный отклик, зовётся из GameWorld);
##  - огонь             — читается из voxel.fires: дым и угольки над каждым горящим вокселем;
##  - взрыв             — GameWorld зовёт explosion(): пылевое кольцо, столб дыма, угли, тление воронки.

const MAX_PUFFS := 192
const MAX_BITS := 256
const MAX_GLOWS := 128
const MAX_STREAMS := 48
const MAX_SMOLDERS := 6
const CRUMB_GRAVITY := 11.0

var voxel: VoxelWorld = null

# Статистика (для автотеста fx и отладки).
var stat_events := 0
var stat_puffs_spawned := 0
var stat_bits_spawned := 0
var stat_glows_spawned := 0
var stat_trickles := 0
var stat_explosions := 0

var _time := 0.0
var _rng := RandomNumberGenerator.new()
var _wind := Vector3(0.3, 0.0, 0.1)
var _hidden_xf := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -300.0, 0.0))

var _puff_mm: MultiMeshInstance3D
var _bit_mm: MultiMeshInstance3D
var _glow_mm: MultiMeshInstance3D
var _puffs: Array = []
var _bits: Array = []
var _glows: Array = []
var _puff_cursor := 0
var _bit_cursor := 0
var _glow_cursor := 0
var _live_puffs := 0
var _live_bits := 0
var _live_glows := 0

# Потоки осыпания: из точки под потолком пролома сыплется крошка и мелкая пыль.
var _streams: Array = []

# Тление воронки после взрыва.
var _smolders: Array = []

# Огонь: у каждого очага свой след, чтобы замечать потухшие и выпускать дым/угольки.
var _fire_seen: Dictionary = {}
var _fire_smoke_acc := 0.0
var _fire_ember_acc := 0.0
var _fire_idx := 0

# Ограничение частоты лёгких откликов на удар (инструмент бьёт несколько раз в секунду).
var _impact_ms: Dictionary = {}


func _ready() -> void:
	_rng.seed = 424242
	_build_pools()
	if not Events.carve_fx.is_connected(_on_carve_fx):
		Events.carve_fx.connect(_on_carve_fx)
	if not Events.contact_fx.is_connected(_on_contact_fx):
		Events.contact_fx.connect(_on_contact_fx)


# ------------------------------------------------------------------ Пулы

func _blob_texture(size: int = 64) -> ImageTexture:
	# Мягкий «клуб» с чуть рваным краем: радиальный градиент, промодулированный углом.
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := float(size - 1) * 0.5
	for y in size:
		for x in size:
			var dx := (float(x) - c) / c
			var dy := (float(y) - c) / c
			var r := sqrt(dx * dx + dy * dy)
			var ang := atan2(dy, dx)
			var wob := 0.88 + 0.1 * sin(ang * 3.0 + 0.7) + 0.06 * sin(ang * 5.0 - 1.3)
			var q := clampf(1.0 - r / wob, 0.0, 1.0)
			# Мягкий центр без плоского «блина» и плавный край — клуб читается как дым, а не как круг.
			var a := q * q * (3.0 - 2.0 * q) * q
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _billboard_material(tex: Texture2D, additive: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.disable_receive_shadows = true
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


func _make_mm_node(node_name: String, mesh: Mesh, material: Material, capacity: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = capacity
	mm.visible_instance_count = capacity
	for i in capacity:
		mm.set_instance_transform(i, _hidden_xf)
		mm.set_instance_color(i, Color(0, 0, 0, 0))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# Инстансы разбросаны по всей карте: без большого AABB MultiMesh отсекается по пустому старту.
	mmi.custom_aabb = AABB(Vector3(-300.0, -80.0, -300.0), Vector3(600.0, 300.0, 600.0))
	add_child(mmi)
	return mmi


func _build_pools() -> void:
	var tex := _blob_texture(64)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_puff_mm = _make_mm_node("Puffs", quad, _billboard_material(tex, false), MAX_PUFFS)
	_glow_mm = _make_mm_node("Glows", quad, _billboard_material(tex, true), MAX_GLOWS)
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var bit_mat := StandardMaterial3D.new()
	bit_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bit_mat.vertex_color_use_as_albedo = true
	bit_mat.roughness = 1.0
	bit_mat.disable_receive_shadows = true
	_bit_mm = _make_mm_node("Bits", box, bit_mat, MAX_BITS)
	for i in MAX_PUFFS:
		_puffs.append(_new_puff())
	for i in MAX_BITS:
		_bits.append(_new_bit())
	for i in MAX_GLOWS:
		_glows.append(_new_glow())


func _new_puff() -> Dictionary:
	return {"on": false, "pos": Vector3.ZERO, "vel": Vector3.ZERO, "age": 0.0, "life": 1.0, "s0": 0.2, "s1": 0.8, "col": Color.WHITE, "a": 0.2, "drag": 1.2, "lift": 0.2}


func _new_bit() -> Dictionary:
	return {"on": false, "pos": Vector3.ZERO, "vel": Vector3.ZERO, "age": 0.0, "life": 1.0, "size": 0.02, "col": Color.WHITE, "grav": CRUMB_GRAVITY, "drag": 0.15}


func _new_glow() -> Dictionary:
	return {"on": false, "pos": Vector3.ZERO, "vel": Vector3.ZERO, "age": 0.0, "life": 1.0, "s0": 0.03, "s1": 0.01, "col": Color.WHITE, "grav": 0.0, "drag": 0.4, "ph": 0.0}


func _mult() -> float:
	return clampf(Gfx.particle_mult(), 0.3, 2.0)


func _puff_limit() -> int:
	return clampi(int(round(float(MAX_PUFFS) * 0.72 * _mult())), 48, MAX_PUFFS)


func _bit_limit() -> int:
	return clampi(int(round(128.0 * _mult())), 48, MAX_BITS)


func _glow_limit() -> int:
	return clampi(int(round(64.0 * _mult())), 24, MAX_GLOWS)


# ------------------------------------------------------------------ Спавн частиц

func _spawn_puff(pos: Vector3, vel: Vector3, s0: float, s1: float, col: Color, alpha: float, life: float, drag: float = 1.2, lift: float = 0.2) -> void:
	var limit := _puff_limit()
	var idx := _puff_cursor
	_puff_cursor = (idx + 1) % limit
	var p: Dictionary = _puffs[idx]
	p["on"] = true
	p["pos"] = pos
	p["vel"] = vel
	p["age"] = 0.0
	p["life"] = maxf(0.05, life)
	p["s0"] = s0
	p["s1"] = s1
	p["col"] = col
	p["a"] = alpha
	p["drag"] = drag
	p["lift"] = lift
	stat_puffs_spawned += 1


func _spawn_bit(pos: Vector3, vel: Vector3, col: Color, size: float, life: float, grav: float = CRUMB_GRAVITY, drag: float = 0.15) -> void:
	var limit := _bit_limit()
	var idx := _bit_cursor
	_bit_cursor = (idx + 1) % limit
	var b: Dictionary = _bits[idx]
	b["on"] = true
	b["pos"] = pos
	b["vel"] = vel
	b["age"] = 0.0
	b["life"] = maxf(0.05, life)
	b["size"] = size
	b["col"] = col
	b["grav"] = grav
	b["drag"] = drag
	stat_bits_spawned += 1


func _spawn_glow(pos: Vector3, vel: Vector3, col: Color, s0: float, s1: float, life: float, grav: float = 0.0, drag: float = 0.4) -> void:
	var limit := _glow_limit()
	var idx := _glow_cursor
	_glow_cursor = (idx + 1) % limit
	var g: Dictionary = _glows[idx]
	g["on"] = true
	g["pos"] = pos
	g["vel"] = vel
	g["age"] = 0.0
	g["life"] = maxf(0.05, life)
	g["s0"] = s0
	g["s1"] = s1
	g["col"] = col
	g["grav"] = grav
	g["drag"] = drag
	g["ph"] = _rng.randf() * TAU
	stat_glows_spawned += 1


# ------------------------------------------------------------------ Симуляция

func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	if dt <= 0.0:
		return
	_time += dt
	_update_puffs(dt)
	_update_bits(dt)
	_update_glows(dt)
	_update_streams(dt)
	_update_smolders(dt)
	_update_fire(dt)


func _update_puffs(dt: float) -> void:
	var mm := _puff_mm.multimesh
	var live := 0
	for i in MAX_PUFFS:
		var p: Dictionary = _puffs[i]
		if not bool(p["on"]):
			continue
		var age: float = float(p["age"]) + dt
		var life: float = float(p["life"])
		if age >= life:
			p["on"] = false
			mm.set_instance_transform(i, _hidden_xf)
			mm.set_instance_color(i, Color(0, 0, 0, 0))
			continue
		p["age"] = age
		var t := age / life
		var vel: Vector3 = p["vel"]
		vel *= maxf(0.0, 1.0 - float(p["drag"]) * dt)
		vel.y += float(p["lift"]) * dt
		vel += _wind * dt
		var pos: Vector3 = (p["pos"] as Vector3) + vel * dt
		p["pos"] = pos
		p["vel"] = vel
		var sz: float = lerpf(float(p["s0"]), float(p["s1"]), sqrt(t))
		var a: float = float(p["a"]) * clampf(t / 0.1, 0.0, 1.0) * pow(clampf(1.0 - t, 0.0, 1.0), 1.15)
		var col: Color = p["col"]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sz, sz, sz)), pos))
		mm.set_instance_color(i, Color(col.r, col.g, col.b, a))
		live += 1
	_live_puffs = live


func _update_bits(dt: float) -> void:
	var mm := _bit_mm.multimesh
	var live := 0
	for i in MAX_BITS:
		var b: Dictionary = _bits[i]
		if not bool(b["on"]):
			continue
		var age: float = float(b["age"]) + dt
		var life: float = float(b["life"])
		if age >= life:
			b["on"] = false
			mm.set_instance_transform(i, _hidden_xf)
			mm.set_instance_color(i, Color(0, 0, 0, 0))
			continue
		b["age"] = age
		var t := age / life
		var vel: Vector3 = b["vel"]
		vel.y -= float(b["grav"]) * dt
		vel *= maxf(0.0, 1.0 - float(b["drag"]) * dt)
		var pos: Vector3 = (b["pos"] as Vector3) + vel * dt
		b["pos"] = pos
		b["vel"] = vel
		var sz: float = float(b["size"]) * (1.0 - 0.3 * t)
		var a: float = clampf((1.0 - t) / 0.3, 0.0, 1.0)
		var col: Color = b["col"]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sz, sz, sz)), pos))
		mm.set_instance_color(i, Color(col.r, col.g, col.b, a))
		live += 1
	_live_bits = live


func _update_glows(dt: float) -> void:
	var mm := _glow_mm.multimesh
	var live := 0
	for i in MAX_GLOWS:
		var g: Dictionary = _glows[i]
		if not bool(g["on"]):
			continue
		var age: float = float(g["age"]) + dt
		var life: float = float(g["life"])
		if age >= life:
			g["on"] = false
			mm.set_instance_transform(i, _hidden_xf)
			mm.set_instance_color(i, Color(0, 0, 0, 0))
			continue
		g["age"] = age
		var t := age / life
		var vel: Vector3 = g["vel"]
		vel.y -= float(g["grav"]) * dt
		vel *= maxf(0.0, 1.0 - float(g["drag"]) * dt)
		vel += _wind * dt * 0.6
		var pos: Vector3 = (g["pos"] as Vector3) + vel * dt
		g["pos"] = pos
		g["vel"] = vel
		var sz: float = lerpf(float(g["s0"]), float(g["s1"]), t)
		var flick: float = 0.72 + 0.28 * sin(_time * 34.0 + float(g["ph"]))
		var a: float = clampf((1.0 - t) / 0.45, 0.0, 1.0) * flick
		var col: Color = g["col"]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sz, sz, sz)), pos))
		mm.set_instance_color(i, Color(col.r, col.g, col.b, a))
		live += 1
	_live_glows = live


# ------------------------------------------------------------------ Материалы

## Визуальный характер материала: цвет пыли и крошки, склонность осыпаться (trickle), размер крошки.
func _style(mat: int) -> Dictionary:
	match mat:
		VoxelMaterials.Mat.PLASTER:
			return {"dust": Color(0.84, 0.86, 0.88), "grit": Color(0.9, 0.91, 0.92), "trickle": 1.0, "size": 0.02, "puff": 1.0, "glitter": false}
		VoxelMaterials.Mat.WALLPAPER:
			return {"dust": Color(0.72, 0.76, 0.8), "grit": Color(0.8, 0.82, 0.84), "trickle": 0.9, "size": 0.018, "puff": 0.9, "glitter": false}
		VoxelMaterials.Mat.BRICK:
			return {"dust": Color(0.56, 0.36, 0.31), "grit": Color(0.6, 0.36, 0.3), "trickle": 0.6, "size": 0.026, "puff": 0.9, "glitter": false}
		VoxelMaterials.Mat.BRICK_DARK:
			return {"dust": Color(0.36, 0.36, 0.38), "grit": Color(0.34, 0.33, 0.36), "trickle": 0.45, "size": 0.026, "puff": 0.9, "glitter": false}
		VoxelMaterials.Mat.CONCRETE:
			return {"dust": Color(0.64, 0.67, 0.7), "grit": Color(0.6, 0.63, 0.66), "trickle": 0.5, "size": 0.022, "puff": 0.9, "glitter": false}
		VoxelMaterials.Mat.STONE:
			return {"dust": Color(0.6, 0.62, 0.64), "grit": Color(0.52, 0.54, 0.56), "trickle": 0.45, "size": 0.022, "puff": 0.9, "glitter": false}
		VoxelMaterials.Mat.TILE:
			return {"dust": Color(0.72, 0.76, 0.8), "grit": Color(0.7, 0.74, 0.78), "trickle": 0.55, "size": 0.02, "puff": 0.9, "glitter": false}
		VoxelMaterials.Mat.WOOD:
			return {"dust": Color(0.62, 0.5, 0.38), "grit": Color(0.58, 0.45, 0.3), "trickle": 0.4, "size": 0.016, "puff": 0.6, "glitter": false}
		VoxelMaterials.Mat.WOOD_DARK:
			return {"dust": Color(0.42, 0.35, 0.3), "grit": Color(0.4, 0.32, 0.26), "trickle": 0.4, "size": 0.016, "puff": 0.6, "glitter": false}
		VoxelMaterials.Mat.DECK:
			return {"dust": Color(0.56, 0.47, 0.38), "grit": Color(0.52, 0.42, 0.32), "trickle": 0.45, "size": 0.016, "puff": 0.6, "glitter": false}
		VoxelMaterials.Mat.FENCE:
			return {"dust": Color(0.72, 0.74, 0.76), "grit": Color(0.72, 0.74, 0.76), "trickle": 0.35, "size": 0.018, "puff": 0.6, "glitter": false}
		VoxelMaterials.Mat.ROOF:
			return {"dust": Color(0.36, 0.38, 0.42), "grit": Color(0.3, 0.32, 0.36), "trickle": 0.5, "size": 0.02, "puff": 0.8, "glitter": false}
		VoxelMaterials.Mat.BARK:
			return {"dust": Color(0.42, 0.35, 0.28), "grit": Color(0.36, 0.29, 0.22), "trickle": 0.35, "size": 0.02, "puff": 0.6, "glitter": false}
		VoxelMaterials.Mat.LEAVES:
			return {"dust": Color(0.34, 0.45, 0.3), "grit": Color(0.28, 0.4, 0.25), "trickle": 0.3, "size": 0.026, "puff": 0.5, "glitter": false}
		VoxelMaterials.Mat.GLASS:
			return {"dust": Color(0.84, 0.88, 0.9), "grit": Color(0.86, 0.93, 0.96), "trickle": 0.8, "size": 0.016, "puff": 0.45, "glitter": true}
		VoxelMaterials.Mat.CHAR:
			return {"dust": Color(0.16, 0.15, 0.15), "grit": Color(0.12, 0.11, 0.11), "trickle": 0.3, "size": 0.02, "puff": 0.7, "glitter": false}
		_:
			return {"dust": Color(0.62, 0.62, 0.62), "grit": Color(0.58, 0.58, 0.58), "trickle": 0.4, "size": 0.02, "puff": 0.8, "glitter": false}


func _dominant_mat(mats: Dictionary) -> int:
	var best := 0
	var best_n := -1
	for k in mats.keys():
		var n: int = int(mats[k])
		if n > best_n:
			best_n = n
			best = int(k)
	return best


# ------------------------------------------------------------------ События

func _on_carve_fx(center: Vector3, tool: String, mats: Dictionary, points: Array, count: int) -> void:
	stat_events += 1
	if mats.is_empty() or count <= 0:
		return
	var blast: bool = tool == "c4" or tool == "rpg" or tool == "barrel" or tool == "explosion" or tool == "blast"
	if blast:
		# Взрыв рисует explosion(): пылевое кольцо и столб дыма, здесь только осыпание из краёв пролома.
		_spawn_trickles(points, mats, count)
		return
	var mat := _dominant_mat(mats)
	var st := _style(mat)
	var mult := _mult()
	# 1. Облако пыли в проломе: тем больше, чем больше выбито вокселей.
	var np := clampi(int(round((1.5 + float(count) * 0.16) * mult)), 1, 9)
	for i in np:
		var off := Vector3(_rng.randf_range(-0.16, 0.16), _rng.randf_range(-0.12, 0.2), _rng.randf_range(-0.16, 0.16))
		var vel := Vector3(_rng.randf_range(-0.35, 0.35), _rng.randf_range(0.05, 0.35), _rng.randf_range(-0.35, 0.35))
		var col: Color = (st["dust"] as Color).lightened(_rng.randf_range(-0.04, 0.07))
		_spawn_puff(center + off, vel, _rng.randf_range(0.12, 0.22), _rng.randf_range(0.45, 0.85) * float(st["puff"]) * (0.8 + 0.04 * minf(float(count), 40.0)), col, _rng.randf_range(0.15, 0.25), _rng.randf_range(0.8, 1.6), 1.3, 0.18)
	# 2. Крошка/опилки/искры из центра удара.
	var nb := clampi(int(round((2.0 + float(count) * 0.22) * mult)), 1, 16)
	for i in nb:
		var d := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.15, 1.0), _rng.randf_range(-1.0, 1.0))
		if d.length_squared() < 0.01:
			d = Vector3.UP
		d = d.normalized()
		var gcol: Color = (st["grit"] as Color).lightened(_rng.randf_range(-0.1, 0.12))
		_spawn_bit(center + d * _rng.randf_range(0.02, 0.14), d * _rng.randf_range(0.9, 3.2), gcol, float(st["size"]) * _rng.randf_range(0.6, 1.35), _rng.randf_range(0.45, 0.85))
	# 3. Особые инструменты: лазер/терморез дают дым и искры, пистолет — короткий пыльный хлопок.
	if tool == "laser" or tool == "thermite":
		var warm: Color = Color(1.0, 0.62, 0.25) if tool == "thermite" else Color(0.55, 0.92, 1.0)
		for i in clampi(int(round(3.0 * mult)), 1, 5):
			_spawn_glow(center + Vector3(_rng.randf_range(-0.06, 0.06), _rng.randf_range(0.0, 0.12), _rng.randf_range(-0.06, 0.06)), Vector3(_rng.randf_range(-0.7, 0.7), _rng.randf_range(0.1, 1.1), _rng.randf_range(-0.7, 0.7)), warm, _rng.randf_range(0.02, 0.035), 0.006, _rng.randf_range(0.3, 0.6), 4.0, 0.8)
		_spawn_puff(center + Vector3(0.0, 0.05, 0.0), Vector3(_rng.randf_range(-0.1, 0.1), _rng.randf_range(0.3, 0.55), _rng.randf_range(-0.1, 0.1)), 0.1, _rng.randf_range(0.35, 0.55), Color(0.5, 0.5, 0.52), 0.2, _rng.randf_range(0.7, 1.2), 0.9, 0.3)
	# 4. Осыпание из краёв пролома.
	_spawn_trickles(points, mats, count)


func _spawn_trickles(points: Array, mats: Dictionary, count: int) -> void:
	if points.is_empty():
		return
	var fallback_mat := _dominant_mat(mats)
	var added := 0
	for pt in points:
		if added >= 8:
			break
		var pd: Dictionary = pt
		var pmat: int = int(pd.get("mat", fallback_mat))
		var pst := _style(pmat)
		if _rng.randf() > 0.35 + 0.55 * float(pst["trickle"]):
			continue
		var pos: Vector3 = pd["p"]
		if add_trickle(pos, pmat, clampf(0.5 + float(count) * 0.03, 0.5, 1.4)):
			added += 1


## Запускает поток осыпания из точки (обычно снизу от оставшегося вокселя над проломом).
func add_trickle(pos: Vector3, mat: int, strength: float = 1.0) -> bool:
	var st := _style(mat)
	var tr: float = float(st["trickle"])
	if tr <= 0.01 or _streams.size() >= MAX_STREAMS:
		return false
	for s in _streams:
		if (s["pos"] as Vector3).distance_squared_to(pos) < 0.015:
			return false
	var dur: float = clampf((0.55 + 0.5 * _rng.randf()) * (0.65 + 0.55 * tr), 0.35, 1.6)
	_streams.append({
		"pos": pos,
		"mat": mat,
		"style": st,
		"age": 0.0,
		"dur": dur,
		"rate": (5.0 + 9.0 * tr) * clampf(0.65 + 0.5 * strength, 0.5, 1.6),
		"acc": _rng.randf(),
		"acc_p": _rng.randf(),
	})
	stat_trickles += 1
	return true


func _on_contact_fx(pos: Vector3, normal: Vector3, mats: Dictionary, energy: float, kind: String, points: Array) -> void:
	stat_events += 1
	var mult := _mult()
	var mat := _dominant_mat(mats)
	if kind == "crack":
		# Пылевой след вдоль линии трещины/крошки + осыпающиеся кусочки.
		if points.is_empty():
			return
		var stc := _style(mat if mat != 0 else VoxelMaterials.Mat.CONCRETE)
		var np := clampi(int(round((2.0 + float(points.size()) * 0.4) * mult)), 1, 8)
		for i in np:
			var pp: Vector3 = points[_rng.randi() % points.size()]
			var col: Color = (stc["dust"] as Color).lightened(_rng.randf_range(-0.04, 0.12))
			_spawn_puff(pp + Vector3(_rng.randf_range(-0.08, 0.08), _rng.randf_range(-0.08, 0.08), _rng.randf_range(-0.08, 0.08)), Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.05, 0.25), _rng.randf_range(-0.2, 0.2)), 0.09, _rng.randf_range(0.32, 0.56), col, _rng.randf_range(0.14, 0.24), _rng.randf_range(0.7, 1.2), 1.4, 0.1)
		var nb := clampi(int(round(float(points.size()) * 0.8 * mult)), 1, 12)
		for i in nb:
			var pp2: Vector3 = points[_rng.randi() % points.size()]
			_spawn_bit(pp2 + Vector3(_rng.randf_range(-0.06, 0.06), _rng.randf_range(-0.06, 0.06), _rng.randf_range(-0.06, 0.06)), Vector3(_rng.randf_range(-0.8, 0.8), _rng.randf_range(-0.1, 0.6), _rng.randf_range(-0.8, 0.8)), (stc["grit"] as Color), float(stc["size"]) * _rng.randf_range(0.7, 1.4), _rng.randf_range(0.5, 0.9))
		# Немного осыпания из-под найденных точек (если над ними ещё есть материал).
		for i in mini(2, points.size()):
			var pp3: Vector3 = points[_rng.randi() % points.size()]
			add_trickle(pp3, mat if mat != 0 else VoxelMaterials.Mat.CONCRETE, 0.8)
		return
	# Удар о статику/землю/другое тело: пыль и крошка в точке контакта.
	var st := _style(mat if mat != 0 else VoxelMaterials.Mat.CONCRETE)
	var power := clampf(sqrt(maxf(energy, 0.0)) * 0.12, 0.25, 1.6)
	var n := normal.normalized() if normal.length_squared() > 0.01 else Vector3.UP
	var np2 := clampi(int(round((2.0 + power * 5.0) * mult)), 1, 10)
	for i in np2:
		var off := Vector3(_rng.randf_range(-0.16, 0.16), _rng.randf_range(-0.1, 0.18), _rng.randf_range(-0.16, 0.16))
		var vel := n * _rng.randf_range(0.2, 1.0) * power + Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(0.0, 0.4), _rng.randf_range(-0.5, 0.5))
		var col: Color = (st["dust"] as Color).lightened(_rng.randf_range(-0.04, 0.1))
		_spawn_puff(pos + off, vel, 0.12, _rng.randf_range(0.45, 0.8) * power, col, _rng.randf_range(0.16, 0.3), _rng.randf_range(0.8, 1.5), 1.4, 0.15)
	var nb2 := clampi(int(round((2.0 + power * 6.0) * mult)), 1, 14)
	for i in nb2:
		var d := (n + Vector3(_rng.randf_range(-0.7, 0.7), _rng.randf_range(-0.2, 0.7), _rng.randf_range(-0.7, 0.7))).normalized()
		_spawn_bit(pos + n * 0.04, d * _rng.randf_range(0.8, 2.8) * power, (st["grit"] as Color), float(st["size"]) * _rng.randf_range(0.6, 1.4), _rng.randf_range(0.5, 0.9))


## Лёгкий отклик на удар инструментом (вызывается из GameWorld._on_impact_fx для любых целей).
func impact(pos: Vector3, normal: Vector3, tool: String, color: Color, big: bool) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_impact_ms.get(tool, -1000)) < 35:
		return
	_impact_ms[tool] = now
	var mult := _mult()
	var n := normal.normalized() if normal.length_squared() > 0.01 else Vector3.UP
	var dust := color.lightened(0.28)
	dust = Color(dust.r, dust.g, dust.b, 1.0)
	var np := clampi(int(round((1.0 + (1.0 if big else 0.0)) * mult)), 1, 3)
	for i in np:
		var off := Vector3(_rng.randf_range(-0.1, 0.1), _rng.randf_range(-0.08, 0.12), _rng.randf_range(-0.1, 0.1))
		var vel := n * _rng.randf_range(0.25, 0.9) + Vector3(_rng.randf_range(-0.25, 0.25), _rng.randf_range(0.0, 0.3), _rng.randf_range(-0.25, 0.25))
		_spawn_puff(pos + off, vel, 0.08, _rng.randf_range(0.28, 0.5), dust, _rng.randf_range(0.14, 0.24), _rng.randf_range(0.55, 1.0), 1.6, 0.12)
	var nb := clampi(int(round((1.0 if not big else 3.0) * mult)), 1, 5)
	for i in nb:
		var d := (n + Vector3(_rng.randf_range(-0.8, 0.8), _rng.randf_range(-0.2, 0.8), _rng.randf_range(-0.8, 0.8))).normalized()
		_spawn_bit(pos + n * 0.03, d * _rng.randf_range(0.7, 2.0), color, _rng.randf_range(0.012, 0.024), _rng.randf_range(0.35, 0.7))
	if tool == "laser" or tool == "thermite":
		for i in 1:
			_spawn_glow(pos + n * 0.03, (n + Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf_range(0.0, 0.8), _rng.randf_range(-0.6, 0.6))).normalized() * _rng.randf_range(0.8, 1.8), Color(1.0, 0.65, 0.28) if tool == "thermite" else Color(0.55, 0.92, 1.0), _rng.randf_range(0.02, 0.03), 0.005, _rng.randf_range(0.3, 0.55), 4.0, 0.8)


## Взрыв: пылевое кольцо по низу, столб дыма, угли и тлеющая воронка (2–3 с дыма после вспышки).
func explosion(pos: Vector3, radius: float) -> void:
	stat_explosions += 1
	var mult := _mult()
	var r := maxf(radius, 0.5)
	var dust := Color(0.56, 0.53, 0.5)
	var nd := clampi(int(round(14.0 * mult)), 4, 26)
	for i in nd:
		var ang := TAU * float(i) / float(nd) + _rng.randf_range(-0.2, 0.2)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var p := pos + dir * r * _rng.randf_range(0.25, 0.55) + Vector3(0.0, _rng.randf_range(-0.3, 0.15), 0.0)
		var v := dir * _rng.randf_range(1.8, 4.2) + Vector3(0.0, _rng.randf_range(0.2, 0.9), 0.0)
		_spawn_puff(p, v, 0.35, _rng.randf_range(1.0, 1.6), dust.lightened(_rng.randf_range(-0.06, 0.1)), _rng.randf_range(0.2, 0.32), _rng.randf_range(1.2, 2.0), 1.6, 0.12)
	var ns := clampi(int(round(7.0 * mult)), 3, 14)
	for i in ns:
		var p2 := pos + Vector3(_rng.randf_range(-r * 0.25, r * 0.25), _rng.randf_range(0.1, 0.7), _rng.randf_range(-r * 0.25, r * 0.25))
		var c2 := Color(0.2, 0.19, 0.19).lerp(Color(0.36, 0.34, 0.33), _rng.randf())
		_spawn_puff(p2, Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(1.1, 2.4), _rng.randf_range(-0.5, 0.5)), 0.4, _rng.randf_range(1.3, 2.1), c2, _rng.randf_range(0.3, 0.42), _rng.randf_range(1.8, 2.8), 0.9, 0.3)
	var ng := clampi(int(round(12.0 * mult)), 4, 20)
	for i in ng:
		var d := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(0.1, 1.2), _rng.randf_range(-1.0, 1.0))
		if d.length_squared() < 0.01:
			d = Vector3.UP
		d = d.normalized()
		_spawn_glow(pos + d * _rng.randf_range(0.1, 0.5), d * _rng.randf_range(2.5, 7.0), Color(1.0, 0.62, 0.2), _rng.randf_range(0.03, 0.06), 0.008, _rng.randf_range(0.5, 1.1), 7.0, 1.2)
	var nb := clampi(int(round(10.0 * mult)), 3, 16)
	for i in nb:
		var d2 := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(0.0, 1.0), _rng.randf_range(-1.0, 1.0))
		if d2.length_squared() < 0.01:
			d2 = Vector3.UP
		d2 = d2.normalized()
		_spawn_bit(pos + d2 * 0.2, d2 * _rng.randf_range(2.5, 6.5), Color(0.4, 0.37, 0.33), _rng.randf_range(0.018, 0.04), _rng.randf_range(0.7, 1.2))
	_smolders.append({"pos": pos, "t": _rng.randf_range(1.6, 2.6), "acc": 0.0, "acc_g": 0.0})
	while _smolders.size() > MAX_SMOLDERS:
		_smolders.remove_at(0)


# ------------------------------------------------------------------ Осыпание, тление, огонь

func _update_streams(dt: float) -> void:
	var mult := _mult()
	for i in range(_streams.size() - 1, -1, -1):
		var s: Dictionary = _streams[i]
		var age: float = float(s["age"]) + dt
		s["age"] = age
		var dur: float = float(s["dur"])
		if age >= dur:
			_streams.remove_at(i)
			continue
		# Поток к концу слабеет: крошка «высыпается».
		var k: float = 1.0 - clampf((age / dur - 0.55) / 0.45, 0.0, 1.0)
		var rate: float = float(s["rate"]) * (0.55 + 0.45 * mult)
		var acc: float = float(s["acc"]) + dt * rate * k
		var emitted := 0
		while acc >= 1.0 and emitted < 6:
			acc -= 1.0
			emitted += 1
			_emit_trickle_bit(s)
		s["acc"] = acc
		# Мелкая пыльца в месте осыпания.
		var acc_p: float = float(s["acc_p"]) + dt * 2.2 * mult
		if acc_p >= 1.0:
			acc_p -= 1.0
			var st: Dictionary = s["style"]
			var sp: Vector3 = s["pos"]
			_spawn_puff(sp + Vector3(_rng.randf_range(-0.04, 0.04), -0.02, _rng.randf_range(-0.04, 0.04)), Vector3(_rng.randf_range(-0.08, 0.08), -0.1, _rng.randf_range(-0.08, 0.08)), 0.06, _rng.randf_range(0.22, 0.36), st["dust"], 0.15, _rng.randf_range(0.5, 0.9), 1.4, -0.08)
		s["acc_p"] = acc_p


func _emit_trickle_bit(s: Dictionary) -> void:
	var st: Dictionary = s["style"]
	var p: Vector3 = s["pos"]
	var side := Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)).normalized()
	var vel: Vector3 = side * _rng.randf_range(0.04, 0.32) + Vector3(0.0, _rng.randf_range(-0.5, -0.08), 0.0)
	var col: Color = (st["grit"] as Color).lightened(_rng.randf_range(-0.12, 0.12))
	var sz: float = float(st["size"]) * _rng.randf_range(0.55, 1.35)
	var bp := p + Vector3(_rng.randf_range(-0.045, 0.045), _rng.randf_range(-0.02, 0.02), _rng.randf_range(-0.045, 0.045))
	_spawn_bit(bp, vel, col, sz, _rng.randf_range(0.6, 1.05), CRUMB_GRAVITY, 0.15)
	if bool(st.get("glitter", false)) and _rng.randf() < 0.25:
		_spawn_glow(bp, vel * 0.8, Color(0.95, 0.9, 0.75), 0.03, 0.005, 0.35, 9.0, 0.5)


func _update_smolders(dt: float) -> void:
	if _smolders.is_empty():
		return
	var mult := _mult()
	for i in range(_smolders.size() - 1, -1, -1):
		var s: Dictionary = _smolders[i]
		var t: float = float(s["t"]) - dt
		s["t"] = t
		if t <= 0.0:
			_smolders.remove_at(i)
			continue
		var push: float = clampf(t / 1.5, 0.2, 1.0)
		s["acc"] = float(s["acc"]) + dt * 4.5 * push * mult
		while float(s["acc"]) >= 1.0:
			s["acc"] = float(s["acc"]) - 1.0
			var p: Vector3 = (s["pos"] as Vector3) + Vector3(_rng.randf_range(-0.35, 0.35), _rng.randf_range(0.0, 0.25), _rng.randf_range(-0.35, 0.35))
			_spawn_puff(p, Vector3(_rng.randf_range(-0.15, 0.15), _rng.randf_range(0.35, 0.8), _rng.randf_range(-0.15, 0.15)), 0.15, _rng.randf_range(0.5, 0.9), Color(0.25, 0.24, 0.24), 0.22 * push + 0.06, _rng.randf_range(1.1, 1.9), 0.8, 0.2)
		s["acc_g"] = float(s["acc_g"]) + dt * 1.6 * push * mult
		while float(s["acc_g"]) >= 1.0:
			s["acc_g"] = float(s["acc_g"]) - 1.0
			_spawn_glow((s["pos"] as Vector3) + Vector3(_rng.randf_range(-0.3, 0.3), 0.05, _rng.randf_range(-0.3, 0.3)), Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(0.4, 0.9), _rng.randf_range(-0.2, 0.2)), Color(1.0, 0.5, 0.15), 0.02, 0.004, _rng.randf_range(0.4, 0.8), -0.1, 0.4)


func _update_fire(dt: float) -> void:
	if not is_instance_valid(voxel):
		return
	var fires: Dictionary = voxel.fires
	if fires.is_empty():
		_fire_seen.clear()
		_fire_smoke_acc = 0.0
		_fire_ember_acc = 0.0
		return
	var mult := _mult()
	var keys: Array = fires.keys()
	var seen := {}
	for k in keys:
		seen[k] = true
		if not _fire_seen.has(k):
			_fire_seen[k] = true
	# Потухшие очаги дают прощальный клуб дыма.
	for k in _fire_seen.keys():
		if not seen.has(k):
			_fire_seen.erase(k)
			var wp: Vector3 = voxel.cell_world_center(k) + Vector3(0.0, 0.12, 0.0)
			_spawn_puff(wp, Vector3(_rng.randf_range(-0.1, 0.1) + _wind.x * 0.3, _rng.randf_range(0.5, 0.9), _rng.randf_range(-0.1, 0.1) + _wind.z * 0.3), 0.16, _rng.randf_range(0.5, 0.75), Color(0.2, 0.19, 0.19), 0.3, _rng.randf_range(1.1, 1.7), 0.8, 0.2)
	# Дым: общий бюджет клубов в секунду делится между всеми очагами по кругу.
	_fire_smoke_acc += dt * 24.0 * mult
	var guard := 0
	while _fire_smoke_acc >= 1.0 and guard < 8:
		_fire_smoke_acc -= 1.0
		guard += 1
		_fire_idx = (_fire_idx + 1) % keys.size()
		var c: Vector3i = keys[_fire_idx]
		var f: Dictionary = fires[c]
		var total := maxf(0.2, float(f.get("total", 1.0)))
		var life_k := clampf(float(f.get("t", 1.0)) / total, 0.0, 1.0)
		var p: Vector3 = voxel.cell_world_center(c) + Vector3(_rng.randf_range(-0.05, 0.05), _rng.randf_range(0.14, 0.26), _rng.randf_range(-0.05, 0.05))
		var col := Color(0.2, 0.19, 0.2).lerp(Color(0.46, 0.45, 0.46), life_k)
		_spawn_puff(p, Vector3(_rng.randf_range(-0.1, 0.1) + _wind.x * 0.5, _rng.randf_range(0.55, 1.15), _rng.randf_range(-0.1, 0.1) + _wind.z * 0.5), 0.12, _rng.randf_range(0.55, 0.95), col, _rng.randf_range(0.16, 0.26) * (1.0 - 0.35 * life_k), _rng.randf_range(1.3, 2.2), 0.55, 0.28)
	# Угольки.
	_fire_ember_acc += dt * 6.0 * mult
	guard = 0
	while _fire_ember_acc >= 1.0 and guard < 4:
		_fire_ember_acc -= 1.0
		guard += 1
		_fire_idx = (_fire_idx + 1) % keys.size()
		var c2: Vector3i = keys[_fire_idx]
		var p2: Vector3 = voxel.cell_world_center(c2) + Vector3(_rng.randf_range(-0.07, 0.07), _rng.randf_range(0.15, 0.3), _rng.randf_range(-0.07, 0.07))
		_spawn_glow(p2, Vector3(_rng.randf_range(-0.45, 0.45) + _wind.x, _rng.randf_range(0.8, 1.9), _rng.randf_range(-0.45, 0.45) + _wind.z), Color(1.0, 0.56, 0.16), _rng.randf_range(0.022, 0.04), 0.006, _rng.randf_range(0.55, 1.15), -0.25, 0.55)


# ------------------------------------------------------------------ Сервис для автотеста

func reset_stats() -> void:
	stat_events = 0
	stat_puffs_spawned = 0
	stat_bits_spawned = 0
	stat_glows_spawned = 0
	stat_trickles = 0
	stat_explosions = 0


func active_counts() -> Dictionary:
	return {
		"puffs": _live_puffs, "bits": _live_bits, "glows": _live_glows,
		"streams": _streams.size(), "smolders": _smolders.size(), "fires": _fire_seen.size(),
	}
