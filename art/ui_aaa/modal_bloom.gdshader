shader_type canvas_item;
render_mode unshaded;

// Tide Archive AAA UI — Cinematic Ink-Bloom & Aged Archival Parchment Reveal Shader
// Owner: ui-fx-3 | Target: Godot 4.7.2 (GL Compatibility safe, zero NaN, p95 < 20ms)
// Usage: Attach to modal folio frames, dossiers, case overlays, TextureRect, ColorRect, or CanvasGroup.
// Drives an organic radial sumi-ink spread mask via reveal_01 (0.0 = hidden, 1.0 = exact true-RGB passthrough)
// with a dampened capillary ink-soak halo, subtle aged-vellum scorch rim, and faint golden-ember burn frontier.
// Strict compliance: captures v_tint in vertex() (ZERO COLOR * COLOR squaring), zero diagonal white glare,
// zero chromatic aberration over text.

uniform float reveal_01 : hint_range(0.0, 1.0) = 1.0;
uniform vec2 bloom_center = vec2(0.5, 0.5);
uniform float aspect : hint_range(0.25, 4.0) = 0.75;
uniform float noise_scale : hint_range(1.0, 12.0) = 5.2;
uniform float edge_softness : hint_range(0.01, 0.25) = 0.044;
uniform float ember_width : hint_range(0.005, 0.16) = 0.028;
uniform float ember_intensity : hint_range(0.0, 2.0) = 0.92;
uniform float scorch_width : hint_range(0.0, 0.25) = 0.088;
uniform float grain_amount : hint_range(0.0, 0.30) = 0.085;
uniform float ink_bleed : hint_range(0.0, 1.0) = 0.68;
uniform float time_speed : hint_range(0.0, 4.0) = 1.0;
uniform vec4 ink_color : source_color = vec4(0.051, 0.047, 0.067, 1.0);
uniform vec4 ember_color : source_color = vec4(0.89, 0.67, 0.34, 1.0);
uniform vec4 char_color : source_color = vec4(0.36, 0.09, 0.07, 1.0);

varying vec4 v_tint;

void vertex() {
	v_tint = COLOR;
}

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

