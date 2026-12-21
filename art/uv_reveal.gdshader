shader_type canvas_item;
render_mode unshaded;

// Tide Archive v5.5 Interactive Lantern / UV Spotlight Reveal Shader (GL Compatibility safe, zero NaN).
// Dragging across aged vellum stationery casts either a warm oil-lantern keylight (mode=1)
// or an eerie violet-cyan UV fluorescence beam (mode=2), smoothly revealing hidden Mythos blood-ink
// or secret cipher marginalia baked into hidden_tex!

uniform sampler2D hidden_tex : hint_default_transparent, filter_linear;
uniform float has_hidden_tex : hint_range(0.0, 1.0) = 0.0;

uniform vec2 rect_size = vec2(920.0, 620.0);
uniform vec2 light_uv = vec2(0.50, 0.50);
uniform float light_radius : hint_range(0.05, 0.65) = 0.23;
uniform float light_softness : hint_range(0.02, 0.40) = 0.14;
// 0 = ambient normal view (dim marginalia hidden), 1 = warm amber oil lantern, 2 = violet UV beam
uniform int lens_mode = 2;
uniform float lens_intensity : hint_range(0.0, 1.5) = 1.0;
uniform float time_sec = 0.0;

varying vec4 v_tint;

void vertex() {
	v_tint = COLOR;
}

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 41.23);
	return fract(p.x * p.y);
}

void fragment() {
	if (v_tint.a <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		float t = mod(time_sec, 628.3185);
		vec2 uv = UV;
		float aspect = max(rect_size.x, 1.0) / max(rect_size.y, 1.0);
		vec2 diff = (uv - light_uv) * vec2(aspect, 1.0);
		float dist = length(diff);

		// Gentle warm oil-lantern sway vs steady UV tube (zero buzz/strobe flicker).
		float flicker = (lens_mode == 1)
			? (0.975 + 0.025 * sin(t * 2.8) * cos(t * 1.7))
			: (0.99 + 0.01 * sin(t * 2.1));
		float eff_r = light_radius * flicker;
		float beam = (lens_mode > 0) ? (1.0 - smoothstep(max(0.01, eff_r - light_softness), eff_r, dist)) : 0.0;
		beam = clamp(beam * lens_intensity, 0.0, 1.0);

		// 1. Aged dark-vellum stationery base with organic paper grain & subtle scorched vignette
		vec3 paper_hi = vec3(0.145, 0.125, 0.105);
		vec3 paper_lo = vec3(0.082, 0.070, 0.062);
		float radial_v = length((uv - vec2(0.5, 0.48)) * vec2(1.05, 0.96));
		float grain = (hash21(floor(uv * rect_size * 0.65)) - 0.5) * 0.040;
		float fibers = sin(uv.y * min(rect_size.y, 400.0) * 0.35 + sin(uv.x * 12.0) * 1.1) * 0.006;
		vec3 col = mix(paper_hi, paper_lo, clamp(radial_v * 0.95, 0.0, 1.0)) + vec3(grain + fibers);

		// Subtle ruled archival ledger lines across parchment
		float line_y = abs(fract(uv.y * 14.0) - 0.5);
		float ruled = (1.0 - smoothstep(0.0, 0.022, line_y)) * smoothstep(0.06, 0.14, uv.x) * smoothstep(0.94, 0.86, uv.x) * smoothstep(0.14, 0.24, uv.y) * smoothstep(0.92, 0.82, uv.y);
		col = mix(col, vec3(0.32, 0.27, 0.20), ruled * 0.22);

		// 2. Spotlight illumination pool over stationery (safe d*d instead of pow(negative, 2.0) NaN!)
		if (lens_mode == 1) {
			col *= mix(0.68, 1.48, beam);
			col += vec3(0.28, 0.16, 0.05) * beam * beam * 0.95;
			float rd = (dist - eff_r * 0.88) / 0.035;
			float ring = exp(-(rd * rd));
			col += vec3(0.36, 0.22, 0.08) * ring * 0.22;
		} else if (lens_mode == 2) {
			col *= mix(0.64, 1.24, beam);
			col += vec3(0.14, 0.06, 0.28) * beam * 0.92;
			float rd = (dist - eff_r * 0.88) / 0.030;
			float ring = exp(-(rd * rd));
			col += vec3(0.36, 0.24, 0.72) * ring * 0.34;
		}

		// 3. Reveal hidden Mythos blood-ink / UV cipher annotations strictly inside the beam!
		if (has_hidden_tex > 0.5) {
			vec4 h_tex = texture(hidden_tex, uv);
			float h_a = h_tex.a;
			if (h_a > 0.01) {
				float rev_alpha = mix(0.045, 1.0, smoothstep(0.08, 0.62, beam));
				vec3 glow_ink = (lens_mode == 1)
					? vec3(0.95, 0.28, 0.22)
					: vec3(0.56, 0.94, 1.00);
				float bloom_pulse = 0.92 + 0.08 * sin(t * 2.2 + uv.x * 6.0);
				vec3 ink_col = mix(h_tex.rgb, glow_ink, 0.65) * (0.9 + 0.6 * beam) * bloom_pulse;
				col = mix(col, ink_col, h_a * rev_alpha);
				col += glow_ink * h_a * beam * 0.26 * bloom_pulse;
			}
		}

		COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)) * v_tint.rgb, v_tint.a);
	}
}
