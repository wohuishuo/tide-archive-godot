shader_type canvas_item;
render_mode unshaded;

// Crisp edge-only Sanity Madness vignette (ZERO screen_tex CA double-vision splitting!).
// Mounted on _stage_vfx_root strictly BELOW dialogue text & UI buttons.
// Center 75%+ remains strictly crystal-clear & untouched for comfortable mobile reading!
uniform float sanity_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float quality_level : hint_range(0.0, 2.0) = 2.0;

varying vec4 v_tint;

void vertex() {
	v_tint = COLOR;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float shadow_eye_glint(vec2 uv, vec2 pos, float t, float phase) {
	vec2 d = (uv - pos) * vec2(1.0, 2.1);
	float dist = length(d);
	float blink = smoothstep(0.15, 0.65, sin(t * 1.1 + phase));
	float iris = smoothstep(0.036, 0.012, dist) * blink;
	float pupil = 1.0 - smoothstep(0.005, 0.011, abs(d.x)) * smoothstep(0.025, 0.008, abs(d.y));
	return max(0.0, iris * pupil);
}

void fragment() {
	if (sanity_ratio > 0.65 || v_tint.a <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		float mild = clamp((0.65 - sanity_ratio) / 0.30, 0.0, 1.0);
		float severe = clamp((0.35 - sanity_ratio) / 0.35, 0.0, 1.0);

		vec2 uv = SCREEN_UV;
		vec2 centered = uv - vec2(0.5);
		float dist = length(centered * vec2(1.0, 0.78));

		// Safe-zone boundary strictly outside central 75%+ width.
		float safe_start = mix(0.40, 0.36, severe);
		float edge = smoothstep(safe_start, 0.66, dist);

		if (edge <= 0.002) {
			COLOR = vec4(0.0);
		} else {
			float angle = atan(centered.y, centered.x);
			// Exact seamless wrap at 200*PI prevents float precision drift.
			float t = mod(TIME, 628.3185);
			float breath = 0.5 + 0.5 * sin(t * (1.2 + severe * 1.2));
			// Smooth organic heartbeat pulse (zero harsh strobe spikes, safe pow base > 0).
			float beat = pow(max(0.0001, sin(t * 3.0)), 4.0) * 0.42 + pow(max(0.0001, sin(t * 3.0 - 0.55)), 4.0) * 0.24;
			float pulse = mix(breath * 0.34, beat, severe);

			float vein_n = vnoise(vec2(angle * 4.5 + sin(t * 0.15) * 0.6, dist * 7.5 - sin(t * 0.25) * 0.9));
			float vein_n2 = vnoise(vec2(angle * 9.0 - sin(t * 0.18) * 0.7, dist * 13.0 + sin(t * 0.20) * 0.8));
			float tendril = smoothstep(0.52 - severe * 0.18, 0.80, vein_n * 0.65 + vein_n2 * 0.35) * edge;

			float ink_alpha = edge * (mild * 0.22 + severe * 0.40 + pulse * (0.05 + severe * 0.12));
			ink_alpha += tendril * (0.14 * mild + 0.32 * severe);
			vec3 ink_col = mix(vec3(0.06, 0.015, 0.06), vec3(0.24, 0.015, 0.07), severe * 0.65 + tendril * 0.35);

			if (severe > 0.14 && quality_level >= 1.0) {
				float eyes = 0.0;
				eyes += shadow_eye_glint(uv, vec2(0.09, 0.14), t, 0.4);
				eyes += shadow_eye_glint(uv, vec2(0.91, 0.19), t, 2.1);
				eyes += shadow_eye_glint(uv, vec2(0.08, 0.85), t, 3.8);
				eyes += shadow_eye_glint(uv, vec2(0.92, 0.82), t, 5.2);
				float eye_amt = clamp(eyes * severe * 0.56, 0.0, 0.62);
				ink_col = mix(ink_col, vec3(0.92, 0.22, 0.34), eye_amt);
				ink_alpha = max(ink_alpha, eye_amt);
			}

			COLOR = vec4(ink_col * v_tint.rgb, clamp(ink_alpha, 0.0, 0.76) * v_tint.a);
		}
	}
}
