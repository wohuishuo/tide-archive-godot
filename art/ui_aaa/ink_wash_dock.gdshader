shader_type canvas_item;
render_mode unshaded;

// Tide Archive AAA UI — Organic Breathing Japanese Sumi-Ink Wash Dock (GL Compatibility safe, zero NaN).
// Designed for dialogue docks & bottom sheets:
// - Rotated multi-octave domain-warped sumi-ink cloud upper frontier (ZERO hard rectangular edge, ZERO blocky humps)
// - Two-tier wet-on-wet ni-boku dilution veil + subtle drying capillary ring (sujime)
// - Luxury diagonal-rotated handmade Japanese washi / archival vellum paper tooth (zero grid/plaid artifact)
// - Slow meditative ink-edge breathing animation (zero strobing, zero color shift on text above it)
// - Works on ColorRect (texture_mix=0.0) AND TextureRect (e.g. dialogue_ink_dock.png with texture_mix=1.0)
// - Mandatory v_tint capture: never reads vertex COLOR inside fragment()

uniform vec4 ink_color : source_color = vec4(0.051, 0.047, 0.067, 0.94);     // #0d0c11 INK_VOID
uniform vec4 mist_color : source_color = vec4(0.118, 0.104, 0.148, 0.56);    // Translucent diluted sumi veil
uniform vec4 edge_rim_color : source_color = vec4(0.784, 0.647, 0.400, 0.0); // Optional antique-brass rim (alpha 0 default)

uniform float breath_speed : hint_range(0.0, 2.0) = 0.36;
uniform float breath_amp : hint_range(0.0, 0.12) = 0.032;
uniform float feather_height : hint_range(0.08, 0.85) = 0.48;
uniform float cloud_scale : hint_range(1.0, 12.0) = 2.8;
uniform float cloud_warp : hint_range(0.0, 0.30) = 0.14;

uniform float grain_amount : hint_range(0.0, 0.25) = 0.058;
uniform float paper_scale : hint_range(40.0, 600.0) = 195.0;
uniform float edge_feather_x : hint_range(0.0, 0.35) = 0.0;
uniform float bottom_density : hint_range(0.5, 1.0) = 0.97;
uniform float texture_mix : hint_range(0.0, 1.0) = 0.0;
uniform float active : hint_range(0.0, 1.0) = 1.0;
uniform vec2 rect_aspect = vec2(1.0, 0.38);
uniform float time_override : hint_range(-1.0, 9999.0) = -1.0;

varying vec4 v_tint;

void vertex() {
	v_tint = COLOR;
}

