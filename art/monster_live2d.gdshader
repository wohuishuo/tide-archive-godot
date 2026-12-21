shader_type canvas_item;
render_mode unshaded;

// Tide Archive v5.4 Mythos Monster Live2D Shader (GL Compatibility safe, zero NaN, v_tint-safe).
// Features:
//   1. Eerie bioluminescent eye / orb / vein pulse locked to high-alpha bright creature pixels (no whiteout)
//   2. Organic eldritch shimmer distortion strictly concentrated on outer tendrils/aura (face/eyes razor-sharp!)
//   3. Subtle gaslight silhouette rim lighting hugging opaque edges (zero neon/oval fog halo)
//   4. Alpha-weighted chromatic aberration recoil & contrast-preserving hit flash (no Easter-egg white halo!)
//   5. Swirling FBM sumi-ink death dissolve with controlled ember edge locked to creature ink

uniform float quality_level : hint_range(0.0, 2.0) = 2.0;
uniform float time_sec = 0.0;
uniform float intensity : hint_range(0.0, 2.0) = 1.0;

uniform vec3 glow_color : source_color = vec3(0.34, 0.90, 0.80);
uniform float glow_thresh : hint_range(0.20, 0.95) = 0.52;
uniform float glow_pulse : hint_range(0.0, 2.0) = 1.0;
uniform float distortion_amp : hint_range(0.0, 1.0) = 0.22;

uniform vec3 rim_color : source_color = vec3(0.88, 0.22, 0.26);
uniform float rim_strength : hint_range(0.0, 1.5) = 0.36;
uniform float fog_fade_start : hint_range(0.55, 0.98) = 0.88;

uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float chroma_split : hint_range(0.0, 1.0) = 0.0;
uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;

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
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float val = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		val += amp * vnoise(p);
		p *= 2.04;
		amp *= 0.5;
	}
	return val;
}

