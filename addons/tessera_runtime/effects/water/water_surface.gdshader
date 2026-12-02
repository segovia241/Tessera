shader_type canvas_item;
// The moving light of a map's water (TWaterView), drawn over the water tiles and under everything
// else: drifting light and shade, thin bright lines that cross, twinkles and a foam line along the
// shore. It only adds over the tiles (it never moves or samples them), works in whole game pixels and
// steps in time, so the tiles' own art and animation stay as they are.
render_mode blend_mix;

// One pixel per cell of the map: white where the cell is water.
uniform sampler2D mask : filter_nearest, repeat_disable;
// Tileable noise (TWaterView.noise_texture).
uniform sampler2D noise : filter_linear, repeat_enable;
uniform vec2 cells = vec2(1.0, 1.0);
uniform float tile = 16.0;
// Steps a second of the movement (the tiles' own animation runs at about this).
uniform float fps = 12.0;
uniform float speed = 1.0;
uniform vec4 light_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 shade_color : source_color = vec4(0.04, 0.16, 0.5, 1.0);
uniform float swell_strength : hint_range(0.0, 1.0) = 0.55;
uniform float lines_strength : hint_range(0.0, 1.0) = 0.5;
uniform float sparkle_strength : hint_range(0.0, 1.0) = 0.9;
uniform float foam_strength : hint_range(0.0, 1.0) = 0.45;
// The water tiles' plain colour (TWaterView.tile_color); clear for none.
uniform vec4 water_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
// How much drifting patches of calm water cover the tiles' own wave lines, so they do not repeat
// the same everywhere.
uniform float calm_strength : hint_range(0.0, 1.0) = 0.85;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float water(vec2 cell) {
	return texture(mask, (cell + 0.5) / cells).r;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 local = UV * cells;
	vec2 cell = floor(local);
	if (water(cell) < 0.5) {
		discard;
	}
	vec2 f = fract(local) * tile;
	float shore = 99.0;
	if (water(cell + vec2(-1.0, 0.0)) < 0.5) { shore = min(shore, f.x); }
	if (water(cell + vec2(1.0, 0.0)) < 0.5) { shore = min(shore, tile - f.x); }
	if (water(cell + vec2(0.0, -1.0)) < 0.5) { shore = min(shore, f.y); }
	if (water(cell + vec2(0.0, 1.0)) < 0.5) { shore = min(shore, tile - f.y); }
	float open = smoothstep(2.0, 8.0, shore);
	vec2 p = floor(world);
	float t = floor(TIME * fps) / fps * speed;

	vec2 stretched = p * vec2(0.45, 1.6);
	float n1 = texture(noise, (stretched + vec2(t * 6.0, t * 2.0)) / 96.0).r;
	float n2 = texture(noise, (stretched + vec2(-t * 4.0, t * 5.0) + 31.0) / 64.0).g;
	float swell = n1 * 0.55 + n2 * 0.45;
	float light = (step(0.56, swell) * 0.1 + step(0.66, swell) * 0.1) * swell_strength;
	float shade = step(swell, 0.36) * 0.09 * swell_strength;

	vec2 wide = p * vec2(0.6, 1.2);
	float a = texture(noise, (wide + vec2(t * 10.0, -t * 4.0)) / 56.0).r;
	float b = texture(noise, (wide + vec2(-t * 6.0, t * 8.0) + 23.0) / 44.0).g;
	float crossing = 1.0 - step(0.02, abs(a - b));
	light += crossing * step(0.42, swell) * 0.45 * lines_strength;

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

	light *= open;
	shade *= open;
	float wave = 3.5 + 1.5 * sin(t * 2.2 + (p.x + p.y) * 0.21) + 1.0 * sin(t * 1.3 - (p.x - p.y) * 0.13);
	float foam = (1.0 - step(0.8, abs(shore - floor(wave)))) * step(shore, 9.0);
	light += foam * 0.4 * foam_strength;

	vec2 slow = p * vec2(0.55, 1.0);
	float c1 = texture(noise, (slow + vec2(-t * 3.0, t * 1.5) + 11.0) / 150.0).g;
	float c2 = texture(noise, (slow + vec2(t * 2.0, -t * 2.5) + 47.0) / 90.0).r;
	float still = c1 * 0.6 + c2 * 0.4;
	float calm = (step(0.47, still) * 0.4 + step(0.53, still) * 0.35 + step(0.6, still) * 0.25) * calm_strength * water_color.a * open;

	float total = clamp(light + shade, 0.0, 1.0);
	float alpha = total + calm * (1.0 - total);
	if (alpha <= 0.001) {
		discard;
	}
	vec3 over = mix(shade_color.rgb, light_color.rgb, light / max(light + shade, 0.0001));
	COLOR = vec4((over * total + water_color.rgb * calm * (1.0 - total)) / alpha, alpha);
}
