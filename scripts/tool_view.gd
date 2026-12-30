class_name ToolView
extends Node3D
## Модели инструментов от первого лица и их процедурные анимации.
## Все инструменты собраны из воксельных кубиков (ToolVox): приглушённая палитра «железа и мастерской»
## (тёмная сталь, воронёное железо, дерево, резина, тусклые краски), потёртости, царапины, грязь, ржавчина
## и сколы краски на выступах; яркие цвета — только у крошечных функциональных индикаторов (СИД, экран, линза).
## Инструменты освещаются тем же светом, что и мир (без собственной лампы у камеры), получают SSAO/контактные
## тени сцены и бликуют металлом при повороте. У каждого инструмента есть коллизия с миром: если замах или
## ствол упирается в стену, инструмент останавливается у поверхности и не проходит сквозь неё.
## Анимации переработаны в «тяжёлом» ключе: долгий замах, быстрый удар, отдача, пружинистое оседание,
## инерция при ходьбе/обзоре и просадка при приземлении.

signal action_triggered(tool_name: String)
signal action_tick(tool_name: String)

const TOOL_IDS := ["hammer", "drill", "jetpack", "c4", "mallet", "pistol", "rpg", "laser", "chainsaw", "jack", "thermite", "physicsgun", "portal", "crowbar", "ak", "grenade", "molotov", "jammer"]

# Тайминги состояний (сек).
const EQUIP_TIME := 0.42
const UNEQUIP_TIME := 0.2
const HAMMER_HIT := 0.33
const HAMMER_END := 0.72
const MALLET_HIT := 0.15
const MALLET_END := 0.36
const C4_HIT := 0.11
const C4_END := 0.42
const PISTOL_HIT := 0.02
const PISTOL_END := 0.26
const RPG_HIT := 0.18
const RPG_END := 0.98
const JACK_HIT := 0.24
const JACK_END := 0.62
const CROWBAR_HIT := 0.14
const CROWBAR_END := 0.4
const PORTAL_HIT := 0.06
const PORTAL_END := 0.32
const THROW_HIT := 0.16
const THROW_END := 0.5
const JAMMER_HIT := 0.12
const JAMMER_END := 0.45

var tools: Array[String] = ["hammer", "drill", "jetpack", "c4"]
var slot_index := -1
var current_tool := ""
var _pending_slot := -1
var _state := "hidden"
var _state_t := 0.0
var _trigger_held := false
var _impact_sent := false
var _tick_timer := 0.0
var _contact := false
var _drill_weight := 0.0
var _idle_time := 0.0
var _motion_time := 0.0
var _speed_ratio := 0.0
var _grounded := true
var _was_grounded := true
var _sway_x := 0.0
var _sway_y := 0.0
var _dip := 0.0
var _dip_v := 0.0
var _shake_imp := 0.0

var _roots: Dictionary = {}
var _rest: Dictionary = {}
var _probes: Dictionary = {}
var _mats: Dictionary = {}
# Скины инструментов: {tool_id: skin_id}; узлы накладок и эффектов (свет + парящие искры).
var skins: Dictionary = {}
var _skin_nodes: Dictionary = {}
var _skin_fx: Dictionary = {}
var _skin_active: Dictionary = {}
const SKIN_MAT_KEYS := {
	"drill": ["drill", "drill_bit"], "pistol": ["pistol", "pistol_slide"], "jack": ["jack", "jack_ram"],
}
var _drill_bit: Node3D
var _pistol_slide: Node3D
var _jack_ram: Node3D
var _c4_led_mat: StandardMaterial3D
var _laser_emissive: StandardMaterial3D
var _laser_beam: MeshInstance3D
var _laser_beam_core: MeshInstance3D
var _laser_beam_mat: ShaderMaterial
var _laser_core_mat: ShaderMaterial
var _laser_spark: MeshInstance3D
var _laser_spark_glow: MeshInstance3D
var _laser_spark_glow_mat: ShaderMaterial
var _laser_light: OmniLight3D
var _muzzle_flash: MeshInstance3D
var _muzzle_flash_mat: StandardMaterial3D
var _muzzle_flash_t := 0.0
var _thermite_glow_mat: StandardMaterial3D
var _thermite_flame: MeshInstance3D
var _thermite_light: OmniLight3D
var _phys_beam: MeshInstance3D
var _phys_beam_core: MeshInstance3D
var _phys_beam_mat: ShaderMaterial
var _phys_beam_core_mat: ShaderMaterial
var _phys_spark: MeshInstance3D
var _phys_spark_mat: ShaderMaterial
var _exclude: Array[RID] = []
var _block_amt := 0.0
## Демо-витрине в главном меню коллизия с миром не нужна (инструмент держит бот, а не камера).
var collision_enabled := true


func _ready() -> void:
	_build_hammer()
	_build_mallet()
	_build_drill()
	_build_c4()
	_build_pistol()
	_build_rpg()
	_build_laser()
	_build_chainsaw()
	_build_jack()
	_build_thermite()
	_build_physicsgun()
	_build_portal()
	_build_crowbar()
	_build_ak()
	_build_grenade()
	_build_molotov()
	_build_jammer()
	_build_fx()
	_hide_all()
	_apply_all_skins()
	# Модели инструментов дополнительно попадают на слой 3 (бит 4): его подсвечивает
	# мягкая лампа у камеры (player.gd), чтобы тёмный металл не сливался с ночным фоном.
	for mi in find_children("*", "MeshInstance3D", true, false):
		var mesh_i := mi as MeshInstance3D
		mesh_i.layers = 1 | 4


# ====================================================================== СКИНЫ

## Назначает скины инструментам: {tool_id: skin_id}. Можно вызывать до _ready (запомнит и применит после сборки).
func set_skins(new_skins: Dictionary) -> void:
	skins = {}
	for k in new_skins.keys():
		var tid := str(k)
		var sid := str(new_skins[k])
		if _roots.has(tid) and ToolSkins.is_valid(sid) and str(ToolSkins.skin(sid).get("tool", "")) == tid:
			skins[tid] = sid
	if not _roots.is_empty():
		_apply_all_skins()


## Скин, реально надетый на инструмент (с учётом подмены на классику при неизвестном id).
func active_skin(tool_id: String) -> String:
	return str(_skin_active.get(tool_id, ToolSkins.starter_id(tool_id)))


func _apply_all_skins() -> void:
	for id in _roots.keys():
		_apply_skin(str(id))


## Применяет скин к инструменту: перекраска материалов (без пересборки базовой модели),
## воксельные накладки (изменение модели) и эффекты эпического/легендарного скинов.
func _apply_skin(tool_id: String) -> void:
	var root := _roots.get(tool_id) as Node3D
	if root == null:
		return
	var sid := str(skins.get(tool_id, ToolSkins.starter_id(tool_id)))
	if not ToolSkins.is_valid(sid) or str(ToolSkins.skin(sid).get("tool", "")) != tool_id:
		sid = ToolSkins.starter_id(tool_id)
	var sd: Dictionary = ToolSkins.skin(sid)
	_skin_active[tool_id] = sid
	for key in (SKIN_MAT_KEYS.get(tool_id, [tool_id]) as Array):
		var mats = _mats.get(key, {})
		if mats is Dictionary:
			ToolSkins.recolor_materials(mats, sd)
	# Старые накладки и эффекты убираем.
	var old = _skin_nodes.get(tool_id)
	if old is Array:
		for n in old:
			if n != null and is_instance_valid(n):
				var on := n as Node
				if on.get_parent() != null:
					on.get_parent().remove_child(on)
				on.queue_free()
	elif old != null and is_instance_valid(old):
		(old as Node).queue_free()
	_skin_nodes.erase(tool_id)
	_skin_fx.erase(tool_id)
	var created: Array = []
	# Новые воксельные накладки.
	var addon := ToolSkins.build_addon_node(sd, root)
	if addon != null:
		created.append(addon)
		for mi in addon.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).layers = 1 | 4
	if bool(sd.get("fx", false)):
		created.append(_ensure_skin_fx(tool_id, root, sd))
	_skin_nodes[tool_id] = created


## Габариты базовой модели инструмента в локальных координатах корня (для центра эффектов).
func _root_bounds(root: Node3D) -> AABB:
	var bounds := AABB()
	var has := false
	for ch in root.get_children():
		if ch is MeshInstance3D:
			var mi := ch as MeshInstance3D
			if mi.mesh == null:
				continue
			var rel := root.global_transform.affine_inverse() * mi.global_transform
			var b: AABB = rel * mi.get_aabb()
			if not has:
				bounds = b
				has = true
			else:
				bounds = bounds.merge(b)
	return bounds


## Эффекты эпического и легендарного скинов: мягкий пульсирующий свет и парящие светящиеся искры,
## вращающиеся вокруг инструмента (обновляются в _process).
func _ensure_skin_fx(tool_id: String, root: Node3D, sd: Dictionary) -> Node3D:
	var glow: Color = sd.get("glow_color", Color.WHITE)
	var rarity := int(sd.get("rarity", 0))
	var bounds := _root_bounds(root)
	var center: Vector3 = bounds.get_center() if bounds.size.length() > 0.001 else Vector3.ZERO
	var radius: float = maxf(0.16, bounds.size.length() * 0.5)
	var fx_root := Node3D.new()
	fx_root.name = "SkinFx"
	root.add_child(fx_root)
	var light := OmniLight3D.new()
	light.name = "SkinLight"
	light.light_color = glow
	light.light_energy = 0.9
	light.omni_range = maxf(0.9, radius * 3.0)
	light.omni_attenuation = 1.5
	light.shadow_enabled = false
	light.position = center
	fx_root.add_child(light)
	var orbit := Node3D.new()
	orbit.name = "SkinOrbit"
	orbit.position = center
	fx_root.add_child(orbit)
	var count := 3 if rarity >= 3 else 2
	var orbit_r := radius * 0.62 + 0.08
	for i in count:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var sz := 0.032 if i % 2 == 0 else 0.022
		bm.size = Vector3(sz, sz, sz)
		var sm := StandardMaterial3D.new()
		sm.albedo_color = glow
		sm.emission_enabled = true
		sm.emission = glow
		sm.emission_energy_multiplier = 3.4 if rarity >= 3 else 2.6
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.material = sm
		mi.mesh = bm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ang := TAU * float(i) / float(count)
		mi.position = Vector3(cos(ang) * orbit_r, sin(ang * 2.0) * 0.03, sin(ang) * orbit_r * 0.7)
		orbit.add_child(mi)
	_skin_fx[tool_id] = {"orbit": orbit, "light": light, "base": 0.9 if rarity < 3 else 1.15, "speed": 1.7 if count == 2 else 2.3, "t": 0.4 + float(tool_id.length()) * 0.37}
	return fx_root


## Анимация эффектов скинов (вызывается из _process).
func _update_skin_fx(delta: float) -> void:
	for tid in _skin_fx.keys():
		var fx: Dictionary = _skin_fx[tid]
		fx["t"] = float(fx["t"]) + delta
		var orbit = fx.get("orbit")
		if orbit != null and is_instance_valid(orbit):
			(orbit as Node3D).rotation.y = float(fx["t"]) * float(fx["speed"])
			(orbit as Node3D).rotation.z = sin(float(fx["t"]) * 0.7) * 0.25
		var light = fx.get("light")
		if light != null and is_instance_valid(light):
			(light as OmniLight3D).light_energy = float(fx["base"]) * (0.8 + 0.2 * sin(float(fx["t"]) * 3.1))


## Тело игрока (исключается из запросов коллизии инструмента).
func set_collision_exclude(rids: Array) -> void:
	_exclude.clear()
	for r in rids:
		_exclude.append(r as RID)


func _new_root(tool_id: String, pos: Vector3, rot: Vector3, scale_f: float) -> Node3D:
	var root := Node3D.new()
	root.name = tool_id.capitalize()
	root.position = pos
	root.rotation = rot
	root.scale = Vector3.ONE * scale_f
	root.visible = false
	add_child(root)
	_roots[tool_id] = root
	_rest[tool_id] = {"pos": pos, "rot": rot, "scale": scale_f}
	return root


func _hide_all() -> void:
	for id in _roots.keys():
		(_roots[id] as Node3D).visible = false
	if _laser_beam != null:
		_laser_beam.visible = false
	if _laser_beam_core != null:
		_laser_beam_core.visible = false
	if _laser_spark != null:
		_laser_spark.visible = false
	if _laser_spark_glow != null:
		_laser_spark_glow.visible = false
	if _muzzle_flash != null:
		_muzzle_flash.visible = false
	if _thermite_flame != null:
		_thermite_flame.visible = false
	if _thermite_light != null:
		_thermite_light.light_energy = 0.0
	if _laser_light != null:
		_laser_light.light_energy = 0.0
	_clear_phys_beam()


## Перекрашивает только наружные (видимые) клетки внутри области — для накладок, обмоток, панелей.
func _shell_paint(v: ToolVox, x0: int, x1: int, y0: int, y1: int, z0: int, z1: int, mat: int) -> void:
	for ix in range(x0, x1 + 1):
		for iy in range(y0, y1 + 1):
			for iz in range(z0, z1 + 1):
				var k := Vector3i(ix, iy, iz)
				if not v.solid.has(k):
					continue
				var exposed := false
				for d in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
					if not v.solid.has(k + (d as Vector3i)):
						exposed = true
						break
				if exposed:
					v.solid[k] = mat


# ====================================================================== МОДЕЛИ (ВОКСЕЛЬНЫЕ)

func _build_hammer() -> void:
	# Кувалда: тяжёлая кованая голова (сталь, полированные бойки, ржавые потёртости) и длинная ясеневая рукоять
	# с обмоткой из просмолённой ткани.
	var root := _new_root("hammer", Vector3(0.6, -0.55, -0.96), Vector3(0.16, -0.34, 0.46), 0.8)
	var v := ToolVox.new(0.03, 11)
	# Рукоять.
	v.box(-1, 0, -15, 11, -1, 0, ToolVox.WOOD)
	v.box(-2, 1, -17, -15, -2, 1, ToolVox.WOOD_DARK)
	v.paint(-1, 0, -13, -8, -1, 0, ToolVox.CLOTH)
	v.box(-2, 1, -13, -13, -2, 1, ToolVox.CLOTH)
	v.box(-2, 1, -9, -9, -2, 1, ToolVox.CLOTH)
	# Голова: восьмигранная «бочка» вдоль X.
	for ix in range(-7, 7):
		for iy in range(12, 18):
			for iz in range(-3, 3):
				var dy := iy - 14.5
				var dz := iz + 0.5
				if absf(dy) > 2.1 and absf(dz) > 2.1:
					continue
				var mat := ToolVox.STEEL_DARK
				if ix <= -6 or ix >= 5:
					mat = ToolVox.STEEL_POLISHED if ix == -7 or ix == 6 else ToolVox.STEEL
				v.put(ix, iy, iz, mat)
	# Глаз (проушина) и клин.
	v.box(-2, 1, 11, 18, -4, 3, ToolVox.STEEL)
	v.box(-2, 1, 12, 13, -4, 3, ToolVox.STEEL_DARK)
	v.box(-2, 1, 17, 17, -4, 3, ToolVox.STEEL_DARK)
	v.box(-1, 0, 18, 18, -1, 0, ToolVox.WOOD_DARK)
	v.put(0, 19, 0, ToolVox.STEEL_DARK)
	_mats["hammer"] = v.build(root, "HammerVox")
	_probes["hammer"] = [Vector4(0.0, 0.45, 0.0, 0.15), Vector4(-0.15, 0.45, 0.0, 0.11), Vector4(0.15, 0.45, 0.0, 0.11), Vector4(0.0, 0.05, 0.0, 0.055), Vector4(0.0, -0.3, 0.0, 0.055)]


