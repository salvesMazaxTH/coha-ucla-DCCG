shader_type canvas_item;
render_mode unshaded;

uniform bool hud_indicator = false;
varying float tint_alpha;

void vertex() {
	tint_alpha = COLOR.a;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(131.9, 287.1))) * 41813.13);
}

float terrain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

float crater(vec2 p, vec2 center, float radius) {
	vec2 d = (p - center) / radius;
	float r = length(d);
	float floor_shade = 1.0 - smoothstep(0.20, 0.88, r);
	float rim = smoothstep(0.62, 0.80, r) * (1.0 - smoothstep(0.80, 1.0, r));
	return -0.095 * floor_shade + 0.11 * rim * (0.55 + 0.42 * d.y);
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float disc = 1.0 - smoothstep(0.715, 0.726, r);
	float halo = exp(-max(r - 0.69, 0.0) * 19.0) * (1.0 - smoothstep(0.86, 1.0, r));
	float base = terrain(p * 5.2) * 0.27 + terrain(p * 11.0 + 3.1) * 0.10;
	float seas = smoothstep(0.17, 0.31, base) * 0.28;
	float craters = crater(p, vec2(-0.12, 0.32), 0.19)
		+ crater(p, vec2(0.34, -0.17), 0.13)
		+ crater(p, vec2(-0.31, -0.22), 0.15)
		+ crater(p, vec2(0.14, 0.13), 0.075);
	float light = clamp(1.03 - seas + craters - 0.17 * r + 0.10 * (-p.x - p.y), 0.35, 1.0);
	vec3 moon = mix(vec3(0.29, 0.39, 0.54), vec3(0.92, 0.95, 1.0), light);
	vec3 glow = vec3(0.46, 0.63, 0.85);
	float alpha = max(disc, 0.20 * halo);
	if (hud_indicator) {
		float breath = 0.5 + 0.5 * sin(TIME * 2.1);
		float orbit = 1.0 - smoothstep(0.0, 0.035, abs(r - 0.87));
		float angle = atan(p.y, p.x);
		float rim_light = pow(max(0.0, cos(angle - TIME * 0.7)), 4.0);
		glow = mix(vec3(0.44, 0.60, 0.87), vec3(0.79, 0.88, 1.0), rim_light);
		alpha = max(disc, max((0.32 + 0.31 * breath) * halo, (0.18 + 0.35 * rim_light) * orbit));
	}
	COLOR = vec4(mix(glow, moon, disc), alpha * tint_alpha);
}
