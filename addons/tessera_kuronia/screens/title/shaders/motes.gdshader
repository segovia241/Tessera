shader_type canvas_item;
render_mode blend_add;
// Dust floating in the sunlight: soft dots drawn by the shader at positions with decimals, so they
// drift smoothly however the game snaps nodes to whole pixels. Seen only around `light_center`.

uniform vec2 rect_size = vec2(640.0, 360.0);
uniform float cell = 36.0;
uniform float speed = 5.0;
uniform vec2 drift = vec2(-0.7, 0.4);
uniform float wobble = 3.0;
uniform float radius = 1.1;
uniform float amount = 0.45;
uniform vec4 mote_color : source_color = vec4(0.82, 0.92, 1.0, 1.0);
uniform float strength = 0.85;
uniform vec2 light_center = vec2(0.82, 0.22);
uniform float light_radius = 0.55;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 px = UV * rect_size;
	float total = 0.0;
	for (int layer = 0; layer < 2; layer++) {
		float l = float(layer);
		vec2 q = px - drift * speed * (1.0 + l * 0.6) * TIME + vec2(l * 17.0, l * 9.0);
		vec2 id = floor(q / cell);
		vec2 local = q - id * cell;
		float h = hash(id + l * 3.1);
		vec2 at = vec2(wobble * 2.0) + vec2(hash(id + 1.7), hash(id + 5.3)) * (cell - wobble * 4.0);
		at += vec2(sin(TIME * 0.7 + h * 6.28), cos(TIME * 0.5 + h * 6.28)) * wobble;
		float d = length(local - at);
		float twinkle = 0.45 + 0.55 * sin(TIME * (1.0 + h * 2.0) + h * 6.28);
		total += step(1.0 - amount, h) * smoothstep(radius + 1.0, radius * 0.3, d) * max(twinkle, 0.0);
	}
	float zone = 1.0 - smoothstep(light_radius * 0.35, light_radius, length((UV - light_center) * vec2(1.78, 1.0)));
	COLOR = vec4(mote_color.rgb, clamp(total, 0.0, 1.0) * zone * strength);
}
