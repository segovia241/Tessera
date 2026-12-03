shader_type canvas_item;
// A title drawn from a black and white picture (white fill, black lines, grey sides): the fill becomes
// silver metal with the forest's light moving over it, the lines the border's moving light
// (title_border.gdshaderinc) except for a thin dark line next to the fill, the grey the metal's
// shade. The title floats by a fraction of a pixel (in the UV, so the game's pixel snapping does not
// make it jump), its letters have a bevel (a light top edge and a darker bottom edge) and two points
// of the picture sparkle in turn.

#include "res://addons/tessera_kuronia/screens/title/shaders/title_border.gdshaderinc"

uniform vec3 top_colour : source_color = vec3(1.0);
uniform vec3 mid_colour : source_color = vec3(0.933, 0.949, 0.98);
uniform vec3 bottom_colour : source_color = vec3(0.706, 0.761, 0.847);
uniform vec3 line_colour : source_color = vec3(0.075, 0.122, 0.188);
// Where the metal's gradient starts and ends, from the picture's top (0) to its bottom (1).
uniform float from_v = 0.2;
uniform float to_v = 0.8;
// The node's scale turned round: the picture's pixels in one pixel of the screen.
uniform float texels_per_pixel = 5.0;
uniform float float_pixels = 1.0;
uniform float float_speed = 1.1;
uniform float sheen_strength = 0.14;
// The dark line kept between the fill and the textured border, in pixels of the screen.
uniform float edge_pixels = 2.0;
// The bevel: how much the fill's top edge is lit and its bottom edge darkened, and how wide (screen px).
uniform float bevel_light = 0.22;
uniform float bevel_dark = 0.18;
uniform float bevel_pixels = 1.0;
// Two points of the picture, in its pixels, that sparkle in turn (x below 0: none).
uniform vec2 spark_a = vec2(-1.0);
uniform vec2 spark_b = vec2(-1.0);
uniform float spark_period = 8.0;
// Where in the period this title's sparkles fall (0 to 1), so two titles can take turns.
uniform float spark_phase = 0.0;
uniform vec3 spark_colour : source_color = vec3(0.86, 0.94, 1.0);

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

float spark(vec2 p, vec2 at, float phase) {
	if (at.x < 0.0) {
		return 0.0;
	}
	vec2 d = (p - at) / texels_per_pixel;
	float t = fract(TIME / spark_period + phase);
	float life = smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.05, 0.2, t));
	float arms = exp(-abs(d.x) * 1.1) * exp(-abs(d.y) * 0.14) + exp(-abs(d.y) * 1.1) * exp(-abs(d.x) * 0.14);
	return (arms * 1.2 + exp(-dot(d, d) * 0.15) * 1.3) * life;
}

void fragment() {
	vec2 uv = UV + vec2(0.0, sin(TIME * float_speed) * float_pixels * texels_per_pixel * TEXTURE_PIXEL_SIZE.y);
	vec4 c = texture(TEXTURE, uv);
	float l = dot(c.rgb, vec3(0.333));
	float t = smoothstep(from_v, to_v, uv.y);
	vec3 fill = t < 0.5 ? mix(top_colour, mid_colour, t * 2.0) : mix(mid_colour, bottom_colour, t * 2.0 - 1.0);
	vec2 sp = SCREEN_UV * vec2(640.0, 360.0);
	float n = border_noise(sp * 0.035 + vec2(TIME * 0.12, TIME * 0.04)) * 0.65
			+ border_noise(sp * 0.08 - vec2(TIME * 0.07, 0.0)) * 0.35;
	vec3 lit = fill + vec3(sheen_strength) * (smoothstep(0.5, 0.85, n) - 0.2 * (1.0 - smoothstep(0.2, 0.45, n)));
	float near_fill = 0.0;
	for (int i = 0; i < 8; i++) {
		float angle = float(i) * 0.7854;
		vec4 q = texture(TEXTURE, uv + vec2(cos(angle), sin(angle)) * edge_pixels * texels_per_pixel * TEXTURE_PIXEL_SIZE);
		near_fill = max(near_fill, smoothstep(0.55, 0.8, dot(q.rgb, vec3(0.333))) * q.a);
	}
	vec3 edge = mix(border_colour(line_colour, sp, TIME), line_colour, near_fill);
	vec2 bevel_step = vec2(0.0, bevel_pixels * texels_per_pixel * TEXTURE_PIXEL_SIZE.y);
	vec4 above = texture(TEXTURE, uv - bevel_step);
	vec4 below = texture(TEXTURE, uv + bevel_step);
	float fill_above = smoothstep(0.55, 0.8, dot(above.rgb, vec3(0.333))) * above.a;
	float fill_below = smoothstep(0.55, 0.8, dot(below.rgb, vec3(0.333))) * below.a;
	lit += vec3(bevel_light) * (1.0 - fill_above) - vec3(bevel_dark) * (1.0 - fill_below);
	vec3 o = l < 0.3 ? edge : (l < 0.9 ? mix(bottom_colour, lit, smoothstep(0.75, 0.9, l)) : lit);
	vec2 p = uv / TEXTURE_PIXEL_SIZE;
	float s = spark(p, spark_a, spark_phase) + spark(p, spark_b, spark_phase + 0.25);
	o += spark_colour * s;
	COLOR = vec4(o, max(c.a, clamp(s, 0.0, 1.0)) * tint.a);
}
