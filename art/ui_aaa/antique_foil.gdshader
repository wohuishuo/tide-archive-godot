shader_type canvas_item;
render_mode unshaded;

// Tide Archive — Luxury Anisotropic Brushed-Brass & Dark-Lacquer Foil Shader
// GL Compatibility safe, zero NaN, zero chromatic aberration, zero diagonal laser stripe.
// Designed for sculpted interactive buttons, title ribbons, and tarot choice plates.

uniform vec2 hover_uv = vec2(0.5, 0.36);
uniform float hover_amount : hint_range(0.0, 1.0) = 0.0;
uniform float press_amount : hint_range(0.0, 1.0) = 0.0;
uniform float foil_strength : hint_range(0.0, 1.5) = 0.62;
uniform float idle_breath : hint_range(0.0, 1.0) = 0.22;

uniform float sheen_radius : hint_range(0.12, 1.2) = 0.46;
uniform float anisotropy : hint_range(0.15, 0.95) = 0.38;
uniform float brush_angle : hint_range(-1.5708, 1.5708) = 0.0;
uniform float brush_density : hint_range(24.0, 240.0) = 112.0;
uniform float brush_strength : hint_range(0.0, 0.35) = 0.12;
uniform float plate_aspect : hint_range(0.25, 12.0) = 4.2;

uniform float rim_width_px : hint_range(1.0, 8.0) = 2.6;
uniform float rim_lift : hint_range(0.0, 1.5) = 0.88;
uniform float time_sec = 0.0;
uniform float time_scale : hint_range(0.0, 3.0) = 1.0;
uniform float overlay_only : hint_range(0.0, 1.0) = 0.0;

uniform vec4 brass_color : source_color = vec4(0.80, 0.65, 0.39, 1.0);
uniform vec4 lacquer_sheen_color : source_color = vec4(0.95, 0.84, 0.62, 1.0);
uniform vec4 rim_color : source_color = vec4(0.93, 0.74, 0.42, 1.0);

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

float brushed_grain(vec2 rot_uv, float density) {
	// Low-frequency smooth satin-brass striation (zero sub-pixel aliasing/shimmer on scroll).
	float eff_d = clamp(density * 0.14, 6.0, 20.0);
	float coarse = vnoise(vec2(rot_uv.x * 3.8, rot_uv.y * eff_d * 0.65)) - 0.5;
	float satin = sin(rot_uv.y * eff_d * 1.35) * 0.16;
	return coarse * 0.72 + satin;
}

