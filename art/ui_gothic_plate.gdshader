shader_type canvas_item;
render_mode unshaded;

// Tide Archive v5.4 Architectural Dark-Gothic Chamfered Plate Shader (GL Compatibility safe, zero NaN).
// Replaces rounded StyleBoxFlat web boxes with sharp 45-deg octagonal bevels, fine obsidian-linen
// micro-grain, recessed inner double-hairline engraving, corner diamonds, optional left accent bar,
// and animated diagonal metallic light sheen.

uniform vec2 plate_size = vec2(320.0, 84.0);
uniform float chamfer_px : hint_range(0.0, 36.0) = 10.0;

uniform vec4 fill_top : source_color = vec4(0.095, 0.088, 0.125, 0.96);
uniform vec4 fill_bottom : source_color = vec4(0.048, 0.045, 0.068, 0.98);
uniform vec4 border_color : source_color = vec4(0.76, 0.65, 0.44, 0.58);
uniform vec4 accent_color : source_color = vec4(0.78, 0.20, 0.26, 0.92);

uniform float left_bar_width : hint_range(0.0, 16.0) = 0.0;
uniform float grain_strength : hint_range(0.0, 0.25) = 0.065;
uniform float sheen_pos : hint_range(-1.0, 2.0) = -0.8;
uniform float hover_glow : hint_range(0.0, 1.0) = 0.0;
uniform float pressed_mix : hint_range(0.0, 1.0) = 0.0;

varying vec4 v_tint;

void vertex() {
	v_tint = COLOR;
}

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.56);
	return fract(p.x * p.y);
}

float sd_chamfer_box(vec2 p, vec2 half_s, float c) {
	vec2 q = abs(p);
	float box_d = max(q.x - half_s.x, q.y - half_s.y);
	float cham_d = (q.x + q.y - (half_s.x + half_s.y - c)) * 0.70710678;
	return max(box_d, cham_d);
}

void fragment() {
	if (v_tint.a <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		vec2 sz = max(plate_size, vec2(4.0));
		vec2 p = (UV - 0.5) * sz;
		vec2 half_s = sz * 0.5;
		float c = clamp(chamfer_px, 0.0, min(half_s.x, half_s.y) * 0.48);

		float sd = sd_chamfer_box(p, half_s - vec2(0.5), c);
		float outer_a = 1.0 - smoothstep(-0.6, 0.75, sd);
		if (outer_a <= 0.004) {
			COLOR = vec4(0.0);
		} else {
			// 1. Directional vertical velvet/obsidian slate fill + smooth linen micro-grain
			float v_grad = clamp(UV.y, 0.0, 1.0);
			vec4 base_fill = mix(fill_top, fill_bottom, v_grad);
			vec3 col = base_fill.rgb;
			float a = base_fill.a;

			// Anti-aliased weave frequency (avoids Nyquist shimmer on scroll/resize).
			float weave_h = sin(UV.y * sz.y * 0.38) * 0.5 + 0.5;
			float weave_v = sin(UV.x * sz.x * 0.32) * 0.5 + 0.5;
			float grain = (hash21(floor(UV * sz * 0.55)) - 0.5) * 0.75 + (weave_h * 0.5 + weave_v * 0.5 - 0.5) * 0.25;
			col += vec3(grain * grain_strength * 0.48);

			// Subtle recessed edge darkening (carved slate bevel)
			float edge_ao = smoothstep(-14.0, -1.0, sd);
			col *= mix(1.0, 0.72, edge_ao * 0.45);

			// Top subtle bevel specular line
			float top_spec = (1.0 - smoothstep(0.5, 2.2, UV.y * sz.y)) * (1.0 - smoothstep(-2.0, 0.0, sd));
			col += mix(border_color.rgb, vec3(1.0, 0.96, 0.88), 0.35) * top_spec * 0.22;

			// 2. Optional crisp left accent blade
			if (left_bar_width > 0.4) {
				float px_x = UV.x * sz.x;
				float bar_m = 1.0 - smoothstep(left_bar_width - 0.4, left_bar_width + 0.6, px_x);
				float bar_glow = exp(-max(0.0, px_x - left_bar_width) * 0.09) * 0.22;
				col = mix(col, accent_color.rgb, bar_m * accent_color.a);
				col += accent_color.rgb * bar_glow * accent_color.a;
			}

			// 3. Diagonal metallic sheen sweep (safe d*d instead of pow(negative, 2.0) NaN!)
			if (sheen_pos > -0.6 && sheen_pos < 1.6) {
				float diag = UV.x * 0.82 + UV.y * 0.38;
				float db = (diag - sheen_pos) / 0.13;
				float df = (diag - (sheen_pos + 0.055)) / 0.025;
				float band = exp(-(db * db));
				float fine = exp(-(df * df));
				vec3 sheen_col = mix(border_color.rgb, vec3(1.0, 0.95, 0.84), 0.58);
				col += sheen_col * (band * 0.15 + fine * 0.22) * (0.65 + 0.35 * hover_glow);
			}

			// 4. Hover lift & tactile press darkening
			if (hover_glow > 0.005) {
				float rim_lift = smoothstep(-10.0, -1.0, sd);
				col += mix(border_color.rgb, accent_color.rgb, 0.35) * (0.06 + rim_lift * 0.18) * hover_glow;
			}
			if (pressed_mix > 0.005) {
				col = mix(col, col * vec3(0.68, 0.64, 0.70), pressed_mix);
			}

			// 5. Recessed inner engraved double-hairline frame + tiny corner diamond accents
			if (min(sz.x, sz.y) >= 40.0) {
				float inset = 5.5;
				float sd_in = sd_chamfer_box(p, half_s - vec2(inset), max(1.5, c - inset * 0.55));
				float hair_in = (1.0 - smoothstep(0.0, 0.95, abs(sd_in))) * 0.42;
				col = mix(col, mix(border_color.rgb, vec3(1.0, 0.95, 0.85), 0.25), hair_in * border_color.a);

				if (c >= 6.0 && min(sz.x, sz.y) >= 52.0) {
					vec2 corner_anchor = vec2(half_s.x - max(c * 0.92, 10.0), half_s.y - max(c * 0.92, 10.0));
					vec2 dc = abs(abs(p) - corner_anchor);
					float dia = dc.x + dc.y;
					float dia_m = (1.0 - smoothstep(1.3, 2.2, dia)) * (0.55 + 0.45 * hover_glow);
					col = mix(col, mix(border_color.rgb, accent_color.rgb, 0.28), dia_m * min(1.0, border_color.a * 1.4));
				}
			}

			// 6. Crisp outer machined metallic bevel stroke
			float rim_band = 1.0 - smoothstep(0.0, 1.35, abs(sd + 0.65));
			vec3 rim_rgb = mix(border_color.rgb, vec3(1.0, 0.94, 0.82), hover_glow * 0.38);
			float rim_a = clamp(border_color.a * (1.0 + hover_glow * 0.45), 0.0, 1.0);
			col = mix(col, rim_rgb, rim_band * rim_a);
			a = max(a, rim_band * rim_a);

			COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)) * v_tint.rgb, clamp(a * outer_a * v_tint.a, 0.0, 1.0));
		}
	}
}