float fbm2(vec2 p) {
	float v = 0.0;
	v += 0.64 * vnoise(p);
	v += 0.36 * vnoise(p * 2.07 + vec2(1.7, 9.2));
	return v;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV) * v_tint;

	if (reveal_01 <= 0.001) {
		COLOR = vec4(0.0);
	} else if (reveal_01 >= 0.999) {
		// Exact passthrough when resting open: zero tint shift, zero noise cost.
		COLOR = base;
	} else {
		float safe_aspect = max(aspect, 0.25);
		vec2 rel = UV - bloom_center;
		vec2 p = vec2(rel.x * safe_aspect, rel.y);

		// Normalize distance so 1.0 always reaches the farthest corner regardless of center/aspect.
		float far_x = max(abs(bloom_center.x), abs(1.0 - bloom_center.x)) * safe_aspect;
		float far_y = max(abs(bloom_center.y), abs(1.0 - bloom_center.y));
		float max_r = max(length(vec2(far_x, far_y)), 0.1);
		float dist_norm = length(p) / max_r;

		// Two-stage domain-warped organic sumi-ink & fibrous parchment tear contour (fast GLES path).
		float n_scale = max(noise_scale, 1.0);
		vec2 np = p * n_scale;
		float warp_x = vnoise(np * 0.90 + vec2(3.1, 7.4)) - 0.5;
		float warp_y = vnoise(np * 0.90 + vec2(11.7, 2.3)) - 0.5;
		vec2 warped = np + vec2(warp_x, warp_y) * 1.05;

		float n_macro = fbm2(warped);
		float n_fine = vnoise(warped * 3.85 + vec2(4.2, 1.9));
		float ink_org = (n_macro - 0.5) * 0.34 + (n_fine - 0.5) * 0.14;

		float field = dist_norm + ink_org;
		float s = max(edge_softness, 0.01);
		float sw = max(scorch_width, 0.005);
		float ew = max(ember_width, 0.005);
		float cutoff = mix(-0.18 - s, 1.18 + s, reveal_01);
		float d_front = cutoff - field;

		// Early-out deeply revealed interior & fully unrevealed exterior (saves ~9 vnoise/px!).
		if (d_front > max(sw * 2.4, max(s * 2.5, ew * 3.2))) {
			COLOR = base;
		} else if (d_front < -max(s * 2.8, ew * 2.6)) {
			COLOR = vec4(0.0);
		} else {
			float n_micro = vnoise(warped * 8.20 + vec2(1.3, 6.7));
			float mask = 1.0 - smoothstep(cutoff - s * 0.75, cutoff + s * 0.32, field);
			float ink_outer = 1.0 - smoothstep(cutoff - s * 0.10, cutoff + s * 2.55, field);
			float ink_band = ink_outer * smoothstep(cutoff - s * 1.20, cutoff + s * 0.18, field);
			float tendril = smoothstep(0.30, 0.85, n_fine * 0.65 + n_micro * 0.35);
			float ink_wisp = ink_band * (0.28 + 0.72 * tendril) * clamp(ink_bleed, 0.0, 1.0);

			float edge_vis = smoothstep(0.015, 0.09, reveal_01) * (1.0 - smoothstep(0.84, 0.965, reveal_01));
			vec3 col = base.rgb;

			// Subtle woven archival paper tooth & warm sepia scorch localized just inside the frontier.
			float sd = clamp(max(d_front, 0.0) / sw, 0.0, 8.0);
			float scorch_band = exp(-min(sd * sqrt(sd), 48.0)) * smoothstep(-s * 0.35, s * 0.25, d_front) * edge_vis;
			if (scorch_band > 0.004) {
				float fiber_h = vnoise(vec2(UV.x * 16.0, UV.y * 64.0));
				float paper_tooth = (fiber_h - 0.5) * grain_amount;
				vec3 sepia_scorch = mix(ink_color.rgb, vec3(0.24, 0.17, 0.11), 0.56) + vec3(paper_tooth * 0.90, paper_tooth * 0.74, paper_tooth * 0.54);
				col = mix(col, sepia_scorch, clamp(scorch_band * (0.48 + 0.34 * n_fine), 0.0, 0.80));
			}

			// Deep sumi-ink bleed darkening in the translucent outer feather lip.
			float outer_ink_mix = clamp(ink_wisp * (1.0 - mask * 0.78) * 0.95, 0.0, 1.0);
			col = mix(col, ink_color.rgb, outer_ink_mix * edge_vis);

			// Narrow oxblood char seam hugging the inner side of the burn line.
			float c_d = clamp((d_front - ew * 0.52) / max(ew * 0.78, 0.005), -8.0, 8.0);
			float char_band = exp(-min(c_d * c_d, 48.0)) * edge_vis;
			col = mix(col, mix(ink_color.rgb, char_color.rgb, 0.76), clamp(char_band * 0.54 * (0.55 + 0.45 * n_macro), 0.0, 0.68));

			// Compute golden-ember burn filament & sparks strictly near the frontier.
			float mote_dot = 0.0;
			if (edge_vis > 0.004 && d_front > -ew * 2.6 && d_front < ew * 3.0) {
				float t = mod(TIME * time_speed, 628.3185);
				float ember_n = fbm2(warped * 3.10 + vec2(t * 0.24, -t * 0.20));
				float filament_break = smoothstep(0.26, 0.74, ember_n);
				float spark_n = vnoise(warped * 9.5 + vec2(-t * 0.45, t * 0.36));
				float sparks = smoothstep(0.68, 0.92, spark_n);
				// Gentle warm candle glow instead of harsh strobe flicker.
				float flicker = 0.90 + 0.10 * sin(t * 2.5 + ember_n * 6.0);

				float rc_d = clamp((d_front - ew * 0.04) / max(ew * 0.18, 0.0025), -8.0, 8.0);
				float rg_d = clamp((d_front - ew * 0.10) / max(ew * 0.82, 0.006), -8.0, 8.0);
				float rim_core = exp(-min(rc_d * rc_d, 48.0));
				float rim_glow = exp(-min(rg_d * rg_d, 48.0));
				float ember_amt = (rim_core * (0.35 + 1.05 * filament_break) + rim_glow * 0.17 * (0.45 + 0.55 * filament_break) + rim_core * sparks * 0.85) * flicker * edge_vis;

				vec3 hot_gold = mix(ember_color.rgb, vec3(1.0, 0.93, 0.72), clamp(rim_core * sparks * 0.88 + rim_core * 0.18, 0.0, 0.92));
				col += hot_gold * ember_amt * clamp(ember_intensity, 0.0, 2.0) * 0.90;

				float ahead_d = clamp((d_front + ew * 0.75) / max(ew * 0.95, 0.006), -8.0, 8.0);
				float mote_band = exp(-min(ahead_d * ahead_d, 48.0)) * edge_vis;
				float mote_n = vnoise(warped * 12.0 + vec2(t * 0.30, -t * 0.50));
				mote_dot = smoothstep(0.84, 0.96, mote_n) * mote_band * clamp(ember_intensity, 0.0, 2.0);
				col += vec3(0.98, 0.82, 0.52) * mote_dot * 0.85;

				float halo_kiss = rim_glow * ink_wisp * edge_vis * 0.16 * clamp(ember_intensity, 0.0, 2.0);
				col += ember_color.rgb * halo_kiss;
			}

			float mask_a = clamp(max(max(mask, ink_wisp * 0.80 * edge_vis), mote_dot * 0.85), 0.0, 1.0);
			COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), clamp(base.a * mask_a, 0.0, 1.0));
		}
	}
}
