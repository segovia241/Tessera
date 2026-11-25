shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 deep_color : source_color = vec3(0.24, 0.55, 0.82);
uniform vec3 light_color : source_color = vec3(0.50, 0.80, 0.93);
uniform vec3 cloud_color : source_color = vec3(0.86, 0.95, 0.99);
uniform vec3 glint_color : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 foam_color : source_color = vec3(0.93, 0.98, 1.0);
uniform vec3 dirt_color : source_color = vec3(0.66, 0.50, 0.26);
uniform vec3 wet_dirt_color : source_color = vec3(0.45, 0.36, 0.22);
uniform sampler2D ground : source_color, filter_nearest, repeat_enable;
uniform vec2 ground_size = vec2(16.0, 16.0);
uniform float units_per_cell = 16.0;
uniform float texel = 1.0;
uniform float speed = 1.0;
uniform float clouds = 0.45;
uniform float foam = 1.0;
uniform sampler2D reflection : source_color, filter_linear, repeat_disable;
uniform float reflectivity = 0.0;
uniform float radius = 10.0;
uniform float bank = 8.0;

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * units_per_cell;
}

void fragment() {
	vec2 p = floor(world.xz / texel) * texel;
	float t = TIME * speed;
	float near = COLOR.r;
	float inside = (COLOR.g - 0.5) * 2.0 * radius;
	float rough = (noise(p * 0.45) - 0.5) * 1.6;
	vec3 c;
	if (inside + rough * 0.4 > 0.0) {
		float o1 = noise(p * 0.13 + vec2(t * 0.9, t * 0.35));
		float o2 = noise(p * 0.27 - vec2(t * 0.6, -t * 0.8));
		float waves = o1 * 0.6 + o2 * 0.4;
		float crest = sin((p.x * 0.35 + p.y * 0.8) + waves * 5.0 - t * 2.2) * 0.5 + 0.5;
		c = mix(deep_color, light_color, clamp(near * 0.7 + (waves - 0.5) * 0.5 + smoothstep(0.75, 1.0, crest) * 0.18, 0.0, 1.0));
		vec2 shake = vec2(waves - 0.5, o2 - 0.5) * 0.012 + vec2(sin(p.y * 0.6 + t * 2.5), 0.0) * 0.0025;
		vec3 mirror = texture(reflection, vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + shake).rgb;
		float sky = noise(p * 0.035 + vec2(t * 0.10, t * 0.04)) * 0.65 + noise(p * 0.08 + vec2(t * 0.16, -t * 0.03)) * 0.35;
		vec3 cloudy = mix(c, cloud_color, smoothstep(0.52, 0.72, sky) * clouds);
		c = mix(cloudy, mix(c, mirror, 0.85), reflectivity);
		vec2 cell = floor(vec2(p.x / 6.0 + floor(p.y / 2.0) * 0.37, p.y / 2.0));
		float phase = hash(cell);
		float glint = step(0.92, phase) * step(0.5, fract(t * 0.5 + phase * 7.0));
		c = mix(c, glint_color, glint * 0.75);
		float sway = sin(t * 1.6 + noise(p * 0.2) * 3.0) * 0.9;
		float line = 1.0 - step(1.8 + sway + rough * 0.5, inside);
		float travel = fract(inside / 9.0 - t * 0.22);
		float backwash = step(0.86, travel) * (1.0 - smoothstep(4.0, 11.0, inside)) * step(0.35, noise(p * 0.3 + t * 0.2));
		c = mix(c, foam_color, max(line, backwash * 0.65) * foam);
	} else {
		float up = clamp(-inside / bank, 0.0, 1.0);
		vec3 dirt = mix(wet_dirt_color, dirt_color, smoothstep(0.1, 0.45, up + rough * 0.05));
		dirt *= 0.92 + 0.16 * step(0.5, noise(p * 0.8));
		vec3 green = texture(ground, world.xz / ground_size).rgb;
		float edge = up + rough * 0.14 + (step(0.5, fract(p.x * 0.25 + p.y * 0.125)) - 0.5) * 0.12;
		c = mix(dirt, green * 0.72, step(0.74, edge));
		c = mix(c, green, step(0.84, edge));
	}
	ALBEDO = c;
}
