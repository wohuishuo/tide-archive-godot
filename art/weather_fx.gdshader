shader_type canvas_item;
render_mode unshaded;

// Procedural multi-layer atmospheric weather & lighting shader (GL Compatibility safe, zero texture taps, zero NaN).
// weather_mode: 0=none, 1=harbor_storm(rain), 2=blizzard(snow), 3=abyss(underwater), 4=candle_ritual(embers), 5=western_dust
uniform int weather_mode = 0;
uniform float intensity : hint_range(0.0, 1.0) = 0.85;
uniform float lightning : hint_range(0.0, 1.0) = 0.0;
uniform float aspect : hint_range(0.3, 3.0) = 0.5625;
uniform float quality_level : hint_range(0.0, 2.0) = 2.0;
uniform vec2 parallax_offset = vec2(0.0);

varying vec4 v_tint;

void vertex() {
	v_tint = COLOR;
}

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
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

float fbm2(vec2 p) {
	return 0.64 * vnoise(p) + 0.36 * vnoise(p * 2.03 + vec2(5.1, 2.7));
}

float fbm3(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

float rain_layer(vec2 uv, float cols, float speed, float angle, float seed, float width, float streak_len, float t) {
	vec2 p = uv;
	p.x += p.y * angle;
	p.x *= cols;
	float col_id = floor(p.x + seed);
	float fx = fract(p.x + seed) - 0.5;
	float col_rand = hash21(vec2(col_id, seed * 7.13));
	float y_scroll = uv.y * (1.6 / max(streak_len, 0.05)) - t * speed * (0.85 + col_rand * 0.4) - col_rand * 10.0;
	float cell_y = floor(y_scroll);
	float fy = fract(y_scroll);
	float drop_rand = hash21(vec2(col_id, cell_y + seed * 3.7));
	if (drop_rand < 0.62) {
		return 0.0;
	}
	float streak = smoothstep(width, width * 0.12, abs(fx)) * smoothstep(0.0, 0.12, fy) * (1.0 - smoothstep(0.45, 0.98, fy));
	return streak * (0.55 + 0.45 * drop_rand);
}

float snow_layer(vec2 uv, float scale, float speed, float wind, float seed, float radius, float t) {
	// Pure time-based diagonal drift + gentle sine flutter keeps EVERY flake/ember/spore 100% round!
	vec2 iso = vec2(uv.x * aspect, uv.y) * scale;
	vec2 p = iso + vec2(-t * speed * wind + sin(t * 1.1 + seed) * 0.25, -t * speed);
	vec2 id = floor(p + seed);
	vec2 f = fract(p + seed) - 0.5;
	float h = hash21(id + seed * 11.3);
	if (h < 0.58) {
		return 0.0;
	}
	vec2 off = vec2(hash21(id + 3.1) - 0.5, hash21(id + 7.4) - 0.5) * 0.56;
	float d = length(f - off);
	float soft_edge = smoothstep(radius, radius * 0.22, d);
	return soft_edge * (0.48 + 0.52 * h);
}

void fragment() {
	if (weather_mode == 0 || intensity <= 0.004 || quality_level < 0.5 || v_tint.a <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		vec2 uv = UV;
		vec2 puv = uv + parallax_offset * 0.015;
		vec3 col = vec3(0.0);
		float alpha = 0.0;
		float t = mod(TIME, 3600.0);

		if (weather_mode == 1) {
			// Harbor storm: multi-depth parallax rain streaks + creeping wet sea-fog + volumetric lightning flash.
			float r1 = rain_layer(puv, 34.0, 3.6, 0.18, 1.0, 0.055, 0.30, t);
			float r2 = rain_layer(uv + parallax_offset * 0.025, 22.0, 5.1, 0.20, 4.7, 0.048, 0.38, t) * 0.85;
			float r3 = (quality_level >= 1.5) ? rain_layer(uv + parallax_offset * 0.008, 52.0, 2.5, 0.16, 9.2, 0.062, 0.22, t) * 0.48 : 0.0;
			float rain = clamp(r1 + r2 + r3, 0.0, 1.25);

			// Creeping low sea-fog band.
			float fog_n = fbm3(vec2(puv.x * 2.4 + t * 0.14, puv.y * 1.9));
			float fog_band = smoothstep(0.45, 1.0, uv.y) * smoothstep(0.28, 0.85, fog_n) * 0.34;

			// Diagonal wet moonlight sheen.
			float ray = smoothstep(0.32, 0.88, sin((uv.x * 2.6 + uv.y * 0.9) * 3.2 - t * 0.2)) * smoothstep(0.92, 0.05, uv.y) * 0.08;

			col = mix(vec3(0.56, 0.72, 0.82), vec3(0.84, 0.92, 0.98), clamp(rain * 0.85, 0.0, 1.0));
			alpha = rain * 0.50 + fog_band + ray;

			// Crisp jagged forked lightning bolt (seed held for 2s so bolt never teleports/strobes mid-fade).
			if (lightning > 0.005) {
				float bolt_epoch = floor(t * 0.5);
				float sky_grad = smoothstep(0.88, 0.0, uv.y);
				float seg_y = uv.y * 14.0;
				float seg_id = floor(seg_y);
				float seg_f = fract(seg_y);
				float j0 = (hash21(vec2(seg_id, bolt_epoch + 1.3)) - 0.5) * 0.14;
				float j1 = (hash21(vec2(seg_id + 1.0, bolt_epoch + 1.3)) - 0.5) * 0.14;
				float main_x = 0.50 + mix(j0, j1, seg_f) + (uv.y - 0.25) * 0.08;
				float d_main = abs(uv.x - main_x);
				float bolt_core = smoothstep(0.0045, 0.0008, d_main) * smoothstep(0.68, 0.02, uv.y);
				float bolt_glow = exp(-d_main * 52.0) * smoothstep(0.72, 0.02, uv.y) * 0.68;
				float f0 = (hash21(vec2(seg_id + 23.0, bolt_epoch + 4.1)) - 0.5) * 0.10;
				float f1 = (hash21(vec2(seg_id + 24.0, bolt_epoch + 4.1)) - 0.5) * 0.10;
				float fork_x = 0.50 + (uv.y - 0.20) * 0.42 + mix(f0, f1, seg_f);
				float fork_mask = smoothstep(0.18, 0.23, uv.y) * (1.0 - smoothstep(0.46, 0.54, uv.y));
				float d_fork = abs(uv.x - fork_x);
				float fork_bolt = (smoothstep(0.0032, 0.0006, d_fork) * 0.85 + exp(-d_fork * 72.0) * 0.38) * fork_mask;
				float lfork_x = 0.48 - (uv.y - 0.26) * 0.36 + mix(f0, f1, seg_f) * 0.7;
				float lfork_mask = smoothstep(0.25, 0.29, uv.y) * (1.0 - smoothstep(0.40, 0.46, uv.y));
				float lfork_bolt = smoothstep(0.0028, 0.0005, abs(uv.x - lfork_x)) * lfork_mask * 0.74;
				float bolt = clamp(bolt_core + bolt_glow + fork_bolt + lfork_bolt, 0.0, 1.3) * lightning;
				col = mix(col, vec3(0.84, 0.93, 1.0), clamp(sky_grad * lightning * 0.52, 0.0, 0.72));
				col = mix(col, vec3(1.0, 1.0, 1.0), clamp((bolt_core + fork_bolt * 0.8 + lfork_bolt * 0.7) * lightning, 0.0, 1.0));
				alpha = clamp(alpha + sky_grad * lightning * 0.34 + bolt * 0.88, 0.0, 0.94);
			}

		} else if (weather_mode == 2) {
			// Blizzard / snowstorm: swirling layered snow + frost corner haze.
			float s1 = snow_layer(uv + parallax_offset * 0.012, 10.0, 0.65, -0.38, 1.2, 0.14, t);
			float s2 = snow_layer(uv + parallax_offset * 0.028, 6.5, 1.05, -0.45, 5.4, 0.19, t) * 0.85;
			float s3 = (quality_level >= 1.5) ? snow_layer(uv, 16.0, 0.42, -0.30, 8.9, 0.12, t) * 0.55 : 0.0;
			float flakes = clamp(s1 + s2 + s3, 0.0, 1.2);

			float dist = length((uv - vec2(0.5)) * vec2(1.0, 0.82));
			float frost_edge = smoothstep(0.38, 0.72, dist) * (0.28 + 0.12 * vnoise(uv * 10.0 + vec2(t * 0.1, 0.0)));
			float drift = fbm3(vec2(uv.x * 2.2 - t * 0.35, uv.y * 2.0 - t * 0.12)) * 0.16;

			col = mix(vec3(0.76, 0.86, 0.96), vec3(0.96, 0.98, 1.0), clamp(flakes, 0.0, 1.0));
			alpha = flakes * 0.72 + frost_edge + drift;

		} else if (weather_mode == 3) {
			// Abyss / underwater: drifting bioluminescent deep-sea spores + caustic light ripples.
			float caustic_a = sin(uv.x * 16.0 + fbm2(uv * 4.5 + vec2(t * 0.25, -t * 0.18)) * 5.2);
			float caustic_b = cos(uv.y * 12.0 - fbm2(uv * 5.1 + vec2(-t * 0.20, t * 0.22)) * 4.5);
			float caustic = pow(max(0.0001, (caustic_a * caustic_b) * 0.5 + 0.5), 3.2) * smoothstep(0.92, 0.0, uv.y) * 0.26;

			float sp1 = snow_layer(uv + parallax_offset * 0.014, 9.0, -0.18, 0.12, 2.3, 0.13, t);
			float sp2 = snow_layer(uv + parallax_offset * 0.025, 14.0, -0.11, -0.10, 6.8, 0.10, t) * 0.75;
			float spores = clamp(sp1 + sp2, 0.0, 1.1) * (0.68 + 0.32 * sin(t * 2.4 + uv.y * 8.0));

			float depth_mist = smoothstep(0.45, 1.0, uv.y) * 0.22;
			col = mix(vec3(0.14, 0.54, 0.58), vec3(0.48, 0.96, 0.86), clamp(spores * 0.9 + caustic * 0.5, 0.0, 1.0));
			alpha = caustic + spores * 0.78 + depth_mist;

		} else if (weather_mode == 4) {
			// Candle ritual: rising warm golden-crimson embers + subtle volumetric light shafts.
			float e1 = snow_layer(uv + parallax_offset * 0.015, 11.0, -0.58, 0.18, 3.3, 0.12, t);
			float e2 = snow_layer(uv + parallax_offset * 0.024, 7.0, -0.85, -0.15, 7.7, 0.15, t) * 0.80;
			float embers = clamp(e1 + e2, 0.0, 1.2) * smoothstep(0.02, 0.25, uv.y);

			vec2 r_p = uv - vec2(0.50, -0.12);
			float shaft_ang = atan(r_p.y, r_p.x);
			float shafts = pow(max(0.0001, sin(shaft_ang * 7.0 + t * 0.18)), 3.0) * smoothstep(1.05, 0.10, length(r_p)) * 0.20;

			float low_glow = smoothstep(0.55, 1.0, uv.y) * 0.18;
			col = mix(vec3(0.92, 0.34, 0.14), vec3(1.0, 0.80, 0.38), clamp(embers * 0.85 + shafts * 1.6, 0.0, 1.0));
			alpha = embers * 0.82 + shafts + low_glow;

		} else if (weather_mode == 5) {
			// Western dust: warm sunlit dust motes + drifting desert haze.
			float m1 = snow_layer(uv + parallax_offset * 0.012, 12.0, -0.06, 0.42, 4.1, 0.11, t);
			float m2 = snow_layer(uv + parallax_offset * 0.022, 8.0, 0.04, 0.35, 9.5, 0.14, t) * 0.72;
			float motes = clamp(m1 + m2, 0.0, 1.1);

			float haze_n = fbm3(vec2(puv.x * 1.9 + t * 0.10, puv.y * 2.2));
			float haze = smoothstep(0.32, 0.85, haze_n) * (0.14 + 0.14 * smoothstep(0.45, 1.0, uv.y));
			float sun_beam = smoothstep(0.68, 0.0, abs(uv.x * 0.7 + uv.y * 0.35 - 0.36)) * 0.14;

			col = mix(vec3(0.76, 0.58, 0.34), vec3(0.98, 0.84, 0.56), clamp(motes * 0.8 + sun_beam * 2.0, 0.0, 1.0));
			alpha = motes * 0.62 + haze + sun_beam;
		}

		COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)) * v_tint.rgb, clamp(alpha * intensity, 0.0, 0.88) * v_tint.a);
	}
}
