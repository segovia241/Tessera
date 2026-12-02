shader_type canvas_item;
// A map's lava (TWaterView with the lava flag), drawn in place of the lava tiles as the water's
// surface is in place of the water's: molten rock that creeps, from a dark crust through red and
// orange to yellow where it is hottest, with bright veins between the crust's plates and a slow glow.
// The mask and the edges work as in water_surface.gdshader: an open cell is covered whole, on an edge
// only the pixels of the tile that look like its lava (`liquid_color`) are replaced.
render_mode blend_mix;

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D mask : filter_nearest, repeat_disable;
uniform sampler2D noise : filter_linear, repeat_enable;
uniform vec2 cells = vec2(1.0, 1.0);
uniform float tile = 16.0;
uniform float fps = 12.0;
uniform float speed = 0.35;
// The lava tiles' plain colour (TWaterView.tile_color); clear when unknown: then edges fade.
uniform vec4 liquid_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform float liquid_match : hint_range(0.8, 1.0) = 0.955;
uniform vec4 crust_color : source_color = vec4(0.6, 0.1, 0.02, 1.0);
uniform vec4 deep_color : source_color = vec4(0.82, 0.2, 0.02, 1.0);
uniform vec4 mid_color : source_color = vec4(0.93, 0.3, 0.03, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.52, 0.06, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.82, 0.25, 1.0);
// Size of the lava's shapes, in pixels.
uniform float lava_scale : hint_range(16.0, 200.0) = 64.0;
// How much of the lava is dark crust.
uniform float crust_amount : hint_range(0.0, 1.0) = 0.3;
uniform float glow_strength : hint_range(0.0, 1.0) = 0.8;
// How many shades the lava goes through from crust to glow (more is smoother).
uniform float steps : hint_range(4.0, 32.0) = 14.0;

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

void fragment() {
	vec2 local = UV * cells;
	vec2 cell = floor(local);
	vec3 here_kind = kind(cell);
	if (here_kind.r < 0.5) {
		discard;
	}
	float alpha = 1.0;
	vec2 f = fract(local) * tile;
	float shore = 99.0;
	if (kind(cell + vec2(-1.0, 0.0)).b < 0.5) { shore = min(shore, f.x); }
	if (kind(cell + vec2(1.0, 0.0)).b < 0.5) { shore = min(shore, tile - f.x); }
	if (kind(cell + vec2(0.0, -1.0)).b < 0.5) { shore = min(shore, f.y); }
	if (kind(cell + vec2(0.0, 1.0)).b < 0.5) { shore = min(shore, tile - f.y); }
	if (here_kind.g > 0.5) {
		if (liquid_color.a > 0.0) {
			vec3 here = texture(screen, SCREEN_UV).rgb;
			if (dot(normalize(here + 0.0001), normalize(liquid_color.rgb + 0.0001)) <= liquid_match) {
				discard;
			}
		} else {
			alpha = smoothstep(2.0, 8.0, shore);
		}
	}
	vec2 p = floor(world);
	float t = floor(TIME * fps) / fps * speed;

	vec2 warp = (texture(noise, (p + vec2(t * 4.0, -t * 2.0)) / (lava_scale * 1.5)).rg - 0.5) * lava_scale * 0.45;
	float plates = texture(noise, (p + warp + vec2(-t * 3.0, t * 5.0)) / (lava_scale * 1.6)).r * 0.6
		+ texture(noise, (p + warp * 0.6 + vec2(t * 2.0, t * 3.0) + 37.0) / (lava_scale * 1.1)).g * 0.4;
	float heat = texture(noise, (p + warp * 0.7 + vec2(t * 6.0, t * 2.0) + 71.0) / (lava_scale * 1.3)).g * 0.6
		+ texture(noise, (p - warp + vec2(-t * 2.0, t * 4.0) + 13.0) / (lava_scale * 0.9)).r * 0.4;
	float pulse = 0.04 * sin(t * 5.0 + plates * 12.0);
	float level = plates - (crust_amount - 0.5) * 0.5 + pulse;

	float temperature = clamp((level - 0.3) * 2.2 + (heat - 0.5) * 0.7, 0.0, 1.0);
	temperature = floor(temperature * steps + 0.5) / steps;
	vec3 colour = mix(crust_color.rgb, deep_color.rgb, smoothstep(0.0, 0.22, temperature));
	colour = mix(colour, mid_color.rgb, smoothstep(0.18, 0.48, temperature));
	colour = mix(colour, hot_color.rgb, smoothstep(0.45, 0.75, temperature));
	colour = mix(colour, glow_color.rgb, smoothstep(0.72, 1.0, temperature) * glow_strength);
	float rim = step(shore, 2.0 + sin(t * 3.0 + (p.x + p.y) * 0.2));
	colour = mix(colour, hot_color.rgb, rim * 0.7);
	COLOR = vec4(colour, alpha);
}
