shader_type canvas_item;
render_mode unshaded;

// Impact-only transient horror flash shader (GL Compatibility safe).
// Default strength=0.0 so all 2K anime artwork & UI render in 100% TRUE vivid original colors
// with ZERO muddy tone crushing, ZERO bloom blur, and ZERO chromatic aberration ghosting!
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float quality_level : hint_range(0.0, 2.0) = 2.0;
uniform float exposure : hint_range(0.75, 1.35) = 1.0;
uniform float tonemap_mix : hint_range(0.0, 1.0) = 0.0;
uniform float bloom_threshold : hint_range(0.40, 0.95) = 0.95;
uniform float bloom_intensity : hint_range(0.0, 0.65) = 0.0;
uniform vec4 halation_tint : source_color = vec4(1.0, 0.78, 0.64, 1.0);
uniform float ca_strength : hint_range(0.0, 0.025) = 0.0;
uniform float vignette_strength : hint_range(0.0, 0.85) = 0.0;
uniform vec4 vignette_color : source_color = vec4(0.025, 0.020, 0.035, 1.0);
uniform float grain_strength : hint_range(0.0, 0.08) = 0.0;

uniform float music_bass : hint_range(0.0, 1.0) = 0.0;
uniform float music_pulse : hint_range(0.0, 1.0) = 0.0;

uniform float impact_pulse : hint_range(0.0, 1.0) = 0.0;
uniform vec4 eclipse_tint : source_color = vec4(0.86, 0.14, 0.18, 1.0);

void fragment() {
	if (impact_pulse <= 0.005 || quality_level < 0.5) {
		COLOR = vec4(0.0);
	} else {
		vec2 centered = SCREEN_UV - vec2(0.5);
		float dist = length(centered * vec2(1.0, 0.88));
		float ecl_ring = smoothstep(0.28, 0.78, dist) * impact_pulse;
		float alpha = clamp(ecl_ring * 0.52 * max(strength, impact_pulse), 0.0, 0.62);
		COLOR = vec4(eclipse_tint.rgb, alpha);
	}
}
