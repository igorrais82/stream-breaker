class_name MenuDemo
extends Node
## Живая 3D-витрина главного меню: камера сверху-сбоку показывает случайную локацию,
## а бот-строитель по очереди ломает фасад разными инструментами (кувалда, домкрат,
## бензопила, дрель, терморез, РПГ, C-4). Каждые ~10 секунд Main меняет карту.

const TOOLS_CYCLE := ["hammer", "jack", "chainsaw", "drill", "thermite", "rpg", "c4"]
const TOOL_NAMES := {
	"hammer": "КУВАЛДА", "jack": "ДОМКРАТ", "chainsaw": "БЕНЗОПИЛА", "drill": "ДРЕЛЬ",
	"thermite": "ТЕРМОРЕЗ", "rpg": "РПГ", "c4": "C-4",
}
# Вид сверху и чуть сбоку: камера заметно выше и правее здания, чтобы читались и крыша, и фасад.
const CAMERAS := {
	"house2": {"pos": Vector3(21.0, 22.0, 24.0), "look": Vector3(0.0, 2.0, 0.0), "fov": 46.0},
	"house3": {"pos": Vector3(27.0, 36.0, 30.0), "look": Vector3(0.0, 8.0, 0.0), "fov": 50.0},
	"manor": {"pos": Vector3(30.0, 30.0, 30.0), "look": Vector3(0.0, 4.0, 0.0), "fov": 52.0},
	"office": {"pos": Vector3(25.0, 29.0, 28.0), "look": Vector3(0.0, 4.5, 0.0), "fov": 50.0},
	"warehouse": {"pos": Vector3(21.0, 24.0, 25.0), "look": Vector3(0.0, 3.0, 0.0), "fov": 48.0},
	"factory": {"pos": Vector3(28.0, 31.0, 31.0), "look": Vector3(0.0, 4.5, 0.0), "fov": 52.0},
	"tower": {"pos": Vector3(36.0, 48.0, 42.0), "look": Vector3(0.0, 13.0, 0.0), "fov": 56.0},
	"boeing": {"pos": Vector3(34.0, 30.0, 42.0), "look": Vector3(0.0, 3.0, 0.0), "fov": 52.0},
}

var world: GameWorld
var vx: VoxelWorld
var bot: Node3D
var bot_model: MenuStreamer
var tool_view: ToolView
var points: Array = []       # [{pos: Vector3, normal: Vector3}]
var active := false
var phase := "idle"          # idle / equip / attack / rest
var phase_t := 0.0
var action_idx := 0
var hit_done := false
var current_tool := "hammer"
var shake := 0.0
var cam_base := Vector3.ZERO
var cam_look := Vector3.ZERO
var cam_fov := 48.0
var cam_h_offset := 0.0
var actions_done := 0


func setup(p_world: GameWorld) -> void:
	clear()
	world = p_world
	if world == null or world.voxel == null:
		return
	vx = world.target_voxel()
	if vx == null:
		vx = world.voxel
	_build_points()
	_build_camera()
	_build_bot()
	active = true
	phase = "idle"
	phase_t = 0.35
	action_idx = 0
	actions_done = 0
	shake = 0.0
	_begin_action(0)


func clear() -> void:
	active = false
	if bot != null and is_instance_valid(bot):
		bot.queue_free()
	bot = null
	bot_model = null
	tool_view = null
	points.clear()
	world = null
	vx = null


func tool_label() -> String:
	return str(TOOL_NAMES.get(current_tool, current_tool))


func progress_pct() -> int:
	if vx == null or not is_instance_valid(vx):
		return 0
	return clampi(int(round(vx.get_progress() * 100.0)), 0, 100)


func _build_camera() -> void:
	var st: Dictionary = CAMERAS.get(world.map_id, CAMERAS["house2"])
	cam_base = st["pos"]
	cam_look = st["look"]
	cam_fov = float(st["fov"])
	# Сдвигаем точку взгляда левее здания, чтобы оно оказалось в правой половине кадра
	# и не пряталось за левой панелью с кнопками (h_offset не используем — он искажает перспективу).
	cam_h_offset = 0.0
	var dist := cam_base.distance_to(cam_look)
	var fwd := (cam_look - cam_base).normalized()
	var right := fwd.cross(Vector3.UP)
	if right.length() > 0.01:
		right = right.normalized()
		cam_look -= right * dist * 0.3


