shader_type canvas_item;
render_mode unshaded;

// Tide Archive v5.2 Atmospheric Character Composite Shader (GL Compatibility safe, zero NaN, v_tint safe).
// Combines:
//   1. Dark-scene ambient shadow integration + directional key/fill wrap + crisp alpha-gradient rim light
//   2. Soft waist/ground atmospheric fog dissolve + non-speaking listener dim + low-SAN glitch/dread
//   3. Natural skin-matched anime eyelid-crease blink & restrained lip-sync locked to live Head bone
//      (zero whiteout patches, zero double-bar lashes, zero barcode moire, yields to real artist overlays!)

varying vec4 v_tint;

void vertex() {
	v_tint = COLOR;
}

uniform float quality_level : hint_range(0.0, 2.0) = 2.0;

// Required atmospheric integration uniforms
uniform vec3 scene_ambient_color : source_color = vec3(0.62, 0.72, 0.84);
uniform float ambient_strength : hint_range(0.0, 1.0) = 0.34;
uniform vec3 rim_color : source_color = vec3(0.42, 0.80, 0.90);
uniform float rim_intensity : hint_range(0.0, 1.5) = 0.54;
uniform vec2 rim_dir = vec2(-0.72, -0.58);
uniform vec3 ground_fog_color : source_color = vec3(0.10, 0.18, 0.24);
uniform float ground_fog_start : hint_range(0.40, 0.98) = 0.74;
uniform float focus_dim : hint_range(0.0, 1.0) = 0.0;
uniform float san_glitch : hint_range(0.0, 1.0) = 0.0;

// Grading & expression uniforms
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 expr_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float expr_contrast : hint_range(0.7, 1.4) = 1.0;
uniform float expr_sat : hint_range(0.5, 1.4) = 1.0;
uniform float expr_vignette : hint_range(0.0, 1.0) = 0.0;
uniform float blush_amt : hint_range(0.0, 1.0) = 0.0;
uniform float brow_shadow : hint_range(0.0, 1.0) = 0.0;
uniform float expr_gloom : hint_range(0.0, 1.0) = 0.0;
uniform float expr_blush : hint_range(0.0, 1.0) = 0.0;
uniform float expr_iris_glint : hint_range(-1.0, 1.0) = 0.0;
uniform float expr_brow_dip : hint_range(-1.0, 1.0) = 0.0;
uniform float speak_amp : hint_range(0.0, 1.0) = 0.0;
uniform float chroma_split : hint_range(0.0, 1.0) = 0.0;
uniform float bottom_fade_start : hint_range(0.72, 0.995) = 0.92;
uniform float time_sec = 0.0;

// Calibrated facial landmarks in rest 512x686 canvas UV space ([x0, y0, x1, y1])
uniform vec4 eye_l_box = vec4(0.424, 0.218, 0.480, 0.242);
uniform vec4 eye_r_box = vec4(0.518, 0.218, 0.574, 0.242);
uniform vec4 mouth_box = vec4(0.478, 0.278, 0.522, 0.290);
uniform vec2 face_center = vec2(0.50, 0.248);
uniform vec3 skin_color = vec3(0.92, 0.84, 0.80);
uniform vec3 lash_color = vec3(0.16, 0.13, 0.14);

// Live Head-bone transform tracking so blink & lip-sync follow tilt/nod/breathing pixel-accurately
uniform vec2 head_pivot_uv = vec2(0.50, 0.30);
uniform vec2 face_shift_uv = vec2(0.0, 0.0);
uniform float face_rot_rad = 0.0;
uniform float face_scale = 1.0;

// Procedural micro-anim controls (zeroed automatically when real artist diff overlays are mounted)
uniform float blink_amount : hint_range(0.0, 1.0) = 0.0;
uniform float mouth_open : hint_range(0.0, 1.0) = 0.0;
uniform float has_glasses : hint_range(0.0, 1.0) = 0.0;
uniform float has_mask : hint_range(0.0, 1.0) = 0.0;
uniform float has_beard : hint_range(0.0, 1.0) = 0.0;
uniform float glasses_pinch_enabled : hint_range(0.0, 1.0) = 1.0;

