shader_type canvas_item;
render_mode unshaded;

uniform float phase = 0.0;

// White butterflies drift beside the card; their wings open and close independently.
float butterfly(vec2 p, float time, float offset) {
    float cycle = fract(time * 0.105 + offset);
    vec2 center = vec2(15.0 + 3.3 * sin(time * 1.15 + offset * 13.0), 117.0 - cycle * 106.0);
    vec2 q = p - center;
    float flap = 0.42 + 0.58 * abs(sin(time * 4.5 + offset * 9.0));
    float x = abs(q.x);
    float upper = length((vec2(x, q.y) - vec2(2.5 * flap, -1.7)) / vec2(2.9 * flap + 0.7, 3.5));
    float lower = length((vec2(x, q.y) - vec2(2.0 * flap, 2.0)) / vec2(2.4 * flap + 0.6, 2.5));
    float wings = 1.0 - smoothstep(0.76, 1.08, min(upper, lower));
    float body = (1.0 - smoothstep(0.35, 0.85, abs(q.x))) * (1.0 - smoothstep(3.0, 4.1, abs(q.y)));
    float fade = smoothstep(0.0, 0.12, cycle) * (1.0 - smoothstep(0.86, 1.0, cycle));
    return max(wings * 0.9, body) * fade;
}

void fragment() {
    vec2 p = UV * vec2(30.0, 128.0);
    float t = TIME + phase;
    float forms = max(butterfly(p, t, 0.12), butterfly(p, t, 0.59));
    COLOR = vec4(vec3(0.98, 0.99, 0.94), forms * COLOR.a);
}