func _build_mallet() -> void:
	# Столярный молоток: светлая рукоять, стальная голова с бойком и раздвоенным гвоздодёром.
	var root := _new_root("mallet", Vector3(0.41, -0.4, -0.76), Vector3(0.12, -0.28, 0.44), 0.86)
	var v := ToolVox.new(0.026, 23)
	v.box(-1, 0, -10, 8, -1, 0, ToolVox.WOOD)
	v.box(-2, 1, -12, -10, -2, 1, ToolVox.WOOD_DARK)
	v.paint(-1, 0, -9, -5, -1, 0, ToolVox.CLOTH)
	v.box(-2, 1, -9, -9, -2, 1, ToolVox.CLOTH)
	# Голова.
	v.box(-2, 2, 8, 11, -2, 1, ToolVox.STEEL_DARK)
	v.box(-4, -3, 8, 11, -2, 1, ToolVox.STEEL)
	v.paint(-4, -4, 8, 11, -2, 1, ToolVox.STEEL_POLISHED)
	v.paint(-1, 0, 12, 12, -1, 0, ToolVox.STEEL)
	v.put(-1, 12, -1, ToolVox.STEEL_DARK)
	# Гвоздодёр: два загнутых рожка.
	for ix in range(3, 6):
		v.box(ix, ix, 10, 10, -2, -1, ToolVox.STEEL_DARK)
		v.box(ix, ix, 10, 10, 0, 1, ToolVox.STEEL_DARK)
	v.box(6, 7, 9, 9, -2, -1, ToolVox.STEEL)
	v.box(6, 7, 9, 9, 0, 1, ToolVox.STEEL)
	v.put(7, 8, -2, ToolVox.STEEL_POLISHED)
	v.put(7, 8, 1, ToolVox.STEEL_POLISHED)
	_mats["mallet"] = v.build(root, "MalletVox")
	_probes["mallet"] = [Vector4(-0.04, 0.26, 0.0, 0.08), Vector4(0.1, 0.26, 0.0, 0.065), Vector4(0.0, -0.05, 0.0, 0.04)]


func _build_drill() -> void:
	# Аккумуляторная дрель: серо-синий корпус с потёртостями, чёрная резина, тускло-жёлтая батарея и патрон.
	var root := _new_root("drill", Vector3(0.46, -0.34, -0.8), Vector3(0.05, 0.42, 0.04), 0.76)
	var v := ToolVox.new(0.026, 37)
	# Корпус мотора (восьмигранник).
	for ix in range(-3, 3):
		for iy in range(-2, 3):
			if (ix == -3 or ix == 2) and (iy == -2 or iy == 2):
				continue
			for iz in range(-3, 6):
				v.put(ix, iy, iz, ToolVox.PAINT_GREY)
	# Вентиляционные прорези и шильдик на боку.
	v.paint(-1, 0, 2, 2, -1, 3, ToolVox.RUBBER)
	v.paint(2, 2, 0, 1, -1, 1, ToolVox.LABEL)
	v.paint(2, 2, -1, -1, 0, 1, ToolVox.DIRT)
	v.box(-3, 2, -2, 2, 6, 6, ToolVox.STEEL_DARK)
	v.paint(-1, 0, -1, 1, 6, 6, ToolVox.RUBBER)
	# Редуктор и передняя часть.
	v.round_tube(0.0, 0.0, 2.2, -5, -4, ToolVox.STEEL)
	v.round_tube(0.0, 0.0, 1.7, -6, -6, ToolVox.STEEL_DARK)
	# Рукоять, курок и скоба.
	v.box(-2, 1, -10, -3, 0, 3, ToolVox.RUBBER)
	v.box(-2, 1, -8, -5, 4, 4, ToolVox.PLASTIC)
	v.paint(-2, -2, -9, -4, 1, 3, ToolVox.PLASTIC)
	v.paint(1, 1, -9, -4, 1, 3, ToolVox.PLASTIC)
	v.box(-1, 0, -4, -3, -2, -2, ToolVox.PAINT_OCHRE)
	v.put(-2, -5, -3, ToolVox.PLASTIC)
	v.put(1, -5, -3, ToolVox.PLASTIC)
	v.put(-2, -6, -3, ToolVox.PLASTIC)
	v.put(1, -6, -3, ToolVox.PLASTIC)
	# Батарея.
	v.box(-3, 2, -15, -11, -1, 5, ToolVox.PAINT_OCHRE)
	v.erase(-3, -15, -1)
	v.erase(2, -15, 5)
	v.erase(-3, -15, 5)
	v.erase(2, -15, -1)
	v.paint(-3, 2, -15, -15, -1, 5, ToolVox.STEEL_DARK)
	v.box(-1, 0, -11, -10, 5, 5, ToolVox.PLASTIC)
	v.paint(2, 2, -14, -12, 0, 3, ToolVox.LABEL)
	v.put(-2, -11, 2, ToolVox.GLOW_AMBER)
	_mats["drill"] = v.build(root, "DrillVox")
	# Патрон и бур — отдельный узел, вращается при бурении.
	_drill_bit = Node3D.new()
	_drill_bit.name = "Bit"
	root.add_child(_drill_bit)
	var b := ToolVox.new(0.026, 41)
	b.round_tube(0.0, 0.0, 2.05, -8, -7, ToolVox.STEEL_DARK)
	b.round_tube(0.0, 0.0, 1.7, -10, -9, ToolVox.STEEL)
	b.round_tube(0.0, 0.0, 1.25, -12, -11, ToolVox.STEEL_DARK)
	b.box(-1, 0, -1, 0, -19, -13, ToolVox.STEEL)
	b.paint(-1, 0, -1, 0, -19, -19, ToolVox.STEEL_POLISHED)
	b.paint(-1, 0, -1, 0, -16, -15, ToolVox.STEEL_DARK)
	b.paint(-1, 0, -1, 0, -14, -14, ToolVox.STEEL_DARK)
	b.put(-1, -1, -20, ToolVox.STEEL_POLISHED)
	b.put(0, 0, -20, ToolVox.STEEL)
	_mats["drill_bit"] = b.build(_drill_bit, "BitVox")
	_probes["drill"] = [Vector4(0.0, 0.0, -0.46, 0.05), Vector4(0.0, 0.0, -0.33, 0.055), Vector4(0.0, 0.0, -0.2, 0.07), Vector4(0.0, 0.0, 0.03, 0.105), Vector4(0.0, -0.35, 0.06, 0.1)]


func _build_c4() -> void:
	# C-4: три брикета в промасленной бумаге, перетянутые тёмной лентой, клавиатура с экраном и провода.
	var root := _new_root("c4", Vector3(0.39, -0.33, -0.64), Vector3(0.16, -0.32, 0.1), 0.95)
	var v := ToolVox.new(0.02, 53)
	for b in 3:
		var y0: int = -7 + b * 3
		v.box(-8, 7, y0, y0 + 2, -2, 2, ToolVox.EXPLOSIVE)
	# Уголок промасленной бумаги на верхнем брикете (несколько клеток, а не весь ряд).
	v.paint(-8, -5, 1, 1, -2, -1, ToolVox.LABEL)
	# Две обвязки тёмной лентой вокруг брикетов.
	for bx in [-5, -4, 3, 4]:
		for iy in range(-7, 2):
			for iz in range(-2, 3):
				var k := Vector3i(int(bx), iy, iz)
				if v.solid.has(k) and (iy == -7 or iy == 1 or iz == -2 or iz == 2):
					v.solid[k] = ToolVox.CLOTH
	# Клавиатура с экраном.
	v.box(0, 5, 2, 4, 2, 4, ToolVox.PLASTIC)
	v.paint(1, 3, 4, 4, 2, 4, ToolVox.LABEL)
	v.paint(1, 3, 4, 4, 3, 3, ToolVox.PAINT_OCHRE)
	v.put(2, 4, 3, ToolVox.STEEL_DARK)
	v.paint(4, 5, 4, 4, 3, 4, ToolVox.GLASS_DARK)
	v.put(0, 4, 3, ToolVox.GLOW_RED)
	v.paint(0, 5, 2, 2, 4, 4, ToolVox.STEEL_DARK)
	# Провода к детонатору.
	for wx in range(-7, 0):
		v.put(wx, 2, 0, ToolVox.PAINT_RED)
		if wx < -2:
			v.put(wx, 3, 1, ToolVox.RUBBER)
	for wx in range(-7, 0):
		v.put(wx, 2, 1, ToolVox.PAINT_OCHRE)
	for wx in range(-6, 0):
		v.put(wx, 3, 0, ToolVox.GLASS_DARK)
	v.put(-8, -4, -1, ToolVox.BRASS)
	v.put(-8, -4, 0, ToolVox.BRASS)
	v.put(-8, -3, -1, ToolVox.STEEL_DARK)
	# Клейкая лента по краю.
	v.paint(6, 7, -7, 1, -2, -2, ToolVox.CLOTH)
	v.paint(6, 7, -7, 1, 2, 2, ToolVox.CLOTH)
	_mats["c4"] = v.build(root, "C4Vox")
	_c4_led_mat = (_mats["c4"] as Dictionary).get(ToolVox.GLOW_RED, null) as StandardMaterial3D
	_probes["c4"] = [Vector4(-0.01, 0.0, 0.0, 0.16), Vector4(0.05, 0.07, 0.07, 0.06)]


func _build_pistol() -> void:
	# Пистолет: воронёный затвор, тёмная рамка, резиновые накладки на рукояти.
	var root := _new_root("pistol", Vector3(0.33, -0.28, -0.6), Vector3(0.02, -0.12, 0.02), 1.0)
	var v := ToolVox.new(0.016, 61)
	# Рамка.
	v.box(-2, 1, 1, 2, -8, 4, ToolVox.STEEL_DARK)
	v.box(-1, 0, 0, 0, -8, -4, ToolVox.STEEL_DARK)
	v.paint(-2, 1, 1, 1, -8, -4, ToolVox.STEEL)
	# Спусковая скоба и спуск.
	v.box(-2, -2, -1, 0, -4, 0, ToolVox.PLASTIC)
	v.box(1, 1, -1, 0, -4, 0, ToolVox.PLASTIC)
	v.box(-2, 1, -1, -1, -4, -4, ToolVox.PLASTIC)
	v.put(-1, 0, -2, ToolVox.STEEL)
	v.put(0, 0, -2, ToolVox.STEEL)
	v.put(-1, -1, -2, ToolVox.STEEL_DARK)
	v.put(0, -1, -2, ToolVox.STEEL_DARK)
	# Связка рамки, спусковой скобы и рукояти: без неё между рамкой и рукоятью
	# оставался сквозной зазор в воксель (рукоять визуально «отрывалась» от пистолета).
	v.box(-2, 1, -1, 0, 0, 4, ToolVox.PLASTIC)
	# Рукоять с наклоном назад.
	for r in range(0, 8):
		var gy: int = -1 - r
		var gz: int = 4 + (r >> 1)
		v.box(-2, 1, gy, gy, gz, gz + 2, ToolVox.PLASTIC)
		if r >= 1 and r <= 6:
			v.paint(-2, -2, gy, gy, gz, gz + 2, ToolVox.RUBBER)
			v.paint(1, 1, gy, gy, gz, gz + 2, ToolVox.RUBBER)
		if r >= 1:
			v.put(-1, gy, gz + 3, ToolVox.RUBBER)
			v.put(0, gy, gz + 3, ToolVox.RUBBER)
			# Задняя стенка рукояти на всю ширину — без ступенчатых просветов.
			v.put(-2, gy, gz + 3, ToolVox.RUBBER)
			v.put(1, gy, gz + 3, ToolVox.RUBBER)
	v.box(-2, 1, -9, -9, 7, 9, ToolVox.STEEL_DARK)
	v.put(-1, -10, 8, ToolVox.STEEL)
	v.put(0, -10, 8, ToolVox.STEEL)
	# Затвор — отдельный узел (откатывается при выстреле).
	_pistol_slide = Node3D.new()
	_pistol_slide.name = "Slide"
	root.add_child(_pistol_slide)
	var s := ToolVox.new(0.016, 67)
	s.box(-2, 1, 3, 5, -10, 3, ToolVox.STEEL_DARK)
	s.paint(-2, 1, 5, 5, -10, 3, ToolVox.STEEL)
	s.paint(-2, 1, 4, 4, 0, 2, ToolVox.STEEL_DARK)
	for zz in [0, 2]:
		s.paint(-2, 1, 4, 4, zz, zz, ToolVox.STEEL)
	s.paint(-2, -2, 4, 4, -3, 1, ToolVox.STEEL)
	s.put(-1, 4, -11, ToolVox.STEEL_POLISHED)
	s.put(0, 4, -11, ToolVox.STEEL_POLISHED)
	s.put(-1, 3, -11, ToolVox.STEEL_DARK)
	s.put(0, 3, -11, ToolVox.STEEL_DARK)
	s.put(-1, 6, -9, ToolVox.STEEL_DARK)
	s.put(-2, 6, 2, ToolVox.STEEL_DARK)
	s.put(1, 6, 2, ToolVox.STEEL_DARK)
	s.put(1, 5, 1, ToolVox.STEEL)
	s.put(-1, 3, 4, ToolVox.STEEL)
	_mats["pistol_slide"] = s.build(_pistol_slide, "SlideVox")
	_mats["pistol"] = v.build(root, "PistolVox")
	_probes["pistol"] = [Vector4(0.0, 0.07, -0.18, 0.045), Vector4(0.0, 0.07, -0.05, 0.06), Vector4(0.0, -0.08, 0.1, 0.07)]