vec2 to_face_rest_uv(vec2 uv) {
	vec2 rel = (uv - (head_pivot_uv + face_shift_uv)) / max(face_scale, 0.25);
	float c = cos(-face_rot_rad);
	float s = sin(-face_rot_rad);
	return head_pivot_uv + vec2(rel.x * c - rel.y * s, rel.x * s + rel.y * c);
}

vec2 from_face_rest_uv(vec2 fuv) {
	vec2 rel = (fuv - head_pivot_uv) * max(face_scale, 0.25);
	float c = cos(face_rot_rad);
	float s = sin(face_rot_rad);
	return head_pivot_uv + face_shift_uv + vec2(rel.x * c - rel.y * s, rel.x * s + rel.y * c);
}

// Sample nearby cheek skin safely (prioritizes REAL painted cheek pixels over JSON fallback; rejects hair/glasses).
vec3 sample_local_skin(sampler2D tex_src, vec2 box_center, vec2 sh, vec3 fallback_skin) {
	float fb_luma = max(dot(fallback_skin, vec3(0.299, 0.587, 0.114)), 0.05);
	vec3 acc = fallback_skin * 0.42;
	float w_sum = 0.42;

	vec2 suv0 = clamp(from_face_rest_uv(box_center + vec2(-sh.x * 0.52, sh.y * 1.90)), vec2(0.002), vec2(0.998));
	vec4 s0 = texture(tex_src, suv0);
	float l0 = dot(s0.rgb, vec3(0.299, 0.587, 0.114));
	float w0 = smoothstep(0.68, 0.96, s0.a) * smoothstep(0.36, 0.56, l0) * (1.0 - smoothstep(0.12, 0.34, abs(l0 - fb_luma)));
	acc += s0.rgb * w0;
	w_sum += w0;

	vec2 suv1 = clamp(from_face_rest_uv(box_center + vec2(sh.x * 0.52, sh.y * 1.90)), vec2(0.002), vec2(0.998));
	vec4 s1 = texture(tex_src, suv1);
	float l1 = dot(s1.rgb, vec3(0.299, 0.587, 0.114));
	float w1 = smoothstep(0.68, 0.96, s1.a) * smoothstep(0.36, 0.56, l1) * (1.0 - smoothstep(0.12, 0.34, abs(l1 - fb_luma)));
	acc += s1.rgb * w1;
	w_sum += w1;

	return acc / w_sum;
}

