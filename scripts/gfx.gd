extends Node
## Настройки графики (автозагрузка Gfx): 4 пресета — НИЗКИЕ / СРЕДНИЕ / ВЫСОКИЕ / УЛЬТРА (RTX).
## Переключаются на лету, без перезапуска: применяются к текущему миру (окружение, тени, частицы,
## отражения в лужах), к сцене пролога и витрине магазина.
##  0 НИЗКИЕ  — без теней, без SSAO и Bloom, простые частицы (меньше дождя, дыма и искр).
##  1 СРЕДНИЕ — мягкие тени, SSAO, Bloom.
##  2 ВЫСОКИЕ — + отражения в лужах (планарное отражение: зеркальная камера WaterReflection + шейдер
##    puddle.gdshader на лужах уровня земли), туман, больше частиц (+30%), тени 4 каскада.
##  3 УЛЬТРА (RTX) — + SSR (экранные отражения), усиленный Bloom, лёгкое глобальное освещение (SSIL),
##    частицы +60%, туман плотнее. Не настоящий рейтрейсинг, но выглядит близко; для мощных ПК и флагманов.

const PRESETS: Array = [
	{ # 0 — НИЗКИЕ
		"id": "low", "name": "НИЗКИЕ", "tag": "LOW", "accent": Color(0.66, 0.74, 0.86),
		"short": "БЕЗ ТЕНЕЙ, SSAO И BLOOM · ПРОСТЫЕ ЧАСТИЦЫ (МЕНЬШЕ ДОЖДЯ, ДЫМА И ИСКР)",
		"shadows": false, "splits": 1, "atlas": 1024, "angular": 0.0, "blur": 1.0, "dist": 42.0,
		"ssao": false, "ssao_intensity": 0.0,
		"glow": false, "glow_intensity": 0.0, "glow_bloom": 0.0, "glow_threshold": 1.0,
		"glow_levels": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
		"fog": false, "fog_density": 0.0, "fog_aerial": 0.0, "fog_sun_scatter": 0.0,
		"puddles": false, "ssr": false, "ssil": false,
		"rain": 0.35, "particles": 0.4, "extra_fx": false,
	},
	{ # 1 — СРЕДНИЕ
		"id": "medium", "name": "СРЕДНИЕ", "tag": "MEDIUM", "accent": Color(0.3, 0.9, 1.0),
		"short": "МЯГКИЕ ТЕНИ, SSAO, BLOOM · БАЛАНС КАЧЕСТВА И СКОРОСТИ",
		"shadows": true, "splits": 2, "atlas": 2048, "angular": 2.2, "blur": 3.0, "dist": 56.0,
		"ssao": true, "ssao_intensity": 2.1,
		"glow": true, "glow_intensity": 0.8, "glow_bloom": 0.08, "glow_threshold": 1.0,
		"glow_levels": [0.0, 0.3, 0.9, 0.55, 0.25, 0.08, 0.0],
		"fog": false, "fog_density": 0.0, "fog_aerial": 0.0, "fog_sun_scatter": 0.0,
		"puddles": false, "ssr": false, "ssil": false,
		"rain": 1.0, "particles": 1.0, "extra_fx": false,
	},
	{ # 2 — ВЫСОКИЕ
		"id": "high", "name": "ВЫСОКИЕ", "tag": "HIGH", "accent": Color(1.0, 0.84, 0.3),
		"short": "+ ОТРАЖЕНИЯ В ЛУЖАХ, ТУМАН, МЯГКИЕ ТЕНИ 4 КАСКАДА, БОЛЬШЕ ЧАСТИЦ (+30%)",
		"shadows": true, "splits": 4, "atlas": 4096, "angular": 3.2, "blur": 4.0, "dist": 70.0,
		"ssao": true, "ssao_intensity": 2.5,
		"glow": true, "glow_intensity": 0.95, "glow_bloom": 0.14, "glow_threshold": 0.9,
		"glow_levels": [0.0, 0.35, 1.0, 0.75, 0.45, 0.22, 0.08],
		"fog": true, "fog_density": 0.0058, "fog_aerial": 0.3, "fog_sun_scatter": 0.12,
		"puddles": true, "ssr": false, "ssil": false,
		"rain": 1.3, "particles": 1.3, "extra_fx": true,
	},
	{ # 3 — УЛЬТРА (RTX)
		"id": "ultra", "name": "УЛЬТРА (RTX)", "tag": "ULTRA RTX", "accent": Color(1.0, 0.42, 0.78),
		"short": "+ SSR (ЭКРАННЫЕ ОТРАЖЕНИЯ), УСИЛЕННЫЙ BLOOM, ЛЁГКОЕ ГЛОБАЛЬНОЕ ОСВЕЩЕНИЕ (SSIL), ЧАСТИЦЫ +60%, ТУМАН ПЛОТНЕЕ. НЕ НАСТОЯЩИЙ РЕЙТРЕЙСИНГ, НО ВЫГЛЯДИТ БЛИЗКО; ДЛЯ МОЩНЫХ ПК И ФЛАГМАНОВ",
		"shadows": true, "splits": 4, "atlas": 4096, "angular": 4.0, "blur": 4.6, "dist": 82.0,
		"ssao": true, "ssao_intensity": 3.0,
		"glow": true, "glow_intensity": 1.05, "glow_bloom": 0.17, "glow_threshold": 0.88,
		"glow_levels": [0.0, 0.38, 1.0, 0.8, 0.52, 0.3, 0.15],
		"fog": true, "fog_density": 0.0072, "fog_aerial": 0.42, "fog_sun_scatter": 0.2,
		"puddles": true, "ssr": true, "ssil": true,
		"rain": 1.6, "particles": 1.6, "extra_fx": true,
	},
]