func _build_rpg() -> void:
	# РПГ: оливковая труба с раструбами, деревянные теплоизоляционные накладки, прицел, граната в стволе.
	var root := _new_root("rpg", Vector3(0.43, -0.36, -0.85), Vector3(0.02, 0.14, 0.02), 0.8)
	var v := ToolVox.new(0.032, 71)
	v.round_tube(0.0, 0.0, 2.7, -16, 13, ToolVox.PAINT_OLIVE)
	v.round_tube(0.0, 0.0, 3.35, -20, -17, ToolVox.PAINT_OLIVE)
	v.round_tube(0.0, 0.0, 3.35, 14, 17, ToolVox.PAINT_OLIVE)
	v.round_tube(0.0, 0.0, 3.0, 18, 18, ToolVox.STEEL_DARK)
	v.paint(-4, 4, -4, 4, -20, -20, ToolVox.STEEL_DARK)
	# Деревянные накладки поверх трубы (только наружные клетки).
	_shell_paint(v, -4, 4, -4, 4, -7, -4, ToolVox.WOOD_DARK)
	_shell_paint(v, -4, 4, -4, 4, 0, 3, ToolVox.WOOD_DARK)
	# Металлические хомуты.
	for zz in [-9, -8, 4, 5]:
		v.round_tube(0.0, 0.0, 2.95, zz, zz, ToolVox.STEEL_DARK)
	v.round_tube(0.0, 0.0, 2.95, -8, -8, ToolVox.STEEL)
	# Граната в стволе: корпус, тусклая полоса, наконечник.
	v.round_tube(0.0, 0.0, 2.6, -22, -19, ToolVox.PAINT_OLIVE)
	v.paint(-4, 4, -4, 4, -20, -20, ToolVox.PAINT_OCHRE)
	v.round_tube(0.0, 0.0, 1.8, -23, -23, ToolVox.PAINT_OLIVE)
	v.put(-1, -1, -24, ToolVox.STEEL)
	v.put(0, 0, -24, ToolVox.STEEL_DARK)
	v.round_tube(0.0, 0.0, 2.75, -18, -18, ToolVox.STEEL_DARK)
	# Прицел.
	v.box(-1, 0, 3, 4, -8, -8, ToolVox.STEEL_DARK)
	v.put(-1, 5, -8, ToolVox.STEEL)
	v.box(-1, 0, 3, 4, 9, 9, ToolVox.STEEL_DARK)
	v.paint(-1, 0, 4, 4, 9, 9, ToolVox.STEEL)
	# Рукояти (бакелит/тёмное дерево), спусковой крючок и скоба.
	v.box(-1, 0, -7, -3, 5, 7, ToolVox.WOOD_DARK)
	v.box(-1, 0, -8, -8, 5, 8, ToolVox.STEEL_DARK)
	v.box(-1, 0, -7, -3, -5, -3, ToolVox.WOOD_DARK)
	v.paint(-1, 0, -7, -7, -5, -3, ToolVox.STEEL_DARK)
	v.box(-1, 0, -3, -3, 1, 4, ToolVox.STEEL_DARK)
	v.put(-1, -3, 2, ToolVox.STEEL)
	v.put(0, -3, 2, ToolVox.STEEL)
	v.put(-1, -2, 2, ToolVox.STEEL_DARK)
	# Ремень из брезента на правом боку.
	v.box(2, 2, 2, 2, -7, 7, ToolVox.CLOTH)
	v.box(2, 2, 1, 1, -9, -8, ToolVox.CLOTH)
	v.box(2, 2, 1, 1, 8, 9, ToolVox.CLOTH)
	# Выцветшая маркировка.
	v.paint(-3, -3, -1, 0, 2, 4, ToolVox.LABEL)
	_mats["rpg"] = v.build(root, "RpgVox")
	_probes["rpg"] = [Vector4(0.0, 0.0, -0.74, 0.085), Vector4(0.0, 0.0, -0.5, 0.1), Vector4(0.0, 0.0, -0.05, 0.1), Vector4(0.0, 0.0, 0.42, 0.1), Vector4(0.0, -0.2, 0.2, 0.065)]


func _build_laser() -> void:
	# Лазерная пушка: тёмный серо-синий корпус, ствол с тускло-бирюзовыми катушками, энергоячейка сверху.
	var root := _new_root("laser", Vector3(0.42, -0.34, -0.74), Vector3(0.02, -0.18, 0.04), 0.9)
	var v := ToolVox.new(0.022, 83)
	for ix in range(-3, 3):
		for iy in range(-2, 3):
			if (ix == -3 or ix == 2) and (iy == -2 or iy == 2):
				continue
			for iz in range(-6, 9):
				v.put(ix, iy, iz, ToolVox.PAINT_GREY)
	v.paint(2, 2, -1, 0, -4, -1, ToolVox.RUBBER)
	v.paint(-3, -3, 0, 1, 0, 2, ToolVox.LABEL)
	v.box(-1, 0, 3, 3, -6, 7, ToolVox.STEEL_DARK)
	# Ствол и катушки.
	v.round_tube(0.0, 0.0, 1.7, -12, -7, ToolVox.STEEL_DARK)
	for zz in [-11, -9]:
		v.round_tube(0.0, 0.0, 2.7, zz, zz, ToolVox.GLOW_CYAN)
	for zz in [-12, -10, -8]:
		v.round_tube(0.0, 0.0, 2.3, zz, zz, ToolVox.STEEL_DARK)
	v.round_tube(0.0, 0.0, 1.2, -15, -13, ToolVox.STEEL_POLISHED)
	v.round_tube(0.0, 0.0, 1.25, -16, -16, ToolVox.GLOW_CYAN)
	# Энергоячейка сверху.
	v.box(-1, 0, 4, 5, -2, 4, ToolVox.GLASS_DARK)
	v.paint(-1, 0, 5, 5, -1, 3, ToolVox.GLOW_CYAN)
	v.box(-1, 0, 4, 5, -3, -3, ToolVox.STEEL_DARK)
	v.box(-1, 0, 4, 5, 5, 5, ToolVox.STEEL_DARK)
	v.box(-1, 0, 3, 3, -3, 5, ToolVox.STEEL_DARK)
	# Приклад.
	v.box(-2, 1, -2, 2, 9, 11, ToolVox.STEEL_DARK)
	v.paint(-2, 1, -2, 2, 11, 11, ToolVox.RUBBER)
	v.paint(-2, 1, -2, -2, 9, 10, ToolVox.STEEL)
	# Рукоять и спуск.
	for r in range(0, 6):
		var gy: int = -3 - r
		var gz: int = 1 + (r >> 1)
		v.box(-2, 1, gy, gy, gz, gz + 2, ToolVox.PLASTIC)
		if r >= 1 and r <= 4:
			v.paint(-2, -2, gy, gy, gz, gz + 2, ToolVox.RUBBER)
			v.paint(1, 1, gy, gy, gz, gz + 2, ToolVox.RUBBER)
	v.box(-2, 1, -9, -9, 4, 6, ToolVox.STEEL_DARK)
	v.put(-2, -4, 0, ToolVox.PLASTIC)
	v.put(1, -4, 0, ToolVox.PLASTIC)
	v.put(-2, -5, 0, ToolVox.PLASTIC)
	v.put(1, -5, 0, ToolVox.PLASTIC)
	v.put(-1, -4, -1, ToolVox.STEEL)
	v.put(0, -4, -1, ToolVox.STEEL)
	_mats["laser"] = v.build(root, "LaserVox")
	_laser_emissive = (_mats["laser"] as Dictionary).get(ToolVox.GLOW_CYAN, null) as StandardMaterial3D
	_probes["laser"] = [Vector4(0.0, 0.0, -0.35, 0.055), Vector4(0.0, 0.0, -0.2, 0.065), Vector4(0.0, 0.02, 0.05, 0.1), Vector4(0.0, 0.0, 0.24, 0.075)]


func _build_chainsaw() -> void:
	# Бензопила: приглушённо-охристый кожух, тёмный пластик, ржавый глушитель, длинная шина с цепью.
	# Увеличена в размерах (масштаб 0.82 → 1.04, +27%): в руке выглядит солиднее и лучше читается.
	var root := _new_root("chainsaw", Vector3(0.42, -0.41, -0.78), Vector3(0.08, -0.22, 0.14), 1.04)
	var v := ToolVox.new(0.026, 97)
	for ix in range(-3, 3):
		for iy in range(-2, 3):
			if (ix == -3 or ix == 2) and (iy == -2 or iy == 2):
				continue
			for iz in range(-3, 5):
				v.put(ix, iy, iz, ToolVox.PAINT_OCHRE)
	# Верхняя крышка и стартер.
	v.box(-2, 1, 3, 4, -2, 3, ToolVox.PLASTIC)
	v.round_tube_y(3.5, 0.5, 1.6, -1, 2, ToolVox.PLASTIC)
	v.paint(3, 3, 0, 1, 0, 1, ToolVox.RUBBER)
	v.paint(-3, 2, -1, -1, 0, 3, ToolVox.RUBBER)
	# Топливный бак сзади.
	v.box(-3, 2, -4, -2, 0, 5, ToolVox.PLASTIC)
	v.paint(-3, 2, -4, -4, 0, 5, ToolVox.STEEL_DARK)
	v.put(0, -4, 3, ToolVox.PAINT_OCHRE)
	# Глушитель (справа спереди).
	v.box(1, 3, -2, 0, -3, -1, ToolVox.RUST)
	v.paint(3, 3, -1, -1, -2, -1, ToolVox.STEEL_DARK)
	# Верхняя рукоять-скоба.
	v.box(-1, 0, 5, 5, -4, 2, ToolVox.PLASTIC)
	v.box(-1, 0, 3, 4, -4, -4, ToolVox.PLASTIC)
	v.box(-1, 0, 3, 4, 2, 2, ToolVox.PLASTIC)
	# Задняя рукоять с курком.
	v.box(-1, 0, -1, 2, 6, 6, ToolVox.PLASTIC)
	v.box(-1, 0, -2, -2, 4, 6, ToolVox.PLASTIC)
	v.box(-1, 0, 3, 3, 4, 6, ToolVox.PLASTIC)
	v.put(-1, 1, 5, ToolVox.STEEL)
	v.put(0, 1, 5, ToolVox.STEEL)
	# Шина и цепь.
	v.box(-1, -1, -1, 1, -23, -4, ToolVox.STEEL_DARK)
	v.paint(-1, -1, 0, 0, -22, -5, ToolVox.STEEL)
	v.box(-1, -1, -1, 1, -24, -24, ToolVox.STEEL)
	for i in range(0, 19):
		var zz: int = -22 + i
		if i % 2 == 0:
			v.put(-1, 2, zz, ToolVox.STEEL_POLISHED)
			v.put(-1, -2, zz - 1, ToolVox.STEEL)
		else:
			v.put(-1, 2, zz, ToolVox.STEEL_DARK)
			v.put(-1, -2, zz + 1, ToolVox.STEEL_POLISHED)
	v.put(-1, -1, -25, ToolVox.STEEL_POLISHED)
	v.put(-1, 0, -25, ToolVox.STEEL_POLISHED)
	v.put(-1, 1, -25, ToolVox.STEEL)
	# Тормоз цепи.
	v.box(1, 2, 0, 1, -4, -3, ToolVox.PAINT_OCHRE)
	_mats["chainsaw"] = v.build(root, "ChainsawVox")
	_probes["chainsaw"] = [Vector4(0.0, 0.0, -0.64, 0.05), Vector4(0.0, 0.0, -0.46, 0.05), Vector4(0.0, 0.0, -0.28, 0.05), Vector4(0.0, 0.02, 0.02, 0.135), Vector4(0.0, 0.13, 0.1, 0.065)]


func _build_jack() -> void:
	# Гидравлический домкрат: тяжёлая стальная плита, тускло-красный цилиндр, шток с пяткой и насос с рукоятью.
	var root := _new_root("jack", Vector3(0.5, -0.48, -0.81), Vector3(0.12, -0.26, 0.1), 0.86)
	var v := ToolVox.new(0.03, 103)
	# Основание.
	v.box(-5, 4, -7, -6, -4, 3, ToolVox.STEEL_DARK)
	v.erase(-5, -7, -4)
	v.erase(4, -7, 3)
	v.erase(-5, -7, 3)
	v.erase(4, -7, -4)
	v.paint(-4, 3, -7, -7, -3, 2, ToolVox.RUBBER)
	v.put(-5, -6, 0, ToolVox.RUST)
	# Корпус цилиндра.
	v.round_tube_y(0.0, 0.0, 2.65, -5, 3, ToolVox.PAINT_RED)
	v.round_tube_y(0.0, 0.0, 2.85, -4, -4, ToolVox.STEEL_DARK)
	v.round_tube_y(0.0, 0.0, 2.85, 1, 1, ToolVox.STEEL_DARK)
	v.round_tube_y(0.0, 0.0, 2.95, 4, 4, ToolVox.PAINT_OCHRE)
	v.round_tube_y(0.0, 0.0, 2.45, 5, 5, ToolVox.STEEL_DARK)
	# Сбросовый клапан спереди.
	v.put(0, -4, -4, ToolVox.BRASS)
	v.put(1, -4, -4, ToolVox.BRASS)
	v.put(1, -5, -4, ToolVox.PAINT_OCHRE)
	# Насос-плунжер и рукоять справа.
	v.round_tube_y(3.5, 0.5, 1.25, -5, -2, ToolVox.STEEL_DARK)
	for i in range(0, 10):
		var ix: int = 3 + int(round(i * 0.25))
		for hx in range(ix, ix + 2):
			for hz in range(0, 2):
				var mat := ToolVox.RUBBER if i >= 6 else ToolVox.STEEL
				v.put(hx, -2 + i, hz, mat)
	v.box(4, 4, 8, 8, -1, 2, ToolVox.RUBBER)
	v.box(5, 5, 8, 8, -1, 2, ToolVox.RUBBER)
	_mats["jack"] = v.build(root, "JackVox")
	# Шток и пятка — отдельный узел (выстреливает вверх при ударе).
	_jack_ram = Node3D.new()
	_jack_ram.name = "Ram"
	root.add_child(_jack_ram)
	var r := ToolVox.new(0.03, 107)
	r.round_tube_y(0.0, 0.0, 1.3, 5, 10, ToolVox.STEEL_POLISHED)
	r.box(-4, 3, 11, 12, -3, 2, ToolVox.STEEL)
	r.paint(-4, 3, 11, 11, -3, 2, ToolVox.PAINT_OCHRE)
	r.paint(-4, 3, 12, 12, -3, 2, ToolVox.STEEL_POLISHED)
	r.put(-4, 13, -3, ToolVox.STEEL_DARK)
	r.put(3, 13, 2, ToolVox.STEEL_DARK)
	r.put(-4, 13, 2, ToolVox.STEEL_DARK)
	r.put(3, 13, -3, ToolVox.STEEL_DARK)
	_mats["jack_ram"] = r.build(_jack_ram, "RamVox")
	_probes["jack"] = [Vector4(0.0, 0.37, 0.0, 0.135), Vector4(0.0, 0.02, 0.0, 0.13), Vector4(-0.1, -0.19, 0.0, 0.09), Vector4(0.1, -0.19, 0.0, 0.09), Vector4(0.16, 0.06, 0.02, 0.065)]


