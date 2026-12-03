shader_type canvas_item;
// Kuronia's title background: the canopy and the side plants sway a little, and the light that
// comes through the leaves moves over the ground (brighter, warmer spots and soft shadows).

uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec2 picture_size = vec2(640.0, 360.0);
// How far the leaves move, in pixels of the picture.
uniform float sway_pixels = 1.2;
uniform float sway_speed = 0.9;
// The part of the picture, from the top, that sways as canopy (0 to 1).
uniform float canopy_until = 0.42;
// Where the ground starts (0 top, 1 bottom) and how strong the moving light and shadow are.
uniform float ground_from = 0.52;
uniform float dapple_strength = 0.28;
uniform float dapple_speed = 0.018;
uniform float dapple_scale = 2.0;
uniform vec3 dapple_warmth = vec3(0.02, 0.06, 0.12);
// The palette's grade (PALETTE.md): the picture's light mapped from Ink (shadows) through Steel
// blue to Paper (light), mixed in by `grade_amount`, the rest of its colour kept at `keep_saturation`.
uniform vec3 grade_shadow : source_color = vec3(0.043, 0.063, 0.078);
uniform vec3 grade_mid : source_color = vec3(0.224, 0.376, 0.494);
uniform vec3 grade_light : source_color = vec3(0.906, 0.925, 0.949);
uniform float grade_amount = 0.7;
uniform float keep_saturation = 0.3;

void fragment() {
	vec2 uv = UV;
	float top = 1.0 - smoothstep(canopy_until * 0.6, canopy_until, uv.y);
	float sides = smoothstep(0.28, 0.0, uv.x) + smoothstep(0.72, 1.0, uv.x);
	float leafy = clamp(top + sides * 0.6, 0.0, 1.0);
	float n = texture(noise, uv * 1.5 + vec2(TIME * 0.03, 0.0)).r;
	vec2 shift = vec2(
		sin(TIME * sway_speed + uv.y * 18.0 + n * 6.0),
		cos(TIME * sway_speed * 0.8 + uv.x * 14.0) * 0.5) * sway_pixels / picture_size * leafy;
	vec4 c = texture(TEXTURE, uv + shift);

	float ground = smoothstep(ground_from - 0.05, ground_from + 0.12, uv.y);
	vec2 p = uv * vec2(dapple_scale * 1.78, dapple_scale);
	float d1 = texture(noise, p + vec2(TIME * dapple_speed, TIME * dapple_speed * 0.4)).r;
	float d2 = texture(noise, p * 1.7 - vec2(TIME * dapple_speed * 0.7, 0.0)).r;
	float d = (d1 + d2) * 0.5;
	float light = smoothstep(0.48, 0.68, d) - (1.0 - smoothstep(0.32, 0.48, d)) * 0.7;
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	c.rgb *= 1.0 + light * dapple_strength * ground * (0.5 + lum);
	c.rgb += dapple_warmth * max(light, 0.0) * ground * dapple_strength * 3.0;

	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 kept = mix(vec3(l), c.rgb, keep_saturation);
	vec3 graded = l < 0.35 ? mix(grade_shadow, grade_mid, l / 0.35) : mix(grade_mid, grade_light, (l - 0.35) / 0.65);
	c.rgb = mix(kept, graded, grade_amount);
	COLOR = c;
}
