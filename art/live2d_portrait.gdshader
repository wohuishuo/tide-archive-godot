shader_type canvas_item;
render_mode unshaded;

// Pass-2 Pristine Anime Portrait Shader (fallback for non-puppet NPCs & Mythos monsters).
// Preserves 100% untouched original anime facial art — ZERO synthetic mouth ovals or eyelid smears!
// Drives breathing chest lift, damped 2.5D head/torso parallax tilt, hair/coat spring sway,
// speaking cadence micro-bounce, expression lighting/blush/dread shadow, and soft silhouette rim light.
uniform float quality_level : hint_range(0.0, 2.0) = 2.0;

// Fallback feathering used ONLY when has_aux_map <= 0.5.
uniform float feather_x : hint_range(0.0, 0.48) = 0.18;
uniform float feather_top : hint_range(0.0, 0.48) = 0.12;
uniform float feather_bottom : hint_range(0.0, 0.48) = 0.20;

uniform float dim : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

uniform vec2 left_eye = vec2(0.45, 0.23);
uniform vec2 right_eye = vec2(0.55, 0.23);
uniform vec2 eye_size = vec2(0.03, 0.015);
uniform vec2 mouth_pos = vec2(0.50, 0.28);
uniform vec2 mouth_size = vec2(0.02, 0.008);
uniform vec2 head_center = vec2(0.50, 0.22);
uniform float neck_y : hint_range(0.15, 0.70) = 0.34;
uniform float shoulder_y : hint_range(0.20, 0.80) = 0.40;

uniform float breath_phase = 0.0;
uniform float breath_amp : hint_range(0.0, 1.0) = 0.55;
uniform float posture_shift : hint_range(-1.0, 1.0) = 0.0;
uniform vec2 tilt = vec2(0.0, 0.0);
uniform float head_roll : hint_range(-0.35, 0.35) = 0.0;
uniform vec2 gaze = vec2(0.0, 0.0);
uniform vec2 sway = vec2(0.0, 0.0);
uniform float sway_time = 0.0;

uniform float blink : hint_range(0.0, 1.0) = 0.0;
uniform float eye_glow : hint_range(-0.5, 1.0) = 0.0;
uniform float eye_sparkle : hint_range(0.0, 1.0) = 0.0;
uniform float blush_amt : hint_range(0.0, 1.0) = 0.0;
uniform float brow_shadow : hint_range(0.0, 1.0) = 0.0;
uniform float tremor : hint_range(0.0, 1.0) = 0.0;
uniform float speak_amp : hint_range(0.0, 1.0) = 0.0;
uniform vec4 expr_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float expr_contrast : hint_range(0.7, 1.4) = 1.0;
uniform float expr_sat : hint_range(0.5, 1.4) = 1.0;
uniform float expr_vignette : hint_range(0.0, 1.0) = 0.0;

uniform vec4 rim_color : source_color = vec4(0.95, 0.68, 0.34, 1.0);
uniform float rim_strength : hint_range(0.0, 1.5) = 0.38;
uniform float rim_side : hint_range(-1.0, 1.0) = 0.65;

uniform sampler2D aux_map : hint_default_black, filter_linear;
uniform float has_aux_map : hint_range(0.0, 1.0) = 0.0;

