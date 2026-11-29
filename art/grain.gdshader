shader_type canvas_item;
render_mode unshaded;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 position = UV - vec2(0.5);
	float vignette = smoothstep(0.34, 0.72, length(position * vec2(1.0, 0.83)));
	float frame = mod(floor(TIME * 14.0), 120.0);
	float grain = hash12(floor(FRAGCOORD.xy) + vec2(frame * 17.3, frame * 9.7));
	float flicker = 0.94 + 0.06 * sin(TIME * 4.3 + sin(TIME * 11.1) * 0.5);
	vec4 film = vec4(vec3((0.18 + grain * 0.30) * flicker), 0.026 * grain * flicker);
	COLOR = mix(film, vec4(0.007, 0.016, 0.021, 0.36), vignette);
}