// Evaluate one eye micro-blink strictly inside the eye/lash ellipse.
// Returns: vec4(sample_uv_offset_y, lid_skin_mix, lid_shade_t, lash_line_mix)
vec4 eval_eye_blink(vec2 fuv, vec4 box, float cl, float allow_pinch, inout float crease_mix) {
	vec4 out_val = vec4(0.0);
	if (cl <= 0.01) {
		return out_val;
	}
	vec2 ec = (box.xy + box.zw) * 0.5;
	vec2 eh = max((box.zw - box.xy) * 0.5, vec2(0.009, 0.0055));
	// Slightly tighter horizontal envelope on glasses so outer wire rims stay untouched & crisp.
	float x_shrink = (has_glasses > 0.5) ? 0.95 : 1.03;
	float y_shrink = (has_glasses > 0.5) ? 0.98 : 1.04;
	vec2 sh = eh * vec2(x_shrink, y_shrink);

	float ex = (fuv.x - ec.x) / sh.x;
	if (abs(ex) >= 1.06) {
		return out_val;
	}
	float arch = sqrt(max(0.0, 1.0 - min(ex * ex, 1.0)));
	float corner_fade = smoothstep(1.06, 0.72, abs(ex));

	// Keep upper/lower arc lifted slightly at corners so flat-topped hooded/almond eyes never leak double bars.
	float y_top = ec.y - sh.y * mix(0.72, 1.02, arch);
	float y_bot = ec.y + sh.y * mix(0.68, 1.04, arch);
	// Graceful anime closed-eye downward curve (subtle smile-neutral arc).
	float curve_drop = 0.14 + 0.38 * (1.0 - ex * ex);
	float y_lid = mix(y_top, ec.y + sh.y * curve_drop, cl);
	float fully_closed_fade = smoothstep(0.60, 0.94, cl);

	// 1. Smoothly cover original upper lash line & aperture with matched local eyelid skin (zero double-bar!)
	float pad_top_max = (has_glasses > 0.5) ? 0.0085 : 0.0112;
	float pad_top_mul = (has_glasses > 0.5) ? 0.56 : 0.78;
	float pad_top = min(mix(sh.y * 0.22, sh.y * pad_top_mul, smoothstep(0.18, 0.70, cl)), pad_top_max);
	float pad_bot_mul = (has_glasses > 0.5) ? 0.34 : 0.50;
	float pad_bot = min(sh.y * pad_bot_mul, 0.0075);

	if (fuv.y >= y_top - pad_top && fuv.y <= y_bot + pad_bot) {
		float in_top = smoothstep(y_top - pad_top, y_top - pad_top * 0.18, fuv.y);
		float in_lid = 1.0 - smoothstep(y_lid - sh.y * 0.04, y_lid + sh.y * 0.12, fuv.y);
		float upper_fill = in_top * in_lid;
		// Fade out original lower rim/sclera smoothly as eye closes past 60% -> zero hollow egg/double rim!
		float lower_clean = (1.0 - smoothstep(y_bot, y_bot + pad_bot, fuv.y)) * smoothstep(y_lid - sh.y * 0.06, y_lid + sh.y * 0.08, fuv.y) * fully_closed_fade;
		float lid_fill = clamp(max(upper_fill, lower_clean) * corner_fade, 0.0, 1.0) * smoothstep(0.04, 0.20, cl);
		out_val.y = lid_fill;
		// Normalized vertical gradient across closed lid (0 at upper socket shadow -> 1 toward warm cheek below)
		out_val.z = clamp((fuv.y - (y_top - pad_top)) / max((y_bot + pad_bot) - (y_top - pad_top), 0.004), 0.0, 1.0);
	}

	// 2. Remaining open iris/sclera band softly compressed underneath the lowering lid
	if (allow_pinch > 0.5 && cl < 0.90 && fuv.y > y_lid - sh.y * 0.03 && fuv.y <= y_bot + sh.y * 0.06) {
		float denom = max(y_bot - y_lid, 0.0024);
		float t_open = clamp((fuv.y - y_lid) / denom, 0.0, 1.0);
		float src_y = mix(y_top, y_bot, t_open);
		float open_env = smoothstep(y_bot + sh.y * 0.06, y_bot - sh.y * 0.06, fuv.y) * corner_fade * (1.0 - fully_closed_fade);
		out_val.x = (src_y - fuv.y) * open_env * clamp(cl * 1.25, 0.0, 1.0);
	}

	// 3. Soft upper eyelid crease shadow just above closed lash line
	float crease_y = y_lid - sh.y * 0.46;
	float crease_thick = max(sh.y * 0.22, 0.0014);
	float c_band = (1.0 - smoothstep(0.0, crease_thick, abs(fuv.y - crease_y))) * smoothstep(0.95, 0.45, abs(ex)) * smoothstep(0.35, 0.85, cl);
	crease_mix = max(crease_mix, c_band);

	// 4. Tapered hand-inked anime upper eyelash stroke tracking y_lid cleanly
	float crease_dist = abs(fuv.y - y_lid);
	float lash_thick = clamp(sh.y * mix(0.19, 0.29, cl) * (0.36 + 0.72 * arch), 0.0013, 0.0044);
	float lash_curve = (1.0 - smoothstep(lash_thick * 0.34, lash_thick * 1.18, crease_dist)) * smoothstep(1.04, 0.74, abs(ex));
	float lash_strength = smoothstep(0.05, 0.24, cl) * (0.72 + 0.28 * arch);
	out_val.w = max(out_val.w, lash_curve * lash_strength);

	return out_val;
}