var quality := 1
## Forward+ (Vulkan): доступны SSAO, SSR, SSIL, туман и планарные отражения в лужах.
## В GL Compatibility / Mobile остаются только тени, Bloom, туман и частицы.
var supports_advanced := true
var renderer_name := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if RenderingServer.has_method("get_current_rendering_method"):
		renderer_name = str(RenderingServer.get_current_rendering_method())
	else:
		renderer_name = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	# В headless-прогонах автозагрузка тоже создаётся — считаем возможности по настройке проекта.
	if DisplayServer.get_name() == "headless":
		renderer_name = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", renderer_name))
	supports_advanced = renderer_name == "forward_plus"
	apply_viewport_scale()


## Масштаб внутреннего 3D-разрешения. На ПК — 1.0 (нативно); на Android/iOS 3D-картинка рендерится
## в пониженном разрешении и растягивается билинейно (интерфейс остаётся чётким): это главный выигрыш
## по fill-rate на мобильных GPU. НИЗКИЕ 0.68 · СРЕДНИЕ 0.78 · ВЫСОКИЕ 0.88 · УЛЬТРА 1.0.
func apply_viewport_scale() -> void:
	var loop := Engine.get_main_loop()
	if loop == null or not (loop is SceneTree):
		return
	var vp: Viewport = (loop as SceneTree).root
	if vp == null:
		return
	var mobile := OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	if not mobile:
		if not is_equal_approx(vp.scaling_3d_scale, 1.0):
			vp.scaling_3d_scale = 1.0
		return
	var scales := [0.68, 0.78, 0.88, 1.0]
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = float(scales[clampi(quality, 0, scales.size() - 1)])


func preset(level: int = -1) -> Dictionary:
	var l := quality if level < 0 else level
	return PRESETS[clampi(l, 0, PRESETS.size() - 1)]


func level_name(level: int = -1) -> String:
	return str(preset(level)["name"])


func set_quality(level: int) -> void:
	quality = clampi(level, 0, PRESETS.size() - 1)
	apply_viewport_scale()


func particle_mult() -> float:
	return float(preset()["particles"])


func extra_fx() -> bool:
	return bool(preset()["extra_fx"])


