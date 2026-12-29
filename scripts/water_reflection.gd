extends Node3D
## Планарные отражения для луж на уровне земли (пресеты ВЫСОКИЕ / УЛЬТРА).
## Одна зеркальная камера на весь мир: сцена рендерится в SubViewport в половинном разрешении,
## а шейдер лужи (scripts/puddle.gdshader) подмешивает отражение по френелю. В отличие от
## ReflectionProbe инструмент в руках и металл рядом с лужей не пересвечиваются: отражение
## получает только вода. Лужи на этажах (y > 0.2) остаются полупрозрачными.

const LAYER := 2  # слой 2 — зеркальные диски луж: зеркальная камера их не рисует (нет рекурсии)
const MAX_WIDTH := 640
const WATER_OFFSET := 0.025  # высота поверхности воды над узлом лужи

var enabled := false
var _vp: SubViewport
var _cam: Camera3D
var _mat: ShaderMaterial
var _size := Vector2i.ZERO


func _ready() -> void:
	add_to_group("water_reflection")
	_vp = SubViewport.new()
	_vp.name = "PuddleReflectionViewport"
	_vp.own_world_3d = false  # тот же World3D, что и у основного вида
	_vp.transparent_bg = false
	_vp.size = Vector2i(640, 360)
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_vp.use_hdr_2d = false
	_vp.gui_disable_input = true
	_vp.handle_input_locally = false
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.name = "MirrorCam"
	_cam.cull_mask = 0xFFFFF & ~(1 << (LAYER - 1))
	_cam.near = 0.05
	_cam.far = 400.0
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_vp.add_child(_cam)
	_cam.make_current()
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/puddle.gdshader")
	_mat.set_shader_parameter("reflection_tex", _vp.get_texture())
	_mat.set_shader_parameter("reflection_strength", 0.0)


## Общий материал-зеркало для дисков луж на уровне земли.
func material() -> ShaderMaterial:
	return _mat


## Включает/выключает зеркальный проход (на НИЗКИХ/СРЕДНИХ и без Forward+ не тратит кадры).
func set_enabled(on: bool) -> void:
	enabled = on
	if _vp != null:
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if _mat != null:
		_mat.set_shader_parameter("reflection_strength", 1.0 if on else 0.0)


func _process(_delta: float) -> void:
	if not enabled or _vp == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	# Размер текста отражения — половина окна (не больше MAX_WIDTH), пропорции как у основного вида.
	var ws := Vector2(get_viewport().get_visible_rect().size)
	var w := mini(MAX_WIDTH, maxi(320, int(round(ws.x * 0.42))))
	var h := maxi(180, int(round(float(w) * ws.y / maxf(1.0, ws.x))))
	var sz := Vector2i(w, h)
	if sz != _size:
		_size = sz
		_vp.size = sz
	# Зеркальная камера: позиция отражена относительно плоскости воды, направление взгляда и
	# «верх» тоже; правый вектор берётся из правой тройки (y × z), чтобы базис был собственным.
	var ct := cam.global_transform
	var plane_y: float = global_position.y + WATER_OFFSET
	var p := ct.origin
	var f := -ct.basis.z
	var u := ct.basis.y
	var p2 := Vector3(p.x, 2.0 * plane_y - p.y, p.z)
	var z2 := Vector3(-f.x, f.y, -f.z)
	var y2 := Vector3(u.x, -u.y, u.z)
	var x2 := y2.cross(z2)
	var mirror_tf := Transform3D(Basis(x2, y2, z2), p2)
	_cam.global_transform = mirror_tf
	_cam.fov = cam.fov
	_cam.near = maxf(0.03, cam.near)
	_cam.far = cam.far
	var vp := _cam.get_camera_projection() * Projection(mirror_tf.affine_inverse())
	_mat.set_shader_parameter("mirror_vp", vp)
