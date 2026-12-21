shader_type canvas_item;
render_mode unshaded;

// Ultra-clean uniform Ken Burns micro-pan/scale backdrop shader (GL Compatibility safe).
// Discontinuous aux_map/luma UV tearing removed so 2K artwork stays 100% razor-sharp
// with ZERO ghosting/double-edges and 100% true original RGB colors (haze_strength=0.0).
uniform vec2 pointer_offset = vec2(0.0, 0.0);
uniform vec2 drift_offset = vec2(0.0, 0.0);
uniform float parallax_strength : hint_range(0.0, 0.06) = 0.010;
uniform float drift_amp : hint_range(0.0, 0.03) = 0.004;
uniform float drift_speed : hint_range(0.0, 2.0) = 0.22;
uniform float overscan : hint_range(0.0, 0.15) = 0.025;
uniform float music_bass : hint_range(0.0, 1.0) = 0.0;
uniform vec4 haze_color : source_color = vec4(0.09, 0.13, 0.16, 1.0);
uniform float haze_strength : hint_range(0.0, 0.35) = 0.0;
uniform float quality_level : hint_range(0.0, 2.0) = 2.0;
uniform float active : hint_range(0.0, 1.0) = 1.0;

uniform sampler2D aux_map : hint_default_black, filter_linear;
uniform float has_aux_map : hint_range(0.0, 1.0) = 0.0;

varying vec4 v_tint;

void vertex() {
	v_tint = COLOR;
}

void fragment() {
	if (active <= 0.005 || quality_level < 0.5) {
		COLOR = texture(TEXTURE, UV) * v_tint;
	} else {
		float zoom_scale = clamp(1.0 - overscan, 0.85, 1.0);
		vec2 base_uv = (UV - vec2(0.5)) * zoom_scale + vec2(0.5);

		// Exact seamless wrap at 50*PI (0.72 * 50*PI = 36*PI) avoids float drift with zero seam pop.
		float t = mod(TIME * drift_speed, 157.07963);
		vec2 auto_drift = vec2(sin(t) * 0.80, cos(t * 0.72) * 0.50) * drift_amp;
		vec2 cam = clamp(pointer_offset, vec2(-1.0), vec2(1.0)) * (parallax_strength * 0.45) + drift_offset * (parallax_strength * 0.45) + auto_drift;
		vec2 max_pan = vec2((1.0 - zoom_scale) * 0.48);
		cam = clamp(cam, -max_pan, max_pan);

		vec2 sample_uv = clamp(base_uv - cam * active, vec2(0.001), vec2(0.999));
		COLOR = texture(TEXTURE, sample_uv) * v_tint;
	}
}
