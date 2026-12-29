shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Планарное отражение для лужи (пресеты ВЫСОКИЕ / УЛЬТРА).
// Текстура — рендер зеркальной камеры из WaterReflection (scripts/water_reflection.gd),
// mirror_vp — её матрица вида-проекции: по мировым координатам фрагмента вычисляется
// экранная точка отражения, лёгкая рябь искажает её, френель усиливает отражение к краям.

uniform sampler2D reflection_tex : source_color, filter_linear, repeat_disable;
uniform mat4 mirror_vp = mat4(1.0);
uniform float reflection_strength : hint_range(0.0, 2.0) = 0.0;
uniform float ripple : hint_range(0.0, 0.03) = 0.0045;
uniform vec3 deep_color : source_color = vec3(0.012, 0.022, 0.042);
// Холодный оттенок отражения: вода чуть приглушает и «синит» отражённый свет.
uniform vec3 reflection_tint = vec3(0.78, 0.86, 1.0);

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 c = mirror_vp * vec4(wp, 1.0);
	vec2 uv = c.xy / max(abs(c.w), 0.0001) * vec2(0.5, -0.5) + vec2(0.5);
	uv += vec2(sin(wp.z * 7.5 + TIME * 1.6), cos(wp.x * 6.5 + TIME * 1.2)) * ripple;
	uv = clamp(uv, vec2(0.003), vec2(0.997));
	vec3 refl = texture(reflection_tex, uv).rgb;
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = mix(0.45, 1.0, pow(1.0 - ndv, 3.0));
	ALBEDO = deep_color;
	METALLIC = 0.15;
	ROUGHNESS = 0.16;
	SPECULAR = 0.65;
	EMISSION = refl * reflection_strength * fres * reflection_tint;
}
