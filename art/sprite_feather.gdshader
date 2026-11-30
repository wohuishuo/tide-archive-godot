shader_type canvas_item;
render_mode unshaded;

uniform float feather_x : hint_range(0.0, 0.48) = 0.22;
uniform float feather_top : hint_range(0.0, 0.48) = 0.20;
uniform float feather_bottom : hint_range(0.0, 0.48) = 0.26;
uniform float dim : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float ax = smoothstep(0.0, max(feather_x, 0.001), UV.x) * smoothstep(1.0, 1.0 - max(feather_x, 0.001), UV.x);
	float atop = smoothstep(0.0, max(feather_top, 0.001), UV.y);
	float abot = smoothstep(1.0, 1.0 - max(feather_bottom, 0.001), UV.y);
	float edge_mask = pow(clamp(ax * atop * abot, 0.0, 1.0), 1.15);

	// Soft elliptical radial corner softening so portraits blend seamlessly against bright skies.
	vec2 centered = (UV - vec2(0.5, 0.46)) * vec2(1.08, 0.90);
	float radial = 1.0 - smoothstep(0.32, 0.66, length(centered));
	float mask = clamp(edge_mask * mix(0.28, 1.0, radial), 0.0, 1.0);

	vec3 lit = tex.rgb * tint.rgb;
	vec3 dimmed = lit * vec3(0.54, 0.53, 0.58);
	vec3 final_rgb = mix(lit, dimmed, dim);
	COLOR = vec4(final_rgb, tex.a * tint.a * mask * COLOR.a);
}
