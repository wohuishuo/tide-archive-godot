shader_type canvas_item;
render_mode unshaded;

// Tide Archive v5.4 Diegetic Liquid / Mercury Glass Vial Gauge (GL Compatibility safe, zero NaN).
// Renders a chamfered dark-iron recessed vial with animated meniscus wave, luminous internal shimmer,
// delayed white-gold damage drain trail (Dark Souls / Arknights), 25% glass ticks & danger pulse.

uniform vec2 gauge_size = vec2(220.0, 18.0);
uniform float chamfer_px : hint_range(0.0, 16.0) = 5.0;

uniform float fill_ratio : hint_range(0.0, 1.0) = 0.78;
uniform float trail_ratio : hint_range(0.0, 1.0) = 0.90;

uniform vec4 liquid_color : source_color = vec4(0.72, 0.12, 0.18, 1.0);
uniform vec4 glow_color : source_color = vec4(1.00, 0.42, 0.36, 1.0);
uniform vec4 empty_color : source_color = vec4(0.04, 0.038, 0.055, 0.94);
uniform vec4 frame_color : source_color = vec4(0.74, 0.62, 0.40, 0.78);
uniform float pulse_danger : hint_range(0.0, 1.0) = 0.0;
uniform float time_sec = 0.0;

varying vec4 v_tint;

void vertex() {
	v_tint = COLOR;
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
		float t = mod(time_sec, 628.3185);
		vec2 sz = max(gauge_size, vec2(12.0, 6.0));
		vec2 p = (UV - 0.5) * sz;
		vec2 half_s = sz * 0.5;
		float c = clamp(chamfer_px, 0.0, min(half_s.x, half_s.y) * 0.75);

		float sd_out = sd_chamfer_box(p, half_s - vec2(0.5), c);
		float outer_a = 1.0 - smoothstep(-0.6, 0.75, sd_out);
		if (outer_a <= 0.004) {
			COLOR = vec4(0.0);
		} else {
			float border_t = clamp(min(sz.y * 0.16, 2.6), 1.4, 3.0);
			float sd_in = sd_chamfer_box(p, half_s - vec2(border_t), max(1.0, c - border_t * 0.55));
			float inside = 1.0 - smoothstep(-0.5, 0.6, sd_in);

			// Frame metal housing (calm danger pulse instead of harsh 8.5 rad/s strobe)
			vec3 iron = mix(vec3(0.11, 0.10, 0.12), vec3(0.24, 0.21, 0.18), 1.0 - UV.y);
			float danger_beat = 0.5 + 0.5 * sin(t * 3.8);
			vec3 frame_rgb = mix(iron, frame_color.rgb, 0.52);
			frame_rgb = mix(frame_rgb, glow_color.rgb, pulse_danger * danger_beat * 0.48);

			// Inner dark recessed glass tube
			vec2 in_uv = clamp((p + half_s - vec2(border_t)) / max(sz - vec2(border_t * 2.0), vec2(1.0)), vec2(0.0), vec2(1.0));
			vec3 tube = empty_color.rgb * mix(0.62, 1.05, sin(in_uv.y * 3.14159));

			// Delayed damage drain trail (pale bone-gold shimmer)
			float trail_f = clamp(max(fill_ratio, trail_ratio), 0.0, 1.0);
			float in_trail = smoothstep(trail_f + 0.008, trail_f - 0.004, in_uv.x);
			vec3 trail_col = mix(vec3(0.88, 0.76, 0.58), vec3(1.0, 0.96, 0.88), 0.35);
			tube = mix(tube, trail_col, in_trail * 0.82);

			// Animated liquid meniscus wave + swirling internal fluid shimmer
			float wave = sin(in_uv.y * 12.0 - t * 4.2) * 0.008 + cos(in_uv.y * 6.0 + t * 2.8) * 0.005;
			float f_edge = clamp(fill_ratio, 0.0, 1.0) + ((fill_ratio > 0.02 && fill_ratio < 0.98) ? wave : 0.0);
			float in_liq = smoothstep(f_edge + 0.006, f_edge - 0.006, in_uv.x);

			if (in_liq > 0.005) {
				float flow = sin(in_uv.x * 24.0 - t * 3.0 + in_uv.y * 4.0) * 0.5 + 0.5;
				float flow2 = sin(in_uv.x * 11.0 + t * 1.8 - in_uv.y * 7.0) * 0.5 + 0.5;
				float cyl_depth = mix(0.58, 1.18, sin(clamp(in_uv.y, 0.0, 1.0) * 3.14159));
				vec3 liq = liquid_color.rgb * cyl_depth + glow_color.rgb * (flow * 0.14 + flow2 * 0.08);
				// Crisp glowing meniscus crest (safe d*d instead of pow(negative, 2.0) NaN!)
				float dm = (in_uv.x - f_edge) / 0.018;
				float meniscus = exp(-(dm * dm)) * step(0.02, fill_ratio);
				liq += mix(glow_color.rgb, vec3(1.0, 0.97, 0.92), 0.55) * meniscus * 0.95;
				liq += glow_color.rgb * pulse_danger * danger_beat * 0.30;
				tube = mix(tube, liq, in_liq);
			}

			// Etched 25% glass graduation ticks
			float tick_m = 0.0;
			for (int i = 1; i <= 3; i++) {
				float tx = float(i) * 0.25;
				float td = abs(in_uv.x - tx);
				tick_m = max(tick_m, (1.0 - smoothstep(0.002, 0.006, td)) * smoothstep(0.45, 0.98, in_uv.y));
			}
			tube = mix(tube, vec3(0.95, 0.90, 0.78), tick_m * 0.42);

			// Curved specular glass sheen (safe d*d instead of pow(negative, 2.0) NaN!)
			float dg = (in_uv.y - 0.24) / 0.11;
			float glass_glint = exp(-(dg * dg)) * 0.22;
			tube += vec3(0.95, 0.97, 1.0) * glass_glint;

			vec3 col = mix(frame_rgb, tube, inside);
			float rim_o = 1.0 - smoothstep(0.0, 1.15, abs(sd_out + 0.55));
			col = mix(col, mix(frame_color.rgb, vec3(1.0, 0.94, 0.80), 0.24), rim_o * frame_color.a);

			COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)) * v_tint.rgb, clamp(outer_a * v_tint.a, 0.0, 1.0));
		}
	}
}
