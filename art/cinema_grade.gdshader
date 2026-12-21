shader_type canvas_item;
// Lightweight GL Compatibility arthouse color-gel, selective monochrome-crimson,
// optical vignette, and stepped 35mm film-grain shader (1 screen tap total).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;

// 0=none, 1=crimson_ritual, 2=abyss_emerald, 3=carcosa_ochre,
// 4=noir_mono (selective crimson splash), 5=cold_fluorescent
uniform int gel_mode : hint_range(0, 5) = 0;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float grain_strength : hint_range(0.0, 0.25) = 0.045;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.36;
uniform float flicker_strength : hint_range(0.0, 0.15) = 0.025;
uniform float crimson_splash_boost : hint_range(0.0, 2.0) = 1.25;

varying vec4 v_tint;

void vertex() {
	v_tint = COLOR;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	if (strength <= 0.002 || v_tint.a <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		vec3 base = texture(screen_tex, SCREEN_UV).rgb;
		base = clamp(base, vec3(0.0), vec3(1.0));
		float luma = dot(base, vec3(0.2126, 0.7152, 0.0722));
		vec3 graded = base;

		if (gel_mode == 1) {
			// Argento (Suspiria) crimson_ritual: theatrical velvet crimson wash + deep plum blacks
			vec3 shadow_col = vec3(0.11, 0.015, 0.045);
			vec3 mid_col = vec3(0.82, 0.11, 0.19);
			vec3 hi_col = vec3(1.00, 0.62, 0.44);
			vec3 target = mix(shadow_col, mid_col, smoothstep(0.04, 0.55, luma));
			target = mix(target, hi_col, smoothstep(0.62, 0.98, luma));
			vec3 gel = mix(base * target * 2.15, target, 0.36);
			graded = clamp(mix(base, gel, 0.88), vec3(0.0), vec3(1.0));
			graded = clamp((graded - 0.5) * 1.12 + 0.48, vec3(0.0), vec3(1.0));
		} else if (gel_mode == 2) {
			// Eggers (The Lighthouse) / Innsmouth abyss_emerald: sea-salt verdigris & cold silver fog
			vec3 shadow_col = vec3(0.018, 0.055, 0.060);
			vec3 mid_col = vec3(0.09, 0.36, 0.34);
			vec3 hi_col = vec3(0.68, 0.86, 0.82);
			vec3 target = mix(shadow_col, mid_col, smoothstep(0.04, 0.56, luma));
			target = mix(target, hi_col, smoothstep(0.65, 0.99, luma));
			vec3 desat = mix(vec3(luma), base, 0.42);
			vec3 gel = mix(desat * target * 2.0, target, 0.34);
			graded = clamp(gel, vec3(0.0), vec3(1.0));
		} else if (gel_mode == 3) {
			// Ari Aster / King in Yellow carcosa_ochre: bruised shadow + feverish ochre-gold glaze
			vec3 shadow_col = vec3(0.075, 0.055, 0.025);
			vec3 mid_col = vec3(0.76, 0.56, 0.19);
			vec3 hi_col = vec3(1.00, 0.88, 0.58);
			vec3 target = mix(shadow_col, mid_col, smoothstep(0.05, 0.55, luma));
			target = mix(target, hi_col, smoothstep(0.64, 0.98, luma));
			vec3 gel = mix(base * target * 1.85, target, 0.32);
			graded = clamp(gel, vec3(0.0), vec3(1.0));
		} else if (gel_mode == 4) {
			// Stark high-contrast silver-gelatin noir_mono with selective crimson highlight preservation
			float noir = pow(max(clamp(luma, 0.0, 1.0), 0.0001), 0.88);
			noir = clamp((noir - 0.45) * 1.28 + 0.45, 0.0, 1.0);
			vec3 mono = vec3(noir * 0.97, noir * 0.96, noir * 0.99);
			float max_gb = max(base.g, base.b);
			float redness = base.r - max_gb;
			float red_sat = redness / max(base.r, 0.001);
			float red_mask = smoothstep(0.09, 0.28, redness) * smoothstep(0.22, 0.48, red_sat) * smoothstep(0.04, 0.22, luma);
			vec3 splash = vec3(clamp(base.r * crimson_splash_boost, 0.0, 1.0), base.g * 0.28, base.b * 0.30);
			graded = mix(mono, splash, red_mask);
		} else if (gel_mode == 5) {
			// Kiyoshi Kurosawa (Cure) cold_fluorescent: sickly pale cyan-slate institutional dread
			vec3 shadow_col = vec3(0.025, 0.042, 0.048);
			vec3 mid_col = vec3(0.28, 0.42, 0.41);
			vec3 hi_col = vec3(0.80, 0.92, 0.88);
			vec3 target = mix(shadow_col, mid_col, smoothstep(0.04, 0.58, luma));
			target = mix(target, hi_col, smoothstep(0.68, 0.99, luma));
			vec3 desat = mix(vec3(luma), base, 0.36);
			graded = clamp(mix(desat * target * 1.95, target, 0.28), vec3(0.0), vec3(1.0));
		}

		vec3 out_col = mix(base, graded, strength);

		// Subtle optical corner vignette (keeps center 76%+ crystal clear)
		vec2 vc = (SCREEN_UV - 0.5) * vec2(1.08, 1.0);
		float dist = length(vc);
		float vig = smoothstep(0.38, 0.88, dist) * vignette_strength * strength;
		out_col *= (1.0 - vig);

		// Calm 12fps 35mm organic film grain + smooth lamp breath (eliminates harsh 16Hz strobe flicker).
		float frame_t = mod(floor(TIME * 12.0), 1024.0);
		float grain = (hash21(FRAGCOORD.xy * 0.72 + vec2(frame_t * 17.3, frame_t * 31.7)) - 0.5) * 2.0;
		float grain_mask = grain_strength * 0.68 * strength * (0.65 + 0.35 * (1.0 - abs(luma * 2.0 - 1.0)));
		out_col += vec3(grain * grain_mask);

		float t_s = mod(TIME, 628.3185);
		float flk = (sin(t_s * 1.4) * 0.55 + sin(t_s * 2.3 + 1.2) * 0.45) * flicker_strength * 0.35 * strength;
		out_col *= (1.0 + flk);

		COLOR = vec4(clamp(out_col, vec3(0.0), vec3(1.0)) * v_tint.rgb, clamp(strength * 1.15, 0.0, 1.0) * v_tint.a);
	}
}
