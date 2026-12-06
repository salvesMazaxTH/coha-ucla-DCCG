shader_type canvas_item;
render_mode unshaded;

// One card-local pass: smoked foil, closing aperture, and a waveform cut by the seal.
uniform float phase : hint_range(0.0, 1.0) = 0.0;

float stroke(float distance, float width) {
	return 1.0 - smoothstep(width, width + 0.006, distance);
}

void fragment() {
	vec4 tint = COLOR;
	vec2 p = (UV - 0.5) * 2.0;
	float t = phase;
	float open = 1.0 - smoothstep(0.04, 0.42, t);
	float in_fade = smoothstep(0.0, 0.10, t);
	float out_fade = 1.0 - smoothstep(0.58, 1.0, t);

	// Tight, rounded frame; two polished brackets meet across the card.
	vec2 k = abs(p) - vec2(0.74, 0.77);
	float rim_d = length(max(k, 0.0)) + min(max(k.x, k.y), 0.0) - 0.075;
	float inside = 1.0 - smoothstep(-0.018, 0.015, rim_d);
	float sweep = 1.0 - smoothstep(0.02, 0.19, abs(abs(p.y) - mix(0.08, 0.82, open)));
	float rim = stroke(abs(rim_d), 0.006) * (0.24 + 0.76 * sweep);
	float shoulder = smoothstep(0.36, 0.68, abs(p.x)) * inside;
	float ink = inside * (0.11 + 0.38 * sweep + 0.18 * shoulder);

	// Three engraved traces lose amplitude, then a silver slash replaces the sound.
	vec2 q = p + vec2(0.0, 0.19);
	float reach = 1.0 - smoothstep(mix(0.14, 0.67, open), mix(0.19, 0.75, open), abs(q.x));
	float wave = open * 0.14 * sin(q.x * 27.0) * (1.0 - abs(q.x));
	float trace = reach * (stroke(abs(q.y - wave), 0.013) + 0.26 *
		(stroke(abs(q.y - wave - 0.078), 0.006) + stroke(abs(q.y - wave + 0.078), 0.006)));
	trace *= 1.0 - smoothstep(0.28, 0.48, t);
	float seal = smoothstep(0.28, 0.45, t);
	vec2 d = vec2(q.x * 1.13, q.y);
	float circle = length(d);
	float mark = stroke(abs(circle - 0.225), 0.011) +
		stroke(abs(d.x + d.y) * 0.707, 0.017) * (1.0 - smoothstep(0.25, 0.27, circle));
	float engrave = stroke(abs(circle - 0.256), 0.002) * 0.35;
	float foil = clamp(rim + trace + seal * (mark + engrave), 0.0, 1.0);
	float hit = max(0.0, 1.0 - abs(t - 0.40) * 13.0) * 0.26 * sweep * inside;
	vec3 silver = mix(vec3(0.58, 0.63, 0.86), vec3(0.95, 0.94, 1.0), clamp(sweep + 0.45, 0.0, 1.0));
	COLOR = vec4(mix(vec3(0.075, 0.065, 0.14), silver, clamp(foil + hit, 0.0, 1.0)),
		clamp(ink + foil + hit, 0.0, 1.0) * in_fade * out_fade * tint.a);
}