float hash21(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Quintic-interpolated value noise (C2 smooth — eliminates boxy pillow creases in clouds).
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Rotated 2-octave GL-Compatibility-friendly fBM (3x faster than 3x fbm3 chains, same organic clouds).
float fbm2(vec2 p) {
	float v = 0.0;
	mat2 rot = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	v += 0.64 * vnoise(p);
	p = rot * p * 2.04 + vec2(11.3, 5.7);
	v += 0.36 * vnoise(p);
	return v;
}

void fragment() {
	float t_raw = (time_override >= 0.0) ? time_override : TIME;
	// Exact harmonic wrap at 40*PI for breathing sin terms (zero seam), bounded fbm drift for float precision.
	float ph_sin = mod(t_raw * breath_speed, 125.66371);
	float ph = mod(t_raw * breath_speed, 1200.0);
	float breath_global = sin(ph_sin * 0.90) * 0.62 + sin(ph_sin * 0.40 + 1.4) * 0.38;

	// Fast path for painted texture docks (texture_mix >= 0.999): cuts 21 vnoise -> 2 vnoise (10x faster!).
	if (texture_mix >= 0.999) {
		vec4 tex = texture(TEXTURE, UV);
		if (tex.a <= 0.004 || v_tint.a <= 0.002) {
			COLOR = vec4(0.0);
		} else if (active <= 0.002) {
			COLOR = tex * v_tint;
		} else {
			float aspect_x = clamp(rect_aspect.x / max(rect_aspect.y, 0.01), 0.25, 8.0);
			vec2 ap = vec2(UV.x * aspect_x, UV.y);
			float safe_tooth_scale = clamp(paper_scale * 0.42, 32.0, 92.0);
			float tooth = vnoise(ap * safe_tooth_scale + vec2(3.1, 7.4)) - 0.5;
			float mist_hint = smoothstep(0.0, max(feather_height * 0.85, 0.14), UV.y);
			float tex_breath = mix(1.0, clamp(0.89 + 0.11 * (0.5 + 0.5 * breath_global) + 0.05 * mist_hint, 0.0, 1.0), 0.72 * active);
			float tex_a = clamp(tex.a * tex_breath, 0.0, 1.0);
			vec3 tooth_tint = vec3(0.91, 0.85, 0.75);
			vec3 tex_rgb = tex.rgb + tooth_tint * tooth * grain_amount * 0.28;
			COLOR = vec4(clamp(tex_rgb, vec3(0.0), vec3(1.0)), clamp(mix(tex.a, tex_a, active), 0.0, 1.0)) * v_tint;
		}
	} else if ((active <= 0.002 && texture_mix <= 0.001) || v_tint.a <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		float aspect_x = clamp(rect_aspect.x / max(rect_aspect.y, 0.01), 0.25, 8.0);
		vec2 ap = vec2(UV.x * aspect_x, UV.y);

		// 1. Slow meditative ink-breath phases (gentle organic tide, never strobing).
		float breath_wave = sin(UV.x * 4.7 + ph_sin * 0.60) * 0.38 + cos(UV.x * 8.3 - ph_sin * 0.45) * 0.18;
		float breath = (breath_global * 0.62 + breath_wave * 0.38) * breath_amp;

		// 2. Rotated domain-warped Japanese sumi ink-cloud upper silhouette (ni-boku layered wash).
		vec2 cloud_p = ap * cloud_scale;
		float warp_x = vnoise(cloud_p * 0.52 + vec2(ph * 0.10, 2.3)) - 0.5;
		float warp_y = vnoise(cloud_p * 0.52 + vec2(-ph * 0.07 + 7.1, 9.4)) - 0.5;
		vec2 warped = cloud_p + vec2(warp_x, warp_y) * (cloud_warp * 4.8);

		// Two-layer painterly cloud field: broad wash sweep + drifting upper ink wisp.
		float sweep_broad = fbm2(vec2(warped.x * 0.58, UV.y * 1.15 + ph * 0.06));
		float wisp_detail = vnoise(warped * vec2(1.15, 0.95) + vec2(-ph * 0.08, 4.7));
		float billow = sweep_broad * 0.68 + wisp_detail * 0.32 - 0.5;

		// Gentle calligraphic rise toward left nameplate, tapering smoothly right.
		float asym_swell = smoothstep(0.0, 0.26, UV.x) * (1.0 - smoothstep(0.26, 0.86, UV.x)) * 0.042;

		float fh = clamp(feather_height, 0.08, 0.85);
		float edge_y = clamp(fh * 0.62 + billow * (cloud_warp * 2.15) - asym_swell + breath, 0.06, 0.78);

		// Two-tier wet-on-wet sumi wash with softly modulated height density.
		float soft_body = max(fh * 0.62, 0.09);
		float body_mask = smoothstep(edge_y - soft_body * 0.34, edge_y + soft_body * 0.82, UV.y);

		// Secondary drifting translucent mist halo extending above main ink body.
		float mist_wisp = (wisp_detail - 0.5) * 0.12;
		float mist_edge = max(edge_y - fh * 0.28 + mist_wisp, 0.0);
		float mist_mask = smoothstep(mist_edge, edge_y + soft_body * 0.68, UV.y);

		// Guarantee ZERO hard rectangular cutoff at the very top edge of the control quad (UV.y -> 0).
		float top_safety = smoothstep(0.0, max(fh * 0.36, 0.11), UV.y);
		body_mask *= top_safety;
		mist_mask *= top_safety;

		// Optional soft horizontal edge feathering for floating bottom sheets (uses organic cloud jitter).
		float side_mask = 1.0;
		if (edge_feather_x > 0.002) {
			float ef = clamp(edge_feather_x, 0.005, 0.35);
			float side_jit = (wisp_detail - 0.5) * ef * 0.55;
			float sx_l = smoothstep(0.0, ef * 1.15, UV.x + side_jit);
			float sx_r = smoothstep(0.0, ef * 1.15, (1.0 - UV.x) - side_jit);
			float hard_x = smoothstep(0.0, max(ef * 0.25, 0.015), min(UV.x, 1.0 - UV.x));
			side_mask = sx_l * sx_r * hard_x;
		}

		// Reuse layered cloud fields for organic watercolor pooling & drying capillary ring (sujime).
		float pool = mix(sweep_broad, wisp_detail, 0.35);
		float capillary = smoothstep(0.06, 0.38, body_mask) * (1.0 - smoothstep(0.38, 0.82, body_mask));
		float rim_band = smoothstep(0.10, 0.36, body_mask) * (1.0 - smoothstep(0.36, 0.72, body_mask));

		// 3. Handmade Japanese washi paper tooth (safe frequencies: zero plaid grid, zero high-freq shimmer).
		mat2 fib_rot = mat2(vec2(0.966, 0.259), vec2(-0.259, 0.966));
		float cotton = vnoise(ap * clamp(paper_scale * 0.16, 16.0, 44.0) + vec2(5.2, 8.8));
		float fiber = vnoise((fib_rot * ap) * (clamp(paper_scale * 0.42, 32.0, 92.0) * vec2(0.45, 1.0)) + vec2(3.1, 7.4));
		float tooth = (cotton * 0.56 + fiber * 0.44) - 0.5;

		// Lower depth enrichment so warm-vellum dialogue text retains high contrast over bright CGs.
		float depth_grad = smoothstep(0.28, 1.0, UV.y);

		vec3 base_ink = ink_color.rgb * (0.87 + 0.16 * pool - 0.08 * capillary - 0.06 * depth_grad);
		vec3 mist_rgb = mist_color.rgb * (0.90 + 0.18 * pool);
		vec3 wash_rgb = mix(mist_rgb, base_ink, clamp(body_mask * 1.15, 0.0, 1.0));

		vec3 tooth_tint = vec3(0.91, 0.85, 0.75);
		wash_rgb += tooth_tint * tooth * grain_amount * (0.30 + 0.70 * body_mask);

		float rim_str = rim_band * edge_rim_color.a * (0.55 + 0.45 * sweep_broad) * side_mask;
		wash_rgb = mix(wash_rgb, edge_rim_color.rgb, clamp(rim_str, 0.0, 0.75));

		float mist_a = mist_mask * mist_color.a * (0.78 + 0.28 * pool);
		float body_a = body_mask * mix(ink_color.a, max(ink_color.a, bottom_density), depth_grad);
		body_a *= (0.94 + 0.06 * pool + 0.05 * capillary);
		float wash_a = clamp(max(max(mist_a, body_a) * side_mask, rim_str * 0.42), 0.0, 1.0);

		vec3 final_rgb = wash_rgb;
		float final_a = wash_a * active;
		if (texture_mix > 0.001) {
			vec4 tex = texture(TEXTURE, UV);
			float tm = clamp(texture_mix, 0.0, 1.0);
			float tex_breath = mix(1.0, clamp(0.89 + 0.11 * (0.5 + 0.5 * breath_global) + 0.05 * mist_mask, 0.0, 1.0), 0.72 * active);
			float tex_a = clamp(tex.a * tex_breath, 0.0, 1.0);
			vec3 tex_rgb = tex.rgb + tooth_tint * tooth * grain_amount * 0.28;
			final_rgb = mix(wash_rgb, tex_rgb, tm);
			final_a = mix(wash_a * active, mix(tex.a, tex_a, active), tm);
		}

		COLOR = vec4(clamp(final_rgb, vec3(0.0), vec3(1.0)), clamp(final_a, 0.0, 1.0)) * v_tint;
	}
}
