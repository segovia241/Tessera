shader_type canvas_item;

uniform float amplitude = 0.0;
uniform float degrees_per_line = 0.0;
uniform float shift = 0.0;
uniform float offset_y = 0.0;
uniform bool vertical = false;

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	float line = floor(UV.y * size.y - offset_y) + shift + 1.0;
	float moved = amplitude * sin(radians(degrees_per_line * line));
	vec2 uv = UV;
	if (vertical) {
		uv.y += moved * TEXTURE_PIXEL_SIZE.y;
	} else {
		uv.x += moved * TEXTURE_PIXEL_SIZE.x;
	}
	COLOR = texture(TEXTURE, uv);
}
