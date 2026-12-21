shader_type canvas_item;
render_mode unshaded;

// Stage-layer Combat & Tactical VFX shader (GL Compatibility / GLES3 safe, zero texture taps, zero NaN).
// Renders strictly BELOW UI panels/buttons over the monster/stage.
// vfx_kind: 0=gun/shotgun, 1=slash, 2=monster_claw, 3=heal, 4=spell_impact, 5=crit, 6=fumble
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform int vfx_kind = 0;
uniform vec2 center_uv = vec2(0.5, 0.32);
uniform float aspect : hint_range(0.3, 3.0) = 0.5625;
uniform vec4 primary_color : source_color = vec4(1.0, 0.86, 0.52, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.88, 0.18, 0.22, 1.0);

varying vec4 v_tint;

void vertex() {
	v_tint = COLOR;
}

float sd_segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.00001), 0.0, 1.0);
	return length(pa - ba * h);
}

void fragment() {
	if (progress <= 0.002 || progress >= 0.998 || v_tint.a <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		vec2 p = UV - center_uv;
		p.x *= max(aspect, 0.25);
		float r = length(p);
		float angle = atan(p.y, p.x);

		vec3 col = vec3(0.0);
		float alpha = 0.0;

		if (vfx_kind == 0) {
			// Gun / shotgun muzzle flash: scorching white-hot center core + sharp star burst + shock ring + smoke puff glow.
			float burst_env = 1.0 - smoothstep(0.04, 0.52, progress);
			float spike_a = pow(max(0.0001, cos(angle * 4.0 + 0.35)), 6.0);
			float spike_b = pow(max(0.0001, cos(angle * 9.0 - 0.65)), 8.0) * 0.78;
			float ray_len = (0.105 + spike_a * 0.135 + spike_b * 0.085) * mix(0.65, 1.38, smoothstep(0.0, 0.20, progress));
			float flash = smoothstep(ray_len, 0.007, r) * burst_env;
			float hot_core = smoothstep(0.044, 0.006, r) * (1.0 - smoothstep(0.02, 0.36, progress));
			float core_halo = exp(-r * 22.0) * (1.0 - smoothstep(0.0, 0.34, progress));
			float ring_r = mix(0.03, 0.26, smoothstep(0.0, 0.92, progress));
			float d_ring = (r - ring_r) / 0.010;
			float ring = exp(-(d_ring * d_ring)) * (1.0 - progress) * 0.80;
			vec2 sm_p = p - vec2(0.0, -progress * 0.08);
			float smoke = exp(-length(sm_p) * 8.5) * smoothstep(0.08, 0.35, progress) * (1.0 - smoothstep(0.45, 1.0, progress)) * 0.32;

			col = mix(vec3(0.45, 0.42, 0.40), secondary_color.rgb, clamp(flash + ring, 0.0, 1.0));
			col = mix(col, primary_color.rgb, clamp(flash * 0.78 + ring * 0.35 + core_halo * 0.45, 0.0, 1.0));
			col = mix(col, vec3(1.0, 0.99, 0.94), clamp(hot_core * 1.15 + core_halo * 0.62, 0.0, 1.0));
			alpha = clamp(flash * 0.92 + core_halo * 0.96 + hot_core * 1.0 + ring * 0.78 + smoke, 0.0, 0.98);

		} else if (vfx_kind == 1) {
			// Luminous high-velocity curved crimson-silver crescent blade trail.
			float sweep = smoothstep(0.0, 0.40, progress);
			float fade = 1.0 - smoothstep(0.32, 1.0, progress);
			float rot = 0.62;
			float cr = cos(rot);
			float sr = sin(rot);
			vec2 rp = vec2(p.x * cr - p.y * sr, p.x * sr + p.y * cr);

			float arc_y = rp.y - (rp.x * rp.x * 2.2 - 0.04);
			float head = mix(-0.28, 0.28, sweep);
			float along = smoothstep(head - 0.36, head - 0.02, rp.x) * (1.0 - smoothstep(head - 0.01, head + 0.038, rp.x));
			float taper = max(0.0, 1.0 - abs(rp.x) / 0.28);
			float thick = mix(0.003, 0.020, taper) * mix(1.0, 0.42, progress);
			float core_line = smoothstep(thick, thick * 0.14, abs(arc_y)) * along * fade;
			float glow = exp(-abs(arc_y) * 52.0) * along * fade * 0.80;
			float echo_y = rp.y + 0.026 - (rp.x * rp.x * 1.9 - 0.028);
			float echo = smoothstep(0.008, 0.001, abs(echo_y)) * along * fade * 0.62;

			col = mix(secondary_color.rgb, primary_color.rgb, clamp(glow * 0.72 + echo * 0.85, 0.0, 1.0));
			col = mix(col, vec3(1.0, 0.98, 0.96), clamp(core_line * 0.92, 0.0, 1.0));
			alpha = clamp((core_line + glow + echo) * 0.94, 0.0, 0.95);

		} else if (vfx_kind == 2) {
			// Three clearly separated tapered diagonal crimson monster claw-rip gouges.
			float fade = 1.0 - smoothstep(0.42, 1.0, progress);
			float total_core = 0.0;
			float total_glow = 0.0;
			for (int i = 0; i < 3; i++) {
				float fi = float(i) - 1.0;
				float delay = float(i) * 0.07;
				float local_p = clamp((progress - delay) / 0.50, 0.0, 1.0);
				if (local_p <= 0.001) {
					continue;
				}
				vec2 a = vec2(-0.18 + fi * 0.088, -0.15 - fi * 0.048);
				vec2 b_full = vec2(0.16 + fi * 0.088, 0.18 - fi * 0.048);
				vec2 b = mix(a, b_full, smoothstep(0.0, 0.62, local_p));
				vec2 pa = p - a;
				vec2 ba = b - a;
				float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.00001), 0.0, 1.0);
				float d = length(pa - ba * h);
				float taper = sin(h * 3.14159265);
				float w = mix(0.0022, 0.0135, taper) * (1.0 - progress * 0.30);
				total_core += smoothstep(w, w * 0.18, d) * fade;
				total_glow += exp(-d * 68.0) * taper * fade * 0.58;
			}
			float hit_halo = exp(-r * 10.5) * (1.0 - smoothstep(0.0, 0.45, progress)) * 0.28;
			col = mix(vec3(0.50, 0.02, 0.06), secondary_color.rgb, clamp(total_glow, 0.0, 1.0));
			col = mix(col, primary_color.rgb, clamp(total_core * 0.88, 0.0, 0.94));
			alpha = clamp((total_core + total_glow + hit_halo) * 0.94, 0.0, 0.95);

		} else if (vfx_kind == 3) {
			// Restorative pale-gold / emerald healing motes & concentric ring pulse.
			float env = smoothstep(0.0, 0.18, progress) * (1.0 - smoothstep(0.56, 1.0, progress));
			float ring_r = mix(0.04, 0.22, smoothstep(0.0, 0.92, progress));
			float da = (r - ring_r) / 0.010;
			float db = (r - ring_r * 0.68) / 0.006;
			float ring_a = exp(-(da * da)) * env * 0.85;
			float ring_b = exp(-(db * db)) * env * 0.58;
			vec2 sp = p + vec2(0.0, progress * 0.07);
			float cross_h = smoothstep(0.006, 0.001, abs(sp.y)) * smoothstep(0.09, 0.01, abs(sp.x));
			float cross_v = smoothstep(0.006, 0.001, abs(sp.x)) * smoothstep(0.115, 0.01, abs(sp.y));
			float gleam = (cross_h + cross_v) * env * 0.88;
			float glow = exp(-r * 10.5) * env * 0.34;

			col = mix(primary_color.rgb, secondary_color.rgb, clamp(ring_b * 0.6 + gleam * 0.45, 0.0, 1.0));
			col = mix(col, vec3(0.95, 1.0, 0.94), clamp(gleam * 0.58, 0.0, 0.62));
			alpha = clamp((ring_a + ring_b + gleam + glow) * 0.84, 0.0, 0.85);

		} else if (vfx_kind == 4) {
			// Spell impact diamond burst + rotating rune shockwave.
			float env = smoothstep(0.0, 0.12, progress) * (1.0 - smoothstep(0.46, 1.0, progress));
			float d_diam = abs(p.x) + abs(p.y);
			float wave_r = mix(0.04, 0.29, smoothstep(0.0, 0.95, progress));
			float dw = (r - wave_r) / 0.011;
			float dd = (d_diam - wave_r * 0.84) / 0.010;
			float wave = exp(-(dw * dw)) * (1.0 - progress) * 0.88;
			float diamond = exp(-(dd * dd)) * env * 0.82;
			float spark = exp(-r * 20.0) * (1.0 - smoothstep(0.0, 0.38, progress)) * 0.78;

			col = mix(secondary_color.rgb, primary_color.rgb, clamp(wave * 0.7 + diamond * 0.6, 0.0, 1.0));
			col = mix(col, vec3(1.0, 0.96, 0.88), clamp(spark * 0.88, 0.0, 0.88));
			alpha = clamp((wave + diamond + spark) * 0.88, 0.0, 0.90);

		} else if (vfx_kind == 5) {
			// CRITICAL golden starburst rays + double expanding shockwave.
			float env = smoothstep(0.0, 0.08, progress) * (1.0 - smoothstep(0.40, 1.0, progress));
			float rays = pow(max(0.0001, cos(angle * 6.0 + progress * 0.8)), 10.0) + 0.55 * pow(max(0.0001, cos(angle * 12.0 - progress * 0.6)), 12.0);
			float star = smoothstep(0.28 + rays * 0.16, 0.02, r) * rays * env;
			float d1 = (r - mix(0.03, 0.32, progress)) / 0.012;
			float d2 = (r - mix(0.01, 0.21, progress)) / 0.008;
			float w1 = exp(-(d1 * d1)) * (1.0 - progress);
			float w2 = exp(-(d2 * d2)) * (1.0 - progress) * 0.80;
			float core = exp(-r * 16.0) * env;
			col = mix(secondary_color.rgb, primary_color.rgb, clamp(star + w1 * 0.7, 0.0, 1.0));
			col = mix(col, vec3(1.0, 0.98, 0.90), clamp(core * 0.95, 0.0, 1.0));
			alpha = clamp((star * 0.88 + w1 * 0.82 + w2 * 0.65 + core * 0.90), 0.0, 0.94);

		} else {
			// FUMBLE crimson cracked-lens outer edge impact (center stays clear!).
			float fade = 1.0 - smoothstep(0.45, 1.0, progress);
			vec2 cp = UV - vec2(0.5);
			float c_dist = length(cp * vec2(1.0, 0.82));
			float outer_mask = smoothstep(0.28, 0.56, c_dist);
			float cracks = 0.0;
			for (int i = 0; i < 6; i++) {
				float ang = float(i) * 1.047 + 0.32;
				vec2 a = vec2(cos(ang), sin(ang)) * 0.62;
				vec2 mid = vec2(cos(ang + 0.10), sin(ang + 0.10)) * 0.42;
				vec2 b = vec2(cos(ang - 0.06), sin(ang - 0.06)) * mix(0.58, 0.26, smoothstep(0.0, 0.35, progress));
				float d = min(sd_segment(cp, a, mid), sd_segment(cp, mid, b));
				cracks += smoothstep(0.008, 0.001, d);
			}
			float rim = outer_mask * (0.48 + cracks * 0.65) * fade;
			col = mix(vec3(0.42, 0.02, 0.06), primary_color.rgb, clamp(cracks * 0.85, 0.0, 1.0));
			alpha = clamp(rim * 0.88, 0.0, 0.88);
		}

		COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)) * v_tint.rgb, alpha * v_tint.a);
	}
}
