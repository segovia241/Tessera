shader_type canvas_item;
// The data key: its orange lens glows and pulses, the three lights on its top light up one after
// the other. A sheen over its dark shell is off (`sheen_strength` 0): the owner found it too much.

uniform vec4 glow_color : source_color = vec4(1.0, 0.62, 0.16, 1.0);
uniform float pulse_speed = 1.6;
uniform float glow_low = 0.04;
uniform float glow_high = 0.32;
// The three lights, as a rect of the picture (x, y, width, height from 0 to 1).
uniform vec4 lights_rect = vec4(0.75, 0.15, 0.15, 0.2);
uniform float lights_speed = 2.4;
uniform float lights_strength = 0.55;
uniform float sheen_period = 5.5;
uniform float sheen_width = 0.05;
uniform float sheen_strength = 0.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float orange = smoothstep(0.15, 0.35, c.r - c.b) * smoothstep(0.5, 0.8, c.r) * step(c.g, c.r * 0.95);
	float pulse = mix(glow_low, glow_high, 0.5 + 0.5 * sin(TIME * pulse_speed));
	c.rgb += glow_color.rgb * orange * pulse;

	vec2 b = (UV - lights_rect.xy) / lights_rect.zw;
	float inside = step(0.0, b.x) * step(b.x, 1.0) * step(0.0, b.y) * step(b.y, 1.0);
	float row = floor(clamp(b.y, 0.0, 0.999) * 3.0);
	float on = max(0.0, sin(TIME * lights_speed - row * 1.3));
	c.rgb += glow_color.rgb * inside * orange * on * lights_strength;

	float navy = smoothstep(0.05, 0.2, c.b - c.r);
	float t = fract(TIME / sheen_period) * 2.2 - 0.6;
	float band = 1.0 - smoothstep(0.0, sheen_width, abs(UV.x + UV.y * 0.6 - t * 1.6));
	c.rgb += vec3(0.75, 0.85, 1.0) * band * navy * sheen_strength;
	COLOR = c * tint;
}
