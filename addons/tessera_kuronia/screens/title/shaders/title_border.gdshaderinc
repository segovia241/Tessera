// The titles' border filled with moving light, like the legendary's silhouette on the Diamond and
// Pearl title: a blue between the data key's lens and a deep blue (#0659AD), with darker pools and
// thin bright veins that wind and rise slowly. Positions are the screen's, so the light crosses both
// titles as one.
// Shared by title_metal.gdshader and title_rim.gdshader.

uniform vec3 border_base : source_color = vec3(0.024, 0.349, 0.678);
uniform vec3 border_deep : source_color = vec3(0.039, 0.149, 0.314);
uniform vec3 border_vein : source_color = vec3(0.62, 0.902, 1.0);
// The size of the pattern (smaller is larger), how much taller than wide, and how fast it rises.
uniform float smoke_scale = 0.06;
uniform float stretch = 0.45;
uniform float rise_speed = 0.3;
uniform float vein_width = 0.08;
// How much the veins and the pools show (0 a flat base, 1 full): low keeps the titles readable.
uniform float vein_amount = 0.35;
uniform float pool_amount = 0.6;
// Square blocks of this many screen pixels (0 for a smooth pattern).
uniform float block_pixels = 0.0;
// 0 draws the border flat, in the colour it is given (a shadow).
uniform float textured = 1.0;

float border_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float border_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(border_hash(i), border_hash(i + vec2(1.0, 0.0)), f.x),
			mix(border_hash(i + vec2(0.0, 1.0)), border_hash(i + vec2(1.0)), f.x), f.y);
}

float border_fbm(vec2 p) {
	return border_noise(p) * 0.55 + border_noise(p * 2.1 + 3.7) * 0.3 + border_noise(p * 4.3 + 8.1) * 0.15;
}

vec3 border_colour(vec3 dark, vec2 screen_px, float time) {
	vec2 at = block_pixels > 0.0 ? (floor(screen_px / block_pixels) + 0.5) * block_pixels : screen_px;
	vec2 p = at * vec2(smoke_scale, smoke_scale * stretch) + vec2(0.0, time * rise_speed);
	vec2 warp = vec2(border_fbm(p * 0.8 + vec2(0.0, time * 0.15)), border_fbm(p * 0.8 + vec2(5.2, -time * 0.1)));
	float n = border_fbm(p + (warp - 0.5) * 2.2);
	float vein = 1.0 - smoothstep(0.0, vein_width, abs(n - 0.5));
	float second = 1.0 - smoothstep(0.0, vein_width * 0.6, abs(border_fbm(p * 1.7 + warp * 1.5 + 11.0) - 0.5));
	float pool = clamp(smoothstep(0.42, 0.2, n) + smoothstep(0.62, 0.85, n) * 0.6, 0.0, 1.0);
	vec3 c = mix(border_base, border_deep, pool * pool_amount);
	c = mix(c, border_vein, max(vein, second * 0.6) * vein_amount);
	return mix(dark, c, textured);
}
