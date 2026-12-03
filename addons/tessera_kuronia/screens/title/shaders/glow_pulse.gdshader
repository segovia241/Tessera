shader_type canvas_item;
render_mode blend_add;
// A glow (a soft round texture) that pulses with the data key's lens: same `pulse_speed`.

uniform float pulse_speed = 1.6;
uniform float low = 0.45;
uniform float high = 1.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * tint;
	c.a *= mix(low, high, 0.5 + 0.5 * sin(TIME * pulse_speed));
	COLOR = c;
}