func _build_thermite() -> void:
	# Терморез: длинная стальная труба с соплом и пилотным огоньком, оливковый баллон с вентилем и рукоять.
	var root := _new_root("thermite", Vector3(0.42, -0.37, -0.82), Vector3(0.05, 0.24, 0.06), 0.82)
	var v := ToolVox.new(0.028, 113, Vector3(0.014, 0.014, 0.0))
	v.box(-2, 0, -2, 0, -22, 8, ToolVox.STEEL_DARK)
	# Сопло и пилотный огонёк.
	v.box(-2, 0, -2, 0, -25, -23, ToolVox.STEEL_POLISHED)
	v.paint(-2, 0, -2, 0, -24, -24, ToolVox.BRASS)
	v.box(-1, -1, -1, -1, -26, -26, ToolVox.STEEL_DARK)
	v.put(-1, -1, -27, ToolVox.GLOW_HOT)
	# Термическая окраска трубы у сопла и хомуты.
	_shell_paint(v, -2, 0, -2, 0, -22, -18, ToolVox.RUST)
	for zz in [-15, -8, -1, 6]:
		v.paint(-2, 0, -2, 0, zz, zz, ToolVox.STEEL)
	v.paint(-2, 0, -2, 0, -7, -6, ToolVox.LABEL)
	# Задняя рукоять.
	v.box(-1, 0, -1, 0, 9, 12, ToolVox.RUBBER)
	v.box(-1, 0, -1, 0, 13, 13, ToolVox.STEEL_DARK)
	# Баллон с реагентом снизу.
	v.round_tube(-0.5, -4.5, 2.4, -7, 5, ToolVox.PAINT_OLIVE)
	v.round_tube(-0.5, -4.5, 2.6, -5, -5, ToolVox.STEEL_DARK)
	v.round_tube(-0.5, -4.5, 2.6, 3, 3, ToolVox.STEEL_DARK)
	v.box(-1, 0, -5, -4, -10, -8, ToolVox.BRASS)
	v.put(-1, -4, -11, ToolVox.RUBBER)
	v.put(-1, -3, -12, ToolVox.RUBBER)
	v.put(-1, -2, -12, ToolVox.RUBBER)
	v.put(-1, -2, -13, ToolVox.RUBBER)
	v.paint(-1, -3, -5, -3, -2, 2, ToolVox.LABEL)
	# Верхний вентиль с тускло-жёлтым маховиком и кронштейном.
	v.box(-1, 0, 1, 1, 5, 8, ToolVox.STEEL_DARK)
	v.box(-1, 0, 2, 2, 6, 8, ToolVox.PAINT_OCHRE)
	v.box(-1, 0, 3, 3, 7, 7, ToolVox.BRASS)
	_mats["thermite"] = v.build(root, "ThermiteVox")
	_thermite_glow_mat = (_mats["thermite"] as Dictionary).get(ToolVox.GLOW_HOT, null) as StandardMaterial3D
	_probes["thermite"] = [Vector4(0.0, 0.0, -0.74, 0.055), Vector4(0.0, 0.0, -0.6, 0.065), Vector4(0.0, 0.0, -0.3, 0.06), Vector4(0.0, -0.11, 0.0, 0.09), Vector4(0.0, 0.0, 0.26, 0.06)]


func _build_physicsgun() -> void:
	# Физ-пушка (в духе Garry's Mod): синий корпус, тёмная рама, светящееся ядро и три захвата-когтя.
	var root := _new_root("physicsgun", Vector3(0.4, -0.33, -0.74), Vector3(0.02, -0.16, 0.03), 0.92)
	var v := ToolVox.new(0.024, 139)
	# Корпус.
	v.box(-3, 2, -2, 3, -5, 9, ToolVox.PAINT_BLUE)
	v.paint(-3, 2, 3, 3, -5, 9, ToolVox.PAINT_GREY)
	v.box(-2, 1, 4, 4, -4, 7, ToolVox.STEEL_DARK)
	v.box(-3, 2, -3, -3, -3, 7, ToolVox.STEEL_DARK)
	v.paint(2, 2, -1, 2, -3, 3, ToolVox.PAINT_GREY)
	v.paint(2, 2, 1, 1, -2, 2, ToolVox.GLOW_BLUE)
	v.paint(-3, -3, 0, 1, -2, 3, ToolVox.LABEL)
	v.paint(-2, 1, 4, 4, -2, 5, ToolVox.GLOW_BLUE)
	# Приклад и рукоять.
	v.box(-2, 1, -1, 2, 9, 13, ToolVox.STEEL_DARK)
	v.paint(-2, 1, -1, 2, 13, 13, ToolVox.RUBBER)
	for r in range(0, 6):
		var gy: int = -4 - r
		var gz: int = 4 + (r >> 1)
		v.box(-2, 1, gy, gy, gz, gz + 2, ToolVox.PLASTIC)
		if r >= 1 and r <= 4:
			v.paint(-2, -2, gy, gy, gz, gz + 2, ToolVox.RUBBER)
			v.paint(1, 1, gy, gy, gz, gz + 2, ToolVox.RUBBER)
	v.box(-2, 1, -10, -10, 6, 8, ToolVox.STEEL_DARK)
	# Ствол.
	v.round_tube(0.0, 0.5, 2.2, -15, -5, ToolVox.STEEL_DARK)
	v.round_tube(0.0, 0.5, 2.6, -11, -10, ToolVox.PAINT_BLUE)
	v.round_tube(0.0, 0.5, 2.6, -7, -6, ToolVox.PAINT_BLUE)
	# Ядро-излучатель.
	v.box(-1, 0, 0, 1, -18, -16, ToolVox.GLOW_BLUE)
	v.box(-2, 1, -1, -1, -17, -16, ToolVox.STEEL_DARK)
	# Три захвата-когтя вокруг дула.
	v.box(-1, 0, 4, 5, -18, -14, ToolVox.STEEL_DARK)
	v.box(-1, 0, 5, 6, -21, -19, ToolVox.STEEL)
	v.put(0, 6, -22, ToolVox.GLOW_BLUE)
	v.put(-1, 6, -22, ToolVox.GLOW_BLUE)
	v.box(-5, -4, 0, 1, -18, -14, ToolVox.STEEL_DARK)
	v.box(-6, -5, 1, 2, -21, -19, ToolVox.STEEL)
	v.put(-6, 2, -22, ToolVox.GLOW_BLUE)
	v.put(-6, 1, -22, ToolVox.GLOW_BLUE)
	v.box(3, 4, 0, 1, -18, -14, ToolVox.STEEL_DARK)
	v.box(4, 5, 1, 2, -21, -19, ToolVox.STEEL)
	v.put(5, 2, -22, ToolVox.GLOW_BLUE)
	v.put(5, 1, -22, ToolVox.GLOW_BLUE)
	_mats["physicsgun"] = v.build(root, "PhysicsGunVox")
	_probes["physicsgun"] = [Vector4(0.0, 0.01, -0.5, 0.075), Vector4(0.0, 0.01, -0.25, 0.085), Vector4(0.0, 0.0, 0.05, 0.11), Vector4(0.0, -0.16, 0.14, 0.06)]


func _build_portal() -> void:
	# Портальная пушка: белый обтекаемый кожух, тёмное нутро, три тёмных захвата и линза (синяя/оранжевая).
	var root := _new_root("portal", Vector3(0.4, -0.33, -0.72), Vector3(0.02, -0.14, 0.03), 0.9)
	var v := ToolVox.new(0.022, 149)
	v.box(-3, 2, -2, 3, -5, 9, ToolVox.GLASS_DARK)
	v.paint(-3, 2, 2, 3, -5, 9, ToolVox.PAINT_WHITE)
	v.paint(-3, 2, 3, 3, -4, 8, ToolVox.PAINT_WHITE)
	v.paint(-3, -3, -1, 3, -5, 8, ToolVox.PAINT_WHITE)
	v.paint(2, 2, -1, 3, -5, 8, ToolVox.PAINT_WHITE)
	v.box(-2, 1, 4, 4, -2, 6, ToolVox.PAINT_WHITE)
	# Передняя часть и дуло.
	v.round_tube(0.0, 0.5, 2.3, -14, -6, ToolVox.GLASS_DARK)
	v.round_tube(0.0, 0.5, 2.7, -9, -9, ToolVox.PAINT_WHITE)
	# Захваты.
	v.box(-1, 0, 4, 5, -17, -12, ToolVox.STEEL_DARK)
	v.box(-5, -4, 0, 1, -17, -12, ToolVox.STEEL_DARK)
	v.box(3, 4, 0, 1, -17, -12, ToolVox.STEEL_DARK)
	v.put(-1, 6, -18, ToolVox.STEEL_DARK)
	v.put(0, 6, -18, ToolVox.STEEL_DARK)
	v.put(-6, 1, -18, ToolVox.STEEL_DARK)
	v.put(-6, 2, -18, ToolVox.STEEL_DARK)
	v.put(5, 1, -18, ToolVox.STEEL_DARK)
	v.put(5, 2, -18, ToolVox.STEEL_DARK)
	# Линза: синяя и оранжевая половины.
	v.box(-1, 0, 1, 1, -16, -13, ToolVox.GLOW_BLUE)
	v.box(-1, 0, 0, 0, -16, -13, ToolVox.GLOW_ORANGE)
	v.put(-2, 1, -13, ToolVox.GLOW_BLUE)
	v.put(1, 1, -13, ToolVox.GLOW_BLUE)
	v.put(-2, 0, -13, ToolVox.GLOW_ORANGE)
	v.put(1, 0, -13, ToolVox.GLOW_ORANGE)
	# Боковые индикаторы.
	v.paint(-3, -3, 1, 1, -1, 2, ToolVox.GLOW_BLUE)
	v.paint(2, 2, 1, 1, -1, 2, ToolVox.GLOW_ORANGE)
	# Задний кожух и кабель.
	v.box(-2, 1, 0, 3, 9, 12, ToolVox.PAINT_WHITE)
	v.box(-1, 0, 4, 5, 8, 11, ToolVox.STEEL_DARK)
	# Рукоять.
	for r in range(0, 6):
		var gy: int = -3 - r
		var gz: int = 3 + (r >> 1)
		v.box(-2, 1, gy, gy, gz, gz + 2, ToolVox.GLASS_DARK)
		if r >= 1 and r <= 4:
			v.paint(-2, -2, gy, gy, gz, gz + 2, ToolVox.RUBBER)
			v.paint(1, 1, gy, gy, gz, gz + 2, ToolVox.RUBBER)
	v.box(-4, -2, -4, 0, -4, -2, ToolVox.PAINT_WHITE)
	v.box(-2, 1, -9, -9, 4, 6, ToolVox.STEEL_DARK)
	_mats["portal"] = v.build(root, "PortalGunVox")
	_probes["portal"] = [Vector4(0.0, 0.01, -0.46, 0.075), Vector4(0.0, 0.01, -0.22, 0.085), Vector4(0.0, 0.0, 0.05, 0.11), Vector4(0.0, -0.15, 0.13, 0.06)]


func _build_crowbar() -> void:
	# Лом по референсу: красный стержень с отогнутым плоским долотом внизу (тёмная сталь со светлой кромкой),
	# чёрная резиновая рукоять с рёбрами посередине, тёмный стальной гусиный изгиб и раздвоенный гвоздодёр
	# со светлыми стальными рогами вверху слева. Изгиб и клюв — в плоскости экрана X-Y, чтобы силуэт читался.
	# Все воксели соединены гранями (без «летающих» пикселей).
	var root := _new_root("crowbar", Vector3(0.5, -0.44, -0.84), Vector3(0.1, -0.28, 0.24), 0.85)
	var v := ToolVox.new(0.028, 131)
	# Красный стержень (x -1..1, z -1..1).
	v.box(-1, 1, -15, 4, -1, 1, ToolVox.PAINT_RED)
	# Нижний конец: слегка отогнутая вправо лопатка-долото с тёмной сталью и светлой режущей кромкой.
	v.box(0, 2, -17, -16, -1, 1, ToolVox.PAINT_RED)
	v.box(1, 4, -19, -18, -1, 1, ToolVox.STEEL_DARK)
	v.box(2, 4, -20, -19, -1, 1, ToolVox.STEEL)
	# Чёрная резиновая рукоять: тонкий чулок 3×3 с двумя стальными кольцами-окантовками и рёбрами.
	v.box(-1, 1, 5, 10, -1, 1, ToolVox.RUBBER)
	v.box(-1, 1, 4, 4, -1, 1, ToolVox.STEEL_DARK)
	v.box(-2, 2, 5, 5, -2, 2, ToolVox.STEEL_DARK)
	v.box(-2, 2, 10, 10, -2, 2, ToolVox.STEEL_DARK)
	v.paint(-1, 1, 7, 7, -1, 1, ToolVox.STEEL_DARK)
	v.paint(-1, 1, 8, 8, -1, 1, ToolVox.STEEL_DARK)
	# Гусиный изгиб из тёмной стали (2 вокселя в толщину) уходит влево.
	v.box(-3, 1, 11, 12, -1, 1, ToolVox.STEEL_DARK)
	v.box(-5, -3, 12, 13, -1, 1, ToolVox.STEEL_DARK)
	v.box(-7, -5, 12, 13, -1, 1, ToolVox.STEEL_DARK)
	# Раздвоенный гвоздодёр: два рога с пазом по центру, загнутые вниз, со светлыми стальными кончиками.
	v.box(-9, -7, 11, 12, -2, -1, ToolVox.STEEL_DARK)
	v.box(-10, -9, 10, 11, -2, -1, ToolVox.STEEL)
	v.box(-9, -7, 11, 12, 1, 2, ToolVox.STEEL_DARK)
	v.box(-10, -9, 10, 11, 1, 2, ToolVox.STEEL)
	_mats["crowbar"] = v.build(root, "CrowbarVox")
	_probes["crowbar"] = [Vector4(0.0, -0.42, 0.0, 0.05), Vector4(0.0, 0.06, 0.0, 0.06), Vector4(-0.07, 0.3, 0.0, 0.065)]