## Точки удара: несколько блоков на переднем (ближнем к камере) фасаде здания.
func _build_points() -> void:
	points.clear()
	if vx == null:
		return
	var bmin := Vector3i(99999, 99999, 99999)
	var bmax := Vector3i(-99999, -99999, -99999)
	for k in vx.house_blocks.keys():
		var b: Vector3i = k
		bmin = Vector3i(mini(bmin.x, b.x), mini(bmin.y, b.y), mini(bmin.z, b.z))
		bmax = Vector3i(maxi(bmax.x, b.x), maxi(bmax.y, b.y), maxi(bmax.z, b.z))
	if bmax.x < bmin.x:
		return
	# Передний слой: блоки у максимального Z.
	var front: Array = []
	for k in vx.house_blocks.keys():
		var b: Vector3i = k
		if b.z >= bmax.z - 1:
			front.append(new_block_center(b))
	if front.is_empty():
		return
	# Точки в нижней половине фасада: бот остаётся рядом с землёй и хорошо виден с камеры.
	# Точки в правой нижней части фасада: бот и инструмент видны правее кнопок меню.
	var fractions := [
		Vector2(0.62, 0.16), Vector2(0.78, 0.2), Vector2(0.86, 0.18),
		Vector2(0.66, 0.3), Vector2(0.82, 0.32), Vector2(0.72, 0.4), Vector2(0.6, 0.26),
	]
	var used := {}
	var base := vx.global_position
	for fr in fractions:
		var fx: float = fr.x
		var fy: float = fr.y
		var target_x: float = base.x + lerpf(float(bmin.x), float(bmax.x + 1), fx) * 0.5
		var target_y: float = lerpf(float(bmin.y), float(bmax.y + 1), fy) * 0.5
		var best := Vector3.ZERO
		var best_d := 1.0e30
		for p in front:
			var w: Vector3 = p
			if used.has(w):
				continue
			var d: float = Vector2(w.x - target_x, w.y - target_y).length_squared()
			if d < best_d:
				best_d = d
				best = w
		if best_d < 1.0e29:
			used[best] = true
			var n := Vector3(0, 0, 1)
			points.append({"pos": best + Vector3(0, 0, 0.12), "normal": n})


func new_block_center(b: Vector3i) -> Vector3:
	var local := (Vector3(b) + Vector3(0.5, 0.5, 0.5)) * 0.5
	return vx.to_global(local)


func _build_bot() -> void:
	bot = Node3D.new()
	bot.name = "DemoBot"
	world.add_child(bot)

	bot_model = MenuStreamer.new()
	bot_model.name = "DemoBuilderModel"
	bot_model.set_showcase(false)
	bot_model.set_platform_visible(false)
	bot_model.set_streamer("builder")
	bot.add_child(bot_model)
	# Строитель стоит на месте и не машет рукой — анимацию удара даёт ToolView.
	bot_model.set_process(false)
	bot_model.scale = Vector3(1.55, 1.55, 1.55)

	tool_view = ToolView.new()
	tool_view.name = "DemoToolView"
	bot.add_child(tool_view)
	tool_view.collision_enabled = false
	# Инструмент вынесен вперёд-вправо от корпуса, чтобы камера сверху видела его рядом с ботом.
	tool_view.position = Vector3(0.85, 2.25, 0.05)
	tool_view.rotation_degrees = Vector3(0, 168, 0)
	tool_view.scale = Vector3.ONE * 1.6
	tool_view.set_tools([current_tool], true)


