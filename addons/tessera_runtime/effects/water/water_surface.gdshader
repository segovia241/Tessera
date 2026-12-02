shader_type canvas_item;
// The moving surface of a map's water (TWaterView), drawn over the water tiles and under everything
// else. The water's own pixels are moved by waves that travel (the picture drawn so far is read and
// shifted a few pixels along the slope of a moving height field), lit and shaded by the same waves,
// with twinkles, drifting calm patches and a foam line by the shore.
//
// The mask says what each cell is: red the cells the water is drawn on, green those that are an edge
// of the water (a shore, a bank, the cells next to land), blue the water itself. On open water every
// pixel moves. On an edge only the pixels that look like water do (their colour against
// `water_color`), and a pixel never takes the colour of one that is not water, so sand, rocks and
// the tiles' own foam stay still and sharp. Whole game pixels, stepped in time.
render_mode blend_mix;

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D mask : filter_nearest, repeat_disable;
// Tileable noise (TWaterView.noise_texture).
uniform sampler2D noise : filter_linear, repeat_enable;
uniform vec2 cells = vec2(1.0, 1.0);
uniform float tile = 16.0;
// Steps a second of the movement.
uniform float fps = 20.0;
uniform float speed = 1.0;
// The water tiles' plain colour (TWaterView.tile_color); clear when unknown: then nothing is moved
// and edges only fade.
uniform vec4 water_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
// How alike a pixel's colour must be to the water's to count as water (1 the same colour).
uniform float water_match : hint_range(0.8, 1.0) = 0.955;
// How far the waves move the water's pixels (0 leaves the tiles still).
uniform float wave_strength : hint_range(0.0, 3.0) = 1.0;
uniform vec4 light_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 shade_color : source_color = vec4(0.04, 0.16, 0.5, 1.0);
uniform float swell_strength : hint_range(0.0, 1.0) = 0.6;
uniform float lines_strength : hint_range(0.0, 1.0) = 0.35;
uniform float sparkle_strength : hint_range(0.0, 1.0) = 0.9;
uniform float foam_strength : hint_range(0.0, 1.0) = 0.3;
// How much drifting patches of calm water cover the tiles' own wave lines.
uniform float calm_strength : hint_range(0.0, 1.0) = 0.6;

varying vec2 world;
varying float zoom;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	zoom = length(CANVAS_MATRIX[0].xy);
}

