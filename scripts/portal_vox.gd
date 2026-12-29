class_name PortalVox
extends Node3D
## Воксельный портал: кольцо-рама из кубиков ToolVox + экран-«мембрана» с видом из парного портала.
## Пока парного портала нет, в проёме крутится цветной воксельный вихрь-заглушка.
## Локальная ось +Z — нормаль поверхности (портал смотрит наружу, к игроку).
## Экран рисует SubViewport-камера, поставленная в парном портале и повёрнутая по правилу «дверь насквозь»:
## изображение пикселизируется в шейдере (крупные «воксели»), поэтому вид стилистически совпадает с игрой.

const VIEW_SIZE := 256
## Вертикальное сжатие сетки кольца: портал вытянут по вертикали (овал, а не круг).
const OVAL_Y := 0.72

var portal_idx := 0
var _t := 0.0
var _mat: ShaderMaterial
var _quad: MeshInstance3D
var _vp: SubViewport
var _cam: Camera3D
var _glow_mats: Array = []
var _light: OmniLight3D
var _view_active := false
var _base_color := Color(0.25, 0.6, 1.0)


func setup(idx: int) -> void:
	portal_idx = idx
	_base_color = Color(0.25, 0.6, 1.0) if idx == 0 else Color(1.0, 0.5, 0.15)
	var glow_mat := ToolVox.GLOW_BLUE if idx == 0 else ToolVox.GLOW_ORANGE
	var frame_mat := ToolVox.PAINT_BLUE if idx == 0 else ToolVox.PAINT_OCHRE
	# --- Воксельное кольцо-рама (ячейка 5,5 см): овал, вытянутый по вертикали (~1,18 × 1,63 м). ---
	var cell := 0.055
	var ring := ToolVox.new(cell, 211 + idx, Vector3(-0.5 * cell, -0.5 * cell, 0.0))
	for ix in range(-12, 13):
		for iy in range(-16, 17):
			var d := sqrt(float(ix * ix) + float(iy * iy) * OVAL_Y * OVAL_Y)
			if d < 7.3 or d > 10.7:
				continue
			var rr := int(round(d))
			var m := ToolVox.STEEL_DARK
			if rr == 8 or rr == 10:
				m = glow_mat if ((ix + iy) % 2 == 0) else ToolVox.STEEL_DARK
			elif rr == 9 and ((ix * 3 + iy) % 7 == 0):
				m = frame_mat
			ring.put(ix, iy, 0, ToolVox.STEEL_DARK)
			ring.put(ix, iy, 1, m)
	var rmats: Dictionary = ring.build(self, "PortalRingVox")
	var gm = rmats.get(ToolVox.GLOW_BLUE if idx == 0 else ToolVox.GLOW_ORANGE, null)
	if gm is StandardMaterial3D:
		_glow_mats.append(gm)
	# Внешние «зубцы» рамы для силуэта воксельного портала (по эллипсу, а не по кругу).
	var cap := ToolVox.new(cell, 229 + idx, Vector3(-0.5 * cell, -0.5 * cell, 0.0))
	for i in 12:
		var a := float(i) * TAU / 12.0 + 0.26
		var cx := int(round(cos(a) * 11.4))
		var cy := int(round(sin(a) * 11.4 / OVAL_Y))
		cap.put(cx, cy, 0, ToolVox.STEEL_DARK)
		cap.put(cx, cy, 1, glow_mat if i % 3 == 0 else ToolVox.STEEL_DARK)
		cap.put(cx + (1 if cos(a) > 0.0 else -1), cy, 0, ToolVox.STEEL_DARK)
	var cmats: Dictionary = cap.build(self, "PortalCapVox")
	var gm2 = cmats.get(ToolVox.GLOW_BLUE if idx == 0 else ToolVox.GLOW_ORANGE, null)
	if gm2 is StandardMaterial3D and not _glow_mats.has(gm2):
		_glow_mats.append(gm2)
	# --- Экран-мембрана: квад с шейдером (вид из парного портала или вихрь-заглушка). ---
	# Квад растянут по вертикали на 1/OVAL_Y, а круговая маска в шейдере даёт овал.
	_quad = MeshInstance3D.new()
	_quad.name = "PortalMembrane"
	var qm := QuadMesh.new()
	qm.size = Vector2(0.8, 0.8 / OVAL_Y)
	_quad.mesh = qm
	_quad.position = Vector3(0.0, 0.0, 0.036)
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Слой 8 (значение 8) исключён из cull_mask камер порталов — бесконечной рекурсии нет.
	_quad.layers = 1 | 8
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D portal_tex : source_color, filter_nearest, repeat_disable;
uniform float has_view = 0.0;
uniform vec3 base_color : source_color = vec3(0.25, 0.6, 1.0);
uniform float portal_time = 0.0;
void fragment() {
	vec2 cuv = UV - 0.5;
	float r = length(cuv) * 2.0;
	if (r > 1.0) {
		discard;
	}
	if (has_view > 0.5) {
		// Вид из парного портала, нарезанный крупными «воксельными» пикселями.
		vec2 puv = (floor(UV * 52.0) + 0.5) / 52.0;
		vec3 col = texture(portal_tex, clamp(puv, vec2(0.002), vec2(0.998))).rgb;
		// Вихревая цветная кайма у края проёма.
		float edge = smoothstep(0.7, 1.0, r);
		float ang = atan(cuv.y, cuv.x);
		float sw = step(0.5, fract(ang * 3.0 + r * 5.0 - portal_time * 1.7));
		vec3 rim = base_color * (1.35 + 0.35 * sin(portal_time * 6.0 + r * 10.0));
		col = mix(col, rim, edge * 0.72);
		col = mix(col, rim * 0.8, smoothstep(0.86, 1.0, r) * sw * 0.7);
		ALBEDO = col;
	} else {
		// Заглушка, пока второй портал не поставлен: закрученный воксельный вихрь.
		float ang = atan(cuv.y, cuv.x);
		float sw = 0.5 + 0.5 * sin(ang * 4.0 + r * 11.0 - portal_time * 4.5);
		vec3 dark = base_color * 0.1;
		vec3 col = mix(dark, base_color * 1.55, smoothstep(0.22, 0.9, sw) * (1.0 - r * 0.3));
		col = mix(col, vec3(0.02, 0.03, 0.06), smoothstep(0.86, 1.0, r));
		ALBEDO = col;
	}
}
"""
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("base_color", _base_color)
	_mat.set_shader_parameter("has_view", 0.0)
	_mat.set_shader_parameter("portal_time", 0.0)
	_quad.material_override = _mat
	add_child(_quad)
	# --- Подсветка у портала. ---
	_light = OmniLight3D.new()
	_light.light_color = _base_color
	_light.light_energy = 1.15
	_light.omni_range = 3.4
	_light.omni_attenuation = 1.4
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, 0.0, 0.3)
	add_child(_light)
	# --- SubViewport с камерой для вида из парного портала. ---
	_vp = SubViewport.new()
	_vp.name = "PortalViewport"
	_vp.size = Vector2i(VIEW_SIZE, VIEW_SIZE)
	_vp.own_world_3d = false
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_vp.use_taa = false
	_vp.use_debanding = false
	_vp.handle_input_locally = false
	_vp.physics_object_picking = false
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.name = "PortalViewCamera"
	# Слои 1 и 2 (мир, интерьер, техника); слой инструмента (4) и экраны порталов (8) не рисуем.
	_cam.cull_mask = 1 | 2
	_cam.near = 0.05
	_cam.far = 300.0
	_cam.fov = 78.0
	_vp.add_child(_cam)
	_cam.current = true
	_mat.set_shader_parameter("portal_tex", _vp.get_texture())


## Вызывается каждый кадр, когда существуют оба портала.
## observer_cam — камера игрока, other — парный портал; этот портал показывает вид из парного.
func update_view(observer_cam: Camera3D, other: PortalVox) -> void:
	if _cam == null or _vp == null or _mat == null or observer_cam == null or other == null:
		return
	if not is_inside_tree() or not other.is_inside_tree():
		return
	if not _view_active:
		_view_active = true
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_mat.set_shader_parameter("has_view", 1.0)
	var ta := other.global_transform
	var tb := global_transform
	var rel := ta.affine_inverse() * observer_cam.global_transform
	var flip := Basis(Vector3.UP, PI)
	var cam_basis := (tb.basis * flip * rel.basis).orthonormalized()
	# Камера ставится в 7 см перед плоскостью этого портала и смотрит из него наружу:
	# так получается корректная перспектива «дверного проёма» без стены за спиной камеры.
	var cam_pos: Vector3 = tb * Vector3(-rel.origin.x, rel.origin.y, 0.07)
	_cam.global_transform = Transform3D(cam_basis, cam_pos)
	_cam.fov = clampf(observer_cam.fov, 50.0, 110.0)


func disable_view() -> void:
	if not _view_active:
		return
	_view_active = false
	if _vp != null:
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _mat != null:
		_mat.set_shader_parameter("has_view", 0.0)


func _process(delta: float) -> void:
	_t += delta
	if _mat != null:
		_mat.set_shader_parameter("portal_time", _t)
	for m in _glow_mats:
		var sm: StandardMaterial3D = m as StandardMaterial3D
		if sm != null:
			sm.emission_energy_multiplier = 2.4 + 0.7 * sin(_t * 5.0 + float(portal_idx) * 1.7)
	if _light != null:
		_light.light_energy = 1.05 + 0.2 * sin(_t * 3.4 + float(portal_idx))
