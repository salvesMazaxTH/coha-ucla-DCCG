shader_type canvas_item;
// Burn-away dissolve for code-drawn cards: value noise in local space eats
// the card from the top, leaving a glowing ember edge.

uniform bool resurrection = false;
uniform bool spectral = false;
uniform vec2 size = vec2(120.0, 170.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 edge_color : source_color = vec4(1.0, 0.55, 0.15, 1.0);
varying vec2 local;

void vertex() {
	local = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 uv = local / size;
	float n = noise(uv * vec2(5.0, 7.0)) * 0.6 + noise(uv * vec2(16.0, 22.0)) * 0.4;
	n = n * 0.7 + clamp(uv.y, 0.0, 1.0) * 0.3;
	if (resurrection) {
		float warp = noise(uv * vec2(4.0, 8.0)) - 0.5;
		float grain = noise(uv * vec2(28.0, 38.0));
		float veins = abs(noise(vec2(uv.x * 9.0 + warp * 2.0, uv.y * 3.0)) - 0.5);
		float growth = 0.52 * (1.0 - uv.y) + 0.22 * n + 0.16 * grain + 0.10 * (1.0 - veins);
		if (spectral) {
			growth = 0.45 * length((uv - vec2(0.5, 0.38)) * vec2(1.15, 1.0)) + 0.36 * n + 0.19 * grain;
		}
		float reveal = (1.0 - progress) * 1.16;
		float seam = reveal - growth;
		if (seam < 0.0) {
			discard;
		}
		float rim = 1.0 - smoothstep(0.005, 0.12, seam);
		float filaments = (1.0 - smoothstep(0.02, 0.11, veins)) * rim;
		vec3 light = edge_color.rgb * (0.7 + 0.8 * grain) + filaments * vec3(0.45, 0.52, 0.62);
		COLOR.rgb = mix(COLOR.rgb, light, rim * 0.82) + rim * rim * edge_color.rgb * 0.26;
	} else {
	float d = n - (progress * 1.2 - 0.1);
	if (d < 0.0) {
		discard;
	}
	float e = 1.0 - smoothstep(0.0, 0.08, d);
	COLOR.rgb = mix(COLOR.rgb, edge_color.rgb * 1.8, e * step(0.001, progress));
	}
}
