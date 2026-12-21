shader_type canvas_item;
render_mode unshaded;

// Final single-pass composite shader for the transparent Live2DPuppet SubViewportTexture.
// Guarantees zero overlapping alpha-seam artifacts across 24+ Polygon2D layers while adding
// soft bottom bust dissolve, speaker dim/tint, expression grading, subtle anime rim gleam,
// blush / dread brow shadow, and impact chromatic aberration (GL Compatibility safe, zero NaN).
uniform float quality_level : hint_range(0.0, 2.0) = 2.0;
uniform float dim : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 expr_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float expr_contrast : hint_range(0.7, 1.4) = 1.0;
uniform float expr_sat : hint_range(0.5, 1.4) = 1.0;
uniform float expr_vignette : hint_range(0.0, 1.0) = 0.0;

uniform vec2 head_center = vec2(0.50, 0.22);
uniform vec2 left_eye = vec2(0.45, 0.23);
uniform vec2 right_eye = vec2(0.55, 0.23);
uniform vec2 eye_size = vec2(0.03, 0.015);
uniform float blush_amt : hint_range(0.0, 1.0) = 0.0;
uniform float brow_shadow : hint_range(0.0, 1.0) = 0.0;
uniform float speak_amp : hint_range(0.0, 1.0) = 0.0;

uniform vec4 rim_color : source_color = vec4(0.95, 0.68, 0.34, 1.0);
uniform float rim_strength : hint_range(0.0, 1.5) = 0.36;
uniform float rim_side : hint_range(-1.0, 1.0) = 0.65;
uniform float chroma_split : hint_range(0.0, 1.0) = 0.0;
uniform float bottom_fade_start : hint_range(0.70, 0.99) = 0.90;

void fragment() {
	vec2 uv = UV;
	vec4 tex = texture(TEXTURE, uv);
	float bust_fade = smoothstep(0.998, bottom_fade_start, uv.y);
	float alpha = clamp(tex.a * bust_fade * tint.a * COLOR.a, 0.0, 1.0);

	if (alpha <= 0.003) {
		COLOR = vec4(0.0);
	} else {
		vec3 col = tex.rgb;
		if (quality_level >= 0.5 && chroma_split > 0.005) {
			float off = 0.008 * chroma_split;
			float r = texture(TEXTURE, clamp(uv + vec2(off, off * 0.2), vec2(0.001), vec2(0.999))).r;
			float b = texture(TEXTURE, clamp(uv - vec2(off, off * 0.2), vec2(0.001), vec2(0.999))).b;
			col.r = r;
			col.b = b;
		}

		// Soft anime cheek blush & forehead dread shadow synced to expression state.
		if (blush_amt > 0.01) {
			vec2 l_b = (uv - (left_eye + vec2(-eye_size.x * 0.15, eye_size.y * 1.45))) / max(eye_size * vec2(1.20, 0.68), vec2(0.020));
			vec2 r_b = (uv - (right_eye + vec2(eye_size.x * 0.15, eye_size.y * 1.45))) / max(eye_size * vec2(1.20, 0.68), vec2(0.020));
			float b_mask = clamp(exp(-dot(l_b, l_b) * 1.6) + exp(-dot(r_b, r_b) * 1.6), 0.0, 1.0);
			col = mix(col, col * vec3(1.04, 0.74, 0.78) + vec3(0.11, 0.02, 0.04), b_mask * blush_amt * 0.42);
		}
		if (brow_shadow > 0.01) {
			float eye_line = (left_eye.y + right_eye.y) * 0.5;
			float face_x = exp(-pow((uv.x - head_center.x) / 0.22, 2.0));
			float e_sy = max(eye_size.y, 0.015);
			float upper_shade = smoothstep(eye_line + e_sy * 1.35, eye_line - e_sy * 1.55, uv.y) * face_x;
			col = mix(col, col * vec3(0.32, 0.28, 0.42), upper_shade * brow_shadow * 0.65);
		}
		if (speak_amp > 0.01) {
			float face_lift = exp(-dot((uv - head_center) / vec2(0.16, 0.18), (uv - head_center) / vec2(0.16, 0.18)));
			col *= 1.0 + face_lift * speak_amp * 0.05;
		}

		// Expression grading.
		float luma = dot(col, vec3(0.299, 0.587, 0.114));
		col = mix(vec3(luma), col, expr_sat);
		col = max((col - vec3(0.5)) * expr_contrast + vec3(0.5), vec3(0.0));
		col *= expr_tint.rgb * tint.rgb;

		if (expr_vignette > 0.005) {
			float rdist = length((uv - vec2(0.5, 0.44)) * vec2(1.1, 0.9));
			float vig = smoothstep(0.22, 0.64, rdist);
			col = mix(col, col * vec3(0.45, 0.40, 0.50), vig * expr_vignette * 0.55);
		}

		// Delicate feathered silhouette rim light hugging the true transparent alpha contour!
		if (quality_level >= 0.5 && rim_strength > 0.005) {
			float side_sign = rim_side >= 0.0 ? 1.0 : -1.0;
			float side_factor = clamp(0.5 + (uv.x - 0.5) * 2.2 * side_sign * abs(rim_side), 0.0, 1.0);
			float a_near = texture(TEXTURE, clamp(uv + vec2(side_sign * 0.0046, -0.0032), vec2(0.001), vec2(0.999))).a;
			float a_far = texture(TEXTURE, clamp(uv + vec2(side_sign * 0.0095, -0.0062), vec2(0.001), vec2(0.999))).a;
			float grad = clamp((tex.a - a_near) * 1.35, 0.0, 1.0) * 0.65 + clamp((tex.a - a_far) * 0.85, 0.0, 1.0) * 0.35;
			float sil_rim = pow(smoothstep(0.08, 0.88, grad), 1.35) * smoothstep(0.35, 0.85, tex.a);
			vec3 soft_rim = mix(rim_color.rgb, vec3(1.0, 0.96, 0.90), 0.32);
			col += soft_rim * sil_rim * clamp(rim_strength, 0.0, 1.1) * (1.0 - dim * 0.65) * mix(0.28, 1.0, side_factor) * 0.30;
		}

		// Speaker dim recession.
		vec3 dimmed = col * vec3(0.54, 0.53, 0.58);
		col = mix(col, dimmed, clamp(dim, 0.0, 1.0));

		COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), alpha);
	}
}
