shader_type canvas_item;
render_mode unshaded;

float noise(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 position = UV - vec2(0.5);
	float vignette = smoothstep(0.35, 0.70, length(position * vec2(1.0, 0.83)));
	float grain = noise(floor(FRAGCOORD.xy) + floor(TIME * 13.0) * 31.0);
	float drift = sin(UV.y * 16.0 + TIME * 0.24) * 0.003;
	COLOR = vec4(vec3(0.19 + grain * 0.30), 0.024 * grain + drift);
	COLOR = mix(COLOR, vec4(0.007, 0.016, 0.021, .34), vignette);
}
