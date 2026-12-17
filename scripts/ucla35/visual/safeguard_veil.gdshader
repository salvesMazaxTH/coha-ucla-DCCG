shader_type canvas_item;
render_mode unshaded, blend_add;
// Salvaguarda: a shimmering veil that hugs the card instead of a dome (in the spirit of Hexproof in
// MTG Arena). Mist drifts up along the border, an iridescent sheen sweeps across the face now and then,
// and a few motes rise out of the veil. Additive and faint, so the art stays readable.

uniform vec2 rect_size = vec2(160.0, 200.0);
uniform float margin = 14.0;          // room around the face, in px
uniform float corner_radius = 10.0;
uniform float phase = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 px = UV * rect_size;
	vec2 center = rect_size * 0.5;
	float d = rounded_box(px - center, center - vec2(margin), corner_radius);
	float t = TIME + phase;
	float scale = rect_size.x;

	// Veil: flowing mist in a band around the border, thicker outside, fading into the face.
	float n = fbm(px / (scale * 0.16) + vec2(0.0, t * 0.55));
	float outside = exp(-pow(max(d, 0.0) / (margin * 0.6), 2.0));
	float inside = smoothstep(-margin * 0.85, 0.0, d);
	float band = d > 0.0 ? outside : inside;
	float veil = band * smoothstep(0.28, 0.85, n) * 0.55;
	// Thin bright rim, broken up by the same mist so it shimmers.
	float rim = exp(-pow(d / 1.6, 2.0)) * (0.35 + 0.65 * n) * 0.5;

	// Sheen: a soft diagonal band crossing the face about every 3.5 s.
	float diag = (px.x + px.y * 0.55) / (rect_size.x + rect_size.y * 0.55);
	float sweep = fract(t * 0.285) * 1.8 - 0.4;
	float sheen = exp(-pow((diag - sweep) / 0.055, 2.0)) * (1.0 - smoothstep(-2.0, 0.0, d)) * 0.22;

	// Motes: sparse grid cells, each a small dot drifting upward and fading.
	vec2 cell_size = vec2(scale * 0.12);
	vec2 drift = px + vec2(0.0, t * scale * 0.09);
	vec2 cell = floor(drift / cell_size);
	float h = hash(cell);
	vec2 dot_pos = (cell + vec2(0.2 + 0.6 * hash(cell + 3.1), 0.2 + 0.6 * h)) * cell_size;
	float twinkle = 0.5 + 0.5 * sin(t * 3.0 + h * 40.0);
	float mote = step(0.72, h) * twinkle * smoothstep(scale * 0.022, 0.0, length(drift - dot_pos));
	mote *= exp(-pow(abs(d) / (margin * 0.9), 2.0));

	// Iridescent tint: mint drifting to pale blue and lilac.
	float hue = 0.5 + 0.5 * sin(diag * 8.0 + n * 3.0 - t * 1.3);
	vec3 color = mix(vec3(0.62, 0.95, 0.82), vec3(0.68, 0.80, 1.0), hue);
	color = mix(color, vec3(0.86, 0.76, 1.0), 0.35 * (1.0 - hue) * sheen * 4.0);

	float alpha = clamp(veil + rim + sheen + mote, 0.0, 0.85);
	COLOR = vec4(color, alpha);
}
