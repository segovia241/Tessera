shader_type canvas_item;
render_mode blend_mix;
// The blue energy streak behind the title: light flowing through it from right to left, a slow
// pulse, and its jagged edge glowing a little brighter now and then. It floats with the lettering
// (`float_pixels`, `float_period`: keep them equal to the lettering's material; 0 in the night title, which stands still).

uniform sampler2D noise : repeat_enable, filter_linear;
uniform float float_pixels = 14.0;
uniform float float_period = 4.0;
uniform vec2 flow = vec2(0.09, 0.01);
uniform vec2 noise_scale = vec2(2.2, 1.1);
uniform float flow_strength = 0.8;
uniform vec3 flow_color : source_color = vec3(0.55, 0.85, 1.0);
uniform float pulse = 0.12;
uniform float pulse_period = 2.6;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float lift = sin(TIME * 6.2831853 / float_period) * float_pixels;
	vec2 uv = UV + vec2(0.0, lift) * TEXTURE_PIXEL_SIZE;
	vec4 c = texture(TEXTURE, uv);
	c.a *= step(0.0, uv.y) * step(uv.y, 1.0);
	float n1 = texture(noise, uv * noise_scale + flow * TIME).r;
	float n2 = texture(noise, uv * noise_scale * 1.9 + flow * TIME * 1.7 + vec2(0.37, 0.11)).r;
	float energy = smoothstep(0.45, 0.95, n1 * 0.6 + n2 * 0.5);
	float breath = 1.0 + pulse * sin(TIME * 6.2831853 / pulse_period);
	c.rgb = c.rgb * breath + flow_color * energy * flow_strength * c.a;
	COLOR = c * tint;
}
