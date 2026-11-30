shader_type canvas_item;
render_mode unshaded;

uniform float intensity : hint_range(0.0, 1.0) = 0.65;
uniform float speed : hint_range(0.2, 2.5) = 1.0;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * speed;

	float cols = 34.0;
	float col_id = floor(uv.x * cols);
	float col_u = fract(uv.x * cols) - 0.5;
	float seed = hash11(col_id * 13.7 + 1.9);
	float col_speed = 0.28 + seed * 0.45;
	float y_scroll = fract(uv.y * 1.4 - t * col_speed + seed * 5.0);

	float head = smoothstep(0.045, 0.0, length(vec2(col_u * 1.8, (y_scroll - 0.12) * 3.5)));
	float trail_x = smoothstep(0.18, 0.0, abs(col_u));
	float trail_y = smoothstep(0.85, 0.12, y_scroll) * step(0.12, y_scroll);
	float streak = (head * 0.85 + trail_x * trail_y * 0.38) * step(0.35, seed);

	// Subtle cool mist condensation along edges.
	float edge_mist = smoothstep(0.22, 0.65, length((uv - vec2(0.5)) * vec2(0.95, 1.0)));
	float alpha = clamp((streak * 0.24 + edge_mist * 0.09) * intensity, 0.0, 0.42);
	vec3 tint = mix(vec3(0.58, 0.72, 0.78), vec3(0.82, 0.90, 0.94), head);
	COLOR = vec4(tint, alpha);
}
