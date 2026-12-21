shader_type canvas_item;
render_mode unshaded;

// Full-screen ink-dissolve (mode 0) & crimson-eclipse (mode 1) scene wipe shader (GL Compatibility safe, zero NaN).
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float softness : hint_range(0.02, 0.45) = 0.18;
uniform vec4 ink_color : source_color = vec4(0.030, 0.026, 0.038, 1.0);
uniform vec4 edge_color : source_color = vec4(0.78, 0.56, 0.28, 1.0);
uniform vec4 eclipse_corona : source_color = vec4(0.88, 0.16, 0.20, 1.0);
uniform int mode = 0; // 0 = ink_dissolve, 1 = crimson_eclipse
uniform float aspect : hint_range(0.3, 3.0) = 0.5625;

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

float fbm(vec2 p) {
	float v = 0.0;
	v += 0.55 * vnoise(p);
	v += 0.30 * vnoise(p * 2.13 + vec2(1.7, 9.2));
	v += 0.15 * vnoise(p * 4.31 + vec2(8.3, 2.8));
	return v;
}

void fragment() {
	if (progress <= 0.001) {
		COLOR = vec4(0.0);
	} else if (mode == 1) {
		// Crimson Eclipse wipe: dark obsidian umbra + burning crimson-gold solar corona.
		vec2 p = UV - vec2(0.5, 0.46);
		p.x *= aspect;
		float dist = length(p);
		float ang = atan(p.y, p.x);
		float corona_noise = fbm(vec2(ang * 2.4 + progress * 1.6, dist * 5.0 - progress * 2.0));
		float field = clamp(dist * 1.18 + (corona_noise - 0.5) * 0.14, 0.0, 1.25);

		float s = max(softness * 0.72, 0.02);
		float cutoff = mix(-s, 1.25 + s, progress);
		float umbra = 1.0 - smoothstep(cutoff - s, cutoff + s, field);

		// Glowing blood-crimson corona hugging the eclipse frontier.
		float ring_band = exp(-pow((field - cutoff) / max(s * 0.85, 0.018), 2.0));
		float active_edge = smoothstep(0.02, 0.14, progress) * (1.0 - smoothstep(0.88, 1.0, progress));
		float corona = ring_band * active_edge * (0.72 + 0.52 * corona_noise);

		vec3 eclipse_umbra = vec3(0.025, 0.010, 0.016);
		vec3 col = mix(eclipse_umbra, eclipse_corona.rgb * 1.25, clamp(corona, 0.0, 1.0));
		float alpha = clamp(max(umbra, corona * 0.92), 0.0, 1.0);
		COLOR = vec4(col, ink_color.a * alpha);
	} else {
		// Gothic Ink-Dissolve wipe with wet capillary sepia/brass frontier bleed.
		float n = fbm(UV * vec2(4.2, 6.4));
		float radial = length((UV - vec2(0.5)) * vec2(0.9, 1.15));
		float field = mix(n, 1.0 - clamp(radial, 0.0, 1.0), 0.32);
		float s = max(softness, 0.02);
		float cutoff = mix(-s, 1.0 + s, progress);
		float alpha = 1.0 - smoothstep(cutoff - s, cutoff + s, field);

		float edge_band = smoothstep(cutoff - s * 1.15, cutoff, field) * (1.0 - smoothstep(cutoff, cutoff + s * 0.95, field));
		float edge_vis = edge_band * smoothstep(0.03, 0.15, progress) * (1.0 - smoothstep(0.85, 0.99, progress));
		vec3 col = mix(ink_color.rgb, edge_color.rgb, clamp(edge_vis * 0.55, 0.0, 0.65));
		COLOR = vec4(col, ink_color.a * clamp(alpha, 0.0, 1.0));
	}
}