void fragment() {
	vec2 uv = UV;
	vec2 orig_uv = uv;

	// Subtle low-SAN horizontal scan jitter (outer silhouette edge stays grounded)
	float eff_san = clamp(san_glitch, 0.0, 1.0);
	if (quality_level >= 0.5 && eff_san > 0.04) {
		float band = floor(uv.y * 46.0);
		float jitter_gate = step(0.86, fract(sin(band * 127.1 + floor(time_sec * 16.0) * 31.7) * 43758.5453));
		float jitter_dx = (fract(sin(band * 41.3 + time_sec * 23.0) * 9123.1) - 0.5) * 0.018 * eff_san * jitter_gate;
		uv.x = clamp(uv.x + jitter_dx, 0.001, 0.999);
	}

	// Facial rest-space tracking for micro-blink, brow-dip & lip-sync (single accumulated UV warp!)
	vec2 fuv = to_face_rest_uv(uv);
	vec2 dfuv = vec2(0.0);
	vec2 sample_uv = uv;
	float allow_pinch = (has_glasses > 0.5) ? glasses_pinch_enabled : 1.0;
	float lid_skin_mix = 0.0;
	float lid_shade_t = 0.5;
	float lid_crease_mix = 0.0;
	float lash_line_mix = 0.0;
	vec2 lid_sample_center = vec2(0.5, 0.23);
	vec2 lid_sample_sh = vec2(0.025, 0.012);
	float eff_blink = (quality_level >= 0.5) ? clamp(blink_amount, 0.0, 1.0) : 0.0;
	float eff_mouth = (quality_level >= 0.5 && has_mask < 0.5) ? clamp(mouth_open, 0.0, 1.0) : 0.0;

	if (eff_blink > 0.01) {
		vec4 bl = eval_eye_blink(fuv, eye_l_box, eff_blink, allow_pinch, lid_crease_mix);
		vec4 br = eval_eye_blink(fuv, eye_r_box, eff_blink, allow_pinch, lid_crease_mix);
		dfuv.y += bl.x + br.x;
		lid_skin_mix = max(bl.y, br.y);
		if (bl.y >= br.y) {
			lid_shade_t = bl.z;
			lid_sample_center = (eye_l_box.xy + eye_l_box.zw) * 0.5;
			lid_sample_sh = max((eye_l_box.zw - eye_l_box.xy) * 0.5, vec2(0.009, 0.0055));
		} else {
			lid_shade_t = br.z;
			lid_sample_center = (eye_r_box.xy + eye_r_box.zw) * 0.5;
			lid_sample_sh = max((eye_r_box.zw - eye_r_box.xy) * 0.5, vec2(0.009, 0.0055));
		}
		lash_line_mix = max(bl.w, br.w);
	}

	// Ultra-subtle localized UV micro-shift strictly on the brow strip above eyes (DISABLED on glasses -> 0.0px rim bend!)
	if (quality_level >= 0.5 && has_glasses < 0.5 && abs(expr_brow_dip) > 0.02 && eff_blink < 0.65) {
		vec2 le_c_b = (eye_l_box.xy + eye_l_box.zw) * 0.5;
		vec2 re_c_b = (eye_r_box.xy + eye_r_box.zw) * 0.5;
		vec2 e_h_b = max((eye_l_box.zw - eye_l_box.xy) * 0.5, vec2(0.018, 0.010));
		float brow_cy = min(eye_l_box.y, eye_r_box.y) - e_h_b.y * 1.95;
		float by_env = exp(-pow((fuv.y - brow_cy) / max(e_h_b.y * 1.05, 0.010), 2.0));
		if (by_env > 0.02) {
			float bl_x = exp(-pow((fuv.x - le_c_b.x) / (e_h_b.x * 1.15), 2.0));
			float br_x = exp(-pow((fuv.x - re_c_b.x) / (e_h_b.x * 1.15), 2.0));
			float l_inner = smoothstep(le_c_b.x - e_h_b.x, le_c_b.x + e_h_b.x * 0.9, fuv.x);
			float r_inner = smoothstep(re_c_b.x + e_h_b.x, re_c_b.x - e_h_b.x * 0.9, fuv.x);
			float tilt_w = (expr_brow_dip < 0.0) ? mix(0.35, 1.10, max(l_inner, r_inner)) : 1.0;
			dfuv.y += expr_brow_dip * 0.0036 * tilt_w * by_env * max(bl_x, br_x);
		}
	}

	// Subtle jaw-dip & natural anime mouth-aperture shadow synced to ParamMouthOpenY / VO amplitude
	float mouth_cav_mix = 0.0;
	float mouth_lip_shade = 0.0;
	float mouth_teeth_mix = 0.0;
	float mouth_depth_v = 0.5;
	if (eff_mouth > 0.025) {
		float beard_atten = (has_beard > 0.5) ? 0.64 : 1.0;
		float m_eff = eff_mouth * beard_atten;
		vec2 mc = (mouth_box.xy + mouth_box.zw) * 0.5;
		vec2 mh = max((mouth_box.zw - mouth_box.xy) * 0.5, vec2(0.0085, 0.0036));
		// Subtle gentle chin/lower-lip drop directly beneath mouth slit
		float jaw_x = exp(-pow((fuv.x - mc.x) / (mh.x * 2.0), 2.0));
		float jaw_y = smoothstep(mc.y - mh.y * 0.25, mc.y + mh.y * 1.35, fuv.y) * (1.0 - smoothstep(mc.y + mh.y * 4.2, mc.y + mh.y * 8.8, fuv.y));
		dfuv.y -= mh.y * 0.48 * m_eff * jaw_x * jaw_y;

		// Softly feathered tapered almond lip aperture bounded tightly to real lip width
		float open_rx = max(mh.x * mix(0.62, 0.86, eff_mouth), 0.0058);
		float open_ry = max(mh.y * mix(0.18, 0.72, m_eff), 0.0010);
		vec2 mrel = (fuv - (mc + vec2(0.0, mh.y * 0.20 * m_eff))) / vec2(open_rx, open_ry);
		float md = pow(max(abs(mrel.x), 0.0), 1.85) + pow(max(abs(mrel.y), 0.0), 1.95);
		if (md < 1.9) {
			float corner_soft = (has_beard > 0.5) ? 0.25 : 0.36;
			mouth_cav_mix = (1.0 - smoothstep(corner_soft, 0.98, md)) * smoothstep(0.025, 0.16, eff_mouth) * mix(1.0, 0.82, has_beard);
			mouth_depth_v = clamp((mrel.y + 1.0) * 0.5, 0.0, 1.0);
			// Faint soft lower-lip crease shadow
			vec2 lrel = (fuv - (mc + vec2(0.0, open_ry * 1.22))) / vec2(open_rx * 0.82, max(mh.y * 0.50, 0.0016));
			mouth_lip_shade = (1.0 - smoothstep(0.20, 1.0, dot(lrel, lrel))) * m_eff * 0.24;
			// Whisper-thin upper teeth sliver only at wide vowel peaks (suppressed under heavy beard)
			if (eff_mouth > 0.58 && has_beard < 0.5) {
				float ty = smoothstep(-0.88, -0.58, mrel.y) * (1.0 - smoothstep(-0.30, -0.05, mrel.y));
				mouth_teeth_mix = ty * mouth_cav_mix * smoothstep(0.58, 0.88, eff_mouth) * 0.44;
			}
		}
	}

	if (abs(dfuv.x) + abs(dfuv.y) > 0.00001) {
		sample_uv = clamp(from_face_rest_uv(fuv + dfuv), vec2(0.001), vec2(0.999));
	}

	vec4 tex = texture(TEXTURE, sample_uv);
	float bust_fade = smoothstep(0.998, bottom_fade_start, orig_uv.y);
	float alpha = clamp(tex.a * bust_fade * tint.a * v_tint.a, 0.0, 1.0);

	if (alpha <= 0.003) {
		COLOR = vec4(0.0);
	} else {
		vec3 col = tex.rgb;

		// Composite natural skin-matched closed-eyelid shading + tapered anime eyelash crease (ZERO whiteout, ZERO bruise!)
		if (lid_skin_mix > 0.005) {
			vec3 local_skin = sample_local_skin(TEXTURE, lid_sample_center, lid_sample_sh, skin_color);
			float shade_curve = mix(0.95, 1.00, smoothstep(0.0, 0.88, lid_shade_t));
			vec3 lid_col = local_skin * mix(vec3(0.97, 0.96, 0.97), vec3(1.00, 1.00, 0.99), smoothstep(0.0, 0.85, lid_shade_t)) * shade_curve;
			col = mix(col, lid_col, lid_skin_mix);
			if (lid_crease_mix > 0.005) {
				col = mix(col, lid_col * vec3(0.82, 0.77, 0.77), lid_crease_mix * lid_skin_mix * 0.26);
			}
		}
		if (lash_line_mix > 0.005) {
			float lash_l = dot(lash_color, vec3(0.299, 0.587, 0.114));
			vec3 safe_lash = (lash_l > 0.28) ? vec3(0.15, 0.12, 0.13) : lash_color * 0.68;
			col = mix(col, safe_lash, lash_line_mix * 0.94);
		}

		// Composite restrained natural mouth interior (soft dark roof -> warm lower lip)
		if (mouth_lip_shade > 0.005 && tex.a > 0.5) {
			col = mix(col, col * vec3(0.85, 0.78, 0.80), mouth_lip_shade);
		}
		if (mouth_cav_mix > 0.005 && tex.a > 0.5) {
			vec3 mouth_roof = vec3(0.16, 0.08, 0.10);
			vec3 mouth_floor = mix(vec3(0.36, 0.16, 0.18), skin_color * vec3(0.50, 0.26, 0.28), 0.30);
			vec3 inner_mouth = mix(mouth_roof, mouth_floor, smoothstep(0.18, 0.92, mouth_depth_v));
			col = mix(col, inner_mouth, mouth_cav_mix * 0.82);
		}
		if (mouth_teeth_mix > 0.005 && tex.a > 0.5) {
			col = mix(col, vec3(0.89, 0.85, 0.83), mouth_teeth_mix);
		}

		// Impact / low-SAN chromatic fringe
		float eff_chroma = clamp(max(chroma_split, eff_san * 0.58), 0.0, 1.0);
		if (quality_level >= 0.5 && eff_chroma > 0.008) {
			float off = 0.0065 * eff_chroma;
			float r = texture(TEXTURE, clamp(sample_uv + vec2(off, off * 0.18), vec2(0.001), vec2(0.999))).r;
			float b = texture(TEXTURE, clamp(sample_uv - vec2(off, off * 0.18), vec2(0.001), vec2(0.999))).b;
			col.r = mix(col.r, r, clamp(eff_chroma * 1.15, 0.0, 1.0));
			col.b = mix(col.b, b, clamp(eff_chroma * 1.15, 0.0, 1.0));
		}

		// Soft anime cheek blush, forehead dread hatch gloom, and iris glint / hollow staring eyes
		float eff_blush = clamp(max(blush_amt, expr_blush), 0.0, 1.0);
		float eff_gloom = clamp(max(expr_gloom, smoothstep(0.32, 0.85, eff_san) * 0.90), 0.0, 1.0);
		float eff_brow = clamp(max(brow_shadow, max(eff_gloom * 0.72, eff_san * 0.56)), 0.0, 1.0);
		vec2 le_c = (eye_l_box.xy + eye_l_box.zw) * 0.5;
		vec2 re_c = (eye_r_box.xy + eye_r_box.zw) * 0.5;
		vec2 e_sz = max((eye_l_box.zw - eye_l_box.xy) * 0.5, vec2(0.018, 0.010));
		if (eff_blush > 0.01) {
			float mask_atten = (has_mask > 0.5) ? 0.35 : 1.0;
			vec2 l_b = (fuv - (le_c + vec2(-e_sz.x * 0.12, e_sz.y * 2.15))) / max(e_sz * vec2(1.42, 1.00), vec2(0.020));
			vec2 r_b = (fuv - (re_c + vec2(e_sz.x * 0.12, e_sz.y * 2.15))) / max(e_sz * vec2(1.42, 1.00), vec2(0.020));
			float b_mask = clamp(exp(-dot(l_b, l_b) * 1.55) + exp(-dot(r_b, r_b) * 1.55), 0.0, 1.0);
			col = mix(col, col * vec3(1.04, 0.80, 0.83) + vec3(0.08, 0.014, 0.024), b_mask * eff_blush * 0.36 * mask_atten);
		}
		if (eff_brow > 0.01) {
			float eye_line = (le_c.y + re_c.y) * 0.5;
			float face_x = exp(-pow((fuv.x - face_center.x) / 0.145, 2.0));
			float upper_shade = smoothstep(eye_line + e_sz.y * 2.2, eye_line - e_sz.y * 2.4, fuv.y) * face_x;
			col = mix(col, col * vec3(0.32, 0.31, 0.42), upper_shade * eff_brow * 0.52);
		}
		// Silky gothic forehead dread wash (Nyquist-safe — zero vertical barcode shimmer!)
		if (eff_gloom > 0.01) {
			float eye_line_g = (le_c.y + re_c.y) * 0.5;
			float face_x_g = exp(-pow((fuv.x - face_center.x) / 0.155, 2.0));
			float band_y = smoothstep(eye_line_g + e_sz.y * 2.4, eye_line_g - e_sz.y * 2.2, fuv.y) * smoothstep(eye_line_g - e_sz.y * 10.5, eye_line_g - e_sz.y * 4.8, fuv.y);
			float soft_grain = 0.90 + 0.10 * sin(fuv.x * 110.0 + fuv.y * 14.0);
			float g_mask = clamp(band_y * face_x_g * soft_grain * eff_gloom, 0.0, 1.0);
			col = mix(col, col * vec3(0.24, 0.23, 0.35) + vec3(0.01, 0.012, 0.024), g_mask * 0.58);
		}
		// Iris highlight glint (+1: crisp anime sparkle on shock/smirk) vs hollowed dark stare (-1: mad/low-SAN!)
		if (abs(expr_iris_glint) > 0.02 && eff_blink < 0.65) {
			vec2 l_er = (fuv - le_c) / max(e_sz * vec2(0.86, 0.92), vec2(0.010, 0.006));
			vec2 r_er = (fuv - re_c) / max(e_sz * vec2(0.86, 0.92), vec2(0.010, 0.006));
			float l_in = 1.0 - smoothstep(0.45, 0.98, dot(l_er, l_er));
			float r_in = 1.0 - smoothstep(0.45, 0.98, dot(r_er, r_er));
			float eye_in = max(l_in, r_in);
			if (eye_in > 0.01) {
				float e_lum = dot(col, vec3(0.299, 0.587, 0.114));
				if (expr_iris_glint > 0.0) {
					float up_half = smoothstep(0.20, -0.55, min(l_er.y, r_er.y));
					float bright_sel = smoothstep(0.32, 0.78, e_lum);
					col += vec3(1.0, 0.98, 0.92) * eye_in * (bright_sel * 0.26 + up_half * bright_sel * 0.18) * expr_iris_glint;
				} else {
					float h_amt = clamp(-expr_iris_glint, 0.0, 1.0);
					float iris_sel = smoothstep(0.74, 0.12, e_lum) * eye_in;
					vec3 desaturated = vec3(e_lum) * vec3(0.62, 0.61, 0.70);
					col = mix(col, desaturated, iris_sel * h_amt * 0.68);
					col *= 1.0 - eye_in * h_amt * 0.22 * (1.0 - smoothstep(0.05, 0.38, e_lum) * 0.35);
				}
			}
		}
		if (speak_amp > 0.01) {
			float face_lift = exp(-dot((fuv - face_center) / vec2(0.14, 0.16), (fuv - face_center) / vec2(0.14, 0.16)));
			col *= 1.0 + face_lift * speak_amp * 0.045;
		}

		// Expression grading (v_tint.rgb safe — zero color squaring!)
		float luma = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(vec3(luma), col, expr_sat);
		col = max((col - vec3(0.5)) * expr_contrast + vec3(0.5), vec3(0.0));
		col *= expr_tint.rgb * tint.rgb * v_tint.rgb;

		// Atmospheric dark-scene integration (luma-aware so shadows absorb scene color while eyes stay crisp!)
		vec2 rdir_n = normalize(length(rim_dir) > 0.001 ? rim_dir : vec2(-0.72, -0.58));
		float amb_s = clamp(ambient_strength, 0.0, 0.85);
		// Bias ambient tint stronger onto shadows & lower torso so the character belongs INSIDE the scene!
		float shadow_weight = mix(0.52, 1.0, 1.0 - smoothstep(0.18, 0.86, luma));
		float torso_weight = mix(0.76, 1.0, smoothstep(0.22, 0.72, orig_uv.y));
		vec3 amb_mult = mix(vec3(1.0), scene_ambient_color * 1.12, amb_s * shadow_weight * torso_weight);
		// Gentle directional key-vs-fill wrap across the character silhouette (instant 3D volume!)
		float side_lit = clamp(dot(vec2((orig_uv.x - 0.5) * 2.0, (orig_uv.y - 0.35) * 0.8), rdir_n), -1.0, 1.0);
		float wrap_shade = mix(0.84, 1.04, side_lit * 0.5 + 0.5);
		col *= amb_mult * mix(1.0, wrap_shade, clamp(amb_s * 1.35, 0.0, 0.85));

		// Soft ambient bounce tint pulled gently into mid-darks
		col += scene_ambient_color * (1.0 - luma) * amb_s * 0.045;

		if (expr_vignette > 0.005) {
			float rdist = length((orig_uv - vec2(0.5, 0.40)) * vec2(1.15, 0.92));
			float vig = smoothstep(0.22, 0.66, rdist);
			col = mix(col, col * vec3(0.42, 0.38, 0.48), vig * expr_vignette * 0.52);
		}

		// Crisp directional silhouette rim light derived from live alpha gradient along rim_dir!
		if (quality_level >= 0.5 && rim_intensity > 0.005 && focus_dim < 0.96) {
			vec2 step_near = rdir_n * vec2(0.0052, 0.0039);
			vec2 step_far = rdir_n * vec2(0.0125, 0.0094);
			float a_near = texture(TEXTURE, clamp(sample_uv + step_near, vec2(0.001), vec2(0.999))).a;
			float a_far = texture(TEXTURE, clamp(sample_uv + step_far, vec2(0.001), vec2(0.999))).a;
			float grad = clamp((tex.a - a_near) * 1.55, 0.0, 1.0) * 0.62 + clamp((tex.a - a_far) * 0.95, 0.0, 1.0) * 0.38;
			float sil_rim = pow(smoothstep(0.06, 0.84, grad), 1.25) * smoothstep(0.30, 0.82, tex.a);
			// Also faint opposite-side cool kick so dark hair reads cleanly on dark rainy skies
			float a_opp = texture(TEXTURE, clamp(sample_uv - step_near * 0.9, vec2(0.001), vec2(0.999))).a;
			float opp_rim = pow(smoothstep(0.14, 0.90, clamp((tex.a - a_opp) * 1.3, 0.0, 1.0)), 1.5) * smoothstep(0.35, 0.85, tex.a);
			float side_bias = mix(0.28, 1.0, smoothstep(-0.65, 0.55, side_lit));
			float active_boost = mix(1.0, 0.36, clamp(focus_dim, 0.0, 1.0));
			vec3 key_rim = mix(rim_color, vec3(1.0, 0.98, 0.95), 0.24);
			col += key_rim * sil_rim * clamp(rim_intensity, 0.0, 1.5) * active_boost * side_bias * 0.82;
			col += mix(scene_ambient_color, rim_color, 0.35) * opp_rim * clamp(rim_intensity, 0.0, 1.5) * active_boost * 0.22;
		}

		// Soft atmospheric waist / ground mist dissolve integrating lower torso into background
		float fog_t = smoothstep(ground_fog_start, 0.99, orig_uv.y);
		col = mix(col, ground_fog_color, fog_t * fog_t * 0.48);

		// Cool/dim non-speaking listener recession so active speaker pops cleanly forward
		float dim_f = clamp(focus_dim, 0.0, 1.0);
		vec3 listener_col = col * vec3(0.56, 0.58, 0.68);
		col = mix(col, listener_col, dim_f);

		COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), alpha);
	}
}