func _build_ak() -> void:
	# Автомат Калашникова: тёмная ствольная коробка, дерево приклада и цевья, изогнутый магазин, мушка и дульный тормоз.
	var root := _new_root("ak", Vector3(0.33, -0.3, -0.64), Vector3(0.02, -0.1, 0.02), 1.0)
	var v := ToolVox.new(0.018, 137)
	v.box(-2, 1, 0, 3, -12, 10, ToolVox.STEEL_DARK)
	v.paint(-2, 1, 3, 3, -10, 7, ToolVox.STEEL)
	v.box(-1, 0, 4, 4, -10, 6, ToolVox.STEEL_DARK)
	for zz in [-7, -3, 1, 5]:
		v.put(-1, 5, zz, ToolVox.STEEL)
	# Приклад (дерево).
	for i in range(0, 10):
		v.box(-2, 1, 0, 2, 11 + i, 11 + i, ToolVox.WOOD_DARK)
	v.box(-2, 1, -2, 3, 20, 22, ToolVox.WOOD_DARK)
	v.paint(-2, 1, -2, 3, 22, 22, ToolVox.STEEL_DARK)
	# Цевьё и газовая трубка.
	v.box(-2, 1, 0, 2, -21, -13, ToolVox.WOOD_DARK)
	v.box(-2, 1, 3, 4, -19, -13, ToolVox.WOOD_DARK)
	v.box(-1, 0, 4, 4, -26, -20, ToolVox.STEEL_DARK)
	# Ствол, мушка, дульный тормоз.
	v.box(-1, 0, 1, 2, -36, -21, ToolVox.STEEL_DARK)
	v.box(-1, 0, 3, 5, -35, -33, ToolVox.STEEL_DARK)
	v.put(-1, 6, -34, ToolVox.STEEL)
	v.put(0, 6, -34, ToolVox.STEEL)
	v.box(-1, 0, 1, 3, -28, -26, ToolVox.STEEL_DARK)
	v.box(-2, 1, 0, 3, -39, -37, ToolVox.STEEL_DARK)
	v.paint(-1, 0, 1, 2, -39, -38, ToolVox.GLASS_DARK)
	# Изогнутый магазин.
	for r in range(0, 9):
		var zc: int = -2 - int(round(float(r) * float(r) * 0.14))
		v.box(-1, 1, -2 - r * 2, -1 - r * 2, zc - 3, zc, ToolVox.STEEL_DARK)
		v.paint(1, 1, -2 - r * 2, -1 - r * 2, zc - 3, zc, ToolVox.STEEL)
		v.paint(-1, -1, -2 - r * 2, -1 - r * 2, zc - 3, zc, ToolVox.STEEL)
	# Рукоять, спусковая скоба и целик.
	for r in range(0, 6):
		var gy: int = -1 - r
		var gz: int = 1 + (r >> 1)
		v.box(-2, 1, gy, gy, gz, gz + 2, ToolVox.WOOD_DARK)
	v.box(-1, 0, -2, -2, -1, 2, ToolVox.STEEL_DARK)
	v.put(-1, -3, 0, ToolVox.STEEL)
	v.box(-1, 0, 5, 5, 6, 8, ToolVox.STEEL_DARK)
	_mats["ak"] = v.build(root, "AkVox")
	_probes["ak"] = [Vector4(0.0, 0.05, -0.5, 0.055), Vector4(0.0, 0.05, -0.25, 0.07), Vector4(0.0, 0.04, 0.02, 0.095), Vector4(0.0, -0.02, 0.3, 0.07)]


func _build_grenade() -> void:
	# Ручная граната: оливковый гранёный корпус с охристым пояском, стальная головка, рычаг и кольцо чеки.
	var root := _new_root("grenade", Vector3(0.42, -0.31, -0.62), Vector3(0.06, -0.2, 0.1), 0.95)
	var v := ToolVox.new(0.02, 151)
	for ix in range(-3, 4):
		for iy in range(-4, 5):
			for iz in range(-3, 4):
				if ix * ix + iy * iy + iz * iz <= 15:
					v.put(ix, iy, iz, ToolVox.PAINT_OLIVE)
	_shell_paint(v, -4, 4, -1, 1, -4, 4, ToolVox.PAINT_OCHRE)
	v.box(-1, 1, 5, 6, -1, 1, ToolVox.STEEL_DARK)
	v.box(-1, 1, 5, 5, 2, 6, ToolVox.STEEL)
	v.put(2, 6, -2, ToolVox.BRASS)
	v.put(2, 5, -2, ToolVox.BRASS)
	v.put(3, 6, -2, ToolVox.BRASS)
	_mats["grenade"] = v.build(root, "GrenadeVox")
	_probes["grenade"] = [Vector4(0.0, 0.0, 0.0, 0.1)]


func _build_molotov() -> void:
	# Коктейль Молотова: тёмно-зелёная стеклянная бутылка с бумажной этикеткой, тряпичный фитиль и огонёк.
	var root := _new_root("molotov", Vector3(0.42, -0.34, -0.64), Vector3(-0.12, -0.2, 0.1), 0.95)
	var v := ToolVox.new(0.022, 157)
	for iy in range(-7, 3):
		for ix in range(-2, 3):
			for iz in range(-2, 3):
				if absi(ix) == 2 and absi(iz) == 2:
					continue
				if iy == -7 and (absi(ix) == 2 or absi(iz) == 2):
					continue
				v.put(ix, iy, iz, ToolVox.GLASS_DARK)
	for iy in range(3, 5):
		v.box(-1, 1, iy, iy, -1, 1, ToolVox.GLASS_DARK)
	for iy in range(5, 9):
		v.put(0, iy, 0, ToolVox.GLASS_DARK)
	_shell_paint(v, -2, 2, -3, 0, -2, 2, ToolVox.LABEL)
	v.put(0, 9, 0, ToolVox.CLOTH)
	v.put(0, 10, 0, ToolVox.GLOW_HOT)
	v.put(0, 11, 0, ToolVox.GLOW_ORANGE)
	_mats["molotov"] = v.build(root, "MolotovVox")
	_probes["molotov"] = [Vector4(0.0, 0.0, 0.0, 0.09)]


func _build_jammer() -> void:
	# Глушилка: тёмный прибор с экраном, светодиодами, антенной и вентиляционной решёткой.
	var root := _new_root("jammer", Vector3(0.4, -0.34, -0.66), Vector3(0.03, -0.18, 0.04), 0.95)
	var v := ToolVox.new(0.02, 163)
	v.box(-3, 2, -3, 3, -4, 5, ToolVox.PLASTIC)
	v.paint(-3, 2, 3, 3, -4, 5, ToolVox.PAINT_GREY)
	v.paint(-3, 2, -3, -3, -4, 5, ToolVox.STEEL_DARK)
	v.box(-2, 1, 4, 5, -3, 3, ToolVox.STEEL_DARK)
	v.box(-2, 1, 1, 2, -5, -5, ToolVox.GLASS_DARK)
	v.box(-1, 0, 2, 2, -5, -5, ToolVox.GLOW_RED)
	v.put(-2, 1, -5, ToolVox.GLOW_AMBER)
	v.put(-3, 1, -5, ToolVox.GLOW_RED)
	v.put(-3, 0, -5, ToolVox.GLOW_AMBER)
	# Антенна.
	for iy in range(6, 15):
		v.put(1, iy, 2, ToolVox.STEEL_DARK)
	v.put(1, 15, 2, ToolVox.GLOW_RED)
	v.put(1, 14, 2, ToolVox.GLOW_RED)
	# Решётка.
	for zz in [-2, 0, 2]:
		v.paint(2, 2, 0, 1, zz, zz, ToolVox.STEEL_DARK)
	# Рукоять и курок.
	for r in range(0, 6):
		var gy: int = -4 - r
		var gz: int = 2 + (r >> 1)
		v.box(-2, 1, gy, gy, gz, gz + 2, ToolVox.RUBBER)
	v.box(-1, 0, -3, -3, -2, 2, ToolVox.STEEL_DARK)
	v.put(-1, -2, 0, ToolVox.STEEL)
	v.put(0, -2, 0, ToolVox.STEEL)
	_mats["jammer"] = v.build(root, "JammerVox")
	_probes["jammer"] = [Vector4(0.0, 0.0, 0.02, 0.1), Vector4(0.0, 0.02, 0.18, 0.07)]


func _beam_cylinder(radius: float) -> CylinderMesh:
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 1.0
	cm.radial_segments = 10
	cm.rings = 0
	cm.cap_top = false
	cm.cap_bottom = false
	return cm


## Материал луча: чёткое яркое ядро (edge_sharp = 0 — без размытия и затухания у дула)
## и мягкий светящийся ореол вокруг; вдоль луча бегут энергетические импульсы.
func _beam_shader(beam_col: Color, core_col: Color, intensity: float, core_mix: float, edge_sharp: float, flow_speed: float = 14.0) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 beam_color : source_color = vec3(0.2, 0.7, 1.0);
uniform vec3 core_color : source_color = vec3(0.9, 0.98, 1.0);
uniform float intensity = 2.0;
uniform float core_mix = 0.6;
uniform float edge_sharp = 2.0;
uniform float flow_speed = 14.0;
uniform float pulse_scale = 34.0;
uniform float streak_amount = 0.2;
varying float v_along;
varying float v_round;
void vertex() {
	v_along = VERTEX.y + 0.5;
	v_round = UV.x;
}
void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float edge = edge_sharp <= 0.01 ? 1.0 : pow(clamp(facing, 0.0, 1.0), edge_sharp);
	float flow = 0.5 + 0.5 * sin(v_along * pulse_scale - TIME * flow_speed + sin(v_round * 12.56637 + v_along * 9.0) * 0.9);
	float streak = 1.0 - streak_amount + streak_amount * flow;
	vec3 col = mix(beam_color, core_color, clamp(core_mix * edge, 0.0, 1.0));
	ALBEDO = col * intensity * (0.9 + 0.1 * flow);
	ALPHA = clamp(edge * streak, 0.0, 1.0);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("beam_color", beam_col)
	m.set_shader_parameter("core_color", core_col)
	m.set_shader_parameter("intensity", intensity)
	m.set_shader_parameter("core_mix", core_mix)
	m.set_shader_parameter("edge_sharp", edge_sharp)
	m.set_shader_parameter("flow_speed", flow_speed)
	return m


