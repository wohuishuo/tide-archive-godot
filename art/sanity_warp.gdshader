shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centered = uv - vec2(0.5);
	float dist = length(centered * vec2(1.0, 0.85));
	float edge = smoothstep(0.18, 0.74, dist);

	float phase = TIME * 2.2 + TIME * intensity * 1.4;
	vec2 wave = vec2(
		sin(uv.y * 18.0 + phase) + 0.45 * cos(uv.y * 8.0 - TIME * 1.3),
		cos(uv.x * 15.0 - phase * 0.85)
	);
	vec2 warped_uv = clamp(uv + wave * (0.0045 * intensity * (0.35 + edge)), vec2(0.001), vec2(0.999));

	vec2 dir = length(centered) > 0.0001 ? normalize(centered) : vec2(1.0, 0.0);
	vec2 chroma = dir * (0.0036 * intensity * (0.25 + edge));

	float r = texture(screen_tex, clamp(warped_uv + chroma, vec2(0.001), vec2(0.999))).r;
	float g = texture(screen_tex, warped_uv).g;
	float b = texture(screen_tex, clamp(warped_uv - chroma, vec2(0.001), vec2(0.999))).b;

	vec3 col = vec3(r, g, b);
	float edge_dark = smoothstep(0.26, 0.78, dist) * (0.58 * intensity);
	col = mix(col, vec3(0.015, 0.025, 0.032), clamp(edge_dark, 0.0, 0.85));
	COLOR = vec4(col, smoothstep(0.0, 0.06, intensity));
}
