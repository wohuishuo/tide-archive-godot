shader_type canvas_item;
render_mode unshaded;

// Soft layered god-ray / dust-shaft volumetric fog overlay (GL Compatibility safe, zero NaN).
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 fog_color : source_color = vec4(0.64, 0.76, 0.75, 1.0);
uniform vec4 ray_color : source_color = vec4(0.95, 0.76, 0.48, 1.0);
uniform float fog_density : hint_range(0.0, 1.0) = 0.46;
uniform float ray_strength : hint_range(0.0, 1.0) = 0.38;
uniform vec2 ray_origin = vec2(0.52, -0.14);
uniform float ray_angle : hint_range(-1.2, 1.2) = 0.24;
uniform float drift_speed : hint_range(0.0, 2.0) = 0.24;
uniform vec2 parallax_offset = vec2(0.0, 0.0);
uniform float quality_level : hint_range(0.0, 2.0) = 2.0;

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fog_fbm(vec2 p, float q) {
	float v = 0.58 * vnoise(p);
	v += 0.28 * vnoise(p * 2.07 + vec2(3.1, 7.4));
	if (q >= 1.5) {
		v += 0.14 * vnoise(p * 4.19 + vec2(9.2, 2.6));
	}
	return v;
}

void fragment() {
	if (intensity <= 0.002 || quality_level < 0.5) {
		COLOR = vec4(0.0);
	} else {
		float t = TIME * drift_speed;
		vec2 p_off = clamp(parallax_offset, vec2(-1.0), vec2(1.0));
		vec2 uv = UV + p_off * vec2(0.035, 0.018);

		// 1. Layered drifting volumetric fog banks (far & near strata).
		vec2 fog_uv1 = vec2(uv.x * 2.8 - t * 0.32, uv.y * 2.0 + sin(t * 0.35) * 0.08);
		vec2 fog_uv2 = vec2(uv.x * 4.4 + t * 0.18 + p_off.x * 0.06, uv.y * 3.1 - t * 0.05);
		float bank_far = fog_fbm(fog_uv1, quality_level);
		float bank_near = vnoise(fog_uv2);

		float vertical_fog = smoothstep(0.16, 0.96, UV.y) * (1.0 - smoothstep(0.92, 1.0, UV.y) * 0.25);
		float fog_alpha = clamp((bank_far * 0.68 + bank_near * 0.32) * vertical_fog * fog_density, 0.0, 0.55);

		// 2. Diagonal god-rays / volumetric dust shafts from upper source.
		vec2 to_uv = uv - ray_origin;
		float dist = max(length(to_uv), 0.001);
		float ang = atan(to_uv.x, max(to_uv.y, 0.04)) - ray_angle;
		float shaft_coord = ang * 6.5 + t * 0.22;
		float shaft_wave = 0.5 + 0.5 * sin(shaft_coord * 3.1 + sin(shaft_coord * 1.4 - t * 0.4));
		float shaft_noise = vnoise(vec2(ang * 5.2 + t * 0.14, dist * 1.8 - t * 0.20));
		float shaft_cone = exp(-ang * ang * 2.4);
		float shaft_fade = smoothstep(1.32, 0.08, dist) * smoothstep(0.0, 0.18, UV.y);
		float rays = pow(max(shaft_wave * 0.55 + shaft_noise * 0.45, 0.0), 1.6) * shaft_cone * shaft_fade * ray_strength;

		// Subtle drifting dust motes illuminated inside light shafts on high tier.
		float dust = 0.0;
		if (quality_level >= 1.5 && ray_strength > 0.05) {
			vec2 dust_cell = uv * vec2(18.0, 26.0) + vec2(-t * 0.45, -t * 0.30);
			float d_val = vnoise(dust_cell);
			dust = smoothstep(0.76, 0.96, d_val) * rays * 0.85;
		}

		vec3 col = fog_color.rgb * fog_alpha + ray_color.rgb * (rays * 0.62 + dust * 0.55);
		float total_alpha = clamp((fog_alpha * 0.42 + rays * 0.34 + dust * 0.22) * intensity, 0.0, 0.52);
		vec3 safe_rgb = col / max(fog_alpha + rays * 0.62 + dust * 0.55, 0.001);
		COLOR = vec4(safe_rgb, total_alpha);
	}
}
