shader_type canvas_item;
render_mode unshaded;
// The map's screen effects (`TesseraScreenEffects` sets the uniforms; an effect at 0 costs nothing):
// the light of the hour (a tint, and at night lights that give the map its colours back; lit
// windows that glow and throw light on the ground, faint by day), cloud
// shadows that stay on the ground, sunlight (harsh sun: lifted midtones and faint rays), colour
// grading, bloom of the bright parts and a vignette.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D cloud_noise : filter_linear, repeat_enable;

uniform float cloud_strength = 0.0;
uniform float cloud_scale = 420.0;
uniform float cloud_cover = 0.52;
uniform float cloud_softness = 0.06;
uniform vec2 cloud_wind = vec2(9.0, 4.0);
uniform vec3 cloud_tint : source_color = vec3(0.55, 0.6, 0.78);
uniform vec2 world_offset = vec2(0.0);
uniform vec2 world_scale = vec2(1.0);
uniform float cloud_time = 0.0;
// On a map seen in 3D: from the game's pixel on the screen to the place on the ground it shows, in
// the map's pixels (a projective map: divide x and y by z), so the cloud shadows lie on the ground.
uniform bool ground_3d = false;
uniform mat3 ground_view = mat3(1.0);

uniform vec3 day_tint = vec3(1.0);
uniform float night = 0.0;
uniform vec2 view_origin = vec2(0.0);
// The window's stretch (canvas_items): offset (xy) and scale (zw) from the game's pixels to the
// window's, to read SCREEN_UV in the game's pixels whatever the window's size.
uniform vec4 stretch = vec4(0.0, 0.0, 1.0, 1.0);
uniform int light_count = 0;
uniform vec3 lights[16];
uniform vec3 light_colours[16];

uniform float sun = 0.0;
uniform float sun_lift = 0.3;
uniform vec3 sun_warmth : source_color = vec3(1.0, 0.93, 0.84);
uniform float sun_breath = 0.2;
uniform float sun_period = 5.0;
uniform float sun_rays = 0.07;

uniform float saturation = 1.0;
uniform float contrast = 1.0;
uniform float brightness = 1.0;

uniform float bloom_strength = 0.0;
uniform float bloom_threshold = 0.72;
uniform float bloom_radius = 5.0;

uniform float vignette = 0.0;
// The part of the screen the map fills (x, y, width, height of the screen's UV), for the vignette and
// the sun's rays: the whole screen in the game; the map view in the app's map editor.
uniform vec4 area = vec4(0.0, 0.0, 1.0, 1.0);

// Lit windows (`TesseraWindowLight`), in map pixels: the glass (x, y of its top-left corner, width,
// height), its colour and glow, its halo, the length, spread and strength of the light it throws on
// the ground, and how far below the glass the ground starts. `window_strength` is how lit they are
// now (faint by day).
uniform int window_count = 0;
uniform float window_strength = 0.0;
uniform vec4 windows[16];
uniform vec4 window_colours[16];
uniform vec4 window_shapes[16];
uniform float window_drops[16];

