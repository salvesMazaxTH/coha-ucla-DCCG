shader_type canvas_item;
render_mode unshaded;

// Two mirrored narrow strips. Logical pixels stay identical on desktop and mobile.
// No noise textures, screen reads, particles or per-pixel loops.
uniform float phase = 0.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * vec2(22.0, 128.0);
	float t = TIME + phase;
	float breath = 0.5 - 0.5 * cos(t * 1.8);
	float envelope = 1.0 - smoothstep(26.0, 62.0, abs(p.y));
	float fold = (1.6 + 1.5 * breath) * sin(p.y * 0.086 + t * 1.45);
	float rail = abs(p.x - fold);
	float halo = (1.0 - smoothstep(0.9, 6.7, rail)) * 0.43 * envelope;
	float silk = (1.0 - smoothstep(0.4, 1.95, rail)) * envelope * (0.54 + 0.34 * breath);
	// A slower highlight runs outward along the silk, then fades rather than flashing.
	float sweep_y = mix(6.0, 60.0, fract(t * 0.46));
	float sweep = (1.0 - smoothstep(0.0, 13.0, abs(abs(p.y) - sweep_y))) * envelope;
	float glint = (1.0 - smoothstep(0.25, 1.1, rail)) * sweep * 0.6;
	// Ivory, almond-shaped olive-leaf engraving at the fold.
	float leaf_y = p.y + 4.0;
	float leaf_x = p.x - 0.15 * leaf_y;
	float leaf_distance = abs(leaf_x) + abs(leaf_y) * 0.36;
	float leaf = (1.0 - smoothstep(2.9, 4.0, leaf_distance)) * 0.82;
	float spine = (1.0 - smoothstep(0.05, 0.85, abs(leaf_x))) * leaf;
	float alpha = clamp(halo + silk + leaf + glint, 0.0, 0.96);
	vec3 jade = vec3(0.29, 0.79, 0.63);
	vec3 ivory = vec3(0.98, 0.96, 0.80);
	float gleam = clamp(silk * 0.6 + glint + leaf * 0.48 + spine * 0.46, 0.0, 1.0);
	COLOR = vec4(mix(jade, ivory, gleam) * tint.rgb, alpha * tint.a);
}
