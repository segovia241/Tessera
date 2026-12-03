shader_type canvas_item;
// The outer border of a title (or its shadow): the picture's shape grown by `radius` pixels of the
// screen, in one colour, with the smoke of title_border.gdshaderinc (`textured` 0 for a shadow). It
// floats with title_metal.gdshader; `lift` below 1 leaves a shadow nearer the ground.

#include "res://addons/tessera_kuronia/screens/title/shaders/title_border.gdshaderinc"

uniform vec4 rim_colour : source_color = vec4(0.075, 0.122, 0.188, 1.0);
uniform float radius = 2.0;
uniform float texels_per_pixel = 5.0;
uniform float float_pixels = 1.0;
uniform float float_speed = 1.1;
uniform float lift = 1.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 uv = UV + vec2(0.0, sin(TIME * float_speed) * float_pixels * lift * texels_per_pixel * TEXTURE_PIXEL_SIZE.y);
	float a = texture(TEXTURE, uv).a;
	for (int i = 0; i < 16; i++) {
		float angle = float(i) * 0.3927;
		for (int k = 1; k <= 2; k++) {
			vec2 o = vec2(cos(angle), sin(angle)) * radius * float(k) * 0.5 * texels_per_pixel * TEXTURE_PIXEL_SIZE;
			a = max(a, texture(TEXTURE, uv + o).a);
		}
	}
	COLOR = vec4(border_colour(rim_colour.rgb, SCREEN_UV * vec2(640.0, 360.0), TIME), a * rim_colour.a * tint.a);
}