uniform float chroma_split : hint_range(0.0, 1.0) = 0.0;
uniform float aura_wobble : hint_range(0.0, 1.0) = 0.0;
uniform float is_monster : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 base_uv = UV;
	vec2 uv = base_uv;

	float dx_head = base_uv.x - head_center.x;
	float abs_dx_head = abs(dx_head);
	float torso_anchor = 1.0 - smoothstep(0.84, 0.995, base_uv.y);
	float head_w = (1.0 - smoothstep(neck_y - 0.03, neck_y + 0.07, base_uv.y)) * exp(-pow(dx_head / 0.44, 2.0));
	float face_core = exp(-pow(dx_head / 0.22, 2.0)) * exp(-pow((base_uv.y - head_center.y) / 0.17, 2.0));
	float chest_center = clamp(shoulder_y + 0.14, 0.35, 0.78);
	float chest_w = exp(-pow((base_uv.y - chest_center) / 0.17, 2.0)) * torso_anchor;
	float upper_body_w = (1.0 - smoothstep(shoulder_y - 0.04, shoulder_y + 0.28, base_uv.y)) * torso_anchor;
	float hair_flank = smoothstep(0.12, 0.30, abs_dx_head) * smoothstep(0.04, 0.16, base_uv.y) * (1.0 - smoothstep(shoulder_y + 0.24, shoulder_y + 0.42, base_uv.y));
	float coat_flank = smoothstep(0.16, 0.34, abs_dx_head) * smoothstep(shoulder_y + 0.08, shoulder_y + 0.26, base_uv.y) * torso_anchor;
	float outer_silhouette = max(hair_flank, coat_flank);

	// 1. Pristine continuous motion deformation (zero facial tearing, zero smears!)
	if (quality_level >= 0.5) {
		float breath_y = breath_phase * breath_amp;
		uv.y += breath_y * (0.0062 * chest_w + 0.0040 * upper_body_w);
		uv.x = head_center.x + (uv.x - head_center.x) * (1.0 - breath_y * 0.008 * chest_w);

		uv.y += posture_shift * 0.008 * torso_anchor;
		uv.x -= dx_head * posture_shift * 0.007 * (0.35 + 0.65 * head_w);

		vec2 clamped_tilt = clamp(tilt, vec2(-1.0), vec2(1.0));
		float roll_ang = (clamped_tilt.x * 0.032 + head_roll * 0.48) * head_w;
		if (abs(roll_ang) > 0.0002) {
			vec2 pivot = vec2(head_center.x, neck_y);
			vec2 rel_p = uv - pivot;
			float c_a = cos(-roll_ang);
			float s_a = sin(-roll_ang);
			uv = pivot + vec2(rel_p.x * c_a - rel_p.y * s_a, rel_p.x * s_a + rel_p.y * c_a);
		}

		float depth_layer = mix(0.20, 1.0, max(face_core, head_w * 0.65)) * torso_anchor;
		if (has_aux_map > 0.5) {
			depth_layer = mix(depth_layer, clamp(texture(aux_map, base_uv).b, 0.0, 1.0) * torso_anchor, 0.55);
		}
		uv.x -= clamped_tilt.x * (0.012 * face_core + 0.006 * depth_layer);
		uv.y -= clamped_tilt.y * (0.008 * face_core + 0.004 * depth_layer);

		// Soft hair-tip & coat-hem secondary sway (outer silhouette only, center face untouched!)
		float pend_wave = 0.60 + 0.40 * sin((base_uv.y - head_center.y) * 7.5 - sway_time * 3.4);
		uv.x -= sway.x * 0.012 * outer_silhouette * torso_anchor * pend_wave;

		// Subtle alive speaking cadence bounce & conversational micro-nod
		if (speak_amp > 0.005 && is_monster < 0.5) {
			uv.y -= speak_amp * 0.0036 * head_w;
		}

		if (tremor > 0.005) {
			float tx = sin(sway_time * 47.0 + base_uv.y * 19.0) * 0.0022 * tremor;
			float ty = cos(sway_time * 39.0 + base_uv.x * 15.0) * 0.0016 * tremor;
			uv += vec2(tx, ty) * torso_anchor;
		}

		if (aura_wobble > 0.005) {
			float w1 = sin(base_uv.y * 16.0 - sway_time * 3.8 + base_uv.x * 5.0);
			float w2 = cos(base_uv.x * 14.0 + sway_time * 3.0 - base_uv.y * 7.0);
			uv += vec2(w1, w2 * 0.65) * (0.0064 * aura_wobble * mix(0.22, 1.0, outer_silhouette));
		}
	}

	vec2 safe_uv = clamp(uv, vec2(0.002), vec2(0.998));

	// 2. Sample pixel-accurate rembg alpha cutout at DEFORMED safe_uv (zero oval bubble, zero white halo!)
	vec4 aux_sample = vec4(0.5, 0.5, 0.5, 1.0);
	float alpha_mask = 1.0;
	if (has_aux_map > 0.5) {
		aux_sample = texture(aux_map, safe_uv);
		float fg_cutout = smoothstep(0.10, 0.76, aux_sample.a);
		float bust_fade = smoothstep(0.998, 0.915, base_uv.y);
		float edge_clip = smoothstep(0.002, 0.018, safe_uv.x) * smoothstep(0.998, 0.982, safe_uv.x) * smoothstep(0.002, 0.018, safe_uv.y);
		alpha_mask = clamp(fg_cutout * bust_fade * edge_clip, 0.0, 1.0);
	} else {
		float fx = max(feather_x, 0.002);
		float ft = max(feather_top, 0.002);
		float fb = max(feather_bottom, 0.002);
		float ax = smoothstep(0.0, fx, base_uv.x) * smoothstep(1.0, 1.0 - fx, base_uv.x);
		float atop = smoothstep(0.0, ft, base_uv.y);
		float abot = smoothstep(1.0, 1.0 - fb, base_uv.y);
		float rect_mask = clamp(ax * atop * abot, 0.0, 1.0);
		vec2 arch_p = (base_uv - vec2(0.5, 0.48)) * vec2(2.08, 1.96);
		float super_ell = pow(max(abs(arch_p.x), 0.0), 2.6) + pow(max(abs(arch_p.y), 0.0), 2.2);
		float arch_mask = 1.0 - smoothstep(0.76, 1.18, super_ell);
		float bust_dissolve = smoothstep(0.99, 0.82, base_uv.y);
		alpha_mask = clamp(min(rect_mask, arch_mask) * mix(0.65, 1.0, bust_dissolve), 0.0, 1.0);
	}

	if (alpha_mask <= 0.003) {
		COLOR = vec4(0.0);
	} else {
		vec4 tex = texture(TEXTURE, safe_uv);
		if (quality_level >= 0.5 && chroma_split > 0.005) {
			float c_off = 0.0085 * chroma_split * (0.35 + 0.65 * outer_silhouette);
			tex.r = texture(TEXTURE, clamp(safe_uv + vec2(c_off, c_off * 0.25), vec2(0.002), vec2(0.998))).r;
			tex.b = texture(TEXTURE, clamp(safe_uv - vec2(c_off, c_off * 0.25), vec2(0.002), vec2(0.998))).b;
		}
		vec3 col = tex.rgb;

		// White-background fringe decontamination guard
		if (has_aux_map > 0.5 && aux_sample.a < 0.86) {
			float edge_band = smoothstep(0.10, 0.52, aux_sample.a) * (1.0 - smoothstep(0.52, 0.86, aux_sample.a));
			float white_bleed = smoothstep(0.62, 0.92, min(col.r, min(col.g, col.b)));
			col = mix(col, col * vec3(0.40, 0.39, 0.44), edge_band * white_bleed * 0.82);
		}

		// Dignified mood lighting & expression cues (ZERO synthetic eye/mouth shapes!)
		if (is_monster < 0.5) {
			if (blush_amt > 0.01) {
				vec2 l_blush = (safe_uv - (left_eye + vec2(-eye_size.x * 0.15, eye_size.y * 1.45))) / max(eye_size * vec2(1.20, 0.68), vec2(0.022));
				vec2 r_blush = (safe_uv - (right_eye + vec2(eye_size.x * 0.15, eye_size.y * 1.45))) / max(eye_size * vec2(1.20, 0.68), vec2(0.022));
				float b_mask = clamp(exp(-dot(l_blush, l_blush) * 1.6) + exp(-dot(r_blush, r_blush) * 1.6), 0.0, 1.0);
				col = mix(col, col * vec3(1.04, 0.78, 0.82) + vec3(0.09, 0.02, 0.03), b_mask * blush_amt * 0.36);
			}
			if (brow_shadow > 0.01) {
				float eye_line = (left_eye.y + right_eye.y) * 0.5;
				float face_x = exp(-pow((safe_uv.x - head_center.x) / 0.24, 2.0));
				float e_sy = max(eye_size.y, 0.015);
				float upper_shade = smoothstep(eye_line + e_sy * 1.35, eye_line - e_sy * 1.55, safe_uv.y) * face_x;
				col = mix(col, col * vec3(0.32, 0.28, 0.42), upper_shade * brow_shadow * 0.64);
			}
			if (speak_amp > 0.005) {
				col *= 1.0 + face_core * speak_amp * 0.055;
			}
		}

		// Expression grading
		float c_luma = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(vec3(c_luma), col, expr_sat);
		col = max((col - vec3(0.5)) * expr_contrast + vec3(0.5), vec3(0.0));
		col *= expr_tint.rgb * tint.rgb;

		if (expr_vignette > 0.005) {
			float radial_dist = length((base_uv - vec2(0.5, 0.44)) * vec2(1.12, 0.90));
			float vig = smoothstep(0.22, 0.64, radial_dist);
			col = mix(col, col * vec3(0.45, 0.40, 0.50), vig * expr_vignette * 0.58);
		}

		// Delicate feathered anime backlight rim
		if (rim_strength > 0.005) {
			float dir_side = clamp(rim_side + tilt.x * 0.35, -1.0, 1.0);
			float side_sign = dir_side >= 0.0 ? 1.0 : -1.0;
			float side_factor = clamp(0.5 + dx_head * 2.2 * side_sign * abs(dir_side), 0.0, 1.0);
			float rim_power = 0.0;

			if (has_aux_map > 0.5) {
				float a_near = texture(aux_map, clamp(safe_uv + vec2(side_sign * 0.0046, -0.0032), vec2(0.002), vec2(0.998))).a;
				float a_far = texture(aux_map, clamp(safe_uv + vec2(side_sign * 0.0096, -0.0064), vec2(0.002), vec2(0.998))).a;
				float grad = clamp((aux_sample.a - a_near) * 1.40, 0.0, 1.0) * 0.65 + clamp((aux_sample.a - a_far) * 0.85, 0.0, 1.0) * 0.35;
				float sil_rim = pow(smoothstep(0.08, 0.88, grad), 1.35) * smoothstep(0.36, 0.86, aux_sample.a);
				rim_power = sil_rim * 0.72;
			} else {
				float radial_dist = length((base_uv - vec2(0.5, 0.44)) * vec2(1.12, 0.90));
				float edge_bias = smoothstep(0.16, 0.46, radial_dist) * (1.0 - smoothstep(0.54, 0.68, radial_dist));
				rim_power = edge_bias * 0.65;
			}

			vec3 soft_rim = mix(rim_color.rgb, vec3(1.0, 0.96, 0.90), 0.32);
			col += soft_rim * rim_power * clamp(rim_strength, 0.0, 1.1) * (1.0 - dim * 0.65) * mix(0.30, 1.0, side_factor) * 0.30;
		}

		vec3 dimmed = col * vec3(0.52, 0.51, 0.57);
		COLOR = vec4(mix(col, dimmed, clamp(dim, 0.0, 1.0)), clamp(tex.a * tint.a * alpha_mask * COLOR.a, 0.0, 1.0));
	}
}
