shader_type canvas_item;
render_mode unshaded;

// One bounded quad. All geometry is local; no screen reads, blur, TIME or particles.
uniform float reveal : hint_range(0.0, 1.0) = 0.0;
uniform vec4 accent : source_color = vec4(0.81, 0.66, 0.99, 1.0);

float edge(float distance, float thickness) {
	return 1.0 - smoothstep(thickness, thickness + 1.05, distance);
}

void fragment() {
	vec4 tint = COLOR;
	vec2 p = UV * vec2(540.0, 112.0);
	vec2 d = abs(p - vec2(270.0, 56.0));
	float border = max(max(d.x - 253.0, d.y - 45.0), (d.x + d.y - 279.0) * 0.7071);
	float fill = 1.0 - smoothstep(-0.6, 1.0, border);
	float open = mix(20.0, 286.0, smoothstep(0.0, 0.34, reveal));
	float aperture = 1.0 - smoothstep(open - 15.0, open, d.x);
	float head = smoothstep(0.0, 0.12, reveal);
	float sweep_x = mix(40.0, 520.0, smoothstep(0.08, 0.72, reveal));
	float sweep = max(0.0, 1.0 - abs(p.x + (p.y - 56.0) * 1.4 - sweep_x) / 74.0);
	float rim = edge(abs(border), 0.45) * (0.50 + 0.45 * sweep);
	float etched = edge(abs(d.y - 39.0), 0.35) * (1.0 - smoothstep(188.0, 237.0, d.x)) * 0.24;
	vec2 moon = p - vec2(74.0, 56.0);
	float r = length(moon);
	float cut = length(moon - vec2(mix(-14.0, -2.5, smoothstep(0.07, 0.50, reveal)), -1.5));
	float eclipse = (1.0 - smoothstep(19.1, 20.3, r)) * smoothstep(17.8, 19.1, cut);
	float orbit = edge(abs(length(vec2(moon.x * 0.92 + moon.y * 0.27, moon.y * 1.19)) - 28.0), 0.35);
	float ring = edge(abs(r - 24.0), 0.38) * 0.70;
	float diamond = 1.0 - smoothstep(3.3, 4.7, abs(moon.x - 23.0) + abs(moon.y + 13.0));
	float separator = edge(abs(p.x - 393.0), 0.38) * (1.0 - smoothstep(20.0, 32.0, d.y)) * 0.50;
	float metal = clamp(rim + etched + ring + 0.40 * orbit + eclipse + diamond + separator, 0.0, 1.0);
	vec3 surface = mix(vec3(0.040, 0.029, 0.071), vec3(0.125, 0.080, 0.195), sweep * 0.36 + (1.0 - UV.y) * 0.25);
	vec3 foil = mix(accent.rgb * 0.78, vec3(1.0, 0.94, 0.79), clamp(sweep * 0.6 + diamond, 0.0, 1.0));
	COLOR = vec4(mix(surface, foil, metal), max(fill * 0.965, metal) * aperture * head * tint.a);
}
