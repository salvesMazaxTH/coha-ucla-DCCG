shader_type canvas_item;
// Large splash art for the menu: fades out toward one side and the bottom.

uniform float fade_from_right = 1.0; // 1 = fades toward the right edge
uniform float strength = 1.0;
uniform vec2 panel_size = vec2(640.0, 900.0);
varying vec2 panel_uv;

void vertex() {
	// Fixed to the menu panel, not the crop or the mirrored texture UVs.
	panel_uv = VERTEX / panel_size;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float x = mix(panel_uv.x, 1.0 - panel_uv.x, 1.0 - fade_from_right);
	float a = (1.0 - smoothstep(0.35, 1.0, x)) * (1.0 - smoothstep(0.6, 1.0, panel_uv.y));
	COLOR = vec4(tex.rgb * 0.85, tex.a * a * strength);
}
