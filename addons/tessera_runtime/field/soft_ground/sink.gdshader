shader_type canvas_item;
// A character sunk in soft ground (`TesseraActor`, `TSoftGround`): the bottom `depth` rows of each
// frame are not drawn, and the `edge` rows over them fade into the ground.

uniform float frame_height = 32.0;
uniform float depth = 0.0;
uniform float edge = 0.0;

void fragment() {
	float row = floor(UV.y / TEXTURE_PIXEL_SIZE.y);
	float from_bottom = frame_height - mod(row, frame_height);
	vec4 colour = COLOR;
	if (from_bottom <= depth) {
		colour.a = 0.0;
	} else if (from_bottom <= depth + edge) {
		colour.a *= (from_bottom - depth) / (edge + 1.0);
	}
	COLOR = colour;
}
