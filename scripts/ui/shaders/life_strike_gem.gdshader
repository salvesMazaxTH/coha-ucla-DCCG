shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float beat = 0.70 + 0.30 * sin(TIME * 3.4);
	// The gem and its number stay clear; layered luminous filaments occupy the space around it.
	float rim = exp(-pow((r - 0.40) * 30.0, 2.0));
	float outer = exp(-pow((r - 0.59) * 13.0, 2.0));
	float engraving = smoothstep(0.05, 0.8, sin(a * 7.0 + sin(a * 3.0) * 0.8 + TIME * 0.8));
	float traveling = pow(max(0.0, cos(a - TIME * 1.8)), 14.0) * exp(-pow((r - 0.62) * 9.0, 2.0));
	float rays = pow(abs(cos(a * 2.0 + 0.25)), 18.0) * smoothstep(0.43, 0.52, r) * (1.0 - smoothstep(0.75, 0.96, r));
	float haze = exp(-pow((r - 0.51) * 4.6, 2.0)) * smoothstep(0.34, 0.43, r) * 0.20;
	float alpha = clamp(rim * (0.72 + 0.28 * beat) + outer * engraving * 0.45 + traveling * 0.75 + rays * 0.35 * beat + haze, 0.0, 0.95);
	COLOR = vec4(mix(vec3(0.12, 0.95, 0.48), vec3(0.95, 1.0, 0.69), max(traveling, rays * 0.7)), alpha);
}