const int TAPS = 12;
const float GOLDEN = 2.39996323;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 pixel = SCREEN_PIXEL_SIZE;
	vec2 game = (uv / pixel - stretch.xy) / stretch.zw;
	vec2 at = (uv - area.xy) / area.zw;
	vec3 colour = texture(screen_texture, uv).rgb;
	if (cloud_strength > 0.0) {
		vec2 ground = (game + world_offset) / world_scale;
		if (ground_3d) {
			vec3 seen = ground_view * vec3(game, 1.0);
			ground = seen.xy / seen.z;
		}
		float low = texture(cloud_noise, (ground + cloud_wind * cloud_time) / cloud_scale).r;
		float high = texture(cloud_noise, (ground + cloud_wind * cloud_time * 1.7) / (cloud_scale * 0.47) + vec2(0.37, 0.11)).r;
		float shade = smoothstep(cloud_cover - cloud_softness, cloud_cover + cloud_softness, low * 0.92 + high * 0.08);
		colour *= mix(vec3(1.0), cloud_tint, shade * cloud_strength);
	}
	if (bloom_strength > 0.0) {
		vec3 glow = vec3(0.0);
		for (int i = 0; i < TAPS; i++) {
			float angle = float(i) * GOLDEN;
			float reach = sqrt((float(i) + 0.5) / float(TAPS)) * bloom_radius;
			vec3 tap = texture(screen_texture, uv + vec2(cos(angle), sin(angle)) * reach * pixel).rgb;
			glow += max(tap - vec3(bloom_threshold), vec3(0.0));
		}
		colour += glow / float(TAPS) * bloom_strength;
	}
	if (day_tint != vec3(1.0) || night > 0.0) {
		vec3 light = day_tint;
		if (night > 0.0) {
			vec2 place = (game + view_origin) / world_scale;
			for (int i = 0; i < light_count; i++) {
				float reach = 1.0 - clamp(distance(place, lights[i].xy) / lights[i].z, 0.0, 1.0);
				light += light_colours[i] * reach * reach * night;
			}
		}
		colour *= min(light, vec3(1.25));
	}
	if (window_count > 0 && window_strength > 0.0) {
		// Where a window's light falls, the map loses the hour's tint and takes the light's colour
		// instead (as the lamps do); the glass shines in its own colours, warmed by the light's.
		vec2 place = (game + view_origin) / world_scale;
		vec3 base = colour / max(day_tint, vec3(0.2));
		float shine = dot(base, vec3(0.299, 0.587, 0.114));
		for (int i = 0; i < window_count; i++) {
			vec4 glass = windows[i];
			vec4 shape = window_shapes[i];
			vec3 tint = window_colours[i].rgb;
			vec2 centre = glass.xy + glass.zw * 0.5;
			float away = length(max(abs(place - centre) - glass.zw * 0.5, vec2(0.0)));
			float inside = 1.0 - smoothstep(0.0, 1.0, away);
			float halo = shape.x > 0.0 ? exp(-pow(away / shape.x, 2.0) * 2.0) * (1.0 - inside) : 0.0;
			float pool = 0.0;
			if (shape.y > 0.0) {
				float down = place.y - (glass.y + glass.w + window_drops[i]);
				float half_width = glass.z * 0.5 + shape.z * shape.y * 0.5;
				float across = (place.x - centre.x) / half_width;
				pool = exp(-across * across * 1.6) * exp(-pow(max(down, 0.0) / shape.y, 2.0) * 2.2)
					* smoothstep(-2.0, 1.0, down) * shape.w;
			}
			float reach = clamp((pool * 0.85 + halo * 0.6) * window_strength, 0.0, 1.0);
			colour = mix(colour, base * mix(vec3(1.0), tint, 0.55) * (1.0 + 0.2 * reach), reach);
			float lit_glass = clamp(inside * window_strength, 0.0, 1.0);
			vec3 glass_colour = base * (vec3(0.7) + tint * 0.5) * (1.0 + window_colours[i].a * (0.4 + shine))
				+ tint * window_colours[i].a * 0.12;
			colour = mix(colour, glass_colour, lit_glass);
			colour += tint * halo * 0.06 * window_strength;
		}
	}
	if (sun > 0.0) {
		// Midtones rise and take the sun's warmth, black and white stay (as pokeemerald's drought
		// colour tables do), breathing slowly; faint rays fall from the top left.
		float breath = 1.0 - sun_breath * (0.5 + 0.5 * sin(cloud_time * 6.2832 / sun_period));
		vec3 middle = colour * (1.0 - colour) * 4.0;
		colour += middle * sun_lift * sun_warmth * breath * sun * 0.25;
		float across = at.x - at.y * 0.55;
		float beam = texture(cloud_noise, vec2(across * 0.9 + cloud_time * 0.004, 0.31)).r;
		beam = smoothstep(0.5, 0.72, beam) * clamp(1.15 - at.x * 0.6 - at.y * 0.9, 0.0, 1.0);
		colour += sun_warmth * beam * sun_rays * sun * breath;
	}
	float grey = dot(colour, vec3(0.299, 0.587, 0.114));
	colour = mix(vec3(grey), colour, saturation);
	colour = (colour - 0.5) * contrast + 0.5;
	colour *= brightness;
	if (vignette > 0.0) {
		float edge = smoothstep(0.38, 0.86, distance(at, vec2(0.5)));
		colour *= 1.0 - vignette * edge;
	}
	COLOR = vec4(clamp(colour, 0.0, 1.0), 1.0);
}
