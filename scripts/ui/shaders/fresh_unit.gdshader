shader_type canvas_item;

uniform float grayscale_amount : hint_range(0.0, 1.0) = 0.72;
uniform float opacity : hint_range(0.0, 1.0) = 0.72;

void fragment() {
	vec4 color = COLOR;
	float luminance = dot(color.rgb, vec3(0.299, 0.587, 0.114));
	color.rgb = mix(color.rgb, vec3(luminance), grayscale_amount);
	color.a *= opacity;
	COLOR = color;
}