vec3 kind(vec2 cell) {
	return texture(mask, (cell + 0.5) / cells).rgb;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

bool watery(vec3 colour) {
	return dot(normalize(colour + 0.0001), normalize(water_color.rgb + 0.0001)) > water_match;
}

float height(vec2 q, float t) {
	float big = texture(noise, (q * vec2(0.5, 1.0) + vec2(t * 9.0, t * 4.0)) / 96.0).r;
	float small = texture(noise, (q * vec2(0.6, 1.1) + vec2(-t * 6.0, t * 7.0) + 31.0) / 56.0).g;
	return big * 0.6 + small * 0.4;
}

void fragment() {
	vec2 local = UV * cells;
	vec2 cell = floor(local);
	vec3 here_kind = kind(cell);
	if (here_kind.r < 0.5) {
		discard;
	}
	bool edge = here_kind.g > 0.5;
	bool known = water_color.a > 0.0;
	vec3 here = texture(screen, SCREEN_UV).rgb;
	if (edge && known && !watery(here)) {
		discard;
	}
	vec2 f = fract(local) * tile;
	float shore = 99.0;
	if (kind(cell + vec2(-1.0, 0.0)).b < 0.5) { shore = min(shore, f.x); }
	if (kind(cell + vec2(1.0, 0.0)).b < 0.5) { shore = min(shore, tile - f.x); }
	if (kind(cell + vec2(0.0, -1.0)).b < 0.5) { shore = min(shore, f.y); }
	if (kind(cell + vec2(0.0, 1.0)).b < 0.5) { shore = min(shore, tile - f.y); }
	float open = known ? 1.0 : (edge ? smoothstep(2.0, 8.0, shore) : 1.0);
	vec2 p = floor(world);
	float t = floor(TIME * fps) / fps * speed;

	float h = height(p, t);
	vec2 slope = vec2(height(p + vec2(2.0, 0.0), t) - h, height(p + vec2(0.0, 2.0), t) - h);
	vec3 colour = here;
	if (known && wave_strength > 0.0) {
		vec2 push = slope * 70.0 + vec2(sin(p.y * 0.21 + t * 2.4), sin(p.x * 0.17 - t * 1.9) * 0.6) * 0.7;
		push = clamp(round(push * wave_strength), vec2(-4.0), vec2(4.0));
		if (kind(floor(local + push / tile)).r > 0.5) {
			vec3 moved = texture(screen, SCREEN_UV + push * zoom * SCREEN_PIXEL_SIZE).rgb;
			if (watery(moved)) {
				colour = moved;
			}
		}
	}

	float facing = dot(slope, vec2(-0.75, -0.65)) * 38.0;
	float light = (step(0.55, facing) * 0.1 + step(1.0, facing) * 0.12) * swell_strength;
	float shade = (step(facing, -0.6) * 0.05 + step(facing, -1.1) * 0.05) * swell_strength;

	vec2 wide = p * vec2(0.6, 1.2);
	float a = texture(noise, (wide + vec2(t * 10.0, -t * 4.0)) / 56.0).r;
	float b = texture(noise, (wide + vec2(-t * 6.0, t * 8.0) + 23.0) / 44.0).g;
	light += (1.0 - step(0.02, abs(a - b))) * step(0.45, h) * 0.45 * lines_strength;

	vec2 block = floor(p / 14.0);
	float seed = hash(block);
	if (seed > 0.72) {
		vec2 centre = block * 14.0 + 3.0 + floor(vec2(hash(block + 3.1), hash(block + 7.7)) * 8.0);
		float phase = fract(seed * 13.0 + t * 0.45);
		float size = phase < 0.08 ? 0.0 : (phase < 0.16 ? 1.0 : (phase < 0.24 ? 2.0 : (phase < 0.32 ? 1.0 : (phase < 0.4 ? 0.0 : -1.0))));
		vec2 away = abs(p - centre);
		if (size >= 0.0 && ((away.x < 0.5 && away.y <= size) || (away.y < 0.5 && away.x <= size))) {
			light += (away.x + away.y < 0.5 ? 0.9 : 0.55) * sparkle_strength;
		}
	}

	vec2 slow = p * vec2(0.55, 1.0);
	float c1 = texture(noise, (slow + vec2(-t * 3.0, t * 1.5) + 11.0) / 150.0).g;
	float c2 = texture(noise, (slow + vec2(t * 2.0, -t * 2.5) + 47.0) / 90.0).r;
	float still = c1 * 0.6 + c2 * 0.4;
	float calm = (step(0.47, still) * 0.4 + step(0.53, still) * 0.35 + step(0.6, still) * 0.25) * calm_strength * water_color.a;
	if (edge) {
		calm = 0.0;
	}

	float wave = 3.5 + 1.5 * sin(t * 2.2 + (p.x + p.y) * 0.21) + 1.0 * sin(t * 1.3 - (p.x - p.y) * 0.13);
	float foam = (1.0 - step(0.8, abs(shore - floor(wave)))) * step(shore, 9.0);
	light = light * open + foam * 0.4 * foam_strength;
	shade *= open;

	colour = mix(colour, water_color.rgb, calm);
	colour = mix(colour, shade_color.rgb, clamp(shade, 0.0, 1.0));
	colour = mix(colour, light_color.rgb, clamp(light, 0.0, 1.0));
	float alpha = known ? 1.0 : clamp(light + shade, 0.0, 1.0);
	if (!known) {
		colour = mix(shade_color.rgb, light_color.rgb, light / max(light + shade, 0.0001));
	}
	COLOR = vec4(colour, alpha);
}
