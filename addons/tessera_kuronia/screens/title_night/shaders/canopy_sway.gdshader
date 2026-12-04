shader_type canvas_item;
// The leaves in a slow wind: only where `sway_mask` is white (the lit leaves; the branch under them
// is black and stands still), each part a bit out of step, and the glowing leaves breathe.
// `leaf_rect` (UV: left, top, right, bottom) can still limit the movement to a part of the picture.

uniform vec2 picture_size = vec2(1664.0, 936.0);
uniform sampler2D sway_mask : filter_linear;
uniform vec4 leaf_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float fade = 0.0;
uniform float amplitude = 1.6;
uniform float speed = 0.7;
uniform float glow_from = 0.55;
uniform float glow_breath = 0.1;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 a = smoothstep(leaf_rect.xy - vec2(fade, 0.0), leaf_rect.xy, UV);
	vec2 b = 1.0 - smoothstep(leaf_rect.zw, leaf_rect.zw + fade, UV);
	float w = a.x * b.y * texture(sway_mask, UV).r;
	float t = TIME * speed;
	vec2 wind = vec2(
		sin(t + UV.x * 9.0 + UV.y * 4.0) + 0.45 * sin(t * 2.1 + UV.x * 23.0),
		0.6 * cos(t * 0.8 + UV.x * 7.0 + UV.y * 11.0));
	vec4 c = texture(TEXTURE, UV - wind * amplitude * w / picture_size);
	float glow = smoothstep(glow_from, glow_from + 0.25, c.b) * w;
	c.rgb *= 1.0 + glow * glow_breath * sin(TIME * 0.7 + UV.x * 5.0);
	COLOR = c * tint;
}
