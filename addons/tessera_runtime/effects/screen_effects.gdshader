shader_type canvas_item;
render_mode unshaded;
// The map's screen effects (`TesseraScreenEffects` sets the uniforms; an effect at 0 costs nothing):
// the light of the hour (a tint, and at night lights that give the map its colours back), cloud
// shadows that stay on the ground, colour grading, bloom of the bright parts and a vignette.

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

uniform vec3 day_tint = vec3(1.0);
uniform float night = 0.0;
uniform vec2 view_origin = vec2(0.0);
uniform int light_count = 0;
uniform vec3 lights[16];
uniform vec3 light_colours[16];

uniform float saturation = 1.0;
uniform float contrast = 1.0;
uniform float brightness = 1.0;

uniform float bloom_strength = 0.0;
uniform float bloom_threshold = 0.72;
uniform float bloom_radius = 5.0;

uniform float vignette = 0.0;

const int TAPS = 12;
const float GOLDEN = 2.39996323;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 pixel = SCREEN_PIXEL_SIZE;
	vec3 colour = texture(screen_texture, uv).rgb;
	if (cloud_strength > 0.0) {
		vec2 ground = (uv / pixel + world_offset) / world_scale;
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
			vec2 place = (uv / pixel + view_origin) / world_scale;
			for (int i = 0; i < light_count; i++) {
				float reach = 1.0 - clamp(distance(place, lights[i].xy) / lights[i].z, 0.0, 1.0);
				light += light_colours[i] * reach * reach * night;
			}
		}
		colour *= min(light, vec3(1.25));
	}
	float grey = dot(colour, vec3(0.299, 0.587, 0.114));
	colour = mix(vec3(grey), colour, saturation);
	colour = (colour - 0.5) * contrast + 0.5;
	colour *= brightness;
	if (vignette > 0.0) {
		float edge = smoothstep(0.38, 0.86, distance(uv, vec2(0.5)));
		colour *= 1.0 - vignette * edge;
	}
	COLOR = vec4(clamp(colour, 0.0, 1.0), 1.0);
}
