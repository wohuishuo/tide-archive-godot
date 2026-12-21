shader_type canvas_item;
render_mode unshaded;

// Refined gothic astrolabe alchemy circle + subtle arcane ripple shader (GL Compatibility safe, zero NaN).
// Designed for razor-thin engraved filigree elegance (Reverse: 1999 / Fate aesthetic) that NEVER blinds UI text.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 spell_color : source_color = vec4(0.90, 0.72, 0.34, 1.0);
uniform vec2 center_uv = vec2(0.5, 0.38);
uniform float aspect : hint_range(0.3, 3.0) = 0.5625;
uniform float sigil_sides : hint_range(3.0, 8.0) = 5.0;
uniform float quality_level : hint_range(0.0, 2.0) = 2.0;

const float TAU_C = 6.28318530718;

// Crisp regular polygon/star ring distance field.
float star_ring(vec2 p, float r, float n, float rot) {
	float a = atan(p.y, p.x) + rot;
	float sector = TAU_C / max(n, 3.0);
	float half_s = sector * 0.5;
	float mod_a = mod(a + half_s, sector) - half_s;
	float d_poly = length(p) * cos(mod_a) - r * cos(half_s);
	return abs(d_poly);
}

// Fine crisp hairline ring helper.
float hairline(float d, float width) {
	return smoothstep(width, width * 0.22, d);
}

void fragment() {
	if (progress <= 0.002 || progress >= 0.998) {
		COLOR = vec4(0.0);
	} else {
		vec2 p = UV - center_uv;
		p.x *= aspect;
		float r = length(p);
		float angle = atan(p.y, p.x);

		// Graceful bloom-in, poised hold, clean dissolve-out.
		float fade_in = smoothstep(0.0, 0.16, progress);
		float fade_out = 1.0 - smoothstep(0.58, 1.0, progress);
		float env = fade_in * fade_out;

		// Refined compact scale (leaves edges & HUD/dialogue completely clear!).
		float sigil_scale = mix(0.62, 1.0, smoothstep(0.0, 0.26, progress)) + progress * 0.06;
		vec2 sp = p / max(sigil_scale, 0.001);
		float sr = length(sp);
		float rot_cw = progress * 1.45;
		float rot_ccw = -progress * 1.85;

		// 1. Razor-thin concentric engraved gothic astrolabe rings.
		float r_outer = hairline(abs(sr - 0.156), 0.0026);
		float r_bezel = hairline(abs(sr - 0.148), 0.0016) * 0.72;
		float r_mid = hairline(abs(sr - 0.122), 0.0022) * 0.90;
		float r_inner = hairline(abs(sr - 0.082), 0.0018) * 0.78;
		float r_core = hairline(abs(sr - 0.036), 0.0016) * 0.65;

		// Fine 60-degree astrolabe graduation ticks between mid & bezel rings.
		float tick_zone = smoothstep(0.0085, 0.0012, abs(sr - 0.135));
		float major_ticks = smoothstep(0.955, 0.992, cos((angle + rot_cw) * 12.0)) * tick_zone;
		float minor_ticks = smoothstep(0.92, 0.98, cos((angle + rot_cw) * 36.0)) * smoothstep(0.0042, 0.001, abs(sr - 0.142)) * 0.55;

		// Delicate dashed rune filigree band rotating counter-clockwise.
		float rune_band = smoothstep(0.0055, 0.0012, abs(sr - 0.104));
		float rune_glyphs = smoothstep(0.28, 0.72, sin((angle + rot_ccw) * 28.0)) * smoothstep(-0.15, 0.55, cos((angle - rot_cw * 0.7) * 11.0));
		float runes = rune_band * rune_glyphs * 0.68;

		// 2. Inscribed sacred geometry star polygon (crisp 1.8px lines!).
		float star_a = hairline(star_ring(sp, 0.120, sigil_sides, rot_ccw), 0.0023);
		float star_b = 0.0;
		if (quality_level >= 1.5) {
			star_b = hairline(star_ring(sp, 0.120, sigil_sides, rot_ccw + TAU_C / (max(sigil_sides, 3.0) * 2.0)), 0.0018) * 0.76;
		}

		// Delicate cardinal diamond nodes sitting on outer ring vertices.
		float node_sector = TAU_C / max(sigil_sides, 3.0);
		float node_a = mod(angle + rot_ccw + node_sector * 0.5, node_sector) - node_sector * 0.5;
		vec2 node_pos = vec2(cos(node_a), sin(node_a)) * sr - vec2(0.156, 0.0);
		float diamond = (abs(node_pos.x) + abs(node_pos.y));
		float nodes = smoothstep(0.0095, 0.0022, diamond) * 0.92;
		float node_ring = hairline(abs(diamond - 0.0115), 0.0016) * 0.60;

		float lines = clamp(
			r_outer + r_bezel + r_mid + r_inner + r_core +
			major_ticks * 0.78 + minor_ticks + runes +
			star_a + star_b + nodes + node_ring,
			0.0, 1.15
		);

		// Restrained atmospheric tint halo (strictly subtle so underlying combat cards stay razor-sharp!).
		float halo = exp(-abs(sr - 0.132) * 24.0) * 0.20 + exp(-sr * 13.0) * 0.10;

		// 3. Delicate expanding arcane ripple crest.
		float pulse_t = smoothstep(0.06, 0.96, progress);
		float wave_r = mix(0.06, 0.36, pulse_t);
		float wave_w = mix(0.006, 0.014, pulse_t);
		float ripple = exp(-pow((r - wave_r) / max(wave_w, 0.003), 2.0)) * (1.0 - pulse_t) * 0.55;

		// Crisp restrained ignition spark at center.
		float spark = exp(-r * 19.0) * (1.0 - smoothstep(0.0, 0.32, progress)) * 0.42;

		// Rich antique-toned color (never blown-out white!).
		float energy = (lines * 0.88 + halo) * env + ripple + spark;
		vec3 filigree_col = mix(spell_color.rgb, vec3(1.0, 0.95, 0.84), clamp(lines * 0.28 + spark * 0.45, 0.0, 0.42));
		float alpha = clamp(energy * spell_color.a * 0.72, 0.0, 0.64);

		COLOR = vec4(filigree_col, alpha);
	}
}
