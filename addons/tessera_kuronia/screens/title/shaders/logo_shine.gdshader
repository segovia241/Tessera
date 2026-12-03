shader_type canvas_item;
// The lettering floating up and down and, once every `period` seconds, a soft light crossing
// its bright metal (about 3 s, then nothing until the next one). The float is drawn by the shader with decimals (the texture filtered linearly), not
// by moving the node: the game snaps nodes to whole pixels, which made a slow float jump. The
// lettering's shadow uses the same material, so it floats with it.

uniform float float_pixels = 2.5;
uniform float float_period = 4.0;
uniform float period = 14.0;
uniform float width = 0.07;
uniform float strength = 0.3;
uniform float slant = 0.35;
uniform vec3 shine_color = vec3(1.0, 0.96, 0.82);

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float lift = sin(TIME * 6.2831853 / float_period) * float_pixels;
	vec2 uv = UV + vec2(0.0, lift) * TEXTURE_PIXEL_SIZE;
	vec4 c = texture(TEXTURE, uv);
	c.a *= step(0.0, uv.y) * step(uv.y, 1.0);
	float t = fract(TIME / period) * 6.0 - 0.6;
	float band = 1.0 - smoothstep(0.0, width, abs(uv.x + uv.y * slant - t));
	float metal = smoothstep(0.35, 0.7, dot(c.rgb, vec3(0.333)));
	c.rgb += shine_color * band * strength * metal;
	COLOR = c * tint;
}