## Применяет пресет к окружению (WorldEnvironment.environment): Bloom, SSAO, туман, SSR, SSIL.
func apply_environment(env: Environment, level: int = -1) -> void:
	if env == null:
		return
	var p := preset(level)
	var adv := supports_advanced
	# --- Туман (High/Ultra) ---
	var fog_on: bool = bool(p["fog"])
	env.fog_enabled = fog_on
	env.volumetric_fog_enabled = false
	if fog_on:
		env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		env.fog_light_color = Color(0.42, 0.5, 0.62)
		env.fog_light_energy = 0.6
		env.fog_sun_scatter = float(p["fog_sun_scatter"])
		env.fog_density = float(p["fog_density"])
		env.fog_aerial_perspective = float(p["fog_aerial"])
		env.fog_sky_affect = 0.3
	# --- Bloom ---
	var glow_on: bool = bool(p["glow"])
	env.glow_enabled = glow_on
	if glow_on:
		env.glow_normalized = false
		env.glow_intensity = float(p["glow_intensity"])
		env.glow_strength = 1.05
		env.glow_bloom = float(p["glow_bloom"])
		env.glow_hdr_threshold = float(p["glow_threshold"])
		env.glow_hdr_scale = 1.7
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
		var lv: Array = p["glow_levels"]
		for gi in 7:
			env.set_glow_level(gi, float(lv[gi]))
	# --- SSAO (Medium+) ---
	var ssao_on: bool = bool(p["ssao"]) and adv
	env.ssao_enabled = ssao_on
	if ssao_on:
		env.ssao_radius = 1.6
		env.ssao_intensity = float(p["ssao_intensity"])
		env.ssao_power = 1.6
		env.ssao_detail = 0.5
		env.ssao_horizon = 0.06
		env.ssao_sharpness = 0.98
		env.ssao_light_affect = 0.3 if bool(p["ssil"]) else 0.2
		env.ssao_ao_channel_affect = 0.0
	# --- SSR: экранные отражения (только Ультра) ---
	var ssr_on: bool = bool(p["ssr"]) and adv
	env.ssr_enabled = ssr_on
	if ssr_on:
		env.ssr_max_steps = 56
		env.ssr_fade_in = 0.12
		env.ssr_fade_out = 1.8
		env.ssr_depth_tolerance = 0.26
	# --- SSIL: лёгкое глобальное освещение / отражённый свет (только Ультра) ---
	var ssil_on: bool = bool(p["ssil"]) and adv
	env.ssil_enabled = ssil_on
	if ssil_on:
		env.ssil_radius = 4.5
		env.ssil_intensity = 1.35
		env.ssil_sharpness = 0.96
		env.ssil_normal_rejection = 1.0
	env.sdfgi_enabled = false
	# На Ультре часть рассеянного света даёт SSIL, поэтому небо/ambient чуть приглушаем.
	env.ambient_light_energy = 0.78 if ssil_on else 0.9
	env.ambient_light_sky_contribution = 0.66 if ssil_on else 0.72


## Применяет пресет к солнцу/луне: тени вкл/выкл, мягкость, число каскадов, размер атласа теней.
func apply_sun(sun: DirectionalLight3D, level: int = -1) -> void:
	if sun == null:
		return
	var p := preset(level)
	var on: bool = bool(p["shadows"])
	sun.shadow_enabled = on
	if not on:
		return
	var splits := int(p["splits"])
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if splits >= 4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = float(p["dist"])
	sun.directional_shadow_split_1 = 0.08
	sun.directional_shadow_split_2 = 0.2
	sun.directional_shadow_split_3 = 0.45
	sun.directional_shadow_fade_start = 0.85
	sun.shadow_bias = 0.045
	sun.shadow_normal_bias = 1.4
	sun.shadow_blur = float(p["blur"])
	sun.shadow_opacity = 0.86
	sun.light_angular_distance = float(p["angular"])
	if DisplayServer.get_name() != "headless":
		RenderingServer.directional_shadow_atlas_set_size(int(p["atlas"]), true)


## Короткое описание активного пресета (для UI и логов).
func summary(level: int = -1) -> String:
	var p := preset(level)
	return "shadows=%s splits=%d atlas=%d ssao=%s glow=%s fog=%s puddles=%s ssr=%s ssil=%s rain=%.2f particles=%.2f renderer=%s adv=%s" % [
		str(p["shadows"]), int(p["splits"]), int(p["atlas"]), str(p["ssao"]), str(p["glow"]), str(p["fog"]),
		str(p["puddles"]), str(p["ssr"]), str(p["ssil"]), float(p["rain"]), float(p["particles"]), renderer_name, str(supports_advanced)]
