shader_type canvas_item;
render_mode unshaded;

uniform bool halo_layer = false;
uniform float charge : hint_range(0.0, 1.0) = 1.0;
uniform float second_turn : hint_range(0.0, 1.0) = 1.0;
uniform float impulse : hint_range(0.0, 1.0) = 0.0;

float mask(float d, float w) { return 1.0 - smoothstep(-w, w, d); }
float octagon(vec2 p, vec2 half_size, float clip) {
	vec2 q = abs(p) - half_size;
	return max(max(q.x, q.y), (q.x + q.y + clip) * 0.7071);
}
float line_segment(vec2 p, vec2 a, vec2 b) {
	vec2 v = b - a;
	return length(p - a - v * clamp(dot(p - a, v) / dot(v, v), 0.0, 1.0));
}

void fragment() {
	vec4 tint = COLOR;
	float breath = 0.5 + 0.5 * sin(TIME * 2.25);
	if (halo_layer) {
		// A light tracing the actual plate edge; clip the center so the portrait stays untouched.
		vec2 p = (UV - 0.5) * vec2(166.0, 152.0);
		vec2 q = abs(p) - vec2(60.5, 54.5);
		float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 9.0;
		float lower_left = (1.0 - smoothstep(-50.0, 22.0, p.x)) * smoothstep(-19.0, 31.0, p.y);
		float upper_right = smoothstep(-8.0, 64.0, p.x) * (1.0 - smoothstep(-46.0, 17.0, p.y));
		float angle = atan(p.y, p.x);
		float travel = pow(0.5 + 0.5 * cos(angle * 2.0 - TIME * 1.8), 10.0);
		float bevel = mask(abs(d) - 0.65, 0.6);
		// A second, offset inlay follows the shoulder instead of filling the center with haze.
		float offset = 4.8 + sin(p.y * 0.052 + p.x * 0.017 + TIME * 1.12) * 1.3;
		float echo = mask(abs(d - offset) - 0.50, 0.60);
		float air = exp2(-abs(d - 2.9) * 0.29) * smoothstep(-4.2, 1.5, d);
		float strength = lower_left + upper_right * 0.60;
		float fine = echo * strength * (0.33 + 0.17 * breath + travel * 0.26);
		float alpha = bevel * strength * (0.63 + travel * 0.30)
			+ fine + air * strength * (0.20 + 0.23 * impulse);
		vec3 metal = mix(vec3(0.72, 0.43, 0.29), vec3(0.76, 0.55, 0.75), echo * 0.67);
		vec3 gold = mix(metal, vec3(1.0, 0.95, 0.75), bevel * (0.78 + 0.22 * travel));
		COLOR = vec4(gold, clamp(alpha, 0.0, 0.92) * charge) * tint;
	} else {
		vec2 xy = UV * vec2(67.0, 44.0);
		vec2 deck = xy - vec2(36.5, 22.0);
		float d = octagon(deck, vec2(27.5, 13.2), 5.2);
		float aa = max(0.43, fwidth(d) * 0.64);
		float body = mask(d, aa);
		float lip = mask(d, aa) - mask(d + 1.3, aa);
		float line = mask(abs(d + 2.1) - 0.27, 0.43);
		float y = smoothstep(-10.0, 12.0, deck.y);
		vec3 ink = mix(vec3(0.16, 0.095, 0.11), vec3(0.055, 0.040, 0.057), y);
		float brush = sin(deck.y * 7.8 + sin(deck.x * 1.56) * 1.8) * 0.017;
		vec3 bronze = mix(vec3(0.66, 0.44, 0.25), vec3(0.34, 0.20, 0.15), y);
		vec3 col = ink + brush + lip * bronze + line * bronze * 0.35;
		col += vec3(0.20, 0.13, 0.07) * mask(line_segment(xy, vec2(30.0, 10.8), vec2(54.0, 10.8)) - 0.3, 0.5);

		// Arched cabochon: bronze seat, translucent opal, and a faceted lumen.
		vec2 p = xy - vec2(18.5, 22.0);
		float jewel = max(length(p * vec2(1.01, 0.81)) - 11.0, (abs(p.x) + abs(p.y) * 0.55 - 12.8) * 0.86);
		float j = mask(jewel, 0.63);
		float bevel = j - mask(jewel + 2.0, 0.55);
		float inset = mask(jewel + 2.15, 0.58);
		vec3 metal = mix(vec3(0.40, 0.22, 0.13), vec3(0.93, 0.70, 0.41), clamp(0.51 - p.y * 0.045 + p.x * 0.014, 0.0, 1.0));
		float opal = exp2(-dot(p - vec2(-1.8, -3.8), p - vec2(-1.8, -3.8)) * 0.055);
		vec3 glass = mix(vec3(0.067, 0.090, 0.12), vec3(0.36, 0.21, 0.13), opal * (0.86 + 0.14 * breath));
		float iris = mask((abs(p.x) * 1.75 + abs(p.y) - 7.9) * 0.53, 0.53);
		float facet = smoothstep(-0.4, 0.4, p.x * 0.65 + p.y * 0.27);
		float glint = mask(line_segment(p, vec2(-4.0, -5.6), vec2(-2.5, -8.1)) - 0.39, 0.52);
		vec3 lumen = mix(vec3(1.0, 0.94, 0.77), vec3(0.85, 0.55, 0.31), facet);
		float split = 1.0 - mask(abs(p.x + p.y * 0.31) - 0.43, 0.42) * smoothstep(0.16, 0.85, impulse) * 0.86;
		vec3 ornament = metal * bevel + inset * glass
			+ iris * lumen * (0.70 + 0.17 * breath + 0.24 * impulse) * split
			+ glint * vec3(0.68, 0.53, 0.33);
		col = mix(col, ornament, j);

		// Two carved inlays are remaining turns; the opal itself is the single charge.
		vec2 a = xy - vec2(36.0, 28.6);
		vec2 b = xy - vec2(50.0, 28.6);
		float pa = mask(octagon(a, vec2(5.6, 1.45), 1.3), 0.55);
		float pb = mask(octagon(b, vec2(5.6, 1.45), 1.3), 0.55);
		vec3 off = vec3(0.22, 0.14, 0.13);
		vec3 light = vec3(0.99, 0.81, 0.52);
		col = mix(col, light, pa);
		col = mix(col, mix(off, light, second_turn), pb);
		float silhouette = max(body, j);
		float shadow = 0.31 * mask(min(d, jewel) - 2.1, 2.0);
		COLOR = vec4(col * (0.88 + 0.12 * charge), max(shadow, silhouette) * charge) * tint;
	}
}