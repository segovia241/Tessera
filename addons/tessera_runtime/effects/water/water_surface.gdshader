shader_type canvas_item;
// A map's water (TWaterView), drawn in place of the water tiles and under everything else: the water
// is not tiles but this surface, made here: a deep blue with lighter patches that drift, and white
// foam (curving lines and small blots, the contours of a noise field that is warped and travels) that
// moves over all of it, a foam line that laps at the land, and twinkles.
//
// The mask says what each cell is: red the cells the water is drawn on, green those that are an edge
// of the water (a shore, a bank, the cells next to land), blue the water itself. An open water cell
// is covered whole. On an edge only the pixels of the tile that look like water are replaced (their
// colour against `water_color`, the tiles' own water colour, or any colour of an open water tile,
// `water_colors`), keeping how dark the tile is there (a bank's shadow) unless the pixel is one of
// the open tile's own colours (its waves are not a shadow), so sand, banks and rocks stay as their
// tiles draw them. Whole game pixels, stepped
// in time.
render_mode blend_mix;

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D mask : filter_nearest, repeat_disable;
// Tileable noise (TWaterView.noise_texture).
uniform sampler2D noise : filter_linear, repeat_enable;
uniform vec2 cells = vec2(1.0, 1.0);
uniform float tile = 16.0;
// Steps a second of the movement.
uniform float fps = 20.0;
uniform float speed = 0.5;
// The water tiles' plain colour (TWaterView.tile_color), to tell an edge tile's water pixels from
// its land; clear when unknown: then edges fade toward the land instead.
uniform vec4 water_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
// Every colour of an open water tile (TWaterView.tile_colors: its waves and glints as well as its
// plain colour), so an edge cell's water is replaced whole, not only its plain pixels.
uniform vec4 water_colors[8];
uniform int water_color_count = 0;
// How alike a pixel's colour must be to the tiles' water to count as water (1 the same colour).
uniform float water_match : hint_range(0.8, 1.0) = 0.955;
uniform vec4 deep_color : source_color = vec4(0.11, 0.52, 0.97, 1.0);
uniform vec4 mid_color : source_color = vec4(0.2, 0.61, 1.0, 1.0);
uniform vec4 high_color : source_color = vec4(0.36, 0.73, 1.0, 1.0);
uniform vec4 foam_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// How much of the water has foam on it (0 none).
uniform float foam_amount : hint_range(0.0, 1.0) = 0.2;
// Size of the foam's shapes, in pixels.
uniform float foam_scale : hint_range(16.0, 300.0) = 170.0;
// How thick the foam's lines are, in pixels (they thin out where the foam ends).
uniform float foam_width : hint_range(0.5, 4.0) = 0.75;
uniform float shore_foam : hint_range(0.0, 1.0) = 0.6;
uniform float sparkle_strength : hint_range(0.0, 1.0) = 0.35;

// Where the map's pixel (0, 0) is drawn and how many screen pixels a map pixel takes: the game
// leaves them at 0 and 1; the app's map editor sets its view's offset and zoom.
uniform vec2 world_origin = vec2(0.0, 0.0);
uniform float world_scale = 1.0;

varying vec2 world;