func _begin_action(idx: int) -> void:
	if points.is_empty() or bot == null or tool_view == null:
		active = false
		return
	action_idx = idx
	current_tool = str(TOOLS_CYCLE[idx % TOOLS_CYCLE.size()])
	var p: Dictionary = points[idx % points.size()]
	var target: Vector3 = p["pos"]
	var n: Vector3 = p["normal"]
	# Бот стоит слева-спереди от точки удара, лицом к стене: так он не загораживает инструмент.
	var stand := target + n * 1.8 + Vector3(-1.55, 0.0, 0.0)
	stand.y = maxf(0.03, target.y - 1.35)
	bot.position = stand
	var flat := target - stand
	flat.y = 0.0
	if flat.length() > 0.01:
		bot.rotation.y = atan2(flat.x, flat.z)
	# Руки-инструменты: каждый раз заново выбираем инструмент, чтобы анимация начиналась с замаха.
	tool_view.set_tools([current_tool], true)
	tool_view.select_slot(0)
	tool_view.set_contact(false)
	hit_done = false
	phase = "equip"
	phase_t = 0.0


func _process(delta: float) -> void:
	if not active or world == null or not is_instance_valid(world):
		return
	shake = maxf(0.0, shake - delta * 2.8)
	if tool_view == null or not is_instance_valid(tool_view) or bot == null:
		return
	phase_t += delta
	match phase:
		"equip":
			if tool_view.get_state() == "idle":
				tool_view.trigger_down()
				tool_view.set_contact(true)
				phase = "attack"
				phase_t = 0.0
		"attack":
			var hit_at := 0.24
			if current_tool == "hammer" or current_tool == "jack":
				hit_at = 0.3
			elif current_tool == "rpg" or current_tool == "c4":
				hit_at = 0.2
			if not hit_done and phase_t >= hit_at:
				hit_done = true
				_apply_hit()
			var dur := 0.86
			if current_tool == "c4" or current_tool == "rpg":
				dur = 0.72
			if phase_t >= dur:
				tool_view.trigger_up()
				tool_view.set_contact(false)
				phase = "rest"
				phase_t = 0.0
				actions_done += 1
		"rest":
			if phase_t >= 0.38:
				_begin_action(action_idx + 1)


func _apply_hit() -> void:
	if vx == null or points.is_empty():
		return
	var p: Dictionary = points[action_idx % points.size()]
	var target: Vector3 = p["pos"]
	var n: Vector3 = p["normal"]
	var inside := target - n * 0.12
	match current_tool:
		"hammer":
			vx.carve_tool_impact(inside, 1.1, "hammer", 0.4, 1.8, 850.0, true, false)
			shake = maxf(shake, 0.3)
			Sfx.play("hammer_hit", -5.0, 0.9, 0.04, 0.04)
		"jack":
			vx.carve_tool_impact(inside, 1.4, "jack", 0.38, 1.45, 1300.0, true, false)
			shake = maxf(shake, 0.5)
			Sfx.play("hammer_hit", -4.0, 0.78, 0.05, 0.05)
		"chainsaw":
			for k in 2:
				vx.carve_tool_bore(target + n * (0.8 + float(k) * 0.15), -n, 3.2, 0.55, "chainsaw", 1.0, 9.0, true, false)
			shake = maxf(shake, 0.2)
		"drill":
			vx.carve_tool_bore(target + n * 0.95, -n, 3.8, 0.52, "drill", 1.0, 11.0, true, false)
			shake = maxf(shake, 0.14)
		"thermite":
			vx.carve_tool_bore(target + n * 0.9, -n, 3.6, 0.62, "thermite", 1.0, 11.0, true, false)
			vx.ignite_rays(target - n * 0.4, 3.4, 120)
			shake = maxf(shake, 0.24)
		"rpg", "c4":
			var rad := 2.3 if current_tool == "rpg" else 2.0
			vx.carve_impact(inside, rad, current_tool, 0.42, 7.0, 950.0, 1.35, true, false)
			vx.ignite_rays(target - n * 0.4, 3.4, 110)
			Events.debris_burst.emit(target, [Color(0.3, 0.3, 0.33), Color(0.85, 0.45, 0.2), Color(0.95, 0.78, 0.35)], 18, 7.5)
			if world._dfx != null and world._dfx.has_method("explosion"):
				world._dfx.explosion(target, rad)
			Sfx.play("explosion", -3.0, 1.05, 0.04, 0.08)
			shake = 1.0
	# Страховка: если вдруг что-то не выбито — не зависаем.
	phase_t = maxf(phase_t, 0.0)
