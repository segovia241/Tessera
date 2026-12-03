shader_type canvas_item;
// Front plants swaying: a pixel moves more the higher it is above `base_y` (0 top, 1 bottom of the
// picture), the left and right halves out of step.

uniform vec2 picture_size = vec2(640.0, 360.0);
uniform float amplitude = 3.0;
uniform float speed = 1.3;
uniform float base_y = 1.0;
uniform float reach = 0.32;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float h = clamp((base_y - UV.y) / reach, 0.0, 1.0);
	float side = UV.x < 0.5 ? 0.0 : 2.1;
	float wave = sin(TIME * speed + side + UV.y * 7.0) + 0.4 * sin(TIME * speed * 2.3 + side * 1.7 + UV.x * 12.0);
	vec2 shift = vec2(wave, wave * 0.3) * amplitude * h * h / picture_size;
	COLOR = texture(TEXTURE, UV - shift) * tint;
}
