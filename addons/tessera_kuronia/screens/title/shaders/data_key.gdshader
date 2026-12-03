shader_type canvas_item;
// The data key lying in the clearing. Its blue lens glows and pulses, and the three white lights on
// its top panel light up one after the other in the lens's blue; the parts are found by colour (the
// lens: saturated blue; the lights: near white) inside rects in pixels of the picture
// (`data_key.png`).
// So that it belongs to the picture and does not look pasted on, it takes the scene's light: the same
// grade as the forest (forest_background.gdshader), the same moving spots of light through the leaves
// (same noise, same screen positions), light from the sun at the top right, the ground's darkness on
// its lower side, and it is drawn in pixels of the game's size like the background.

uniform vec4 glow_color : source_color = vec4(0.2, 0.68, 1.0, 1.0);
uniform float pulse_speed = 1.6;
uniform float glow_low = 0.05;
uniform float glow_high = 0.3;
// The lens's rect (x, y, x end, y end) in pixels of the picture.
uniform vec4 lens_rect = vec4(180.0, 175.0, 525.0, 270.0);
// The three lights: their rect, the first light's centre, the step from one to the next.
uniform vec4 lights_rect = vec4(536.0, 120.0, 604.0, 162.0);
uniform vec2 first_light = vec2(558.0, 132.0);
uniform vec2 light_step = vec2(9.5, 9.5);
uniform float lights_speed = 2.4;
uniform float lights_strength = 1.0;

// The picture's pixels in one pixel of the game (the node's scale turned round); 0 keeps it smooth.
uniform float texels_per_pixel = 3.0;
// The forest's grade, mixed in by `grade_amount` (the lens keeps its own colour).
uniform vec3 grade_shadow : source_color = vec3(0.043, 0.063, 0.078);
uniform vec3 grade_mid : source_color = vec3(0.224, 0.376, 0.494);
uniform vec3 grade_light : source_color = vec3(0.906, 0.925, 0.949);
uniform float grade_amount = 0.35;
// Air between the key and the eye: its darkest parts lifted toward this colour.
uniform vec3 haze_colour : source_color = vec3(0.16, 0.24, 0.31);
uniform float haze_amount = 0.12;
// The spots of light from the forest shader (keep the same values as the background's).
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float dapple_strength = 0.22;
uniform float dapple_speed = 0.018;
uniform float dapple_scale = 2.0;
// The sun: where it comes from on the picture (toward the top right) and how much it lights that side.
uniform vec2 sun_direction = vec2(0.6, -0.8);
uniform float sun_strength = 0.18;
// The lower part of the key, near the ground, darkened (from this height of the picture down).
uniform float ground_from = 0.62;
uniform float ground_darkness = 0.35;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

float inside(vec2 p, vec4 r) {
	return step(r.x, p.x) * step(p.x, r.z) * step(r.y, p.y) * step(p.y, r.w);
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = UV * size;
	if (texels_per_pixel > 0.0) {
		p = (floor(p / texels_per_pixel) + 0.5) * texels_per_pixel;
	}
	vec2 uv = p / size;
	vec4 c = texture(TEXTURE, uv);
	vec3 original = c.rgb;

	float lens = smoothstep(0.2, 0.4, c.b - c.r) * smoothstep(0.4, 0.65, c.b) * inside(p, lens_rect);
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 graded = lum < 0.35 ? mix(grade_shadow, grade_mid, lum / 0.35) : mix(grade_mid, grade_light, (lum - 0.35) / 0.65);
	c.rgb = mix(c.rgb, mix(vec3(lum), graded, 0.8), grade_amount * (1.0 - lens * 0.8));

	vec2 at = (uv - vec2(0.5)) * 2.0;
	float sun = clamp(dot(normalize(at + vec2(0.0001)), normalize(sun_direction)) * length(at), -1.0, 1.0);
	c.rgb *= 1.0 + sun * sun_strength;
	c.rgb *= 1.0 - smoothstep(ground_from, 1.0, uv.y) * ground_darkness;

	vec2 dp = SCREEN_UV * vec2(dapple_scale * 1.78, dapple_scale);
	float d1 = texture(noise, dp + vec2(TIME * dapple_speed, TIME * dapple_speed * 0.4)).r;
	float d2 = texture(noise, dp * 1.7 - vec2(TIME * dapple_speed * 0.7, 0.0)).r;
	float d = (d1 + d2) * 0.5;
	float light = smoothstep(0.48, 0.68, d) - (1.0 - smoothstep(0.32, 0.48, d)) * 0.7;
	c.rgb *= 1.0 + light * dapple_strength * (1.0 - lens);

	c.rgb = max(c.rgb, mix(c.rgb, haze_colour, haze_amount));

	float pulse = mix(glow_low, glow_high, 0.5 + 0.5 * sin(TIME * pulse_speed));
	c.rgb += glow_color.rgb * lens * pulse;
	float white = smoothstep(0.55, 0.75, min(original.r, min(original.g, original.b))) * inside(p, lights_rect);
	vec2 along = normalize(light_step);
	float index = clamp(floor(dot(p - first_light, along) / length(light_step) + 0.5), 0.0, 2.0);
	float on = max(0.0, sin(TIME * lights_speed - index * 1.3));
	c.rgb = mix(c.rgb, c.rgb * 0.75 + glow_color.rgb * 0.6, white * on * lights_strength);
	COLOR = c * tint;
}
