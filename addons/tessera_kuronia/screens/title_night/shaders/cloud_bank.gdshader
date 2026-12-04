shader_type canvas_item;
// A loose bank of clouds drifting across the sky from right to left, once every `period` seconds
// (`phase` sets where it starts, `flip` mirrors it so one picture serves twice), at `top` (UV from the top) and `cloud_size` (UV of the screen),
// tinted to the night by `cloud_tint` (its alpha how much it shows). Drawn by the shader with
// decimals, so the slow drift is smooth however the game snaps nodes to whole pixels.

uniform sampler2D cloud : filter_linear_mipmap;
uniform vec2 cloud_size = vec2(0.42, 0.175);
uniform float top = 0.1;
uniform float period = 150.0;
uniform float phase = 0.0;
uniform bool flip = false;
uniform vec4 cloud_tint : source_color = vec4(0.42, 0.55, 0.9, 0.55);

void fragment() {
	float t = fract(TIME / period + phase);
	float left = 1.0 - t * (1.0 + cloud_size.x);
	vec2 local = (UV - vec2(left, top)) / cloud_size;
	vec4 c = vec4(0.0);
	if (local.x >= 0.0 && local.x <= 1.0 && local.y >= 0.0 && local.y <= 1.0) {
		c = texture(cloud, vec2(flip ? 1.0 - local.x : local.x, local.y));
		vec2 edge = min(local, 1.0 - local);
		c.a *= smoothstep(0.0, 0.03, edge.x) * smoothstep(0.0, 0.06, edge.y);
	}
	c.rgb *= cloud_tint.rgb;
	c.a *= cloud_tint.a;
	COLOR = c;
}