void fragment() {
	vec2 uv = UV;
	vec2 orig_uv = uv;
	vec2 rel = uv - vec2(0.5, 0.42);
	float rdist = length(rel * vec2(1.18, 0.94));
	// Protect central face/eyes/mask completely; shimmer only outer tendrils/aura/robes.
	float outer_env = smoothstep(0.24, 0.62, rdist);
	float eff_int = clamp(intensity, 0.3, 1.8);

	// 1. Subtle eldritch shimmer distortion (outer silhouette only — zero rubbery face wobble)
	if (quality_level >= 0.5 && distortion_amp > 0.005) {
		float w1 = sin(orig_uv.y * 12.0 - time_sec * 2.3 + orig_uv.x * 4.5);
		float w2 = cos(orig_uv.x * 10.5 + time_sec * 1.9 - orig_uv.y * 5.0);
		float d_scale = min(distortion_amp, 0.65) * 0.0052 * mix(0.04, 1.0, outer_env) * eff_int;
		uv = clamp(uv + vec2(w1, w2 * 0.65) * d_scale, vec2(0.001), vec2(0.999));
	}

	vec4 tex = texture(TEXTURE, uv);
	float bottom_mist = smoothstep(0.998, fog_fade_start, orig_uv.y);
	float alpha = clamp(tex.a * bottom_mist * v_tint.a, 0.0, 1.0);

	// 2. Swirling sumi-ink dissolve death animation (burns inward on solid creature ink only)
	float ember_edge = 0.0;
	float char_mask = 1.0;
	if (dissolve_amount > 0.005) {
		float n = fbm(orig_uv * vec2(5.4, 6.6) + vec2(0.0, -time_sec * 0.42));
		float field = n * 0.78 + (1.0 - rdist) * 0.30;
		float edge_t = smoothstep(dissolve_amount - 0.08, dissolve_amount + 0.05, field);
		float raw_ember = (1.0 - smoothstep(dissolve_amount - 0.01, dissolve_amount + 0.11, field))
			* smoothstep(dissolve_amount - 0.09, dissolve_amount + 0.01, field);
		// Lock ember glow strictly to real creature pixels so surrounding mist never blooms into a white ring!
		float ink_gate = smoothstep(0.32, 0.84, tex.a);
		ember_edge = raw_ember * ink_gate;
		char_mask = smoothstep(dissolve_amount - 0.02, dissolve_amount + 0.16, field);
		alpha *= edge_t;
	}

	if (alpha <= 0.003) {
		COLOR = vec4(0.0);
	} else {
		vec3 col = tex.rgb;
		float solid_a = smoothstep(0.42, 0.90, tex.a);

		// Alpha-weighted impact chroma split (prevents black/rainbow fringe bleed from transparent void!)
		float eff_ca = clamp(max(chroma_split, hit_flash * 0.55), 0.0, 1.0);
		if (quality_level >= 0.5 && eff_ca > 0.01) {
			float off = 0.0062 * eff_ca;
			vec4 sr = texture(TEXTURE, clamp(uv + vec2(off, off * 0.18), vec2(0.001), vec2(0.999)));
			vec4 sb = texture(TEXTURE, clamp(uv - vec2(off, off * 0.18), vec2(0.001), vec2(0.999)));
			col.r = mix(col.r, sr.r, clamp(eff_ca * sr.a * solid_a, 0.0, 0.88));
			col.b = mix(col.b, sb.b, clamp(eff_ca * sb.a * solid_a, 0.0, 0.88));
		}

		// Apply parent/modulate tint cleanly ONCE (never squared)
		col *= v_tint.rgb;

		// 3. Bioluminescent eye / orb / vein pulse (soft-knee screen blend so robes/skin never clip flat!)
		float luma = dot(col, vec3(0.299, 0.587, 0.114));
		float pulse_wave = 0.60 + 0.40 * sin(time_sec * 2.9 + rdist * 4.2);
		float bio_mask = smoothstep(glow_thresh, min(0.98, glow_thresh + 0.28), luma) * smoothstep(0.35, 0.82, tex.a);
		vec3 bio_add = glow_color * bio_mask * pulse_wave * glow_pulse * eff_int * 0.28;
		col += bio_add * (vec3(1.0) - col * 0.55);

		// 4. Subtle gaslight silhouette rim light hugging opaque outer edges only (zero oval mist ring)
		if (quality_level >= 0.5 && rim_strength > 0.01) {
			float a_up = texture(TEXTURE, clamp(uv + vec2(0.0, -0.008), vec2(0.001), vec2(0.999))).a;
			float a_l = texture(TEXTURE, clamp(uv + vec2(-0.007, -0.003), vec2(0.001), vec2(0.999))).a;
			float a_r = texture(TEXTURE, clamp(uv + vec2(0.007, -0.003), vec2(0.001), vec2(0.999))).a;
			float edge_grad = clamp((tex.a - min(a_up, min(a_l, a_r))) * 1.35, 0.0, 1.0) * smoothstep(0.50, 0.92, tex.a);
			float breath_rim = 0.78 + 0.22 * sin(time_sec * 2.1);
			col += rim_color * edge_grad * rim_strength * breath_rim * 0.36;
		}

		// 5. Death dissolve charred edge + controlled rich ember seam (matching glow_color, zero whiteout)
		if (dissolve_amount > 0.005) {
			col *= mix(0.28, 1.0, char_mask);
			if (ember_edge > 0.005) {
				vec3 ember_col = mix(glow_color, vec3(1.0, 0.78, 0.42), 0.28);
				col += ember_col * ember_edge * 1.18 * (vec3(1.0) - col * 0.35);
			}
		}

		// 6. Punchy, silhouette-preserving hit flash (rejects dark oval mist & preserves creature shadow relief!)
		if (hit_flash > 0.005) {
			float flash_alpha_gate = smoothstep(0.56, 0.94, tex.a);
			float flesh_mask = smoothstep(0.11, 0.42, luma) * flash_alpha_gate;
			// Soft highlight punch keeps dark creatures readable on hit without bleaching background haze white
			float micro_rim = 0.0;
			if (quality_level >= 0.5) {
				float a_n = texture(TEXTURE, clamp(uv + vec2(0.0, -0.009), vec2(0.001), vec2(0.999))).a;
				float a_s = texture(TEXTURE, clamp(uv + vec2(0.0, 0.009), vec2(0.001), vec2(0.999))).a;
				micro_rim = clamp((tex.a - min(a_n, a_s)) * 1.6, 0.0, 1.0) * flash_alpha_gate;
			}
			vec3 flash_col = mix(glow_color, vec3(1.0, 0.94, 0.86), 0.82);
			col = mix(col, flash_col, clamp(hit_flash * 0.62 * flesh_mask, 0.0, 0.78));
			col += flash_col * clamp(hit_flash * (0.24 * flesh_mask + 0.34 * micro_rim), 0.0, 0.55);
		}

		COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), alpha);
	}
}