void fragment() {
	float h_amt = clamp(hover_amount, 0.0, 1.0);
	float p_amt = clamp(press_amount, 0.0, 1.0);
	float f_str = max(foil_strength, 0.0);
	float i_breath = clamp(idle_breath, 0.0, 1.0);
	bool is_interactive = (h_amt > 0.005 || p_amt > 0.005);
	bool is_overlay = (overlay_only >= 0.5);

	// Zero-cost early-outs when overlay is inert or resting opacity is zero.
	if (v_tint.a <= 0.002 || (is_overlay && (f_str <= 0.002 || (!is_interactive && i_breath <= 0.002)))) {
		COLOR = vec4(0.0);
	} else {
		vec4 tex = texture(TEXTURE, UV);
		vec4 base = tex * v_tint;

		if (base.a <= 0.004) {
			COLOR = vec4(0.0);
		} else if (!is_overlay && (f_str <= 0.002 || (!is_interactive && i_breath <= 0.002))) {
			// Exact single-tap passthrough for non-overlay plates with no active sheen.
			COLOR = base;
		} else {
			// Mask out soft baked drop-shadow pixels so sheen & rim hug ONLY the solid sculpted plate!
			float solid_mask = smoothstep(0.70, 0.94, tex.a);
			if (is_overlay && solid_mask <= 0.002) {
				COLOR = vec4(0.0);
			} else {
				// Exact harmonic wrap at 200*PI prevents float precision drift with zero seam pop.
				float t = mod(time_sec + TIME * time_scale, 628.3185);
				float asp = max(plate_aspect, 0.25);

				float ca = cos(brush_angle);
				float sa = sin(brush_angle);

				// 1. Satin brushed-brass micro-grain (skipped at idle on overlays for zero scroll shimmer & 4x less ALU).
				float grain = 0.0;
				float micro_sheen = 1.0;
				if (is_interactive || !is_overlay) {
					vec2 centered = (UV - vec2(0.5)) * vec2(asp, 1.0);
					vec2 grain_uv = vec2(
						centered.x * ca + centered.y * sa,
						-centered.x * sa + centered.y * ca
					);
					grain = brushed_grain(grain_uv, max(brush_density, 24.0));
					micro_sheen = clamp(0.92 + grain * 0.32, 0.72, 1.18);
				}

				// 2. Soft localized anisotropic sheen pool (slow meditative lantern breath, zero strobe/flash).
				vec2 idle_pos = vec2(
					0.5 + 0.14 * sin(t * 0.25),
					0.36 + 0.05 * sin(t * 0.15 + 1.1)
				);
				float idle_pulse = i_breath * (0.38 + 0.14 * sin(t * 0.30 + 0.4));

				vec2 rx_ry_wide = vec2(
					max(sheen_radius * asp * 0.92, 0.22),
					max(sheen_radius * 0.86, 0.18)
				);
				vec2 inv_wide2 = vec2(1.0) / max(rx_ry_wide * rx_ry_wide, vec2(0.0001));

				// Idle candle pool
				vec2 di = (UV - idle_pos) * vec2(asp, 1.0);
				vec2 ri = vec2(di.x * ca + di.y * sa, -di.x * sa + di.y * ca);
				float idle_lobe = exp(-dot(ri * ri, inv_wide2)) * idle_pulse;

				// Hover / focus localized pool (evaluated only while hovered/focused/pressed).
				float hover_core = 0.0;
				float hover_wide = 0.0;
				if (is_interactive) {
					vec2 rx_ry_core = vec2(
						max(sheen_radius * asp * 0.56, 0.10),
						max(sheen_radius * anisotropy, 0.09)
					);
					vec2 inv_core2 = vec2(1.0) / max(rx_ry_core * rx_ry_core, vec2(0.0001));
					vec2 focus = clamp(hover_uv, vec2(0.0), vec2(1.0));
					vec2 dh = (UV - focus) * vec2(asp, 1.0);
					vec2 rh = vec2(dh.x * ca + dh.y * sa, -dh.x * sa + dh.y * ca);
					hover_core = exp(-dot(rh * rh, inv_core2)) * h_amt;
					hover_wide = exp(-dot(rh * rh, inv_wide2)) * h_amt;
				}

				// 3. Silhouette-aware rim detection: 4 neighbor texture taps ONLY during hover/press (saves 5x bandwidth at rest!).
				float uv_edge = min(min(UV.x, 1.0 - UV.x) * asp, min(UV.y, 1.0 - UV.y));
				float uv_rim = 1.0 - smoothstep(0.0, 0.11, uv_edge);
				float rim_mask = uv_rim * 0.22 * solid_mask;
				if (is_interactive) {
					float is_real_tex = step(max(TEXTURE_PIXEL_SIZE.x, TEXTURE_PIXEL_SIZE.y), 0.12);
					vec2 px_off = TEXTURE_PIXEL_SIZE * max(rim_width_px, 0.5);
					float a_l = texture(TEXTURE, clamp(UV - vec2(px_off.x, 0.0), vec2(0.0), vec2(1.0))).a;
					float a_r = texture(TEXTURE, clamp(UV + vec2(px_off.x, 0.0), vec2(0.0), vec2(1.0))).a;
					float a_u = texture(TEXTURE, clamp(UV - vec2(0.0, px_off.y), vec2(0.0), vec2(1.0))).a;
					float a_d = texture(TEXTURE, clamp(UV + vec2(0.0, px_off.y), vec2(0.0), vec2(1.0))).a;
					float min_a = min(min(a_l, a_r), min(a_u, a_d));
					float min_solid = smoothstep(0.70, 0.94, min_a);
					float alpha_rim = clamp((solid_mask - min_solid) * 1.45, 0.0, 1.0) * is_real_tex;
					rim_mask = mix(uv_rim * 0.42, max(alpha_rim, uv_rim * 0.18), is_real_tex) * solid_mask;
				}

				float upper_bias = mix(0.45 + 0.55 * (1.0 - UV.y), 1.0, p_amt);
				float rim_intensity = rim_mask * rim_lift * upper_bias * (0.08 + 0.34 * h_amt + 0.68 * p_amt);

				// 4. Separate brass/filigree response from dark obsidian lacquer, with highlight headroom roll-off.
				float luma = dot(base.rgb, vec3(0.299, 0.587, 0.114));
				float warm_chroma = max(0.0, (base.r + base.g * 0.52) - base.b * 1.32);
				float metal_mask = clamp(
					smoothstep(0.20, 0.68, luma) * 0.68 + smoothstep(0.05, 0.24, warm_chroma) * 0.56,
					0.0,
					1.0
				);
				float headroom = clamp(1.0 - luma * 0.56, 0.28, 1.0);
				float response = mix(mix(0.44, 1.0, metal_mask) * headroom, 0.68, overlay_only);

				float grain_delta = grain * brush_strength * 0.55 * (0.35 + 0.65 * metal_mask) * (0.55 + 0.45 * h_amt + 0.25 * idle_lobe) * solid_mask;

				// Compose subtle warm brushed-brass foil reflection (zero strobe, zero white glare).
				vec3 foil_col = brass_color.rgb * ((idle_lobe * 0.13 + hover_wide * 0.22) * micro_sheen * response);
				foil_col += lacquer_sheen_color.rgb * (hover_core * 0.19 * micro_sheen * mix(0.52, 1.0, metal_mask) * headroom);
				foil_col += rim_color.rgb * rim_intensity * (0.42 + 0.14 * micro_sheen);
				foil_col *= f_str * solid_mask;

				vec3 plate_rgb = base.rgb;
				float press_recess = 1.0 - p_amt * solid_mask * (1.0 - rim_mask * 0.88) * 0.18;
				plate_rgb = plate_rgb * press_recess + vec3(grain_delta * f_str * 0.42);
				plate_rgb += foil_col * (vec3(1.0) - plate_rgb * 0.36);

				vec3 ov_rgb = clamp(foil_col * 1.08, vec3(0.0), vec3(1.0)) * v_tint.rgb;
				float ov_peak = max(max(ov_rgb.r, ov_rgb.g), ov_rgb.b);
				float ov_a = clamp(ov_peak * 0.78, 0.0, 0.48) * solid_mask * v_tint.a;

				vec3 out_rgb = mix(plate_rgb, ov_rgb, overlay_only);
				float out_a = mix(base.a, ov_a, overlay_only);
				COLOR = (out_a <= 0.002) ? vec4(0.0) : vec4(clamp(out_rgb, vec3(0.0), vec3(1.0)), clamp(out_a, 0.0, 1.0));
			}
		}
	}
}
