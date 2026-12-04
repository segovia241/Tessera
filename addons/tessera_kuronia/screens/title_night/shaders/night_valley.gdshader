shader_type canvas_item;
// The valley at night: the city's lights twinkling, the river rippling, and a few faint stars
// in the empty sky. Rects are in UV of the picture (left, top, right, bottom).

uniform vec2 picture_size = vec2(1664.0, 936.0);

uniform vec4 city_rect = vec4(0.62, 0.6, 0.88, 0.75);
uniform float city_from = 0.62;
uniform float city_cell = 7.0;
uniform float city_twinkle = 0.3;

uniform vec4 river_rect = vec4(0.4, 0.72, 0.92, 0.97);
uniform float river_from = 0.5;
uniform float ripple_pixels = 1.3;
uniform float ripple_speed = 1.6;
uniform float shimmer = 0.14;

uniform float star_line = 0.5;
uniform float star_cell = 22.0;
uniform float star_amount = 0.22;
uniform float star_strength = 0.55;
uniform vec4 star_color : source_color = vec4(0.75, 0.88, 1.0, 1.0);

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float inside(vec2 uv, vec4 r, float soft) {
	vec2 a = smoothstep(r.xy, r.xy + soft, uv);
	vec2 b = 1.0 - smoothstep(r.zw - soft, r.zw, uv);
	return a.x * a.y * b.x * b.y;
}

float smooth_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float brightness(vec3 c) {
	return max(c.b, max(c.r, c.g));
}

void fragment() {
	vec2 px = UV * picture_size;
	vec4 base = texture(TEXTURE, UV);

	float water = inside(UV, river_rect, 0.05) * smoothstep(river_from, river_from + 0.2, brightness(base.rgb));
	float wave = sin(px.y * 0.9 + TIME * ripple_speed) + 0.5 * sin(px.y * 2.3 - TIME * ripple_speed * 1.7);
	vec4 colour = texture(TEXTURE, UV + vec2(wave * ripple_pixels * water / picture_size.x, 0.0));
	float glint = 0.5 + 0.5 * sin(px.y * 0.55 - TIME * 2.4 + sin(px.x * 0.04 + TIME * 0.7) * 2.0);
	colour.rgb *= 1.0 + water * shimmer * (glint - 0.4);

	float city = inside(UV, city_rect, 0.02) * smoothstep(city_from, city_from + 0.2, min(base.r, base.g));
	float flicker = smooth_noise(px / city_cell + vec2(TIME * 0.9, TIME * 0.35));
	colour.rgb *= 1.0 + city * city_twinkle * (flicker - 0.5) * 2.0;

	vec2 sid = floor(px / star_cell);
	float sh = hash(sid + 7.7);
	vec2 at = (vec2(hash(sid + 1.3), hash(sid + 4.1)) * 0.8 + 0.1) * star_cell;
	float d = length(px - sid * star_cell - at);
	float star = step(1.0 - star_amount, sh) * smoothstep(1.3, 0.2, d);
	star *= 0.35 + 0.65 * (0.5 + 0.5 * sin(TIME * (0.4 + sh * 1.2) + sh * 40.0));
	star *= 1.0 - smoothstep(star_line * 0.7, star_line, UV.y);
	star *= 1.0 - smoothstep(0.12, 0.22, brightness(base.rgb));
	colour.rgb += star_color.rgb * star * star_strength;

	COLOR = colour * tint;
}
