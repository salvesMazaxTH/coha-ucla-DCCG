shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p * vec2(1.0, 0.65));
	float a = atan(p.y, p.x);
	float wind = pow(max(0.0, sin(a * 3.0 - TIME * 2.2 + r * 17.0)), 12.0);
	float ring = smoothstep(0.40, 0.48, r) * (1.0 - smoothstep(0.60, 0.72, r));
	COLOR = vec4(0.60, 0.88, 1.0, wind * ring * 0.38);
}