## Мягкое сферическое гало (вспышка в точке попадания / на предмете).
func _glow_shader(glow_col: Color, intensity: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 glow_color : source_color = vec3(0.35, 0.85, 1.0);
uniform float intensity = 2.0;
varying float v_pulse;
void vertex() {
	v_pulse = 0.86 + 0.14 * sin(TIME * 24.0 + VERTEX.x * 9.0 + VERTEX.y * 7.0);
}
void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float a = pow(clamp(facing, 0.0, 1.0), 2.4);
	ALBEDO = glow_color * intensity;
	ALPHA = clamp(a * v_pulse, 0.0, 1.0);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("glow_color", glow_col)
	m.set_shader_parameter("intensity", intensity)
	return m


func _build_fx() -> void:
	# Луч лазера: чёткое яркое ядро от дула до цели + мягкий светящийся ореол.
	_laser_beam_mat = _beam_shader(Color(0.16, 0.72, 1.0), Color(0.68, 0.94, 1.0), 1.5, 0.2, 1.7, 15.0)
	_laser_beam = MeshInstance3D.new()
	_laser_beam.mesh = _beam_cylinder(0.052)
	_laser_beam.material_override = _laser_beam_mat
	_laser_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_laser_beam.visible = false
	add_child(_laser_beam)
	_laser_core_mat = _beam_shader(Color(0.5, 0.92, 1.0), Color(0.98, 1.0, 1.0), 3.6, 0.95, 0.0, 22.0)
	_laser_beam_core = MeshInstance3D.new()
	_laser_beam_core.mesh = _beam_cylinder(0.0095)
	_laser_beam_core.material_override = _laser_core_mat
	_laser_beam_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_laser_beam_core.visible = false
	add_child(_laser_beam_core)
	# Вспышка/искра в точке попадания луча: яркое ядро и мягкое гало вокруг.
	_laser_spark = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.05
	sm.height = 0.10
	sm.radial_segments = 10
	sm.rings = 5
	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color(0.78, 0.97, 1.0)
	spark_mat.emission_enabled = true
	spark_mat.emission = Color(0.35, 0.88, 1.0)
	spark_mat.emission_energy_multiplier = 6.0
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_laser_spark.mesh = sm
	_laser_spark.material_override = spark_mat
	_laser_spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_laser_spark.visible = false
	add_child(_laser_spark)
	_laser_spark_glow_mat = _glow_shader(Color(0.35, 0.88, 1.0), 2.2)
	_laser_spark_glow = MeshInstance3D.new()
	var lgm := SphereMesh.new()
	lgm.radius = 0.19
	lgm.height = 0.38
	lgm.radial_segments = 12
	lgm.rings = 6
	_laser_spark_glow.mesh = lgm
	_laser_spark_glow.material_override = _laser_spark_glow_mat
	_laser_spark_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_laser_spark_glow.visible = false
	add_child(_laser_spark_glow)
	_laser_light = OmniLight3D.new()
	_laser_light.light_color = Color(0.45, 0.85, 0.95)
	_laser_light.light_energy = 0.0
	_laser_light.omni_range = 3.6
	_laser_light.omni_attenuation = 1.4
	_laser_light.shadow_enabled = false
	add_child(_laser_light)
	# Дульная вспышка для пистолета и РПГ.
	_muzzle_flash = MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.07
	fm.height = 0.16
	fm.radial_segments = 6
	fm.rings = 3
	_muzzle_flash_mat = StandardMaterial3D.new()
	_muzzle_flash_mat.albedo_color = Color(1.0, 0.78, 0.4)
	_muzzle_flash_mat.emission_enabled = true
	_muzzle_flash_mat.emission = Color(1.0, 0.6, 0.22)
	_muzzle_flash_mat.emission_energy_multiplier = 5.5
	_muzzle_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_muzzle_flash.mesh = fm
	_muzzle_flash.material_override = _muzzle_flash_mat
	_muzzle_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_muzzle_flash.visible = false
	add_child(_muzzle_flash)
	# Пламя термореза: маленький вытянутый факел у сопла + тёплый свет.
	_thermite_flame = MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.004
	tm.bottom_radius = 0.04
	tm.height = 0.42
	tm.radial_segments = 6
	tm.rings = 0
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(1.0, 0.72, 0.38)
	tmat.emission_enabled = true
	tmat.emission = Color(1.0, 0.55, 0.2)
	tmat.emission_energy_multiplier = 4.2
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_thermite_flame.mesh = tm
	_thermite_flame.material_override = tmat
	_thermite_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_thermite_flame.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	_thermite_flame.visible = false
	add_child(_thermite_flame)
	_thermite_light = OmniLight3D.new()
	_thermite_light.light_color = Color(1.0, 0.56, 0.26)
	_thermite_light.light_energy = 0.0
	_thermite_light.omni_range = 4.6
	_thermite_light.omni_attenuation = 1.3
	_thermite_light.shadow_enabled = false
	add_child(_thermite_light)
	# Луч физ-пушки: чёткое ядро от дула до предмета + мягкий синий/оранжевый ореол и гало на предмете.
	_phys_beam_mat = _beam_shader(Color(0.16, 0.46, 1.0), Color(0.5, 0.74, 1.0), 1.4, 0.18, 1.8, 11.0)
	_phys_beam = MeshInstance3D.new()
	_phys_beam.mesh = _beam_cylinder(0.058)
	_phys_beam.material_override = _phys_beam_mat
	_phys_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_phys_beam.visible = false
	add_child(_phys_beam)
	_phys_beam_core_mat = _beam_shader(Color(0.4, 0.68, 1.0), Color(0.92, 0.97, 1.0), 3.0, 0.9, 0.0, 17.0)
	_phys_beam_core = MeshInstance3D.new()
	_phys_beam_core.mesh = _beam_cylinder(0.011)
	_phys_beam_core.material_override = _phys_beam_core_mat
	_phys_beam_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_phys_beam_core.visible = false
	add_child(_phys_beam_core)
	_phys_spark_mat = _glow_shader(Color(0.35, 0.64, 1.0), 2.0)
	_phys_spark = MeshInstance3D.new()
	var pgm := SphereMesh.new()
	pgm.radius = 0.14
	pgm.height = 0.28
	pgm.radial_segments = 12
	pgm.rings = 6
	_phys_spark.mesh = pgm
	_phys_spark.material_override = _phys_spark_mat
	_phys_spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_phys_spark.visible = false
	add_child(_phys_spark)


# ====================================================================== УПРАВЛЕНИЕ

func set_tools(new_tools: Array, reset_state: bool = false) -> void:
	var clean: Array[String] = []
	for t in new_tools:
		var s := str(t)
		if TOOL_IDS.has(s) and not clean.has(s):
			clean.append(s)
	if clean.is_empty():
		clean = ["hammer"]
	tools = clean
	if reset_state:
		_pending_slot = -1
		_trigger_held = false
		_contact = false
		slot_index = -1
		current_tool = ""
		_state = "hidden"
		_state_t = 0.0
		_hide_all()
		return
	if slot_index >= tools.size():
		slot_index = tools.size() - 1
	if _state == "hidden":
		return
	if slot_index < 0 or tools[slot_index] != current_tool:
		slot_index = clampi(slot_index, 0, tools.size() - 1)
		_show_only(tools[slot_index])
		current_tool = tools[slot_index]
		_state = "idle"
		_state_t = 0.0


func _show_only(tool_id: String) -> void:
	for id in _roots.keys():
		var vis: bool = id == tool_id
		(_roots[id] as Node3D).visible = vis
	if tool_id != "laser":
		_clear_laser()
	if tool_id != "physicsgun":
		_clear_phys_beam()
	if tool_id != "pistol" and tool_id != "rpg" and tool_id != "ak":
		_pass_muzzle_flash()
	if tool_id != "thermite":
		if _thermite_flame != null:
			_thermite_flame.visible = false
		if _thermite_light != null:
			_thermite_light.light_energy = 0.0


func select_slot(new_slot: int) -> void:
	if new_slot < 0 or new_slot >= tools.size():
		return
	if new_slot == slot_index and _state != "hidden" and _pending_slot < 0:
		return
	if _state == "hidden":
		slot_index = new_slot
		_begin_equip()
		return
	slot_index = new_slot
	_pending_slot = new_slot
	_trigger_held = false
	if _state == "unequipping":
		return
	_begin_unequip()


func cycle_slot(dir: int) -> void:
	if tools.is_empty():
		return
	var start := slot_index
	if start < 0:
		start = 0 if dir > 0 else tools.size() - 1
	var idx := posmod(start + dir, tools.size())
	select_slot(idx)


func hide_tool() -> void:
	_pending_slot = -1
	_trigger_held = false
	if _state != "hidden" and _state != "unequipping":
		slot_index = -1
		_begin_unequip()
	else:
		slot_index = -1


func trigger_down() -> void:
	# Если кнопку нажали во время смены инструмента или прошлого удара — запомним нажатие:
	# как только инструмент снова готов (idle), _process сам начнёт удар.
	_trigger_held = true
	if _state != "idle":
		return
	_begin_attack()


## Запускает удар/выстрел/использование текущего инструмента из состояния idle.
## Вызывается из trigger_down() и повторно из _process(), пока кнопка действия зажата.
func _begin_attack() -> void:
	match current_tool:
		"hammer":
			_state = "attacking"
			_state_t = 0.0
			_impact_sent = false
			Sfx.play("hammer_swing", -2.0, 0.86, 0.06, 0.06)
		"mallet":
			_state = "mallet_attack"
			_state_t = 0.0
			_impact_sent = false
			Sfx.play("hammer_swing", -4.0, 1.35, 0.04, 0.04)
		"drill":
			_state = "drilling"
			_state_t = 0.0
			_tick_timer = 0.0
			_contact = false
			_shake_imp = 0.35
		"c4":
			_state = "placing"
			_state_t = 0.0
			_impact_sent = false
		"pistol":
			_state = "pistol_fire"
			_state_t = 0.0
			_impact_sent = false
		"rpg":
			_state = "rpg_fire"
			_state_t = 0.0
			_impact_sent = false
		"laser":
			_state = "lasering"
			_state_t = 0.0
			_tick_timer = 0.0
			_contact = false
			_shake_imp = 0.3
		"chainsaw":
			_state = "sawing"
			_state_t = 0.0
			_tick_timer = 0.0
			_contact = false
			Sfx.play("hammer_swing", -5.0, 1.5, 0.05, 0.04)
		"jack":
			_state = "jack_pump"
			_state_t = 0.0
			_impact_sent = false
			Sfx.play("hammer_swing", -2.0, 0.78, 0.08, 0.07)
		"thermite":
			_state = "thermiting"
			_state_t = 0.0
			_tick_timer = 0.0
			_contact = false
			Sfx.play("laser_hit", -10.0, 0.8, 0.06, 0.05)
		"crowbar":
			_state = "crowbar_attack"
			_state_t = 0.0
			_impact_sent = false
			Sfx.play("hammer_swing", -5.0, 1.3, 0.05, 0.05)
		"ak":
			_state = "ak_auto"
			_state_t = 0.0
			_impact_sent = false
			_tick_timer = 0.0
		"physicsgun":
			_state = "physgun_hold"
			_state_t = 0.0
			_impact_sent = false
			_shake_imp = 0.2
		"portal":
			_state = "portal_fire"
			_state_t = 0.0
			_impact_sent = false
		"grenade", "molotov":
			_state = "throw_fire"
			_state_t = 0.0
			_impact_sent = false
		"jammer":
			_state = "jammer_use"
			_state_t = 0.0
			_impact_sent = false
			# Глушилка — одноразовое действие с долгим кулдауном: не повторяем его от зажатой кнопки.
			_trigger_held = false
		_:
			_trigger_held = false


func trigger_up() -> void:
	_trigger_held = false
	if _state == "drilling":
		_state = "idle"
		_state_t = 0.0
		_contact = false
		Sfx.set_drill(false)
	elif _state == "sawing" or _state == "thermiting":
		_state = "idle"
		_state_t = 0.0
		_contact = false
		Sfx.set_drill(false)
		Sfx.set_laser(false)
	elif _state == "lasering":
		_state = "idle"
		_state_t = 0.0
		_contact = false
		_clear_laser()
	elif _state == "ak_auto" or _state == "physgun_hold":
		_state = "idle"
		_state_t = 0.0
		_contact = false
		if current_tool == "physicsgun":
			_clear_phys_beam()


func set_contact(v: bool) -> void:
	_contact = v


func set_motion(speed_ratio: float, grounded: bool) -> void:
	_speed_ratio = clampf(speed_ratio, 0.0, 2.0)
	_grounded = grounded


func add_look_sway(rel: Vector2) -> void:
	_sway_x = clampf(_sway_x + rel.x * 0.035, -1.4, 1.4)
	_sway_y = clampf(_sway_y + rel.y * 0.035, -1.2, 1.2)


## Джетпак больше не показывает кнопок в руках — метод оставлен для совместимости.
func set_jetpack_state(_thrusting: bool, _descending: bool) -> void:
	pass


func is_lasering() -> bool:
	return _state == "lasering"


## Обновляет луч лазера: мировая точка попадания (или конца луча) и факт попадания.
## Луч чёткий — от самого дула до точки попадания, с ярким ядром, мягким ореолом и вспышкой на цели.
func set_laser_target(world_pos: Vector3, hit: bool) -> void:
	if _state != "lasering" or current_tool != "laser":
		_clear_laser()
		return
	var root: Node3D = _roots.get("laser") as Node3D
	if root == null:
		return
	var muzzle_w: Vector3 = root.global_transform * Vector3(0.0, 0.0, -0.37)
	var d := world_pos - muzzle_w
	var length := d.length()
	if length < 0.08:
		_clear_laser()
		return
	var y := d / length
	var x := y.cross(Vector3.UP)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	var z := x.cross(y).normalized()
	# Чёткий луч от дула до цели: лёгкая пульсация толщины, без разрывов и затухания у инструмента.
	var jitter := 1.0 + 0.08 * sin(_idle_time * 70.0)
	# Оси меша масштабируем локально: X/Z — толщина, Y — длина луча (Basis.scaled() масштабирует мировые оси и перекашивает луч).
	var xf := Transform3D(Basis(x * jitter, y * length, z * jitter), muzzle_w + y * (length * 0.5))
	_laser_beam.visible = true
	_laser_beam.global_transform = xf
	_laser_beam_core.visible = true
	_laser_beam_core.global_transform = xf
	_laser_spark.visible = hit
	_laser_spark_glow.visible = hit
	if hit:
		var s := 0.82 + 0.36 * absf(sin(_idle_time * 45.0))
		_laser_spark.global_position = world_pos
		_laser_spark.scale = Vector3.ONE * s
		_laser_spark_glow.global_position = world_pos
		_laser_spark_glow.scale = Vector3.ONE * (0.92 + 0.2 * sin(_idle_time * 31.0))
		if _laser_light != null:
			_laser_light.global_position = world_pos
			_laser_light.light_energy = 1.1
	elif _laser_light != null:
		_laser_light.light_energy = 0.0


func _clear_laser() -> void:
	if _laser_beam != null:
		_laser_beam.visible = false
	if _laser_beam_core != null:
		_laser_beam_core.visible = false
	if _laser_spark != null:
		_laser_spark.visible = false
	if _laser_spark_glow != null:
		_laser_spark_glow.visible = false
	if _laser_light != null:
		_laser_light.light_energy = 0.0


func _clear_phys_beam() -> void:
	if _phys_beam != null:
		_phys_beam.visible = false
	if _phys_beam_core != null:
		_phys_beam_core.visible = false
	if _phys_spark != null:
		_phys_spark.visible = false


## Обновляет луч физ-пушки: чёткий луч от дула к захваченному предмету
## (синий — обычный захват, оранжевый — заморозка) с ярким ядром, ореолом и гало на предмете.
func set_phys_beam(world_pos: Vector3, active: bool, frozen: bool) -> void:
	if _phys_beam == null:
		return
	if not active or current_tool != "physicsgun":
		_clear_phys_beam()
		return
	var root: Node3D = _roots.get("physicsgun") as Node3D
	if root == null:
		_clear_phys_beam()
		return
	var muzzle_w: Vector3 = root.global_transform * Vector3(0.0, 0.015, -0.47)
	var d := world_pos - muzzle_w
	var length := d.length()
	if length < 0.08:
		_clear_phys_beam()
		return
	var y := d / length
	var x := y.cross(Vector3.UP)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	var z := x.cross(y).normalized()
	var jitter := 1.0 + 0.1 * sin(_idle_time * 26.0)
	var xf := Transform3D(Basis(x * jitter, y * length, z * jitter), muzzle_w + y * (length * 0.5))
	_phys_beam.visible = true
	_phys_beam.global_transform = xf
	_phys_beam_core.visible = true
	_phys_beam_core.global_transform = xf
	if _phys_beam_mat != null:
		var col := Color(1.0, 0.5, 0.16) if frozen else Color(0.22, 0.52, 1.0)
		var core_col := Color(1.0, 0.88, 0.66) if frozen else Color(0.72, 0.9, 1.0)
		_phys_beam_mat.set_shader_parameter("beam_color", col)
		_phys_beam_mat.set_shader_parameter("core_color", col.lerp(core_col, 0.45))
		if _phys_beam_core_mat != null:
			_phys_beam_core_mat.set_shader_parameter("beam_color", col.lerp(core_col, 0.6))
			_phys_beam_core_mat.set_shader_parameter("core_color", core_col)
		if _phys_spark_mat != null:
			_phys_spark_mat.set_shader_parameter("glow_color", col.lerp(core_col, 0.3))
	if _phys_spark != null:
		_phys_spark.visible = true
		_phys_spark.global_position = world_pos
		_phys_spark.scale = Vector3.ONE * (0.86 + 0.18 * sin(_idle_time * 23.0))


func _pass_muzzle_flash() -> void:
	if _muzzle_flash != null:
		_muzzle_flash.visible = false


func _show_muzzle_flash(tool_id: String) -> void:
	if _muzzle_flash == null:
		return
	var root: Node3D = _roots.get(tool_id) as Node3D
	if root == null:
		return
	var local_pt := Vector3(0.0, 0.072, -0.2) if tool_id == "pistol" else Vector3(0.0, 0.0, -0.8)
	if tool_id == "ak":
		local_pt = Vector3(0.0, 0.035, -0.7)
	var world_pt: Vector3 = root.global_transform * local_pt
	_muzzle_flash.visible = true
	_muzzle_flash.global_position = world_pt
	var fl_scale := 0.8 if tool_id == "pistol" else (1.15 if tool_id == "ak" else 2.8)
	_muzzle_flash.scale = Vector3.ONE * fl_scale
	_muzzle_flash_t = 0.055 if tool_id == "pistol" else (0.045 if tool_id == "ak" else 0.1)


func get_target_slot() -> int:
	return slot_index


func is_idle() -> bool:
	return _state == "idle"


func get_state() -> String:
	return _state


func _begin_equip() -> void:
	_trigger_held = false
	_contact = false
	_drill_weight = 0.0
	current_tool = tools[slot_index]
	_state = "equipping"
	_state_t = 0.0
	_show_only(current_tool)
	Sfx.set_drill(false)
	Sfx.play("equip", -5.0, 1.0, 0.08, 0.05)


func _begin_unequip() -> void:
	_trigger_held = false
	_contact = false
	Sfx.set_drill(false)
	_clear_laser()
	if _thermite_flame != null:
		_thermite_flame.visible = false
	if _thermite_light != null:
		_thermite_light.light_energy = 0.0
	_state = "unequipping"
	_state_t = 0.0
	Sfx.play("equip", -7.0, 0.82, 0.08, 0.05)


# ====================================================================== АНИМАЦИЯ

func _ease_out_cubic(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


func _ease_in_cubic(x: float) -> float:
	return x * x * x


func _ease_in_out(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


## «Вес» инструмента: от лёгкого пистолета (0.35) до тяжёлой кувалды/РПГ (1.0–1.1).
func _weight_of(id: String) -> float:
	match id:
		"hammer":
			return 1.0
		"jack":
			return 1.05
		"rpg":
			return 1.1
		"chainsaw":
			return 0.85
		"drill":
			return 0.78
		"thermite":
			return 0.75
		"laser":
			return 0.85
		"mallet":
			return 0.5
		"pistol":
			return 0.35
		"c4":
			return 0.3
		"crowbar":
			return 0.55
		"ak":
			return 0.75
		"physicsgun":
			return 0.72
		"portal":
			return 0.55
		"grenade":
			return 0.25
		"molotov":
			return 0.3
		"jammer":
			return 0.42
	return 0.6


func _process(delta: float) -> void:
	_idle_time += delta
	_update_skin_fx(delta)
	if _grounded and _speed_ratio > 0.05:
		_motion_time += delta * (3.0 + _speed_ratio * 7.2)
	# Инерция обзора (пружина: тяжёлый инструмент догоняет камеру с запозданием).
	var decay := clampf(delta * 8.0, 0.0, 1.0)
	_sway_x = lerpf(_sway_x, 0.0, decay)
	_sway_y = lerpf(_sway_y, 0.0, decay)
	# Просадка корпуса при приземлении / подброс при прыжке (пружина с затуханием).
	_dip_v += (-_dip * 165.0 - _dip_v * 16.0) * delta
	_dip += _dip_v * delta
	_dip = clampf(_dip, -0.5, 0.7)
	if _grounded and not _was_grounded:
		_dip_v += 1.9 + 0.9 * _weight_of(current_tool)
	elif not _grounded and _was_grounded:
		_dip_v -= 0.9
	_was_grounded = _grounded
	_shake_imp = move_toward(_shake_imp, 0.0, delta * 2.6)
	if _muzzle_flash_t > 0.0:
		_muzzle_flash_t -= delta
		if _muzzle_flash_t <= 0.0 and _muzzle_flash != null:
			_muzzle_flash.visible = false

	_state_t += delta
	match _state:
		"equipping":
			if _state_t >= EQUIP_TIME:
				_state = "idle"
				_state_t = 0.0
		"unequipping":
			if _state_t >= UNEQUIP_TIME:
				_hide_all()
				if _pending_slot >= 0:
					_pending_slot = -1
					_begin_equip()
				else:
					_state = "hidden"
					_state_t = 0.0
		"attacking":
			if not _impact_sent and _state_t >= HAMMER_HIT:
				_impact_sent = true
				action_triggered.emit("hammer")
			if _state_t >= HAMMER_END:
				_state = "idle"
				_state_t = 0.0
		"mallet_attack":
			if not _impact_sent and _state_t >= MALLET_HIT:
				_impact_sent = true
				action_triggered.emit("mallet")
			if _state_t >= MALLET_END:
				_state = "idle"
				_state_t = 0.0
		"placing":
			if not _impact_sent and _state_t >= C4_HIT:
				_impact_sent = true
				action_triggered.emit("c4")
			if _state_t >= C4_END:
				_state = "idle"
				_state_t = 0.0
		"pistol_fire":
			if not _impact_sent and _state_t >= PISTOL_HIT:
				_impact_sent = true
				_show_muzzle_flash("pistol")
				action_triggered.emit("pistol")
			if _state_t >= PISTOL_END:
				_state = "idle"
				_state_t = 0.0
		"rpg_fire":
			if not _impact_sent and _state_t >= RPG_HIT:
				_impact_sent = true
				_show_muzzle_flash("rpg")
				action_triggered.emit("rpg")
			if _state_t >= RPG_END:
				_state = "idle"
				_state_t = 0.0
		"drilling":
			_tick_timer -= delta
			if _tick_timer <= 0.0:
				_tick_timer += 0.085
				action_tick.emit("drill")
		"lasering":
			_tick_timer -= delta
			if _tick_timer <= 0.0:
				_tick_timer += 0.05
				action_tick.emit("laser")
		"sawing":
			_tick_timer -= delta
			if _tick_timer <= 0.0:
				_tick_timer += 0.07
				action_tick.emit("chainsaw")
		"thermiting":
			_tick_timer -= delta
			if _tick_timer <= 0.0:
				_tick_timer += 0.11
				action_tick.emit("thermite")
		"jack_pump":
			if not _impact_sent and _state_t >= JACK_HIT:
				_impact_sent = true
				action_triggered.emit("jack")
			if _state_t >= JACK_END:
				_state = "idle"
				_state_t = 0.0
		"crowbar_attack":
			if not _impact_sent and _state_t >= CROWBAR_HIT:
				_impact_sent = true
				action_triggered.emit("crowbar")
			if _state_t >= CROWBAR_END:
				_state = "idle"
				_state_t = 0.0
		"ak_auto":
			_tick_timer -= delta
			if _tick_timer <= 0.0:
				_tick_timer += 0.105
				_show_muzzle_flash("ak")
				action_tick.emit("ak")
		"portal_fire":
			if not _impact_sent and _state_t >= PORTAL_HIT:
				_impact_sent = true
				action_triggered.emit("portal")
			if _state_t >= PORTAL_END:
				_state = "idle"
				_state_t = 0.0
		"throw_fire":
			if not _impact_sent and _state_t >= THROW_HIT:
				_impact_sent = true
				action_triggered.emit(current_tool)
			if _state_t >= THROW_END:
				_state = "idle"
				_state_t = 0.0
		"jammer_use":
			if not _impact_sent and _state_t >= JAMMER_HIT:
				_impact_sent = true
				action_triggered.emit("jammer")
			if _state_t >= JAMMER_END:
				_state = "idle"
				_state_t = 0.0

	# Кнопка действия зажата (мышь / RT геймпада): как только завершился удар или выстрел,
	# сразу начинаем следующий — кувалда, молоток, лом, домкрат, пистолет, РПГ, C-4 и т.д.
	if _trigger_held and _state == "idle":
		_begin_attack()

	# Вращение бура/патрона.
	var spin := 3.2
	if _state == "drilling":
		spin = 58.0
	elif _state == "equipping" or _state == "unequipping":
		spin = 10.0
	if _drill_bit != null:
		_drill_bit.rotate_z(spin * delta)
	if _c4_led_mat != null:
		_c4_led_mat.emission_energy_multiplier = 3.4 if fmod(_idle_time, 0.8) < 0.4 else 0.25
	# Откат затвора пистолета.
	if _pistol_slide != null:
		var sk := 0.0
		if _state == "pistol_fire" and _state_t < 0.12:
			sk = sin(clampf(_state_t / 0.12, 0.0, 1.0) * PI)
		_pistol_slide.position.z = sk * 1.7 * 0.016

	var motor_on: bool = _state == "drilling" or _state == "sawing" or _state == "thermiting" or _state == "lasering"
	_drill_weight = move_toward(_drill_weight, 1.0 if motor_on else 0.0, delta * 8.0)
	Sfx.set_drill((_state == "drilling" or _state == "sawing") and _contact)
	Sfx.set_laser((_state == "lasering" or _state == "thermiting") and _contact)

	if _state == "hidden" or _state == "unequipping" and _state_t > UNEQUIP_TIME - 0.06:
		pass
	if _state == "hidden":
		return
	_apply_pose(delta)


func _apply_pose(delta: float) -> void:
	if current_tool == "jetpack" or current_tool == "":
		return
	var root: Node3D = _roots.get(current_tool) as Node3D
	if root == null:
		return
	var rec: Dictionary = _rest.get(current_tool, {})
	var rest_pos: Vector3 = rec.get("pos", Vector3(0.4, -0.32, -0.8))
	var rest_rot: Vector3 = rec.get("rot", Vector3.ZERO)
	var w := _weight_of(current_tool)
	var off_p := Vector3.ZERO
	var off_r := Vector3.ZERO

	# Дыхание: тяжёлый инструмент «дышит» медленнее и заметнее.
	off_p += Vector3(sin(_idle_time * 1.05 + w) * 0.005, sin(_idle_time * 1.55 + w * 2.0) * 0.011 * (0.6 + 0.5 * w), 0.0)
	off_r += Vector3(sin(_idle_time * 1.2) * 0.011 * (0.6 + 0.5 * w), sin(_idle_time * 0.95) * 0.014, sin(_idle_time * 1.4) * 0.011)
	# Шаги: тяжёлая поступь с боковым раскачиванием и креном.
	if _grounded and _speed_ratio > 0.05:
		var k := minf(1.0, _speed_ratio)
		var bob := 0.013 + 0.012 * w
		off_p += Vector3(cos(_motion_time) * bob, -absf(sin(_motion_time)) * bob * 0.9 + bob * 0.35, 0.0) * k
		off_r.z += sin(_motion_time) * 0.032 * w * k
		off_r.x += sin(_motion_time * 2.0) * 0.014 * w * k
		off_r.y += cos(_motion_time) * 0.02 * w * k
	elif not _grounded:
		off_p.y += clampf(-_speed_ratio * 0.014, -0.035, 0.035)
	# Инерция обзора.
	off_p.x -= _sway_x * 0.034 * (0.6 + 0.5 * w)
	off_p.y += _sway_y * 0.028 * (0.6 + 0.5 * w)
	off_r.z -= _sway_x * 0.15 * w
	off_r.x -= _sway_y * 0.13 * w
	off_r.y += _sway_x * 0.05 * w
	# Приземление / прыжок: просадка вниз с отдачей.
	off_p.y -= _dip * 0.075 * (0.45 + 0.6 * w)
	off_r.x -= _dip * 0.16 * w
	off_p.z += _dip * 0.02 * w
	# Короткий толчок от старта мотора.
	var si := _shake_imp
	if si > 0.001:
		off_p += Vector3(sin(_idle_time * 90.0) * 0.004, cos(_idle_time * 80.0) * 0.004, 0.0) * si * (0.5 + w)
		off_r.x += sin(_idle_time * 70.0) * 0.03 * si

	match _state:
		"equipping":
			var k := clampf(_state_t / EQUIP_TIME, 0.0, 1.0)
			var inv := 1.0 - _ease_out_cubic(k)
			off_p += Vector3(0.17, -0.68, 0.18) * inv
			off_r += Vector3(0.98, 0.36, 0.6) * inv
			# Инерционный подброс и тяжёлое оседание в ладонь.
			var bounce := sin(minf(k / 0.7, 1.0) * PI) * 0.07 * (0.4 + 0.6 * w)
			off_p.y += bounce
			off_r.x += bounce * 1.5
			var thunk := clampf((k - 0.68) / 0.32, 0.0, 1.0)
			off_p.y -= sin(thunk * PI) * 0.026 * (0.4 + w)
			off_r.x += sin(thunk * PI) * 0.06 * w
		"unequipping":
			var k := clampf(_state_t / UNEQUIP_TIME, 0.0, 1.0)
			var e := _ease_in_cubic(k)
			off_p += Vector3(0.2, -0.64, 0.22) * e
			off_r += Vector3(0.9, 0.32, 0.58) * e
		"attacking":
			if current_tool == "hammer":
				# Замах → короткая пауза-замах → хлёсткий удар → отскок → пружинистое оседание.
				var wind_p := Vector3(0.15, 0.24, 0.1)
				var wind_r := Vector3(0.6, 0.28, 0.52)
				var hit_p := Vector3(-0.22, -0.3, -0.24)
				var hit_r := Vector3(-1.0, -0.2, -0.78)
				var t := _state_t
				if t < 0.2:
					var e := _ease_out_cubic(clampf(t / 0.2, 0.0, 1.0))
					off_p += wind_p * e
					off_r += wind_r * e
				elif t < 0.27:
					# Замах с дрожью напряжения.
					var e2 := _ease_in_out(clampf((t - 0.2) / 0.07, 0.0, 1.0))
					var tremble := sin(t * 80.0) * 0.004 * e2
					off_p += wind_p * (1.0 + 0.08 * e2) + Vector3(tremble, 0.0, 0.0)
					off_r += wind_r * (1.0 + 0.1 * e2) + Vector3(tremble * 2.0, 0.0, 0.0)
				elif t < HAMMER_HIT:
					var e3 := _ease_in_cubic(clampf((t - 0.27) / (HAMMER_HIT - 0.27), 0.0, 1.0))
					off_p += wind_p.lerp(hit_p, e3)
					off_r += wind_r.lerp(hit_r, e3)
				elif t < HAMMER_HIT + 0.06:
					# Отскок после удара.
					var e4 := _ease_out_cubic(clampf((t - HAMMER_HIT) / 0.06, 0.0, 1.0))
					off_p += hit_p.lerp(hit_p + Vector3(0.035, 0.045, 0.05), e4)
					off_r += hit_r.lerp(hit_r + Vector3(0.16, 0.02, 0.12), e4)
				else:
					var ks := clampf((t - HAMMER_HIT - 0.06) / (HAMMER_END - HAMMER_HIT - 0.06), 0.0, 1.0)
					var settle := 1.0 - _ease_out_cubic(ks)
					var wob := sin(ks * PI * 2.4) * (1.0 - ks) * 0.03
					var b_p := hit_p + Vector3(0.035, 0.045, 0.05)
					var b_r := hit_r + Vector3(0.16, 0.02, 0.12)
					off_p += b_p * settle + Vector3(0.0, wob, 0.0)
					off_r += b_r * settle + Vector3(wob * 2.2, 0.0, wob * 1.4)
		"mallet_attack":
			var wind_p2 := Vector3(0.1, 0.15, 0.08)
			var wind_r2 := Vector3(0.52, 0.2, 0.44)
			var hit_p2 := Vector3(-0.2, -0.22, -0.19)
			var hit_r2 := Vector3(-0.92, -0.16, -0.68)
			var t2 := _state_t
			if t2 < 0.07:
				var e := _ease_out_cubic(clampf(t2 / 0.07, 0.0, 1.0))
				off_p += wind_p2 * e
				off_r += wind_r2 * e
			elif t2 < MALLET_HIT:
				var e := _ease_in_cubic(clampf((t2 - 0.07) / (MALLET_HIT - 0.07), 0.0, 1.0))
				off_p += wind_p2.lerp(hit_p2, e)
				off_r += wind_r2.lerp(hit_r2, e)
			elif t2 < MALLET_HIT + 0.05:
				var e := _ease_out_cubic(clampf((t2 - MALLET_HIT) / 0.05, 0.0, 1.0))
				off_p += hit_p2.lerp(hit_p2 + Vector3(0.03, 0.035, 0.035), e)
				off_r += hit_r2.lerp(hit_r2 + Vector3(0.14, 0.0, 0.1), e)
			else:
				var ks := clampf((t2 - MALLET_HIT - 0.05) / (MALLET_END - MALLET_HIT - 0.05), 0.0, 1.0)
				var settle := 1.0 - _ease_out_cubic(ks)
				var wob := sin(ks * PI * 2.2) * (1.0 - ks) * 0.02
				off_p += (hit_p2 + Vector3(0.03, 0.035, 0.035)) * settle + Vector3(0.0, wob, 0.0)
				off_r += (hit_r2 + Vector3(0.14, 0.0, 0.1)) * settle + Vector3(wob * 2.0, 0.0, wob)
		"placing":
			if current_tool == "c4":
				var wind_p3 := Vector3(0.09, 0.13, 0.07)
				var wind_r3 := Vector3(0.38, 0.16, 0.26)
				var slap_p := Vector3(-0.13, -0.17, -0.18)
				var slap_r := Vector3(-0.5, -0.1, -0.22)
				var t3 := _state_t
				if t3 < 0.07:
					var e := _ease_out_cubic(clampf(t3 / 0.07, 0.0, 1.0))
					off_p += wind_p3 * e
					off_r += wind_r3 * e
				elif t3 < C4_HIT:
					var e := _ease_in_cubic(clampf((t3 - 0.07) / (C4_HIT - 0.07), 0.0, 1.0))
					off_p += wind_p3.lerp(slap_p, e)
					off_r += wind_r3.lerp(slap_r, e)
				elif t3 < C4_HIT + 0.06:
					var e := _ease_out_cubic(clampf((t3 - C4_HIT) / 0.06, 0.0, 1.0))
					off_p += slap_p.lerp(slap_p + Vector3(0.02, 0.03, 0.035), e)
					off_r += slap_r.lerp(slap_r + Vector3(0.1, 0.0, 0.06), e)
				else:
					var ks := clampf((t3 - C4_HIT - 0.06) / (C4_END - C4_HIT - 0.06), 0.0, 1.0)
					var settle := 1.0 - _ease_out_cubic(ks)
					off_p += (slap_p + Vector3(0.02, 0.03, 0.035)) * settle
					off_r += (slap_r + Vector3(0.1, 0.0, 0.06)) * settle
		"drilling":
			var wd := _drill_weight
			var cw := wd * (1.0 if _contact else 0.55)
			var jitter := Vector3(sin(_state_t * 97.0) * 0.003, cos(_state_t * 83.0) * 0.0026, sin(_state_t * 71.0) * 0.002) * cw
			off_p += Vector3(0.0, -0.012, -0.05) * cw + jitter
			off_r.x += 0.05 * cw + sin(_state_t * 91.0) * 0.008 * cw
			off_r.z += sin(_state_t * 77.0) * 0.014 * cw
			off_r.y += sin(_state_t * 59.0) * 0.01 * cw
		"pistol_fire":
			var kp := clampf(_state_t / 0.22, 0.0, 1.0)
			var kick := (1.0 - kp) * (1.0 - kp)
			off_p += Vector3(0.0, 0.034, 0.085) * kick
			off_r += Vector3(-0.55, 0.05, 0.06) * kick
			off_r.z += sin(kp * PI) * 0.04
		"rpg_fire":
			var tr := _state_t
			if tr < RPG_HIT:
				var kr := _ease_out_cubic(clampf(tr / RPG_HIT, 0.0, 1.0))
				off_p += Vector3(-0.02, -0.012, -0.035) * kr
				off_r.x += 0.03 * kr
			else:
				var kk := tr - RPG_HIT
				var a := exp(-kk * 3.8)
				var bounce := cos(kk * 13.0) * exp(-kk * 4.6)
				off_p += Vector3(0.05, 0.075, 0.24) * a + Vector3(0.0, -0.02, 0.0) * bounce
				off_r += Vector3(-0.44, 0.09, 0.14) * a + Vector3(0.1, 0.0, 0.0) * bounce
		"lasering":
			var wl := _drill_weight
			var cwl := wl * (1.0 if _contact else 0.6)
			off_p += Vector3(0.0, -0.006, -0.03) * cwl + Vector3(sin(_state_t * 67.0) * 0.002, cos(_state_t * 59.0) * 0.0018, 0.0) * cwl
			off_r.x += 0.03 * cwl + sin(_state_t * 73.0) * 0.006 * cwl
			off_r.z += sin(_state_t * 47.0) * 0.007 * cwl
		"sawing":
			var w2 := _drill_weight
			var cw2 := w2 * (1.0 if _contact else 0.62)
			off_p += Vector3(0.0, -0.012, -0.06) * cw2 + Vector3(sin(_state_t * 123.0) * 0.0042, cos(_state_t * 101.0) * 0.0036, sin(_state_t * 137.0) * 0.003) * cw2
			off_r.x += -0.06 * cw2 + sin(_state_t * 89.0) * 0.012 * cw2
			off_r.z += sin(_state_t * 67.0) * 0.022 * cw2 + sin(_state_t * 37.0) * 0.016 * cw2
			off_r.y += sin(_state_t * 53.0) * 0.014 * cw2
		"jack_pump":
			var tj := _state_t
			var wind_pj := Vector3(0.1, 0.11, 0.1)
			var wind_rj := Vector3(0.26, 0.12, 0.24)
			var hit_pj := Vector3(-0.07, -0.13, -0.22)
			var hit_rj := Vector3(-0.5, -0.08, -0.18)
			if tj < 0.13:
				var e := _ease_out_cubic(clampf(tj / 0.13, 0.0, 1.0))
				var tr2 := sin(tj * 75.0) * 0.003 * e
				off_p += wind_pj * e + Vector3(tr2, 0.0, 0.0)
				off_r += wind_rj * e + Vector3(tr2 * 2.0, 0.0, 0.0)
			elif tj < JACK_HIT:
				var e := _ease_in_cubic(clampf((tj - 0.13) / (JACK_HIT - 0.13), 0.0, 1.0))
				off_p += wind_pj.lerp(hit_pj, e)
				off_r += wind_rj.lerp(hit_rj, e)
			elif tj < JACK_HIT + 0.07:
				var e := _ease_out_cubic(clampf((tj - JACK_HIT) / 0.07, 0.0, 1.0))
				off_p += hit_pj.lerp(hit_pj + Vector3(0.02, 0.045, 0.06), e)
				off_r += hit_rj.lerp(hit_rj + Vector3(0.16, 0.02, 0.08), e)
			else:
				var ks := clampf((tj - JACK_HIT - 0.07) / (JACK_END - JACK_HIT - 0.07), 0.0, 1.0)
				var settle := 1.0 - _ease_out_cubic(ks)
				var wob := sin(ks * PI * 2.2) * (1.0 - ks) * 0.02
				off_p += (hit_pj + Vector3(0.02, 0.045, 0.06)) * settle + Vector3(0.0, wob, 0.0)
				off_r += (hit_rj + Vector3(0.16, 0.02, 0.08)) * settle + Vector3(wob * 2.0, 0.0, 0.0)
		"thermiting":
			var wt := _drill_weight
			var cwt := wt * (1.0 if _contact else 0.6)
			off_p += Vector3(0.0, 0.002, -0.045) * cwt + Vector3(sin(_state_t * 127.0) * 0.0026, cos(_state_t * 113.0) * 0.0022, 0.0) * cwt
			off_r.x += 0.03 * cwt + sin(_state_t * 71.0) * 0.007 * cwt
			off_r.z += sin(_state_t * 59.0) * 0.011 * cwt

	# Анимации новых инструментов (лом, АК, физ-пушка, портальная пушка, метательные, глушилка).
	match _state:
		"crowbar_attack":
			var tc := _state_t
			if tc < 0.09:
				var e := _ease_out_cubic(clampf(tc / 0.09, 0.0, 1.0))
				off_p += Vector3(0.1, 0.14, 0.06) * e
				off_r += Vector3(0.45, 0.18, 0.34) * e
			elif tc < CROWBAR_HIT:
				var e := _ease_in_cubic(clampf((tc - 0.09) / (CROWBAR_HIT - 0.09), 0.0, 1.0))
				off_p += Vector3(0.1, 0.14, 0.06).lerp(Vector3(-0.2, -0.24, -0.2), e)
				off_r += Vector3(0.45, 0.18, 0.34).lerp(Vector3(-0.9, -0.12, -0.62), e)
			else:
				var ks := clampf((tc - CROWBAR_HIT) / (CROWBAR_END - CROWBAR_HIT), 0.0, 1.0)
				var settle := 1.0 - _ease_out_cubic(ks)
				off_p += Vector3(-0.2, -0.24, -0.2) * settle
				off_r += Vector3(-0.9, -0.12, -0.62) * settle
		"ak_auto":
			var recoil := 0.0
			if _state_t < 0.09:
				recoil = sin(clampf(_state_t / 0.09, 0.0, 1.0) * PI)
			off_p += Vector3(0.0, 0.006, 0.035) * recoil
			off_r.x += 0.035 * recoil
			off_p += Vector3(sin(_idle_time * 61.0) * 0.0015, cos(_idle_time * 53.0) * 0.0015, 0.0)
		"physgun_hold":
			off_p += Vector3(0.0, 0.01, 0.03) + Vector3(sin(_idle_time * 31.0) * 0.002, cos(_idle_time * 27.0) * 0.002, 0.0)
			off_r.x += 0.03
		"portal_fire":
			var tp := _state_t
			if tp < PORTAL_HIT:
				off_r.x -= 0.08 * clampf(tp / PORTAL_HIT, 0.0, 1.0)
			else:
				var kp := 1.0 - clampf((tp - PORTAL_HIT) / (PORTAL_END - PORTAL_HIT), 0.0, 1.0)
				off_r.x -= 0.08 * kp
				off_p.z += 0.05 * kp
		"throw_fire":
			var tt := _state_t
			if tt < THROW_HIT:
				var e := _ease_out_cubic(clampf(tt / THROW_HIT, 0.0, 1.0))
				off_p += Vector3(0.08, 0.1, 0.12) * e
				off_r += Vector3(0.5, 0.1, 0.2) * e
			elif tt < THROW_HIT + 0.12:
				var e := _ease_in_cubic(clampf((tt - THROW_HIT) / 0.12, 0.0, 1.0))
				off_p += Vector3(0.08, 0.1, 0.12).lerp(Vector3(-0.15, -0.04, -0.3), e)
				off_r += Vector3(0.5, 0.1, 0.2).lerp(Vector3(-0.5, 0.0, -0.1), e)
			else:
				var ks := 1.0 - clampf((tt - THROW_HIT - 0.12) / maxf(0.01, THROW_END - THROW_HIT - 0.12), 0.0, 1.0)
				off_p += Vector3(-0.15, -0.04, -0.3) * ks
				off_r += Vector3(-0.5, 0.0, -0.1) * ks
		"jammer_use":
			var press := sin(clampf(_state_t / JAMMER_END, 0.0, 1.0) * PI)
			off_p += Vector3(0.0, -0.01, -0.02) * press
			off_r.x += 0.06 * press

	root.position = rest_pos + off_p
	root.rotation = rest_rot + off_r

	# --- Вторичные элементы и эффекты ---
	# Пятка домкрата выстреливает вверх в момент удара.
	if _jack_ram != null:
		var jr := 0.0
		if _state == "jack_pump" and _state_t >= JACK_HIT - 0.02:
			var tj2 := _state_t - (JACK_HIT - 0.02)
			jr = exp(-tj2 * 9.0) * sin(clampf(tj2 / 0.16, 0.0, 1.0) * PI) * 1.6 * 0.03
		_jack_ram.position.y = jr
	# Терморез: пилотный огонёк и факел при работе.
	if _thermite_glow_mat != null:
		var wth := _drill_weight if _state == "thermiting" else 0.0
		_thermite_glow_mat.emission_energy_multiplier = 1.0 + 2.0 * wth * (0.85 + 0.15 * sin(_idle_time * 41.0))
	if _thermite_flame != null:
		var on_th: bool = _state == "thermiting" and _drill_weight > 0.05
		_thermite_flame.visible = on_th
		if on_th:
			var tr3: Node3D = _roots.get("thermite") as Node3D
			if tr3 != null:
				var tip_w: Vector3 = tr3.global_transform * Vector3(0.0, 0.0, -0.75)
				_thermite_flame.global_position = tip_w + (-tr3.global_transform.basis.z.normalized()) * (0.16 * _drill_weight)
				var fl := 0.85 + 0.25 * sin(_idle_time * 43.0) + 0.12 * sin(_idle_time * 71.0)
				_thermite_flame.scale = Vector3(0.8 + 0.3 * _drill_weight, 0.7 + 0.5 * _drill_weight * fl, 0.8 + 0.3 * _drill_weight)
				if _thermite_light != null:
					_thermite_light.global_position = tip_w + Vector3(0.0, 0.0, 0.0)
					_thermite_light.light_energy = 1.7 * _drill_weight * fl
	if _thermite_light != null and not (_state == "thermiting" and _drill_weight > 0.05):
		_thermite_light.light_energy = 0.0
	# Лазер: катушки разгораются при луче, у дула появляется холодный свет.
	if _laser_emissive != null:
		var wl2 := _drill_weight if _state == "lasering" else 0.0
		_laser_emissive.emission_energy_multiplier = 0.55 + 2.0 * wl2 + 0.35 * sin(_idle_time * 33.0) * wl2
	if _laser_light != null:
		if _state == "lasering" and _drill_weight > 0.05:
			var lr: Node3D = _roots.get("laser") as Node3D
			if lr != null:
				_laser_light.global_position = lr.global_transform * Vector3(0.0, 0.0, -0.4)
			_laser_light.light_energy = (1.1 + (0.5 if _contact else 0.0)) * _drill_weight
		else:
			_laser_light.light_energy = 0.0

	# --- Коллизия инструмента с миром ---
	_resolve_collision(root, delta)


## Сталкивает воксельный инструмент с миром: сферы-пробы в ключевых точках модели «протягиваются»
## (sweep, cast_motion) от камеры к своему месту в позе и останавливаются на первой же стене.
## Поэтому замах, ствол или шина упираются в поверхность и не проходят сквозь неё — даже при быстром
## взмахе и низком FPS.
func _resolve_collision(root: Node3D, delta: float) -> void:
	if not collision_enabled:
		return
	var probes: Array = _probes.get(current_tool, [])
	var total_push := 0.0
	if not probes.is_empty() and is_inside_tree():
		var w3d := get_world_3d()
		if w3d != null:
			var space := w3d.direct_space_state
			if space != null:
				var cam_pos: Vector3 = global_position
				var sc: float = absf(root.scale.x)
				var shape := SphereShape3D.new()
				var q := PhysicsShapeQueryParameters3D.new()
				q.collision_mask = 1
				q.collide_with_bodies = true
				q.collide_with_areas = false
				q.exclude = _exclude
				q.shape = shape
				for pass_i in 2:
					var moved := false
					for pr_any in probes:
						var pr: Vector4 = pr_any
						var rad := pr.w * sc
						var desired: Vector3 = root.global_position + root.global_transform.basis * Vector3(pr.x, pr.y, pr.z)
						var to_p: Vector3 = desired - cam_pos
						var dist := to_p.length()
						if dist < rad + 0.03:
							continue
						var dir_p := to_p / dist
						# Старт свипа — точка чуть впереди камеры (внутри «безопасной» зоны у игрока).
						var start: Vector3 = cam_pos + dir_p * minf(rad + 0.02, dist * 0.5)
						var motion: Vector3 = desired - start
						shape.radius = rad
						q.transform = Transform3D(Basis.IDENTITY, start)
						q.motion = motion
						var cm := space.cast_motion(q)
						var safe := 1.0
						if cm.size() >= 1:
							safe = clampf(float(cm[0]), 0.0, 1.0)
						if safe < 1.0:
							var allowed: Vector3 = start + motion * safe
							var backs: Vector3 = allowed - desired
							root.global_position += backs
							total_push += backs.length()
							moved = true
					if not moved:
						break
				if total_push > 0.0:
					# Не даём инструменту уехать за камеру: при сильном упоре он «поджимается» вниз-вправо.
					var lp := root.position
					if lp.z > -0.16:
						var excess := lp.z + 0.16
						lp.z = -0.16
						lp.y -= excess * 0.65
						lp.x += excess * 0.45
						root.position = lp
	_block_amt = lerpf(_block_amt, total_push, clampf(delta * 14.0, 0.0, 1.0))
