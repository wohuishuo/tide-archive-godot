shader_type canvas_item;
render_mode unshaded;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float softness : hint_range(0.02, 0.45) = 0.18;
uniform vec4 ink_color : source_color = vec4(0.035, 0.032, 0.045, 1.0);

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
	float n = fbm(UV * vec2(4.2, 6.4));
	float radial = length((UV - vec2(0.5)) * vec2(0.9, 1.15));
	float field = mix(n, 1.0 - clamp(radial, 0.0, 1.0), 0.32);
	float cutoff = mix(-softness, 1.0 + softness, progress);
	float alpha = 1.0 - smoothstep(cutoff - softness, cutoff + softness, field);
	COLOR = vec4(ink_color.rgb, ink_color.a * clamp(alpha, 0.0, 1.0));
}