void vertex() {
	world = ((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy - world_origin) / world_scale;
}

vec3 kind(vec2 cell) {
	return texture(mask, (cell + 0.5) / cells).rgb;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Whether a pixel is one of an open water tile's own colours (its plain water, waves, glints).
bool tile_water(vec3 colour) {
	for (int i = 0; i < water_color_count; i++) {
		if (distance(colour, water_colors[i].rgb) < 0.03) {
			return true;
		}
	}
	return false;
}

bool watery(vec3 colour) {
	return tile_water(colour) || dot(normalize(colour + 0.0001), normalize(water_color.rgb + 0.0001)) > water_match;
}

// The foam's field at a pixel: a warped noise that travels.
float foam_field(vec2 q, float t) {
	vec2 bend = (texture(noise, (q * vec2(0.7, 1.0) + vec2(t * 5.0, -t * 3.0)) / (foam_scale * 1.6)).rg - 0.5) * foam_scale * 0.25;
	return texture(noise, (q * vec2(0.55, 1.0) + bend + vec2(-t * 7.0, t * 4.0)) / foam_scale).r;
}

// How many game pixels from this one the nearest pixel of the picture that is not water is (1 to
// `SHORE_REACH`; 99 none), read around it: the foam laps at the land as its tiles draw it, not at the
// cells' straight sides. Past the screen counts as water.
const float SHORE_REACH = 4.0;
float pixel_shore(sampler2D picture, vec2 at, vec2 step_uv) {
	for (float d = 1.0; d <= SHORE_REACH; d += 1.0) {
		vec2 sides[4] = vec2[](vec2(d, 0.0), vec2(-d, 0.0), vec2(0.0, d), vec2(0.0, -d));
		for (int i = 0; i < 4; i++) {
			vec2 uv = at + sides[i] * step_uv;
			if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
				continue;
			}
			if (!watery(texture(picture, uv).rgb)) {
				return d;
			}
		}
	}
	return 99.0;
}

void fragment() {
	vec2 game_pixel = SCREEN_PIXEL_SIZE / max(abs(vec2(dFdx(world.x), dFdy(world.y))), vec2(0.0001));
	vec2 local = UV * cells;
	vec2 cell = floor(local);
	vec3 here_kind = kind(cell);
	if (here_kind.r < 0.5) {
		discard;
	}
	bool edge = here_kind.g > 0.5;
	bool known = water_color.a > 0.0;
	float dim = 1.0;
	float alpha = 1.0;
	vec2 f = fract(local) * tile;
	float shore = 99.0;
	if (kind(cell + vec2(-1.0, 0.0)).b < 0.5) { shore = min(shore, f.x); }
	if (kind(cell + vec2(1.0, 0.0)).b < 0.5) { shore = min(shore, tile - f.x); }
	if (kind(cell + vec2(0.0, -1.0)).b < 0.5) { shore = min(shore, f.y); }
	if (kind(cell + vec2(0.0, 1.0)).b < 0.5) { shore = min(shore, tile - f.y); }
	if (edge) {
		if (known) {
			vec3 here = texture(screen, SCREEN_UV).rgb;
			if (!watery(here)) {
				discard;
			}
			shore = pixel_shore(screen, SCREEN_UV, game_pixel) - 1.0;
			if (!tile_water(here)) {
				float tile_light = dot(here, vec3(0.3, 0.5, 0.2));
				float water_light = dot(water_color.rgb, vec3(0.3, 0.5, 0.2));
				dim = clamp(tile_light / max(water_light, 0.001), 0.45, 1.0);
				dim = dim > 0.9 ? 1.0 : dim;
			}
		} else {
			alpha = smoothstep(2.0, 8.0, shore);
		}
	}
	vec2 p = floor(world);
	float t = floor(TIME * fps) / fps * speed;

	vec2 warp = (texture(noise, (p * vec2(0.7, 1.0) + vec2(t * 5.0, -t * 3.0)) / (foam_scale * 1.6)).rg - 0.5) * foam_scale * 0.25;
	float patch_field = texture(noise, (p * vec2(0.5, 1.0) + warp * 0.6 + vec2(t * 4.0, t * 2.0) + 91.0) / (foam_scale * 1.7)).r;
	vec3 colour = deep_color.rgb;
	colour = mix(colour, mid_color.rgb, step(0.5, patch_field));
	colour = mix(colour, high_color.rgb, step(0.68, patch_field));

	float field = foam_field(p, t);
	vec2 rise = vec2(foam_field(p + vec2(1.0, 0.0), t) - foam_field(p - vec2(1.0, 0.0), t),
		foam_field(p + vec2(0.0, 1.0), t) - foam_field(p - vec2(0.0, 1.0), t)) * 0.5;
	float region = texture(noise, (p * vec2(0.5, 0.9) + vec2(t * 2.0, -t * 1.5) + 53.0) / (foam_scale * 2.0)).g;
	float thick = foam_width * smoothstep(0.62 - foam_amount * 0.6, 0.78 - foam_amount * 0.6, region);
	float away_from_line = abs(field - 0.5) / max(length(rise), 0.0008);
	float line = step(away_from_line, thick) * step(0.35, thick);
	float blot = step(0.8, field) * step(foam_width * 0.95, thick);
	float foam = max(line, blot);

	float lap = 2.5 + 1.5 * sin(t * 2.2 + (p.x + p.y) * 0.21) + 1.0 * sin(t * 1.3 - (p.x - p.y) * 0.13);
	float near = step(shore, floor(lap) - 1.0);
	foam = max(foam, near * shore_foam);

	vec2 block = floor(p / 14.0);
	float seed = hash(block);
	if (seed > 0.9) {
		vec2 centre = block * 14.0 + 3.0 + floor(vec2(hash(block + 3.1), hash(block + 7.7)) * 8.0);
		float phase = fract(seed * 13.0 + t * 0.45);
		float size = phase < 0.08 ? 0.0 : (phase < 0.16 ? 1.0 : (phase < 0.24 ? 2.0 : (phase < 0.32 ? 1.0 : (phase < 0.4 ? 0.0 : -1.0))));
		vec2 away = abs(p - centre);
		if (size >= 0.0 && ((away.x < 0.5 && away.y <= size) || (away.y < 0.5 && away.x <= size))) {
			foam = max(foam, sparkle_strength);
		}
	}

	colour *= dim;
	colour = mix(colour, foam_color.rgb, clamp(foam, 0.0, 1.0) * (dim < 1.0 ? 0.5 : 1.0));
	COLOR = vec4(colour, alpha);
}
